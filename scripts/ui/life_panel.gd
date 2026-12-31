extends Control

signal dismissed
signal preview_requested(destination: Vector2, caption: String)

const HUD_ICONS: Texture2D = preload("res://assets/ui/hud_icons.png")
const LOW_ENERGY := 20
const EMPTY_COLOR := Color("#ff7166")

var _heading: Label
var _emblem := TextureRect.new()
var _has_products := false
const BOOK_ICON := preload("res://assets/ui/neighborhood/book.png")
const PRICE_TAG := preload("res://scripts/ui/price_tag.gd")
var _description: Label
var _page_button := Button.new()
var _progress: ProgressBar
var _detail_text := ""
const NOTICES = preload("res://scripts/ui/hud_notices.gd")
var _bindings: Dictionary = {}
var _actions: VBoxContainer
var _close: Button
var _navigation := Label.new()
var _energy: ProgressBar
var _energy_text: Label
var _strip := PanelContainer.new()
var shortcuts: Label
var _strip_timer := Timer.new()
var _notice: NOTICES
var _overlay: ColorRect
var _panel: PanelContainer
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
	_navigation.text = shortcut_text(gamepad)
	_close.text = "Đóng  ·  " + (PadControls.label(1) if gamepad else "Esc")
	_bindings = {
		"journal": PadControls.key("journal") if gamepad else "J",
		"map": PadControls.key("map") if gamepad else "M",
		"notebook": PadControls.key("collection") if gamepad else "K",
		"interact": PadControls.label(0) if gamepad else "E",
		"life": PadControls.key("life") if gamepad else "L",
		"item": "← → và "+PadControls.key("use") if gamepad else "1–5",
		"bag": PadControls.key("bag") if gamepad else "I",
		"sprint": PadControls.key("sprint") if gamepad else "Shift",
		"strike": PadControls.label(0) if gamepad else "Space",
	}
	_description.text = _detail_text.format(_bindings)
	_update_pages.call_deferred()
	_notice.bindings = _bindings
	_notice.refresh()


func set_energy(energy: int) -> void:
	var previous := int(_energy.value)
	var color := Color("#9ed65c")
	if energy == 0:
		color = EMPTY_COLOR
	elif energy <= LOW_ENERGY:
		color = Color("#ffa451")
	elif energy <= 50:
		color = Color("#f6d35c")
	var fill := _energy.get_theme_stylebox("fill") as StyleBoxFlat
	var track := _energy.get_theme_stylebox("background") as StyleBoxFlat
	fill.bg_color = color
	track.border_color = EMPTY_COLOR if energy == 0 else Color("#657c6c")
	_energy.value = energy
	if energy <= LOW_ENERGY:
		_strip_timer.stop()
		_strip.show()
	elif previous != energy:
		_strip.show()
		_strip_timer.start(4.0)
	_energy_text.text = "%d/100" % energy
	_energy_text.add_theme_color_override("font_color", color if energy <= LOW_ENERGY else Color("#fff1cc"))
	if previous > LOW_ENERGY and energy <= LOW_ENERGY:
		notify("Sắp hết sức. Ăn nhẹ hoặc ngồi ghế nghỉ nhé.", 1, "energy")
	elif previous > 0 and energy == 0:
		notify("Hết sức chạy. Bạn vẫn đi bộ được.", 1, "energy")


func notify(message: String, rank := 2, category := "") -> void:
	_notice.post(message,rank,category)


func clear_notice() -> void:
	_notice.clear_optional()


func display(title: String, detail: String, icon: Texture2D = BOOK_ICON) -> void:
	_emblem.texture = icon
	_has_products = false
	_description.get_parent().add_theme_constant_override("separation", 7)
	_actions.add_theme_constant_override("separation", 4)
	var reading_size := 15 if AudioManager.large_text else 12
	_description.add_theme_font_size_override("font_size", reading_size)
	_description.max_lines_visible = 5 if AudioManager.large_text else 7
	_description.lines_skipped = 0
	_page_button.hide()
	_empty_message.add_theme_font_size_override("font_size", reading_size)
	_navigation.hide()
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
	_description.text = detail.format(_bindings)
	_description.visible = not detail.is_empty()
	if _progress != null:
		_progress.hide()
	for child: Node in _actions.get_children():
		_actions.remove_child(child)
		child.queue_free()
	_scroll.hide()
	_rule.hide()
	_empty.hide()
	_overlay.show()
	_update_pages.call_deferred()
	_update_actions.call_deferred()


func _update_pages() -> void:
	if not _overlay.visible:
		return
	var limit := _description.max_lines_visible
	var total := _description.get_line_count()
	_page_button.visible = _description.visible and total > limit
	if _page_button.visible:
		if _description.lines_skipped >= total:
			_description.lines_skipped = 0
		var page := floori(float(_description.lines_skipped) / limit) + 1
		var pages := ceili(float(total) / limit)
		_page_button.text = "%d/%d  ·  %s" % [page, pages, "Đọc tiếp" if page < pages else "Về đầu"]
	_fit_actions.call_deferred()


func _turn_page() -> void:
	var next := _description.lines_skipped + _description.max_lines_visible
	_description.lines_skipped = next if next < _description.get_line_count() else 0
	_update_pages()


func show_progress(value: int, goal: int) -> void:
	if _progress == null:
		_progress = ProgressBar.new()
		_progress.show_percentage = false
		_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_progress.custom_minimum_size.y = 8
		_progress.add_theme_stylebox_override("background", _background(Color("#152a30"), 0))
		var fill := _background(Color("#ffc862"), 0)
		fill.set_border_width_all(0)
		_progress.add_theme_stylebox_override("fill", fill)
		var lines := _description.get_parent()
		lines.add_child(_progress)
		lines.move_child(_progress, _description.get_index() + 1)
	_progress.max_value = goal
	_progress.value = mini(value, goal)
	_progress.show()


func show_empty(message: String) -> void:
	_empty_message.text = message
	_empty.show()


func add_action(text: String, callback: Callable, enabled: bool = true) -> void:
	_actions.add_child(_button(text, callback, enabled))


func add_illustrated_action(text: String, path: String, callback: Callable, enabled := true) -> void:
	var button := _button(text, callback, enabled)
	button.icon = load(path)
	button.add_theme_constant_override("icon_max_width", 20)
	_actions.add_child(button)


func add_illustrated_note(text: String, path: String) -> void:
	var row := HBoxContainer.new()
	var icon := TextureRect.new()
	icon.texture = load(path)
	icon.texture_filter = TEXTURE_FILTER_NEAREST
	row.add_child(icon)
	var note := _label(12, Color("#fff1cc"))
	note.text = text
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(note)
	_actions.add_child(row)


func add_product(item: Dictionary, selected: bool, callback: Callable) -> void:
	if not _has_products:
		_description.get_parent().add_theme_constant_override("separation", 3)
		_actions.add_theme_constant_override("separation", 2)
	_has_products = true
	var button := _button(item.display_name + ("  ✓" if selected else ""), callback, true)
	button.icon = load(item.icon_path)
	button.add_theme_constant_override("icon_max_width", 19)
	button.add_theme_constant_override("h_separation", 6)
	button.custom_minimum_size.y = 29
	var price := PRICE_TAG.new()
	price.show_price(item.price)
	var energy := _label(14 if AudioManager.large_text else 12, Color("#fff4d6"))
	energy.text = "+%d NL" % item.energy
	energy.custom_minimum_size.x = 58
	energy.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	energy.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	button.accessibility_name = "%s, hồi %d năng lượng, %s" % [button.text, item.energy, price.text]
	button.tooltip_text = button.accessibility_name
	var values := HBoxContainer.new()
	values.mouse_filter = MOUSE_FILTER_IGNORE
	values.add_theme_constant_override("separation", 10)
	values.add_child(energy)
	values.add_child(price)
	button.add_child(values)
	values.set_anchors_and_offsets_preset(PRESET_CENTER_RIGHT, PRESET_MODE_MINSIZE)
	values.offset_right = -6
	values.offset_left = -154
	if selected:
		button.add_theme_color_override("font_color", Color("#ffdc84"))
	_actions.add_child(button)


func add_portrait(paint: Callable) -> void:
	var portrait := Control.new()
	portrait.custom_minimum_size = Vector2(56, 56)
	portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var draw_portrait := paint.bind(portrait)
	if not portrait.draw.is_connected(draw_portrait):
		portrait.draw.connect(draw_portrait)
	_actions.add_child(portrait)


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


func _button(text: String, callback: Callable, enabled: bool) -> Button:
	var button := Button.new()
	button.text = text
	button.disabled = not enabled
	button.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.tooltip_text = text
	button.add_theme_font_size_override("font_size", 14 if AudioManager.large_text else 12)
	if AudioManager.large_text:
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.pressed.connect(callback)
	return button


func show_journal_links() -> void:
	_navigation.show()


func add_section(title: String) -> void:
	var label := Label.new()
	label.theme_type_variation = &"StatusLabel"
	label.text = title
	_actions.add_child(label)


func add_map_preview(destination: Vector2, caption: String) -> void:
	if destination.is_finite():
		add_action("Xem bản đồ · " + caption, preview_requested.emit.bind(destination, caption))


func close() -> void:
	_overlay.hide()


func _fit_actions() -> void:
	if not _scroll.is_visible_in_tree():
		return
	var fixed_height := _panel.get_combined_minimum_size().y - _scroll.get_combined_minimum_size().y
	var available := clampf(size.y - fixed_height - 8.0, 0.0, 230.0 if _has_products else 153.0)
	_scroll.custom_minimum_size.y = minf(_actions.get_combined_minimum_size().y, available)


func _update_actions() -> void:
	if not is_inside_tree() or not _overlay.visible:
		return
	var has_actions: bool = _actions.get_child_count() > 0
	_scroll.visible = has_actions
	_rule.visible = has_actions or _empty.visible
	_fit_actions()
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
	var hud := _strip
	_strip_timer.one_shot = true
	add_child(_strip_timer)
	if not _strip_timer.timeout.is_connected(hud.hide):
		_strip_timer.timeout.connect(hud.hide)
	hud.custom_minimum_size.x = 216 if quest_mode else 114
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.theme_type_variation = &"HUDStrip"
	add_child(hud)
	hud.set_anchors_and_offsets_preset(PRESET_TOP_LEFT if quest_mode else PRESET_BOTTOM_LEFT)
	hud.grow_horizontal = GROW_DIRECTION_END
	hud.grow_vertical = GROW_DIRECTION_END if quest_mode else GROW_DIRECTION_BEGIN
	hud.offset_left = 8 if quest_mode else 110
	hud.offset_right = hud.offset_left + hud.custom_minimum_size.x
	hud.offset_top = 72 if quest_mode else -8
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
		legend.text = "Sức"
		legend.tooltip_text = "Năng lượng"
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
		shortcuts = shortcut
		shortcut.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lines.add_child(shortcut)
		var interaction: Node = get_node("../../InteractionManager")
		var update := _update_shortcuts.bind(shortcut)
		if not interaction.input_device_changed.is_connected(update):
			interaction.input_device_changed.connect(update)
		_update_shortcuts(interaction.using_gamepad, shortcut)
	var manager: Node = get_node("../../InteractionManager")
	if manager.notices == null:
		_notice = NOTICES.new()
		add_child(_notice)
		_notice.setup(manager)
		manager.notices = _notice
	else:
		_notice = manager.notices


func _position_shortcuts(quest: Panel, strip: PanelContainer) -> void:
	strip.position.y = quest.position.y + quest.size.y + 2 if quest.visible else 8


func _update_shortcuts(gamepad: bool, shortcut: Label) -> void:
	shortcut.text = shortcut_text(gamepad)
	_strip.show()
	_strip_timer.start(12.0)


static func shortcut_text(gamepad: bool) -> String:
	return (
		"%s  Nhiệm vụ   %s  Sổ tay   %s  Sinh hoạt" % [PadControls.key("journal"), PadControls.key("collection"), PadControls.key("life")]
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
	_panel = PanelContainer.new()
	_panel.custom_minimum_size.x = 424 if quest_mode else 364
	center.add_child(_panel)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 7)
	_panel.add_child(lines)
	var header := HBoxContainer.new()
	lines.add_child(header)
	_emblem.texture = BOOK_ICON
	_emblem.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	header.add_child(_emblem)
	_heading = Label.new()
	_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_heading.theme_type_variation = &"Heading"
	header.add_child(_heading)
	_description = _label(12, Color("#d8e3ca"))
	_description.custom_minimum_size.x = 398 if quest_mode else 338
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lines.add_child(_description)
	_page_button.theme_type_variation = &"CompactButton"
	_page_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	_page_button.hide()
	lines.add_child(_page_button)
	if not _page_button.pressed.is_connected(_turn_page):
		_page_button.pressed.connect(_turn_page)
	if not _description.resized.is_connected(_update_pages):
		_description.resized.connect(_update_pages, CONNECT_DEFERRED)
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
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	lines.add_child(footer)
	_navigation.theme_type_variation = &"MutedLabel"
	_navigation.size_flags_horizontal = SIZE_EXPAND_FILL
	_navigation.hide()
	footer.add_child(_navigation)
	footer.add_child(_close)
	_overlay.hide()
	# Wrapped labels can settle after the first layout, especially in an empty notebook.
	for content: Control in [_description, _empty_message, _actions, _heading]:
		if not content.minimum_size_changed.is_connected(_fit_actions):
			content.minimum_size_changed.connect(_fit_actions, CONNECT_DEFERRED)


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
