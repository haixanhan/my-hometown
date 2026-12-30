extends "res://tests/pho_smoke.gd"

const Rules = preload("res://scripts/incident_rules.gd")
var scenes: Node


func fresh() -> void:
	life.state.incidents.clear()
	life.humor.dismiss()
	life.humor.cooldown = 90
	scenes.event = ""
	life.state.energy = 65
	life._panel.set_energy(65)
	wallet.restore_balance(50000)


func _test() -> void:
	scenes = life.incidents
	_game.world_clock.set_process(false)
	_game.world_clock.restore_minutes(480)
	fresh()
	_check(not scenes.allowed("R02",5),"day one protected")
	_game.world_clock.restore_day(2)
	_game.world_clock.restore_minutes(480)
	life.humor.guests.set_process(false)
	life.humor.road.set_process(false)
	_check(not scenes.party,"no early festival")
	life.past.world.think("P7",1)
	_check(not scenes.apply("R03",8,Vector2.ZERO),"P7 priority")
	life.past.world.timeout = 0
	life.past.world.delay = 100
	_check(not Rules.allowed({},2,"R01",8,19,16000),"low energy")
	_check(not Rules.allowed({},2,"R11",3000,70,14999),"low free cash")
	_check(not Rules.fits({"R01":8,"R07":10}),"energy cap")
	_check(not Rules.fits({"R05":4,"R02":5,"R25":3}),"count cap")
	_check(Rules.fits({"R09":5000,"R11":3000}),"cash cap")
	_check(not Rules.valid({"day":2,"entries":{},"cooldown":0,"bill":{"x":0,"y":0,"left":3}},2),"fake bill")
	for id: String in scenes.SITES:
		for at: Vector2 in scenes.SITES[id]:
			_check(await _area.teleport_player(at),"visit "+str(at))
			_check(_area.courier_clear(at),"blocked "+str(at))
			print(id," ",at," ",_area.region_at_world_position(at))
		fresh()
		var point: Vector2 = _game.player.global_position
		scenes.sites = {id:point}
		scenes.armed.clear()
		scenes.travel(.01,point,137)
		_check(scenes.event=="","no unseen hazard")
		scenes.travel(.01,point+Vector2(55,0),137)
		if id!="R05":
			scenes.travel(.01,point,98)
			_check(scenes.event=="","walk safely")
		scenes.travel(.01,point,137)
		_check(scenes.event==id,id)
		_check(not scenes.allowed("R01",8),"cooldown "+id)
		await _shot(id)
	fresh()
	scenes.sites.clear()
	_check(await _area.teleport_player(Vector2(464,560)),"yard")
	_check(_area.courier_clear(scenes.YARD),"dancer")
	var pos: Vector2 = _game.player.global_position
	for id in ["R03","R01","R07","R19","R25"]:
		fresh()
		_check(scenes.apply(id,Rules.COSTS[id][-1],pos),id)
		_check(life.state.energy==65-Rules.COSTS[id][-1],"energy "+id)
		await _shot(id)
	fresh()
	_check(scenes.apply("R19",-15,pos) and life.state.energy==80,"taste")
	fresh()
	_check(await _area.teleport_player(Vector2(112,192)),"bakery")
	await _wait(.25)
	var lan: Node2D = _game.get_node("NPC_CoLan")
	scenes.check_gifts(.01,lan.global_position,0)
	_check(scenes.offer.is_finite(),"offer near Lan "+str(lan.global_position))
	if scenes.offer.is_finite():
		scenes.check_gifts(1.3,scenes.offer,0)
		_check(scenes.event=="R19","dish trigger")
	fresh()
	pos = Vector2(840,305)
	_check(await _area.teleport_player(pos),"return sidewalk")
	scenes.street._weather._rain = .9
	scenes.rain = 19.95
	scenes.travel(.1,pos,98)
	_check(scenes.event=="R03","prolonged rain")
	scenes.street._weather._rain = 0
	fresh()
	fresh()
	life.past.world.delay = 100
	scenes.rng.seed = 193
	for attempt in 60:
		scenes.reset_run()
		for i in 8:
			scenes.sprint(pos-Vector2(48-i*6,0),.04,137)
		scenes.run = 619
		if scenes.sprint(pos,.04,137):
			break
	_check(scenes.event=="R09","drop")
	var debit: int = 50000-wallet.get_balance()
	_check(debit in Rules.COSTS.R09,"debit")
	await _shot("R09")
	await _continue()
	life = _game.player.life_rpg
	scenes = life.incidents
	await _wait(3)
	_check(scenes.book.has("bill") and wallet.get_balance()==50000-debit,"recover pending")
	_check(scenes.book.get("cooldown",0)>170,"cooldown persists")
	_check(await _area.teleport_player(pos-Vector2(48,0)),"return")
	await _wait(.4)
	_check(wallet.get_balance()==50000 and not scenes.book.has("bill"),"pickup")
	await _continue()
	life = _game.player.life_rpg
	scenes = life.incidents
	await _wait(3)
	_check(wallet.get_balance()==50000 and not scenes.book.has("bill"),"no duplicate")
	fresh()
	_check(scenes.apply("R09",5000,pos),"second bill")
	scenes.update_bill(12.1)
	_check(not scenes.book.has("bill") and wallet.get_balance()==45000,"wind")
	scenes.book.cooldown = 0
	_check(scenes.allowed("R11",3000) and not scenes.allowed("R09",2000),"repeat guard")
	fresh()
	_check(_quests.start_quest("buy_fish_sauce"),"start protected advance")
	wallet.restore_balance(39000)
	_check(not scenes.allowed("R11",3000),"protect advance")
	wallet.restore_balance(40000)
	_check(scenes.allowed("R11",3000),"spendable balance")
	await exercise_animals()
	fresh()
	_state._responses["prep_food"] = ""
	_state._responses["prep_flags"] = ""
	_prepare_party(0)
	scenes.check_gifts(.01,scenes.YARD,0)
	_check(scenes.party,"festival unlocked")
	_state._responses.erase("prep_food")
	_state._responses.erase("prep_flags")
	_quests.festival.restore({})
	print("Incident failures: ",_failures)


func exercise_animals() -> void:
	for kind in [&"dog",&"buffalo"]:
		var tested := false
		for pet in scenes.street._actors.duplicate():
			if pet.mode != kind:
				continue
			var at: Vector2 = pet.position
			if not await _area.teleport_player(at):
				continue
			await _wait(.25)
			if pet.sprite == null:
				continue
			fresh()
			pet.wait = 2
			var home: Vector2 = pet.position
			for i in 20:
				scenes.near_pet = ""
				if scenes.check_pet(home,true):
					break
			if kind==&"dog":
				var pack: Node = life.humor.road.pack
				if pack.dog==null:
					continue
				_check(pack.kind=="R01" and (pack.twist=="D13" or life.state.energy==57),"dog triggers once")
				pack.finish()
				_check(pet.position==home,"dog returns to route")
				tested = true
				break
			if scenes.pet == null:
				continue
			if kind == &"buffalo":
				scenes.advance_pet(.1,home+Vector2(80,0))
				_check(scenes.pet==null and scenes.event=="","back away safely")
				scenes.near_pet = ""
				_check(scenes.check_pet(home,true),"buffalo warning")
				scenes.advance_pet(1.5,home)
			_check(scenes.event==("R01" if kind==&"dog" else "R07"),"animal trigger")
			for i in 500:
				if scenes.pet != null:
					scenes.advance_pet(.02,home+Vector2(42,0))
			_check(scenes.pet==null and pet.position==home,"return to route")
			tested = true
			break
		_check(tested,"find "+kind)
