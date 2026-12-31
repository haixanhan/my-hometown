extends Control
const PORTRAIT = preload("res://scripts/festival_portrait.gd")
const YARD = preload("res://scripts/festival_layout.gd")
const PAST = preload("res://scripts/p7_art.gd")
const CREAM := Color("#fff4d0")
const INK := Color("#21182eeb")
var camera: Camera2D
var origin: Vector2
var print_texture: ImageTexture
var posed_actors: Array[CanvasItem] = []
var scene := PORTRAIT.new()
var pan := Vector2.ZERO
var zoom_step := 0
var photo: Image
var hold := 0.0
var ready_for_review := false
var remembered := false
var reduced := false
var replay := false
var pad := false
var reunion: String


func begin(story: Node, life: RefCounted, gamepad: bool, lens: Camera2D) -> void:
	size = Vector2(640,360)
	pad = gamepad
	remembered = story.state.p7.stage == 15
	reduced = story.yard.reduced
	replay = story.festival.party_done
	reunion = "Bà Hai kéo ghế cho Chú Bảy. «Mười năm rồi mới lại có tấm ảnh chung.»" if story.festival.response("reconcile") == "direct" else "Chú Bảy gọi Bà Hai. «Sang năm mình lại chụp ở đây nhé!»"
	camera = lens
	origin = camera.offset
	var yard: YARD = story.yard
	yard.show.posing = true
	yard.show.z_index = 50
	scene.z_index = 51
	scene.material = yard.show.material
	scene.show_node = yard.show
	yard.add_child(scene)
	scene.arrange(story,life)
	# The posed sprites temporarily take over from their in-world counterparts.
	for actor: CanvasItem in [story.points.festival, story.points.tuan, story.points.get("co_man"), yard.get_node_or_null("BacNam"), yard.vendor]:
		if actor and actor.visible:
			posed_actors.append(actor)
			actor.hide()
	_frame()


func restore() -> void:
	hide()
	for actor in posed_actors:
		if is_instance_valid(actor):
			actor.show()
	posed_actors.clear()


func _frame() -> void:
	var t := smoothstep(0.1, 1.65, scene.clock)
	camera.zoom = Vector2.ONE * lerpf(1.83, 2.0 + zoom_step*0.04, t)
	camera.offset = origin + (Vector2(-10,-8) + pan / camera.zoom) * t
	camera.force_update_scroll()


func control(event: InputEvent) -> void:
	pad = event is InputEventJoypadButton
	if event.is_action_pressed("ui_cancel"):
		if ready_for_review:
			hold = 20
		else:
			scene.countdown = 3
		return
	if scene.countdown >= 0:
		return
	if event.is_action_pressed("ui_accept") or (event is InputEventKey and event.keycode == KEY_SPACE):
		scene.countdown = 0
	elif (pad and event.button_index == JOY_BUTTON_RIGHT_SHOULDER) or (event is InputEventKey and event.keycode in [KEY_EQUAL,KEY_PLUS,KEY_KP_ADD]):
		zoom_step = mini(5,zoom_step+1)
	elif (pad and event.button_index == JOY_BUTTON_LEFT_SHOULDER) or (event is InputEventKey and event.keycode in [KEY_MINUS,KEY_KP_SUBTRACT]):
		zoom_step = maxi(-5,zoom_step-1)
	else:
		var move := Vector2(int(event.is_action_pressed("ui_right",true))-int(event.is_action_pressed("ui_left",true)), int(event.is_action_pressed("ui_down",true))-int(event.is_action_pressed("ui_up",true)))
		pan = (pan + move*4).clamp(Vector2(-24,-10),Vector2(24,10))
	_frame()


func advance(delta: float) -> bool:
	queue_redraw()
	if scene.frozen:
		if ready_for_review:
			hold += delta
		return hold > (8.0 if remembered else 3.6)
	scene.clock += delta
	if scene.clock < 1.8:
		_frame()
	if scene.countdown >= 0:
		if scene.clock >= 1.5 or scene.countdown >= 3:
			scene.countdown += delta
		if scene.countdown >= 3:
			scene.frozen = true
			scene.clock = maxf(scene.clock, 1.8)
			_frame()
			hide()
			if DisplayServer.get_name() == "headless":
				ready_for_review = true
			else:
				_click()
				RenderingServer.frame_post_draw.connect(_develop,CONNECT_ONE_SHOT)
	scene.update_poses()
	return false


func _develop() -> void:
	photo = get_viewport().get_texture().get_image()
	if photo.get_size() != Vector2i(640,360):
		photo.resize(640,360,Image.INTERPOLATE_NEAREST)
	print_texture = ImageTexture.create_from_image(photo)
	show()
	ready_for_review = true


func _click() -> void:
	var noise := RandomNumberGenerator.new()
	var bytes := PackedByteArray()
	for i in 4200:
		var age := i if i<1600 else i-1600
		bytes.append(int(noise.randf_range(-86,86)*exp(-age/380.0)) & 255)
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_8_BITS
	sound.mix_rate = 22050
	sound.data = bytes
	var player := AudioStreamPlayer.new()
	player.bus = &"SFX"
	player.stream = sound
	add_child(player)
	player.play()


func _label(s: String, y: int, font_size := 14, color := CREAM) -> void:
	draw_string(ThemeDB.fallback_font,Vector2(0,y),s,HORIZONTAL_ALIGNMENT_CENTER,640,font_size,color)


func _draw() -> void:
	if scene.frozen:
		draw_rect(Rect2(Vector2.ZERO,size), Color("#21182e"))
		draw_rect(Rect2(40,8,560,344),CREAM)
		draw_texture_rect(print_texture,Rect2(48,16,544,306),false)
		_label("Một Góc Phố Nhỏ    ·    Trung thu năm ấy",343,15,INK)
		if hold > 1:
			draw_rect(Rect2(0,286,640,36),INK)
			if remembered and hold > 2.6:
				_label("Hóa ra mình đã từng đứng ở đây. Chỉ là ngày ấy, mình còn thấp hơn chiếc bàn." if hold < 5.4 else "«Tết này nhớ về nhé. Đừng để cả xóm phải đợi lâu như lần trước.»",309,14)
				PAST.prop(self,Vector2(95,276),"photo",2.6)
				draw_set_transform(Vector2.ZERO)
			else:
				_label(reunion,309)
		draw_rect(Rect2(Vector2.ZERO,size),Color(1,1,1,maxf(0,1-hold*3.8)*(0.15 if reduced else 1.0)))
		return
	if scene.clock < 1.5:
		draw_rect(Rect2(0,330,640,30),INK)
		_label("«Cả xóm ơi, ra đây chụp chung một tấm!»",350)
		return
	for p: Vector2 in [Vector2(18,18),Vector2(622,18),Vector2(18,316),Vector2(622,316)]:
		draw_line(p,p+Vector2(22 if p.x<320 else -22,0),CREAM,2)
		draw_line(p,p+Vector2(0,22 if p.y<180 else -22),CREAM,2)
	for dir in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		draw_line(Vector2(320,180)+dir*3,Vector2(320,180)+dir*11,INK,3)
		draw_line(Vector2(320,180)+dir*4,Vector2(320,180)+dir*10,CREAM,1)
	draw_rect(Rect2(0,330,640,30),INK)
	if scene.countdown >= 0:
		draw_circle(Vector2(320,52),26,INK)
		_label(str(3-int(scene.countdown)),63,32)
		_label("Tuấn ơi, chạy nhanh lên!",350)
		return
	var controls := "D-pad  Căn   %s/%s  Zoom   %s  Chụp   %s  Chụp nhanh" % [PadControls.label(9),PadControls.label(10),PadControls.label(0),PadControls.label(1)] if pad else "↑ ↓ ← →  Căn   −/+  Zoom   Space  Chụp   Esc  Chụp nhanh"
	_label("%d%%    %s" % [100+zoom_step*2,controls],350,13)
	if replay:
		draw_rect(Rect2(180,5,280,24),INK)
		_label("Xem lại  ·  Giữ nguyên ảnh trong lưu bút",23,12)
	var lines := ["Xích vô, còn thiếu Tuấn!", "Ai nhắm mắt tự đãi cả xóm chè nha!", "Đừng giơ đèn che mặt bà!", "Cười lên, mai còn khoe với mẹ!"]
	var i := int(scene.clock/2.7)%lines.size()
	if scene.clock > 1.4 and fmod(scene.clock,2.7)<2.4:
		var speaker := Vector2(407 if i%2 else 503,536)
		var anchor := scene.get_global_transform_with_canvas() * speaker
		var x := clampi(roundi(anchor.x),128,512)
		var y := maxi(25, roundi(anchor.y)-10)
		draw_rect(Rect2(x-124,y-20,248,26),CREAM)
		draw_colored_polygon(PackedVector2Array([Vector2(x-6,y+5),Vector2(x+6,y+5),Vector2(x,y+13)]),CREAM)
		draw_string(ThemeDB.fallback_font,Vector2(x-124,y-2),lines[i],HORIZONTAL_ALIGNMENT_CENTER,248,13,INK)
