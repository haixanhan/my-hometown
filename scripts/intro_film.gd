extends Control

signal finished(profile: Dictionary)

const ART = preload("res://scripts/intro_art.gd")
const SOUND = preload("res://scripts/intro_sound.gd")
const GOLD := Color("ffd58e")
const PAPER := Color("fff3d6")
const TEAL := Color("173d3f")
const REPLIES := ["Sao mẹ biết hay vậy?", "Con sẽ ghé chợ ngay ạ.", "Mẹ yên tâm nhé!"]
const LINES := [
	[1.9,4.9,"","Này… đến hôm đó nhớ ra chơi nhé!"],
	[5.0,6.4,"","Ừ!"],
	[6.65,8.6,"","Cốc… cốc…"],
	[9.0,12.98,"h0","Dạo gần đây, mình hay mơ thấy một con ngõ nhỏ."],
	[13.0,15.4,"h1","Có một cái cây thật lớn."],
	[15.45,18.99,"h2","Và hình như có ai đó đang gọi mình."],
	[19.05,22.5,"h3","Nhưng cứ tỉnh dậy là mình lại quên mất."],
	[23.05,24.7,"m0","Con sắp tới chưa?"],
	[24.75,26.5,"h4","Sắp rồi mẹ ạ."],
	[26.55,30.5,"m1","Nhà mẹ nhờ người quen tìm cho con gần chợ lắm."],
	[30.55,33.57,"m2","Có gì cứ hỏi mọi người trong xóm."],
	[33.6,36.45,"m3","Người ở đấy tốt bụng lắm."],
	[36.55,38.0,"h5",""],
	[38.0,38.95,"","Mẹ đang nhập tin nhắn…"],
	[38.95,40.0,"","Nhớ ăn sáng đấy."],
	[40.0,43.5,"h7","Hôm nay là ngày đầu tiên mình chuyển ra ở riêng."],
	[43.53,46.66,"h8","Một căn nhà nhỏ, một chiếc vali…"],
	[46.68,50.29,"h9","Và số tiền mẹ dặn phải tiêu cho tiết kiệm."],
	[50.31,51.8,"h11","Chợ thì gần."],
	[51.82,53.55,"h12","Đồ ăn thì ngon."],
	[53.57,56.73,"h13","Hàng xóm thì lúc nào cũng có chuyện để kể."],
	[56.75,60.68,"h15","Mình cứ nghĩ đây sẽ là một khởi đầu hoàn toàn mới."],
	[60.7,62.1,"h16","Nhưng mà…"],
	[62.15,65.35,"h17","Sao nơi này trông quen thế nhỉ?"],
]
var art := ART.new()
var sound := SOUND.new()
var subtitle: Label
var luggage: Label
var logo: Label
var skip := Button.new()
var phone := PanelContainer.new()
var chat := VBoxContainer.new()
var prompt := PanelContainer.new()
var form := VBoxContainer.new()
var field := LineEdit.new()
const NAME_SUGGESTIONS := ["An", "Hải Anh", "Minh", "Linh", "Bình", "Ngọc"]
var _name_hint := Label.new()
var _typed_name := ""
var _suggestion := 0
var send := Button.new()
var answers: Array[Button] = []
var rows: Array[Label] = []
var profile := {"name":"","reply":0}
var replay := false
var special := false
var elapsed := 0.0
var cursor := 0
var waiting := ""
var asked := false
var replied := false
var done := false
var gamepad := false


func label(words: String,px: int,color: Color) -> Label:
	var l := Label.new()
	l.text = words
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func card(target: Control,tint: Color,margin: int) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.set_corner_radius_all(7)
	style.content_margin_left = margin
	style.content_margin_right = margin
	style.content_margin_top = margin/2.0
	style.content_margin_bottom = margin/2.0
	target.add_theme_stylebox_override("normal" if target is Label else "panel",style)


func start(view_only: bool,matched: bool,saved: Dictionary) -> void:
	replay = view_only
	special = matched and view_only
	if replay:
		profile = saved.duplicate()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(art)
	art.special = special
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sound)
	luggage = label("",12,TEAL)
	add_child(luggage)
	card(luggage,PAPER,5)
	luggage.hide()
	subtitle = label("",18 if AudioManager.large_text else 16,PAPER)
	add_child(subtitle)
	subtitle.position = Vector2(8,302 if AudioManager.large_text else 309)
	subtitle.size = Vector2(624,56 if AudioManager.large_text else 49)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	logo = label("PHỐ NHÀ MÌNH",36,GOLD)
	add_child(logo)
	logo.position = Vector2(0,126)
	logo.size = Vector2(640,60)
	var title := label("✧    Một Góc Phố Nhỏ    ✧",17,PAPER)
	logo.add_child(title)
	title.position = Vector2(0,62)
	title.size.x = 640
	logo.modulate.a = 0
	add_child(phone)
	phone.position = Vector2(28,33)
	phone.custom_minimum_size = Vector2(370,274)
	card(phone,Color("102f37fa"),13)
	phone.add_child(chat)
	chat.add_theme_constant_override("separation",4)
	var head := HBoxContainer.new()
	chat.add_child(head)
	var sender := label("Mẹ",14,GOLD)
	sender.size_flags_horizontal = SIZE_EXPAND_FILL
	sender.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.add_child(sender)
	head.add_child(label("06:42",13,PAPER))
	chat.add_child(HSeparator.new())
	phone.hide()
	add_child(prompt)
	prompt.position = Vector2(145,106)
	prompt.custom_minimum_size.x = 350
	card(prompt,Color("132d35fa"),16)
	prompt.add_child(form)
	form.add_child(label("Ghi tên lên thẻ hành lý",17,GOLD))
	field.placeholder_text = "Tên của bạn · tối đa 16 ký tự"
	field.max_length = 16
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	form.add_child(field)
	_name_hint.text = "←  Chọn tên  →     ·     "+PadControls.label(0)+" xác nhận"
	_name_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_hint.theme_type_variation = &"StatusLabel"
	_name_hint.hide()
	form.add_child(_name_hint)
	if not field.text_changed.is_connected(_remember_name):
		field.text_changed.connect(_remember_name)
	if not field.text_submitted.is_connected(_submit):
		field.text_submitted.connect(_submit)
	form.add_child(send)
	send.text = "Cất thẻ và đi tiếp"
	if not send.pressed.is_connected(_submit):
		send.pressed.connect(_submit)
	prompt.hide()
	for i in REPLIES.size():
		var b := Button.new()
		b.text = REPLIES[i]
		b.position = Vector2(407,132+38*i)
		b.size = Vector2(221,32)
		var action := _reply.bind(i)
		if not b.pressed.is_connected(action):
			b.pressed.connect(action)
		add_child(b)
		b.hide()
		answers.append(b)
	add_child(skip)
	gamepad = PadControls.active
	skip.text = "Bỏ qua  ·  " + (PadControls.label(1) if gamepad else "Esc")
	_name_hint.visible = gamepad
	skip.position = Vector2(513,9)
	skip.size = Vector2(114,31)
	skip.focus_mode = FOCUS_NONE
	if not skip.pressed.is_connected(finish):
		skip.pressed.connect(finish)
	art.advance(0)


func _input(event: InputEvent) -> void:
	if done:
		return
	if event is InputEventJoypadButton or event is InputEventKey:
		PadControls.observe(event)
		_name_hint.text = "←  Chọn tên  →     ·     "+PadControls.label(0)+" xác nhận"
		gamepad = event is InputEventJoypadButton
		skip.text = "Bỏ qua  ·  "+PadControls.label(1) if gamepad else "Bỏ qua  ·  Esc"
		_name_hint.visible = gamepad
	if waiting == "name" and event is InputEventJoypadButton and event.pressed:
		if event.button_index in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
			var direction := 1 if event.button_index == JOY_BUTTON_DPAD_RIGHT else -1
			_suggestion = posmod(_suggestion + direction, NAME_SUGGESTIONS.size() + 1)
			field.text = _typed_name if _suggestion == 0 else NAME_SUGGESTIONS[_suggestion - 1]
			send.grab_focus()
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B):
		get_viewport().set_input_as_handled()
		finish()


func _remember_name(value: String) -> void:
	_typed_name = value
	_suggestion = 0


func _submit(_text := "") -> void:
	if waiting != "name":
		return
	profile.name = field.text.strip_edges()
	field.release_focus()
	prompt.hide()
	waiting = ""
	sound.hold(false)


func _reply(i: int) -> void:
	if waiting != "reply":
		return
	profile.reply = i
	for button: Button in answers:
		button.hide()
	waiting = ""
	sound.hold(false)


func _message(words: String,mine: bool) -> void:
	var row := label(words,13,TEAL if mine else PAPER)
	row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.custom_minimum_size.x = minf(301,row.get_theme_font("font").get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x+20)
	row.size_flags_horizontal = SIZE_SHRINK_END if mine else SIZE_SHRINK_BEGIN
	card(row,GOLD if mine else Color("28545a"),8)
	var bubble := row.get_theme_stylebox("normal") as StyleBoxFlat
	if mine:
		bubble.corner_radius_bottom_right = 0
	else:
		bubble.corner_radius_bottom_left = 0
	row.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	chat.add_child(row)
	rows.append(row)


func _cue(i: int) -> void:
	var words: String = LINES[i][3]
	var clip: String = LINES[i][2]
	if special:
		match i:
			0: words = "Tí ơi… đến hôm đó nhớ ra chơi nhé!"
			2: words = "Cốc… cốc…      Cốc!"
			23:
				words = "Hóa ra mình đã trở về nhà."
				clip = "h18"
	if i == 15 and profile.reply == 1:
		words = "Mẹ bảo khu phố này dễ thương lắm."
		clip = "h10"
	if i == 16 and profile.reply == 1:
		words = "Nghe cũng được đấy chứ."
		clip = "h14"
	if i == 17 and profile.reply == 1:
		words = "Hôm nay là ngày đầu tiên mình chuyển ra ở riêng."
		clip = "h7"
	if i in range(7,15):
		phone.show()
		if i == 12:
			words = REPLIES[profile.reply]
			if profile.reply != 0:
				clip = ""
		if i == 13 and profile.reply == 2:
			clip = "h6"
		if i == 14:
			rows.pop_back().queue_free()
		_message(words,i in [8,12])
		subtitle.text = "Mẹ lúc nào cũng thế." if i>=13 and profile.reply == 2 else ""
	else:
		phone.hide()
		subtitle.text = words
	sound.speak(clip)


func _process(delta: float) -> void:
	if done:
		return
	if not waiting.is_empty():
		return
	elapsed += delta
	if not replay and not asked and elapsed >= 22.55:
		elapsed = 22.55
		asked = true
		waiting = "name"
		prompt.show()
		if gamepad:
			send.grab_focus()
		else:
			field.grab_focus()
		sound.hold(true)
	if not replay and not replied and elapsed >= 36.48:
		elapsed = 36.48
		replied = true
		waiting = "reply"
		for button: Button in answers:
			button.show()
		answers[0].grab_focus()
		sound.hold(true)
	art.advance(elapsed)
	sound.advance(elapsed,special)
	while cursor < LINES.size() and elapsed >= LINES[cursor][0]:
		_cue(cursor)
		cursor += 1
	if cursor > 0 and elapsed > LINES[cursor-1][1]:
		subtitle.text = ""
	luggage.visible = elapsed>=59.8 and elapsed<63.95 and not profile.name.is_empty()
	if luggage.visible:
		luggage.text = profile.name
		luggage.reset_size()
		luggage.position = Vector2(roundf(271-luggage.size.x/2),123)
	logo.modulate.a = smoothstep(64.3,65.4,elapsed)
	if elapsed >= 67.5:
		finish()


func finish() -> void:
	if done:
		return
	done = true
	sound.stop()
	hide()
	finished.emit(profile.duplicate())
	queue_free()
