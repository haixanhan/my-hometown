extends RefCounted

# Use the same controls and settings file in both menus.
static func insert(contents: VBoxContainer, above: Control, below: Control = null) -> void:
	contents.add_theme_constant_override("separation", 3 if below != null else 5)
	var rows := [
		["Density", "Mật độ môi trường", ["Thấp", "Vừa", "Cao"], AudioManager.density],
		["Chatter", "Hội thoại đời thường", ["Tắt", "Bật"], int(AudioManager.chatter)],
		["TextSize", "Cỡ chữ đọc", ["Chuẩn", "Lớn"], int(AudioManager.large_text)],
		["ReadingSpeed", "Tốc độ hội thoại", ["Chậm", "Chuẩn", "Nhanh", "Hiện ngay"], AudioManager.reading_speed],
	]
	var preview := Label.new()
	preview.name = "ReadingPreview"
	preview.text = "Mình ghé chợ nhé!"
	preview.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	preview.custom_minimum_size.y = 26
	preview.add_theme_color_override("font_color", Color("#ffdb94"))
	preview.add_theme_font_size_override("font_size", 18 if AudioManager.large_text else 14)
	var last := above
	for i in rows.size():
		var row := HBoxContainer.new()
		row.name = rows[i][0]
		contents.add_child(row)
		if below != null:
			contents.move_child(row,below.get_index())
		var caption := Label.new()
		caption.text = rows[i][1]
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(caption)
		var menu := OptionButton.new()
		menu.name = "Options"
		menu.accessibility_name = caption.text
		menu.custom_minimum_size.x = 104
		row.add_child(menu)
		for text: String in rows[i][2]:
			menu.add_item(text)
		menu.select(rows[i][3])
		var change := AudioManager.set_environment_option.bind(i) if i < 2 else _change_reading.bind(i, preview)
		if not menu.item_selected.is_connected(change):
			menu.item_selected.connect(change)
		menu.focus_neighbor_top = menu.get_path_to(last)
		last.focus_neighbor_bottom = last.get_path_to(menu)
		last = menu
	contents.add_child(preview)
	if below != null:
		contents.move_child(preview, below.get_index())
		last.focus_neighbor_bottom = last.get_path_to(below)
		below.focus_neighbor_top = below.get_path_to(last)


static func _change_reading(choice: int, row: int, preview: Label) -> void:
	var large := choice == 1 if row == 2 else AudioManager.large_text
	var speed := choice if row == 3 else AudioManager.reading_speed
	AudioManager.set_reading_options(large, speed)
	preview.add_theme_font_size_override("font_size", 18 if large else 14)
	var old: Tween = preview.get_meta("typing") if preview.has_meta("typing") else null
	if old != null and old.is_valid():
		old.kill()
	preview.visible_ratio = 1.0
	var rate := AudioManager.READING_SPEEDS[speed]
	if rate > 0:
		var tween := preview.create_tween()
		preview.set_meta("typing", tween)
		tween.tween_property(preview, "visible_ratio", 1.0, preview.text.length() / rate).from(0.0)
