extends CanvasLayer
## Only presentation time advances. SaveManager always sees the real clock and player.
const YARD = preload("res://scripts/festival_layout.gd")
const FESTIVAL = preload("res://scripts/festival_state.gd")
const TUAN_LINES := [
	"Tuấn cười. «Được ngồi ăn cùng cả xóm thế này là vui rồi!»",
	"Tuấn reo lên. «Nghe kìa, đội lân tới rồi! Cậu ra xem với tớ đi!»",
	"Tuấn nói khẽ. «Tớ chưa thấy khu mình đón Trung thu đẹp thế này. Cảm ơn cậu nhé!»",
]
const PHASES := ["sunset", "banquet", "lantern_parade", "lion_dance", "fireworks", "group_photo"]
const TITLES := ["Thắp đèn", "Mâm cỗ chung", "Rước đèn", "Múa lân", "Điều ước dưới trăng", "Một Góc Phố Nhỏ"]
const LENGTH := [4.0, 7.9, 5.6, 6.4, 6.0, 5.0]
const WISHES := ["Mãi bên nhau", "Bình yên cho xóm", "Theo đuổi ước mơ"]
const REPLIES := ["Tuấn cười. «Sang năm lại ngồi cùng bàn nhé!»", "«Ừ, mong nhà nào cũng sáng đèn.»", "«Khi nào làm được, nhớ về đây kể tớ nghe!»"]
const PHOTO = preload("res://scripts/festival_photo.gd")
var photo: PHOTO
var stage := -1
var elapsed := 0.0
var choice := 0
var hits := 0
var _beat := 0.4
var skipped := false
var _last_beat := -1
var _confirmed := false
var _done := false
var _game: Node2D
var _story: Node2D
var _camera: Camera2D
var _offset: Vector2
var _zoom: Vector2
var _ui: CanvasLayer
var _hud_visible: bool
var _player_visible: bool
var _paused: bool
var _title: Label
var _line: Label
var _tier: int
var _score: int
var _program: int
var _stages: Array[int] = [0, 1, 2, 3, 4, 5]
var _index := -1
var _guest_positions: Dictionary = {}


func begin(game: Node2D, story: Node2D) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 90
	_game = game
	_story = story
	_camera = game.player.get_node("Camera2D")
	_ui = game.get_node("UI")
	_offset = _camera.offset
	_zoom = _camera.zoom
	_hud_visible = _ui.visible
	_player_visible = game.player.visible
	_paused = get_tree().paused
	_score = story.festival.sparkle()
	_program = story.festival.program
	if _program == FESTIVAL.Program.BASIC:
		_stages = [0, 1, 4, 5]
	_tier = story.yard.decoration_tier(_score)
	choice = maxi(0, story.festival.WISHES.find(story.festival.wish))
	_game.interaction_manager.set_gameplay_input_locked(true)
	_ui.hide()
	game.player.hide()
	get_tree().paused = true
	_title = _caption(0, 30, 15, Color("#ffdc84"))
	_line = _caption(320, 40, 12, Color("#fff2cf"))
	_next()


func _caption(y: int, height: int, size: int, color: Color) -> Label:
	var bar := ColorRect.new()
	bar.position.y = y
	bar.size = Vector2(640, height)
	bar.color = Color("#170f26ed")
	add_child(bar)
	var label := Label.new()
	bar.add_child(label)
	label.size = bar.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


func _scene_title(caption: String) -> String:
	return "%02d / %02d     %s" % [_index + 1, _stages.size(), caption]


func _next() -> void:
	_index += 1
	elapsed = 0
	if _index == _stages.size():
		_restore()
		_story.end_party(_story.festival.WISHES[choice])
		queue_free()
		return
	stage = _stages[_index]
	var yard: YARD = _story.yard
	var scene: String = PHASES[stage]
	if stage == 4 and _program != FESTIVAL.Program.FIREWORKS:
		scene = "moonlight"
	yard.present(_story.points, scene, _score, _program)
	var center := Vector2(450, 559)
	_camera.zoom = Vector2.ONE * 1.65
	if stage == 1:
		center = Vector2(465, 583)
		_camera.zoom = Vector2.ONE * 1.83
	elif stage == 4:
		center = Vector2(464, 366)
		_camera.zoom = Vector2.ONE * 2
	elif stage == 5:
		center = Vector2(465, 583)
		_camera.zoom = Vector2.ONE * 1.83
	_camera.offset = yard.to_global(center) - _game.player.global_position
	_camera.force_update_scroll()
	_title.text = "✦   %s   ✦" % TITLES[stage] if stage == 5 else _scene_title(TITLES[stage])
	var fest: RefCounted = _story.festival
	var state: RefCounted = _story.state
	match stage:
		0:
			_line.text = "%s   ·   Rực rỡ %d/6   ·   %s" % [FESTIVAL.PROGRAM_NAMES[_program], _score, "Ba dây đèn" if fest.response("hang_lanterns") == "three" else "Đèn đã lên rồi!"]
			for guest: AnimatedSprite2D in _story.points.festival._guests.values():
				_guest_positions[guest] = guest.position
		1:
			var dish := "ấm trà" if state.response("prep_food") == "tea" else "mâm xôi"
			var role := "Tuấn bưng từng phần." if state.response("theme") == "serve" else "Mời cả xóm tự lấy nhé!"
			var serving := "chung quầy" if fest.response("stall_peace") == "merge" else "cùng bày món"
			_line.text = "Bà Sáu và Cô Mận %s bên %s. %s" % [serving, dish, role]
			if _game.player.life_rpg.state.fishing.gift > 0:
				_line.text = "Bà Sáu gọi sang bàn bên. «Chú Bảy chiên cá giòn quá, ăn nóng đi mấy đứa!»"
		2:
			_line.text = "Đèn ông sao đi trước, cả xóm cùng theo sau!"
			if fest.response("children_lanterns") == "teach":
				_line.text = "«Đèn tụi con tự làm đấy! Nhìn ngôi sao bằng %s kìa!»" % ("tre" if fest.response("repair_star") == "bamboo" else "giấy bóng")
			yard.show.procession = true
		3:
			_beat = 0.32 if fest.response("lion_practice") == "fast" else 0.4
			yard.show.beat_period = _beat
			_drum_hint()
		4:
			_wish_text()
		5:
			photo = PHOTO.new()
			add_child(photo)
			_title.get_parent().hide()
			_line.get_parent().hide()
			photo.begin(_story, _game.player.life_rpg.state, _game.interaction_manager.using_gamepad, _camera)
	yard.show.add_cinematic_hero()
	_game.world_clock.preview_festival_light(1050 if stage == 0 else 1140)
	_game.area_manager.set_festival_lanterns(yard.lighting)


func _drum_hint() -> void:
	var key := PadControls.label(0) if PadControls.active else "E"
	var cancel := PadControls.label(1) if PadControls.active else "Esc"
	var action := key + "  ·  Gõ theo trống" if hits == 0 else "Theo nhịp trống   ·   %d nhịp đúng" % hits
	_line.text = action + "      " + cancel + "  ·  Chỉ xem"


func _wish_text() -> void:
	var key := PadControls.label(0) if PadControls.active else "E"
	_line.text = REPLIES[choice] if _confirmed else "◀    %s    ▶      %s  ·  Gửi lời ước" % [WISHES[choice],key]


func _input(event: InputEvent) -> void:
	PadControls.observe(event)
	if stage == 5 and not _done and event.is_pressed():
		photo.control(event)
		get_viewport().set_input_as_handled()
		return
	if _done or not event.is_pressed() or event.is_echo():
		return
	var accept := event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")
	if stage == 3 and not skipped:
		if event.is_action_pressed("ui_cancel"):
			skipped = true
			_line.text = "Tuấn đỡ đầu lân. Chú Bảy giữ nhịp cho cả đội."
		elif accept:
			var beat := roundi(elapsed / _beat)
			if beat != _last_beat and absf(elapsed - beat * _beat) <= 0.13:
				_last_beat = beat
				hits += 1
		if not skipped:
			_drum_hint()
	elif stage == 4 and not _confirmed:
		if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
			choice = posmod(choice + (1 if event.is_action_pressed("ui_right") else -1), 3)
		elif accept:
			_confirmed = true
		_wish_text()
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _done or stage < 0:
		return
	elapsed += delta
	if stage == 5:
		_story.yard.show._process(delta)
		if photo.advance(delta):
			if not _story.festival.party_done and photo.photo != null:
				_story.get_parent().memories.stage_portrait(photo.photo)
			_next()
		return
	if stage in [1, 2] and elapsed >= 2.4 and elapsed - delta < 2.4 and not _story.festival.party_done:
		_game.player.life_rpg.memory_event.emit(PHASES[stage], "")
	var yard: YARD = _story.yard
	if stage == 0:
		_game.world_clock.preview_festival_light(lerpf(1050, 1140, minf(1, elapsed/3.5)))
		_game.area_manager.set_festival_lanterns(yard.lighting)
		for guest: AnimatedSprite2D in _guest_positions:
			var p: Vector2 = _guest_positions[guest]
			guest.position = p + Vector2(signf(p.x)*roundf(24*(1-smoothstep(absf(p.x)*0.01, 3.4, elapsed))),0)
	if stage == 1:
		if elapsed >= LENGTH[1]:
			if _program == FESTIVAL.Program.BASIC:
				_line.text = TUAN_LINES[_program]
			elif yard.phase == "banquet":
				yard.present(_story.points, "sparkler_run", _score, _program)
				_title.text = _scene_title("Pháo bông trong sân")
				_camera.zoom = Vector2.ONE * 2.35
				_camera.offset = yard.to_global(Vector2(450, 591)) - _game.player.global_position
				_camera.force_update_scroll()
				_line.text = "«Nhìn kìa, pháo bông của tớ sáng như sao!»"
			elif yard.show.time > 2.6:
				_line.text = TUAN_LINES[_program] if _program == FESTIVAL.Program.PARADE else "«Đến lượt tụi mình rước đèn rồi!»"
		elif elapsed >= 5.95:
			_line.text = "Cả sân cùng nâng chén. «Chúc cả xóm mình lúc nào cũng sum vầy!»"
		elif elapsed >= 3.85:
			_line.text = "Bà Sáu nâng chén trà. «Chúc tụi nhỏ hay ăn chóng lớn nghe!»"
		elif elapsed > 1.9 and _game.player.life_rpg.state.fishing.gift > 0:
			_line.text = "Tuấn cười. «Cá này cậu câu hả? Tớ ăn miếng thứ ba rồi đấy!»"
		elif elapsed > 2.55 and _story.festival.did("fest_06"):
			_line.text = "Chè Cô Mận · bánh Bà Sáu" if _story.festival.response("shared_sign") == "pair" else "Hai nửa công thức, một hương vị của ngày xưa."
	if stage == 3 and elapsed > 4.5 and not skipped and hits == 0:
		_line.text = "Cậu bé đánh dồn, Tuấn xoay đầu lân." if _story.festival.response("practice_drum") == "fast" else "Chú Bảy đếm nhịp. Tuấn cúi chào cả sân."
	yard.show._process(delta)
	var duration: float = LENGTH[stage]
	if stage == 1:
		duration += 3.0 if _program == FESTIVAL.Program.BASIC else 5.6
	if stage == 4:
		var fireworks := _program == FESTIVAL.Program.FIREWORKS
		if fireworks:
			duration += 1.5 * _tier
		if not _confirmed and elapsed > duration - 2:
			_confirmed = true
			_wish_text()
		if fireworks:
			if elapsed >= duration and yard.phase == "fireworks":
				yard.present(_story.points, "watch_sky", _score, _program)
				_title.text = _scene_title("Thả đèn trời")
				_camera.zoom = Vector2.ONE * 1.85
				_camera.offset = yard.to_global(Vector2(455, 562)) - _game.player.global_position
				_camera.force_update_scroll()
				_line.text = "«Một, hai, ba… thả đèn nào!»"
			elif yard.phase == "watch_sky" and yard.show.time >= 1.7:
				_line.text = TUAN_LINES[_program]
			duration += 5.2
	if elapsed >= duration:
		_next()


func _restore() -> void:
	if _done:
		return
	_done = true
	if is_instance_valid(photo):
		photo.restore()
	get_tree().paused = _paused
	if is_instance_valid(_camera):
		_camera.offset = _offset
		_camera.zoom = _zoom
		_camera.force_update_scroll()
	if is_instance_valid(_ui):
		_ui.visible = _hud_visible
	if is_instance_valid(_game.player):
		_game.player.visible = _player_visible
		_game.world_clock.preview_festival_light(-1)
		_game.interaction_manager.set_gameplay_input_locked(false)


func _exit_tree() -> void:
	_restore()
