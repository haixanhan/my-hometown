extends SceneTree

const GAME := "res://scenes/neighborhood_gameplay.tscn"
const MENU := "res://MainMenu.tscn"
const SAVE := "user://savegame.json"
const CUSTOMER_START := Vector2(764, 178)
const CUSTOMER_STOP := Vector2(1044, 200)

var _failures: int = 0
var _finishing: bool = false
var _save: Node


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var test_root: String = OS.get_environment("MYHOMETOWN_PHASE8_TEST_ROOT").replace("\\", "/").trim_suffix("/")
	var user_dir: String = ProjectSettings.globalize_path("user://").replace("\\", "/")
	if not test_root.contains("phase8-test-") or not user_dir.begins_with(test_root + "/"):
		push_error("Phase 8 smoke requires an isolated user-data directory.")
		quit(2)
		return
	create_timer(180.0).timeout.connect(_on_timeout)
	_save = root.get_node("SaveManager")
	_check(_save.begin_new_game(), "clear isolated save")
	if change_scene_to_file(GAME) != OK:
		_on_timeout()
		return
	await scene_changed
	await _wait(0.18)
	var game: Node2D = current_scene as Node2D
	await _check_customer_route(game)
	await _check_traffic_and_rain(game)
	await _check_shop_hours(game)
	await _check_resume(game)
	await _check_market_poses(current_scene as Node2D)
	await _check_wildlife(current_scene as Node2D)
	_finishing = true
	unload_current_scene()
	for child: Node in root.get_node("AudioManager").get_children():
		if child is AudioStreamPlayer:
			child.stop()
	var drained_at: int = Time.get_ticks_msec() + 450
	while Time.get_ticks_msec() < drained_at:
		await process_frame
	print("Phase 8 smoke complete. Failures: ", _failures)
	quit(int(_failures > 0))


func _check_customer_route(game: Node2D) -> void:
	var area: Node = game.get_node("AreaManager")
	var clock: Node = game.get_node("WorldClock")
	var dialogue: CanvasLayer = game.get_node("UI")
	var customer: Area2D = game.get_node("NPC_KhachHang")
	var sprite: AnimatedSprite2D = customer.get_node("AnimatedSprite2D")
	var quests: Node = root.get_node("QuestManager")
	_check(area.get("_daily_routines").get("_npcs").size() == 14, "all fourteen NPC schedules load")
	_check(await area.teleport_player(Vector2(904, 255)), "observe the customer from the main road")
	_check(quests.start_quest("deliver_bread"), "track customer as a quest target")
	_check(customer.global_position == CUSTOMER_START, "customer begins at the original meeting point")
	clock.restore_minutes(428)
	await _wait(1.35)
	_check(customer.global_position.distance_to(CUSTOMER_START) > 20.0 and customer.global_position.x < 1024.0, "customer walks the morning route")
	_check(sprite.animation == &"walk_right" and sprite.is_playing(), "eastbound walk uses the six-frame stride")
	_check(sprite.sprite_frames.get_frame_count(&"walk_right") == 6, "walking animation frame count")
	var walking_frame := sprite.frame
	await _wait(0.2)
	_check(sprite.frame != walking_frame, "the stride advances along the schedule")
	var lines: Array[String] = ["Cháu cứ nói tiếp đi."]
	dialogue.start_dialogue("Khách hàng", lines)
	var pinned_at: Vector2 = customer.global_position
	await _wait(0.6)
	_check(customer.global_position == pinned_at, "active dialogue pauses a moving NPC")
	_check(sprite.animation.begins_with("idle_"), "speaker stops walking and faces the player")
	dialogue.close_dialogue()
	await _wait(8.0)
	_check(customer.global_position.distance_to(CUSTOMER_STOP) < 1.0, "customer reaches the scheduled stop across the chunk boundary")
	_check(sprite.animation.begins_with("idle_"), "arriving at the rest stop ends the walk loop")
	_check(game.get_node("NPC_KhachHang") == customer, "crossing chunks retains the same quest NPC")
	var markers: Array = area.get("_map_data").quest_markers()
	_check(not markers.is_empty() and Vector2(markers[0]["position"]).distance_to(CUSTOMER_STOP) < 1.0, "quest marker follows the scheduled NPC")

	_set_weather(area, clock, 0.82)
	await _wait(0.45)
	_check(bool(sprite.get("_umbrella")) and customer.global_position.distance_to(CUSTOMER_STOP) > 4.0, "heavy rain redirects customer with an umbrella")
	await _wait(8.7)
	_check(customer.global_position.distance_to(CUSTOMER_START) < 1.0, "customer returns to the shelter stop")
	_set_weather(area, clock, 0.0)
	await _wait(0.3)
	_check(not bool(sprite.get("_umbrella")), "umbrella closes when the rain clears")
	clock.restore_minutes(660)
	_check(await area.teleport_player(Vector2(1270, 255)), "observe the route's destination from the east")
	await _wait(0.25)
	clock.restore_minutes(1005)
	await _wait(0.5)
	_check(not customer.can_process() and customer.global_position.x < 800.0, "a schedule change never snaps an offscreen NPC into view")
	await _wait(8.3)
	_check(customer.can_process() and customer.global_position.distance_to(CUSTOMER_STOP) < 1.0, "the NPC enters the view on foot")


func _check_traffic_and_rain(game: Node2D) -> void:
	var area: Node = game.get_node("AreaManager")
	var life: Node2D = area.get("_street_life")
	var clock: Node = game.get_node("WorldClock")
	life.set("_traffic_wait", 1000.0)
	clock.restore_minutes(8 * 60)
	await _wait(0.15)
	_check(life.status_counts()["traffic_limit"] == 8 and life.get("_time_rate") > 1.0, "rush hour raises the traffic cap and frequency")
	var route: Array[Vector2] = [Vector2(-55, 241), Vector2(1644, 241)]
	var scooter: RefCounted = life._spawn(&"scooter", route, 6, 90.0)
	_set_weather(area, clock, 0.9)
	life.set("_bird_wait", 0.05)
	await _wait(0.3)
	_check(life.status_counts()["traffic_limit"] < 8 and float(life.get("_traffic_speed")) < 0.7, "heavy rain reduces vehicle speed and traffic cap")
	_check(is_equal_approx(float(life.get("_bird_wait")), 0.05), "birds wait to depart during heavy rain")
	_check(scooter in life.get("_actors"), "rain leaves existing scooters on their route")
	_set_weather(area, clock, 0.0)
	clock.restore_minutes(1439)
	await _wait(1.2)
	_check(clock.get_minutes() == 0 and life.status_counts()["traffic_limit"] == 2, "midnight wraps the clock and keeps the night traffic profile")
	_check(scooter in life.get("_actors"), "profile change does not despawn an active scooter")
	clock.restore_minutes(10 * 60)
	await _wait(0.15)
	_check(life.status_counts()["traffic_limit"] == 5 and float(life.get("_bird_wait")) > 1.0, "the daytime profile and bird departures resume")


func _check_shop_hours(game: Node2D) -> void:
	var area: Node = game.get_node("AreaManager")
	var clock: Node = game.get_node("WorldClock")
	var shop: Control = game.get_node("UI/ScreenUI/ShopWindow")
	var dialogue: CanvasLayer = game.get_node("UI")
	var quests: Node = root.get_node("QuestManager")
	var wallet: Node = root.get_node("WalletManager")
	var sign: Label
	for door: Area2D in get_nodes_in_group("interior_door"):
		if door.get("interior_id") == "co_hoa_shop":
			sign = door.get("status_label")
			break
	_check(await area.teleport_player(Vector2(430, 211)), "reach Cô Hoa's outdoor counter")
	await _wait(0.12)
	clock.restore_minutes(719)
	await _tap_e()
	_check(shop.visible and sign != null and sign.text == "Mở cửa", "counter and sign show morning opening")
	await _wait(1.2)
	_check(clock.get_minutes() == 719, "an open checkout pauses the clock")
	shop.close_shop()
	clock.restore_minutes(720)
	_check(wallet.restore_balance(42000), "provide money for shop assertions")
	await _tap_e()
	var lines: Array = dialogue.get("dialogue_lines")
	_check(not shop.visible and sign != null and sign.text == "Nghỉ giữa ca", "counter closes for the midday break")
	_check(not lines.is_empty() and String(lines[0]).contains("13:30"), "closed counter tells the next opening time")
	_check(not shop.purchase_item("tra_da") and wallet.get_balance() == 42000, "closed shop cannot charge a regular purchase")
	dialogue.close_dialogue()
	await _wait(0.25)
	clock.restore_minutes(810)
	await _tap_e()
	_check(shop.visible and not shop.get("_buy_buttons")["tra_da"].disabled, "afternoon service reopens")
	shop.close_shop()
	clock.restore_minutes(1080)
	_check(quests.start_quest("buy_fish_sauce"), "set up the after-hours quest")
	await _tap_e()
	var buttons: Dictionary = shop.get("_buy_buttons")
	_check(shop.visible and buttons["tra_da"].disabled and not buttons["nuoc_mam"].disabled, "after-hours checkout offers the outstanding quest item")
	_check(not shop.purchase_item("tra_da") and wallet.get_balance() == 42000, "after-hours exception does not allow other purchases")
	_check(shop.purchase_item("nuoc_mam") and quests.get_objective_progress("buy_fish_sauce") == "has_fish_sauce", "quest can still progress after closing")
	_check(buttons["nuoc_mam"].disabled and not shop.purchase_item("nuoc_mam"), "after-hours exception ends once the quest item is bought")
	shop.close_shop()


func _check_resume(game: Node2D) -> void:
	var area: Node = game.get_node("AreaManager")
	var clock: Node = game.get_node("WorldClock")
	var customer: Area2D = game.get_node("NPC_KhachHang")
	var npcs: Node = area.get_node("NpcStreamer")
	_check(await area.teleport_player(Vector2(320, 304)), "leave the customer's streaming range")
	clock.restore_minutes(428)
	await _wait(0.25)
	_check(Vector2(npcs.positions["NPC_KhachHang"]).distance_to(CUSTOMER_STOP) < 1.0 and not customer.can_process(), "offscreen NPC reaches the same scheduled destination")
	_check(await area.teleport_player(Vector2(904, 255)), "return to the scheduled NPC")
	clock.restore_minutes(660)
	await _wait(1.1)
	var saved_at: Vector2 = customer.global_position
	_check(_save.save_game(), "save an NPC during the return walk")
	var snapshot: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	var saved: Dictionary = snapshot["world_changes"]["npcs"]["NPC_KhachHang"]
	var progress: float = float(saved.get("routine_progress", 0.0))
	_check(progress > 0.0 and progress < 1.0, "save retains fractional progress along the route")
	unload_current_scene()
	_check(_save.reload_save(), "read save with schedule state")
	if change_scene_to_file(MENU) != OK:
		_on_timeout()
		return
	await scene_changed
	var button: Button = current_scene.get("continue_button")
	button.pressed.emit()
	await scene_changed
	await _wait(0.2)
	game = current_scene as Node2D
	customer = game.get_node("NPC_KhachHang")
	_check(customer.global_position.distance_to(saved_at) < 12.0, "Continue restores the NPC along its route")
	_check(customer.global_position.distance_to(CUSTOMER_STOP) > saved_at.distance_to(CUSTOMER_STOP), "the NPC resumes walking after Continue")
	await _wait(8.7)
	_check(customer.global_position.distance_to(CUSTOMER_START) < 1.0, "NPC returns without double-applying the saved route offset")


func _check_market_poses(game: Node2D) -> void:
	var area: Node = game.get_node("AreaManager")
	var clock: Node = game.get_node("WorldClock")
	var dialogue: CanvasLayer = game.get_node("UI")
	var positions: Dictionary = area.get_node("NpcStreamer").positions
	_set_weather(area, clock, 0.0)
	for id: String in ["NPC_CoMai", "NPC_ChuBay", "NPC_CoHanh"]:
		clock.restore_minutes(420)
		await _wait(0.3)
		_check(await area.teleport_player(positions[id]), "approach " + id)
		await _wait(1.8)
		var actor: Area2D = game.get_node(id)
		var sprite: AnimatedSprite2D = actor.get_node("AnimatedSprite2D")
		var frames := sprite.sprite_frames
		_check(frames.get_animation_names().size() == 22, id + " loads all poses")
		sprite.play(&"idle_down")
		sprite.call("greet_customer")
		_check(sprite.animation.begins_with("wave_"), id + " waves")
		var lines: Array[String] = ["Chào cháu!"]
		dialogue.start_dialogue(actor.get("display_name"), lines)
		await _wait(0.12)
		_check(sprite.animation.begins_with("talk_"), id + " can talk during wave")
		dialogue.close_dialogue()
		await dialogue.dialogue_closed
		await process_frame
		await process_frame
		var scale_sprite: Sprite2D = actor.get("_scale_sprite")
		var stall := scale_sprite.global_position if scale_sprite else Vector2.ZERO
		for pose: StringName in [&"work", &"work_alt"]:
			sprite.set("_next_work_pose", pose)
			sprite.set("_work_wait", 0.0)
			await _wait(0.85)
			_check(sprite.animation == pose, id + " " + String(pose))
			if scale_sprite:
				_check(scale_sprite.frame == int(pose == &"work"), id + " weighing dial")
			await _wait(1.0)
		clock.restore_minutes(740)
		await _wait(2.0)
		_check(sprite.animation.begins_with("rest_"), id + " rests at lunch")
		if scale_sprite:
			_check(scale_sprite.global_position == stall, id + " leaves scale at stall")
		clock.restore_minutes(840)
		await _wait(2.0)
		_check(not sprite.animation.begins_with("rest_"), id + " resumes after lunch")


func _check_wildlife(game: Node2D) -> void:
	var area: Node = game.area_manager
	var wildlife: Node2D = area.get("_street_life").get_node("FieldWildlife")
	var clock: Node = game.get_node("WorldClock")
	wildlife.get("_rng").seed = 6412
	clock.restore_minutes(600)
	_set_weather(area, clock, 0.0)
	for stop: Vector2 in [Vector2(-578, -526), Vector2(408, -478)]:
		_check(await area.teleport_player(stop), "reach field or meadow")
		await _wait(3.0)
		var animals: Array = wildlife.get("_animals")
		var moved: Dictionary = {}
		var first := animals.duplicate()
		for sample in 18:
			await _wait(0.2)
			_check(animals.size() <= 5, "wildlife density cap")
			for animal in animals:
				_check(wildlife._suitable(animal.point), "stay on grass and rice")
				_check(area.region_at_world_position(animal.point) == area.region_at_world_position(stop), "stay in the current Region")
				if animal.rest <= 0.0 and animal.point != animal.origin:
					moved[animal.species] = true
		_check(moved.size() == 3, "butterflies, dragonflies and frogs all move")
		await _wait(17.5)
		_check(not animals.is_empty() and not animals.any(func(a): return a in first), "population renews after the original lifetimes")
	_set_weather(area, clock, 0.9)
	await _wait(1.2)
	var wet: Array = wildlife.get("_animals")
	_check(not wet.is_empty() and wet.size() <= 2 and wet.all(func(a): return a.species == 2), "only frogs remain in heavy rain")
	clock.restore_minutes(1260)
	_set_weather(area, clock, 0.0)
	await _wait(2.0)
	_check(wet.all(func(a): return a.species == 2), "no insect flights at night")
	_check(await area.teleport_player(Vector2(320, 304)), "return to the neighborhood")
	await _wait(0.2)
	_check(wet.is_empty(), "release wildlife in town")


func _set_weather(area: Node, clock: Node, rain: float) -> void:
	var weather: Node = area.get("_street_weather")
	weather.restore_save_data({
		"rain": rain, "rain_goal": rain, "wetness": rain,
		"wind": 10.0, "wind_goal": 10.0, "wind_wait": 8.0, "minutes_until_change": 200,
	}, clock.get_minutes())


func _tap_e() -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_E
	event.keycode = KEY_E
	event.pressed = true
	Input.parse_input_event(event)
	await _wait(0.12)
	event = InputEventKey.new()
	event.physical_keycode = KEY_E
	event.keycode = KEY_E
	Input.parse_input_event(event)
	await _wait(0.05)


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, true).timeout
	await physics_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error("Phase 8: " + message)


func _on_timeout() -> void:
	if not _finishing:
		push_error("Phase 8 smoke could not finish.")
		quit(2)
