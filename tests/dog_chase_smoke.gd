extends "res://tests/pho_smoke.gd"

const Rules = preload("res://scripts/dog_chase_rules.gd")
var crowd_type: Script
const Walker = preload("res://scripts/ambient_pedestrian.gd")
const HOME := Vector2(123,315)
var pack: Node
var street: Node
var hero: CharacterBody2D
var dog: RefCounted
var jokes: Node


func fresh() -> void:
	if pack.dog!=null:
		pack.finish()
	life.state.dog_chases.clear()
	life.state.incidents.clear()
	life.state.luck.clear()
	life.luck.book.cool = 0
	life.state.energy = 60
	life._panel.set_energy(60)
	jokes.dismiss()
	street._crowd.chatter.cancel()
	street._crowd.chatter.delay = 999
	dog.position = HOME
	dog.wait = 3
	street._draw_actor(dog)
	hero.global_position = HOME+Vector2(50,0)


func launch(id: String) -> void:
	fresh()
	for index in range(1,3000):
		pack.rng.seed = index
		if pack.choose("R01",pack.rng.randf())==id:
			pack.rng.seed = index
			break
	_check(pack.begin(dog,"R01") and pack.twist==id,"launch "+id)


func advance(seconds: float) -> void:
	for i in roundi(seconds*60):
		if pack.dog!=null:
			pack.tick(1.0/60)


func _test() -> void:
	hero = _game.player
	jokes = life.humor
	street = jokes.street
	pack = jokes.road.pack
	jokes.road.set_process(false)
	jokes.guests.set_process(false)
	life.past.world.delay = 100
	life._clock.set_process(false)
	life._clock.restore_minutes(480)
	life._clock.restore_day(2)
	life._clock.restore_minutes(480)
	_check(await _area.teleport_player(Vector2(173,315)),"porch")
	await _wait(.3)
	for pet in street._actors:
		if pet.id=="neighborhood/pets/0":
			dog = pet
	_check(dog!=null,"dog present")
	_check(not Rules.can_start({},1,"R01") and not Rules.can_start({},1,"D06") and Rules.can_start({},1,"D07"),"first day")
	var counts := {}
	for code in ["R01","H20","D06","D03","D04","D07"]:
		_check(Rules.can_start(counts,2,code),"available "+code)
		Rules.mark(counts,2,code,120)
		_check(not Rules.can_start(counts,3,code),"cooldown across midnight")
		counts.cool = 0
	_check(Rules.valid(counts,2) and not Rules.can_start(counts,2,"R01") and not Rules.can_start(counts,2,"H20") and not Rules.can_start(counts,2,"D03"),"caps")
	counts.hero = 2
	_check(not Rules.valid(counts,2),"invalid cap")
	if "--preview" in OS.get_cmdline_user_args():
		await preview()
		return
	launch("")
	advance(.2)
	await _shot("notice")
	advance(.35)
	_check(jokes.active=="R01" and jokes.caption in pack.BARK,"one barking bubble")
	await _shot("bark")
	_check(not pack.begin(dog,"D06"),"exclusive")
	for i in 54:
		hero.global_position += Vector2(1.9,0)
		advance(1.0/60)
	_check(pack.phase=="run" and dog.position.x>HOME.x+55,"pursuit")
	_check(life.state.energy==52 and not life._interaction.is_gameplay_input_locked(),"single cost and free input")
	await _shot("run")
	hero.global_position.y -= 35
	advance(.36)
	_check(dog.position.y<HOME.y-5,"turned")
	advance(13)
	_check(pack.dog==null and dog.position==HOME and dog.sprite.visible,"returned")
	for id in ["D10","D11","D12","D13","D15"]:
		launch(id)
		hero.set_facing("left")
		advance(1.3)
		if id=="D10":
			_check(pack.partner!=null and pack.partner.stride>0,"second dog")
			await _shot("pair")
		elif id=="D13":
			_check(pack.switched and pack.gain==5 and life.state.energy==65 and life.state.incidents.is_empty(),"friendly")
			_check(LIFE.valid_save(life.state.capture(2)),"friendly save")
			await _shot("play")
		else:
			advance(.35 if id=="D12" else 1.65)
			_check(pack.phase=="brake" and pack.switched,"variant "+id)
			await _shot(id)
	launch("D09")
	street._weather._wetness = .8
	street._weather._puddle_anchors.append(HOME)
	advance(1.2)
	_check(pack.switched and pack.phase=="brake","wet skid")
	street._weather._puddle_anchors.pop_back()
	launch("D08")
	var points: Array[Vector2] = [HOME+Vector2(70,0),HOME+Vector2(130,0)]
	var cat: RefCounted = street._spawn(&"pet",points,4,24,&"cat")
	street._draw_actor(cat)
	advance(1.8)
	_check(pack.cat==cat,"ambient cat only")
	pack.finish()
	street._release_sprite(cat)
	street._actors.erase(cat)
	await people()
	fresh()
	var ship: Node = life.delivery
	ship.set_process(false)
	ship.position = HOME+Vector2(44,0)
	ship.show()
	ship._route.assign([HOME+Vector2(104,0)])
	life.state.order = {"item":"banh_bao","remaining":4.0}
	pack.scan(.12)
	_check(pack.kind=="D06","shipper")
	advance(1.3)
	_check(life.state.order.remaining==4 and ship._route.size()==1,"delivery intact")
	ship._arrived = true
	advance(.1)
	_check(pack.phase=="brake","arrival")
	ship._arrived = false
	ship.hide()
	life.state.order.clear()
	launch("")
	life._interaction.set_gameplay_input_locked(true)
	advance(.1)
	life._interaction.set_gameplay_input_locked(false)
	_check(pack.dog==null and dog.sprite.visible,"interrupt")
	_check(_save.save_game(),"save")
	await _continue()
	life = _game.player.life_rpg
	_check(life.state.energy==52 and life.state.dog_chases.get("hero")==1 and life.state.dog_chases.cool>88,"resume without second cost")
	print("Dog chase failures: ",_failures)


func preview() -> void:
	fresh()
	for i in range(1,3000):
		pack.rng.seed = i
		if pack.choose("R01",pack.rng.randf())!="D12":
			continue
		pack.rng.randf_range(3,5)
		pack.rng.randi_range(90,150)
		if pack.rng.randi_range(0,99)<35:
			pack.rng.seed = i
			break
	_check(pack.begin(dog,"R01"),"live pursuit")
	pack.duration = 4.7
	jokes.road.set_process(true)
	Input.action_press("ui_up")
	var reacted := false
	for frame in 318:
		if frame==36:
			Input.action_release("ui_up")
			Input.action_press("ui_right")
		if frame==162:
			Input.action_release("ui_right")
			hero.set_facing("left")
		await process_frame
		if frame==55:
			_check(jokes.active=="R01" and jokes.caption=="Gâu! Gâu!","bark survives real update")
		if pack.phase=="brake" and pack.switched:
			reacted = true
		if frame%3==0 and DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			_check(root.get_texture().get_image().save_png(folder.path_join("frame%03d.png"%frame))==OK,"frame")
	_check(reacted,"live turn and retreat")
	print("Dog preview failures: ",_failures)


func people() -> void:
	var crowd: Node = street._crowd
	crowd_type = crowd.get_script()
	crowd.refresh = 99
	for code in ["D03","D04","D07"]:
		fresh()
		hero.global_position = Vector2(140,260)
		var route: RefCounted = crowd_type.Lane.new()
		route.path = PackedVector2Array([Vector2(176,304),Vector2(208,304),Vector2(240,304),Vector2(272,304),Vector2(304,304)])
		route.role = {"D03":"walk","D04":"runner","D07":"play"}[code]
		route.direction = 1
		route.speed = 32
		var actor := Walker.new()
		crowd.add_child(actor)
		actor.look = 13 if code=="D07" else 4
		actor.position = route.path[0]
		actor.show()
		route.people.append(actor)
		crowd.active.append(route)
		_check(pack.begin(dog,code,route),"start "+code)
		for i in 86:
			crowd._step(route,1.0/60)
			advance(1.0/60)
		_check(route.progress>80 and dog.position.x>160 and life.state.energy==60,"chase lane "+code)
		await _shot(code)
		pack.finish()
		crowd.active.erase(route)
		actor.queue_free()
