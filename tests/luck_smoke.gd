extends "res://tests/pho_smoke.gd"

const Rules = preload("res://scripts/luck_rules.gd")
var luck: Node


func fresh() -> void:
	life.state.luck = Rules.start(life._clock.get_day(),{})
	life.state.luck.cool = 0
	life.state.energy = 30
	life._panel.set_energy(30)
	life.humor.dismiss()
	life.humor.cooldown = 100
	luck.event = ""
	luck.pending = false
	wallet.restore_balance(50000)


func _test() -> void:
	luck = life.luck
	life._clock.set_process(false)
	life._clock.restore_minutes(600)
	life.past.world.delay = 100
	life.humor.guests.set_process(false)
	life.humor.road.set_process(false)
	life.state.site_seed = 907
	var old: Dictionary = life.state.capture(1)
	old.erase("luck")
	_check(LIFE.valid_save(old),"pre-luck save")
	_check(Rules.LINES.size()==28,"kept set")
	for id in ["L05","L08","L09","L14","L20","L24","L25","L29","L31","L38"]:
		_check(not Rules.LINES.has(id),"excluded "+id)
	await walk_cases()
	_check(await _area.teleport_player(Vector2(935,422)),"street")
	for id: String in Rules.LINES:
		fresh()
		var saving := 0
		if id in ["L07","L22","L32","L36"]:
			saving = 3000
		_check(luck.give(id,saving),"granted "+id)
		_check(luck.book.cool>=75 and luck.book.cool<=120,"delay "+id)
		_check(not luck.ready_for("L15"),"global delay")
		_check(Rules.valid(luck.book,1),"valid "+id)
		luck.walk.wedding = false
		luck.walk.birthday = false
		if id in ["L01","L33","L35"]:
			await _shot(id)
		await process_frame
		luck.book.cool = 0
		luck.pending = false
		_check(not luck.give(id,saving),"duplicate "+id)
	fresh()
	_check(luck.give("L23"),"wedding")
	luck.pending = false
	luck.book.cool = 0
	_check(luck.give("L16") and life.state.energy==65,"35 energy")
	luck.pending = false
	luck.book.cool = 0
	_check(not luck.give("L13"),"limit energy")
	luck.book.money = 24000
	_check(luck.give("L28") and wallet.get_balance()==51000,"25k cap")
	fresh()
	for id in ["L13","L15","L21","L30","L11"]:
		luck.pending = false
		luck.book.cool = 0
		_check(luck.give(id),"daily count "+id)
	luck.pending = false
	luck.book.cool = 0
	_check(not luck.give("L03"),"no sixth")
	var b := Rules.start(1,{})
	Rules.record(b,"L35",0,20,75)
	b.cool = 0
	_check(not Rules.eligible(b,"L34"),"rare daily")
	b = Rules.start(2,b)
	Rules.record(b,"L34",20000,0,80)
	b = Rules.start(3,b)
	_check(b.cool==80,"cooldown across day")
	b.cool = 0
	_check(not Rules.eligible(b,"L36"),"rare weekly")
	_check(Rules.eligible(Rules.start(8,b),"L36"),"next week")
	b.used = ["L08"]
	_check(not Rules.valid(b,3),"reject unknown")
	fresh()
	inv.clear_inventory()
	_check(inv.add_item("tra_da",50),"fill bag")
	_check(luck.give("L26") and life.state.energy>30,"full bag fallback")
	inv.clear_inventory()
	await shop_cases()
	fresh()
	life.state.energy = 100
	_check(not luck.give("L15"),"full energy")
	life.state.energy = 12
	wallet.restore_balance(1000)
	_check(luck.multiplier("L15")==2.0 and luck.multiplier("L04")==1.75,"compensation")
	fresh()
	_check(luck.give("L03"),"save")
	var amount: int = wallet.get_balance()
	await _wait(.3)
	_check(_save.save_game(),"write")
	await _continue()
	life = _game.player.life_rpg
	luck = life.luck
	_check(wallet.get_balance()==amount and "L03" in luck.book.used and luck.book.cool>70,"continue")
	luck.book.cool = 0
	_check(not luck.give("L03"),"no retry after continue")
	print("Luck failures: ",_failures)


func walk_cases() -> void:
	var w: RefCounted = luck.walk
	w.arrange()
	for id in ["L23","L27","L01"]:
		var at: Vector2 = {"L23":w.WEDDING,"L27":w.BIRTHDAY,"L01":Vector2(686,303)}[id]
		fresh()
		w.wedding = id=="L23"
		w.birthday = id=="L27"
		w.note = Vector2(686,303)
		_check(await _area.teleport_player(at),"visit "+id)
		w.last = at
		w.advance(.2)
		_check(luck.event=="","standing still")
		w.last = at-Vector2(2,0)
		w.advance(.2)
		_check(luck.event==id,"walk into "+id)
		await _shot(id)
		await process_frame
	fresh()
	_check(await _area.teleport_player(Vector2(199,181)),"cat area")
	await _wait(.3)
	var found := false
	for actor in luck.street._actors:
		if actor.mode!=&"cat" or actor.sprite==null:
			continue
		var at: Vector2 = actor.position
		for i in 30:
			luck.book.walk = i
			if w.meet_cat(at):
				found = true
				break
		if found:
			w.move_cat(1,.02)
			w.release_cat()
			_check(actor.position==at,"cat returns")
			break
	_check(found,"ambient cat visit")
	fresh()
	for value in range(1,5000):
		life.state.site_seed = value
		if luck.roll("L26",1)<.3:
			break
	luck.hero.dialogue_manager.current_speaker = "Bà Sáu"
	luck._after_chat()
	luck.hero.dialogue_manager.current_speaker = ""
	await _wait(.1)
	_check("L26" in luck.book.used,"gift after dialogue")
	fresh()
	w.last = luck.hero.global_position
	w.distance = 1200
	luck.book.cool = 15
	w.advance(.25)
	_check(w.distance==0,"ignore travel during cooldown")


func shop_cases() -> void:
	var shop: Node = _game.get_node("UI/ScreenUI/ShopWindow")
	for id in ["L07","L22","L36"]:
		fresh()
		inv.clear_inventory()
		for seed_value in range(1,5000):
			life.state.site_seed = seed_value
			if luck.shop_offer("banh_bao",8000)[0]==id:
				break
		if id=="L36":
			wallet.restore_balance(0)
		var before: int = wallet.get_balance()
		shop.open_shop()
		var price: int = shop._price_for("banh_bao",8000)
		_check(shop._price_for("nuoc_mam",25000)==25000,"exclude quest")
		_check(price<8000 and shop.purchase_item("banh_bao"),"shop "+id)
		_check(id in luck.book.used and wallet.get_balance()==before-price,"charged quote "+id)
		_check(shop._price_for("banh_bao",8000)==8000,"one use "+id)
		shop.close_shop()
		await process_frame
	fresh()
	for seed_value in range(1,5000):
		life.state.site_seed = seed_value
		if luck.free_bowl():
			break
	_check(life.pho._invitation()=="luck","free pho offer")
	life.pho._gift = "luck"
	life.pho._bill = 0
	life.pho.finish_dine("pho_chin")
	_check("L32" in luck.book.used and life.state.energy==85 and wallet.get_balance()==50000,"free pho")
	await process_frame
