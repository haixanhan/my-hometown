extends Control

const MAP_DATA = preload("res://scripts/world_map_data.gd")
const MAP_CANVAS = preload("res://scripts/ui/world_map_canvas.gd")
const SYMBOLS = preload("res://scripts/ui/map_symbols.gd")
const TEXT := Color("#f0e3c9")
const MUTED := Color("#a7bbb1")
const BORDER := Color("#4c6966")
const QUEST_COLOR := Color("#f9c172")

var _data: MAP_DATA
var _canvas: MAP_CANVAS
var _area: Node
var _interaction: Node
var _location: Label
var _waypoint_status: Label
var _minimap_button: Button
var _clear_button: Button
var _close_button: Button
var _quest_heading: Label
var _region_buttons: Dictionary = {}
var _quest_buttons: Dictionary = {}
var _quest_positions: Dictionary = {}
var _tracked_button: Button
var _tracked_id: String


func configure(data: MAP_DATA, area: Node, interaction: Node) -> void:
	_data = data
	_area = area
	_interaction = interaction
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 90
	_data.changed.connect(_on_map_changed)
	QuestManager.quest_updated.connect(_on_quest_updated)
	hide()


func open_map() -> void:
	if visible or _interaction.is_gameplay_input_locked() or bool(_interaction.get("dialogue_open")):
		return
	_interaction.set_gameplay_input_locked(true)
	_area.set_world_map_open(true)
	if _canvas == null:
		_build_layout()
	_canvas.fit_world()
	_refresh()
	show()
	_close_button.grab_focus()


func close_map() -> void:
	if not visible:
		return
	_canvas.reset_drag()
	hide()
	_area.set_world_map_open(false)
	_interaction.set_gameplay_input_locked(false)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_world_map"):
		if visible:
			close_map()
		else:
			open_map()
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("ui_cancel"):
		close_map()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_minimap"):
		if visible or (not _interaction.is_gameplay_input_locked() and not _interaction.get("dialogue_open")):
			_data.toggle_minimap()
		get_viewport().set_input_as_handled()


func _build_layout() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color("#0c1518fa")
	_fill(self, backdrop)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 13)
	_fill(self, margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	margin.add_child(layout)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	layout.add_child(header)
	var text_column := VBoxContainer.new()
	text_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_column.add_theme_constant_override("separation", 0)
	header.add_child(text_column)
	text_column.add_child(_label("Bản đồ thế giới", 23, TEXT))
	_location = _label("", 12, MUTED)
	text_column.add_child(_location)
	var tools := HBoxContainer.new()
	tools.alignment = BoxContainer.ALIGNMENT_END
	tools.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tools.add_theme_constant_override("separation", 5)
	header.add_child(tools)
	tools.add_child(_button("−", _zoom_center.bind(1.0 / MAP_CANVAS.ZOOM_STEP)))
	tools.add_child(_button("+", _zoom_center.bind(MAP_CANVAS.ZOOM_STEP)))
	tools.add_child(_button("Toàn cảnh", func() -> void: _canvas.fit_world()))
	tools.add_child(_button("Về vị trí", func() -> void: _canvas.focus_on(_area.player_map_position(), 2.0)))
	_close_button = _button("Đóng  Esc", close_map)
	tools.add_child(_close_button)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	layout.add_child(body)
	var map_frame := PanelContainer.new()
	map_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_frame.add_theme_stylebox_override("panel", _box(Color("#182c2f"), BORDER, 1, 2))
	body.add_child(map_frame)
	var viewport_clip := Control.new()
	viewport_clip.clip_contents = true
	map_frame.add_child(viewport_clip)
	_canvas = MAP_CANVAS.new()
	_canvas.name = "MapCanvas"
	_fill(viewport_clip, _canvas)
	_canvas.configure(_data, _area)
	_build_sidebar(body)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	layout.add_child(footer)
	var controls: Label = _label("Bấm đặt mốc · Kéo xem · Cuộn thu phóng", 10, MUTED)
	controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(controls)
	footer.add_child(_label("▲ Bạn", 11, SYMBOLS.PLAYER))
	footer.add_child(_label("! Nhiệm vụ", 11, QUEST_COLOR))
	footer.add_child(_label("◆ Mốc", 11, MAP_CANVAS.WAYPOINT))
	footer.add_child(_label("□ Cửa", 11, SYMBOLS.DOOR))
	footer.add_child(_label("◇ Địa danh", 11, SYMBOLS.SITE))


func _build_sidebar(body: HBoxContainer) -> void:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 156.0
	panel.add_theme_stylebox_override("panel", _box(Color("#1a3032"), BORDER, 1, 3, 8.0))
	body.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	panel.add_child(column)
	column.add_child(_label("Khu vực", 13, TEXT))
	var region_scroll := ScrollContainer.new()
	region_scroll.name = "RegionList"
	region_scroll.custom_minimum_size.y = 56.0
	region_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	region_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	region_scroll.follow_focus = true
	column.add_child(region_scroll)
	var region_list := VBoxContainer.new()
	region_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	region_list.add_theme_constant_override("separation", 3)
	region_scroll.add_child(region_list)
	for id: String in _data.regions:
		var position: Vector2 = _data.regions[id]["bounds"].get_center()
		var button: Button = _button("", _focus_region.bind(position))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_region_buttons[id] = button
		region_list.add_child(button)

	_quest_heading = _label("Mục tiêu", 13, QUEST_COLOR)
	column.add_child(_quest_heading)
	for id: String in MAP_DATA.QUEST_IDS:
		var button: Button = _button(QuestManager.get_quest_title(id), _focus_quest.bind(id))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_quest_buttons[id] = button
		column.add_child(button)
	_tracked_button = _button("", _focus_tracked)
	_tracked_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_tracked_button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	column.add_child(_tracked_button)
	_waypoint_status = _label("", 11, MAP_CANVAS.WAYPOINT)
	column.add_child(_waypoint_status)
	_clear_button = _button("Xóa mốc", _data.clear_waypoint)
	column.add_child(_clear_button)
	_minimap_button = _button("", _data.toggle_minimap)
	column.add_child(_minimap_button)


func _refresh() -> void:
	var player_position: Vector2 = _area.player_map_position()
	var region: Dictionary = _data.regions.get(_data.region_at(player_position), {})
	_location.text = str(region.get("name", ""))
	if _area.is_player_indoors():
		_location.text = "Trong nhà · " + _location.text
	for id: String in _region_buttons:
		var known: bool = _data.is_discovered(id)
		var detail: String = "Đã khám phá" if known else "Chưa khám phá"
		var bullet: String = "●" if known else "○"
		var button: Button = _region_buttons[id]
		button.text = "%s  %s" % [bullet, _data.regions[id]["name"]]
		button.tooltip_text = detail
	_quest_positions.clear()
	_tracked_id = ""
	for marker: Dictionary in _data.quest_markers():
		_quest_positions[marker["id"]] = marker["position"]
		if not _quest_buttons.has(marker["id"]):
			_tracked_id = marker["id"]
	for id: String in _quest_buttons:
		_quest_buttons[id].visible = _quest_positions.has(id)
	_tracked_button.visible = not _tracked_id.is_empty()
	if _tracked_button.visible:
		_tracked_button.text = QuestManager.get_quest_title(_tracked_id)
	_quest_heading.visible = not _quest_positions.is_empty()
	var has_mark: bool = _data.waypoint.is_finite()
	_waypoint_status.text = "Chưa đặt mốc"
	if has_mark:
		var distance: int = roundi(player_position.distance_to(_data.waypoint) / _data.tile_size.x)
		_waypoint_status.text = "Mốc cách %d ô" % distance
	_clear_button.disabled = not has_mark
	_minimap_button.text = ("Minimap bật" if _data.minimap_visible else "Minimap tắt") + "  [N]"
	_canvas.queue_redraw()


func _on_quest_updated(_id: String, _status: int) -> void:
	_on_map_changed()


func _on_map_changed() -> void:
	if visible:
		_refresh()


func _zoom_center(factor: float) -> void:
	_canvas.zoom_at(factor, _canvas.size * 0.5)


func _focus_region(position: Vector2) -> void:
	_canvas.focus_on(position, 1.8)


func _focus_quest(id: String) -> void:
	if _quest_positions.has(id):
		_canvas.focus_on(_quest_positions[id], 2.5)


func _focus_tracked() -> void:
	_focus_quest(_tracked_id)


func _label(value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _button(value: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = value
	button.add_theme_font_size_override("font_size", 12)
	button.add_theme_stylebox_override("normal", _box(Color("#294548"), BORDER, 1, 3, 6.0))
	button.add_theme_stylebox_override("hover", _box(Color("#385957"), Color("#96b1a0"), 1, 3, 6.0))
	button.add_theme_stylebox_override("pressed", _box(Color("#1b3739"), QUEST_COLOR, 1, 3, 6.0))
	button.add_theme_stylebox_override("disabled", _box(Color("#24383a"), BORDER, 1, 3, 6.0))
	var focus: StyleBoxFlat = _box(Color.TRANSPARENT, QUEST_COLOR, 1, 3, 6.0)
	focus.draw_center = false
	button.add_theme_stylebox_override("focus", focus)
	button.pressed.connect(action)
	return button


func _box(background: Color, border: Color, width: int, radius: int, padding: float = 0.0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = background
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	box.content_margin_left = padding
	box.content_margin_right = padding
	box.content_margin_top = 4.0 if padding > 0.0 else 1.0
	box.content_margin_bottom = box.content_margin_top
	return box


func _fill(parent: Control, child: Control) -> void:
	parent.add_child(child)
	child.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
