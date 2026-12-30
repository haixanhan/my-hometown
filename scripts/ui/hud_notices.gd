extends Label
## One notice at a time across both activity panels. Lower rank wins.
const DURATIONS := [5.0, 3.5, 2.5, 2.0]
const COLORS := ["#ffad9e", "#ffdc88", "#fff1cc", "#c2e3db"]
var pending: Array[Dictionary] = []
var current: Dictionary = {}
var manager: Node
var clock := 0.0
var bindings: Dictionary


func setup(interaction: Node) -> void:
	manager = interaction
	mouse_filter = MOUSE_FILTER_IGNORE
	z_index = 97
	position = Vector2(232,39)
	size = Vector2(238,0)
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_theme_font_size_override("font_size", 12 if AudioManager.large_text else 11)
	var box := StyleBoxFlat.new()
	box.bg_color = Color("#10282bee")
	box.set_content_margin_all(5)
	box.set_corner_radius_all(4)
	add_theme_stylebox_override("normal",box)
	hide()


func important() -> bool:
	return not current.is_empty() and current.rank <= 1


func post(message: String, rank := 2, category := "") -> void:
	if message.is_empty():
		return
	if message.contains("Chưa ghi được bản lưu") or message.contains("Không thể lưu"):
		rank = 0
		category = "save"
	if not category.is_empty():
		cancel(category)
	for row: Dictionary in [current] + pending:
		if not row.is_empty() and message in row.message.split("\n") and row.rank <= rank:
			return
	var next := {"message":message, "rank":rank, "left":DURATIONS[rank], "at":clock, "tag":category}
	if not current.is_empty():
		if rank < current.rank:
			if current.rank < 3:
				pending.push_front(current)
			current = {}
		elif rank == 2 and current.rank == 2 and category == "" and current.tag == "" and clock-current.at <= 1.5 and not current.message.contains("\n") and current.message.length()+message.length() <= 90 and message.get_slice(" ",0) == current.message.get_slice(" ",0):
			next.message = current.message+"\n"+message
			current = {}
	if current.is_empty():
		current = next
		refresh()
	else:
		pending.append(next)


func cancel(category: String) -> void:
	pending = pending.filter(func(row: Dictionary) -> bool: return row.tag != category)
	if current.get("tag") == category:
		current = {}
		hide()


func refresh() -> void:
	if current.is_empty():
		hide()
		return
	text = current.message.format(bindings)
	add_theme_color_override("font_color",Color(COLORS[current.rank]))
	size.y = 0
	visible = not _blocked()


func _blocked() -> bool:
	return manager.dialogue_open or (manager.gameplay_input_locked and current.get("rank",2) != 0)


func clear_optional() -> void:
	pending = pending.filter(func(row: Dictionary) -> bool: return row.rank <= 1)
	if not important():
		current = {}
		hide()


func _process(delta: float) -> void:
	clock += delta
	if not current.is_empty():
		visible = not _blocked()
		if visible:
			current.left -= delta
		if current.left > 0 and (current.rank < 3 or clock-current.at < 6):
			return
		current = {}
		hide()
	while not pending.is_empty():
		var index := 0
		for i in pending.size():
			if pending[i].rank < pending[index].rank:
				index = i
		var entry: Dictionary = pending.pop_at(index)
		if entry.rank == 3 and clock-entry.at > 6:
			continue
		current = entry
		refresh()
		break
