extends Node
## Render presentation fixtures only. Never start, advance or claim a quest.
const GAME = preload("res://scenes/neighborhood_gameplay.tscn")
const STORY = preload("res://scripts/main_story_activity.gd")
const OUT := "res://docs/screenshots/mid_autumn/"
const YARD_IDS := ["shared_yard", "festival", "flags", "food", "game", "tuan"]

const LAYOUT = preload("res://scripts/festival_layout.gd")
const VIEWS := [
	["before", "Hiện trạng", 1140, 0],
	["preparation", "Chuẩn bị", 970, 0],
	["sunset", "Hoàng hôn", 1050, 6],
	["night", "Đêm hội", 1260, 6],
	["basic", "Cơ bản", 1140, 0],
	["enhanced", "Tăng cường", 1140, 3],
	["maximum", "Rực rỡ", 1140, 6],
	["lantern_parade", "Rước đèn", 1140, 6],
	["lion_dance", "Múa lân · vị trí đội trống", 1160, 6],
	["fireworks", "Pháo hoa · góc nhìn", 1190, 6],
	["group_photo", "Ảnh tập thể", 1200, 6],
	["after_party", "Sau tiệc · giả lập", 1230, 3],
	["lantern_start", "Thắp đèn cổng", 1087, 6],
	["lantern_middle", "Thắp đèn mái", 1103, 6],
	["lantern_lighting", "Thắp sáng quầy", 1119, 6],
	["rain_night", "Mưa đêm", 1260, 6],
	["reduced", "Giảm hiệu ứng", 1140, 6],
]
const ENTRANCE := Vector2(464, 613)
const CENTER := Vector2(464, 551)
const ZONES := [
	["Cổng chào", Vector2(321, 524), Vector2(87, 65)],
	["Bàn trà", Vector2(432, 565), Vector2(242, 65)],
	["Mâm cỗ", Vector2(491, 568), Vector2(393, 65)],
	["Quầy chè · bánh", Vector2(595, 573), Vector2(549, 65)],
	["Ô ăn quan", Vector2(405, 562), Vector2(87, 291)],
	["Sân lân · trống", LAYOUT.RING, Vector2(242, 291)],
	["Ảnh chung", LAYOUT.PHOTO_SPOT, Vector2(393, 291)],
	["Lối rước đèn", LAYOUT.PARADE[-1], Vector2(549, 291)],
]
var _game: Node2D
var _story: STORY
var _camera: Camera2D
var _hud := CanvasLayer.new()
var _title := Label.new()
var _guide := Control.new()
var _index := 0
var _zoom := false
var _tea_leaf := false
var _interactive := false
var _capturing := false
var _simple := false


func _ready() -> void:
	var profile := OS.get_environment("MYHOMETOWN_FESTIVAL_TEST_ROOT").replace("\\", "/").simplify_path()
	var directory := ProjectSettings.globalize_path("user://").replace("\\", "/").simplify_path()
	if not profile.get_file().begins_with("festival-test-") or not directory.begins_with(profile + "/") or SaveManager.has_save_file():
		_fail("Run tests/festival_visual_preview.py with a fresh isolated APPDATA.")
		return
	var args := OS.get_cmdline_user_args()
	var check := args.has("check")
	if DisplayServer.get_name() == "headless" and not check:
		_fail("Screenshots require a renderer. Use --check for headless validation.")
		return
	seed(320640)
	_game = GAME.instantiate()
	_game.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_game)
	await get_tree().create_timer(0.45).timeout
	_story = _game.get_node("QuestActivities/MainStory")
	_camera = _game.get_node("Player/Camera2D")
	_game.get_node("UI").hide()
	_game.world_clock.set_process(false)
	if not await _game.area_manager.teleport_player(ENTRANCE):
		_fail("Yard entrance blocked")
		return
	_game.interaction_manager.set_gameplay_input_locked(true)
	_game.get_node("QuestActivities").set_physics_process(false)
	# A lighting sample must not advance scheduled quests, expenses or weather.
	_game.world_clock.set_block_signals(true)
	await get_tree().create_timer(0.35).timeout
	_build_hud()
	if args.has("stress") or args.has("regions"):
		await _stress(args.has("regions"))
	elif args.has("benchmark"):
		for factor in [1, 2, 3]:
			get_window().size = Vector2i(640, 360) * int(factor)
			for index in [6, 15, 16, 11]:
				_select(index)
				await get_tree().create_timer(0.6).timeout
				await _sample_frames(VIEWS[index][0], 90)
		await _finish_preview()
	elif args.has("f4"):
		await _movie()
	elif check or args.has("capture"):
		await _batch(check)
	else:
		_select(6)
		_interactive = true


func _build_hud() -> void:
	add_child(_hud)
	_hud.layer = 100
	var keys := Label.new()
	keys.text = "← → Cảnh   R Giảm FX   T Món/cờ   G Sơ đồ   H Bảng   P Dừng   Z Phóng   S Chụp   Esc Thoát"
	_hud.add_child(_guide)
	_guide.hide()
	_guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not _guide.draw.is_connected(_draw_guide):
		_guide.draw.connect(_draw_guide)
	for label: Label in [_title, keys]:
		_hud.add_child(label)
		label.position = Vector2(10, 8 if label == _title else 328)
		label.add_theme_font_size_override("font_size", 12)
		label.add_theme_color_override("font_color", Color("#ffe4aa"))
		var paper := StyleBoxFlat.new()
		paper.bg_color = Color("#202234ee")
		paper.set_content_margin_all(5)
		label.add_theme_stylebox_override("normal", paper)


func _draw_guide() -> void:
	var font := ThemeDB.fallback_font
	var ink := Color("#212139")
	var gold := Color("#ffda8c")
	for zone: Array in ZONES:
		var p: Vector2 = (_game.get_canvas_transform() * zone[1]).round()
		var tag: Vector2 = zone[2]
		_guide.draw_line(tag, p, ink, 3)
		_guide.draw_line(tag, p, gold, 1)
		_guide.draw_circle(p, 4, ink)
		_guide.draw_circle(p, 2, gold)
		var box := Rect2(tag - Vector2(57, 12), Vector2(114, 24))
		_guide.draw_rect(box, ink)
		_guide.draw_rect(box, gold, false, 1)
		_guide.draw_string(font, box.position + Vector2(0, 16), zone[0], HORIZONTAL_ALIGNMENT_CENTER, 114, 12, gold)


func _select(index: int) -> void:
	_index = posmod(index, VIEWS.size())
	var view: Array = VIEWS[_index]
	var phase: String = view[0]
	var prep := phase == "preparation"
	var after := phase == "after_party"
	_game.world_clock.restore_minutes(view[2])
	var weather: Node = _game.area_manager._street_weather
	var state: Dictionary = weather.get_save_data()
	for key in ["rain", "rain_goal", "wetness"]:
		state[key] = 0.88 if phase == "rain_night" else 0.0
	state.minutes_until_change = 240
	weather.restore_save_data(state, view[2])
	_story.yard.reduced = _simple or phase == "reduced"
	var host: Area2D = _story.points["festival"]
	for id: String in YARD_IDS:
		var point: Area2D = _story.points[id]
		var shown := true
		match id:
			"tuan": shown = phase in ["group_photo", "after_party"]
			"game": shown = phase != "before"
			"festival": shown = not prep
			"flags", "food": shown = not after
		point.table_placed = true
		if id == "flags":
			point.set_station("leaf" if _tea_leaf else "sun")
		elif id == "food":
			point.set_station("tea" if _tea_leaf else "rice")
		point.present(shown, false, shown, shown)
	var invited: Array[String] = []
	if not prep and not after:
		invited.assign(["invite_lan", "invite_sau"])
	host.set_festival("shared", invited, false, false)
	if phase in ["basic", "enhanced", "maximum", "sunset", "lantern_start", "lantern_middle",
			"lantern_lighting", "rain_night", "reduced"]:
		phase = "night"
	_story.yard.present(_story.points, phase, view[3])
	# A paused preview can switch between two times without rebuilding the yard.
	_game.area_manager.set_festival_lanterns(_story.yard.lighting)
	_update_view()


func _update_view() -> void:
	var view: Array = VIEWS[_index]
	var center := CENTER
	if view[0] == "fireworks":
		center = Vector2(464, 366)
	elif view[0] in ["lion_dance", "lantern_parade", "group_photo"]:
		center.y += 23
	_camera.offset = center - ENTRANCE
	_camera.zoom = Vector2.ONE * (2 if _zoom or view[0] == "fireworks" else 1)
	_camera.force_update_scroll()
	_guide.queue_redraw()
	_title.text = "F3   %02d/%d    %s    ·    %02d:%02d    ·    %d/6%s%s" % [
		_index + 1, VIEWS.size(), view[1], view[2] / 60, view[2] % 60, view[3],
		"    FX ↓" if _story.yard.reduced else "", "    ‖" if get_tree().paused else ""]


func _input(event: InputEvent) -> void:
	if not _interactive or _capturing or not event is InputEventKey or not event.pressed or event.echo:
		return
	get_viewport().set_input_as_handled()
	match event.keycode:
		KEY_RIGHT: _select(_index + 1)
		KEY_LEFT: _select(_index - 1)
		KEY_R:
			_simple = not _simple
			_select(_index)
		KEY_T:
			_tea_leaf = not _tea_leaf
			_select(_index)
		KEY_H: _hud.visible = not _hud.visible
		KEY_G:
			_hud.show()
			_zoom = false
			_guide.visible = not _guide.visible
			_update_view()
		KEY_P:
			get_tree().paused = not get_tree().paused
			_update_view()
		KEY_Z:
			_guide.hide()
			_zoom = not _zoom
			_update_view()
		KEY_S:
			var file := "%s-%d" % [VIEWS[_index][0], Time.get_unix_time_from_system()]
			if not await _capture(file):
				push_error("Screenshot failed")
		KEY_ESCAPE: await _finish_preview()


func _capture(file: String, annotated := false) -> bool:
	_capturing = true
	var was_visible := _hud.visible
	_hud.visible = annotated
	await RenderingServer.frame_post_draw
	var shot := get_viewport().get_texture().get_image()
	_hud.visible = was_visible
	_capturing = false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	if file == "maximum":
		# Preserve the F2 frame on disk. Stack native frames with no resampling.
		var before := Image.new()
		if before.load_png_from_buffer(FileAccess.get_file_as_bytes(OUT + "f3_before.png")) != OK:
			return false
		if before.get_size() != shot.get_size():
			return false
		var both := Image.create_empty(640, 720, false, shot.get_format())
		before.convert(shot.get_format())
		both.blit_rect(before, Rect2i(0, 0, 640, 360), Vector2i.ZERO)
		both.blit_rect(shot, Rect2i(0, 0, 640, 360), Vector2i(0, 360))
		if both.save_png(OUT + "f3_before_after.png") != OK:
			return false
	return shot.get_size() == Vector2i(640, 360) and shot.save_png(OUT + file + ".png") == OK


func _batch(check: bool) -> void:
	if not _check_atlas():
		_fail("Atlas padding or pivot failed")
		return
	var quests := QuestManager.get_save_data()
	var cash := WalletManager.get_balance()
	var items := InventoryManager.get_all_items()
	var anchors: Dictionary = {}
	for id: String in YARD_IDS:
		anchors[id] = _story.points[id].position
	for i in VIEWS.size():
		_select(i)
		await get_tree().create_timer(0.1 if check else 0.55).timeout
		if not _check_lighting(VIEWS[i][0]):
			_fail("Lighting failed at " + VIEWS[i][0])
			return
		if not check and VIEWS[i][0] in ["basic", "enhanced", "maximum"]:
			# Match the same lull between acts for all three decoration tiers.
			_story.yard.show.time = 28.0
			await get_tree().process_frame
		if not check and i > 0 and not await _capture(VIEWS[i][0]):
			_fail("Capture failed at " + VIEWS[i][0])
			return
		if not check and VIEWS[i][0] in ["maximum", "rain_night", "reduced"]:
			await _sample_frames(VIEWS[i][0])
		if VIEWS[i][0] == "maximum" and not await _check_prompt(check):
			_fail("Sân chung prompt hidden")
			return
		if check and VIEWS[i][0] == "maximum" and not _check_dusk():
			_fail("Non-monotone light or different power after yard reload")
			return
		if VIEWS[i][0] == "maximum" and not await _check_tables(check):
			_fail("Food or flag variant failed")
			return
		if not check and VIEWS[i][0] == "maximum":
			_guide.show()
			if not await _capture("layout", true):
				_fail("Layout capture failed")
				return
			_guide.hide()
			_zoom = true
			_update_view()
			_camera.offset = Vector2(414, 549) - ENTRANCE
			_camera.force_update_scroll()
			if not await _capture("layout_detail"):
				_fail("Detail capture failed")
				return
			_camera.offset = Vector2(510, 552) - ENTRANCE
			_camera.force_update_scroll()
			if not await _capture("stall_detail"):
				_fail("Cart capture failed")
				return
			_zoom = false
			_update_view()
		for id: String in YARD_IDS:
			if _story.points[id].position != anchors[id]:
				_fail("Moved interaction " + id)
				return
		if _story.yard.visible != (i != 0) or _story.yard.tier != LAYOUT.decoration_tier(VIEWS[i][3]):
			_fail("Wrong layout " + VIEWS[i][0])
			return
		if quests != QuestManager.get_save_data() or cash != WalletManager.get_balance() or items != InventoryManager.get_all_items():
			_fail("Preview mutated progression")
			return
	for i in range(1, LAYOUT.PARADE.size()):
		var start: Vector2 = LAYOUT.PARADE[i - 1]
		var end: Vector2 = LAYOUT.PARADE[i]
		var count := ceili(start.distance_to(end))
		for step in count + 1:
			var sample := start.lerp(end, float(step) / count).round()
			if _game.area_manager.nearest_walkable_position(_game.player, sample, "neighborhood") != sample:
				_fail("Parade blocked at " + str(sample))
				return
	_interactive = true
	for key: Key in [KEY_P, KEY_RIGHT, KEY_H, KEY_Z]:
		_press(key)
	if not get_tree().paused or _index != 0 or _hud.visible or not _zoom:
		_fail("Paused controls or wraparound failed")
		return
	for key: Key in [KEY_G, KEY_LEFT, KEY_P]:
		_press(key)
	if get_tree().paused or _index != VIEWS.size() - 1 or not _guide.is_visible_in_tree() or _zoom:
		_fail("Guide or resume failed")
		return
	_interactive = false
	if not await _check_motion():
		_fail("F4 motion, pause or lifecycle")
		return
	print("Festival preview OK. ", VIEWS.size(), " views, unchanged anchors and progress, walkable parade.")
	print("Festival atlas OK. ", LAYOUT.ATLAS.data["sprites"].size(), " regions, both station variants.")
	await _finish_preview()


func _check_dusk() -> bool:
	var yard := _story.yard
	var clock: Node = _game.world_clock
	var details: Node = _game.area_manager._street_details
	var previous: Array[float] = []
	previous.resize(yard.lighting.sources.size())
	for minute in range(1050, 1261):
		clock.restore_minutes(minute)
		details._update_lights()
		for i in previous.size():
			var power: float = yard.lighting.sources[i].power
			if power < previous[i] or power > previous[i] + 0.22:
				return false
			previous[i] = power
		if minute == 1099:
			# Rebuild while the middle strand is only partly lit.
			yard.present(_story.points, "", 0)
			if details._festival != null:
				return false
			yard.present(_story.points, "night", 6)
			for i in previous.size():
				if not is_equal_approx(previous[i], yard.lighting.sources[i].power):
					return false
	_select(_index)
	print("Festival dusk OK. 211 minutes and mid-fade reload.")
	return true


func _check_prompt(check: bool) -> bool:
	var ui: CanvasLayer = _game.get_node("UI")
	var point: Area2D = _story.points["shared_yard"]
	var interaction: Node = _game.interaction_manager
	point.present(true, true, true, true)
	# Only the HUD check uses the normal follow camera. The elevated overview
	# would place the player's head under the fixed interaction prompt.
	_camera.offset = Vector2.ZERO
	_camera.force_update_scroll()
	ui.show()
	interaction.set_gameplay_input_locked(false)
	await get_tree().create_timer(0.3).timeout
	var ok: bool = interaction.can_interact_with(point) and interaction.interaction_prompt.visible
	if ok and not check:
		ok = await _capture("f3_hud")
	interaction.set_gameplay_input_locked(true)
	point.present(true, false, true, true)
	ui.hide()
	_update_view()
	return ok


func _check_lighting(view: String) -> bool:
	var details: Node = _game.area_manager._street_details
	var count := 0
	for source: Dictionary in details._active:
		if source.festival and source.kind != "moonlight":
			count += 1
	if details.effect_counts().lights > (7 if view == "reduced" else 9):
		return false
	var expected := {"before": 0, "preparation": 0, "sunset": 0, "lantern_start": 1,
		"lantern_middle": 4, "lantern_lighting": 6, "night": 6, "rain_night": 6,
		"basic": 4, "enhanced": 5, "maximum": 6, "reduced": 4}
	if count != expected.get(view, count):
		push_error("Unexpected festival lamp count %d" % count)
		return false
	var rig := _story.yard.lighting
	if not rig:
		return view in ["before", "preparation"]
	if view == "rain_night":
		return rig.reflections.size() >= 4 and details.reflected_light(Vector2(604, 597)).r > 0.9
	if view == "maximum":
		var moon: Color = details.reflected_light(Vector2(451, 624))
		var cart: Color = details.reflected_light(Vector2(594, 542))
		if moon.b <= moon.r or cart.r <= cart.b:
			return false
	return rig.reflections.is_empty()


func _sample_frames(view: String, count := 30) -> void:
	var samples: Array[float] = []
	var start := Time.get_ticks_usec()
	var previous := start
	var calls := 0
	var memory := 0.0
	var slow := 0
	for i in count:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		var ms := (now - previous) / 1000.0
		previous = now
		samples.append(ms)
		if ms > 33.333:
			slow += 1
		calls = maxi(calls, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		memory = maxf(memory, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0)
	samples.sort()
	print("Festival %s %s n=%d fps=%.1f p95=%.2f max=%.2f slow=%d calls=%d MiB=%.1f" % [
		get_window().size, view, count, 1000000.0 * count / (previous - start),
		samples[ceili(count * 0.95)-1], samples.back(), slow, calls, memory])


func _check_atlas() -> bool:
	var sheet := LAYOUT.SHEET.get_image()
	var index: Dictionary = LAYOUT.ATLAS.data
	var bounds := Rect2i(Vector2i.ZERO, sheet.get_size())
	var size := Vector2i(index["size"][0], index["size"][1])
	if size != bounds.size or sheet.has_mipmaps():
		push_error("Unexpected texture size %s or mipmaps" % bounds.size)
		return false
	var padding := int(index["padding"])
	for key: String in index["sprites"]:
		var entry: Array = index["sprites"][key]
		var rect := Rect2i(entry[0], entry[1], entry[2], entry[3])
		if not bounds.encloses(rect.grow(padding)) or int(entry[4]) != rect.size.x / 2:
			return false
		if entry[5] > rect.size.y or entry[5] <= 0:
			return false
		var opaque := sheet.get_region(rect.grow(padding)).get_used_rect()
		if not opaque.has_area() or not Rect2i(Vector2i.ONE * padding, rect.size).encloses(opaque):
			push_error("Bad margin on %s %s" % [key, opaque])
			return false
	return true


func _check_tables(check: bool) -> bool:
	for alt in [false, true]:
		_tea_leaf = alt
		_select(_index)
		var yard := _story.yard
		var title: Label = yard.get_node("GateTitle")
		if not Rect2(274, 528, 94, 22).encloses(title.get_rect()):
			push_error("Gate label outside plaque %s" % title.get_rect())
			return false
		if not yard.has_node("flags_leaf" if alt else "flags_sun") or yard.has_node("rice") == alt:
			return false
		if not check:
			yard.show.time = 28.0
			await get_tree().process_frame
			if alt and not await _capture("leaf_flags"):
				return false
			_camera.zoom = Vector2(4, 4)
			_camera.offset = Vector2(484, 554) - ENTRANCE
			_camera.force_update_scroll()
			if not await _capture("food_tea" if alt else "food_table"):
				return false
	_tea_leaf = false
	_select(_index)
	return true


func _press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	_input(event)


func _fail(message: String) -> void:
	push_error(message)
	get_tree().quit(1)


func _movie() -> void:
	_hud.hide()
	_zoom = true
	for index: int in [7,8,10,9,9]:
		_select(index)
		_camera.offset += Vector2(0, -3 if index != 9 else -124)
		_camera.force_update_scroll()
		for frame in (96 if index in [7,8] else 48):
			var file := ""
			if frame == (52 if index == 7 else 32):
				file = "f4_" + str(VIEWS[index][0]) + ("_reduced" if _simple else "")
			elif index == 8 and frame == 73:
				file = "f4_low"
			if file.is_empty():
				await RenderingServer.frame_post_draw
			elif not await _capture(file):
				_fail("F4 capture failed")
				return
		if index == 9:
			_simple = true
	_select(10)
	_camera.offset += Vector2(98,-18)
	_camera.force_update_scroll()
	if not await _capture("f4_stall"):
		_fail("Stall capture failed")
		return
	print("F4 preview complete.")
	_story.yard.present(_story.points, "", 0)
	await get_tree().process_frame
	_game.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	await _finish_preview()


func _check_motion() -> bool:
	_select(7)
	var yard := _story.yard
	var show := yard.show
	var initial := yard.get_child_count()
	var home: Vector2 = _game.player.global_position
	_game.player.global_position = yard.to_global(show._foot(0, 0) - Vector2(0, 6))
	show._process(0.05)
	_game.player.global_position = home
	if not show.blocked or show.march != 0:
		return false
	get_tree().paused = true
	var frozen := show.time
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().paused = false
	if show.time != frozen:
		return false
	for frame in 600:
		show._process(1.0 / 60)
		if show.blocked or show._foot(0, show.march).distance_to(show._foot(1, show.march)) < 24:
			return false
		if frame == 293 and show._foot(3, show.march) != LAYOUT.PARADE[-1]:
			return false
	if show._foot(0, show.march) != LAYOUT.PARADE[0]:
		return false
	for i in 3:
		yard.present(_story.points, "", 0)
		if yard.get_child_count() != 0 or yard.show != null:
			return false
		_select(7)
		if yard.get_child_count() != initial:
			return false
	_game.interaction_manager.set_gameplay_input_locked(false)
	if not await _game.area_manager.teleport_player(Vector2(2105, 255)):
		return false
	await get_tree().create_timer(0.6).timeout
	if yard.show != null or yard.get_child_count() != 0:
		return false
	if not await _game.area_manager.teleport_player(ENTRANCE):
		return false
	await get_tree().create_timer(0.6).timeout
	_select(7)
	if yard.get_child_count() != initial:
		return false
	print("F4 motion OK.")
	return true


func _stress(single_lap: bool) -> void:
	var area: Node = _game.area_manager
	var rooms: Node = area._interiors
	var player: Node2D = _game.get_node("Player")
	var regions := ["neighborhood", "cho", "bo_song", "ngoai_o", "canh_dong", "truong_hoc", "cong_vien", "trung_tam", "ben_xe"]
	var start := Time.get_ticks_msec()
	var lap := 0
	var times: Array[int] = []
	var ticks: Array[int] = [start]
	var sample := func() -> void:
		var now := Time.get_ticks_msec()
		times.append(now - ticks[0])
		ticks[0] = now
	if not get_tree().process_frame.is_connected(sample):
		get_tree().process_frame.connect(sample)
	_hud.hide()
	_game.get_node("UI").show()
	_game.interaction_manager.set_gameplay_input_locked(false)
	while Time.get_ticks_msec() - start < 900000:
		for id: String in regions + ["player_house", "co_hoa_shop", "maximum"]:
			var inside := id in ["player_house", "co_hoa_shop"]
			var target := ENTRANCE
			if id in regions:
				_select([1, 15, 2, 3][(regions.find(id) + lap) % 4])
				_camera.offset = Vector2.ZERO
				var center: Vector2 = area.region_origin(id) + Vector2(512, 400)
				if not await area.preload_outdoor_view(center):
					_fail("preload " + id)
					return
				target = area.nearest_walkable_position(player, center, id)
			elif inside:
				target = Vector2(112, 534) if id == "player_house" else Vector2(432, 176)
			if not await area.teleport_player(target):
				_fail("travel " + id)
				return
			if inside:
				await rooms._transition(id)
				if not rooms.is_inside():
					_fail(id)
					return
			if id == "maximum":
				await get_tree().create_timer(0.45).timeout
				_select(6)
				_camera.offset = Vector2.ZERO
			await get_tree().create_timer(2.6).timeout
			if id == "maximum" and (_story.yard.phase != "night" or _story.yard.tier != 2):
				_fail("Maximum disappeared")
				return
			if lap == 0 and not await _capture("qa_" + id):
				_fail("capture " + id)
				return
			if inside:
				await rooms._transition("")
			print("QA ", lap, " ", id, " ", Engine.get_frames_per_second(), " ", OS.get_static_memory_usage(), " ", get_tree().get_node_count(), " ", Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), " ", Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
		lap += 1
		if single_lap:
			break
	get_tree().process_frame.disconnect(sample)
	times.sort()
	print("STRESS ", lap, " ", Time.get_ticks_msec() - start, " ", times.size(), " ", times[times.size()/2], " ", times[int(times.size()*0.95)], " ", times.max())
	await _finish_preview()


func _finish_preview() -> void:
	_interactive = false
	_hud.hide()
	if _guide.draw.is_connected(_draw_guide):
		_guide.draw.disconnect(_draw_guide)
	if is_instance_valid(_game):
		_game.queue_free()
		await get_tree().process_frame
	await preload("res://tests/audio_cleanup.gd").drain(get_tree())
	get_tree().quit()
