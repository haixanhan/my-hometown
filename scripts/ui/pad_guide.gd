extends Control

const ART = preload("res://scripts/ui/pad_art.gd")
const TABS := ["Sơ đồ", "Đổi nút", "Tùy chỉnh"]
const OPTIONS := ["Biểu tượng", "Độ rung", "Độ nhạy cần trái", "Vùng chết", "Thử rung", "Khôi phục mặc định"]
const ROW := 26
var page := 0
var cursor := 0
var capture := false
var reset_pending := false
var last := -1
var axis := Vector2.ZERO
var _stick := Vector2.ZERO
var _owner_button: Control
var _was_paused: bool
var _message := ""


static func show_over(parent: Control, back: Control = null) -> void:
	var view := new()
	view.name = "PadGuide"
	view._owner_button = back
	parent.add_child(view)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	z_index = 200
	focus_mode = FOCUS_ALL
	grab_focus()
	_was_paused = get_tree().paused
	get_tree().paused = true
	if not PadControls.labels_changed.is_connected(queue_redraw):
		PadControls.labels_changed.connect(queue_redraw)


func _exit_tree() -> void:
	PadControls.stop()
	get_tree().paused = _was_paused
	if is_instance_valid(_owner_button) and _owner_button.is_visible_in_tree():
		_owner_button.grab_focus.call_deferred()


func _change_page(index: int) -> void:
	page = posmod(index,3)
	cursor = 0
	capture = false
	reset_pending = false
	_message = ""
	last = -1
	queue_redraw()


func _rows() -> int:
	return PadControls.DEFAULTS.size() if page == 1 else OPTIONS.size()


func _press(direction: int) -> void:
	if page == 1:
		capture = true
		_message = "Nhấn nút mới trên tay cầm"
		return
	if page != 2:
		return
	match cursor:
		0: PadControls.layout = posmod(PadControls.layout+direction,3)
		1: PadControls.vibration = clampi(PadControls.vibration+direction*5,0,100)
		2: PadControls.sensitivity = clampi(PadControls.sensitivity+direction*5,60,160)
		3: PadControls.deadzone = clampi(PadControls.deadzone+direction*5,5,45)
		4:
			if PadControls.device not in Input.get_connected_joypads():
				_message = "Chưa kết nối tay cầm."
			elif PadControls.vibration == 0:
				_message = "Đang tắt rung."
			else:
				PadControls.pulse(0.7,0.18,true,true)
				_message = "Đã gửi hai nhịp rung."
			return
		5:
			if not reset_pending:
				reset_pending = true
				_message = "Xác nhận lần nữa để đặt lại."
				return
			reset_pending = false
			_message = "Đã đặt lại." if PadControls.reset_profile() else "Chưa lưu được."
			return
	if not PadControls.save_profile():
		_message = "Chưa lưu được."
	if cursor == 1:
		PadControls.stop()


func _assign(code: int) -> void:
	var key: String = PadControls.DEFAULTS.keys()[cursor]
	if not PadControls.allowed(key,code):
		_message = "Nút cố định. Hãy chọn nút khác."
		return
	capture = false
	_message = "Đã lưu. Xem các nút bên phải." if PadControls.assign(key,code) else "Chưa lưu được."


func _input(event: InputEvent) -> void:
	if is_queued_for_deletion():
		return
	get_viewport().set_input_as_handled()
	PadControls.observe(event)
	if event is InputEventJoypadMotion:
		if event.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
			axis[event.axis] = event.axis_value
			if page == 0 and axis.length() > 0.25:
				last = JOY_BUTTON_LEFT_STICK
			var step := Vector2.ZERO
			for i in 2:
				if absf(axis[i]) > 0.62:
					step[i] = signf(axis[i])
			if step != _stick and not capture and page > 0:
				_move(step)
			_stick = step
		elif event.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT] and event.axis_value > 0.6:
			last = PadControls.LT if event.axis == JOY_AXIS_TRIGGER_LEFT else PadControls.RT
			if capture:
				_assign(last)
		queue_redraw()
		return
	if not event.is_pressed() or event.is_echo():
		return
	if event is InputEventJoypadButton:
		last = event.button_index
	queue_redraw()
	if event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and last == JOY_BUTTON_START):
		if capture or reset_pending:
			capture = false
			reset_pending = false
			_message = ""
		else:
			queue_free()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var pos: Vector2 = event.position
		if pos.y >= 308 and pos.x >= 513:
			queue_free()
		elif pos.y < 60 and pos.x >= 266 and pos.x < 611:
			_change_page(int((pos.x-266)/115))
		elif page > 0 and pos.x >= 326 and pos.y >= 78 and pos.y < 78+_rows()*ROW:
			var next := int((pos.y-78)/ROW)
			if cursor != next:
				reset_pending = false
				_message = ""
			cursor = next
			_press(-1 if pos.x < 545 else 1)
		return
	if capture:
		if event is InputEventJoypadButton:
			_assign(last)
		return
	if event is InputEventJoypadButton and last in [9,10]:
		_change_page(page + (1 if last == 10 else -1))
		last = event.button_index
	elif event is InputEventKey and event.keycode in [KEY_TAB,KEY_PAGEUP,KEY_PAGEDOWN]:
		_change_page(page + (-1 if event.keycode == KEY_PAGEUP or event.shift_pressed else 1))
	elif event.is_action_pressed("ui_up"):
		_move(Vector2.UP)
	elif event.is_action_pressed("ui_down"):
		_move(Vector2.DOWN)
	elif event.is_action_pressed("ui_left"):
		_move(Vector2.LEFT)
	elif event.is_action_pressed("ui_right"):
		_move(Vector2.RIGHT)
	elif event.is_action_pressed("ui_accept"):
		_press(1)


func _move(step: Vector2) -> void:
	if page == 0 or step == Vector2.ZERO:
		return
	_message = ""
	reset_pending = false
	if step.y:
		cursor = posmod(cursor+int(step.y),_rows())
	elif page == 2 and cursor < 4:
		_press(int(step.x))


func _line(x: int, y: int, text: String, color := ART.CREAM, font := 12, width := 280) -> void:
	ART.text(self,Vector2(x,y),text,font,color,width,HORIZONTAL_ALIGNMENT_LEFT)


func _draw() -> void:
	draw_rect(Rect2(0,0,640,360),Color("#08191cea"))
	ART.plate(self,Rect2(14,13,612,334),ART.GOLD,6)
	ART.plate(self,Rect2(16,15,608,330),Color("#173435"),5)
	_line(33,45,"Điều khiển",ART.GOLD,19)
	for i in 3:
		var x := 266 + i*115
		if page == i:
			ART.plate(self,Rect2(x,24,111,30),Color("#316259"))
			draw_rect(Rect2(x+10,53,91,2),ART.GOLD)
		ART.text(self,Vector2(x,44),TABS[i],13,ART.GOLD if page == i else ART.CREAM,111)
	draw_rect(Rect2(31,63,578,1),Color("#547068"))
	var selected := last
	if page == 1 and not capture:
		selected = PadControls.bindings[PadControls.DEFAULTS.keys()[cursor]]
	ART.gamepad(self,Vector2(21,86),selected,axis)
	var current := "PlayStation" if PadControls.sony else "Xbox"
	var name_line := Input.get_joy_name(PadControls.device) if PadControls.device in Input.get_connected_joypads() else "Chưa kết nối"
	ART.text(self,Vector2(25,82),current+"   ·   "+name_line,11,Color("#b1d4ba"),286)
	var message := _message
	if page == 0:
		var rows := [["Cần trái","Di chuyển"],[PadControls.key("sprint"),"Giữ để chạy"],[PadControls.label(0),"Tương tác / xác nhận"],
			[PadControls.label(1),"Hủy / quay lại"],["← →","Chọn vật phẩm"],[PadControls.key("use"),"Dùng vật phẩm"],
			[PadControls.key("bag"),"Tủ đồ tại nhà"],[PadControls.key("journal"),"Nhiệm vụ"],[PadControls.key("collection"),"Sổ khám phá"],
			[PadControls.key("life"),"Sổ sinh hoạt"],[PadControls.key("map"),"Bản đồ"],["↑   /   ↓","Bản đồ nhỏ / hướng dẫn"],[PadControls.label(6),"Tạm dừng và cài đặt"]]
		var lit := -1
		if last in range(15) or last in [100,101]:
			lit = {0:2,1:3,6:12,7:0,11:11,12:11,13:4,14:4}.get(last,-1)
			if last in PadControls.bindings.values():
				lit = [5,6,7,8,9,10,1][PadControls.DEFAULTS.keys().find(PadControls.bindings.find_key(last))]
		for i in rows.size():
			var y := 83+i*18
			if lit == i:
				ART.plate(self,Rect2(327,y-13,280,18),Color("#38625a"))
				message = rows[i][1]
			_line(336,y,rows[i][0],ART.GOLD,12,70)
			_line(409,y,rows[i][1],ART.CREAM,12,200)
		if message == "":
			message = "Nhấn thử một nút để xem chức năng"
	else:
		var values := [["Tự động","Xbox","PS"][PadControls.layout],str(PadControls.vibration)+"%",str(PadControls.sensitivity)+"%",str(PadControls.deadzone)+"%","", ""]
		for i in _rows():
			var y := 78+i*ROW
			if i == cursor:
				ART.plate(self,Rect2(326,y,281,ROW-1),Color("#38625a"))
				draw_rect(Rect2(326,y+3,3,19),ART.GOLD)
			var title: String = PadControls.TITLES.values()[i] if page == 1 else OPTIONS[i]
			var value: String = PadControls.key(PadControls.DEFAULTS.keys()[i]) if page == 1 else values[i]
			_line(338,y+17,title,ART.CREAM,12,163)
			if page == 2 and i < 4:
				value = "‹  "+value+"  ›"
			ART.text(self,Vector2(495,y+17),value,12,ART.GOLD,105)
		if page == 1:
			_line(331,278,"Nút đã dùng sẽ đổi chỗ. Giữ nguyên",Color("#b1d4ba"),11)
			_line(331,294,"xác nhận, hủy, Menu và phím hướng.",Color("#b1d4ba"),11)
		else:
			_line(331,262,"Vùng chết giúp tránh tự đi khi thả cần.",Color("#b1d4ba"),11)
			_line(331,280,"Chọn 0% để tắt rung.",Color("#b1d4ba"),11)
		if message == "":
			message = "Chọn lệnh, nhấn xác nhận rồi bấm nút mới" if page==1 else "↑ ↓  Chọn dòng     ← →  Điều chỉnh"
	ART.text(self,Vector2(22,295),message,11,ART.GOLD,296)
	draw_rect(Rect2(31,308,578,1),Color("#547068"))
	_line(34,332,(PadControls.label(9)+" / "+PadControls.label(10) if PadControls.active else "Tab")+"  Đổi trang",Color("#b1d4ba"),12,466)
	_line(520,332,(PadControls.label(1) if PadControls.active else "Esc")+"  "+("Hủy" if capture or reset_pending else "Đóng"),ART.GOLD,12,88)
