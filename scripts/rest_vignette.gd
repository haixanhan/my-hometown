extends Node2D

const EVENTS = preload("res://scripts/rest_events.gd")
const PEOPLE = preload("res://scripts/pho_diner_art.gd")
const DISTRICT = preload("res://assets/block/districts.png")
const PETS = preload("res://assets/characters/street_life.png")
const TRAFFIC = preload("res://assets/characters/town_traffic.png")
const STOCK = preload("res://assets/characters/suburb_livestock.png")
const TEA = preload("res://assets/items/tra_da.png")
const INK := Color("352e38")
const RED := Color("db6146")
const GOLD := Color("ffd788")
const WATER := Color("aae5df")
var director: Node
var kind := ""
var variant := ""
var speaker := Vector2.ZERO
var t := 0.0
var length := 12.0
var speak_at := 2.6
var line := ""
var row := 0
var sign_x := 1
var path := Vector2.ZERO
var base := Vector2.ZERO
var speed := 1.0
var dry := false
var _lit := CanvasItemMaterial.new()


func _ready() -> void:
	_lit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func begin(id: String, point: Vector2) -> void:
	global_position = point
	kind = id
	material = _lit if id in ["lights","fireflies","lantern"] else null
	line = ""
	variant = ""
	t = 0
	dry = false
	length = 12.0
	speak_at = 2.6
	speaker = Vector2.ZERO
	speed = 0.42 if director.reduced else 1.0
	var rng: RandomNumberGenerator = director.rng
	var side := _lane(point)
	base = side[0]
	path = side[1]
	sign_x = -1 if path.x < 0 else 1
	if id in ["cat","sleepcat","stranger","tuan","nap","tea","rain","splash","coat","drip","umbrella"]:
		# Visitors approach on the same strip of paving as the player.
		for direction in [sign_x,-sign_x]:
			var distance := 0
			for i in range(12,105,4):
				if not director.life._area.courier_clear(point + Vector2(direction*i,0)):
					break
				distance = i
			if distance >= 36:
				sign_x = direction
				base = Vector2(18*direction,0)
				path = Vector2((distance-18)*direction,0)
				break
	if id.begins_with("think_"):
		line = EVENTS.THOUGHTS[id.trim_prefix("think_")]
		speak_at = 0
		length = 4.5
	elif id in EVENTS.NEIGHBORS:
		line = EVENTS.NEIGHBORS[id]
		if id == "NPC_BacNam":
			speaker = director.life.pho.counter() - point
		speak_at = 0.25
		length = 5
	elif id in ["cat", "sleepcat"]:
		variant = "curl" if id == "sleepcat" else EVENTS.CATS[rng.randi_range(0,5)]
		if variant == "look":
			length = 6
	elif id in ["tuan", "nap", "stranger"]:
		var choice := rng.randi_range(0, EVENTS.STRANGERS.size()-1)
		row = [1,2,3,6,7,0,5][choice] if id == "stranger" else -1
		line = EVENTS.STRANGERS[choice] if id == "stranger" else EVENTS.tuan_line()
		length = rng.randf_range(10,16)
		speaker = Vector2(sign_x*20, 0)
		if id == "nap":
			line = "Zzz…"
			speak_at = 5.5
	elif id in ["rain","splash","drip","coat","umbrella"]:
		line = EVENTS.RAIN[rng.randi_range(0,3)]
		speaker = Vector2(29*sign_x,0)
	elif id == "tea":
		line = EVENTS.TEA[rng.randi_range(0,2)]
		speaker = Vector2(36*sign_x,0)
	elif id == "paper" and director.book.boat:
		line = "Ơ… có phải chiếc thuyền lúc nãy không?"
	elif id in ["dismissal","schoolkids"] and director.region == "truong_hoc":
		line = "Hồi đi học, mình cũng chỉ mong đến giờ này." if director.sitting else ""
		speak_at = 7
		_sound("school_drum",1.0)
	elif id == "late":
		_sound("bell",0.65)
	elif id == "doze":
		line = "Ớ, xe tới rồi à?"
		speaker = base
		speak_at = 5
	elif id == "waiting":
		line = "Sao vẫn chưa tới nhỉ…"
		speaker = base
	elif id == "tickets":
		line = "Chuyến cuối rồi, mai lại gặp nhé!"
		speaker = base
	elif id == "chess":
		line = "Khoan! Ông vừa đi lại nước đấy mà."
		speaker = base
	elif id == "lantern":
		length = 16
	show()
	queue_redraw()


func _lane(point: Vector2) -> Array[Vector2]:
	# Pick a short clear strip near the seat rather than walking through props.
	var best := 0
	var origin := Vector2.ZERO
	var route := Vector2.ZERO
	for y in [0,32,-32,56,-56,80]:
		for side in [1,-1]:
			var offset := Vector2(side*22,y)
			var n := 0
			for i in 13:
				if not director.life._area.courier_clear(point + offset + Vector2(i*side*8,0)):
					break
				n += 1
			if n > best:
				best = n
				origin = offset
				route = Vector2((n-1)*8*side,0)
			if n >= 12:
				return [origin,route]
	return [origin,route]


func _sound(key: String, pitch: float) -> void:
	director.street.play.fx.sound(key, global_position, pitch)


func stop() -> void:
	kind = ""
	line = ""
	hide()


func advance(delta: float) -> void:
	var old := t
	t += delta
	if kind == "dismissal" and ((old < 0.48 and t >= 0.48) or (old < 0.96 and t >= 0.96)):
		_sound("school_drum",1.0)
	if kind == "doze" and old < 5 and t >= 5:
		_sound("bell",.65)
	if kind in ["fish","splash","angler","miss"] and old < 4 and t >= 4:
		_sound("water",1.2)
	if kind in ["rain","drip","coat","splash","umbrella"] and not dry and director.weather.rain_intensity() < 0.08:
		dry = true
		line = "Tạnh rồi kìa!"
		speak_at = t
		length = t + 4
		_sound("wings",1)
	modulate.a = minf(smoothstep(0,0.45,t), smoothstep(0,0.65,length-t))
	queue_redraw()


func visit_fraction() -> float:
	return smoothstep(0,1.9,t) * smoothstep(0,1.9,length-t)


func _person(at: Vector2, look: int, direction: int, moving := false) -> void:
	var frame := t*speed if moving else 0.0
	if look == -1:
		var col := 1 if fmod(t,3.5) < 0.16 else 0
		draw_texture_rect_region(PEOPLE.ART.CAST,Rect2(at.round()-Vector2(20,34),Vector2(40,40)),Rect2(col*40,0,40,40))
	else:
		PEOPLE.walker(self,at,look,direction,frame)


func _pet(at: Vector2, animal: int, moving := true) -> void:
	var frame := int(t*8*speed)%6 if moving else 1
	draw_texture_rect_region(PETS,Rect2(at.round()-Vector2(24,27),Vector2(48,32)),Rect2(48*frame,animal*32,48,32))


func _bench_guest() -> void:
	var spot := Vector2(20*sign_x,0)
	if t < 2 or t > length-2:
		var from := base + path * 0.78
		var p := from.lerp(spot,visit_fraction())
		_person(p, row, 2 if (t < 2) == (sign_x > 0) else 3, true)
		return
	for y in [-16,-6]:
		draw_rect(Rect2(spot+Vector2(-11,y),Vector2(22,7)),Color("374440"))
		draw_rect(Rect2(spot+Vector2(-10,y+1),Vector2(20,5)),Color("baac89"))
		draw_rect(Rect2(spot+Vector2(-10,y+1),Vector2(20,2)),Color("e7d6ab"))
	for x in [-6,1]:
		draw_rect(Rect2(spot+Vector2(x,-5),Vector2(5,9)),Color("425165"))
		draw_rect(Rect2(spot+Vector2(x,3),Vector2(6,3)),INK)
	var act := "nap" if kind == "nap" and t > 4 else ("talk" if not line.is_empty() and t < 6 else "rest")
	PEOPLE.seated(self,spot,row,act,fmod(t*speed,2.4)/2.4,t,-1,false,false,-sign_x)


func _cat() -> void:
	if director._special:
		return
	var p := (base + path*0.65).lerp(Vector2(14*sign_x,10),visit_fraction())
	if variant == "jump" or variant == "curl":
		p.y -= visit_fraction()*9 + sin(PI*clampf((t-1.15)*1.25,0,1))*14
	elif variant == "miss":
		p.y -= sin(PI*clampf((t-1.7)*1.75,0,1))*9
	elif variant == "rub":
		p.x += sin(t*4*speed)*4
	elif variant == "look":
		p.x += 17*sign_x
	if variant == "curl" and t > 2 and t < length-2:
		draw_circle(p+Vector2(0,-5),8,INK)
		draw_circle(p+Vector2(0,-5),7,Color("6a6478"))
		draw_arc(p+Vector2(0,-5),6,0.5,4.0,10,Color("eee2c9"),2)
		draw_circle(p+Vector2(-4,-8),4,Color("93859c"))
		draw_line(p+Vector2(-6,-8),p+Vector2(-3,-8),INK)
	else:
		_pet(p,4 if (t < length-2) == (sign_x > 0) else 5, visit_fraction() < 1 or variant=="rub")


func _river() -> void:
	var p: Vector2 = director.water - global_position
	var u := t / length
	var drift := Vector2((u-.5)*68,roundf(sin(t*speed*2)*2))
	if kind == "lights":
		for i in 5:
			if t > i*1.4:
				var reflection := p + Vector2(i*14-28, 0)
				for j in 5:
					draw_line(reflection+Vector2(-2+sin(j+t),j*4),reflection+Vector2(3,j*4),Color("fbd278aa"))
		return
	if kind in ["skiff","paper","lantern","leaf"]:
		p += drift
		draw_arc(p,10,0.15,2.9,14,WATER)
		if kind == "leaf":
			draw_line(p-Vector2(2,1),p+Vector2(3,1),GOLD,3)
		elif kind == "lantern":
			for i in 4:
				draw_circle(p-Vector2(0,6),8+i*4,Color("ffd5791e"))
			draw_rect(Rect2(p-Vector2(8,1),Vector2(16,3)),INK)
			draw_rect(Rect2(p-Vector2(7,10),Vector2(14,10)),RED)
			draw_rect(Rect2(p-Vector2(5,12),Vector2(10,13)),Color("ff964f"))
			draw_rect(Rect2(p-Vector2(3,10),Vector2(6,10)),GOLD)
			draw_line(p-Vector2(5,12),p+Vector2(5,-12),INK,2)
			for j in 4:
				var glint := p+Vector2(sin(t*2+j)*2,4+j*3)
				draw_line(glint-Vector2(4-j,0),glint+Vector2(4-j,0),Color("ffb45199"))
		else:
			var scale_x := 2.3 if kind == "skiff" else 1.0
			draw_colored_polygon(PackedVector2Array([p+Vector2(-9*scale_x,-5),p+Vector2(9*scale_x,-5),p+Vector2(5*scale_x,2),p+Vector2(-5*scale_x,2)]),Color("86492f") if kind == "skiff" else Color("fff3cf"))
			if kind == "skiff":
				draw_texture_rect_region(DISTRICT,Rect2(p.round()-Vector2(24,25),Vector2(49,28)),Rect2(23,463,82,47))
				draw_line(p+Vector2(9,-12),p+Vector2(15+sin(t*3)*5,7),Color("b27a49"),2)
			else:
				draw_colored_polygon(PackedVector2Array([p+Vector2(-5,-5),p+Vector2(1,-11),p+Vector2(5,-5)]),Color("ffd890"))
	elif kind == "dragonfly":
		for i in 2:
			var q := p + Vector2(32*sin(t*1.8+i),12*cos(t*2+i))
			draw_line(q-Vector2(4,0),q+Vector2(4,0),RED,2)
			draw_line(q-Vector2(2,sin(t*30)*4),q+Vector2(2,sin(t*30)*4),WATER,2)
	elif kind == "bird":
		_pet(p+Vector2(180*(u-.5),-absf(2*u-1)*74),0)
	elif kind == "angler":
		var angler := p - Vector2(73,0)
		_person(angler,1,3)
		var tip := angler + Vector2(36,-15-25*smoothstep(3,4,t))
		draw_line(angler-Vector2(0,14),tip,GOLD,2)
		draw_line(tip,tip+Vector2(5,23),WATER)
		draw_line(tip+Vector2(5,23),tip+Vector2(8,30),Color("64944b"),4)
	else:
		var f := fmod(t,4.0)
		if f > 3:
			draw_circle(p+Vector2((f-3.5)*19,-sin(PI*(f-3))*18),3,GOLD)
		else:
			draw_arc(p,3+f*6,0,TAU,20,Color(WATER,1-f/3))


func _country() -> void:
	var u := t/length
	if kind == "fireflies":
		for i in 18:
			var p := Vector2(sin(i*23+t*.65)*115,cos(i*8+t*.43)*54-20)
			draw_circle(p,5,Color("e6fb6933"))
			draw_circle(p,1.5,Color("f3ff7f",.6+.4*sin(i+t*speed*3)))
		return
	if kind in ["kite","string"]:
		var kid := base + path * u
		_person(kid,3,3 if sign_x>0 else 2,true)
		var kite := kid+Vector2(37+sin(t)*8,-85+sin(t*speed*2)*6)
		if kind=="kite":
			kite += Vector2(104,-57)*smoothstep(3,9,t)
		if t < 3 or kind == "string":
			draw_line(kid-Vector2(0,15),kite,Color("f7d89baa"))
		draw_colored_polygon(PackedVector2Array([kite+Vector2(-9,0),kite+Vector2(0,-8),kite+Vector2(9,0),kite+Vector2(0,13)]),RED)
		draw_line(kite+Vector2(0,-7),kite+Vector2(0,14),GOLD,2)
		for i in 5:
			draw_circle(kite+Vector2(sin(i*.4+t)*4,15+i*3),1.5,GOLD)
		return
	for i in 5:
		_pet(Vector2(380*(u-.5)-i*22,-77+sin(t+i)*10),0)
	if kind in ["buffalo","farmer"]:
		var spot := base+path*u
		_person(spot,7,3 if sign_x>0 else 2,true)
		if kind == "buffalo":
			draw_texture_rect_region(STOCK,Rect2(spot+Vector2(-32-43*sign_x,-41),Vector2(64,48)),Rect2((int(t*7)%6)*64,0,64,48))
	if kind == "smoke":
		for j in 7:
			var age := fmod(t*speed+j,6)
			draw_circle(base+path+Vector2(sin(age)*6,-28-age*9),3+age,Color(1,1,.9,.35-age*.05))
	for j in 16:
		var blade := base+Vector2(5*j,9)
		draw_line(blade,blade+Vector2(sin(t*speed*3+j*.4)*4,-9),Color("c6ad56"),2)


func _rain() -> void:
	var p := (base+path).lerp(speaker,visit_fraction())
	_person(p,2,2,t<2 or t>length-2)
	if dry:
		_pet(p+Vector2(10*t-80,-7*t),0)
	if kind == "coat":
		draw_texture_rect_region(PETS, Rect2(p+Vector2(8,-27),Vector2(48,32)),Rect2(0,192,48,32))
		draw_colored_polygon(PackedVector2Array([p+Vector2(20,-20),p+Vector2(37,-20),p+Vector2(45,-6),p+Vector2(13,-6)]),Color("528ca7"))
	if kind=="umbrella":
		_person(p+Vector2(18,0),6,2)
		draw_line(p+Vector2(6,-16),p+Vector2(6,-34),INK,2)
		draw_arc(p+Vector2(7,-30),21,PI,TAU,16,RED,6)
		draw_line(p+Vector2(-14,-29),p+Vector2(28,-29),GOLD,2)
	if kind=="splash":
		_person(p+Vector2(23,7),3,2,true)
		for j in 6:
			draw_circle(p+Vector2(17+j*2,8-absf(sin(t*6+j))*8),1,WATER)
	if kind=="drip" and not director.sitting:
		PEOPLE.hand(self,Vector2(-5*sign_x,-13),Vector2(-17*sign_x,-9))
	var bucket := Vector2(-26*sign_x,6)
	draw_rect(Rect2(bucket-Vector2(6,9),Vector2(12,10)),Color("507e8d"))
	draw_rect(Rect2(bucket-Vector2(7,10),Vector2(14,2)),WATER)
	for i in 3:
		var drop := bucket + Vector2(i*3-3,-40+30*fmod(t*(1 if dry else 3)+i*.3,1.0))
		draw_line(drop,drop+Vector2(0,3),WATER)


func _crowd() -> void:
	var a := base
	var b := base+path
	var u := t/length
	var left := 2 if sign_x>0 else 3
	var right := 5-left
	if kind in EVENTS.BUS or kind == "mother":
		var ride := b - Vector2(0,14)
		if kind in ["late","farewell","tickets"]:
			ride.x += 142*sign_x*smoothstep(0 if kind=="late" else 6, 5 if kind=="late" else 12,t)
		else:
			ride.x += 112*sign_x*(1.0-smoothstep(0,2,t))
		draw_texture_rect_region(TRAFFIC,Rect2(ride-Vector2(32,43),Vector2(64,56)),Rect2(0,336,64,56))
	match kind:
		"mother","homecoming","friends","farewell":
			var together := smoothstep(.08,.58,u)
			if kind == "farewell":
				together = 1.0-smoothstep(.36,.9,u)
			var person := b.lerp(a+Vector2(12*sign_x,2),together)
			_person(a,1 if kind=="mother" else 2,right)
			_person(person,5 if kind=="friends" else 6,left,together > 0 and together < 1)
			if together > .95:
				PEOPLE.hand(self,a-Vector2(0,16),person-Vector2(0,15))
				PEOPLE.hand(self,person-Vector2(0,12),a-Vector2(0,10))
			else:
				PEOPLE.hand(self,a-Vector2(0,15),a+Vector2(9*sign_x,-26+sin(9*t)*3))
		"dismissal","schoolkids":
			_person(b,2,left)
			draw_texture_rect_region(TRAFFIC,Rect2(a-Vector2(32,56),Vector2(64,56)),Rect2(0,504,64,56))
			for i in 5:
				var f := clampf((t-i*.8)/5,0,1)
				if i == 2:
					f = clampf((t-1.6-minf(maxf(0,t-3),1.6))/5,0,1)
				var p := a.lerp(b,f)+Vector2(-i*13*sign_x,6*(i%2))
				if i >= 3:
					p.y += 6*sin(t*4+i)*speed
				if f > 0:
					_person(p,3 if i%2==0 else 5,right,f<1 and not (i==2 and t>3 and t<4.6))
					if i==2 and t>3 and t<4.6:
						PEOPLE.hand(self,p-Vector2(4,10),p-Vector2(8,19))
					draw_rect(Rect2(p+Vector2(-8*sign_x,-16),Vector2(7,9)),RED if i%2==0 else GOLD)
		"tea","chess","evening":
			var at := speaker if kind=="tea" else a
			_person(at,1 if kind=="chess" else 7,right)
			var table := at+Vector2(17*sign_x,-4)
			draw_rect(Rect2(table-Vector2(13,4),Vector2(26,8)),Color("a76343"))
			if kind == "tea":
				draw_texture_rect(TEA,Rect2(table-Vector2(6,15),Vector2(12,12)),false)
				PEOPLE.hand(self,at-Vector2(0,14),table+Vector2(sin(t*3)*7,-4))
			else:
				_person(at+Vector2(36*sign_x,0),7,left)
				for j in 6:
					draw_circle(table+Vector2((j%3)*6-6,-3*(j/3)),2,GOLD if j%2 else INK)
				PEOPLE.hand(self,at-Vector2(0,14),table+Vector2(sin(t*2)*8,-3))
		"chase","commute","morning":
			var p := a.lerp(b,u)
			draw_texture_rect_region(TRAFFIC,Rect2(p-Vector2(32*sign_x,43),Vector2(64*sign_x,56)),Rect2((int(t*8)%6)*64,0,64,56))
			if kind == "chase":
				draw_rect(Rect2(p+Vector2(-15,-22),Vector2(12,10)),GOLD)
				_pet(p-Vector2(31*sign_x,0),3 if sign_x>0 else 2)
		"ice":
			_person(a,3,0)
			var ice := a+Vector2(9,-14+17*smoothstep(2,2.48,t))
			draw_line(ice,ice+Vector2(2,6),GOLD,3)
			draw_circle(ice,4,Color("ffa2b0"))
			if t>2.48:
				draw_line(ice-Vector2(5,0),ice+Vector2(4,0),Color("ffa2b0"),3)
		"vendor","siesta","doze":
			if kind == "doze" and t >= 5:
				_person(a,6,right)
			else:
				PEOPLE.seated(self,a,7 if kind=="vendor" else 6,"nap",fmod(t,3)/3,t,-1,false)
			draw_rect(Rect2(a+Vector2(12,-6),Vector2(18,9)),Color("c89452"))
			for j in 3:
				draw_circle(a+Vector2(16+j*5,-7),3,RED if j%2 else GOLD)
		"late","waiting","tickets":
			var p := a.lerp(b,smoothstep(.12,.6,u)) if kind=="late" else a
			if kind == "tickets":
				var chair := p+Vector2(16,-smoothstep(4,6,t)*11)
				draw_rect(Rect2(chair-Vector2(6,5),Vector2(14,4)),RED)
				for off in [-6,5]:
					draw_rect(Rect2(chair+Vector2(off,-2),Vector2(2,6)),INK)
			_person(p,6,right,kind=="late" and u<.6)
			PEOPLE.hand(self,p-Vector2(0,14),p+Vector2(6,-12+sin(3*t)*4))
			draw_rect(Rect2(p+Vector2(8,-9),Vector2(10,10)),Color("86503b"))
		"shopping","night":
			_person(a.lerp(b,u),2 if kind=="shopping" else 6,right,true)


func _draw() -> void:
	if kind.is_empty() or kind.begins_with("think_"):
		return
	if kind in ["stranger","tuan","nap"]:
		_bench_guest()
	elif kind in ["cat","sleepcat"]:
		_cat()
	elif kind in EVENTS.RIVER or kind=="lantern":
		_river()
	elif kind in ["kite","sunset","farmer","buffalo","fireflies","smoke","string"]:
		_country()
	elif kind in ["rain","umbrella","coat","splash","drip"]:
		_rain()
	elif kind == "NPC_BacNam":
		PEOPLE.ART.chef(self,speaker,int(t*4)%8)
	elif kind == "NPC_CoMai":
		draw_rect(Rect2(speaker+Vector2(12,-4),Vector2(14,8)),Color("c7834f"))
	else:
		_crowd()
