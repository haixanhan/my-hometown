extends "res://tests/main_story_smoke.gd"

# Input-driven walk. Use a fresh APPDATA matching MYHOMETOWN_WALK_ROOT.
# MYHOMETOWN_ROUTE: main, market, or resume. Never use --fixed-fps for timing.
# Optional -- --mixed holds Shift for the first 256 px of each 1,024 px on footpaths.
const CELL := 8
const ITEMS = preload("res://scripts/item_database.gd")
const KEYS: Array[StringName] = [&"ui_right", &"ui_left", &"ui_down", &"ui_up"]

var _grid := AStarGrid2D.new()
var _distance: float = 0.0
var _reverse: float = 0.0
var _edges: Dictionary = {}
var _cat_wait: int = 0
var _side_ms: int = 0
var _maps: int = 0
var _route: String
var _travel_meals := 0
var _mixed := false
var _sprint_distance := 0.0
var _earned := 0
var _report: FileAccess
var _text_ms := 0
var _film_ms := 0


func _run() -> void:
	var sandbox: String = OS.get_environment("MYHOMETOWN_WALK_ROOT").replace("\\", "/").trim_suffix("/")
	var directory: String = ProjectSettings.globalize_path("user://").replace("\\", "/")
	_route = OS.get_environment("MYHOMETOWN_ROUTE")
	_mixed = "--mixed" in OS.get_cmdline_user_args()
	# Run the main route without buying food. Keep the shopping check on side routes.
	_travel_meals = 0 if _route == "main" else 4
	if not sandbox.contains("pacing-test-") or not directory.begins_with(sandbox + "/") or FileAccess.file_exists(SAVE) or _route not in ["main", "market", "resume"]:
		push_error("Use an isolated, empty pacing-test- profile and a known route.")
		quit(2)
		return
	_report = FileAccess.open(sandbox.path_join("metrics.txt"), FileAccess.WRITE)
	create_timer(960.0).timeout.connect(func() -> void: quit(2))
	_save = root.get_node("SaveManager")
	_quests = root.get_node("QuestManager")
	await process_frame
	if current_scene == null:
		await _menu()
	await _wait(0.3)
	_check(current_scene.scene_file_path == MENU and current_scene.new_game_button.has_focus(), "Chơi mới is focused.")
	_started = Time.get_ticks_msec()
	_mark("new " + _route + " " + DisplayServer.get_name())
	await _enter_game()
	_mark("ready")
	_build_grid()
	_mark("grid")
	var play := _route != "market"
	var assignment := "serve" if _route == "main" else "self_serve"
	for iteration: int in 80:
		var progress: Dictionary = _state.current()
		if progress.is_empty() or _failures > 0:
			break
		var chapter: int = progress["quest"]["chapter"]
		if _chapter != chapter:
			_chapter = chapter
			_mark("chapter %d" % chapter)
			if chapter == 3 and _route == "resume":
				await _key(KEY_M)
				var map: Control = _game.get_node("UI/ScreenUI/WorldMap")
				_check(map.visible, "The map opens after Continue.")
				await _key(KEY_M)
				_check(not map.visible, "The map closes before walking.")
		if progress.has("legacy"):
			await _legacy(progress["legacy"])
			_check(_quests.get_quest_status(progress["legacy"]) == 3, "Finish " + progress["legacy"])
			_mark(progress["legacy"])
			continue
		var steps: Array = progress["steps"]
		var step: Dictionary = steps.front()
		if step["id"] == "meet_lan" and steps.size() == 2:
			step = steps[1]
		if step["id"] == "help_greens" and steps.size() == 3:
			# Finish at Mai's stall to ask about the recipe without another trip.
			step = steps.back() if _route == "main" else steps[1]
		# From Xóm Vườn, take the western field-to-school trail or the riverside branch.
		if step["id"] == "photo_school" and (_route != "main" or steps.size() == 3):
			step = steps.back()
		if step["id"] == "letter_garden" and play:
			step = steps.back()
		if step["id"] == "prep_flags" and play:
			step = steps.back()
		if _route != "main" and step["id"] in ["market_arrival", "help_fish"]:
			await _parcel(step["id"] == "market_arrival")
		if step.id == "start_festival":
			await _festival()
		else:
			await _visit(step, assignment, play)
		_check(_state.did(step["id"]), "Finish " + step["id"])
		_mark(step["id"])
		if _route == "resume" and step["id"] == "take_photo":
			var before: Dictionary = _state.capture()
			_mark("reload")
			await _menu()
			await _wait(0.3)
			_check(current_scene.continue_button.has_focus(), "Continue available.")
			await _enter_game()
			_check(_state.capture() == before, "Continue keeps the chapter.")
			_mark("resumed")
	_check(_state.current().is_empty() and _state.response("theme") == assignment, "Keep stall assignment.")
	_check(_state.response("join_festival") == ("play" if play else "share"), "After-party activity.")
	_check(_quests.slice.status("q04") == (0 if _route == "main" else 3), "Parcel status.")
	var wallet: Node = root.get_node("WalletManager")
	var meals := _travel_meals * int(ITEMS.get_definition("banh_bao")["price"])
	var energy: int = _game.player.life_rpg.state.energy
	_mark("energy=%d travel_meals=%d sprint_px=%d" % [energy, _travel_meals, _sprint_distance])
	if _mixed and _route == "main":
		_check(_sprint_distance > 0.22 * _distance and _sprint_distance < 0.28 * _distance, "Run about one quarter of the route")
		_check(energy == 100 - floori(_sprint_distance / 192.0), "Only sprint distance costs energy on the main route")
	var expected := _earned + 45000 + (0 if _route == "main" else 27000) - meals
	_check(wallet.get_balance() == expected, "Core, parcel and board payments.")
	if not _failures:
		await _board()
		await _choose("Nhận thưởng · Đêm Rằm")
		await _key(KEY_ESCAPE)
		_check(_quests.festival.did("fest_14") and wallet.get_balance() == expected + 20000, "Manual festival reward.")
	_check(not _game.interaction_manager.is_gameplay_input_locked(), "Free play.")
	_mark("end failures=%d" % _failures)
	unload_current_scene()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(int(_failures > 0))


func _enter_game() -> void:
	await _key(KEY_ENTER)
	if current_scene == null or current_scene.scene_file_path == MENU:
		await scene_changed
	await _bind_game()
	_game.get_node("UI").typewriter_enabled = true
	var map: Control = _game.get_node("UI/ScreenUI/WorldMap")
	map.visibility_changed.connect(func() -> void:
		if map.visible:
			_maps += 1
	)


func _mark(label: String) -> void:
	var row: String = "%d ms | %d px | reverse %d px | cat %d ms | side %d ms | maps %d | %s" % [
		Time.get_ticks_msec() - _started, _distance, _reverse, _cat_wait, _side_ms, _maps, label]
	row += " | text %d ms | film %d ms" % [_text_ms, _film_ms]
	_report.store_line(row)
	_report.flush()
	print(row)


func _record_motion(previous: Vector2) -> void:
	var current: Vector2 = _game.player.global_position
	_distance += previous.distance_to(current)
	if Input.is_physical_key_pressed(KEY_SHIFT):
		_sprint_distance += previous.distance_to(current)
	var a := Vector2i((previous / 16.0).floor())
	var b := Vector2i((current / 16.0).floor())
	if a != b:
		if _edges.has(Vector4i(b.x, b.y, a.x, a.y)):
			_reverse += Vector2(a - b).length() * 16.0
		_edges[Vector4i(a.x, a.y, b.x, b.y)] = true


func _activate(button: Button) -> void:
	if button == null or button.disabled:
		_check(false, "Missing or disabled button.")
		return
	await process_frame
	button.grab_focus()
	await process_frame
	await _key(KEY_ENTER)


func _choose(label: String) -> void:
	var button: Button = _button(label)
	if button == null:
		_mark("missing " + label)
	await _activate(button)


func _parcel(accept: bool) -> void:
	var start: int = Time.get_ticks_msec()
	if accept:
		await _npc("NPC_CoHoa")
		await _key(KEY_J)
		await _choose("Chuyến hàng ra chợ")
		await _choose("Nhận nhiệm vụ")
	else:
		await _go(_activities.get("_points")["fish_stall"].global_position)
		await _key(KEY_E)
		await _choose("Giao kiện hàng")
		await _choose("Nhận thưởng")
	if not String(_activities.get("_view")).is_empty():
		await _key(KEY_ESCAPE)
	_side_ms += Time.get_ticks_msec() - start
	_mark("parcel")


func _point(id: String) -> void:
	var point: Area2D = _story.points[id]
	for offset: Vector2 in [Vector2.ZERO, Vector2(0, 14), Vector2(-14, 0), Vector2(14, 0)]:
		var target: Vector2 = point.global_position + offset
		if offset != Vector2.ZERO and _grid.is_point_solid(_sample(target)):
			continue
		await _go(target)
		if _game.interaction_manager.can_interact_with(point):
			await _key(KEY_E)
			_check(_activities.get("_selected") == id, "Open " + id)
			return
		_mark("adjust " + id + " prompt=" + str(_game.interaction_manager.get_prompt_target()))
	_check(false, "No prompt for " + id)


func _board() -> void:
	await _key(KEY_J)
	await _choose("Trung thu · Bảng Chuẩn bị")


func _festival() -> void:
	var fest: RefCounted = _quests.festival
	for quest: Dictionary in fest.quests:
		if quest.id == "fest_14" or (quest.type == "P" and _route == "main"):
			continue
		if _failures:
			return
		var start := Time.get_ticks_msec()
		await _board()
		await _choose("Nhận · " + quest.title)
		await _key(KEY_ESCAPE)
		for step: Dictionary in quest.steps:
			if fest.pending_step(quest.id).get("id") != step.id:
				_check(step.id in _state.notes, "Only skip a heard story")
				continue
			if _failures:
				return
			if _activities.get("_selected") != step.target:
				await _point(step.target)
			var label: String = step.get("action", "")
			if step.has("options"):
				var pick: Dictionary = step.options.back() if _route == "market" else step.options.front()
				for option: Dictionary in step.options:
					if step.get("answer", "") == option.id:
						pick = option
				_earned -= int(pick.get("cost", 0))
				label = pick.label
			await _choose(label)
			_mark(step.id)
		await _board()
		await _choose("Nhận thưởng · " + quest.title)
		_check(fest.did(quest.id), "Claim " + quest.id)
		_earned += int(quest.reward_money)
		await _key(KEY_ESCAPE)
		if quest.type == "P":
			_side_ms += Time.get_ticks_msec() - start
		_mark(quest.id)
	_check(fest.can_open() and fest.sparkle() == (0 if _route == "main" else 6), "All pillars and correct tier")
	await _point("festival")
	await _choose("Xem Bảng Chuẩn bị")
	await _choose("Đã đủ mọi thứ")
	var wait_label := "Đợi tới 19 giờ" if _game.world_clock.get_minutes() < 19 * 60 else "Đợi thêm 30 phút"
	await _choose(wait_label if _route == "market" else "Khai hội ngay")
	_mark("film")
	var start_ms := Time.get_ticks_msec()
	var stages: Array[int] = []
	while _story.film != null:
		if _story.film.stage == 5 and _story.film.photo.scene.countdown < 0:
			await _key(KEY_SPACE)
		if not stages.has(_story.film.stage):
			stages.append(_story.film.stage)
		await process_frame
	_film_ms = Time.get_ticks_msec() - start_ms
	var expected := [0, 1, 4, 5] if _game.get_node("LifeRpg").reputation() < 20 else [0, 1, 2, 3, 4, 5]
	_check(stages == expected, "Festival scenes follow reputation")
	_check(fest.response("open_party") == ("later" if _route == "market" else "now"), "Opening time")
	_check(fest.party_done, "Group photo completes party")
	_mark("party_done")


func _visit(step: Dictionary, assignment: String, play: bool) -> void:
	if _activities.get("_selected") != step["target"]:
		await _point(step["target"])
	if step["id"] == "read_welcome":
		_mark("first interaction")
	if step["id"] == "market_arrival":
		_check(_detail().contains("Giao kiện") == (_route != "main"), "Only carrying a parcel prompts a fish stall visit.")
	if step.has("tray"):
		await _choose(step["title"])
		for i: int in 3:
			for n: int in int(step["tray"][i]):
				await _choose(["Thêm lá", "Thêm xôi", "Thêm đậu"][i])
	var label: String = step["action"]
	if step.has("options"):
		var choice: String = step.get("answer", step["options"][0]["id"])
		if step["id"] == "theme":
			choice = assignment
		if step["id"] == "join_festival":
			choice = "play" if play else "share"
		for option: Dictionary in step["options"]:
			if option["id"] == choice:
				label = option["label"]
	if step.id == "park_tuan":
		label = "Nhận lời tìm mèo ngay cùng Tuấn"
	await _choose(label)
	if step["id"] == "join_festival":
		if play:
			for move: Array in [["2 · 2", "phải"], ["5 · 2", "trái"], ["3 · 4", "phải"]]:
				await _choose(move[0])
				await _choose("Rải sang " + move[1])
		else:
			await _choose("Nửa đĩa")
			await _choose("Xôi thêm đậu")
		await _choose("Trở lại ngày hội")
	if step["id"] == "closing":
		_check(_detail().contains("Chú Bảy") == (_route != "main"), "Parcel delivery affects the ending.")
		await _choose("Tiếp tục chơi")


func _finish_dialogue() -> void:
	var dialog: Node = _game.get_node("UI")
	for iteration: int in 18:
		if not dialog.dialogue_active:
			return
		var waiting := Time.get_ticks_msec()
		while dialog.dialogue_active and dialog.dialogue_text.visible_ratio < 1.0:
			await process_frame
		_text_ms += Time.get_ticks_msec() - waiting
		await _key(KEY_E)
		if dialog.closing_dialogue:
			await _wait(0.28)


func _build_grid() -> void:
	var bounds: Rect2 = _area.outdoor_bounds()
	var body: CollisionShape2D = _game.player.get_node("CollisionShape2D")
	var size: Vector2 = body.shape.size
	var footprint := Rect2(body.position - size / 2.0, size).grow(3.0)
	_grid.region = Rect2i(Vector2i(bounds.position) / CELL, Vector2i(bounds.size) / CELL)
	_grid.cell_size = Vector2(CELL, CELL)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for y: int in range(_grid.region.position.y, _grid.region.end.y):
		for x: int in range(_grid.region.position.x, _grid.region.end.x):
			var tile := Vector2i(x, y)
			_grid.set_point_solid(tile, not _area._is_walkable(Vector2(tile * CELL), footprint))


func _go(position: Vector2) -> void:
	await _walk_to(position, 15.0)


func _walk_to(position: Vector2, tolerance: float) -> void:
	var start: Vector2 = _game.player.global_position
	var path: PackedVector2Array = _grid.get_point_path(_sample(start), _sample(position))
	_check(not path.is_empty(), "Physical walking route from %s to %s" % [start, position])
	var running := false
	for target: Vector2 in path:
		if _mixed:
			var sprint := fposmod(_distance, 1024.0) < 256.0
			if sprint != running:
				_hold_shift(sprint)
				running = sprint
		# Eat from the hotbar on long trips, including after Continue.
		if _game.player.life_rpg.state.energy <= 66 and _game.screen_ui.get_selected_item_id() == "banh_bao":
			await _key(KEY_1 + _game.screen_ui.get_selected_hotbar_index())
			await create_timer(2.05).timeout
			_mark("meal")
		for step: int in 12:
			var delta: Vector2 = target - _game.player.global_position
			if delta.length() < 3.8:
				break
			if absf(delta.x) > 2.1:
				Input.action_press(KEYS[0] if delta.x > 0 else KEYS[1])
			if absf(delta.y) > 2.1:
				Input.action_press(KEYS[2] if delta.y > 0 else KEYS[3])
			var previous: Vector2 = _game.player.global_position
			await physics_frame
			_record_motion(previous)
			for action: StringName in KEYS:
				Input.action_release(action)
	if running:
		_hold_shift(false)
	_check(_game.player.global_position.distance_to(position) < tolerance, "Reach physical position %s (at %s)" % [position, _game.player.global_position])
	await _wait(0.13)


func _sample(position: Vector2) -> Vector2i:
	var center := Vector2i((position / float(CELL)).round())
	var best: Vector2i = center
	var distance: float = INF
	for y: int in range(center.y - 2, center.y + 3):
		for x: int in range(center.x - 2, center.x + 3):
			var tile := Vector2i(x, y)
			if _grid.is_in_boundsv(tile) and not _grid.is_point_solid(tile):
				var metric: float = position.distance_squared_to(Vector2(tile * CELL))
				if metric < distance:
					distance = metric
					best = tile
	return best


func _legacy(id: String) -> void:
	if id == SAUCE:
		await _talk("NPC_BaSau")
		await _npc("NPC_CoHoa")
		await _key(KEY_E)
		var shop: Control = _game.get_node("UI/ScreenUI/ShopWindow")
		await _activate(shop.get("_buy_buttons")["nuoc_mam"])
		for i in _travel_meals:
			await _activate(shop.get("_buy_buttons")["banh_bao"])
		_check(root.get_node("InventoryManager").get_item_quantity("banh_bao") == _travel_meals, "Check food for the walk.")
		await _key(KEY_ESCAPE)
		await _talk("NPC_BaSau")
		return
	if id != CAT:
		await _talk("NPC_CoLan")
		await _talk("NPC_KhachHang")
		return
	if _quests.get_quest_status(id) == 0:
		await _talk("NPC_BacTu")
	var cat: CharacterBody2D = _game.lost_cat
	# Approach from inside the loop, then cut across the bend during a burst.
	await _go(cat.global_position.move_toward(_story.points["park"].global_position, 96.0))
	var running := false
	for frame: int in 1600:
		if _game.interaction_manager.get_prompt_target() == cat.interaction_area:
			await _key(KEY_E)
			await _finish_dialogue()
			if cat.is_following:
				break
		var target := cat.global_position
		var burst: float = cat.get("_burst_left")
		if burst > 0.0:
			var lead := minf(160.0, burst * cat.get_script().FLEE_SPEED)
			target = cat._sample_route(cat.get("_route_offset") + lead * cat.get("_route_direction"))
		var delta: Vector2 = target - _game.player.global_position
		var sprint := burst > 0.0 or delta.length() < 100.0
		if running != sprint:
			_hold_shift(sprint)
			running = sprint
		if absf(delta.x) > 4:
			Input.action_press(KEYS[0] if delta.x > 0 else KEYS[1])
		if absf(delta.y) > 4:
			Input.action_press(KEYS[2] if delta.y > 0 else KEYS[3])
		var previous: Vector2 = _game.player.global_position
		await physics_frame
		_record_motion(previous)
		for action: StringName in KEYS:
			Input.action_release(action)
	_hold_shift(false)
	_check(cat.is_following, "Physically caught the cat.")
	await _go(_game.get_node("NPC_BacTu").position + Vector2(0, 24))
	var waiting: int = Time.get_ticks_msec()
	for frame: int in 170:
		if _quests.get_quest_status(CAT) == 2:
			break
		await physics_frame
	_cat_wait += Time.get_ticks_msec() - waiting
	await _talk("NPC_BacTu")


func _hold_shift(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_SHIFT
	event.physical_keycode = KEY_SHIFT
	event.shift_pressed = pressed
	event.pressed = pressed
	Input.parse_input_event(event)


func _npc(id: String) -> void:
	for offset: Vector2 in [Vector2(0, 10), Vector2(0, 10), Vector2(-12, 0), Vector2(12, 0), Vector2(0, -9)]:
		var base: Vector2 = _area.npc_map_position(id)
		var position: Vector2 = _area.nearest_walkable_position(_game.player, base + offset, _area.region_at_world_position(base))
		await _walk_to(position, 30.0)
		var candidate: Area2D = _game.interaction_manager.get_prompt_target()
		if candidate != null and candidate.name == id:
			return
