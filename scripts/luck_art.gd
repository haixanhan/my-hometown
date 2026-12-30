extends "res://scripts/incident_art.gd"

const PEOPLE = preload("res://assets/characters/cast/passersby.png")
const CAKE = preload("res://assets/items/banh_trung_thu.png")
const FRUIT = preload("res://assets/items/trai_cay.png")
const SOUP = preload("res://assets/items/pho_chin.png")
const TEA_ICON = preload("res://assets/items/tra_da.png")
const BREAD = preload("res://assets/items/banh_bao.png")
const MINT := Color("acf2bb")


static func guest(c: Node2D, p: Vector2, look: int, side: int, t: float) -> void:
	var frame := 7 if sin(t*3+look)>.91 else 6
	c.draw_texture_rect_region(PEOPLE,Rect2(p.round()-Vector2(20,34),Vector2(40,40)),Rect2(40*frame,(look*4+side)*40,40,40))


static func heart(c: Node2D, p: Vector2) -> void:
	for side in [-1,1]:
		dot(c,p+Vector2(side*2,-2),3,Color("ff6977"))
	box(c,p-Vector2(3,1),7,3,Color("ff6977"))
	box(c,p-Vector2(1,-2),3,2,Color("ff6977"))
	box(c,p-Vector2(3,4),2,2,CREAM)


static func party_table(c: Node2D, p: Vector2, wedding: bool, t: float) -> void:
	var tint := RED if wedding else Color("279389")
	for side in [-1,1]:
		guest(c,p+Vector2(side*22,-5),3 if side==1 else 1,1 if side==1 else 2,t)
		box(c,p+Vector2(33*side,-52),3,54,INK)
		for i in 5:
			dot(c,p+Vector2(34*side,-51+i*6),4,Color("ed6170") if i%2==0 else GOLD)
	box(c,p-Vector2(38,58),77,9,tint)
	for i in 7:
		box(c,p+Vector2(i*11-38,-58),5,9,CREAM)
	for side in [-1,1]:
		dot(c,p+Vector2(14*side,-45+sin(t*4)*2),5,tint)
		box(c,p+Vector2(14*side-1,-42+sin(t*4)*2),2,6,GOLD)
	if wedding:
		heart(c,p+Vector2(0,-41))
		for i in 2:
			var bike := p+Vector2(53+i*22,-1)
			for x in [-7,7]:
				dot(c,bike+Vector2(x,0),5,INK)
				dot(c,bike+Vector2(x,0),2,CREAM)
			box(c,bike-Vector2(10,8),19,6,Color("467494"))
			box(c,bike-Vector2(7,10),10,3,INK)
			box(c,bike+Vector2(7,-15),2,10,INK)
	else:
		dot(c,p+Vector2(0,-41),6,GOLD)
	box(c,p-Vector2(17,10),35,12,tint)
	box(c,p-Vector2(19,13),39,8,CREAM)
	if wedding:
		for x in [-11,0,11]:
			dot(c,p+Vector2(x,-10),4,INK)
			dot(c,p+Vector2(x,-11),3,GREEN if x==0 else GOLD)
	else:
		box(c,p-Vector2(8,21),17,10,Color("ff96a0"))
		box(c,p-Vector2(8,22),17,4,CREAM)
		box(c,p-Vector2(1,27),3,6,RED)
		dot(c,p+Vector2(0,-28),2,GOLD)


static func street(c: Node2D) -> void:
	var w: RefCounted = c.walk
	if w.day==0:
		return
	var pos: Vector2 = c.hero.global_position
	if w.wedding and pos.distance_to(w.WEDDING)<380:
		party_table(c,w.WEDDING+Vector2(0,-21),true,w.time)
	if w.birthday and pos.distance_to(w.BIRTHDAY)<380:
		party_table(c,w.BIRTHDAY+Vector2(0,-21),false,w.time)
	if pos.distance_to(w.note)<380 and c.ready_for("L01") and c.book.money<25000:
		bill(c,w.note+Vector2(2*sin(w.time*3),0))
		if sin(w.time*5)>.4:
			box(c,w.note+Vector2(7,-13),1,7,GOLD)
			box(c,w.note+Vector2(4,-10),7,1,CREAM)


static func lion(c: Node2D, p: Vector2, t: float) -> void:
	for i in 4:
		var q := p+Vector2(i*10,sin(9*t+i)*4)
		dot(c,q,10,GOLD)
		dot(c,q,8,RED)
		box(c,q+Vector2(-4,8),5,6,INK)
	dot(c,p,15,RED)
	dot(c,p-Vector2(0,12),5,GOLD)
	for side in [-1,1]:
		var eye := p+Vector2(7*side,-4)
		dot(c,eye,7,CREAM)
		dot(c,eye,4,INK)
		dot(c,eye-Vector2.ONE,2,GOLD)
	box(c,p+Vector2(-11,5),23,6,CREAM)
	box(c,p+Vector2(-10,8),21,2,INK)


static func reward(c: Node2D) -> void:
	var p: Vector2 = c.hero.global_position
	var t: float = c.age
	var id: String = c.event
	var start: Vector2 = c.origin
	var fly := start.lerp(p,smoothstep(0,.85,t))-Vector2(0,12+16*sin(minf(1,t/.85)*PI))
	if id=="L35":
		var colors := ["ff8079","ffac6a","ffe487","96eb94","88dcff","adadff","e7a4ff"]
		for i in 7:
			var color := Color(colors[i])
			color.a = .7*sin(PI*t/3)
			c.draw_arc(p+Vector2(0,58),187-i*4,PI,TAU,72,color,4)
	elif id=="L33":
		lion(c,p+Vector2(106-78*t,-16+5*sin(t*9)),t)
	elif id in ["L13","L21"]:
		heart(c,p+Vector2(16,-18-6*t))
	elif id=="L19":
		label(c,p+Vector2(15,-20-5*t),"Z z",CREAM)
	elif id in ["L15","L37","L23","L27"]:
		if id in ["L23","L27"] and p.distance_to(start)<35:
			var meal := p+Vector2(13,-10-absf(sin(5*t))*7)
			c.draw_texture(CAKE if id=="L27" else BREAD,meal-Vector2(12,12))
		for i in 18:
			var point := p+Vector2(fposmod(t*89+i*37,220)-110,22-fposmod(i*19-t*34,112)+sin(t*6+i)*4)
			box(c,point,5,2,GREEN if id=="L15" else [GOLD,CREAM,RED][i%3])
	elif t<.95:
		if id in ["L01","L02","L03","L04","L06","L10","L28","L34"]:
			bill(c,fly+Vector2(16,0))
		else:
			var icon: Texture2D = {"L18":FRUIT,"L12":FRUIT,"L11":TEA_ICON,"L32":SOUP,"L17":SOUP,"L26":CAKE}.get(id,BREAD)
			c.draw_texture(icon,fly+Vector2(4,-14))
	if t<2.5:
		label(c,p+Vector2(0,17-5*t),c.feedback,GOLD if "đ" in c.feedback else MINT)
