extends RefCounted

const INK := Color("423448")
const WOOD := Color("ad6142")
const LIGHT := Color("f2b864")
const GOLD := Color("ffd665")
const PAPER := Color("fff0c6")
const RED := Color("d34a45")
const BLUE := Color("388bb4")
const GREEN := Color("488662")
const FACE := Color("f2b076")


static func rect(c: CanvasItem,x: float,y: float,w: float,h: float,tint: Color) -> void:
	c.draw_rect(Rect2(roundf(x),roundf(y),w,h),tint)


static func star(c: CanvasItem,p: Vector2,tint: Color) -> void:
	for i in range(-5,6):
		var r := maxi(0,3-absi(i))
		rect(c,p.x-r,p.y+i,2*r+1,1,tint)
	rect(c,p.x-5,p.y,11,1,tint)


static func lantern(c: CanvasItem,p: Vector2,tint: Color) -> void:
	var x := p.x
	var y := p.y
	rect(c,x,y-13,1,23,INK)
	rect(c,x-4,y-8,9,16,INK)
	rect(c,x-7,y-5,15,10,INK)
	rect(c,x-3,y-7,7,14,tint)
	rect(c,x-6,y-4,13,8,tint)
	for dy in [-7,6]:
		rect(c,x-3,y+dy,7,1,GOLD)
	star(c,p,GOLD)
	rect(c,x-1,y-1,3,3,PAPER)
	rect(c,x-1,y+9,3,4,RED)


static func child(c: CanvasItem,p: Vector2,ti: bool,t: float,back := false,walk := false) -> void:
	var x := p.x
	var y := p.y
	var stride := roundi(sin(t*12)*3) if walk else 0
	rect(c,x-8,y-1,16,3,Color("42273555"))
	for d in [-1,1]:
		rect(c,x-2+3*d,y-7,4,7,INK)
		rect(c,x-2+3*d,y-3,4,2,FACE)
		rect(c,x-3+(3+stride)*d,y-1,6,2,WOOD)
	y -= int(abs(stride)>1 or sin(t*3)>0.7)
	rect(c,x-6,y-14,12,10,INK)
	rect(c,x-5,y-14,10,8,BLUE if ti else RED)
	rect(c,x-8,y-12,3,7,FACE)
	rect(c,x+5,y-12,3,7,FACE)
	rect(c,x-7,y-24,14,11,INK)
	rect(c,x-5,y-26,10,3,INK)
	rect(c,x-8,y-21,16,5,INK)
	if ti:
		rect(c,x-4,y-26,3,2,LIGHT)
		rect(c,x-3,y-10,7,1,GOLD)
		rect(c,x,y-13,1,7,GOLD)
	else:
		rect(c,x-8,y-23,16,3,RED)
	if not back:
		rect(c,x-5,y-20,10,7,FACE)
		rect(c,x-5,y-21,4,2,INK)
		for dx in [-3,2]:
			rect(c,x+dx,y-18,2,2,INK)
		rect(c,x-1,y-15,2,1,WOOD)


static func portrait(c: Control,id: String) -> void:
	prop(c,Vector2(28,48),id,1.5)


static func prop(c: CanvasItem,p: Vector2,id: String,scale := 1.0) -> void:
	c.draw_set_transform(p.round(),0,Vector2.ONE*scale)
	match id:
		"blue","red":
			lantern(c,Vector2(0,-12),BLUE if id=="blue" else RED)
		"pair":
			lantern(c,Vector2(-8,-15),RED)
			lantern(c,Vector2(8,-15),BLUE)
		"shirt","star":
			rect(c,-13,-20,26,9,BLUE)
			rect(c,-8,-21,16,21,BLUE)
			rect(c,-4,-21,8,3,PAPER)
			star(c,Vector2(0,-10),GOLD)
		"photo","family":
			rect(c,-18,-29,36,31,PAPER)
			rect(c,-16,-27,32,26,Color("d6ac75"))
			if id=="family":
				rect(c,-13,-27,11,14,INK)
				rect(c,-11,-24,7,7,FACE)
				rect(c,-14,-15,13,14,GREEN)
			else:
				child(c,Vector2(-8,-2),false,0,true)
			child(c,Vector2(7,-2),true,0,id=="photo")
			if id=="photo":
				lantern(c,Vector2(0,-13),RED)
		"case":
			rect(c,-5,-17,10,7,INK)
			rect(c,-3,-15,6,3,LIGHT)
			rect(c,-12,-13,24,14,INK)
			rect(c,-11,-12,22,11,WOOD)
			for dx in [-8,6]:
				rect(c,dx,-12,2,11,LIGHT)
			rect(c,2,-13,4,4,RED)
		"tree":
			rect(c,-6,-7,12,7,WOOD)
			rect(c,-8,-9,16,3,LIGHT)
			rect(c,3,-8,2,4,PAPER)
			rect(c,-2,-24,4,15,INK)
			for i in [-1,1]:
				c.draw_line(Vector2(0,-14),Vector2(8*i,-23),WOOD,2)
				rect(c,8*i-5,-25,10,5,GREEN)
				rect(c,9*i-3,-27,7,3,Color("93b84c"))
			rect(c,-5,-30,10,8,GREEN)
		"stump":
			rect(c,-10,-4,21,5,WOOD)
			rect(c,-7,-10,15,9,INK)
			rect(c,-6,-10,13,4,LIGHT)
			rect(c,-3,-9,7,2,WOOD)
		"tea":
			rect(c,-6,-12,12,12,INK)
			rect(c,-5,-11,10,10,GREEN)
			rect(c,-6,-12,12,2,LIGHT)
			rect(c,-2,-7,5,2,GOLD)
			rect(c,0,-9,1,6,GOLD)
		"chair","shelf","book":
			if id!="chair":
				rect(c,-15,-17,30,17,INK)
				rect(c,-16,-19,32,4,WOOD)
				rect(c,-10,-23,18,4,PAPER)
				rect(c,-11,-24,19,2,WOOD)
				rect(c,5,-22,2,5,RED)
			if id!="book":
				for dx in [-8,5]:
					rect(c,dx,-10,3,11,WOOD)
				rect(c,-10,-11,20,4,LIGHT)
				rect(c,5,-5,3,2,PAPER)
		"bowl":
			rect(c,-12,-12,24,5,BLUE)
			rect(c,-9,-7,18,4,PAPER)
			rect(c,-6,-3,12,3,BLUE)
			rect(c,-10,-13,20,3,LIGHT)
			c.draw_line(Vector2(-3,-10),Vector2(11,-23),WOOD,2)
		"table","stone","before","after":
			rect(c,-16,-19,32,19,WOOD)
			rect(c,-15,-18,30,16,LIGHT)
			for i in 6:
				rect(c,-13+i*5,-17,1,14,WOOD)
			rect(c,-13,-11,26,1,WOOD)
			for i in 5:
				rect(c,-11+i*5,-15,2,2,INK)
				rect(c,-11+i*5,-8,2,2,INK)
			rect(c,-12,-8 if id=="after" else -25,4,4,PAPER)
	c.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)


static func friends(c: Control,id: String,player: Texture2D) -> void:
	# The red lantern stays on the left, as in the childhood photo.
	c.draw_line(Vector2(-52,4),Vector2(108,4),WOOD,1)
	lantern(c,Vector2(-27,15),RED)
	lantern(c,Vector2(83,15),BLUE)
	for x in [8,48]:
		rect(c,x-11,30,22,8,INK)
		rect(c,x-10,31,20,4,WOOD)
		for dx in [-6,1]:
			rect(c,x+dx,35,5,7,INK)
	c.draw_texture_rect_region(preload("res://assets/characters/residents/story.png"),Rect2(-12,6,40,28),Rect2(0,0,40,28))
	c.draw_texture_rect_region(player,Rect2(28,6,40,28),Rect2(0,0,40,28))
	prop(c,Vector2(28,55),id)


static func menu(c: Control,matched: bool) -> void:
	star(c,Vector2(9,19),GOLD)
	if matched:
		prop(c,Vector2(c.size.x-55,51),"red",1.5)
		prop(c,Vector2(c.size.x-27,65),"blue",1.5)
