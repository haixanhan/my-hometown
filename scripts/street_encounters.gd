extends Node2D

const PETS := preload("res://assets/characters/street_life.png")
const BELL := preload("res://assets/audio/sfx/cart_bell.wav")
var lane: RefCounted
var kind := ""
var countdown := 12.0
var age := 0.0
var after_rain := 0.0
var object_at := Vector2.ZERO
var start := 0.0
var end := 0.0
var bell := AudioStreamPlayer2D.new()
var last := ""


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(bell)
	bell.bus = &"SFX"
	bell.stream = BELL
	bell.volume_db = -15
	bell.max_distance = 360


func finish() -> void:
	lane = null
	kind = ""
	bell.stop()
	queue_redraw()


func holds(route: RefCounted) -> bool:
	return route == lane and kind not in ["birds","dog","swarm"]


func pose_for(route: RefCounted, i: int) -> String:
	if route == lane:
		match kind:
			"dog","shake","photo","shelter": return kind
			"ball","hat": return "hello" if age>4.3 else ""
			"meet": return "hello" if i == int(age/1.5)%2 else ""
			"ice": return "hello" if i == 0 else ""
	return route.action


func advance(crowd: Node, delta: float) -> void:
	after_rain = 35.0 if crowd.rain > 0.4 else after_rain-delta
	if lane != null:
		age += delta
		if age >= 6 or lane.leaving or lane.people.is_empty() or (crowd.rain>0.35 and kind!="shelter"):
			finish()
			return
		if kind in ["hat","ball","ice","shelter"]:
			var u := smoothstep(0.1,2.4,age) if kind=="shelter" else smoothstep(1.5,4.3,age)
			lane.progress = lerpf(start,end,u)
			object_at = lane.sample(lerpf(start,end,smoothstep(0,2.3,age)))
		queue_redraw()
		return
	countdown -= delta
	if countdown>0 or crowd.minute<360 or crowd.minute>=1140:
		return
	countdown = 3.0
	var options: Array = []
	for item in crowd.active:
		if crowd.street.comedy!=null and crowd.street.comedy.pack.lane==item:
			continue
		var p: Vector2 = item.people[0].position
		var d := p.distance_to(crowd.player.global_position)
		if item.leaving or d<42 or d>195 or item.people[0].crossing or item==crowd.chatter.lane:
			continue
		if crowd.rain>0.35:
			if item.crossings.is_empty():
				options.append(["shelter",item])
			continue
		if after_rain>0:
			options.append(["shake",item])
		if item.role in ["play","yard","pupils"]:
			options.append(["birds",item])
			if item.crossings.is_empty() and item.action not in ["racket","kick","football"] and item.path.size()>=4:
				options.append(["ball",item])
				options.append(["ice",item])
		if item.role in ["neighbors","gate"] and item.people.size()==2:
			options.append(["meet",item])
		if item.role in ["walk","river","runner","relax"]:
			options.append(["photo",item])
			options.append(["dog",item])
			if item.crossings.is_empty():
				options.append(["hat",item])
	if last!="swarm" and crowd.rng.randf()<0.22 and crowd.street._wildlife.flutter(crowd.player.global_position):
		last = "swarm"
		countdown = crowd.rng.randf_range(24,47)
		return
	if options.is_empty():
		return
	var choice: Array = options[crowd.rng.randi_range(0,options.size()-1)]
	if choice[0]==last and options.size()>1:
		return
	begin(choice[0],choice[1])
	countdown = crowd.rng.randf_range(24,47)


func begin(event: String, route: RefCounted) -> void:
	lane = route
	kind = event
	last = kind
	age = 0
	start = lane.progress
	var limit: float = (lane.path.size()-lane.people.size())*32.0
	end = minf(start+72,limit) if start < limit*0.5 else maxf(0,start-72)
	if kind == "shelter":
		end = 0 if start<limit*0.5 else limit
	global_position = lane.sample(start)
	object_at = global_position
	if kind == "ice":
		bell.global_position = lane.sample(end)
		bell.play()


func _draw() -> void:
	if lane == null:
		return
	var p := to_local(object_at).round()
	var ink := Color("403246")
	match kind:
		"hat":
			if age<4.3:
				p.y -= roundf(4+maxf(0,1-age/2.7)*(31+sin(age*7)*6))
				draw_rect(Rect2(p-Vector2(9,0),Vector2(18,3)),ink)
				draw_rect(Rect2(p-Vector2(6,5),Vector2(12,6)),Color("efb85c"))
		"ball":
			if age<4.3:
				p.y -= 5+absf(sin(age*6))*maxf(0,14-age*5)
				draw_circle(p,6,ink)
				draw_circle(p,5,Color("fff6d7"))
				draw_circle(p,2,ink)
		"ice":
			p = to_local(lane.sample(end))+Vector2(0,-21)
			draw_texture_rect_region(preload("res://assets/characters/cast/passersby.png"),
				Rect2(p-Vector2(20,34),Vector2(40,40)),Rect2(240,3200,40,40))
		"birds":
			for i in 3:
				var u := maxf(0,age-i*0.18)
				if u<3.5:
					p = Vector2((i-1)*(10+18*u),-20-u*32).round()
					draw_texture_rect_region(PETS,Rect2(p-Vector2(24,12),Vector2(48,32)),Rect2(int(u*11)%6*48,0,48,32))
