extends SceneTree

const GAME := "res://scenes/neighborhood_gameplay.tscn"
const MENU := "res://MainMenu.tscn"
const SAVE := "user://savegame.json"
var _failures: int = 0
var _finishing: bool = false
var _save: Node
var _inventory: Node
var _wallet: Node
var _quests: Node
var _game: Node2D
var _life: Node2D
var _area: Node
var _clock: Node
var _player: CharacterBody2D


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var sandbox: String = OS.get_environment("MYHOMETOWN_PHASE10_TEST_ROOT").replace("\\", "/").trim_suffix("/")
	var user_dir: String = ProjectSettings.globalize_path("user://").replace("\\", "/")
	if not sandbox.contains("phase10-test-") or not user_dir.begins_with(sandbox + "/"):
		push_error("Phase 10 smoke requires an isolated user-data directory.")
		quit(2)
		return
	create_timer(180.0).timeout.connect(_on_timeout)
	_save = root.get_node("SaveManager")
	_inventory = root.get_node("InventoryManager")
	_wallet = root.get_node("WalletManager")
	_quests = root.get_node("QuestManager")
	_check(_save.begin_new_game(), "start in the isolated save slot")
	if change_scene_to_file(GAME) != OK:
		_on_timeout()
		return
	await scene_changed
	await _wait(0.18)
	_bind_game()
	if _life == null:
		_on_timeout()
		return
	await _check_jobs_and_food()
	await _check_neighbors_and_market()
	_check_legacy_festival()
	await _check_home()
	await _check_continue()
	_finishing = true
	unload_current_scene()
	for child: Node in root.get_node("AudioManager").get_children():
		if child is AudioStreamPlayer:
			child.stop()
	var drained_at: int = Time.get_ticks_msec() + 450
	while Time.get_ticks_msec() < drained_at:
		await process_frame
	print("Phase 10 smoke complete. Failures: ", _failures)
	quit(int(_failures > 0))


func _bind_game() -> void:
	_game = current_scene as Node2D
	_life = _game.get_node_or_null("LifeRpg")
	_area = _game.get_node_or_null("AreaManager")
	_clock = _game.get_node_or_null("WorldClock")
	_player = _game.get_node_or_null("Player") as CharacterBody2D


func _check_jobs_and_food() -> void:
	_check(_energy() == 100 and _clock.get_day() == 1 and _life.reputation() == 0, "new game starts with a clean day and full energy")
	_inventory.add_item("tra_da", 3)
	await _wait(0.1)
	await _tap(KEY_1)
	_check(_inventory.get_item_quantity("tra_da") == 3, "food is kept when energy is full")
	await _visit("board")
	var time_before: int = _clock.get_minutes()
	await _wait(1.15)
	_check(_clock.get_minutes() == time_before, "work board pauses the clock")
	_check(_disabled("Dọn công viên"), "community work requires reputation")
	_press("Giao bưu phẩm")
	_check(_energy() == 75 and _life.state.active_job == "delivery", "accepting a delivery costs energy once")
	var mid_job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	_check(mid_job["life"]["active_job"] == "delivery" and mid_job["life"]["energy"] == 75, "accepting an unfinished job autosaves its progress")
	_press("Ghim điểm")
	_check(_area.get("_map_data").get("waypoint") == _life.get("_points")["market_drop"].global_position, "job guidance uses the existing waypoint")
	await _tap(KEY_1)
	_check(_energy() == 75 and _inventory.get_item_quantity("tra_da") == 3, "no consumption before the animation completes")
	await _wait(1.6)
	_check(_energy() == 87 and _inventory.get_item_quantity("tra_da") == 2, "a hotbar drink restores energy")
	_inventory.add_item("banh_mi")
	await _wait(0.12)
	await _tap(KEY_F)
	_check(_inventory.has_item("banh_mi") and _energy() == 87, "quest bread is protected from food consumption")
	await _visit("market_drop")
	_press("Thực hiện")
	_check(_wallet.get_balance() == 18000 and _life.reputation() == 2, "delivery uses wallet and earns reputation")
	_check(_button("Thực hiện") == null, "turning in the delivery removes the reward button")
	await _tap(KEY_ESCAPE)
	await _visit("board")
	_check(_disabled("Giao bưu phẩm"), "completed work cannot be repeated on the same day")
	await _tap(KEY_ESCAPE)
	_check(_quests.start_quest("find_lost_cat"), "set up the completed legacy quest")
	_check(_quests.set_objective_progress("find_lost_cat", "following") and _quests.set_objective_progress("find_lost_cat", "returned"), "advance the legacy quest")
	_quests.set_ready_to_complete("find_lost_cat")
	_check(_quests.complete_quest("find_lost_cat") == 15000 and _life.reputation() == 7, "the original lost-cat reward includes the planned reputation")
	await _visit("board")
	_press("Dọn công viên")
	_check(_energy() == 52, "community job charges its own energy cost")
	await _tap(KEY_ESCAPE)
	await _visit("park_drop")
	_check(_button("Thực hiện") == null and _wallet.get_balance() == 18000, "park work must follow the two stops in order")
	await _tap(KEY_ESCAPE)
	await _visit("park_pickup")
	_press("Thực hiện")
	_check(_life.state.job_step == 1 and _wallet.get_balance() == 18000, "the first stop advances work without paying early")
	await _tap(KEY_ESCAPE)
	if not await _reload_game():
		return
	_check(_life.state.active_job == "cleanup" and _life.state.job_step == 1, "Continue restores a job between its two stops")
	await _visit("park_drop")
	_press("Thực hiện")
	_check(_wallet.get_balance() == 44000 and _life.reputation() == 10, "the second job pays at its last stop")
	await _tap(KEY_ESCAPE)


func _check_neighbors_and_market() -> void:
	_clock.restore_minutes(480)
	_check(await _area.teleport_player(Vector2(430, 211)), "reach Cô Hoa's outdoor counter")
	await _wait(0.15)
	await _tap(KEY_L)
	_press("Tặng trà đá")
	_check(_game.get_node("QuestActivities").memories.book.has("tea"), "Successful neighbor gift is a casual memory")
	_check(_life.affinity("NPC_CoHoa") == 3 and _inventory.get_item_quantity("tra_da") == 1, "gift consumes one drink and increases affinity")
	_check(_disabled("Đã tặng quà"), "a second gift on the same day is unavailable")
	await _tap(KEY_L)
	await _tap(KEY_E)
	var shop: Control = _game.get_node("UI/ScreenUI/ShopWindow")
	var balance: int = _wallet.get_balance()
	_check(shop.visible and shop.get("_price_labels")["tra_da"].text == _wallet.format_vnd(2400), "the shop displays the affinity price")
	_check(shop.purchase_item("tra_da") and _wallet.get_balance() == balance - 2400, "the price on checkout matches the display")
	shop.close_shop()

	_clock.restore_day(2)
	_clock.restore_minutes(479)
	await _visit("market_day")
	_check(_disabled("Mua bánh bao"), "market day respects the opening time")
	_press("Chờ đến 08")
	_check(_clock.get_minutes() == 480 and _clock.get_day() == 2, "waiting at the market advances to its event hour on the same day")
	balance = _wallet.get_balance()
	_press("Mua bánh bao")
	_press("Bán trà đá")
	_check(_inventory.has_item("banh_bao") and _inventory.get_item_quantity("tra_da") == 1, "market buy and sell update inventory")
	_check(_wallet.get_balance() == balance - 6500 + 1000, "market buy and sell update the same wallet")
	await _tap(KEY_ESCAPE)


func _check_legacy_festival() -> void:
	_clock.restore_day(3)
	_clock.restore_minutes(1079)
	_check(not _life.get("_points").has("lantern_night"), "No duplicate weekly stall during the story festival")
	# Recreate a claim from the retired weekly stall before saving and continuing.
	var legacy: Dictionary = _life.state.capture(3)
	legacy.last_lantern_day = 3
	legacy.reputation_bonus += 2
	_life.state.restore(legacy)
	if _inventory.can_add_item("banh_trung_thu"):
		_inventory.add_item("banh_trung_thu")
	else:
		_check(false, "Legacy mooncake fixture")


func _check_home() -> void:
	var balance: int = _wallet.get_balance()
	_check(await _area.teleport_player(Vector2(112, 534)), "approach the player house")
	await _wait(0.15)
	await _tap(KEY_E)
	await _wait(0.55)
	var interiors: Node = _area.get_node("Interiors")
	var room: Node2D = interiors.get("_room")
	_check(room != null, "enter the house through its existing door")
	if room == null:
		return
	await _use_room_spot(room, "StorageSpot")
	_check(_game.screen_ui.is_inventory_open(), "cabinet opens the home bag")
	_game.screen_ui._move(0, 5, false)
	_check(_inventory.slots[5].get("item_id") == "tra_da" and not _inventory.has_item("tra_da"), "deposit transfers the same item into storage")
	_game.screen_ui._move(5, 0, false)
	_check(_inventory.slots[5].is_empty() and _inventory.has_item("tra_da"), "withdraw transfers it back")
	_game.screen_ui._move(0, 5, false)
	await _tap(KEY_ESCAPE)
	_check(room.get_node("LampDesk").texture != null and room.has_node("HomeFurnishings"), "default furnishings")
	_check(not room.has_node("DecorSpot") and _wallet.get_balance() == balance, "no purchase point or charge")
	_check(room.get_node("Backdrop").material.get_shader_parameter("desk"), "lamp illuminates the room")

	await _use_room_spot(room, "RestSpot")
	_press("Ngủ đến sáng")
	_check(_energy() == 100 and _clock.get_day() == 4 and _clock.get_minutes() == 420, "sleep restores energy at seven the next day")


func _check_continue() -> void:
	_check(_save.save_game(), "write the Phase 10 state")
	var snapshot: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	var legacy: Dictionary = snapshot.duplicate(true)
	legacy.erase("life")
	var format: GDScript = load("res://scripts/save_format.gd")
	for flag in [false, true, null]:
		var old: Dictionary = snapshot.duplicate(true)
		if flag == null:
			old.life.erase("house_upgraded")
		else:
			old.life.house_upgraded = flag
		_check(format.is_valid(old), "accept previous furniture state")
		var restored := preload("res://scripts/life_state.gd").new()
		restored.restore(old.life)
		_check(restored.capture(4).house_upgraded, "furnished by default")
	_check(format.is_valid(legacy), "previous version-3 saves can omit the new data")
	var invalid: Dictionary = snapshot.duplicate(true)
	invalid["life"]["day"] = -1
	_check(not format.is_valid(invalid), "invalid life data is rejected before restore")
	if not await _reload_game():
		return
	_check(_area.is_player_indoors() and _clock.get_day() == 4 and _energy() == 100, "Continue resumes inside the house at the saved day")
	_check(_area.get_node("Interiors").get("_room").has_node("LampDesk") and _inventory.slots[5].get("item_id") == "tra_da", "Continue restores furnishings and storage")
	_check(_life.affinity("NPC_CoHoa") == 3 and _life.reputation() == 12, "Continue restores relationships and combines quest and bonus reputation")
	_check(_life.state.last_lantern_day == 3 and int(_life.state.finished_jobs.get("cleanup", 0)) == 1, "Continue preserves event claims and job history")
	_check(_inventory.get_item_quantity("banh_trung_thu") == 1, "Continue preserves exactly one legacy mooncake")
	_clock.restore_minutes(1439)
	await _wait(1.2)
	_check(_clock.get_day() == 5 and _clock.get_minutes() == 0, "midnight advances the saved calendar")
	var room: Node2D = _area.get_node("Interiors").get("_room")
	_player.global_position = room.to_global(Vector2(110, 175))
	await _wait(0.15)
	var before: float = _player.position.x
	_shift(true)
	Input.action_press("ui_right")
	const TICKS := 30
	for tick in TICKS:
		await physics_frame
	Input.action_release("ui_right")
	_shift(false)
	_check(_player.position.x - before > float(_player.get_script().SPEED) * float(TICKS) / Engine.physics_ticks_per_second and _energy() == 100 and _life.state.sprint_remainder > 0.0, "Short sprint is faster and accrues a fractional cost")
	await _check_movement_speed(room.to_global(Vector2(110, 175)))


func _check_movement_speed(origin: Vector2) -> void:
	_life.state.sprint_remainder = 0.0
	_life.record_sprint(191.0)
	_check(_energy() == 100, "No full point before 192 px")
	_life.record_sprint(1.0)
	_check(_energy() == 99, "Split sprint costs one point at 192 px")
	_life.record_sprint(384.0)
	_check(_energy() == 97, "Long sprint costs one point per six tiles")
	Input.action_press("ui_right")
	for lap: int in 6:
		_player.global_position = origin
		for tick: int in 40:
			await physics_frame
		_check(_player.global_position.x > origin.x + 55, "Walk a clear stretch")
	Input.action_release("ui_right")
	_check(_energy() == 97, "Walking beyond 320 px is free")
	var colors := {51: "#9ed65c", 50: "#f6d35c", 21: "#f6d35c", 20: "#ffa451", 1: "#ffa451", 0: "#ff7166"}
	for level: int in colors:
		_life._panel.set_energy(level)
		var fill: StyleBoxFlat = _life._panel._energy.get_theme_stylebox("fill")
		_check(fill.bg_color == Color(colors[level]), "Energy color at %d" % level)
	for shift: bool in [false, true]:
		_shift(shift)
		await physics_frame
		Input.action_press("ui_right")
		for energy: int in [100, 71, 70, 51, 50, 31, 30, 20, 6, 5, 1, 0]:
			_player.global_position = origin
			_life.state.energy = energy
			_life.state.sprint_remainder = 0.0
			var expected := 137.2 if shift and energy > 0 else 98.0
			await physics_frame
			var actual := _player.get_real_velocity().length()
			_check(absf(actual - expected) < 0.05, "Energy %d, Shift %s: expected %.2f px/s, got %.2f" % [energy, shift, expected, actual])
		Input.action_release("ui_right")
	_shift(false)
	await physics_frame
	_check(not _life.can_sprint(), "No sprint at zero energy")
	_check(_player.velocity.is_zero_approx() and _player.animated_sprite.speed_scale == 1.0, "Stopping restores idle animation speed")
	if _inventory.can_add_item("tra_da"):
		_inventory.add_item("tra_da")
	await _tap(KEY_1)
	await _wait(1.6)
	_check(_energy() == 12 and _life.can_sprint(), "Food enables sprint again")
	Input.action_press("ui_right")
	Input.action_press("ui_down")
	await physics_frame
	_check(absf(_player.get_real_velocity().length() - 98.0) < 0.05, "Diagonal walk stays at normal speed")
	Input.action_release("ui_down")
	Input.action_release("ui_right")


func _reload_game() -> bool:
	unload_current_scene()
	_check(_save.reload_save(), "reload the saved Life RPG state")
	if change_scene_to_file(MENU) != OK:
		_on_timeout()
		return false
	await scene_changed
	current_scene.get("continue_button").pressed.emit()
	await scene_changed
	await _wait(0.2)
	_bind_game()
	_check(_life != null, "continue into the gameplay scene")
	return _life != null


func _energy() -> int:
	return _life.state.energy


func _visit(id: String) -> void:
	var point: Area2D = _life.get("_points")[id]
	_check(await _area.teleport_player(point.global_position), id + " is reachable on the map")
	await _wait(0.17)
	await _tap(KEY_E)
	_check(_life.get("_current") == id, "E opens " + id)


func _use_room_spot(room: Node2D, name: String) -> void:
	_player.global_position = room.get_node(name).global_position
	await _wait(0.17)
	await _tap(KEY_E)


func _button(prefix: String) -> Button:
	for child: Node in _life.get("_panel").get("_actions").get_children():
		if child is Button and child.text.begins_with(prefix):
			return child
	return null


func _press(prefix: String) -> void:
	var button: Button = _button(prefix)
	if button == null or button.disabled:
		_check(false, "expected an enabled button for " + prefix)
		return
	button.pressed.emit()


func _disabled(prefix: String) -> bool:
	var button: Button = _button(prefix)
	return button != null and button.disabled


func _tap(key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = true
	Input.parse_input_event(event)
	await _wait(0.12)
	event = InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	Input.parse_input_event(event)
	await _wait(0.06)


func _shift(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_SHIFT
	event.keycode = KEY_SHIFT
	event.shift_pressed = pressed
	event.pressed = pressed
	Input.parse_input_event(event)


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, true).timeout
	await physics_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error("Phase 10: " + message)


func _on_timeout() -> void:
	if not _finishing:
		push_error("Phase 10 smoke could not finish.")
		quit(2)
