extends Node2D

const Walker = preload("res://scripts/ambient_pedestrian.gd")
const LINES = preload("res://scripts/ambient_dialogue.gd")
const EVENTS = preload("res://scripts/street_encounters.gd")
const ROUTES := "res://data/world/pedestrian_routes.json"
const TYPES := {
	"neighbors":[0,1,6,7,8], "stall":[17,18,19,20], "pupils":[9,10,11,12],
	"gate":[6,7], "yard":[9,10,11,12], "play":[13,14,15,16], "runner":[23,4],
	"relax":[0,1,2,22], "office":[3,4,5], "luggage":[21,22,5], "farmer":[8,19,7],
	"river":[0,22,6], "walk":[0,1,3,4,5,6,7,8,22]
}
const SCHOOL_HOURS := [[360,435],[525,555],[660,705],[780,810],[900,930],[990,1050]]
const MAX_WALKERS := 10

# Waypoints are cardinal neighbours exactly one tile apart.
class Lane:
	var role: String
	var region: String
	var path := PackedVector2Array()
	var court := PackedVector2Array()
	var crossings := PackedInt32Array()
	var people: Array[Walker] = []
	var bounds: Rect2
	var priority: float
	var start: int
	var progress: float
	var direction: int
	var speed: float
	var pause: float
	var elapsed: float
	var action: String
	var leaving: bool
	var blocked := 0.0

	func sample(offset: float) -> Vector2:
		var v := clampf(offset/32.0,0,path.size()-1)
		var i := floori(v)
		return path[i].lerp(path[mini(i+1,path.size()-1)],v-i)

	func on_road(offset: float) -> bool:
		return roundi(offset/32.0) in crossings

var routes: Array[Lane] = []
var active: Array[Lane] = []
var pool: Array[Walker] = []
var street: Node
var player: Node2D
var chatter := LINES.new()
var events := EVENTS.new()
var rng := RandomNumberGenerator.new()
var refresh := 0.0
var weekend := false
var minute := 0
var rain := 0.0


func setup(source: Node, world: RefCounted) -> void:
	street = source
	player = street._player
	name = "Pedestrians"
	y_sort_enabled = true
	if pool.is_empty():
		add_child(events)
		add_child(chatter)
		for i in MAX_WALKERS:
			var person := Walker.new()
			add_child(person)
			pool.append(person)
	clear()
	routes.clear()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROUTES))
	for region: String in data:
		if not world.has_region(region):
			continue
		for row: Dictionary in data[region]:
			var lane := Lane.new()
			lane.role = row.role
			lane.region = region
			for p: Array in row.points:
				lane.path.append(world.pixel_origin(region)+Vector2(p[0],p[1]))
			lane.crossings = PackedInt32Array(row.crossings)
			lane.bounds = Rect2(lane.path[0],Vector2.ONE)
			for point in lane.path:
				lane.bounds = lane.bounds.expand(point)
			routes.append(lane)


func clear() -> void:
	chatter.cancel()
	events.finish()
	for lane in active:
		_release(lane)
	active.clear()
	refresh = 0


func _release(lane: Lane) -> void:
	for person in lane.people:
		person.hide()
		person.serial += 1
	lane.people.clear()


func school_open() -> bool:
	if not weekend:
		for slot: Array in SCHOOL_HOURS:
			if minute >= slot[0] and minute < slot[1]:
				return true
	return false


func allowed(role: String) -> bool:
	match role:
		"yard": return school_open() and rain < 0.28
		"pupils","gate": return school_open()
		"play": return rain < 0.28 and minute >= 375 and minute < 1130 and (weekend or minute < 435 or minute in range(660,810) or minute >= 990)
		"relax","runner": return rain < 0.4 and minute >= 300 and minute < 1220
		"farmer": return minute >= 315 and minute < 1110
		"stall": return minute >= 350 and minute < 1170 and rain < 0.6
		"office","luggage": return minute >= 340 and minute < 1320
	return minute >= 310 and minute < 1300


func budget() -> int:
	var limit := 5
	if player.global_position.distance_to(Vector2(1416,454)) < 205:
		limit = 3
	elif minute < 360 or minute >= 1150:
		limit = 2
	elif school_open() or weekend or minute >= 990:
		limit = 8
	for visitor in street._visitors:
		if visitor.sprite != null and visitor.sprite.global_position.distance_to(player.global_position)<260:
			limit = maxi(2,limit-1)
	if QuestManager.story != null and QuestManager.story.did("start_festival") and not QuestManager.story.did("closing"):
		limit = mini(3,limit)
	var scale: float = [0.4,0.75,1.0][AudioManager.density]
	return ceili(limit*scale*(1.0-rain*0.68))


func _populate(view: Rect2) -> void:
	var remaining := budget()
	var choices: Array[Lane] = []
	for lane in active:
		if lane.leaving:
			continue
		if remaining < lane.people.size() or not allowed(lane.role) or not view.grow(58).has_point(lane.people[0].position):
			lane.leaving = true
		else:
			remaining -= lane.people.size()
	if remaining <= 0:
		return
	for lane in routes:
		if not lane.people.is_empty() or not view.grow(18).intersects(lane.bounds) or not allowed(lane.role):
			continue
		lane.priority = INF
		for i in lane.path.size():
			var p := lane.path[i]
			if not view.grow(14).has_point(p) or i in lane.crossings or not street._terrain.is_position_active(p):
				continue
			var dist := p.distance_to(player.global_position)
			if dist < 38 or _occupied(p):
				continue
			var score := dist+rng.randf_range(0,105)
			if score < lane.priority:
				lane.priority = score
				lane.start = i
		if lane.priority < INF:
			if lane.role in ["yard","play","pupils","stall"]:
				lane.priority -= 70.0
			choices.append(lane)
	choices.sort_custom(func(a: Lane,b: Lane) -> bool: return a.priority < b.priority)
	for lane in choices:
		if remaining <= 0:
			break
		if _occupied(lane.path[lane.start]):
			continue
		_start(lane,remaining)
		remaining -= lane.people.size()


func _occupied(p: Vector2) -> bool:
	if p.distance_squared_to(player.global_position)<26*26:
		return true
	for other in pool:
		if other.visible and p.distance_squared_to(other.position)<29*29:
			return true
	return false


func _starting_pair(lane: Lane) -> bool:
	for i in [lane.start+1,lane.start-1]:
		if i>=0 and i<lane.path.size() and i not in lane.crossings and not _occupied(lane.path[i]):
			lane.start = mini(lane.start,i)
			return true
	return false


func _prepare_court(lane: Lane) -> void:
	lane.court.clear()
	# Keep the two players on a straight, clear strip of the selected path.
	for a in lane.path.size():
		for b in range(lane.path.size()-1,a+1,-1):
			if absf(lane.path[a].x-lane.path[b].x)!=(b-a)*32:
				continue
			if _occupied(lane.path[a]) or _occupied(lane.path[b]):
				continue
			lane.court.append(lane.path[a])
			lane.court.append(lane.path[b])
			return


func _start(lane: Lane, remaining: int) -> void:
	var pair := lane.role in ["yard","play","gate","neighbors"] or (lane.role=="pupils" and rng.randf()<0.65)
	if lane.role in ["yard","play"]:
		_prepare_court(lane)
	pair = pair and remaining>=2 and 1 not in lane.crossings and lane.path.size()-2 not in lane.crossings and _starting_pair(lane)
	lane.action = ""
	lane.progress = lane.start*32
	lane.direction = 1 if rng.randf()<0.5 else -1
	lane.elapsed = 0
	lane.blocked = 0
	lane.pause = 0
	lane.leaving = false
	var looks: Array = TYPES[lane.role].duplicate()
	for i in mini(remaining,2 if pair else 1):
		for person in pool:
			if person.visible:
				continue
			person.look = looks.pop_at(rng.randi_range(0,looks.size()-1))
			if i == 1 and lane.role == "gate":
				person.look = rng.randi_range(9,12)
			person.variant = rng.randi_range(0,1)
			person.alternate_kit = lane.role=="yard"
			if lane.role in ["gate","pupils"]:
				person.variant = 0
			person.age = rng.randf_range(0,3)
			person.modulate.a = 0
			person.last_frame = -1
			person.position = lane.path[lane.start+i]
			person.facing = 0
			person.show()
			lane.people.append(person)
			break
	if lane.people.is_empty():
		return
	lane.speed = rng.randf_range(26,40)
	if lane.people[0].look in [0,1,17,18,19,20]:
		lane.speed *= 0.66
	if lane.role == "runner":
		lane.speed = rng.randf_range(49,65)
	if lane.role in ["play","yard"]:
		var games := ["racket","kick","football","tag","rope","soap"] if lane.people.size()==2 and lane.court.size()==2 else ["soap","rope","chase"]
		lane.action = games[rng.randi_range(0,games.size()-1)]
		if lane.action in ["racket","kick","football"]:
			for index in lane.people.size():
				lane.people[index].position = lane.court[index]
		lane.speed = 57
	elif lane.role == "relax":
		lane.action = "exercise" if minute < 480 or lane.people[0].look == 2 else "read"
	elif lane.role == "gate":
		lane.pause = 2
	lane.progress = minf(lane.progress,(lane.path.size()-lane.people.size())*32)
	active.append(lane)


func _wait_for_car(lane: Lane, offset: float) -> bool:
	if lane.crossings.is_empty() or lane.on_road(offset):
		return false
	var ahead := offset + lane.direction*18
	if not lane.on_road(ahead):
		return false
	for car in street._actors:
		if car.kind == &"vehicle" and car.position.distance_to(lane.sample(ahead)) < 54:
			return true
	return false


func _step(lane: Lane, delta: float) -> void:
	var limit := float((lane.path.size()-lane.people.size())*32)
	lane.elapsed += delta
	lane.pause -= delta
	var fixed := lane.action in ["racket","football","kick","exercise","read","soap","rope"]
	var prior := lane.progress
	var fleeing: bool = street.comedy!=null and street.comedy.pack.lane==lane and street.comedy.pack.phase in ["warn","run"] and street.comedy.pack.cat==null
	var pace := lane.speed
	if fleeing:
		pace = 139 if lane.role=="runner" else (96 if lane.role=="play" else 118)
	if not fixed and lane.pause <= 0 and not events.holds(lane):
		var next := clampf(prior + lane.direction*delta*pace,0,limit)
		var front := 32 if lane.direction>0 and lane.people.size()==2 else 0
		var p := lane.sample(prior+front)
		var to_hero := player.global_position-p
		if _wait_for_car(lane,prior+front) or (to_hero.length()<23 and to_hero.dot(lane.sample(next+front)-p)>0):
			lane.blocked += delta
			if lane.blocked > 1.2:
				lane.direction *= -1
				lane.blocked = 0
		else:
			lane.blocked = 0
			lane.progress = next
			if next == 0 or next == limit:
				lane.direction = 1 if next == 0 else -1
				lane.pause = .12 if fleeing else (.25 if lane.action=="tag" else rng.randf_range(.85,3.2))
	var sports := lane.action in ["racket","football","kick"]
	for i in lane.people.size():
		var person := lane.people[i]
		var offset := lane.progress+i*32
		var p := lane.court[i] if sports else lane.sample(offset)
		var motion := Vector2.ZERO if fixed else p-lane.sample(prior+i*32)
		if events.holds(lane) and events.kind in ["ball","hat","ice","shelter"]:
			motion = p.round()-person.position
		person.peer = Vector2.ZERO
		if lane.people.size()==2 and (sports or motion.is_zero_approx()):
			person.peer = (lane.court[1-i] if sports else lane.sample(lane.progress+(1-i)*32))-p
		person.crossing = lane.on_road(offset)
		var action := events.pose_for(lane,i)
		if action=="soap" and i==1:
			action = "hello"
		if fleeing and street.comedy.pack.phase=="warn" and street.comedy.pack.age<.2:
			person.facing = 1 if street.comedy.pack.lead.at.x<p.x else 2
			motion = Vector2.ZERO
		person.place(p,motion,delta,action,lane.elapsed,rain>0.25 or action=="shake")
		var alpha := 0.0 if lane.leaving else smoothstep(5,21,p.distance_to(player.global_position))
		person.modulate.a = move_toward(person.modulate.a,alpha,delta*2.6)


func advance(delta: float, now: int, rainfall: float) -> void:
	minute = now
	weekend = (street._clock.get_day()-1)%7 >= 5
	rain = rainfall
	var view := get_canvas_transform().affine_inverse()*get_viewport_rect()
	var controls: Node = player.interaction_manager
	if controls == null or controls.dialogue_open or controls.is_gameplay_input_locked() or street._clock._is_time_paused():
		chatter.cancel()
		return
	refresh -= delta
	if refresh <= 0:
		_populate(view)
		refresh = 0.4
	for i in range(active.size()-1,-1,-1):
		var lane := active[i]
		_step(lane,delta)
		if lane.leaving and lane.people[0].modulate.a <= 0:
			if events.lane == lane:
				events.finish()
			_release(lane)
			active.remove_at(i)
	events.advance(self,delta)
	chatter.advance(self,delta)


func traffic_factor(at: Vector2, direction: Vector2, clearance: float) -> float:
	var scale_factor := 1.0
	for person in pool:
		if person.visible and person.crossing:
			var relative := person.position-at
			if absf(relative.cross(direction)) < 19 and relative.dot(direction)>0:
				scale_factor = minf(scale_factor,smoothstep(clearance,clearance+35,relative.dot(direction)))
	if events.kind == "ball" and at.distance_to(events.object_at)<62:
		scale_factor *= 0.45
	return scale_factor
