extends RefCounted

const Rules = preload("res://scripts/luck_rules.gd")
const WEDDING := Vector2(935,422)
const BIRTHDAY := Vector2(-60,184)
const TEA := Vector2(530,590)
var host: Node
var life: Node
var hero: CharacterBody2D
var street: Node
var cat: RefCounted
var home: Vector2
var target: Vector2
var day := 0
var note := Vector2.INF
var wedding := false
var birthday := false
var wet := false
var scan := 0.0
var time := 0.0
var distance := 0.0
var decorated := false
var last := Vector2.INF
var rainbows := 0


func setup(source: Node) -> void:
	host = source
	life = host.life
	hero = host.hero
	street = host.street


func arrange() -> void:
	day = host.book.day
	wedding = host.roll("wedding")<.23
	birthday = host.roll("birthday")<.3
	var spots: Array[Vector2] = [Vector2(686,303),Vector2(1320,598),Vector2(1760,174),Vector2(-560,1488),Vector2(-440,-350),Vector2(400,-350)]
	for zone in ["ben_xe","bo_song","truong_hoc","trung_tam"]:
		if life.orchard.benches.has(zone):
			spots.append(life.orchard.benches[zone])
	note = spots[floori(host.roll("location")*spots.size())]
	last = Vector2.INF
	distance = 0
	host.queue_redraw()


func advance(delta: float) -> void:
	if day!=host.book.day:
		arrange()
	time += delta
	var pos := hero.global_position
	var step := pos.distance_to(last)
	last = pos
	if step<24:
		distance += step
	scan -= delta
	if scan>0:
		return
	scan = .12
	var b: Dictionary = host.book
	var available: bool = b.cool<=0 and b.used.size()<5
	var raining: bool = street._weather.rain_intensity()>.12
	if wet and not raining:
		rainbows += 1
		if available and host.roll("sky",rainbows)<.03 and host.give("L35"):
			wet = false
			return
	wet = raining
	var was := decorated
	decorated = (available and pos.distance_to(note)<390 and "L01" not in b.used) or (wedding and pos.distance_to(WEDDING)<390) or (birthday and pos.distance_to(BIRTHDAY)<390)
	if not available:
		distance = 0
	if was!=decorated:
		host.queue_redraw()
	if host.leaving_home:
		host.leaving_home = false
		if available and life._clock.get_minutes()<720 and host.chance("L03",.25):
			return
	if not available or step==0 or step>=24:
		return
	if pos.distance_to(note)<16 and host.give("L01"):
		return
	if wedding and pos.distance_to(WEDDING)<31 and host.give("L23",0,WEDDING):
		return
	if birthday and pos.distance_to(BIRTHDAY)<26 and host.give("L27",0,BIRTHDAY):
		return
	if distance<48:
		return
	var segment := distance
	distance = 0
	b.walk = mini(1000000,int(b.walk)+1)
	if host.roll("L37")<.01 and host.give("L37"):
		return
	if hero.get_real_velocity().length()<=105 and meet_cat(pos):
		return
	if neighbors(pos,raining):
		return
	var minute: int = life._clock.get_minutes()
	if not raining and minute>=660 and minute<=960 and test("L15",.015*segment/48,pos):
		return
	if not QuestManager.festival.party_done and QuestManager.festival.can_open() and pos.distance_to(TEA)<170 and host.roll("L33")<.05:
		host.give("L33",0,pos)


func test(id: String, probability: float, pos: Vector2) -> bool:
	if not host.ready_for(id) or host.roll(id,host.book.walk)>=probability*host.multiplier(id):
		return false
	return host.give(id,0,pos)


func neighbors(pos: Vector2, raining: bool) -> bool:
	var minute: int = life._clock.get_minutes()
	if pos.distance_to(TEA)<60 and not raining and minute>=540 and minute<1020:
		if test("L11",.4 if life.state.finished_jobs.has("cleanup") else .23,TEA):
			return true
	for tree in life.orchard.trees:
		if tree.count>0 and pos.distance_to(tree.global_position)<44 and test("L18",.36,tree.global_position):
			return true
	for npc in host.get_tree().get_nodes_in_group("area_npc"):
		if not npc.is_visible_in_tree() or pos.distance_to(npc.global_position)>65:
			continue
		var id := str(npc.name)
		var at: Vector2 = npc.global_position
		if id in life.state.NEIGHBORS and life.affinity(id)>=3 and test("L10",.17,at):
			return true
		if id=="NPC_BaSau":
			var helped := QuestManager.get_quest_status("buy_fish_sauce")==QuestManager.QuestStatus.COMPLETED
			if test("L02",.32 if helped else .16,at):
				return true
		if id=="NPC_CoLan" and test("L16",.32 if QuestManager.get_quest_status("deliver_bread")==QuestManager.QuestStatus.COMPLETED else .12,at):
			return true
		if id=="NPC_BacTu" and test("L28",.1,at):
			return true
	for lane in street._crowd.active:
		for person in lane.people:
			var at: Vector2 = person.global_position
			if not person.is_visible_in_tree() or pos.distance_to(at)>55:
				continue
			if lane.role=="farmer" and test("L12",.35,at):
				return true
			if lane.role in ["play","pupils","yard"] and test("L30",.15,at):
				return true
			if lane.role in ["neighbors","walk","relax"] and test("L21",.05,at):
				return true
	return false


func meet_cat(pos: Vector2) -> bool:
	for actor in street._actors:
		if actor.mode!=&"cat" or actor.sprite==null or pos.distance_to(actor.position)>56:
			continue
		var end := pos+Vector2(12 if actor.position.x>pos.x else -12,0)
		if not life.humor.road.clear_segment(actor.position,end):
			continue
		var helped := QuestManager.get_quest_status("find_lost_cat")==QuestManager.QuestStatus.COMPLETED
		if host.roll("pet",host.book.walk)>(.55 if helped else .28):
			return false
		var lucky: bool = host.roll("L34",host.book.walk)<.01
		if (lucky and host.give("L34",0,actor.position)) or host.give("L13",0,actor.position):
			cat = actor
			home = actor.position
			target = end
			return true
	return false


func move_cat(age: float, delta: float) -> void:
	if cat==null:
		return
	if cat.sprite==null or not street._actors.has(cat):
		release_cat()
		return
	cat.position = home.lerp(target,smoothstep(0,.8,age)-smoothstep(2,3,age))
	cat.facing_left = (home.x>target.x) != (age>2)
	cat.wait = 1 if age>.8 and age<2 else 0
	cat.animation_time += delta*9


func release_cat() -> void:
	if cat!=null:
		cat.position = home
		cat.wait = 1.0
		cat = null
