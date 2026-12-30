extends "res://tests/pho_smoke.gd"

var crowd: Node
var street: Node
var audio: Node


func _menu() -> void:
	await super._menu()
	current_scene.settings_button.pressed.emit()
	await _wait(0.18)
	var panel: Control = current_scene.settings_panel
	_check(root.get_visible_rect().encloses(panel.get_global_rect()), "Menu settings fit at 640×360")
	await _shot("menu")
	current_scene.settings_back_button.pressed.emit()


func _visit(point: Vector2, minute: int, day: int) -> void:
	_game.world_clock.restore_day(day)
	_game.world_clock.restore_minutes(minute)
	_area._street_weather._rain = 0
	_area._street_weather._rain_goal = 0
	_check(await _area.teleport_player(point), "Destination "+str(point))
	crowd.clear()
	crowd.rng.seed = 1234
	crowd.events.countdown = 30
	crowd.chatter.delay = 30
	await _wait(1.2)


func _preview() -> void:
	var camera: Camera2D = _game.player.get_node("Camera2D")
	var hud: CanvasLayer = _game.get_node("UI")
	hud.hide()
	camera.zoom = Vector2(2,2)
	camera.offset = Vector2(0,-18)
	for i in 84:
		for frame in 5:
			await process_frame
		await RenderingServer.frame_post_draw
		_check(root.get_texture().get_image().save_png(folder.path_join("clip_%03d.png"%i))==OK,"Frame")
	camera.zoom = Vector2.ONE
	camera.offset = Vector2.ZERO
	hud.show()


func _encounters() -> void:
	var event: Node = crowd.events
	var state: Dictionary = _quests.story.current().duplicate(true)
	var energy: int = life.state.energy
	var pair: RefCounted
	for lane in crowd.active:
		if lane.role=="yard" and lane.people.size()==2:
			pair = lane
			break
	if pair == null:
		_check(false,"Missing event actors")
		return
	pair.action = "tag"
	for kind: String in ["dog","ball","meet","ice","birds","hat","photo","shake","shelter"]:
		crowd.rain = 0.48 if kind=="shelter" else 0.0
		event.begin(kind,pair)
		for i in 31:
			crowd._step(pair,0.1)
			event.advance(crowd,0.1)
		_check(event.kind==kind,"One event at a time "+kind)
		_check(pair.progress>=0 and pair.progress<=(pair.path.size()-2)*32,"Stay on path")
		if kind=="ice":
			_check(event.bell.bus==&"SFX","Cart sound bus")
			await _shot("ice")
		event.advance(crowd,3.2)
		_check(event.lane==null and event.kind.is_empty(),"Event ended")
	crowd.rain = 0
	var wildlife: Node = street._wildlife
	wildlife._burst_wait = 0
	var point: Vector2 = wildlife._animals[0].point if not wildlife._animals.is_empty() else _game.player.position
	_check(wildlife.flutter(point) and not wildlife.flutter(point),"Butterfly group cooldown")
	_check(_quests.story.current()==state and life.state.energy==energy,"Events leave story and energy unchanged")


func _lines() -> void:
	var lines: Node = crowd.chatter
	var total := 0
	for key: String in lines.bank:
		for entry: String in lines.bank[key]:
			total += 1
			var turns := entry.split("~")
			_check(turns.size() in range(1,4) and (turns.size()==1 or key=="neighbors"),"Pair lines")
			for turn in turns:
				_check(not turn.strip_edges().is_empty(),"Empty line "+key)
	_check(total==200,"Ambient dialogue catalog")
	var subjects := 0
	for lane in crowd.active:
		if lane.role!="yard" or lane.people.size()!=2:
			continue
		lines.lane = lane
		lines.exchange = lines.bank.neighbors[0].split("~")
		lines.turn = 0
		if lines._begin(crowd,lane.people[0]):
			lines.advance(crowd,4)
			if lines.visible and lines.speaker==lane.people[1]:
				lines.advance(crowd,4)
				_check(lines.turn==2 and lines.speaker==lane.people[0],"Third line returns to first actor")
				subjects += 1
		lines.cancel()
	_check(subjects>0,"Alternating voices")


func _test() -> void:
	street = _area._street_life
	crowd = street._crowd
	audio = root.get_node("AudioManager")
	var regions := {}
	var points := 0
	for lane in crowd.routes:
		_check(crowd.TYPES.has(lane.role),"Role "+lane.role)
		_check(not lane.on_road(0) and not lane.on_road((lane.path.size()-1)*32),"Sidewalk endpoints")
		for i in lane.path.size():
			var p: Vector2 = lane.path[i]
			_check(_area.courier_clear(p),"Blocked "+lane.region+" "+str(p))
			if i>0:
				_check(lane.path[i-1].distance_to(p)==32 and _area.courier_clear(p.lerp(lane.path[i-1],0.5)),"Segment "+str(p))
			points += 1
		regions[lane.region] = lane.path[lane.path.size()/2]
	_check(regions.size()==9,"All regions")
	print("Routes ",crowd.routes.size()," points ",points)
	await _visit(Vector2(-192,784),530,1)
	var games := 0
	for lane in crowd.active:
		if lane.role=="yard" and lane.people.size()==2:
			lane.action = "racket" if games==0 else "football"
			games += 1
	_check(games==2 and crowd.school_open(),"Two school games")
	await _shot("school")
	if OS.get_cmdline_user_args().has("--roll") and DisplayServer.get_name()!="headless":
		await _preview()
	crowd.chatter.delay = 0
	await _wait(0.48)
	_check(crowd.chatter.visible and crowd.chatter.box.size.x<=135,"Small bubble")
	await _shot("talk")
	await _key(KEY_ESCAPE)
	_check(not crowd.chatter.visible and _game.interaction_manager.is_gameplay_input_locked(),"No dialogue behind settings")
	await _shot("settings")
	await _key(KEY_ESCAPE)
	_lines()
	await _encounters()
	await _visit(Vector2(-192,784),600,2)
	_check(not crowd.school_open() and not crowd.allowed("yard"), "Quiet in class")
	await _visit(Vector2(-192,784),530,7)
	_check(not crowd.school_open(),"No lessons on Sunday")
	await _visit(Vector2(-560,1488),956,7)
	_check(crowd.allowed("play"),"Weekend games")
	for lane in crowd.active:
		if lane.action in ["racket","kick","football"]:
			for person in lane.people:
				_check(person.position.distance_to(_game.player.position)>=26,"Keep court clear")
	await _shot("park")
	var before: int = street.status_counts().walkers
	audio.set_environment_option(0,0)
	audio.set_environment_option(0,1)
	var config := ConfigFile.new()
	_check(config.load("user://settings.cfg")==OK and config.get_value("environment","density")==0 and not config.get_value("environment","chatter"),"Persistent options")
	await _wait(1.1)
	_check(street.status_counts().walkers<=crowd.budget() and crowd.budget()<before,"Reduce crowd")
	crowd.chatter.delay = 0
	await _wait(0.2)
	_check(not crowd.chatter.visible,"Muted")
	audio.set_environment_option(2,0)
	audio.set_environment_option(1,1)
	_area._street_weather._rain = 0.9
	_area._street_weather._rain_goal = 0.9
	await _wait(1.25)
	_check(not crowd.allowed("play"),"No games in rain")
	await _shot("rain")
	for region: String in regions:
		await _visit(regions[region],422,3)
		var wildlife: Node = street._wildlife
		wildlife._rng.seed = 862
		for i in 40:
			wildlife.advance(0.1,430,0,_game.player.global_position)
		print("probe ",region," ",street.status_counts())
		_check(not wildlife._animals.is_empty(),"Daytime insects "+region)
		_check(street.status_counts().walkers in range(1,11),"Outdoor walkers "+region)
		if region=="neighborhood":
			await _shot("street")
			crowd.chatter.delay = 0
			await _wait(0.65)
			await _shot("neighbor")
			await _key(KEY_F3)
			await _shot("debug")
			await _key(KEY_F3)
		for actor in crowd.pool:
			_check(not actor.is_in_group("npc") and not actor.is_in_group("quest_interactable"),"No quest registration")
	_game.world_clock.restore_minutes(1340)
	await _wait(1.3)
	_check(street.status_counts().walkers==0,"Go home")
	print("Ambient failures: ",_failures)
