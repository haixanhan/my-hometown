extends Control
## A single, continuous roll. Only the pictures near the viewport hold textures.
signal dismissed

const ILLUSTRATIONS = preload("res://assets/ui/memory_illustrations.res")
const GOLD := Color("#eabb78")
const CREAM := Color("#fff1cc")
const INK := Color("#112b2d")
const GAP := 205.0
const FIRST := 236.0
const SPEED := 26.0
const FRAME := Vector2(274, 137)

var pages: Array[Dictionary] = []
var playing := false
var offset := 0.0
var limit := 0.0
var _hold := 0.0
var _pictures: Dictionary = {}
var _strip := Control.new()
var _toggle: Button
var _restart: Button
var _pad := false
var _back: Button
const VIEW = preload("res://scripts/ui/portrait_view.gd")
var _view: VIEW


func present(entries: Array[Dictionary], finished: bool, gamepad: bool) -> void:
	pages = entries
	_pad = gamepad
	z_index = 150
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_strip)
	if pages.is_empty():
		_text("Lưu bút khu phố", 0, 119, 640, 28, CREAM, true)
		_text("Những tấm ảnh đầu tiên sẽ nằm ở đây.", 0, 176, 640, 15, GOLD, true)
	elif pages.size() == 1:
		_text("Lưu bút khu phố", 0, 17, 640, 22, CREAM, true)
		_add_row(0, 158)
	else:
		_text("MỘT GÓC PHỐ NHỎ", 0, 26, 640, 13, GOLD, true)
		_text("Lưu bút khu phố", 0, 47, 640, 30, CREAM, true)
		for i in pages.size():
			_add_row(i, FIRST + i * GAP)
		limit = FIRST + (pages.size() - 1) * GAP - 111
	if not pages.is_empty():
		var end := 263.0 if pages.size() == 1 else limit + 228.0
		_text("“Mai ghé nữa nhé.”" if finished else "Còn nhiều chuyện để nhớ…", 0, end, 640, 21, CREAM, true)
		if finished:
			_text("TUẤN  ·  SÂN CHUNG", 0, end + 33, 640, 12, GOLD, true)
	_controls()
	_begin()


func _text(value: String, x: float, y: float, width: float, font_size: int, tint: Color, centered := false) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	label.add_theme_constant_override("line_spacing", 2)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.position = Vector2(x, y)
	label.size = Vector2(width, 0)
	label.text = value
	_strip.add_child(label)
	return label


func _add_row(i: int, center: float) -> void:
	var page := pages[i]
	var x := 363 if i % 2 == 0 else 44
	page.center = center
	_text(page.place.to_upper(), x, center - 69, 236, 12, GOLD)
	_text(page.title, x, center - 48, 236, 19, CREAM)
	_text(page.body, x, center - 17, 236, 14, Color("#e6eddb"))
	page.note = _text("", x, center + 68, 236, 11, GOLD)


func _controls() -> void:
	var bar := ColorRect.new()
	bar.position.y = 322
	bar.size = Vector2(640, 38)
	bar.color = Color("#0c2023")
	add_child(bar)
	var buttons := HBoxContainer.new()
	bar.add_child(buttons)
	buttons.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 8)
	if pages.size() > 1:
		_toggle = _button(buttons, "", _pause)
		_button(buttons, "↑  Ảnh trước", _step.bind(-1))
		_button(buttons, "↓  Ảnh sau", _step.bind(1))
		_restart = _button(buttons, PadControls.label(2)+"  Từ đầu" if _pad else "Home  Từ đầu", _begin)
	_back = _button(buttons, PadControls.label(1)+"  Đóng" if _pad else "Esc  Đóng", _dismiss)


func _button(parent: Control, title: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_color_override("font_color", CREAM)
	button.add_theme_color_override("font_hover_color", GOLD)
	if not button.pressed.is_connected(action):
		button.pressed.connect(action)
	parent.add_child(button)
	return button


func _begin() -> void:
	_seek(0.0, limit > 0)
	_hold = 1.6


func _pause() -> void:
	if offset >= limit:
		_begin()
	else:
		_seek(offset, not playing)


func _step(direction: int) -> void:
	var index := (offset + 163.0 - FIRST) / GAP
	var next := floori(index + 0.01) + 1 if direction > 0 else ceili(index - 0.01) - 1
	_seek(FIRST + next * GAP - 163.0, false)


func _seek(value: float, autoplay: bool) -> void:
	_hold = 0.0
	offset = clampf(value, 0, limit)
	playing = autoplay and offset < limit
	if _toggle:
		_toggle.text = (PadControls.label(0)+"  " if _pad else "Space  ") + ("Xem lại" if offset == limit else ("Tạm dừng" if playing else "Tiếp tục"))
		_restart.visible = offset < limit
	_strip.position.y = -roundf(offset)
	_load_nearby()
	queue_redraw()


func _load_nearby() -> void:
	for i in pages.size():
		var page := pages[i]
		if absf(page.center - offset - 160) > 370:
			_pictures.erase(i)
		elif not _pictures.has(i):
			_pictures[i] = _load_picture(page)


func _load_picture(page: Dictionary) -> Texture2D:
	var image: Image = page.get("image")
	if image == null and FileAccess.file_exists(page.path):
		var file := FileAccess.open(page.path, FileAccess.READ)
		if file and file.get_length() > 24 and file.get_length() < 512000:
			var bytes := file.get_buffer(file.get_length())
			var dimensions := bytes.slice(16, 24).hex_encode()
			if bytes.slice(0, 8).hex_encode() == "89504e470d0a1a0a" and dimensions in ["00000140000000a0","0000028000000168"]:
				var decoded := Image.new()
				if decoded.load_png_from_buffer(bytes) == OK:
					image = decoded
	if image != null:
		if page.get("key") == "group_photo":
			page.note.text = PadControls.label(3)+"  Xem ảnh và xuất PNG" if _pad else "F  Xem ảnh và xuất PNG"
		return ImageTexture.create_from_image(image)
	page.note.text = "Minh họa" if page.fallback >= 0 else "Ảnh không còn trên máy"
	if page.fallback < 0:
		return null
	var tile := AtlasTexture.new()
	tile.atlas = ILLUSTRATIONS
	tile.region = Rect2(0, page.fallback * 160, 320, 160)
	return tile


func _process(delta: float) -> void:
	if not playing or not get_window().has_focus():
		return
	_advance(delta)


func _advance(delta: float) -> void:
	if _hold > 0:
		_hold -= delta
		return
	var value := offset + SPEED * minf(delta, 0.08)
	if value >= limit:
		_seek(limit, false)
	else:
		offset = value
		if _strip.position.y != -roundf(offset):
			_strip.position.y = -roundf(offset)
			_load_nearby()
			queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible or not event.is_pressed() or event.is_echo():
		return
	PadControls.observe(event)
	if _pad != PadControls.active:
		_pad = PadControls.active
		_back.text = PadControls.label(1)+"  Đóng" if _pad else "Esc  Đóng"
		if _restart:
			_restart.text = PadControls.label(2)+"  Từ đầu" if _pad else "Home  Từ đầu"
		for page: Dictionary in pages:
			if page.get("key") == "group_photo" and page.has("note"):
				page.note.text = PadControls.label(3)+"  Xem ảnh và xuất PNG" if _pad else "F  Xem ảnh và xuất PNG"
		_seek(offset,playing)
	if is_instance_valid(_view):
		_view.control(event)
	elif (event is InputEventKey and event.keycode == KEY_F) or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_Y):
		for i: int in _pictures:
			var texture: Texture2D = _pictures[i]
			if texture and pages[i].get("key") == "group_photo" and not texture is AtlasTexture and absf(pages[i].center-offset-160)<165:
				_seek(offset,false)
				_view = VIEW.new()
				add_child(_view)
				_view.present(texture,_pad)
				break
	elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("toggle_exploration_journal"):
		_dismiss()
	elif event.is_action_pressed("ui_accept"):
		_pause()
	elif event.is_action_pressed("ui_up"):
		_step(-1)
	elif event.is_action_pressed("ui_down"):
		_step(1)
	elif (event is InputEventKey and event.keycode == KEY_HOME) or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_X):
		_begin()
	elif event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_seek(offset + (45 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -45), false)
	elif event is InputEventMouseButton:
		return
	get_viewport().set_input_as_handled()


func _dismiss() -> void:
	hide()
	dismissed.emit()
	queue_free()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), INK)
	for x in [17, 622]:
		draw_line(Vector2(x, 0), Vector2(x, 322), Color("#42605a"))
	for point: Vector2 in [Vector2(48, 44), Vector2(560, 32), Vector2(592, 271), Vector2(33, 220), Vector2(322, 173)]:
		draw_rect(Rect2(point - Vector2(1, 4), Vector2(2, 8)), Color("#987d50"))
		draw_rect(Rect2(point - Vector2(3, 1), Vector2(6, 2)), Color("#987d50"))
	if limit > 0:
		draw_rect(Rect2(0, 320, 640 * offset / limit, 2), GOLD)
	for i: int in _pictures:
		var y: float = pages[i].center - roundf(offset)
		if y < -94 or y > 415:
			continue
		var angle := -0.033 if i % 2 == 0 else 0.033
		var center := Vector2(190 if i % 2 == 0 else 450, y)
		draw_set_transform(center, angle)
		draw_rect(Rect2(-141, -71, 285, 155), Color("#051a1bb0"))
		draw_rect(Rect2(-143, -76, 286, 154), Color("#f6ebce"))
		if _pictures[i] != null:
			var frame := Vector2(244,137) if _pictures[i].get_size() == Vector2(640,360) else FRAME
			draw_texture_rect(_pictures[i], Rect2(-frame * 0.5 - Vector2(0, 2), frame), false)
		else:
			draw_rect(Rect2(-FRAME * 0.5, FRAME), Color("#927e60"))
		for corner in [Vector2(-131, -68), Vector2(131, 68)]:
			draw_set_transform(center + corner.rotated(angle), angle - 0.55)
			draw_rect(Rect2(-26, -6, 52, 12), Color("#d8be8dbb"))
		draw_set_transform(Vector2.ZERO, 0)
