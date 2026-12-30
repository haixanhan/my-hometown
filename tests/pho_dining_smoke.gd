extends "res://tests/pho_smoke.gd"

const CUSTOMER = preload("res://scripts/pho_customer.gd")


func _preview(room: Node2D) -> void:
	# A 2x camera close-up of the actual game, 12 fps with --fixed-fps 60.
	var camera: Camera2D = _game.player.get_node("Camera2D")
	var hud: CanvasLayer = _game.get_node("UI")
	hud.hide()
	camera.zoom = Vector2(2,2)
	camera.offset = Vector2(0,-40)
	var first: int = _game.world_clock.get_day()
	room.scenes.begin(3,room.guests,life.state.pho,first)
	room.guests[2].change("order")
	for i in 84:
		for frame in 5:
			await process_frame
		await RenderingServer.frame_post_draw
		_check(root.get_texture().get_image().save_png(folder.path_join("clip_%03d.png"%i)) == OK,"frame")
	camera.zoom = Vector2.ONE
	camera.offset = Vector2.ZERO
	hud.show()
	room.scenes.stop()
	life.state.pho.scenes = 0


func _test() -> void:
	var room: Node2D = life.pho.room
	var counter: Vector2 = life.pho.counter()
	room.rng.seed = 26
	_game.world_clock.restore_minutes(432)
	_check(await _area.teleport_player(counter+Vector2(-8,72)), "Centre aisle")
	_game.player.set_facing("up")
	await _wait(.5)
	_check(room.running and room.guests.size() in range(5,9), "Breakfast rush")
	for table: Vector2 in CUSTOMER.TABLES:
		_check(not _area.courier_clear(room.global_position+table), "Block tabletop")
	for dy in range(15,167,4):
		for dx in [-20,0,20]:
			_check(_area.courier_clear(room.global_position+Vector2(dx,dy)), "Clear path for customers")
	_check(room.sound.loops.size()==3 and room.sound.loops[0].bus == &"SFX", "Kitchen ambience")
	await _shot("breakfast")
	# Run a full turnover without skips, every visual event has two adjacent diners.
	var states := {}
	var seen := {}
	for frame in 1250:
		room._process(.1)
		var taken := {}
		_check(room.guests.size() <= 8,"Bounded pool")
		for g in room.guests:
			states[g.phase] = true
			if g.phase == "eat":
				seen[g.motion] = true
			_check(not taken.has(g.seat) and g.seat/3 != 2, "Unique chair and free player table")
			taken[g.seat] = true
	for state: String in ["arrive","sit","order","eat","rise","pay","money","leave"]:
		_check(states.has(state), "Customer cycle "+state)
	for act: String in ["mix","lift","slurp","tea","soup","wipe","meat","blow","quay"]:
		_check(seen.has(act),"Motion "+act)
	print("Dining states ",states.keys()," actions ",seen.keys())
	room.clear_tables()
	room.scenes.delay = 60
	life.state.pho.scenes = 0
	for i in 8:
		var guest: CUSTOMER = room._idle.pop_back()
		guest.arrive(CUSTOMER.SEATS[i],i,.18+.055*i,room.rng)
		room.guests.append(guest)
	if OS.get_cmdline_user_args().has("--roll") and DisplayServer.get_name() != "headless":
		await _preview(room)
	for index in 7:
		var today: int = _game.world_clock.get_day()
		_check(room.scenes.begin(index,room.guests,life.state.pho,today),"Event %d" % index)
		_check(not room.scenes.begin((index+1)%7,room.guests,life.state.pho,today),"Only one event")
		room.scenes.elapsed = 2.45
		if index == 4:
			_area._street_weather._rain = .8
			_area._street_weather._rain_goal = .8
		await _shot("scene_%d"%index)
		room.scenes.stop()
		_check(not room.scenes.begin(index,room.guests,life.state.pho,today),"Already seen")
	_check(_save.save_game(), "Save visit")
	await _continue()
	life = _game.player.life_rpg
	room = life.pho.room
	_check(life.state.pho.scenes == 127, "All seven remembered")
	await _visit_pho("pho_shop")
	await _key(KEY_ESCAPE)
	_game.world_clock.restore_minutes(1120)
	life.spend_energy(78)
	wallet.restore_balance(70000)
	await _wait(1.0)
	await _key(KEY_E)
	_click("Gọi món")
	_click("Phở đặc biệt")
	_click("Quẩy")
	_click("Trà +")
	_click("Dùng tại quán")
	await _wait(.8)
	await _shot("serve")
	await _wait(1.25)
	await _shot("dinner")
	await _wait(3.1)
	_check(life.state.energy == 100 and wallet.get_balance()==40000,"Meal at C delivered once")
	await _wait(.5)
	await _shot("evening")
	_check(await _area.teleport_player(Vector2(1408,611)), "Arrive from the pavement")
	await physics_frame
	Input.action_press("ui_up")
	for frame in 86:
		await physics_frame
	Input.action_release("ui_up")
	await _wait(.15)
	_check(_game.player.global_position.y < 480 and _game.interaction_manager.get_prompt_target() == life.pho.points.pho_shop, "Walk between tables to the counter")
	_check(room.guests.size()+room._idle.size() == 8, "Reuse eight customers")
	for hour in [1,5,7,10,12,14,17,19,22,23]:
		_game.world_clock.restore_minutes(hour*60)
		await process_frame
		_check(room.target >= room.HOURS[room.period][1] and room.target <= room.HOURS[room.period][2],"Density")
	_check(await _area.teleport_player(Vector2(432,591)), "Return west")
	await _wait(.3)
	_check(not room.running and room.guests.is_empty() and not room.sound.loops[0].playing, "Sleep off screen")
	print("Dining failures: ",_failures)
