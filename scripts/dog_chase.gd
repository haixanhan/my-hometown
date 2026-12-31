extends Node2D
## Owns one short detour. Only ambient pedestrians and animals are eligible.
const Rules = preload("res://scripts/dog_chase_rules.gd")
const Runner = preload("res://scripts/dog_runner.gd")
const Art = preload("res://scripts/dog_chase_art.gd")
const BARK := ["Gâu! Gâu!","GÂU GÂU GÂU!","Gừ… GÂU!","Gâu!!!","Ẳng! Gâu gâu!","Gừừừừ…"]
var road: Node
var street: Node
var life: Node
var hero: CharacterBody2D
var rng := RandomNumberGenerator.new()
var dog: RefCounted
var lane: RefCounted
var pedestrian: Node2D
var serial := 0
var bike: RefCounted
var cat: RefCounted
var lead: Runner
var partner: Runner
var kind := ""
var twist := ""
var phase := ""
var age := 0.0
var clock := 0.0
var duration := 0.0
var stopped := 0.0
var next_scan := 12.0
var scan_ship := 0.0
var bark_left := 0
var pulse := 0.0
var scan_wet := 0.0
var switched := false
var gain := 0
var anchor := Node2D.new()


func setup(manager: Node) -> void:
	road = manager
	life = road.humor.life
	hero = life._player
	street = road.street
	z_index = 9
	add_child(anchor)


func free_play() -> bool:
	return (life.humor.idle() and not hero.playing_outside and not life.rest.sitting and life.action.mode==""
		and (life.past==null or (not is_instance_valid(life.past.film) and not life.past.world.bubble.visible and life.past.world.timeout<=0))
		and life.humor.guests.code=="" and life.humor.room.scenes.current<0 and life.humor.room.scenes.joke=="")


func eligible(pet: RefCounted, code: String) -> bool:
	return (road.mode=="" and free_play() and life.humor.active=="" and pet.mode==&"dog"
		and pet.sprite!=null and street.play.dog!=pet and life.incidents.pet==null and life.incidents.event==""
		and life.luck.event=="" and not life.state.incidents.has("bill")
		and Rules.can_start(life.state.dog_chases,life._clock.get_day(),code))


func scan(delta: float) -> void:
	if not free_play():
		return
	var book: Dictionary = life.state.dog_chases
	if book.get("cool",0)>0:
		book.cool = maxf(0,book.cool-delta)
		return
	next_scan -= delta
	scan_ship -= delta
	var courier: Node = life.delivery
	var delivery: bool = scan_ship<=0 and courier.visible and not courier._arrived and not courier._leaving and not courier._route.is_empty()
	if next_scan>0 and not delivery:
		return
	var walkers := next_scan<=0
	if walkers:
		next_scan = rng.randf_range(2.2,4.0)
	if delivery:
		scan_ship = .35
	for pet in street._actors:
		if pet.mode!=&"dog" or pet.sprite==null or not life.humor.in_view(pet.position):
			continue
		if delivery and pet.position.distance_to(courier.global_position)<115 and begin(pet,"D06"):
			return
		if not walkers or not eligible(pet,"D03") or rng.randf()>.42:
			continue
		for route in street._crowd.active:
			if route.leaving or route.people.is_empty() or route.action not in ["","tag","chase"] or street._crowd.events.lane==route:
				continue
			if route.role not in ["play","runner","walk","neighbors","office","river"]:
				continue
			if route.role=="play" and route.region!="cong_vien":
				continue
			var person: Node2D = route.people[0]
			if not person.visible or person.modulate.a<.7 or person.crossing or pet.position.distance_to(person.global_position)>105:
				continue
			var code := "D07" if route.role=="play" else ("D04" if route.role=="runner" else "D03")
			if begin(pet,code,route):
				return


func begin(pet: RefCounted, code: String, subject: RefCounted = null) -> bool:
	if not eligible(pet,code):
		return false
	var point := hero.global_position
	if code=="H20":
		point = subject.position
	elif code=="D06":
		point = life.delivery.global_position
	elif code!="R01":
		point = subject.people[0].global_position
	if not road.clear_segment(pet.position,point):
		return false
	var choice := choose(code,rng.randf())
	if code=="R01":
		if not life.incidents.allowed("R01",8):
			return false
		if choice!="D13" and not life.incidents.apply("R01",8,pet.position,true):
			return false
	kind = code
	twist = choice
	dog = pet
	lead = Runner.new(road,dog.position,point)
	road.mode = code
	road.eligible = false
	if code=="H20":
		bike = subject
		life.state.humor.H20 = life._clock.get_day()
	elif subject!=null:
		lane = subject
		pedestrian = lane.people[0]
		serial = pedestrian.serial
		if (point-pet.position).dot(lane.sample(lane.progress+lane.direction*8)-point)<0:
			lane.direction *= -1
		lane.pause = .45
	if twist=="D10":
		for offset in [Vector2(-34,6),Vector2(32,-8),Vector2(0,30)]:
			var second: Vector2 = lead.home+offset
			if road.clear_segment(second,lead.home):
				partner = Runner.new(road,second,lead.home)
				break
		if partner==null:
			twist = ""
	phase = "notice"
	age = 0
	clock = 0
	duration = rng.randf_range(3,4) if code in ["H20","D06"] else rng.randf_range(3,5)
	switched = false
	stopped = 0
	scan_wet = 0
	gain = 0
	bark_left = 0
	dog.sprite.hide()
	Rules.mark(life.state.dog_chases,life._clock.get_day(),kind,rng.randi_range(90,150))
	SaveManager.save_game.call_deferred()
	queue_redraw()
	return true


func choose(code: String, roll: float) -> String:
	if code=="D07":
		return ""
	if roll<.08:
		return "D08"
	if roll<.13:
		return "D09"
	if roll<.16:
		return "D10"
	if roll<.26:
		return "D11"
	if roll<.36 and code=="R01":
		return "D12"
	if roll>=.36 and roll<.44 and code=="R01" and life.luck.ready_for("D13") and life.state.energy<100 and life.luck.book.energy<35:
		return "D13"
	return "D15" if roll>=.44 and roll<.52 else ""


func target() -> Vector2:
	if cat!=null:
		return cat.position if street._actors.has(cat) and cat.sprite!=null else Vector2.INF
	if kind=="R01":
		return hero.global_position
	if kind=="D06":
		var ship: Node = life.delivery
		return ship.global_position if ship.visible and not ship._arrived and not ship._leaving else Vector2.INF
	if bike!=null:
		return bike.position if street._actors.has(bike) and bike.sprite!=null else Vector2.INF
	if lane!=null and not lane.leaving and street._crowd.active.has(lane) and pedestrian.serial==serial and pedestrian.visible:
		return pedestrian.global_position
	return Vector2.INF


func bark() -> void:
	var r := rng.randi_range(0,99)
	var index := int(r>=35)+int(r>=55)+int(r>=70)+int(r>=85)+int(r>=95)
	var line: String = BARK[index]
	var actor: Node2D = anchor
	if kind=="D04" and rng.randf()<.5:
		line = "Tập thế đủ rồi mà!"
		actor = pedestrian
	elif kind=="D06" and rng.randf()<.5:
		line = "Anh giao hàng thôi mà!" if rng.randf()<.5 else "Khách ơi, ra cứu anh!"
		actor = life.delivery
	elif kind=="D07":
		line = "Gâu gâu~"
	life.humor.show_caption(kind,actor,Vector2(0,-7),line)
	if life.humor.active==kind:
		life.humor.remaining = 1.55
	bark_left = [2,3,2,1,3,1][index]
	pulse = 0


func tick(delta: float) -> void:
	if not free_play() or dog.sprite==null or not street._actors.has(dog) or lead.at.distance_to(hero.global_position)>470:
		finish()
		return
	clock += delta
	age += delta
	var point := target()
	if not point.is_finite() and phase in ["notice","warn","run"]:
		brake()
	anchor.global_position = lead.at
	if bark_left>0:
		pulse -= delta
		if pulse<=0:
			street.play.fx.sound("dog",lead.at,1.25 if kind=="D07" else 1.0)
			pulse = .21
			bark_left -= 1
	match phase:
		"notice","warn":
			lead.track(point)
			lead.look(point)
			if phase=="notice" and age>=.42:
				phase = "warn"
				age = 0
				bark()
			elif phase=="warn" and age>=.52:
				phase = "run"
				age = 0
		"run":
			if floori(age*3) != floori((age-delta)*3) and lead.at.distance_to(hero.global_position) < 64:
				PadControls.pulse(0.42,0.11)
			var before := lead.stride
			lead.follow(point,delta,165 if age<.45 else 151,38 if kind in ["H20","D06"] else 30)
			if int(before/36)!=int(lead.stride/36):
				street.play.fx.sound("paw",lead.at,1.65)
			if partner!=null:
				partner.follow(lead.at,delta,150,42)
			variant(delta,point)
			if phase=="run" and (age>=duration or lead.at.distance_to(lead.home)>=390 or lead.stuck>.4):
				brake()
		"brake":
			if twist=="D12" and switched and age<.45:
				var facing := lead.facing
				lead.retreat(delta,46)
				lead.facing = facing
			elif twist=="D13" and switched and age<.5 and point.is_finite():
				lead.follow(point,delta,33,20)
			elif age<.23 and twist not in ["D12","D13","D15"]:
				var slide := 58 if twist=="D09" and switched else 23
				lead.move(lead.at+lead.facing*8,slide*delta*(1-age/.23))
			if age>.95:
				phase = "return"
				age = 0
		"return":
			var done := lead.retreat(delta,88)
			var other := partner==null or partner.retreat(delta,88)
			if (done and other) or age>10:
				finish()
				return
	dog.position = lead.at
	dog.facing_left = lead.facing.x<0
	queue_redraw()


func variant(delta: float, point: Vector2) -> void:
	if switched:
		return
	match twist:
		"D08":
			if age<.7:
				return
			for pet in street._actors:
				if pet.mode==&"cat" and pet.sprite!=null and life.luck.walk.cat!=pet and pet.position.distance_to(lead.at)<160 and road.clear_segment(lead.at,pet.position):
					cat = pet
					cat.wait = 0
					lead.trail.assign([cat.position])
					switched = true
					return
		"D09":
			scan_wet -= delta
			if scan_wet<=0 and street._weather._wetness>.12:
				scan_wet = .08
				for puddle in street._weather._puddle_anchors:
					if lead.at.distance_to(puddle)<18:
						switched = true
						street.play.fx.sound("water",lead.at)
						brake()
						return
		"D12":
			var facing: Vector2 = {&"left":Vector2.LEFT,&"right":Vector2.RIGHT,&"up":Vector2.UP,&"down":Vector2.DOWN}[hero.last_facing]
			stopped = stopped+delta if hero.get_real_velocity().length()<1 and facing.dot(point.direction_to(lead.at))>.6 else 0
			if stopped>=.5 and lead.at.distance_to(point)<85:
				switched = true
				brake()
		"D13":
			if lead.at.distance_to(point)<32:
				var before: int = life.state.energy
				if life.luck.give("D13"):
					gain = life.state.energy-before
					life.luck.pending = false
					life.luck.event = ""
				switched = true
				brake()
		"D11","D15":
			if age>=1.85:
				switched = true
				brake()


func brake() -> void:
	phase = "brake"
	age = 0
	bark_left = 0
	if twist=="D11":
		street.play.fx.sound("bell",lead.home,1.6)
	elif twist=="D12" and switched:
		street.play.fx.sound("dog",lead.at,1.55)
	else:
		street.play.fx.sound("leaves",lead.at,.8)


func finish() -> void:
	if dog!=null:
		dog.position = lead.home
		dog.wait = 1.7
		if dog.sprite!=null:
			dog.sprite.global_position = lead.home
			dog.sprite.show()
	if life.humor.active==kind:
		life.humor.dismiss()
	dog = null
	lead = null
	partner = null
	bike = null
	lane = null
	pedestrian = null
	cat = null
	phase = ""
	kind = ""
	road.mode = ""
	queue_redraw()


func _draw() -> void:
	if dog!=null:
		Art.draw_scene(self)
