extends "res://tests/pho_smoke.gd"

# Capture moving postcards in a disposable profile. Regenerate after major world changes.
func _test() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_game.get_node("UI").hide()
	_activities.past.world.bubble.modulate.a = 0
	_game.player.animated_sprite.hide()
	_game.player.modulate.a = 0
	_game.world_clock.restore_minutes(478)
	_game.world_clock.set_process(false)
	_area._street_weather._rain = 0
	_area._street_weather._rain_goal = 0
	root.get_node("AudioManager").chatter = false
	var cam: Camera2D = _game.get_node("Player/Camera2D")
	var entrance: Vector2 = _game.player.global_position
	var shots := {
		"field": _area.region_origin("canh_dong")+Vector2(706,550),
		"river": _area.region_origin("bo_song")+Vector2(988,470),
		"mai": _area.region_origin("cho")+Vector2(185,230),
		"bay": _area.region_origin("cho")+Vector2(1136,225),
		"pho": Vector2(1416,448),
		"lan": Vector2(115,180),
		"park": Vector2(-560,1488),
		"yard": Vector2(449,592),
		"arrival": entrance
	}
	for id: String in shots:
		if OS.get_environment("INTRO_SELECT") != "" and not id in OS.get_environment("INTRO_SELECT").split(","):
			continue
		var center: Vector2 = shots[id]
		var zone: String = _area.region_at_world_position(center)
		var at: Vector2 = _area.nearest_walkable_position(_game.player,center+Vector2(0,38),zone)
		cam.zoom = Vector2.ONE
		cam.offset = Vector2.ZERO
		_check(await _area.teleport_player(at),id)
		await _wait(0.6)
		cam.zoom = Vector2.ONE * (1 if id in ["arrival","river","field"] else 2)
		cam.offset = center-_game.player.global_position
		cam.force_update_scroll()
		await _wait(1.3)
		_game.interaction_manager.set_gameplay_input_locked(true)
		if id in ["mai","bay","lan"]:
			var actor: Node = _game.get_node({"mai":"NPC_CoMai","bay":"NPC_ChuBay","lan":"NPC_CoLan"}[id])
			var sprite: AnimatedSprite2D = actor.get_node("AnimatedSprite2D")
			if id == "lan":
				actor.position.x += 31
			sprite.z_index = 12
			sprite.set_interaction_hint(false)
			sprite.set_process(false)
			sprite.play(&"work")
			_area._street_life.modulate.a = 0
		else:
			_area._street_life.modulate.a = 1
		var sheet := Image.create_empty(640*4,256*3,false,Image.FORMAT_RGB8)
		for i in 12:
			await RenderingServer.frame_post_draw
			var view := root.get_texture().get_image()
			view.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(view,Rect2i(0,52,640,256),Vector2i(i%4*640,floori(i/4.0)*256))
			await _wait(0.13)
		_game.interaction_manager.set_gameplay_input_locked(false)
		_check(sheet.save_png(folder.path_join(id+".png"))==OK,id)
		print("Intro shot ",id," ",center)
