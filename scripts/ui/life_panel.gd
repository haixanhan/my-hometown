extends Control

signal dismissed

const HUD_ICONS: Texture2D = preload("res://assets/ui/hud_icons.png")

var _heading: Label
var _description: Label
var _detail_text := ""
var _notice_text := ""
var _journal_key := "J"
var _actions: VBoxContainer
var _close: Button
var _energy: ProgressBar
var _energy_text: Label
var _notice: Label
var _notice_timer: Timer
var _overlay: ColorRect
var quest_mode := false
var _scroll: ScrollContainer
var _rule: HSeparator
var _empty: PanelContainer
var _empty_message: Label
var _last_action: int = -1
var _last_column: int = -1
var _last_scroll: int = 0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_hud()
	_build_overlay()
	var interaction: Node = get_node("../../InteractionManager")
	if not interaction.input_device_changed.is_connected(_update_panel_hints):
		interaction.input_device_changed.connect(_update_panel_hints)
	_update_panel_hints(interaction.using_gamepad)


func _update_panel_hints(gamepad: bool) -> void:
	_close.text = "Đóng  ·  B" if gamepad else "Đóng  ·  Esc"
	_journal_key = "LB" if gamepad else "J"
	_description.text = _detail_text.replace("{journal}", _journal_key)
	_notice.text = _notice_text.replace("{journal}", _journal_key)


func set_energy(energy: int) -> void:
	_energy.value = energy
	_energy_text.text = "%d/100" % energy


func notify(message: String) -> void:
	_notice_text = message
	_notice.text = message.replace("{journal}", _journal_key)
	_notice.show()
	_notice_timer.start()


func clear_notice() -> void:
	_notice_timer.stop()
	_notice.hide()


func display(title: String, detail: String) -> void:
	_last_action = -1
	_last_column = -1
	_last_scroll = 0
	var previous: Control = get_viewport().gui_get_focus_owner()
	if _overlay.visible and _heading.text == title and previous != null and _actions.is_ancestor_of(previous):
		var row: Node = previous if previous.get_parent() == _actions else previous.get_parent()
		_last_action = row.get_index()
		_last_column = -1 if row == previous else previous.get_index()
		_last_scroll = _scroll.scroll_vertical
	elif previous == _close and _heading.text != title:
		_close.release_focus()
	_heading.text = title
	_detail_text = detail
	_description.text = detail.replace("{journal}", _journal_key)
	_description.visible = not detail.is_empty()
	for child: Node in _actions.get_children():
		_actions.remove_child(child)
		child.queue_free()
	_scroll.hide()
	_rule.hide()
	_empty.hide()
	_overlay.show()
	_update_actions.call_deferred()


func show_empty(message: String) -> void:
	_empty_message.text = message
	_empty.show()


func add_action(text: String, callback: Callable, enabled: bool = true) -> void:
	_actions.add_child(_button(text, callback, enabled))


func add_illustration(texture: Texture2D) -> void:
	var picture := TextureRect.new()
	picture.texture = texture
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_actions.add_child(picture)


func add_action_row(labels: Array[String], callback: Callable, enabled: bool, disabled: Array[int] = []) -> void:
	var row := HBoxContainer.new()
	_actions.add_child(row)
	for index: int in labels.size():
		var button := _button(labels[index], callback.bind(index), enabled and not disabled.has(index))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(button)


func add_storage_row(text: String, store_item: Callable, take_item: Callable, can_store: bool, can_take: bool) -> void:
	var row := HBoxContainer.new()
	_actions.add_child(row)
	var label: Label = _label(12, Color("#d8e3ca"))
	label.text = text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	for button: Button in [_button("Cất", store_item, can_store), _button("Lấy", take_item, can_take)]:
		button.custom_minimum_size.x = 52
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(button)


func _button(text: String, callback: Callable, enabled: bool) -> Button:
	var button := Button.new()
	button.text = text
	button.disabled = not enabled
	button.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.tooltip_text = text
	button.add_theme_font_size_override("font_size", 12)
	button.pressed.connect(callback)
	return button


func close() -> void:
	_overlay.hide()


func _update_actions() -> void:
	if not is_inside_tree() or not _overlay.visible:
		return
	var has_actions: bool = _actions.get_child_count() > 0
	_scroll.visible = has_actions
	_rule.visible = has_actions or _empty.visible
	var height_limit: float = clampf(274.0 - _description.get_combined_minimum_size().y, 0.0, 153.0)
	_scroll.custom_minimum_size.y = minf(_actions.get_combined_minimum_size().y, height_limit)
	_scroll.set_deferred("scroll_vertical", _last_scroll)
	var first: Control = _close
	var selected_row: Control
	for button: Node in _actions.find_children("*", "Button", true, false):
		if button.disabled:
			continue
		if first == _close:
			first = button
		var row: Node = button if button.get_parent() == _actions else button.get_parent()
		if row.get_index() == _last_action:
			if selected_row == null:
				selected_row = button
			if _last_column < 0 or button.get_index() == _last_column:
				selected_row = button
				break
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused == null or not _overlay.is_ancestor_of(focused):
		(selected_row if selected_row != null else first).grab_focus()


func _build_hud() -> void:
	var hud := PanelContainer.new()
	hud.custom_minimum_size.x = 216 if quest_mode else 140
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.theme_type_variation = &"HUDStrip"
	add_child(hud)
	hud.set_anchors_and_offsets_preset(PRESET_TOP_LEFT if quest_mode else PRESET_TOP_RIGHT)
	hud.grow_horizontal = GROW_DIRECTION_END if quest_mode else GROW_DIRECTION_BEGIN
	hud.offset_left = 8 if quest_mode else -8 - hud.custom_minimum_size.x
	hud.offset_right = hud.offset_left + hud.custom_minimum_size.x
	hud.offset_top = 72 if quest_mode else 35
	hud.offset_bottom = hud.offset_top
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
		_energy.custom_minimum_size.y = 6
		_energy.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_energy.add_theme_stylebox_override("background", _background(Color("#291e2c"), 0))
		_energy.add_theme_stylebox_override("fill", _background(Color("#9ed65c"), 0))
		lines.add_child(_energy)
	else:
		var quest: Panel = get_parent().get_node("QuestHUD")
		var reposition := _position_shortcuts.bind(quest, hud)
		if not quest.resized.is_connected(reposition):
			quest.resized.connect(reposition)
		if not quest.visibility_changed.is_connected(reposition):
			quest.visibility_changed.connect(reposition)
		_position_shortcuts(quest, hud)
		var shortcut: Label = _label(10, Color("#fff0c2"))
		shortcut.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lines.add_child(shortcut)
		var interaction: Node = get_node("../../InteractionManager")
		var update := _update_shortcuts.bind(shortcut)
		if not interaction.input_device_changed.is_connected(update):
			interaction.input_device_changed.connect(update)
		_update_shortcuts(interaction.using_gamepad, shortcut)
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


func _position_shortcuts(quest: Panel, strip: PanelContainer) -> void:
	strip.position.y = quest.position.y + quest.size.y + 2 if quest.visible else 8


func _update_shortcuts(gamepad: bool, shortcut: Label) -> void:
	shortcut.text = (
		"LB  Nhiệm vụ   RB  Sổ tay   R3  Sinh hoạt"
		if gamepad else "J  Nhiệm vụ   K  Sổ tay   L  Sinh hoạt"
	)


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
	panel.custom_minimum_size.x = 424 if quest_mode else 364
	center.add_child(panel)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 7)
	panel.add_child(lines)
	var header := HBoxContainer.new()
	lines.add_child(header)
	var book := TextureRect.new()
	book.texture = preload("res://assets/ui/neighborhood/book.png")
	book.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	header.add_child(book)
	_heading = Label.new()
	_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_heading.theme_type_variation = &"Heading"
	header.add_child(_heading)
	_description = _label(12, Color("#d8e3ca"))
	_description.custom_minimum_size.x = 398 if quest_mode else 338
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lines.add_child(_description)
	_rule = HSeparator.new()
	lines.add_child(_rule)
	_empty = PanelContainer.new()
	_empty.theme_type_variation = &"InsetContainer"
	_empty.hide()
	lines.add_child(_empty)
	_empty_message = _label(12, Color("#c8d5c5"))
	_empty_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_empty.add_child(_empty_message)
	_actions = VBoxContainer.new()
	_actions.add_theme_constant_override("separation", 4)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.add_child(_scroll)
	_scroll.add_child(_actions)
	_close = Button.new()
	_close.text = "Đóng  ·  Esc"
	_close.theme_type_variation = &"CompactButton"
	_close.size_flags_horizontal = Control.SIZE_SHRINK_END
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
