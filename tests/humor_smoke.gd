extends "res://tests/pho_smoke.gd"

var jokes: Node
var street: Node
var room: Node


func snapshot(code: String) -> void:
	print(code," active=",jokes.active," mode=",jokes.road.mode)
	_check(jokes.active==code,"Expected "+code)
	_check(not life._interaction.is_gameplay_input_locked(),"No dialogue "+code)
	_check(not jokes.ready_for(code),"No repeat while visible")
	await _shot(code)
	_check(jokes._rows.size()<=2,"Compact "+code)


func reset_window() -> void:
	jokes.dismiss()
	jokes.cooldown = 0
	street._crowd.chatter.cancel()
	street._crowd.chatter.delay = 999


func _test() -> void:
	jokes = life.humor
	jokes.rng.seed = 613
	street = jokes.street
	room = jokes.room
	var audio: Node = root.get_node("AudioManager")
	audio.chatter = true
	_game.world_clock.set_process(false)
	_game.world_clock.restore_minutes(480)
	_game.world_clock.restore_day(2)
	_area._street_weather._rain = 0
	_area._street_weather._rain_goal = 0
	reset_window()
	var hero: Node = _game.player
	var p7: Dictionary = _state.p7.capture()
	var old: Dictionary = life.state.capture(2)
	old.erase("humor")
	_check(life.state.valid_save(old),"Legacy life data")
	_check(await _area.teleport_player(life.pho.counter()+Vector2(-8,59)),"counter")
	await _wait(.55)
	await snapshot("H14")
	reset_window()
	_check(not jokes.ready_for("H14"),"H14 only once")
	room.scenes.delay = 1000
	for code in ["H13","H15","H16","H17"]:
		audio.large_text = code in ["H15","H17"]
		reset_window()
		room.clear_tables()
		jokes.visit_used = false
		life.state.humor.erase("H13")
		life.state.humor.erase("H15")
		life.state.humor.erase("H16")
		life.state.humor.erase("H17")
		if code in ["H13","H17"]:
			life.state.humor["H13" if code=="H17" else "H17"] = 2
		room.target = 2
		for i in 2:
			var diner = room._idle.pop_back()
			diner.arrive(i if code=="H15" else i*3,i,.89 if code=="H15" else (.04 if code=="H16" else .4),room.rng)
			if i==0 and code!="H15":
				diner.change("order")
			room.guests.append(diner)
		_check(room.scenes.try_joke(room),"Start "+code)
		await _wait(1.1 if code!="H17" else 1.6)
		await snapshot(code)
		_check(jokes.visit_used and jokes.cooldown>80,"Visit and cooldown")
		room.scenes.tick(6,room)
		_check(room.scenes.actors.is_empty(),"Release diners")
	reset_window()
	var ba: Node = _game.get_node("NPC_BaSau")
	var at: Vector2 = _area.nearest_walkable_position(hero,ba.global_position+Vector2(46,10),"neighborhood")
	_check(await _area.teleport_player(at),"near Ba Sau")
	_quests._states["buy_fish_sauce"].status = 3
	life.state.humor.sauce = 2
	await _wait(.4)
	_check(jokes.active=="","No H11 on reward day")
	life.state.humor.sauce = 1
	# New-save story greeting has priority over the one-shot line.
	for i in 50:
		if jokes.active=="H11":
			break
		await _wait(.1)
	await snapshot("H11")
	reset_window()
	_check(not jokes.ready_for("H11"),"H11 only once")
	_check(_state.p7.capture()==p7,"P7 untouched")
	var saved: Dictionary = life.state.capture(2)
	_check(life.state.valid_save(saved),"New life data")
	var copy = load("res://scripts/life_state.gd").new()
	copy.restore(JSON.parse_string(JSON.stringify(saved)))
	_check(copy.humor.has("H11") and copy.humor.has("H14"),"Remember once-only lines")
	saved.humor.H11 = 3
	_check(not life.state.valid_save(saved),"Reject future dates")
	audio.large_text = false
	jokes.road.set_process(false)
	_check(await _area.teleport_player(Vector2(320,304)),"town")
	await _wait(.45)
	var bike: Node = life.delivery
	bike.set_process(false)
	bike.global_position = Vector2(264,212)
	bike.show()
	life.state.delivery_day = 2
	life.state.order = {"remaining":4,"shop":"nam"}
	for i in 30:
		if jokes.active!="":
			break
		life.state.humor.erase("H18")
		jokes.try_delivery(bike,hero.global_position)
	await snapshot("H18")
	bike.hide()
	life.state.order = {}
	reset_window()
	var dog = null
	for pet in street._actors:
		if pet.id=="neighborhood/pets/0":
			dog = pet
	dog.position = jokes.road.PORCH
	dog.wait = 3
	var route: Array[Vector2] = [Vector2(10,275),Vector2(345,275)]
	var scooter = street._spawn(&"vehicle",route,6,76,&"scooter")
	scooter.position.x = 64
	street._draw_actor(scooter)
	jokes.road.try_dog()
	jokes.road.set_process(true)
	await _wait(1.25)
	await snapshot("H20")
	for i in 720:
		if jokes.road.pack.dog==null:
			break
		await process_frame
	_check(jokes.road.pack.dog==null and dog.position.distance_to(jokes.road.PORCH)<2,"Dog returned")
	reset_window()
	jokes.road.set_process(false)
	_check(await _area.teleport_player(Vector2(450,-350)),"rural")
	await _wait(.65)
	jokes.road.try_flock()
	_check(jokes.road.mode=="H23","Valid crossing route")
	jokes.road.set_process(true)
	await _wait(5.9)
	await snapshot("H23")
	await _wait(3.6)
	_check(not street._flocks.crossing and jokes.road.mode=="","Scooter released")
	audio.chatter = false
	reset_window()
	life.state.humor.clear()
	_check(not jokes.say("H13",hero),"Muted")
	_check(jokes.active=="","Muted means no caption")
	audio.chatter = true
	_check(jokes.say("H11",hero),"Single caption")
	_check(not jokes.say("H14",hero),"Never overlap")
	audio.chatter = false
	await process_frame
	await process_frame
	_check(jokes.active=="","Settings interrupt")
	audio.chatter = true
	_check(not jokes.say("H11",hero),"No reappearance after interrupt")
	print("Humor failures: ",_failures)
