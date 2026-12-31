extends Control

const ART = preload("res://scripts/ui/pad_art.gd")
const DB = preload("res://scripts/item_database.gd")
var screen: Control
var life: Node
var _time := 0.0
var _next := 0.0
var _title := ""
var _detail := ""
var _deny := false
var _verb := ""


func setup(ui: Control, controller: Node) -> void:
	screen = ui
	life = controller
	name = "PadHotbar"
	mouse_filter = MOUSE_FILTER_IGNORE
	screen.hotbar.add_child(self)
	z_index = 1
	if not life._interaction.input_device_changed.is_connected(_device):
		life._interaction.input_device_changed.connect(_device)
	_device(life._interaction.using_gamepad)


func _device(pad: bool) -> void:
	# Leave the energy readout at x=110..224 clear of the left arrow.
	screen.hotbar.offset_left = -65 if pad else -86
	screen.hotbar.offset_right = 107 if pad else 86
	visible = pad
	set_process(pad)
	if pad:
		describe()
	else:
		for slot: Control in screen._hotbar_slots:
			slot.item_icon.modulate = Color.WHITE


func describe() -> void:
	if not visible:
		return
	_time = 2.0
	_update_items()


func _reason(id: String, item: Dictionary) -> String:
	if id == InventoryManager.TICKET:
		if not life.state.order.is_empty():
			return "Đang chờ giao món"
		if screen.ticket_used:
			return "Đã dùng phiếu hôm nay"
	elif id == InventoryManager.ROD:
		return life.fishing.game.blocked_reason().format({"life":PadControls.key("life")})
	elif item.get("energy",0) > 0 and life.state.energy >= 100:
		return "Năng lượng đã đầy"
	return ""


func _update_items() -> void:
	_next = 0.25
	var selected: int = screen.get_selected_hotbar_index()
	for i in screen._hotbar_slots.size():
		var slot: Control = screen._hotbar_slots[i]
		var id: String = InventoryManager.slots[i].get("item_id","")
		var item := DB.get_definition(id)
		var why := _reason(id,item)
		slot.item_icon.modulate = Color.WHITE if why.is_empty() else Color("#85878c")
		if i != selected:
			continue
		_title = item.get("display_name","")
		_verb = "Thả câu" if id == InventoryManager.ROD else ("Đặt món" if id == InventoryManager.TICKET else "Dùng")
		_deny = not why.is_empty()
		_detail = why if _deny else ("+%d năng lượng" % item.energy if item.has("energy") else _verb)
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_next -= delta
	if _time > 0:
		_time -= delta
		if _time <= 0:
			queue_redraw()
	if _next <= 0:
		_update_items()


func _draw() -> void:
	ART.badge(self,Vector2(-15,18),JOY_BUTTON_DPAD_LEFT)
	ART.badge(self,Vector2(187,18),JOY_BUTTON_DPAD_RIGHT)
	if _title.is_empty():
		return
	var slot: Control = screen._hotbar_slots[screen.get_selected_hotbar_index()]
	draw_rect(Rect2(slot.position+screen.hotbar_slot_container.position,slot.size).grow(1),ART.GOLD,false,2)
	ART.plate(self,Rect2(208,5,91,26),Color("#152d32f5"))
	ART.badge(self,Vector2(221,18),PadControls.bindings.use)
	ART.text(self,Vector2(240,22),_verb,11,ART.CREAM if not _deny else Color("#c9c5b8"),59,HORIZONTAL_ALIGNMENT_LEFT)
	if _time > 0:
		var width := 248 if _deny else 188
		var x := 86 - width/2
		ART.plate(self,Rect2(x,-44,width,40),Color("#152d32f5"))
		ART.text(self,Vector2(x,-29),_title,12,ART.GOLD,width)
		ART.text(self,Vector2(x,-13),_detail,11,Color("#ffad97") if _deny else ART.CREAM,width)
