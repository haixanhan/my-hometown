extends Node2D

const Rules = preload("res://scripts/incident_rules.gd")
const Art = preload("res://scripts/incident_art.gd")
const SITES := {
	"R02":[Vector2(1700,185), Vector2(-560,1488), Vector2(840,305)],
	"R05":[Vector2(-440,-350), Vector2(400,-350)],
	"R11":[Vector2(555,600)],
	"R12":[Vector2(1744,185)]
}
const LINES := {
	"R01":"Nó không cắn đâu cháu ơi!", "R02":"Ai ăn chuối vô ý thế nhỉ…",
	"R03":"Hắt xì! Biết thế trú mưa…", "R05":"May mà hôm nay đi dép…",
	"R07":"Biết thế đi đường lớn!", "R09":"Ơ… tiền của mình!",
	"R11":"Ba nghìn thôi, lần sau đi đứng cẩn thận nhé!",
	"R12":"Rau của cô có phải thảm đâu cháu!"
}
const FX := {"R01":"dog","R02":"rope","R03":"rain","R05":"water","R07":"knock",
	"R09":"leaves","R11":"ice_clink","R12":"leaves","R19":"bell","R25":"school_drum"}
const YARD := Vector2(491,568)
var life: Node
var hero: CharacterBody2D
var street: Node
var rng := RandomNumberGenerator.new()
var sites := {}
var armed := {}
var layout_day := 0
var rain := 0.0
var run := 0.0
var trail: Array[Vector2] = []
var pet: RefCounted
var path: Array[Vector2] = []
var warning := 0.0
var chase := 0.0
var near_pet := ""
var offer := Vector2.INF
var tasting := 0.0
var party := false
var event := ""
var origin: Vector2
var feedback := ""
var age := 0.0
var elapsed := 0.0
var steps: Array[Vector2] = []
var book: Dictionary:
	get: return life.state.incidents


func setup(host: Node) -> void:
	life = host
	hero = life._player
	street = life.humor.street
	z_index = 8


func allowed(id: String, cost: int) -> bool:
	return Rules.allowed(book,life._clock.get_day(),id,cost,life.state.energy,
		WalletManager.get_balance()-QuestManager.get_fish_sauce_reserve())


func quiet() -> bool:
	var h: Node = life.humor
	if life.luck!=null and life.luck.event!="":
		return false
	return (h.idle() and life.action.mode == "" and not hero.playing_outside
		and not life.rest.sitting
		and (life.past == null or (not is_instance_valid(life.past.film) and life.past.world.timeout<=0 and not life.past.world.bubble.visible))
		and h.guests.code == "" and h.road.mode == "" and h.room.scenes.current < 0
		and h.room.scenes.joke == "" and (h.active == "" or h.active.begins_with("R")))


func apply(id: String, cost: int, at: Vector2, chasing := false) -> bool:
	if not quiet() or not allowed(id,cost):
		return false
	var cash := id in Rules.CASH
	if cash and not life._spend(cost):
		return false
	var day: int = life._clock.get_day()
	if book.get("day",0) != day:
		book.clear()
		book.merge({"day":day,"entries":{}})
	book.entries[id] = cost
	book.cooldown = Rules.DELAY
	if id == "R09":
		book.bill = {"x":at.x,"y":at.y,"left":12.0}
	if cash:
		feedback = "−" + WalletManager.format_vnd(cost)
	else:
		var before: int = life.state.energy
		if cost > 0:
			life.spend_energy(cost)
		else:
			life.state.energy = mini(100,before-cost)
			life._panel.set_energy(life.state.energy)
		feedback = "%+d NL" % (life.state.energy-before)
	if chasing:
		# The director owns the caption, floating cost and atomic save with the daily counter.
		return true
	event = id
	origin = at
	age = 0
	steps.clear()
	var line: String = LINES.get(id,"")
	if id == "R19":
		line = "Cô bảo có cay đâu mà…" if cost > 0 else "Ngon quá, cô ơi!"
	if id == "R25":
		line = "Ông Địa quạt bay cả vía!" if cost > 0 else "Kẹo của Ông Địa ngọt ghê!"
	var anchor := at-hero.global_position if id in ["R01","R11","R12"] else Vector2.ZERO
	life.humor.show_caption(id,hero,anchor,line)
	if id == "R02":
		var wobble := hero.create_tween()
		wobble.tween_property(hero.animated_sprite,"rotation",-.32,.1)
		wobble.tween_property(hero.animated_sprite,"rotation",.19,.16)
		wobble.tween_property(hero.animated_sprite,"rotation",0.0,.16)
	street.play.fx.sound(FX[id],hero.global_position)
	SaveManager.save_game()
	queue_redraw()
	return true


func update_bill(delta: float) -> void:
	var bill: Dictionary = book.bill
	var at := Vector2(bill.x,bill.y)
	var amount: int = int(book.entries.R09)
	bill.left -= delta
	if hero.global_position.distance_to(at) <= 14 and WalletManager.get_balance() <= WalletManager.MAX_BALANCE-amount:
		book.erase("bill")
		WalletManager.add_money(amount)
		feedback = "+" + WalletManager.format_vnd(amount)
		event = "refund"
		age = 0
		street.play.fx.sound("bell",at)
	elif bill.left <= 0:
		book.erase("bill")
		event = "wind"
		origin = at
		feedback = ""
		age = 0
	else:
		return
	SaveManager.save_game()


func arrange(day: int) -> void:
	layout_day = day
	sites.clear()
	armed.clear()
	var daily := RandomNumberGenerator.new()
	daily.seed = life.state.site_seed + 7919*day
	for id: String in SITES:
		var points: Array = SITES[id]
		var at: Vector2 = points[daily.randi_range(0,points.size()-1)]
		# Fixed walkable anchors may belong to chunks that have not streamed in yet.
		if daily.randf() < .7:
			sites[id] = at


func _process(delta: float) -> void:
	var day: int = life._clock.get_day()
	if day < 2:
		return
	if not quiet():
		armed.clear()
		if life.humor.active.begins_with("R") and life.humor.road.pack.dog==null:
			life.humor.dismiss()
		rain = 0
		reset_run()
		tasting = 0
		offer = Vector2.INF
		party = false
		if pet != null:
			release_pet()
		if not is_visible_in_tree():
			event = ""
		queue_redraw()
		return
	elapsed += delta
	if layout_day != day:
		arrange(day)
	if book.get("cooldown",0) > 0:
		book.cooldown = maxf(0,book.cooldown-delta)
	if book.has("bill"):
		update_bill(delta)
	var pos := hero.global_position
	if event != "":
		age += delta
		if event == "R05" and (steps.is_empty() or steps.back().distance_to(pos)>10):
			steps.append(pos)
			if steps.size()>6:
				steps.pop_front()
		if age > 3.5:
			event = ""
	if pet != null:
		advance_pet(delta,pos)
	queue_redraw()
	if pet != null or book.get("cooldown",0)>0 or book.has("bill"):
		armed.clear()
		reset_run()
		rain = 0
		party = false
		offer = Vector2.INF
		tasting = 0
		return
	travel(delta,pos,hero.get_real_velocity().length())


func travel(delta: float, pos: Vector2, speed: float) -> void:
	var running := speed > 108
	for id: String in sites:
		var distance := pos.distance_to(sites[id])
		var cost: int = Rules.COSTS[id][0]
		if distance > 240 or not allowed(id,cost):
			armed.erase(id)
		elif distance > 32:
			armed[id] = true
		elif distance <= 12 and armed.has(id) and speed>1 and (running or id == "R05"):
			if apply(id,cost,sites[id]):
				return
	if check_pet(pos,running):
		return
	if street._weather.is_heavy_rain() and not street._weather.sheltered(pos) and speed > 1 and allowed("R03",8):
		rain += delta
		if rain >= 20 and apply("R03",8,pos):
			return
	elif not street._weather.is_heavy_rain() or street._weather.sheltered(pos):
		rain = 0
	if running:
		if sprint(pos,delta,speed):
			return
	else:
		reset_run()
	check_gifts(delta,pos,speed)


func reset_run() -> void:
	run = 0
	trail.clear()


func sprint(pos: Vector2, delta: float, speed: float) -> bool:
	run += delta*speed
	if trail.is_empty() or trail.back().distance_to(pos)>5:
		trail.append(pos)
		if trail.size()>9:
			trail.pop_front()
	if run < 620 or trail.size()<8:
		return false
	run = 0
	if rng.randf() >= .2 or pos.distance_to(trail.front())<28:
		return false
	return apply("R09",rng.randi_range(2,5)*1000,trail.front())


func check_gifts(delta: float, pos: Vector2, speed: float) -> void:
	party = pos.distance_to(YARD)<220 and not QuestManager.festival.party_done and QuestManager.festival.can_open() and allowed("R25",-5)
	if party:
		sites.erase("R11")
	if party and speed > 1 and pos.distance_to(YARD)<24:
		apply("R25",3 if rng.randf()<.3 and allowed("R25",3) else -5,pos)
		return
	offer = Vector2.INF
	var lan: Node2D = life.get_parent().get_node("NPC_CoLan")
	if lan.is_visible_in_tree() and lan.global_position.distance_to(pos)<130 and allowed("R19",-5):
		for offset in [Vector2(28,12),Vector2(-28,12),Vector2(0,34)]:
			var dish: Vector2 = lan.global_position + offset
			if life._area.courier_clear(dish):
				offer = dish
				break
	if pos.distance_to(offer)>13 or speed>1:
		tasting = 0
		return
	tasting += delta
	if tasting >= 1.2:
		var roll := rng.randf()
		apply("R19",-15 if roll<.6 else (-5 if roll<.9 or not allowed("R19",5) else 5),pos)


func check_pet(pos: Vector2, running: bool) -> bool:
	if not running:
		return false
	for animal in street._actors:
		if animal.mode not in [&"dog",&"buffalo"] or animal.sprite == null or street.play.dog == animal:
			continue
		var dog: bool = animal.mode == &"dog"
		if pos.distance_to(animal.position) > (58 if dog else 60) or (dog and animal.wait <= 0):
			continue
		if near_pet == animal.id:
			return false
		near_pet = animal.id
		if not life.humor.road.clear_segment(animal.position,pos) or not allowed("R01" if dog else "R07",8 if dog else 10):
			return false
		if dog:
			return rng.randf()<.5 and life.humor.road.pack.begin(animal,"R01")
		pet = animal
		path.assign([pet.position])
		warning = 1.4
		chase = 2.4
		street.play.fx.sound("knock",pet.position)
		return true
	near_pet = ""
	return false


func release_pet() -> void:
	pet.position = path[0]
	pet.wait = 1.6
	path.clear()
	pet = null
	warning = 0


func advance_pet(delta: float, pos: Vector2) -> void:
	if pet.sprite == null or not street._actors.has(pet):
		release_pet()
		return
	pet.animation_time += delta * 12
	pet.wait = 0
	if warning > 0:
		warning -= delta
		if pos.distance_to(pet.position)>68 or (warning<=0 and not apply("R07",10,pos)):
			release_pet()
		return
	chase -= delta
	var old: Vector2 = pet.position
	if chase > 0:
		var next := old.move_toward(pos,minf(delta*98,maxf(0,old.distance_to(pos)-23)))
		if next.distance_to(path.front())>144 or not life.humor.road.clear_segment(old,next):
			chase = 0
		elif old != next:
			pet.position = next
			if path.back().distance_to(next)>4:
				path.append(next)
	else:
		pet.position = old.move_toward(path.back(),delta*135)
		if pet.position == path.back():
			if path.size()==1:
				release_pet()
				return
			path.pop_back()
	if old.x != pet.position.x:
		pet.facing_left = old.x > pet.position.x


func _draw() -> void:
	if life != null and layout_day >= 2 and quiet():
		Art.paint(self)
