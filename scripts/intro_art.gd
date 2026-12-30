extends Control

const A = preload("res://scripts/p7_art.gd")
const PLAYER = preload("res://pixel_chars/pho_nho/player_frames.tres")
const DINER = preload("res://scripts/pho_diner_art.gd")
const STREET = preload("res://assets/characters/street_life.png")
const PASSERS = preload("res://assets/characters/cast/passersby.png")
const SHOTS := ["field","river","mai","bay","pho","lan","park","yard","arrival"]
const CUTS := [40.0,43.0,46.0,47.5,49.0,51.3,53.5,55.7,59.4]
const DARK := Color("1a2632")
const CREAM := Color("ffebbc")
var time := 0.0
var special := false
var shot: Texture2D
var index := -1


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST


func advance(at: float) -> void:
	time = at
	if at >= CUTS[0]:
		var next := CUTS.bsearch(at,false)-1
		if next != index:
			index = next
			shot = load("res://assets/intro/"+SHOTS[index]+".png")
	queue_redraw()


func box(x: float,y: float,w: float,h: float,color: Color) -> void:
	A.rect(self,x,y,w,h,color)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),DARK)
	if time < 9:
		_dream()
	elif time < 40:
		_coach()
	else:
		_town()
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	box(0,0,640,52,DARK)
	box(0,308,640,52,DARK)
	var darkness := maxf(1-smoothstep(0,1.6,time),1-smoothstep(0.2,1.3,absf(time-9)))
	if time >= 40:
		darkness = 1-smoothstep(0,0.32,time-CUTS[index])
	if time>=63.8:
		darkness = smoothstep(63.8,65,time)*0.8
	box(0,0,640,360,Color(DARK,darkness))


func _dream() -> void:
	draw_set_transform(Vector2(0,0),0,Vector2(2,2))
	box(0,0,320,180,Color("f6c381"))
	for i in 5:
		var x := i*78-27
		box(x,63,75,64,Color("d2895a"))
		box(x+4,67,68,58,Color("f3b16e"))
		for n in 7:
			box(x+5-n,45+3*n,60+n*2,4,A.WOOD if n%2 else Color("c56542"))
		box(x+40,76,24,49,A.INK)
		for j in 4:
			box(x+42+j*5,78,4,46,A.WOOD)
			box(x+9+j*5,78,4,24,Color("46746b"))
		box(x+8,102,23,3,A.INK)
	box(0,125,320,36,Color("d0955d"))
	for i in 5:
		for j in 18:
			box(j*20-10*(i%2),127+i*7,19,1,Color("f7ba73"))
	box(51,35,15,100,Color("68413d"))
	draw_line(Vector2(58,83),Vector2(99,44),A.WOOD,8)
	for i in 27:
		var p := Vector2(62+cos(i*2.39)*i*3.5,40+sin(i*2.39)*i)
		draw_circle(p,16,Color("3d6654") if i%3 else Color("75854b"))
		draw_circle(p-Vector2(4,6),12,Color("829947") if i%3 else Color("c1b655"))
	for i in 30:
		box(fposmod(i*27+time*8,184),fposmod(i*17+time*15,135),2,2,CREAM)
	for i in 2:
		var x := roundf(lerpf(-12-i*38,212-i*45,smoothstep(0,6-i*0.2,time)))
		var y := 131+i*9
		A.child(self,Vector2(x,y),i==1,time,!special,time<5.9)
		A.lantern(self,Vector2(x+14,y-21+sin(time*7+i)*3),A.RED if i==0 else A.BLUE)
		if special:
			A.star(self,Vector2(x+13,y-8),CREAM)
	box(0,0,320,180,Color("ad5d3138"))
	for i in 4:
		draw_line(Vector2(84+i*20,25),Vector2(11+i*20,155),Color("fff59f1c"),14)
	if time>6.6:
		var n := 1+int(time>7.12)+int(special and time>8)
		for i in n:
			box(220+5*i,96-i*3,2,5,CREAM)


func _coach() -> void:
	draw_set_transform(Vector2.ZERO,0,Vector2(2,2))
	var t := time-9
	box(0,0,320,180,Color("f9dfac"))
	draw_circle(Vector2(212-t*0.4,62),19,Color("fff5d4"))
	for i in 14:
		var x := fposmod(i*38-t*4,532)-50
		draw_circle(Vector2(x,102),25+sin(i*12)*7,Color("97b091"))
	box(0,97,320,63,Color("adbc57"))
	for i in 11:
		var x := fposmod(i*50-t*17,550)-70
		if i%3:
			box(x,83,35,25,Color("fae2ac"))
			box(x+6,91,9,17,Color("4d7270"))
			box(x+21,90,9,9,A.WOOD)
			for j in 4:
				box(x+4-j*2,75+2*j,27+j*4,3,Color("bb5644"))
		else:
			box(x,64,4,49,A.WOOD)
			for d in [-7,6]:
				draw_circle(Vector2(x+d,67+d),13,A.GREEN)
		box(x,117,42,2,Color("dee078"))
	for i in 4:
		var x := fposmod(i*135-t*66,540)-45
		box(x,29,3,108,Color("596366"))
		box(x-4,52,12,2,Color("596366"))
		draw_line(Vector2(x,54),Vector2(x+135,61),DARK)
	box(0,130,320,30,Color("304654"))
	box(0,127,320,4,Color("ceb48c"))
	for x in [12,248,302]:
		box(x,22,10,110,DARK)
		box(x+2,22,2,110,Color("697676"))
	for i in 4:
		draw_line(Vector2(60+i*57,26),Vector2(4+i*57,127),Color("fffdd829"),7)
	for i in 7:
		box(265+i*9,26,9,96-abs(3-i)*6,Color("844448") if i%2 else Color("ae5e48"))
	# High-backed seat, passenger and the leather suitcase.
	box(186,63,46,94,DARK)
	box(189,66,40,88,Color("306367"))
	box(190,66,38,11,Color("f2ce91"))
	var tex := PLAYER.get_frame_texture(&"idle_left",int(t*4)%8)
	draw_texture_rect(tex,Rect2(113,53+roundf(sin(t*3)),109,109),false)
	box(100,133,139,22,Color("29404b"))
	box(101,133,137,3,Color("ae885e"))
	A.prop(self,Vector2(142,298),"case",4.1)


func _town() -> void:
	var local := time-float(CUTS[index])
	var frame := mini(11,int(local*12.0/maxf(1.5,float(CUTS[index+1])-float(CUTS[index])))) if index+1<CUTS.size() else mini(11,int(local*3))
	var zoom := 1.0+minf(0.1,local*0.035)
	var focal := Vector2(320,128)
	if SHOTS[index]=="yard":
		zoom += 0.35
		focal = Vector2(370,126)
	var origin := (Vector2(320,180)-focal*zoom).round()
	draw_set_transform(origin,0,Vector2.ONE*zoom)
	draw_texture_rect_region(shot,Rect2(0,0,640,256),Rect2(frame%4*640,floori(frame/4.0)*256,640,256))
	match SHOTS[index]:
		"field":
			DINER.walker(self,Vector2(340+local*29,196),3,3,local)
			for i in 4:
				var x := 110+i*86+local*55
				var y := 112+18*sin(i*8+local*3)
				box(x,y,10,2,A.INK)
				box(x+6,y-2,4,5,A.BLUE)
				var h := 2+absf(sin(local*26))*6
				box(x+3,y-h,3,h*2,CREAM)
		"river":
			var x := 575+local*11
			var y := 64+local*14
			draw_colored_polygon(PackedVector2Array([Vector2(x-10,y),Vector2(x+8,y),Vector2(x+2,y+6),Vector2(x-5,y+6)]),A.PAPER)
			draw_colored_polygon(PackedVector2Array([Vector2(x-6,y),Vector2(x,y-8),Vector2(x+4,y)]),A.LIGHT)
			box(x-10,y+7,19,1,CREAM)
		"park":
			for i in 3:
				var at := Vector2(15+i*85+local*83,65+i*31)
				var source := Vector2(int(10*local+i)%6*40,((9+i)*4+2)*40)
				draw_texture_rect_region(PASSERS,Rect2(at.round(),Vector2(80,80)),Rect2(source,Vector2(40,40)))
			for i in 4:
				var x := 332+i*34-local*43
				var y := 110+19*sin(i+local*5)
				box(x,y,3,6,A.INK)
				var w := roundf(2+absf(sin(local*15))*5)
				box(x-w,y-2,w,6,A.GOLD)
				box(x+3,y-2,w,6,A.GOLD)
		"yard":
			draw_set_transform(origin+Vector2(391,138)*zoom,0,Vector2.ONE*zoom*1.8)
			var p := Vector2.ZERO
			DINER.seated(self,p,-1,"talk",local*0.4,local,-1,false)
			box(-47,-2,80,30,A.WOOD)
			for i in 5:
				box(-43+i*12,1,10,24,A.LIGHT)
				box(-40+i*12,5,4,4,A.INK)
				box(-40+i*12,18,4,4,A.INK)
			box(-44,12,60,2,A.WOOD)
			var stone := Vector2(8,-3).lerp(Vector2(20,4),smoothstep(0.7,2.3,local))
			if local<2.6:
				draw_line(Vector2(5,-9),stone,A.FACE,4)
			box(stone.x,stone.y,6,5,A.PAPER)
			if special:
				box(6,16,8,8,A.LIGHT)
		"arrival":
			var walk := local<1.65
			var key := &"walk_down" if walk else &"idle_down"
			var tex := PLAYER.get_frame_texture(key,int(local*9)%8)
			var at := Vector2(270,104+smoothstep(0,1.65,local)*37)
			draw_texture(tex,at-Vector2(20,34))
			var frame_x := int(local*10)%6*48
			draw_texture_rect_region(STREET,Rect2(-48+local*199,34,48,32),Rect2(frame_x,192,48,32))
			draw_texture_rect_region(STREET,Rect2(89+local*63,130,48,32),Rect2(frame_x,128,48,32))
			for i in 24:
				box(fposmod(i*57+time*32,640),fposmod(i*49+local*29,256),4,3,Color("ff8791"))
			A.prop(self,origin+(at+Vector2(17,1))*zoom,"case",zoom)
