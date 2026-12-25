extends CanvasLayer
## Only presentation time advances. SaveManager always sees the real clock and player.
const YARD = preload("res://scripts/festival_layout.gd")
const PHASES := ["sunset", "banquet", "lantern_parade", "lion_dance", "fireworks", "group_photo"]
const TITLES := ["Thắp đèn", "Mâm cỗ chung", "Rước đèn", "Múa lân", "Điều ước dưới trăng", "Một Góc Phố Nhỏ"]
const LENGTH := [4.0, 4.5, 5.6, 6.4, 6.0, 5.0]
const WISHES := ["Mãi bên nhau", "Bình yên cho xóm", "Theo đuổi ước mơ"]
const REPLIES := ["Tuấn cười. «Sang năm lại ngồi cùng bàn nhé!»", "«Ừ, mong nhà nào cũng sáng đèn.»", "«Khi nào làm được, nhớ về đây kể tớ nghe!»"]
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


func _next() -> void:
	stage += 1
	elapsed = 0
	if stage == PHASES.size():
		_restore()
		_story.end_party(_story.festival.WISHES[choice])
		queue_free()
		return
	var yard: YARD = _story.yard
	yard.present(_story.points, PHASES[stage], _score)
	var center := Vector2(450, 559)
	_camera.zoom = Vector2.ONE * 1.65
	if stage == 1:
		center = Vector2(521, 559)
		_camera.zoom = Vector2.ONE * 2.2
	elif stage == 4:
		center = Vector2(464, 366)
		_camera.zoom = Vector2.ONE * 2
	elif stage == 5:
		center = Vector2(448, 565)
		_camera.zoom = Vector2.ONE * 1.65
	_camera.offset = yard.to_global(center) - _game.player.global_position
	_camera.force_update_scroll()
	_title.text = "✦   %s   ✦" % TITLES[stage] if stage == 5 else "%02d / 06     %s" % [stage+1, TITLES[stage]]
	var fest: RefCounted = _story.festival
	var state: RefCounted = _story.state
	match stage:
		0:
			_line.text = "Đêm Rằm ở sân chung   ·   Rực rỡ %d/6   ·   %s" % [_score, "Ba dây đèn" if fest.response("hang_lanterns") == "three" else "Đèn đã lên rồi!"]
			for guest: AnimatedSprite2D in _story.points.festival._guests.values():
				_guest_positions[guest] = guest.position
		1:
			var dish := "ấm trà" if state.response("prep_food") == "tea" else "mâm xôi"
			var role := "Tuấn bưng từng phần." if state.response("theme") == "serve" else "Mời cả xóm tự lấy nhé!"
			var serving := "chung quầy" if fest.response("stall_peace") == "merge" else "cùng bày món"
			_line.text = "Bà Sáu và Cô Mận %s bên %s. %s" % [serving, dish, role]
		2:
			_line.text = "Đèn ông sao đi trước, cả xóm cùng theo sau!"
			if fest.response("children_lanterns") == "teach":
				_line.text = "«Đèn tụi con tự làm đấy! Nhìn ngôi sao bằng %s kìa!»" % ("tre" if fest.response("repair_star") == "bamboo" else "giấy bóng")
			yard.show.procession = true
		3:
			_beat = 0.32 if fest.response("lion_practice") == "fast" else 0.4
			yard.show.beat_period = _beat
			_line.text = "E / A  ·  Gõ theo trống      Esc / B  ·  Chỉ xem"
		4:
			_wish_text()
		5:
			_line.text = "«Nào, sát lại một chút. Lần này trong ảnh có đủ cả xóm!»"
	yard.show.add_cinematic_hero()
	_game.world_clock.preview_festival_light(1050 if stage == 0 else 1140)
	_game.area_manager.set_festival_lanterns(yard.lighting)


func _wish_text() -> void:
	_line.text = REPLIES[choice] if _confirmed else "◀    %s    ▶      E / A  ·  Gửi lời ước" % WISHES[choice]


func _input(event: InputEvent) -> void:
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
			_line.text = "Theo nhịp trống   ·   %d nhịp đúng      Esc / B  ·  Chỉ xem" % hits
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
	var yard: YARD = _story.yard
	if stage == 0:
		_game.world_clock.preview_festival_light(lerpf(1050, 1140, minf(1, elapsed/3.5)))
		_game.area_manager.set_festival_lanterns(yard.lighting)
		for guest: AnimatedSprite2D in _guest_positions:
			var p: Vector2 = _guest_positions[guest]
			guest.position = p + Vector2(signf(p.x)*roundf(24*(1-smoothstep(absf(p.x)*0.01, 3.4, elapsed))),0)
	if stage == 1 and elapsed > 2.55 and _story.festival.did("fest_06"):
		_line.text = "Chè Cô Mận · bánh Bà Sáu" if _story.festival.response("shared_sign") == "pair" else "Hai nửa công thức, một hương vị của ngày xưa."
	if stage == 3 and elapsed > 4.5 and not skipped and hits == 0:
		_line.text = "Cậu bé đánh dồn, Tuấn xoay đầu lân." if _story.festival.response("practice_drum") == "fast" else "Chú Bảy đếm nhịp. Tuấn cúi chào cả sân."
	if stage == 5 and elapsed > 2.9:
		_line.text = "Bà Hai mời Chú Bảy ngồi cạnh. «Mười năm rồi mới lại có tấm ảnh chung.»" if _story.festival.response("reconcile") == "direct" else "Chú Bảy gọi Bà Hai. «Sang năm mình lại chụp ở đây nhé!»"
	yard.show._process(delta)
	var duration: float = LENGTH[stage] + (1.5 * _tier if stage == 4 else 0.0)
	if stage == 4 and not _confirmed and elapsed > duration - 2:
		_confirmed = true
		_wish_text()
	if elapsed >= duration:
		_next()


func _restore() -> void:
	if _done:
		return
	_done = true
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
