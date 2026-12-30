extends SceneTree

const GAME := "res://scenes/neighborhood_gameplay.tscn"
const SAVE := "user://savegame.json"
const BREAD := "deliver_bread"
const CAT := "find_lost_cat"
const SAUCE := "buy_fish_sauce"
const ACTIVE := 1
const READY := 2
const COMPLETED := 3

var _failures: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _check_cat_animation(cat: CharacterBody2D) -> void:
	var sprite: AnimatedSprite2D = cat.get_node("AnimatedSprite2D")
	var directions: Array[String] = ["e", "se", "s", "sw", "w", "nw", "n", "ne"]
	var before: Dictionary = cat.get_save_data()
	for i in directions.size():
		var heading := Vector2.from_angle(i * TAU / 8.0)
		for speed: float in [77.0, 176.0]:
			var prefix := "walk_" if speed == 77.0 else "run_"
			var seen := {}
			for step in 30:
				cat._update_sprite(heading * speed / 60.0, 1.0 / 60.0)
				seen[sprite.frame] = true
			_check(sprite.animation == StringName(prefix + directions[i]) and seen.size() == 8, "cat stride " + prefix + directions[i])
		cat._update_sprite(Vector2.ZERO, 0.1)
		_check(sprite.animation == StringName("idle_" + directions[i]), "cat faces last direction")
		cat._update_sprite(Vector2.ZERO, 2.0)
		_check(sprite.animation == StringName("wag_" + directions[i]), "cat wags tail")
		cat._update_sprite(Vector2.ZERO, 1.0)
		_check(sprite.animation == StringName("sit_" + directions[i]), "cat sits")
	_check(before == cat.get_save_data(), "cat poses leave quest save intact")


func _run() -> void:
	var sandbox_root: String = OS.get_environment("MYHOMETOWN_PHASE1_TEST_ROOT").replace("\\", "/").trim_suffix("/")
	var user_dir: String = ProjectSettings.globalize_path("user://").replace("\\", "/")
	if not sandbox_root.contains("phase1-test-") or not user_dir.begins_with(sandbox_root + "/"):
		push_error("Phase 1 smoke requires an isolated user-data directory.")
		quit(2)
		return

	create_timer(25.0).timeout.connect(_on_timeout)
	var save: Node = root.get_node("SaveManager")
	var quests: Node = root.get_node("QuestManager")
	var wallet: Node = root.get_node("WalletManager")
	var inventory: Node = root.get_node("InventoryManager")
	_check(save.begin_new_game(), "start isolated new game")
	var game: Node2D = await _load_game()
	var player: CharacterBody2D = game.get_node("Player")
	var cat: CharacterBody2D = game.get_node("LostCat")
	_check_cat_animation(cat)
	var area: Node = game.get_node("AreaManager")
	var camera: Camera2D = player.get_node("Camera2D")
	var weather: Node = area.get("_street_weather")
	var life: Node = area.get("_street_life")
	var clock: Node = game.get_node("WorldClock")
	var radar: Control = game.get_node("UI/ScreenUI/Minimap")
	var material: ShaderMaterial = radar.get("_material")
	var radar_texture: Texture2D = material.get_shader_parameter("map_texture")
	_check(player.position == Vector2(320, 304), "new-game spawn")
	_check(clock.get_minutes() == 420, "new-game time")
	var bounds: Rect2 = area.outdoor_bounds()
	_check(camera.limit_left == bounds.position.x and camera.limit_top == bounds.position.y and camera.limit_right == bounds.end.x, "world camera extent")
	_check(radar_texture.get_size() == bounds.size / 32.0, "world radar texture")
	_check(radar.get("_npcs").size() == 8 and radar.get("_entrances").has(Vector2(1536, 256)), "radar world symbols include the market seam")
	_check(radar.get("_npcs")["NPC_CoMai"] == Vector2(1712, 134), "market NPC offset")
	await _check_bread(game, quests, wallet, inventory)
	await _check_fish_sauce(game, quests, wallet, inventory)

	var bac_tu: Node2D = game.get_node("NPC_BacTu")
	bac_tu.start_conversation()
	await _close_dialogue(game)
	_check(await area.teleport_player(cat.global_position), "approach the quest cat in the park")
	await physics_frame
	await physics_frame
	await process_frame
	cat.interact_with_cat()
	await _close_dialogue(game)
	_check(quests.get_objective_progress(CAT) == "following" and cat.get("is_following"), "cat follow starts")

	clock.restore_minutes(19 * 60)
	weather.set("_rain_goal", 0.8)
	weather.set("_rain", 0.8)
	var ambient: RefCounted = life.get("_actors")[0]
	player.position = Vector2(1430, 255)
	cat.position = Vector2(1393, 255)
	# Sprint to exercise the cat's running animation in both directions.
	_shift(true)
	Input.action_press("ui_right")
	await create_timer(145.0 / player.get_script().SPRINT_SPEED).timeout
	_check(cat.get_node("AnimatedSprite2D").animation == &"run_e", "cat runs east with player")
	Input.action_release("ui_right")
	await create_timer(0.6).timeout
	_check(player.position.x > 1536 and player.position.x < 1630, "walked east across seam")
	_check(cat.position.x > 1536 and cat.get("is_following"), "cat walked east across seam")
	_check(area.get_current_area_id() == "cho" and radar.get("_area_title") != "Khu phố", "market region and radar label")
	_check(material.get_shader_parameter("map_texture") == radar_texture, "no radar rebuild at seam")
	_check(ambient in life.get("_actors"), "ambient actor survives crossing")
	_check(float(weather.get("_rain")) > 0.6 and clock.get_minutes() > 19 * 60, "weather and time continue")
	_check(camera.limit_right == bounds.end.x and camera.limit_top == bounds.position.y, "camera bounds remain continuous")

	Input.action_press("ui_left")
	await create_timer(145.0 / player.get_script().SPRINT_SPEED).timeout
	_check(cat.get_node("AnimatedSprite2D").animation == &"run_w", "cat runs west with player")
	Input.action_release("ui_left")
	_shift(false)
	await create_timer(0.45).timeout
	_check(player.position.x < 1536 and player.position.x > 1300, "walked west across seam")
	_check(cat.position.x < 1536 and cat.get("is_following"), "cat walked west across seam")
	_check(area.get_current_area_id() == "neighborhood", "returned to neighborhood")

	# The lower street reaches the east boundary but is deliberately not a seam.
	player.position = Vector2(1505, 674)
	Input.action_press("ui_right")
	await create_timer(0.38).timeout
	Input.action_release("ui_right")
	_check(player.position.x < 1536, "closed lower street keeps its perimeter collision")

	# Store independent Region coordinates while a following cat trails the player.
	player.position = Vector2(1561, 255)
	cat.position = Vector2(1514, 255)
	player.set_facing("right")
	inventory.add_item("tra_da")
	game.get_node("UI/ScreenUI").set_selected_hotbar_index(3)
	_check(save.save_game(), "wrote v2 save")
	var fixture: Dictionary = _read_save()
	_check(fixture["version"] == 3 and fixture["area_id"] == "cho", "wrote v3 for current region")
	_check(fixture["player_position"] == {"x": 1561.0, "y": 255.0}, "market player uses world coordinates")
	_check(fixture["cat"]["area_id"] == "neighborhood" and fixture["cat"]["position"] == {"x": 1514.0, "y": 255.0}, "cat saved independently")
	_check(FileAccess.file_exists("user://savegame.json.bak"), "previous save kept in backup")
	unload_current_scene()
	fixture["version"] = 2
	fixture["player_position"] = {"x": 25, "y": 351}
	for key: String in ["world_id", "location_type", "weather", "world_changes", "world_map"]:
		fixture.erase(key)
	_write_fixture(fixture)
	_check(save.reload_save(), "read v2 independently located actors")
	_check(change_scene_to_file("res://MainMenu.tscn") == OK, "open main menu")
	await scene_changed
	var continue_button: Button = current_scene.get("continue_button")
	_check(not continue_button.disabled, "main menu recognizes existing v2 save")
	continue_button.pressed.emit()
	await scene_changed
	await physics_frame
	await physics_frame
	game = current_scene
	player = game.get_node("Player")
	cat = game.get_node("LostCat")
	bac_tu = game.get_node("NPC_BacTu")
	_check(player.position == Vector2(1561, 255) and player.get("last_facing") == &"right", "restored player exact world position and facing")
	_check(cat.position.distance_to(Vector2(1514, 255)) < 10.0 and cat.get("is_following"), "restored trailing cat and objective")
	_check(game.get_node("UI/ScreenUI").get_selected_hotbar_index() == 3, "restored hotbar selection")
	_check(abs(int(game.get_node("WorldClock").get_minutes()) - int(fixture["time_minutes"])) <= 1, "restored time")
	_check(inventory.get_item_quantity("tra_da") == 1, "restored inventory")
	_check(wallet.get_balance() == 10000 and quests.get_quest_status(SAUCE) == COMPLETED, "restored wallet and quest")

	_check(await game.get_node("AreaManager").teleport_player(bac_tu.position + Vector2(0, 32)), "preloaded Bác Tư return area")
	cat.position = bac_tu.position + Vector2(20, 24)
	await create_timer(0.15).timeout
	_check(quests.get_quest_status(CAT) == READY and not cat.get("is_following"), "returned cat through Bác Tư ReturnArea")
	bac_tu.start_conversation()
	await _close_dialogue(game)
	_check(quests.get_quest_status(CAT) == COMPLETED and wallet.get_balance() == 25000, "cat reward")
	bac_tu.start_conversation()
	await _close_dialogue(game)
	_check(wallet.get_balance() == 25000, "cat reward cannot be repeated")

	unload_current_scene()
	fixture["version"] = 1
	fixture.erase("area_id")
	fixture.erase("player_facing")
	fixture.erase("time_minutes")
	fixture["player_position"] = {"x": 112, "y": 112}
	fixture["cat"].erase("area_id")
	fixture["cat"]["position"] = {"x": 560, "y": 112}
	fixture["cat"]["is_following"] = false
	_write_fixture(fixture)
	var original_v1: PackedByteArray = FileAccess.get_file_as_bytes(SAVE)
	_check(save.reload_save(), "read v1")
	game = await _load_game()
	player = game.get_node("Player")
	cat = game.get_node("LostCat")
	_check(player.position != Vector2(112, 112) and cat.position != Vector2(560, 112), "relocated both blocked v1 coordinates")
	_check(game.get_node("AreaManager").get_current_area_id() == "neighborhood" and wallet.get_balance() == 10000, "v1 region and balance")
	_check(quests.get_objective_progress(CAT) == "following", "v1 objective preserved")
	_check(game.get_node("WorldClock").get_minutes() == 420, "v1 without time uses 07:00")
	unload_current_scene()
	_check(FileAccess.get_file_as_bytes(SAVE + ".v1.bak") == original_v1, "v1 archive preserves original bytes")
	fixture["version"] = 2
	fixture["area_id"] = "unknown_region"
	fixture["cat"]["area_id"] = "neighborhood"
	_write_fixture(fixture)
	var incompatible: String = FileAccess.get_file_as_string(SAVE)
	_check(not save.reload_save(), "reject unknown-region fixture")
	_check(change_scene_to_file(GAME) == OK, "attempt unknown-region load")
	await scene_changed
	for index in range(4):
		await process_frame
	_check(current_scene.scene_file_path == "res://MainMenu.tscn" and not save.save_game(), "failed load leaves gameplay inactive")
	_check(FileAccess.get_file_as_string(SAVE) == incompatible, "failed load preserved original save")
	var file: FileAccess = FileAccess.open(SAVE, FileAccess.WRITE)
	file.store_string("{invalid")
	file.close()
	_check(save.reload_save() and save.is_using_backup(), "malformed save recovers from a valid backup")
	_check(FileAccess.get_file_as_string(SAVE) == "{invalid", "malformed save left intact")
	unload_current_scene()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	print("Phase 1 smoke complete. Failures: ", _failures)
	quit(int(_failures > 0))


func _shift(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_SHIFT
	event.keycode = KEY_SHIFT
	event.shift_pressed = pressed
	event.pressed = pressed
	Input.parse_input_event(event)


func _check_bread(game: Node2D, quests: Node, wallet: Node, inventory: Node) -> void:
	var lan: Node = game.get_node("NPC_CoLan")
	var customer: Node = game.get_node("NPC_KhachHang")
	var item_db: GDScript = load("res://scripts/item_database.gd")
	var stack: int = item_db.get_definition("tra_da")["max_stack"]
	inventory.add_item("tra_da", stack * 5)
	lan.start_conversation()
	_check(bool(game.get_node("UI").get("dialogue_active")), "full inventory dialogue opened")
	await _close_dialogue(game)
	_check(quests.get_quest_status(BREAD) == ACTIVE and inventory.has_item("banh_mi"), "bread has separate quest storage even with a full hotbar")
	var shop: Control = game.get_node("UI/ScreenUI/ShopWindow")
	wallet.restore_balance(15000)
	shop.open_shop()
	_check(not shop.purchase_item("nuoc_mia") and wallet.get_balance() == 15000, "full inventory purchase leaves balance intact")
	shop.close_shop()
	wallet.restore_balance(0)
	inventory.remove_item("tra_da", stack * 5)
	_check(quests.get_quest_status(BREAD) == ACTIVE and inventory.has_item("banh_mi"), "bread issued")
	customer.start_conversation()
	await _close_dialogue(game)
	_check(quests.get_quest_status(BREAD) == COMPLETED and wallet.get_balance()==20000 and not inventory.has_item("banh_mi"), "customer pays on delivery")
	lan.start_conversation()
	await _close_dialogue(game)
	_check(quests.get_quest_status(BREAD) == COMPLETED and wallet.get_balance() == 20000, "bread paid")
	lan.start_conversation()
	await _close_dialogue(game)
	_check(wallet.get_balance() == 20000, "bread reward cannot be repeated")


func _check_fish_sauce(game: Node2D, quests: Node, wallet: Node, inventory: Node) -> void:
	var ba_sau: Node = game.get_node("NPC_BaSau")
	var shop: Control = game.get_node("UI/ScreenUI/ShopWindow")
	wallet.restore_balance(0)
	shop.open_shop()
	_check(not shop.purchase_item("tra_da") and wallet.get_balance() == 0, "insufficient money leaves balance intact")
	shop.close_shop()
	ba_sau.start_conversation()
	await _close_dialogue(game)
	_check(wallet.get_balance() == 25000 and quests.get_objective_progress(SAUCE) == "need_fish_sauce", "advance paid")
	shop.open_shop()
	_check(not shop.purchase_item("tra_da") and wallet.get_balance() == 25000, "shop protects advance")
	_check(shop.purchase_item("nuoc_mam") and wallet.get_balance() == 0, "fish sauce purchase")
	shop.close_shop()
	_check(quests.get_objective_progress(SAUCE) == "has_fish_sauce", "purchase advances objective")
	ba_sau.start_conversation()
	await _close_dialogue(game)
	_check(quests.get_quest_status(SAUCE) == COMPLETED and wallet.get_balance() == 10000, "fish sauce reward")
	_check(not inventory.has_item("nuoc_mam"), "fish sauce delivered")
	ba_sau.start_conversation()
	await _close_dialogue(game)
	_check(wallet.get_balance() == 10000, "fish sauce reward cannot be repeated")


func _load_game() -> Node2D:
	_check(change_scene_to_file(GAME) == OK, "change to gameplay")
	await scene_changed
	await physics_frame
	await physics_frame
	return current_scene as Node2D


func _close_dialogue(game: Node2D) -> void:
	var dialogue: Node = game.get_node("UI")
	dialogue.close_dialogue()
	await create_timer(0.3).timeout


func _read_save() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(SAVE))


func _write_fixture(fixture: Dictionary) -> void:
	var file: FileAccess = FileAccess.open(SAVE, FileAccess.WRITE)
	file.store_string(JSON.stringify(fixture))
	file.close()


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error("Phase 1: " + message)


func _on_timeout() -> void:
	push_error("Phase 1 smoke timed out.")
	quit(2)
