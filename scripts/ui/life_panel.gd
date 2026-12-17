extends Control

signal dismissed

const HUD_ICONS: Texture2D = preload("res://assets/ui/hud_icons.png")

var _heading: Label
var _description: Label
var _actions: VBoxContainer
var _close: Button
var _energy: ProgressBar
var _energy_text: Label
var _notice: Label
var _notice_timer: Timer
var _overlay: ColorRect
var quest_mode := false
var _scroll: ScrollContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_hud()
	_build_overlay()


func set_energy(energy: int) -> void:
	_energy.value = energy
	_energy_text.text = "%d/100" % energy


func notify(message: String) -> void:
	_notice.text = message
	_notice.show()
	_notice_timer.start()


func display(title: String, detail: String) -> void:
	_heading.text = title
	_description.text = detail
	for child: Node in _actions.get_children():
		_actions.remove_child(child)
		child.queue_free()
	if _scroll != null:
		_scroll.scroll_vertical = 0
	if not _overlay.visible:
		_overlay.show()
		_close.grab_focus()


func add_action(text: String, callback: Callable, enabled: bool = true) -> void:
	_actions.add_child(_button(text, callback, enabled))


func add_storage_row(text: String, store_item: Callable, take_item: Callable, can_store: bool, can_take: bool) -> void:
	var row := HBoxContainer.new()
	_actions.add_child(row)
	var label: Label = _label(12, Color("#d8e3ca"))
	label.text = text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	row.add_child(_button("Cất", store_item, can_store))
	row.add_child(_button("Lấy", take_item, can_take))


func _button(text: String, callback: Callable, enabled: bool) -> Button:
	var button := Button.new()
	button.text = text
	button.disabled = not enabled
	button.add_theme_font_size_override("font_size", 12)
	button.pressed.connect(callback)
	return button


func close() -> void:
	_overlay.hide()


func _build_hud() -> void:
	var hud := PanelContainer.new()
	hud.position = Vector2(457, 68) if quest_mode else Vector2(498, 37)
	hud.custom_minimum_size.x = 175 if quest_mode else 134
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_theme_stylebox_override("panel", _background(Color("#162c2ee8"), 4))
	add_child(hud)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 1)
	hud.add_child(lines)
	if not quest_mode:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		lines.add_child(row)
		var icon := TextureRect.new()
		var glyph := AtlasTexture.new()
		glyph.atlas = HUD_ICONS
		glyph.region = Rect2(48, 0, 12, 12)
		icon.texture = glyph
		icon.texture_filter = TEXTURE_FILTER_NEAREST
		icon.mouse_filter = MOUSE_FILTER_IGNORE
		row.add_child(icon)
		var legend: Label = _label(10, Color("#c9dac3"))
		legend.text = "Năng lượng"
		legend.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(legend)
		_energy_text = _label(10, Color("#fff1cc"))
		row.add_child(_energy_text)
		_energy = ProgressBar.new()
		_energy.show_percentage = false
		_energy.custom_minimum_size.y = 4
		_energy.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_energy.add_theme_stylebox_override("background", _background(Color("#4d5752"), 0))
		_energy.add_theme_stylebox_override("fill", _background(Color("#91b88d"), 0))
		lines.add_child(_energy)
	else:
		var shortcut: Label = _label(9, Color("#d0d9bf"))
		shortcut.text = "J  Nhiệm vụ   K  Sổ tay   L  Sinh hoạt"
		shortcut.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lines.add_child(shortcut)
	_notice = _label(11, Color("#fff1cc"))
	_notice.position = Vector2(432, 238) if quest_mode else Vector2(486, 292)
	_notice.size = Vector2(196, 55) if quest_mode else Vector2(142, 55)
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notice.add_theme_color_override("font_outline_color", Color("#1c2c2b"))
	_notice.add_theme_constant_override("outline_size", 4)
	_notice.z_index = 97
	add_child(_notice)
	_notice.hide()
	_notice_timer = Timer.new()
	_notice_timer.one_shot = true
	_notice_timer.wait_time = 3.0
	add_child(_notice_timer)
	_notice_timer.timeout.connect(_notice.hide)


func _build_overlay() -> void:
	_overlay = ColorRect.new()
	_overlay.color = Color("#101f23c9")
	_overlay.z_index = 96
	add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var center := CenterContainer.new()
	_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 424 if quest_mode else 330
	panel.add_theme_stylebox_override("panel", _background(Color("#243a38"), 12))
	center.add_child(panel)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 7)
	panel.add_child(lines)
	_heading = _label(20, Color("#fff1cc"))
	lines.add_child(_heading)
	_description = _label(12, Color("#d8e3ca"))
	_description.custom_minimum_size.x = 398 if quest_mode else 304
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lines.add_child(_description)
	lines.add_child(HSeparator.new())
	_actions = VBoxContainer.new()
	_actions.add_theme_constant_override("separation", 4)
	if quest_mode:
		_scroll = ScrollContainer.new()
		_scroll.custom_minimum_size.y = 136
		_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_scroll.follow_focus = true
		_actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lines.add_child(_scroll)
		_scroll.add_child(_actions)
	else:
		lines.add_child(_actions)
	_close = Button.new()
	_close.text = "Đóng  ·  Esc"
	_close.add_theme_font_size_override("font_size", 11)
	_close.pressed.connect(func() -> void: dismissed.emit())
	lines.add_child(_close)
	_overlay.hide()


func _label(font_size: int, tint: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	return label


func _background(color: Color, margin: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(3)
	style.set_border_width_all(1)
	style.border_color = Color("#657c6c")
	style.content_margin_left = margin
	style.content_margin_right = margin
	style.content_margin_top = margin
	style.content_margin_bottom = margin
	return style
