extends "res://tests/pho_smoke.gd"

func _test() -> void:
	var play: Node = _area._street_life.play
	var types := {}
	var spots := {}
	var regions := {}
	for p in play.toys:
		var id: String = _area.region_at_world_position(p.position)
		_check(_area.courier_clear(p.position),"Blocked "+id+" "+p.kind+" "+str(p.position))
		regions[id] = true
		types[p.kind] = p
		if id=="neighborhood" or id=="bo_song" and p.kind in ["stone","boat"] or id=="truong_hoc" and p.kind in ["swing","ball"] or p.kind=="mimosa":
			spots[p.kind] = p
	_check(regions.size()==9 and types.size()==12,"Locations and props")
	var state: Dictionary = _quests.story.current().duplicate(true)
	var energy: int = life.state.energy
	for id: String in ["door","bike","mimosa","stone","boat","swing","ball","can","leaves","flowers","awning"]:
		var p: Node2D = spots[id]
		var here: Vector2 = p.home+Vector2(0,21)
		if not _area.courier_clear(here):
			here = p.home+Vector2(-18,0)
		_check(await _area.teleport_player(here),"Approach "+id)
		_game.player.set_facing("up" if here.y>p.home.y else "right")
		await _wait(0.48)
		if p.LABEL.has(id):
			var target: Area2D = _game.interaction_manager.get_prompt_target()
			_check(target==p,"Target "+id+" got "+str(target))
			if target==p:
				await _key(KEY_E)
		match id:
			"door","bike","mimosa": _check(p.rest>0,id+" reacts")
			"stone":
				_check(life.state.skip_record>=1 and life.state.capture(1).has("skip_record"),"Record")
				play.use(p)
				play.elapsed = 0.76
				play.release()
				_check(life.state.skip_record==8 and play.skips==8,"Perfect skip")
			"boat":
				await _wait(1.6)
				_check(play.fx.bits.any(func(b): return b.kind=="boat"),"Boat moves")
			"swing":
				_check(p.sitting,"Sitting")
				await _shot("seated")
				await _key(KEY_E)
				_check(not _game.player.playing_outside,"Dismount")
			"ball": _check(p.motion.length()>0,"Ball rolls")
			"can":
				play.kick(p,Vector2.RIGHT,145)
				await _wait(0.28)
				_check(p.home.distance_to(p.position)>1,"Can rolls")
			"leaves","flowers":
				_game.player.position = p.home
				await _wait(0.08)
				_check(p.rest>0,"Contact "+id)
			"awning":
				_check(_area._street_weather.sheltered(p.home),"Covered")
				_game.player.position = p.home
				_area._street_weather._rain = 0.9
				_area._street_weather._rain_goal = 0.9
				await _wait(0.5)
		await _shot(id)
		play.stop()
	_check(life.state.energy==energy and state==_quests.story.current(),"No story or stamina cost")
	await _chains(play,spots)
	_check(_save.save_game(),"Save personal record")
	await _continue()
	_check(_game.player.life_rpg.state.skip_record==8,"Keep record on Continue")
	print("Street play failures: ",_failures)


func _chains(play: Node,spots: Dictionary) -> void:
	var bike: Area2D = spots.bike
	var can: Area2D = spots.can
	_check(await _area.teleport_player(bike.home),"Bike chain")
	await _wait(0.45)
	bike.rest = 0
	can.position = bike.home+Vector2(11,0)
	play.kick(can,Vector2.LEFT,110)
	play.roll(can,0.016)
	_check(bike.rest>0 and can.motion.x>0,"Can rings bicycle bell and bounces")
	var street: Node = _area._street_life
	var chased := false
	for actor in street._actors:
		if actor.mode==&"dog":
			play.dog_rest = 0
			play.wake(actor.position)
			chased = play.dog==actor and play.follow(actor,0.016)
			break
	_check(chased,"Dog responds")
	var count: int = street._actors.size()
	play.fly(_game.player.position)
	_check(street._actors.size()==count+3,"Flock startles")
	var weather: Node = _area._street_weather
	weather._wetness = 1
	var anchor: Vector2 = weather._puddle_anchors[0]
	_check(play.water_at(anchor)==anchor,"Wet paving")
	var leaves: Area2D = spots.leaves
	leaves.rest = 0
	play.gust = 0
	_check(await _area.teleport_player(leaves.home+Vector2(0,24)),"Gust")
	await _wait(0.6)
	_check(play.fx.bits.any(func(b): return b.kind=="paper"),"Gust carries paper")
