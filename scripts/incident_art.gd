extends RefCounted

const INK := Color("502e32")
const GOLD := Color("ffdd63")
const RED := Color("df4333")
const CREAM := Color("fff4cc")
const GREEN := Color("83c552")


static func box(c: Node2D, p: Vector2, w: int, h: int, color: Color) -> void:
	c.draw_rect(Rect2(p.round(),Vector2(w,h)),color)


static func dot(c: Node2D, p: Vector2, r: int, color: Color) -> void:
	c.draw_circle(p.round(),r,color)


static func label(c: Node2D, p: Vector2, s: String, color := GOLD) -> void:
	var font := ThemeDB.fallback_font
	var pt := (p-Vector2(font.get_string_size(s,0,-1,12).x*.5,0)).round()
	c.draw_string_outline(font,pt,s,0,-1,12,3,INK)
	c.draw_string(font,pt,s,0,-1,12,color)


static func fan(c: Node2D, p: Vector2, t: float) -> void:
	var tip := p+Vector2(6,-10).rotated(.65*sin(t*12))
	c.draw_line(p,tip,INK,2)
	dot(c,tip,6,INK)
	dot(c,tip,5,GOLD)
	c.draw_line(tip,tip+Vector2(0,4),RED,1)


static func dancer(c: Node2D, p: Vector2, t: float) -> void:
	for i in [-1,1]:
		box(c,p+Vector2(4*i-3,-4+2*sin(t*10)*i),7,4,INK)
	p.y += absf(sin(t*5))*2
	dot(c,p+Vector2(0,-13),11,INK)
	dot(c,p+Vector2(0,-13),10,RED)
	dot(c,p+Vector2(0,-11),7,Color("ffb563"))
	box(c,p+Vector2(-1,-11),2,2,INK)
	dot(c,p+Vector2(0,-27),10,INK)
	dot(c,p+Vector2(0,-27),9,Color("ffbd70"))
	for i in [-1,1]:
		dot(c,p+Vector2(9*i,-26),2,Color("f28d4a"))
		box(c,p+Vector2(i*4-2,-30),4,2,INK)
		dot(c,p+Vector2(i*6,-26),2,RED)
	box(c,p+Vector2(-4,-25),8,4,INK)
	box(c,p+Vector2(-3,-25),6,2,CREAM)
	fan(c,p+Vector2(10,-14),t)


static func prop(c: Node2D, id: String, p: Vector2, t: float, spill := 0.0) -> void:
	box(c,p+Vector2(-10,-2),21,5,Color("452a3055"))
	match id:
		"R02":
			for v in [Vector2(-9,1),Vector2(8,3),Vector2(3,-9)]:
				c.draw_line(p,p+v,INK,5)
				c.draw_line(p,p+v*.9,GOLD,3)
		"R05":
			for i in 3:
				box(c,p+Vector2(-8+i*2,-2-i*3),16-4*i,5,INK)
				box(c,p+Vector2(-7+i*2,-2-i*3),14-4*i,3,Color("965932"))
			for i in 3:
				dot(c,p+Vector2(9*cos(t*5+i*2),-13+4*sin(t*7+i)),1,INK)
		"R11":
			box(c,p+Vector2(-10,-8),20,9,INK)
			box(c,p+Vector2(-9,-7),18,6,RED)
			if spill == 0:
				box(c,p+Vector2(-4,-19),9,11,CREAM)
				box(c,p+Vector2(-3,-16),7,7,Color("c77926"))
				box(c,p+Vector2(1,-23),2,8,GREEN)
			else:
				box(c,p+Vector2(7,0),15,4,Color("c77926"))
				for i in 5:
					box(c,p+Vector2(7+i*3,-13+spill*(10+i*2)),4,4,Color("cbf6ff"))
		"R12":
			box(c,p+Vector2(-12,-7),24,11,INK)
			box(c,p+Vector2(-11,-6),22,8,Color("d49653"))
			for i in 5:
				var v := p+Vector2((i-2)*(4+spill*8),-7+spill*10*sin(i))
				dot(c,v,5,Color("326238"))
				dot(c,v-Vector2(1,2),3,GREEN)
				box(c,v+Vector2(-1,1),2,4,CREAM)


static func bill(c: Node2D, p: Vector2) -> void:
	box(c,p-Vector2(10,5),20,11,INK)
	box(c,p-Vector2(9,4),18,9,Color("74ceac"))
	dot(c,p,3,CREAM)
	dot(c,p,2,Color("388668"))


static func paint(c: Node2D) -> void:
	var p: Vector2 = c.hero.global_position
	var t: float = c.elapsed
	var a: float = c.age
	if c.book.get("cooldown",0)<=0:
		for id: String in c.sites:
			var at: Vector2 = c.sites[id]
			if at.distance_to(p)<390 and c.allowed(id,c.Rules.COSTS[id][0]):
				prop(c,id,at,t)
		if c.offer != Vector2.INF:
			dot(c,c.offer,8,INK)
			dot(c,c.offer,7,CREAM)
			dot(c,c.offer,5,RED)
			label(c,c.offer+Vector2(25,-20),"Ăn thử")
			box(c,c.offer+Vector2(-12,10),int(20*c.tasting),3,GOLD)
		if c.party:
			dancer(c,c.YARD,t)
	if c.warning>0:
		label(c,c.pet.position+Vector2(0,-34+sin(t*23)*2),"!",GOLD)
		box(c,c.pet.position+Vector2(-12,-29),int(17*c.warning),2,GOLD)
	if c.rain>14:
		label(c,p+Vector2(0,-40),"Tìm chỗ trú!")
	if c.book.has("bill"):
		var b: Dictionary = c.book.bill
		var point := Vector2(b.x,b.y)
		bill(c,point+Vector2(maxf(0,b.left-11.6)*70,-3+sin(t*6)*2))
		label(c,point+Vector2(0,-14),"%ds" % ceili(b.left))
	if c.event == "":
		return
	if a<1.8:
		label(c,p+Vector2(39,-8-a*11),c.feedback,GREEN if c.feedback.begins_with("+") else CREAM)
	match c.event:
		"R02":
			for i in 3:
				var star := p+Vector2(15*cos(a*6+i*2),-34+4*sin(a*6+i*2))
				box(c,star-Vector2(3,0),7,1,GOLD)
				box(c,star-Vector2(0,3),1,7,GOLD)
		"R03":
			for i in 4:
				dot(c,p+Vector2(12+5*i,-23+8*sin(i+a*6)),2,Color("99dcef"))
		"R05":
			for i in c.steps.size():
				box(c,c.steps[i]+Vector2(-4+6*(i%2),0),4,3,Color("773d24"))
			for i in 3:
				dot(c,p+Vector2(12*cos(t*6+i*2),-14+6*sin(t*5+i)),1,INK)
		"R11","R12":
			prop(c,c.event,c.origin,t,minf(1,a*3))
		"R19":
			if c.book.entries.R19>0:
				for i in [-1,1]:
					dot(c,p+Vector2(5*i,-19),2,RED)
				fan(c,p+Vector2(9,-9),t)
		"R25":
			dancer(c,p+Vector2(34*cos(a*3),19*sin(a*3)),t)
			if c.book.entries.R25<0 and a<1:
				dot(c,p+Vector2(30*(1-a),-24-12*sin(a*PI)),4,RED)
		"wind":
			if a<1:
				bill(c,c.origin+Vector2(140*a,-65*a+sin(t*9)*6))
