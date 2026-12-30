extends RefCounted

const PEOPLE = preload("res://assets/characters/pho_customers.png")
const ART = preload("res://scripts/pho_art.gd")
const INK := Color("#352c31")
const SKIN := Color("#fac08a")
const MILK := Color("#fff1c4")
const BLUE := Color("#80c7c6")
const RED := Color("#f25536")


static func walker(c: CanvasItem, p: Vector2, row: int, dir: int, t: float) -> void:
	var frame := int(t*10)%6 + 6*dir
	c.draw_texture_rect_region(PEOPLE,Rect2(p.round()-Vector2(20,34),Vector2(40,40)),Rect2(frame*40,row*40,40,40))


static func box(c: CanvasItem, p: Vector2, w: int, h: int, color: Color) -> void:
	c.draw_rect(Rect2(p.round()-Vector2.ONE,Vector2(w+2,h+2)),INK)
	c.draw_rect(Rect2(p.round(),Vector2(w,h)),color)


static func bowl(c: CanvasItem, p: Vector2, left: float, t: float, rain: bool) -> void:
	box(c,p+Vector2(-4,1),9,4,BLUE)
	box(c,p-Vector2(6,2),13,5,MILK)
	c.draw_line(p+Vector2(-3,4),p+Vector2(4,4),Color("#38608a"))
	if left > 0:
		c.draw_rect(Rect2(p+Vector2(-5,-1),Vector2(11,3)),Color("#be743c"))
		for i in ceili(left*5):
			c.draw_line(p+Vector2(-4+2*i,-1),p+Vector2(-3+2*i,1),MILK)
		c.draw_rect(Rect2(p-Vector2(2,1), Vector2(3,2)),Color("#a3bd58"))
		if left > .5:
			c.draw_rect(Rect2(p+Vector2(2,-1),Vector2(3,2)),Color("#ed8266"))
			ART.steam(c,p-Vector2(0,2),t)
			if rain:
				ART.steam(c,p-Vector2(2,5),t+.53)
	else:
		c.draw_line(p+Vector2(-5,2),p+Vector2(7,-2),INK)


static func hand(c: CanvasItem, a: Vector2, b: Vector2) -> void:
	c.draw_line(a,b,INK,5)
	c.draw_line(a,b,SKIN,3)
	c.draw_rect(Rect2(b-Vector2.ONE,Vector2(3,3)),SKIN)


static func seated(c: CanvasItem, p: Vector2, row: int, act: String, u: float, t: float, left: float, rain: bool, special := false, side := 1, item: Texture2D = null) -> void:
	var pulse := sin(PI*u)
	var mouth := p+Vector2(0,-14)
	var up := 0.0
	var col := 25 if fmod(t,3.5)<.16 else 24
	var lean := 0
	var sideways := 0
	match act:
		"talk","wait","share","H15","last_bowl":
			col = 26 if side < 0 else 27
			lean = roundi(sin(12*u))
		"nap":
			col = 25 if u < .8 else 24
			lean = roundi(5*pulse) if u < .8 else -2
		"blow","slurp","soup","mix","wipe","lime","chili":
			lean = roundi(3*pulse)
		"rain":
			sideways = roundi(pulse*3)*side
		"hot":
			lean = roundi(sin(22*u)*2)
		"stand":
			lean = roundi(-5*pulse)
	var body := p+Vector2(sideways,lean)
	mouth += Vector2(sideways,lean)
	var region := Rect2(col*40,row*40,40,26) if row >= 0 else Rect2(0,0,40,26)
	c.draw_texture_rect_region(PEOPLE if row >= 0 else ART.CAST,Rect2(body-Vector2(20,30),Vector2(40,26)),region)
	if act == "hot":
		for x in [-6,4]:
			c.draw_rect(Rect2(mouth+Vector2(x,-2),Vector2(3,2)),RED)
	var a := body+Vector2(6,-10)
	var b := p+Vector2(8,-5)
	var cup := p-Vector2(0,1)
	if act == "soup":
		up = roundf(pulse*11)
		cup.y -= up
	if left >= 0:
		if item == null:
			bowl(c,cup,left,t,rain)
		else:
			c.draw_texture_rect(item,Rect2(cup-Vector2(8,9),Vector2(16,16)),false)
			ART.steam(c,cup-Vector2(0,6),t)
	match act:
		"H13":
			for s in [-1,1]:
				hand(c,body+Vector2(6*s,-10),body+Vector2(10*s+roundf(4*sin(32*u)),-18))
		"H15":
			var push := roundf(3*sin(23*u))
			b = body+Vector2(side*10+push,-13-side*3)
			hand(c,body+Vector2(side*6,-10),b)
			box(c,b-Vector2(4,3),8,6,Color("#804734"))
			box(c,b-Vector2(3,4),6,2,Color("#b3d57b"))
			hand(c,body+Vector2(-side*6,-9),body+Vector2(side*9+push,-13+side*3))
		"last_bowl":
			hand(c,a,body+Vector2(8,-11))
			for dx in [0,2]:
				c.draw_line(body+Vector2(8+dx,-11),body+Vector2(dx,-5),INK)
		"H17":
			var plate := body+Vector2(16-roundf(13*smoothstep(.45,.8,u)),0)
			box(c,plate-Vector2(7,2),14,4,MILK)
			for dx in [-4,1]:
				box(c,plate+Vector2(dx,-6),3,7,Color("#efa748"))
			b = body+Vector2(roundf(4*sin(u*30)),-7) if u<.22 else (body+Vector2(10,-16) if u<.45 else plate)
			hand(c,a,b)
			if u>=.22 and u<.45:
				for dx in [-1,2]:
					c.draw_line(b+Vector2(dx,0),b+Vector2(dx,-4),Color("#ffd39a"))
		"take","mix","lime","chili","meat","lift","slurp","long","blow","quay","share":
			if act == "lift":
				up = u*10
			elif act == "long":
				up = pulse*27
			elif act == "slurp":
				up = (1-u)*10
			elif act == "blow":
				up = 10
			else:
				up = pulse*10
			b = p+Vector2(7,-4-roundf(up))
			if act == "mix":
				b = p+Vector2(5+roundf(3*sin(u*TAU*2)),-5+roundf(2*cos(u*TAU*2)))
			if act == "share":
				b = p+Vector2(side*roundi(3+5*pulse),-7)
				a.x = body.x + side*6
				if side > 0:
					box(c,p+Vector2(9,-5),4,7,Color("#f6ac52"))
			hand(c,a,b)
			if act in ["lime","chili","quay"]:
				var color := RED if act == "chili" else (Color("#91c436") if act == "lime" else Color("#efa748"))
				box(c,b+Vector2(-5,-2),4,4 if act == "lime" else 7,color)
				if act != "quay" and pulse > .7:
					c.draw_rect(Rect2(p+Vector2(2,-8+int(t*22)%6),Vector2(1,2)),color)
			else:
				var tip := b+Vector2(-8,2)
				if act == "share":
					tip = p+Vector2(side*roundi(4+7*pulse),-1)
				for i in 2:
					c.draw_line(b+Vector2(2,i*2),tip+Vector2(0,i),INK)
				if act in ["long","lift","slurp","blow"]:
					for i in 2:
						var end := p+Vector2(2*i-1,-1)
						if act == "slurp":
							end = end.lerp(mouth,u).round()
							tip = mouth
						var start := tip+Vector2(2*i,0)
						var kink := ((start+end)*.5+Vector2(roundf(1.6*sin(t*6)),0)).round()
						c.draw_line(start,kink,MILK)
						c.draw_line(kink,end,MILK)
					if act == "blow":
						c.draw_line(mouth+Vector2(-3,0),mouth+Vector2(-6,2),Color.WHITE)
				if act == "meat":
					box(c,tip,3,2,Color("#d06c55"))
		"soup":
			for sign_x in [-1,1]:
				hand(c,body+Vector2(sign_x*6,-10),cup+Vector2(6*sign_x,0))
		"hot","tea","wipe","photo","phone","paper","nap","watch","wave","talk":
			b = body+Vector2(7,-5-roundf(pulse*9))
			if act == "hot" and u < .5:
				b = body+Vector2(11,-13+roundi(5*sin(45*u)))
			elif act in ["hot","tea"]:
				b.x -= roundf(3*pulse)
				box(c,b-Vector2(4,3),4,7,BLUE)
				c.draw_line(b-Vector2(4,2),b-Vector2(1,2),MILK)
			elif act == "wipe":
				b.x -= 5
				box(c,b-Vector2(4,1),6,3,MILK)
			elif act in ["photo","phone"]:
				box(c,b-Vector2(5,5),5,8,Color("#40516a"))
				c.draw_rect(Rect2(b-Vector2(4,4),Vector2(2,2)),BLUE)
				if act == "photo" and absf(u-.55)<.025:
					c.draw_circle(b-Vector2(4,4),4,Color.WHITE)
			elif act in ["paper","nap"]:
				box(c,b-Vector2(15,5),15,9,Color("#e2d9b7"))
				for i in 3:
					c.draw_line(b+Vector2(-14,-3+2*i),b+Vector2(-8,-3+2*i),Color("#837766"))
				c.draw_rect(Rect2(b+Vector2(-6,-3),Vector2(5,3)),INK)
			elif act == "watch":
				b.x -= 8
				box(c,b,2,2,MILK)
			else:
				b.x += roundf(4*sin(15*u))
				b.y -= 5
			hand(c,a,b)
	if special and act == "nap" and u > .8:
		box(c,body+Vector2(10,-28),1,5,MILK)
