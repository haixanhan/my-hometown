extends Control

const A = preload("res://scripts/p7_art.gd")
const CAST = preload("res://assets/characters/residents/story.png")
var past: Node
var kind := ""
var t := 0.0
var knocks := 0
var caption := Label.new()
var skip := Button.new()


func start(scene: String,activity: Node) -> void:
	kind = scene
	past = activity
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 50
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_color_override("font_color",A.PAPER)
	caption.add_theme_font_size_override("font_size",15)
	add_child(caption)
	skip.text = "Bỏ qua  ·  "+PadControls.label(1) if past.host._interaction.using_gamepad else "Bỏ qua  ·  Esc"
	skip.visible = kind == "past"
	skip.focus_mode = Control.FOCUS_NONE
	add_child(skip)
	if not skip.pressed.is_connected(finish):
		skip.pressed.connect(finish)


func _input(event: InputEvent) -> void:
	PadControls.observe(event)
	skip.text = "Bỏ qua  ·  " + (PadControls.label(1) if PadControls.active else "Esc")
	if event.is_action_pressed("ui_cancel") and kind == "past":
		finish()
	if event is InputEventKey or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()


func finish() -> void:
	if not is_queued_for_deletion():
		past.finish_film(kind,t >= 17.0)


func _process(delta: float) -> void:
	t += delta
	caption.position = Vector2(0,size.y*0.81)
	caption.size.x = size.x
	skip.position = Vector2(size.x-skip.size.x-12,9)
	if kind == "past":
		if t < 6:
			caption.text = "Hồi ấy, bóng cây che mát cả con ngõ."
		elif t < 10:
			caption.text = "Tuấn  ·  Cậu giữ nan tre nhé. Tớ buộc cho."
		elif t < 14:
			caption.text = "Tí  ·  Đến Rằm nhớ để chỗ cho tớ."
		elif t < 20:
			caption.text = "Sáng hôm sau, nhà mình đi từ lúc chưa ai dậy."
		else:
			caption.text = "Tối Rằm, Tuấn vẫn mang ra hai phần quân."
	else:
		caption.text = "Cốc…" if t < 0.52 else ("Cốc, cốc…" if t < 2.2 else "Tuấn  ·  Lần này mình trả lời rồi nhé.")
	var beats := [10.2,10.6,11.9] if kind == "past" else [0.1,0.52,2.2]
	if knocks < 3 and t >= beats[knocks]:
		past.world.sound(past.host._player.global_position)
		knocks += 1
	queue_redraw()
	if t >= (26.0 if kind=="past" else 4.3):
		finish()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("201e31"))
	var zoom := minf(size.x/320.0,size.y/180.0)
	draw_set_transform((size-Vector2(320,180)*zoom)/2,0,Vector2.ONE*zoom)
	var now := kind == "door"
	var night := not now and t>=20
	var dawn := not now and t>=14 and not night
	var sky := Color("414271") if night else (Color("ffe6af") if dawn else Color("f3ab74"))
	A.rect(self,0,24,320,112,sky)
	for j in 4:
		var x := j*90-18
		A.rect(self,x,57,88,56,Color("da9667"))
		A.rect(self,x+6,66,76,40,Color("f3c586"))
		for i in 6:
			A.rect(self,x-2*i,43+i*3,76+i*4,4,A.WOOD if i%2 else A.RED)
		for k in 5:
			A.rect(self,x+12+k*5,75,4,19,A.GREEN)
		A.rect(self,x+10,94,29,3,A.INK)
	A.rect(self,0,106,320,30,Color("ca876b"))
	for row in 4:
		for col in 14:
			A.rect(self,col*26+row%2*13,108+row*7,24,1,Color("e6a87b"))
	if not now:
		A.rect(self,56,52,11,60,A.WOOD)
		for i in 9:
			var leaf := Vector2(63+cos(i*2.3)*37,49+sin(i*2.3)*11)
			draw_circle(leaf,14,A.GREEN if i%2 else Color("709649"))
		for i in 10:
			A.rect(self,24+fmod(i*7+t*4,75),64+fmod(i*14+t*9,62),3,2,A.GOLD)
	# Bread cart and steaming stockpot.
	A.rect(self,234,84,64,24,A.WOOD)
	A.rect(self,231,81,70,6,A.LIGHT)
	for x in [238,294]:
		draw_circle(Vector2(x,110),6,A.INK)
		A.rect(self,x,60,2,24,A.INK)
	for x in 8:
		A.rect(self,230+x*9,57,9,8,A.PAPER if x%2 else A.RED)
		A.rect(self,241+x%4*7,78-int(x>=4)*4,6,3,A.GOLD)
	A.rect(self,273,71,16,12,Color("637579"))
	for i in 3:
		A.rect(self,276+i*4+sin(4*t+i),70-fmod(5*i+t*8,14),2,3,A.PAPER)
	var hit := (absf(t-0.1)<0.12 or absf(t-0.52)<0.12 or absf(t-2.2)<0.18) if now else (absf(t-10.2)<0.12 or absf(t-10.6)<0.12 or absf(t-11.9)<0.12)
	var shake := 1 if hit else 0
	A.rect(self,135+shake,55,51,55,A.INK)
	for i in 6:
		A.rect(self,138+shake+i*8,58,7,50,A.WOOD)
	for y in [80,85]:
		A.rect(self,135,y,5,1,A.PAPER)
	A.rect(self,144,109,32,5,A.RED)
	var minute: int = past.host._clock.get_minutes()
	if night or (now and (minute < 360 or minute >= 1100)):
		A.rect(self,0,24,320,112,Color("20224588"))
	if now:
		var approach := roundf(lerpf(220,175,smoothstep(0.75,2.12,t)))
		var player: AnimatedSprite2D = past.host._player.animated_sprite
		var tex := player.sprite_frames.get_frame_texture(&"idle_up",0)
		draw_texture(tex,Vector2(144,121)-tex.get_size()/2-Vector2(0,13))
		draw_texture_rect_region(CAST,Rect2(approach-20,87+sin(15*t)*int(t<2.1),40,40),Rect2(0,0,40,40))
		if hit:
			A.rect(self,151 if t<1 else 165,96,6,5,A.FACE)
			for i in 3:
				A.rect(self,153+i*6,87-2*(i%2),2,5,A.GOLD)
	elif dawn:
		var x := roundf(lerpf(133,360,smoothstep(17,20,t)))
		A.rect(self,x-72,60,98,53,A.INK)
		A.rect(self,x-70,62,94,48,A.BLUE)
		A.rect(self,x-68,60,90,3,A.PAPER)
		A.rect(self,x-67,66,86,29,Color("ffe0af"))
		A.rect(self,x-68,94,89,4,A.LIGHT)
		A.rect(self,x-76,107,107,5,A.INK)
		A.rect(self,x+20,99,7,4,A.GOLD)
		A.rect(self,x-72,99,5,5,A.RED)
		for dx in [-56,10]:
			draw_circle(Vector2(x+dx,114),8,A.INK)
			draw_circle(Vector2(x+dx,114),4,A.PAPER)
			A.rect(self,x+dx-1,112,3,4,A.WOOD)
		A.rect(self,x-51,67,3,28,A.WOOD)
		A.rect(self,x+6,67,3,28,A.WOOD)
		A.rect(self,x-32,70,15,19,A.INK)
		A.rect(self,x-29,76,11,10,A.FACE)
		A.rect(self,x-22,78,2,2,A.INK)
		A.rect(self,x-32,86,16,7,A.GREEN)
		A.child(self,Vector2(x-6,97),true,t)
		A.lantern(self,Vector2(x+4,89),A.BLUE)
		draw_line(Vector2(x-21,89),Vector2(x-12,86+sin(t*6)*2),A.FACE,3)
		A.rect(self,x-47,93,52,6,A.BLUE)
		A.rect(self,x-47,93,52,2,A.PAPER)
	else:
		var dx := roundf(lerpf(93,0,smoothstep(0,5,t)))
		A.child(self,Vector2(177+dx,119),false,t,false,t<5)
		if not night:
			A.child(self,Vector2(141-dx,119),true,t,false,t<5)
			A.lantern(self,Vector2(126-dx,110+sin(t*3)),A.BLUE)
			if t>6 and t<10:
				draw_line(Vector2(146,109),Vector2(172,108+sin(t*4)),A.LIGHT,2)
		else:
			A.rect(self,136,121,28,7,A.WOOD)
			for i in 5:
				A.rect(self,138+i*5,123,3,2,A.LIGHT)
			A.rect(self,130,123,4,3,A.PAPER)
		A.lantern(self,Vector2(193+dx,109+sin(t*3)),A.RED)
	if not now:
		for cut in [0,14,20,26]:
			var opacity := 1.0-smoothstep(0,0.55,absf(t-cut))
			if opacity>0:
				A.rect(self,0,24,320,112,Color(0.12,0.11,0.19,opacity))
