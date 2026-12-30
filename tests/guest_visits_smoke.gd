extends "res://tests/pho_smoke.gd"

func _test() -> void:
	var manager: Node = life.humor
	var guests: Node = manager.guests
	var street: Node = manager.street
	var audio: Node = root.get_node("AudioManager")
	audio.chatter = true
	guests.rng.seed = 42
	guests.next_scan = 999
	street._traffic_wait = 999
	street._weather._rain = 0
	street._weather._rain_goal = 0
	_game.world_clock.set_process(false)
	_game.world_clock.restore_minutes(490)
	var old_story: Dictionary = _state.p7.capture()
	var shots: Array[String] = []
	var standard := DisplayServer.get_name()=="headless"
	var sites: Array = guests.SITES
	for site: Array in sites:
		var id: String = site[0]
		if not standard and id in shots:
			continue
		life.state.humor.clear()
		life.state.humor.purchase = 1
		var at: Vector2 = guests.site_position(site)
		var region: String = _area.region_at_world_position(at)
		var pos: Vector2 = _area.nearest_walkable_position(_game.player,at+Vector2(68,30),region)
		manager.cooldown = 80
		_check(await _area.teleport_player(pos),"visit "+site[1])
		await _wait(.42)
		manager.dismiss()
		manager.cooldown = 0
		manager.room.scenes.stop()
		manager.room.scenes.delay = 500
		street._crowd.chatter.cancel()
		street._crowd.chatter.delay = 999
		audio.large_text = id in ["T09","T04"]
		if not guests.begin(site):
			_check(false,"Unavailable "+site[1]+" at "+str(at))
			continue
		_check(not guests.begin(site),"Only one guest")
		for i in 120:
			if manager.active==id or guests.code=="":
				break
			await _wait(.1)
		print(id," ",site[1]," ",guests.global_position," ",manager.caption)
		_check(manager.active==id and manager.caption in guests.LINES[site[1]],"Single line "+id)
		_check(not life._interaction.is_gameplay_input_locked(),"Input remains free")
		_check(manager._rows.size()<=3,"Text fits "+id)
		_check(not guests.available(id),"Daily limit")
		var data: Dictionary = life.state.capture(1)
		_check(life.state.valid_save(data),"Save "+id)
		var restored = load("res://scripts/life_state.gd").new()
		restored.restore(JSON.parse_string(JSON.stringify(data)))
		_check(restored.humor.has(id),"Restore "+id)
		await _shot(id)
		if not id in shots:
			shots.append(id)
		if id=="T11":
			await _wait(4.0)
			_check(guests.bike!=null and guests.bike.facing_left and guests.bike.position.y==687,"Two riders turn back")
			await _shot("T11_return")
		guests.finish()
		guests.next_scan = 999
		_check(manager.active=="","Clean exit")
	life.state.humor = {"T05":1,"T01":1,"T04":1}
	_check(not guests.available("T11"),"Three per day")
	_game.world_clock.restore_day(2)
	_check(guests.available("T01"),"Next day")
	audio.chatter = false
	_check(not guests.begin(sites[0]),"Chatter off")
	_check(shots.size()==6 and old_story==_state.p7.capture(),"Six guests and no P7 changes")
	audio.chatter = true
	manager.cooldown = 0
	street._crowd.chatter.cancel()
	guests._scan()
	_check(guests.code=="T11","Ambient selection on lower road")
	guests.finish()
	print("Guest visits failures: ",_failures)
