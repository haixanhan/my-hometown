extends Node2D

const PROP = preload("res://scripts/street_prop.gd")
const MAP = preload("res://scripts/world_map_data.gd")
var fx := preload("res://scripts/street_play_fx.gd").new()
var street: Node
var area: Node
var hero: CharacterBody2D
var controls: Node
var toys: Array[PROP] = []
var near: Array[PROP] = []
var action: PROP
var elapsed := 0.0
var ending := 0.0
var swing_power := 0.0
var rider_alpha := 1.0
var dog_path := PackedVector2Array()
var refresh := 0.0
var gust := 18.0
var steps := 0.0
var left := 1
var soaked := 0.0
var puddle := Vector2.INF
var drip := 0.0
var birds := 0.0
var dog: RefCounted
var dog_time := 0.0
var dog_goal := Vector2.ZERO
var chasing_ball := false
var dog_rest := 0.0
var skips := 0
var stone_at := Vector2.ZERO
var bounce := 0.0
var rng := RandomNumberGenerator.new()
var recent := {}
var reactions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/street_reactions.json"))
var previous := {}
var day := 0
var pose_time := 0.0


func setup(source: Node, world: RefCounted) -> void:
	street = source
	hero = street._player
	area = hero.area_manager
	controls = hero.interaction_manager
	y_sort_enabled = true
	if not fx.is_inside_tree():
		add_child(fx)
	clear()
	for toy in toys:
		toy.queue_free()
	toys.clear()
	street._weather.shelters.clear()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/street_play.json"))
	for region: String in data:
		if not world.has_region(region):
			continue
		for row: Array in data[region]:
			var p := PROP.new()
			p.setup(row[0],world.pixel_origin(region)+Vector2(row[1],row[2])*32+Vector2(16,16))
			add_child(p)
			toys.append(p)
			p.hide()
			if p.kind=="awning":
				street._weather.shelters.append(Rect2(p.home-Vector2(32,46),Vector2(64,57)))


func clear() -> void:
	stop()
	for p in near:
		if p.registered:
			controls.unregister_npc(p)
			p.registered = false
		p.hide()
	near.clear()
	fx.bits.clear()
	fx.remain = 0
	skips = 0
	if dog!=null and not dog_path.is_empty():
		dog.position = dog_path[0]
	dog_path.clear()
	dog = null
	dog_time = 0
	puddle = Vector2.INF
	refresh = 0
	for voice in fx.voices:
		voice.stop()


func stop() -> void:
	if action!=null and action.sitting:
		action.sitting = false
		action.spin = 0
		action.lift = 0
		action.queue_redraw()
		hero.animated_sprite.self_modulate.a = rider_alpha
	if hero!=null:
		hero.playing_outside = false
	action = null
	fx.meter = -1
	fx.pose = ""
	elapsed = 0


func blocked() -> bool:
	return not is_visible_in_tree() or controls==null or controls.dialogue_open or controls.is_gameplay_input_locked() or street._clock._is_time_paused()


func _input(event: InputEvent) -> void:
	if action==null or blocked():
		return
	if event.is_action_pressed("ui_cancel"):
		stop()
	elif action.sitting and event.is_action_pressed("interact"):
		stop()
	elif action.sitting and (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")):
		var sign_input := 1 if event.is_action_pressed("ui_right") else -1
		if sign_input*cos(elapsed*3)>0:
			swing_power = minf(13,swing_power+3)
	elif event.is_action_released("interact") and action.kind in ["ball","stone"]:
		release()
	else:
		return
	get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if blocked() or action!=null or not event.is_action_pressed("interact"):
		return
	var target := controls.get_prompt_target() as PROP
	if target!=null:
		use(target)
		get_viewport().set_input_as_handled()


func use(p: PROP) -> void:
	var facing: Vector2 = MAP.facing_direction(hero.last_facing)
	fx.face = facing
	if p.kind in ["bike","door","mimosa"]:
		if p.rest>0.8 and p.kind!="bike":
			return
		if p.kind=="mimosa":
			fold(p)
		else:
			tap(p)
		fx.pose = p.kind
		pose_time = 0.28
		return
	action = p
	elapsed = 0
	hero.playing_outside = true
	fx.pose = p.kind
	if p.kind=="swing":
		p.sitting = true
		fx.pose = ""
		swing_power = 5
		rider_alpha = hero.animated_sprite.self_modulate.a
		hero.animated_sprite.self_modulate.a = 0
		fx.sound("rope",p.position)
	elif p.kind=="boat":
		ending = 1.5
	else:
		fx.meter = 0


func release() -> void:
	var p := action
	var power := clampf(elapsed,0,1)
	stop()
	if p.kind=="ball":
		kick(p,fx.face,100+power*160)
	else:
		skips = clampi(8-roundi(absf(power-0.76)*15),1,8)
		stone_at = water_start(p)
		bounce = 0
		var life: Node = hero.life_rpg
		life.state.skip_record = maxi(life.state.skip_record,skips)
		fx.result = "%d lần · Kỷ lục %d" % [skips,life.state.skip_record]
		fx.remain = 2.2
	fx.pose = p.kind
	pose_time = 0.27


func water_start(p: PROP) -> Vector2:
	var grid: Rect2i = area._world.cell_bounds
	var cell := Vector2i((p.home/32).floor())
	for x in range(cell.x+1,grid.end.x):
		if area._map_data.terrain[(cell.y-grid.position.y)*grid.size.x+x-grid.position.x]==6:
			return Vector2(x*32+16,p.home.y)
	return p.home


func perform(delta: float) -> void:
	if action.position.distance_to(hero.position)>45:
		stop()
		return
	elapsed += delta
	if action.sitting:
		var old := action.spin
		swing_power = maxf(0,swing_power-delta*0.7)
		action.spin = roundf(sin(elapsed*3)*swing_power)
		action.lift = roundf(action.spin*action.spin/35)
		if old*action.spin<=0 and old!=0:
			fx.sound("rope",action.position)
		var frames: SpriteFrames = hero.animated_sprite.sprite_frames
		action.rider = frames.get_frame_texture(&"idle_down",int(elapsed*3)%frames.get_frame_count(&"idle_down"))
		action.queue_redraw()
	elif action.kind=="boat":
		if elapsed>=ending:
			var origin := water_start(action)
			fx.add("boat",origin,Vector2(10,-3),9,Color("fff3cf"))
			hero.life_rpg.state.rest_book.boat = true
			if hero.life_rpg.past != null:
				hero.life_rpg.past.observe(7)
			fx.burst("water",origin,0.5)
			if rng.randf()<0.25:
				fx.add("boat",origin+Vector2(12,-13),Vector2(9,-2),8,Color("ffcf91"))
			stop()
	else:
		fx.meter = minf(1,elapsed)
		if elapsed>=1.1:
			release()


func tap(p: PROP) -> void:
	if p.rest>1.46:
		return
	p.taps = p.taps+1 if p.rest>0 else 1
	p.rest = 1.7
	p.queue_redraw()
	if p.kind=="bike":
		fx.sound("bell",p.position)
		if p.taps>=3:
			react(p,"bike")
		wake(p.position)
	else:
		if hero.life_rpg.past != null and hero.life_rpg.past.world.door(p.position):
			return
		fx.sound("knock",p.position)
		var minute: int = street._clock.get_minutes()
		var answer := "night" if minute<360 or minute>=1100 else ("morning" if minute<690 else ("noon" if minute<810 else "day"))
		if rng.randf()<0.22:
			fx.sound("dog",p.position)
		else:
			say(p,answer)


func say(actor: Node2D, topic: String) -> void:
	var chat: Node = street._crowd.chatter
	if not AudioManager.chatter or chat.visible or recent.get(actor.get_instance_id(),0)>fx.clock:
		return
	var choices: Array = reactions[topic]
	var index := rng.randi_range(0,choices.size()-1)
	if previous.get(topic,-1)==index:
		index = (index+1)%choices.size()
	var line: String = choices[index]
	if chat.react(street._crowd,actor,line):
		previous[topic] = index
		recent[actor.get_instance_id()] = fx.clock+30


func react(p: Node2D,line: String) -> void:
	for npc: Node2D in get_tree().get_nodes_in_group("area_npc"):
		if npc.is_visible_in_tree() and npc.position.distance_to(p.position)<135:
			say(npc,line)
			return
	for person in street._crowd.pool:
		if person.visible and person.position.distance_to(p.position)<145:
			say(person,line)
			return


func fold(p: PROP) -> void:
	if p.rest<=0:
		p.rest = 10
		p.queue_redraw()
		for other in near:
			if other.kind=="mimosa" and other.position.distance_to(p.position)<86:
				other.rest = 10


func kick(p: PROP,direction: Vector2,speed: float) -> void:
	p.motion = direction.normalized()*speed
	p.rise = speed*0.38
	p.rest = 0.4
	fx.sound(p.kind,p.position)
	if p.kind=="ball":
		wake(p.position)
		chasing_ball = true
		dog_goal = p.position


func wake(point: Vector2) -> void:
	for actor in street._actors:
		if street.comedy!=null and street.comedy.holds(actor):
			continue
		if actor.mode==&"dog" and dog_rest<=0 and dog_path.is_empty() and point.distance_to(actor.position)<135:
			dog = actor
			dog_path.append(actor.position)
			chasing_ball = false
			dog_time = rng.randf_range(4,8)
			dog_rest = 20
			dog_goal = point
			break


func follow(actor: RefCounted,delta: float) -> bool:
	if actor!=dog:
		return false
	if dog_time<=0:
		if dog_path.is_empty():
			dog = null
			return false
		actor.position = actor.position.move_toward(dog_path[-1],delta*87)
		if actor.position==dog_path[-1]:
			dog_path.remove_at(dog_path.size()-1)
		actor.animation_time += delta*8
		return true
	var goal: Vector2 = dog_goal if dog_time>3 and chasing_ball else hero.position
	var diff := goal-Vector2(actor.position)
	if diff.length()>23:
		var next: Vector2 = actor.position.move_toward(goal,delta*92)
		if area.courier_clear(next):
			actor.position = next
			if dog_path[-1].distance_to(next)>6:
				dog_path.append(next)
			actor.facing_left = diff.x<0
	actor.animation_time += delta*9
	return true


func roll(p: PROP,delta: float) -> void:
	var ball := p.kind=="ball"
	if p.rest<=0 and hero.velocity.length()>1 and hero.position.distance_to(p.position)<17 and hero.velocity.dot(p.position-hero.position)>0:
		kick(p,hero.velocity,185 if hero.velocity.length()>105 else 105)
	if p.motion==Vector2.ZERO and p.lift==0:
		return
	for axis in 2:
		var next := p.position
		next[axis] += p.motion[axis]*delta
		if area.courier_clear(next) and not area.courier_road(next) and next.distance_to(p.home)<240:
			p.position = next
		else:
			p.motion[axis] *= -0.56
	p.spin += delta*p.motion.length()/6
	p.motion = p.motion.move_toward(Vector2.ZERO,delta*(105 if ball else 130))
	p.rise -= delta*315
	p.lift += p.rise*delta
	if p.lift<0:
		p.lift = 0
		p.rise = -p.rise*0.5 if p.rise < -25 else 0.0
	p.queue_redraw()
	if dog_time>3 and ball and chasing_ball:
		dog_goal = p.position
	var water := water_at(p.position)!=Vector2.INF
	if water and not p.wet:
		fx.burst("water",p.position,0.8)
	p.wet = water
	for other in near:
		if other.position.distance_to(p.position)>16:
			continue
		if other.kind=="bike" and other.rest<=0:
			tap(other)
			p.motion *= -0.45
		if other.kind=="bin" and not ball:
			p.rest = 35
			p.motion = Vector2.ZERO
			p.lift = 0
			fx.sound("can",p.position,1.6)
			react(p,"bin")
			return
	if ball and p.rest<=0:
		for kid in street._crowd.pool:
			if kid.visible and kid.look in range(9,17) and kid.position.distance_to(p.position)<42:
				kick(p,p.position.direction_to(hero.position),165)
				kid.gait += 2
				kid.facing = 2 if hero.position.x>kid.position.x else 1
				p.rest = 1.2
				say(kid,"ball")
				break


func water_at(point: Vector2) -> Vector2:
	if street._weather.paving_wetness()>0.05:
		for anchor: Vector2 in street._weather._puddle_anchors:
			if absf(anchor.x-point.x)<16 and absf(anchor.y-point.y)<8:
				return anchor
	return Vector2.INF


func surfaces(delta: float,rain: float) -> void:
	var feet := hero.position+Vector2(0,7)
	var speed := hero.velocity.length()
	var running := speed>105
	var water := water_at(feet)
	soaked -= delta
	if water!=Vector2.INF:
		soaked = 5
		if puddle!=water:
			fx.burst("water",feet,1.35 if running else 0.65)
			if running and rng.randf()<0.2:
				react(hero,"water")
	puddle = water
	steps += delta*speed
	if steps>13:
		steps = 0
		left *= -1
		var region: String = area.region_at_world_position(feet)
		var cell: Vector2i = Vector2i((feet/32).floor())-area._world.cell_bounds.position
		var surface: int = area._map_data.terrain[cell.y*area._world.cell_bounds.size.x+cell.x] if Rect2i(Vector2i.ZERO,area._world.cell_bounds.size).has_point(cell) else 0
		if soaked>0 or (surface==1 and region in ["bo_song","canh_dong","ngoai_o"]):
			var v := hero.velocity.normalized()
			var tint := Color("26435077") if soaked>0 else (Color("a4835e99") if region=="bo_song" else Color("54332088"))
			fx.add("foot",feet+v.orthogonal()*left*3,v*0.001,4,tint)
	drip -= delta
	if rain>0.1 and drip<=0 and street._weather.sheltered(feet):
		fx.sound("rain",feet)
		drip = 0.26
		if speed<1 and action==null:
			fx.pose = "rain"
			pose_time = 0.3
	if running and dog_time<=0 and dog_rest<=0:
		wake(feet)
	if running and birds<=0 and rain<0.65 and street._clock.get_minutes() in range(360,1140):
		for bird in street._actors:
			if bird.kind==&"bird" and bird.wait>0 and bird.position.distance_to(feet)<65:
				bird.wait = 0
				birds = 12
				fx.sound("wings",bird.position)
		if birds>0:
			return
		for spot: Vector2 in street._bird_spots:
			if spot.distance_to(feet)<64:
				fly(spot)
				break


func fly(p: Vector2) -> void:
	birds = 20
	fx.sound("wings",p)
	for i in 3:
		var start := p+Vector2(i*11,0)
		var route: Array[Vector2] = [start,start+Vector2(35,-42),start+Vector2(360,-105)]
		var bird: RefCounted = street._spawn(&"bird",route,0,80+i*7)
		bird.wait = i*0.15


func advance(delta: float,rain: float) -> void:
	if blocked():
		stop()
		return
	var now: int = street._clock.get_day()
	refresh -= delta
	if refresh<=0 or day!=now:
		refresh = 0.22
		var view := (get_canvas_transform().affine_inverse()*get_viewport_rect()).grow(70)
		near.clear()
		for p in toys:
			if day!=now:
				p.position = p.home
				p.motion = Vector2.ZERO
				p.rest = 0
				p.lift = 0
			p.visible = view.has_point(p.position)
			if p.visible:
				near.append(p)
			elif p.registered:
				controls.unregister_npc(p)
				p.registered = false
		day = now
	fx.at = hero.position
	pose_time -= delta
	if action!=null:
		perform(delta)
	elif pose_time<=0:
		fx.pose = ""
	if skips>0:
		bounce -= delta
		if bounce<=0:
			fx.add("ring",stone_at,Vector2.ZERO,0.5,Color("d0f4ff"))
			fx.sound("water",stone_at,1.3)
			skips -= 1
			bounce = 0.23
			if skips>0:
				fx.add("stone",stone_at,Vector2(58,0),bounce,Color("4b4141"))
				stone_at.x += 58*bounce
	dog_time -= delta
	dog_rest -= delta
	birds -= delta
	gust -= delta
	surfaces(delta,rain)
	for p in near:
		update_toy(p,delta,rain)
	fx.advance(delta)


func update_toy(p: PROP,delta: float,rain: float) -> void:
	if p.rest>0:
		var hidden_can := p.kind=="can" and p.rest>2
		p.rest = maxf(0,p.rest-delta)
		if hidden_can and p.rest<=2:
			p.position = p.home
			p.rest = 0
		p.queue_redraw()
	var dist := hero.position.distance_to(p.position)
	if p.LABEL.has(p.kind):
		var facing: Vector2 = MAP.facing_direction(hero.last_facing)
		var active := dist<=31 and (dist<13 or facing.dot(hero.position.direction_to(p.position))>0.2 or p.sitting)
		if active!=p.registered:
			p.registered = active
			if active:
				controls.register_npc(p)
			else:
				controls.unregister_npc(p)
	match p.kind:
		"can","ball": roll(p,delta)
		"awning":
			if rain>0.1 or p.wet:
				p.phase += delta
				p.wet = rain>0.1
				p.queue_redraw()
		"leaves","flowers","mimosa":
			if dist<18 and not p.contact and p.rest<=0:
				if p.kind=="mimosa":
					fold(p)
				elif p.kind=="flowers":
					p.rest = 0.55
					fx.burst("water" if rain>0.25 else "leaves",p.position,0.5)
				else:
					scatter(p,hero.velocity.length()>105)
			p.contact = dist<18
			if gust<=0 and dist<205 and p.kind=="leaves" and p.rest<=0:
				gust = rng.randf_range(35,65)
				scatter(p,true)
				var drift := Vector2(45,-4)
				for walker in street._crowd.active:
					var to_person: Vector2 = walker.people[0].position-p.position
					if not walker.leaving and not walker.people[0].crossing and to_person.length()>55 and to_person.length()<175:
						drift = (to_person-Vector2(4,9))/4.0
						walker.pause = 4.3
						break
				fx.add("paper",p.position,drift,4,Color("ffe8c0"))


func scatter(p: PROP,strong: bool) -> void:
	p.rest = rng.randf_range(30,60)
	fx.burst("leaves",p.position,1.35 if strong else 0.65)
	if strong and birds<=0 and street._clock.get_minutes() in range(360,1140) and street._weather.rain_intensity()<0.65:
		fly(p.position)
		wake(p.position)
	if rng.randf()<0.5:
		react(p,"leaves")
