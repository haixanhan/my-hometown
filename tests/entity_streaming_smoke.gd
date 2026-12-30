extends SceneTree

const GAME := "res://scenes/neighborhood_gameplay.tscn"
const WEST := Vector2(320, 304)
const MARKET := Vector2(1712, 157)
const CAT_QUEST := "find_lost_cat"

var _failures: int = 0
var _finishing: bool = false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var sandbox_root: String = OS.get_environment("MYHOMETOWN_PHASE4_TEST_ROOT").replace("\\", "/").trim_suffix("/")
	var user_dir: String = ProjectSettings.globalize_path("user://").replace("\\", "/")
	if not sandbox_root.contains("phase4-test-") or not user_dir.begins_with(sandbox_root + "/"):
		push_error("Phase 4 smoke requires an isolated user-data directory.")
		quit(2)
		return
	create_timer(120.0).timeout.connect(_on_timeout)
	_check(root.get_node("SaveManager").begin_new_game(), "start isolated new game")
	if change_scene_to_file(GAME) != OK:
		_on_timeout()
		return
	await scene_changed
	await _wait(0.25)
	var game: Node2D = current_scene as Node2D
	var area: Node = game.get_node("AreaManager")
	var npc_streamer: Node = area.get_node("NpcStreamer")
	var life: Node = area.get("_street_life")
	var cat: CharacterBody2D = game.get_node("LostCat")
	var lan: Area2D = game.get_node("NPC_CoLan")
	var radar: Control = game.get_node("UI/ScreenUI/Minimap")
	_check(game.get_node_or_null("NPC_CoMai") == null, "market vendor is absent at spawn")
	_check(npc_streamer.status_counts()["near"] < 8 and npc_streamer.status_counts()["far"] > 0, "NPC distance levels")
	_check(radar.get("_npcs")["NPC_CoLan"] == Vector2(112, 192) and lan.can_process(), "Cô Lan streams from her visual anchor")
	_check(not cat.visible and not cat.can_process(), "stationary quest cat sleeps offscreen")
	var market_pet: RefCounted
	for actor: RefCounted in life.get("_actors"):
		if actor.get("id") == "cho/pets/0":
			market_pet = actor
			break
	if market_pet == null:
		_check(false, "market cat route is registered")
	else:
		_check(market_pet.get("sprite") == null, "distant pet has no presentation")
		await _check_vendor_and_pet(game, area, npc_streamer, market_pet)
	_check(game.get_node("NPC_CoLan") == lan and lan.can_process(), "built-in quest NPC wakes with the same instance")
	await _check_traffic(game, area, life)
	await _check_quest_cat(game, area, cat)

	_finishing = true
	unload_current_scene()
	for child: Node in root.get_node("AudioManager").get_children():
		if child is AudioStreamPlayer:
			child.stop()
	var drained_at: int = Time.get_ticks_msec() + 450
	while Time.get_ticks_msec() < drained_at:
		await process_frame
	print("Phase 4 smoke complete. Failures: ", _failures)
	quit(int(_failures > 0))


func _check_vendor_and_pet(game: Node2D, area: Node, stream: Node, pet: RefCounted) -> void:
	var dialogue: Node = game.get_node("UI")
	var interaction: Node = dialogue.get_node("InteractionManager")
	_check(await area.teleport_player(MARKET), "preload terrain and approach Cô Mai")
	await _wait(0.25)
	var vendor: Area2D = game.get_node_or_null("NPC_CoMai")
	if vendor == null:
		_check(false, "vendor is instantiated near the player")
		return
	_check(vendor.visible and vendor.can_process(), "vendor is fully active")
	_check(interaction.get("nearby_npcs").has(vendor), "physics overlap registers vendor prompt")
	var trigger: CollisionShape2D = vendor.get_node("CollisionShape2D")
	_check(not trigger.visible and not trigger.disabled, "vendor trigger works with its radius hidden")
	var bubble: Node2D = vendor.get_node_or_null("AnimatedSprite2D/InteractionBubble")
	_check(bubble != null and bubble.is_visible_in_tree() and bubble.position.y < -20.0, "dialogue bubble appears above the nearby vendor")
	if bubble != null:
		var first_dot: int = bubble.get("_step")
		await _wait(0.22)
		_check(bubble.get("_step") != first_dot, "ellipsis dots blink")
	_check(pet.get("sprite") != null, "market pet is visible when nearby")
	await _press_interact()
	_check(bool(dialogue.get("dialogue_active")) and dialogue.get("current_speaker") == "Cô Mai", "E opens market dialogue")
	_check(bubble != null and not bubble.visible, "bubble hides during dialogue")
	stream.refresh(Rect2(WEST - Vector2(384, 244), Vector2(768, 488)))
	_check(game.get_node("NPC_CoMai") == vendor, "active dialogue pins vendor")
	dialogue.close_dialogue()
	await _wait(0.2)
	_check(bubble != null and bubble.visible, "bubble returns when dialogue closes within range")

	var sprite: AnimatedSprite2D = vendor.get_node("AnimatedSprite2D")
	sprite.play(&"idle_right")
	sprite.pause()
	sprite.set_frame_and_progress(1, 0.25)
	sprite.set("_work_wait", 600.0)
	vendor.position.x += 1.0
	var vendor_id: int = vendor.get_instance_id()
	_check(await area.teleport_player(Vector2(1152, 255)), "move Cô Mai into the medium band")
	await _wait(0.25)
	_check(game.get_node("NPC_CoMai") == vendor and not vendor.visible and not vendor.can_process(), "medium vendor is cached and suspended")
	_check(not interaction.get("nearby_npcs").has(vendor), "suspended vendor prompt is removed")
	_check(bubble != null and not bubble.visible, "bubble hides when the player leaves conversation range")
	_check(await area.teleport_player(WEST), "return west of market")
	await _wait(0.7)
	_check(not is_instance_id_valid(vendor_id) and game.get_node_or_null("NPC_CoMai") == null, "far vendor instance is freed")
	_check(pet.get("sprite") == null, "far pet releases its sprite")
	var pet_position: Vector2 = pet.get("position")
	var target: int = pet.get("target")
	await _wait(0.65)
	_check(pet.get("position") == pet_position and pet.get("target") == target, "far pet route state is suspended")

	_check(await area.teleport_player(MARKET), "return to reloaded vendor")
	await _wait(0.25)
	var restored: Area2D = game.get_node_or_null("NPC_CoMai")
	if restored == null:
		_check(false, "vendor rematerialized")
		return
	var restored_sprite: AnimatedSprite2D = restored.get_node("AnimatedSprite2D")
	_check(restored.get_instance_id() != vendor_id and restored.position == Vector2(1713, 134), "vendor restores stable ID and moved position")
	_check(
		restored_sprite.animation == &"idle_right" and restored_sprite.frame == 1
		and is_equal_approx(restored_sprite.frame_progress, 0.25) and float(restored_sprite.get("_work_wait")) > 598.0,
		"pose, frame and work timer survive unload"
	)
	var duplicate_count: int = 0
	for npc: Node in get_nodes_in_group("area_npc"):
		if npc.name == &"NPC_CoMai":
			duplicate_count += 1
	_check(duplicate_count == 1 and interaction.get("nearby_npcs").count(restored) == 1, "reloaded vendor and prompt are unique")
	_check(pet.get("sprite") != null and Vector2(pet.get("position")).distance_to(pet_position) < 18.0, "pet resumes the same route")
	_check(await area.teleport_player(WEST), "return to built-in NPCs")


func _check_traffic(game: Node2D, area: Node, life: Node) -> void:
	life.set("_traffic_wait", 1000.0)
	life.set("_bird_wait", 1000.0)
	var lane: Array[Vector2] = [Vector2(430, 241), Vector2(1644, 241)]
	var player: Node2D = game.get_node("Player")
	_check(await area.teleport_player(Vector2(970, 255)), "preload traffic crossing")
	var scooter: RefCounted = life._spawn(&"vehicle", lane, 6, 90.0, &"scooter")
	_check(scooter.get("sprite") == null, "distant traffic only keeps route state")
	var remote_x: float = scooter.get("position").x
	await _wait(0.57)
	_check(scooter.get("position").x > remote_x and scooter.get("sprite") == null, "traffic advances at reduced frequency offscreen")
	scooter.set("position", Vector2(1016, 241))
	await _wait(0.07)
	var sprite: Sprite2D = scooter.get("sprite")
	await _wait(0.18)
	_check(scooter.get("position").x > 1024 and scooter.get("sprite") == sprite and sprite != null, "scooter crosses a chunk with the same presentation")
	_check(await area.teleport_player(Vector2(1090, 255)), "move onto scooter approach")
	scooter.set("position", Vector2(player.position.x - 15.0, 241.0))
	var trailing: RefCounted = life._spawn(&"vehicle", lane, 6, 94.0, &"car")
	trailing.set("position", Vector2(player.position.x - 53.0, 241.0))
	var leading_x: float = scooter.get("position").x
	var trailing_x: float = trailing.get("position").x
	await _wait(0.4)
	_check(is_equal_approx(scooter.get("position").x, leading_x), "scooter brakes for player")
	_check(is_equal_approx(trailing.get("position").x, trailing_x), "car brakes for the scooter ahead")
	_check(not life._entry_is_clear(trailing.get("position"), &"bicycle"), "occupied lane entry is rejected")
	var junction: Array[Vector2] = [Vector2(1812, 241), Vector2(1840, 218), Vector2(1840, 140)]
	var turning: RefCounted = life._spawn(&"vehicle", junction, 6, 90.0, &"scooter")
	_check(life._advance(turning, 1.0) and turning.get("target") == 2, "vehicle advances through a turn waypoint")
	_check(life._advance(turning, 0.15) and turning.get("row") == 8, "vehicle faces up after the turn")
	turning.set("position", Vector2(1840, 200))
	_check(await area.teleport_player(Vector2(1840, 165)), "stand in the northbound approach")
	var travel: float = life._traffic_travel(turning, Vector2(1840, 140), 80.0)
	_check(travel <= 11.1, "vehicle slows for a pedestrian on the vertical lane")
	life._spawn_birds()
	await _wait(0.1)
	_check(life.status_counts()["near_animals"] >= 2, "a flock spawns near the player")
	_check(life.status_counts()["vehicles"] <= 8, "traffic stays bounded")


func _check_quest_cat(game: Node2D, area: Node, cat: CharacterBody2D) -> void:
	var bac_tu: Area2D = game.get_node("NPC_BacTu")
	var quests: Node = root.get_node("QuestManager")
	_check(quests.start_quest(CAT_QUEST), "start cat quest for lifecycle check")
	var spawn: Vector2 = cat.global_position
	_check(area.region_at_world_position(spawn) == "cong_vien", "lost cat starts in the park")
	_check(await area.teleport_player(spawn - Vector2(54, 0)), "approach the park cat")
	await _wait(0.35)
	_check(cat.visible and cat.can_process() and cat.global_position.x > spawn.x + 25.0, "the cat runs away when approached")
	_check(area.region_at_world_position(cat.global_position) == "cong_vien", "the fleeing cat stays inside the park")
	await _press_interact()
	_check(not bool(cat.get("pending_follow_after_dialogue")), "E cannot catch the cat from a distance")
	await _chase_cat(game.get_node("Player"), cat)
	_check(bool(cat.get("player_nearby")), "the player catches up to the moving cat")
	await _press_interact()
	_check(bool(cat.get("pending_follow_after_dialogue")), "E catches the cat at close range")
	game.get_node("UI").close_dialogue()
	await _wait(0.15)
	_check(bool(cat.get("is_following")), "quest cat begins following")
	_check(await area.teleport_player(Vector2(1975, 255)), "preload road across the east chunk edge")
	await _wait(0.3)
	Input.action_press("ui_right")
	# Leave room for the cat to follow past the crossing, 73 px from the start.
	await _wait(120.0 / game.player.get_script().SPEED)
	Input.action_release("ui_right")
	await _wait(0.6)
	_check(cat.global_position.x > 2048 and bool(cat.get("is_following")), "following cat crosses chunk")
	_check(get_nodes_in_group("lost_cat").size() == 1 and game.get_node("LostCat") == cat, "only one quest cat")
	_check(await area.teleport_player(bac_tu.position + Vector2(20, 14)), "return to Bác Tư")
	await _wait(0.6)
	_check(quests.get_objective_progress(CAT_QUEST) == "returned" and not bool(cat.get("is_following")), "streamed ReturnArea returns the cat")


func _chase_cat(player: CharacterBody2D, cat: CharacterBody2D) -> void:
	for step: int in range(120):
		if bool(cat.get("player_nearby")):
			break
		var direction: Vector2 = cat.global_position - player.global_position
		if direction.x < -6.0:
			Input.action_press("ui_left")
		elif direction.x > 6.0:
			Input.action_press("ui_right")
		if direction.y < -6.0:
			Input.action_press("ui_up")
		elif direction.y > 6.0:
			Input.action_press("ui_down")
		await _wait(0.05)
		for action: StringName in [&"ui_left", &"ui_right", &"ui_up", &"ui_down"]:
			Input.action_release(action)


func _press_interact() -> void:
	var event := InputEventAction.new()
	event.action = &"interact"
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	await process_frame
	event = InputEventAction.new()
	event.action = &"interact"
	event.pressed = false
	Input.parse_input_event(event)
	await process_frame


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, true).timeout
	await physics_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error("Phase 4: " + message)


func _on_timeout() -> void:
	if not _finishing:
		push_error("Phase 4 smoke could not finish.")
		quit(2)
