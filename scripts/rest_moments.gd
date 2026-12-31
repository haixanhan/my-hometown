extends Node2D

const EVENTS = preload("res://scripts/rest_events.gd")
const DB = preload("res://scripts/item_database.gd")
const ART = preload("res://scripts/rest_vignette.gd")
const REDUCED := "--reduced-fx"
var life: Node
var weather: Node
var street: Node
var book: RefCounted
var stage := ART.new()
var rng := RandomNumberGenerator.new()
var region := ""
var seat := Vector2.ZERO
var water := Vector2.INF
var start_day := 0
var initial_energy := 0
var last_food := "":
	set(value):
		last_food = value
		_meal_age = 0
var sitting := false
var reduced := OS.get_cmdline_user_args().has(REDUCED)
var _rolled := false
var _hud: Dictionary = {}
var _hint := Label.new()
var _time := Label.new()
var _bubble := Label.new()
var _drink := ""
var _sip := 0.0
var _slot := -1
var _pet := 0.0
var _idle := 0.0
var _poll := 0.0
var _meal_age := 0.0
var _cat_home := Vector2.ZERO
var _cat: Node2D
var _special := false
var _tuan: AnimatedSprite2D
var _hint_tick := 0.0


func setup(owner_life: Node) -> void:
	life = owner_life
	book = life.state.rest_book
	street = life._area._street_life
	weather = life._area._street_weather
	_cat = life.get_parent().lost_cat
	add_child(stage)
	stage.director = self
	stage.z_index = 10
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	for label: Label in [_hint, _time, _bubble]:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_font_size_override("font_size", 11)
		label.add_theme_color_override("font_color", Color("fff3d1"))
		label.add_theme_color_override("font_outline_color", Color("172f32"))
		label.add_theme_constant_override("outline_size", 3)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.hide()
		layer.add_child(label)
	var backdrop := StyleBoxFlat.new()
	backdrop.bg_color = Color("143234cc")
	backdrop.set_corner_radius_all(5)
	backdrop.content_margin_left = 6
	backdrop.content_margin_right = 6
	backdrop.content_margin_top = 3
	backdrop.content_margin_bottom = 3
	_bubble.add_theme_stylebox_override("normal", backdrop)
	_bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble.size.x = 210
	_bubble.max_lines_visible = 2
	# The original riverside seats are inland, beyond the width of the camera.
	_add_seat("river", Vector2(2480, -700), "bo_song")
	_add_seat("pier", Vector2(2512, -253), "bo_song")
	_add_seat("school", life._area.region_origin("truong_hoc") + Vector2(804, 632), "truong_hoc")
	_add_seat("cat", life._area.npc_map_position("NPC_BacTu") + Vector2(72, 52), "neighborhood")
	_add_seat("pho", life.pho.counter() + Vector2(-58, 24), "neighborhood")
	_add_seat("market", life._area.npc_map_position("NPC_CoMai") + Vector2(58, 32), "cho")


func _add_seat(id: String, at: Vector2, zone: String) -> void:
	if not at.is_finite():
		return
	var place: Vector2 = life._area.nearest_walkable_position(life._player, at, zone)
	if not place.is_finite() or not life._area.courier_clear(place + Vector2(0, 16)):
		return
	for other: Vector2 in life.orchard.benches.values():
		if place.distance_to(other) < 48:
			return
	life.orchard._spawn("bench_view_" + id, "Ngồi nghỉ", place)


func _water_near(at: Vector2) -> Vector2:
	var grid: Rect2i = life._area._world.cell_bounds
	var terrain: PackedByteArray = life._area._map_data.terrain
	var cell := Vector2i((at / 32.0).floor())
	for y in [0, -1, 1, -2, 2, -3, 3]:
		for x in range(1, 6):
			var p := cell + Vector2i(x, y)
			if not grid.has_point(p) or not grid.has_point(p + Vector2i(2, 0)):
				continue
			var i := (p.y - grid.position.y) * grid.size.x + p.x - grid.position.x
			if terrain[i] == 6 and terrain[i+1] == 6 and terrain[i+2] == 6:
				return Vector2(p * 32) + Vector2(48, 16)
	return Vector2.INF


func begin(at: Vector2) -> void:
	_stop_scene()
	sitting = true
	seat = at
	region = life._area.region_at_world_position(at)
	water = _water_near(at) if region == "bo_song" else Vector2.INF
	initial_energy = life.state.energy
	start_day = life._clock.get_day()
	_rolled = book.wait > 0
	_hud.clear()
	for node: Node in life._inventory_ui.get_children():
		if node is CanvasItem and node.name in ["QuestHUD","Minimap","Hotbar","TimeHUD","WalletHUD","LifePanel","QuestPanel","GameSettings"]:
			_hud[node] = node.modulate
	_hint.show()
	_refresh_hint()


func finish() -> void:
	if sitting and region == "neighborhood" and life.past != null:
		life.past.observe(4)
	sitting = false
	for node: CanvasItem in _hud:
		if is_instance_valid(node):
			node.modulate = _hud[node]
	_hud.clear()
	_time.hide()
	_hint.hide()
	_stop_scene()
	_drink = ""
	_sip = 0.0
	_pet = 0.0
	_idle = 0


func _stop_scene() -> void:
	if is_instance_valid(_tuan):
		_tuan.show()
		_tuan = null
	if _special:
		_cat._sprite.position = _cat_home
		_special = false
	_bubble.hide()
	stage.stop()


func _refresh_hint() -> void:
	var gamepad: bool = life._interaction.using_gamepad
	var button := PadControls.label(0) if gamepad else "E"
	var text := (PadControls.label(1) if gamepad else button) + " · Đứng dậy"
	if can_pet():
		text = button + " · Vuốt mèo    " + (PadControls.label(1) if gamepad else "Esc") + " · Đứng dậy"
	if _sip > 0:
		text = DB.get_definition(_drink).display_name + "    " + text
	elif _drink_slot() >= 0:
		text += "    " + (PadControls.label(2) if gamepad else str(_drink_slot()+1)) + " · Uống nước"
	if life.action.elapsed < 4 and life.action.recovered > 0:
		text += "    +%d NL" % life.action.recovered
	_hint.text = text
	_hint.reset_size()
	var size := get_viewport_rect().size
	_hint.position = Vector2((size.x - _hint.size.x) / 2, size.y - 24).round()
	_time.visible = life.action.elapsed >= 4
	var minute: int = life._clock.get_minutes()
	_time.text = "%02d:%02d" % [minute / 60, minute % 60]
	_time.reset_size()
	_time.position = Vector2((size.x - _time.size.x) / 2, 9).round()


func _drink_slot() -> int:
	if life.state.energy >= 100:
		return -1
	for i in InventoryManager.slots.size():
		if InventoryManager.slots[i].get("item_id") in ["tra_da", "nuoc_mia"]:
			return i
	return -1


func can_pet() -> bool:
	return stage.kind in ["cat", "sleepcat"] and stage.variant not in ["look","miss"] and stage.t >= 2 and stage.t < 9


func handle(event: InputEvent) -> bool:
	if event.is_action_pressed("interact") and can_pet():
		_pet = 0.85
		return true
	var index := -1
	if event is InputEventKey:
		var key: int = event.physical_keycode if event.physical_keycode else event.keycode
		if key >= KEY_1 and key <= KEY_5:
			index = key - KEY_1
	elif event is InputEventJoypadButton and event.button_index == JOY_BUTTON_X:
		index = _drink_slot()
	if index < 0 or index >= InventoryManager.slots.size():
		return false
	var item: String = InventoryManager.slots[index].get("item_id", "")
	if item in ["tra_da", "nuoc_mia"] and life.state.energy < 100 and _sip <= 0:
		_slot = index
		_drink = item
		_sip = 2.4
	return true


func advance(delta: float) -> void:
	var t: float = life.action.elapsed
	if t < 4.2:
		var opacity := 1.0 - (float(t >= 4) if reduced else smoothstep(2.0, 4.0, t))
		for node: CanvasItem in _hud:
			var tint: Color = _hud[node]
			node.modulate = Color(tint, tint.a * opacity)
	_pet = maxf(0, _pet - delta)
	if _sip > 0:
		var previous := _sip
		_sip = maxf(0, _sip - delta)
		if previous > 1.7 and _sip <= 1.7:
			if life.state.energy >= 100 or not InventoryManager.consume_slot(_slot, _drink):
				_sip = 0
			else:
				life.state.energy = mini(100, life.state.energy + int(DB.get_definition(_drink).energy))
				life._panel.set_energy(life.state.energy)
				if _drink=="nuoc_mia" and life.luck!=null:
					life.luck.chance("L06",.12)
				street.play.fx.sound("ice_clink", seat)
				SaveManager.save_game()
	var m: int = life._clock.get_minutes()
	if not _rolled and region == "truong_hoc" and m >= 990 and m < 1005 and book.available("dismissal", start_day):
		_rolled = true
		start_event("dismissal")
	if not _rolled and t >= 8:
		_rolled = true
		start_event(EVENTS.choose(self, rng.randi_range(0, 99)))
	_hint_tick -= delta
	if _hint_tick <= 0:
		_hint_tick = 0.1
		_refresh_hint()


func neighbor_near(id: String) -> bool:
	if id == "NPC_BacNam":
		return life.pho.counter().distance_to(seat) < 142 and life.state.pho.flags.has("welcome")
	var npc: Node2D = life.get_parent().get_node_or_null(id)
	if npc == null or not npc.is_visible_in_tree() or npc.global_position.distance_to(seat) > 160:
		return false
	if id == "NPC_BacTu":
		return QuestManager.get_quest_status("find_lost_cat") == 3
	if life.affinity(id) > 0:
		return true
	match id:
		"NPC_CoLan": return QuestManager.story.did("meet_lan")
		"NPC_BaSau": return QuestManager.story.did("meet_sau")
		"NPC_CoHoa": return QuestManager.get_quest_status("buy_fish_sauce") == 3
		"NPC_CoMai": return QuestManager.story.did("help_greens")
		"NPC_ChuBay": return QuestManager.story.did("help_fish")
	return false


func tuan_free() -> bool:
	if region != "neighborhood" or seat.distance_to(Vector2(447, 606)) > 160:
		return false
	var story: Node = life.get_parent().get_node("QuestActivities/MainStory")
	return not story.flow.meetings.guide.visible and story.flow.meetings.local_site.is_empty() and story.film == null


func start_event(id: String) -> void:
	_stop_scene()
	var day: int = life._clock.get_day()
	if not id.is_empty():
		stage.begin(id, seat)
	book.record(id, day)
	SaveManager.save_game()
	if id.is_empty():
		return
	if id == "cat" and QuestManager.get_quest_status("find_lost_cat") == 3 and _cat.is_visible_in_tree() and seat.distance_to(_cat.global_position) < 145:
		_special = true
		_cat_home = _cat._sprite.position
		stage.variant = "rub"
	if id in ["nap","tuan"]:
		var tuan: Node2D = life.get_parent().get_node("QuestActivities/MainStory").points.tuan
		for child: Node in tuan.get_children():
			if child is AnimatedSprite2D and child.is_visible_in_tree():
				_tuan = child
				stage.base = tuan.global_position - seat
				stage.path = Vector2.ZERO
				child.hide()
				break
	if id.begins_with("NPC_") and id != "NPC_BacNam":
		var actor: Node2D = life.get_parent().get_node_or_null(id)
		if actor:
			stage.speaker = actor.global_position - seat
			var sprite: Node = actor.get_node_or_null("AnimatedSprite2D")
			if sprite and sprite.has_method("greet_customer"):
				sprite.greet_customer()


func _process(delta: float) -> void:
	if life == null:
		return
	if book.wait > 0:
		book.wait = maxf(0, book.wait - delta)
	if not last_food.is_empty():
		_meal_age += delta
		if _meal_age > 120:
			last_food = ""
			_meal_age = 0
	if life._area.is_player_indoors():
		if sitting:
			life.action._end()
		elif not stage.kind.is_empty():
			_stop_scene()
		return
	if not sitting:
		_poll -= delta
		if _poll <= 0:
			_poll = 0.25
			_watch_street()
	if stage.kind.is_empty():
		return
	if not sitting and (life._interaction.is_gameplay_input_locked() or life._interaction.dialogue_open or seat.distance_to(life._player.global_position) > 295):
		_stop_scene()
		return
	stage.advance(delta)
	if _special:
		_cat._sprite.position = _cat_home + (seat + Vector2(13, 7) - _cat.global_position) * stage.visit_fraction()
	if stage.t >= stage.length:
		_stop_scene()
		return
	_bubble.visible = AudioManager.chatter and not stage.line.is_empty() and stage.t >= stage.speak_at and stage.t < stage.speak_at + 3.8
	if _bubble.visible:
		if _bubble.text != stage.line:
			_bubble.text = stage.line
			_bubble.size = Vector2(210, 0)
		var p := stage.get_global_transform_with_canvas() * stage.speaker
		var size := get_viewport_rect().size
		_bubble.position = Vector2(clampf(p.x - 105, 3, size.x - 213), clampf(p.y - 78, 26, size.y - 65)).round()


func _watch_street() -> void:
	if not stage.kind.is_empty() or life._interaction.is_gameplay_input_locked() or life._interaction.dialogue_open:
		_idle = 0
		return
	var player: CharacterBody2D = life._player
	var here: Vector2 = player.global_position
	var m: int = life._clock.get_minutes()
	var day: int = life._clock.get_day()
	var zone: String = life._area.region_at_world_position(here)
	if zone == "truong_hoc" and m >= 990 and m < 1005 and book.available("dismissal", day) and book.wait <= 0:
		seat = life._area.region_origin(zone) + Vector2(864,589)
		if here.distance_to(seat) < 205:
			region = zone
			start_event("dismissal")
			return
	_idle = _idle + 0.25 if player.velocity.length() < 1 else 0.0
	if _idle < 3 or book.wait > 0:
		return
	seat = here
	region = zone
	var sheltered: bool = weather.sheltered(here + Vector2(0,7)) or here.distance_to(life.pho.counter()) < 52 or here.distance_to(life._area.grocery_position()) < 55
	if sheltered and weather.rain_intensity() > 0.15 and book.available("drip", day):
		start_event("drip")
	elif _idle >= 8 and _idle < 8.25 and rng.randf() < 0.35:
		for id: String in EVENTS.NEIGHBORS:
			if neighbor_near(id) and book.available(id, day):
				start_event(id)
				return


func draw_player(c: Node2D, pos: Vector2, frames: SpriteFrames) -> void:
	var t: float = life.action.elapsed
	var motion := 0.0 if reduced else t
	var face := &"idle_down"
	if not reduced and t > 4 and fmod(t, 9.0) > 7.4:
		face = &"idle_left" if int(t/9)%2 == 0 else &"idle_right"
	var top := frames.get_frame_texture(face, int(t*3) % frames.get_frame_count(face))
	var shoulder := roundf(2 * (1 - smoothstep(0, 1.2, t))) if not reduced else 0.0
	c.draw_texture_rect_region(top, Rect2(pos + Vector2(-20,-30-shoulder), Vector2(40,28)), Rect2(0,0,40,28))
	for x in [-6, 1]:
		var foot := pos + Vector2(x, 3 + roundf(sin(motion*4)*signi(x)))
		c.draw_rect(Rect2(pos + Vector2(x,-3), Vector2(5,7)), Color("#3a5063"))
		c.draw_rect(Rect2(foot, Vector2(6,3)), Color("#222536"))
		c.draw_rect(Rect2(foot + Vector2.DOWN, Vector2(5,1)), Color("#d5d6bd"))
	if _pet > 0:
		c._arm(pos + Vector2(6,-11), pos + Vector2(14 + sin(_pet*12)*3, -2))
	elif _sip > 0:
		var hand := pos + Vector2(7, -5 - absf(sin(_sip * PI / 1.2)) * 10)
		c._arm(pos + Vector2(6,-9), hand)
		c.draw_texture_rect(load(DB.get_definition(_drink).icon_path), Rect2(hand - Vector2(6,7), Vector2(12,12)), false)
	elif stage.kind in ["drip", "rain"]:
		c._arm(pos + Vector2(5,-10), pos + Vector2(17,-8))
