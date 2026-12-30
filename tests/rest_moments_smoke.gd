extends "res://tests/pho_smoke.gd"

const REST = preload("res://scripts/rest_book.gd")
var r: Node


func _test() -> void:
	r = life.rest
	r.rng.seed = 917
	var start: Dictionary = _quests.get_save_data()
	var day: int = _game.world_clock.get_day()
	var seat: Vector2 = life.orchard.benches.cong_vien
	await _go(seat + Vector2(0,16))
	life.state.energy = 100
	await _key(KEY_E)
	_check(r.sitting and life.action.mode == "sit", "sit with full energy")
	_check(r.EVENTS.choose(r,39).is_empty(), "quiet roll")
	_check(r.EVENTS.choose(r,95) == "chess", "morning park rare pool")
	_check(not r.EVENTS.candidates(r,4).has("lantern"), "no lantern before the festival")
	if not r.sitting:
		return
	await _wait(4.3)
	_check(_game.quest_hud.modulate.a < .01 and life.outdoor_rest_left() == 20, "fade HUD without using allowance")
	r.start_event("stranger")
	r.stage.t = 3.0
	await _shot("stranger")
	await _key(KEY_ESCAPE)
	_check(_game.quest_hud.modulate.a == 1 and not _game.interaction_manager.is_gameplay_input_locked(), "restore HUD and input")
	await _key(KEY_E)
	await _wait(8.15)
	_check(r.stage.kind.is_empty() and r.book.wait > 0, "no immediate reroll")
	r.start_event("cat")
	r.stage.variant = "rub"
	r.stage.t = 3.0
	await _key(KEY_E)
	_check(r._pet > 0 and r.sitting, "pet without getting up")
	await _shot("cat")
	Input.action_press("ui_right")
	await _wait(.1)
	Input.action_release("ui_right")
	_check(not r.sitting and life.action.mode.is_empty(), "walk away from cat")
	life.state.energy = 45
	_check(inv.add_item("tra_da", 2), "prepare drinks")
	life.rest_outdoors(seat)
	var index: int = r._drink_slot()
	if index < 0:
		_check(false, "missing drink")
		return
	await _key(KEY_1 + index)
	await _key(KEY_ESCAPE)
	_check(inv.get_item_quantity("tra_da") == 2, "cancel before first sip")
	life.rest_outdoors(seat)
	var energy: int = life.state.energy
	await _key(KEY_1 + index)
	await _wait(1.0)
	_check(inv.get_item_quantity("tra_da")==1 and life.state.energy == energy + life.action.recovered + int(DB.get_definition("tra_da").energy), "drink charged once at original value")
	await _key(KEY_ESCAPE)
	var flow: Dictionary = life.state.capture(day)
	_check(life.state.valid_save(flow), "valid rest history")
	var invalid := flow.duplicate(true)
	invalid.rest_book.wait = 999999
	_check(not life.state.valid_save(invalid), "reject invalid cooldown")
	flow.erase("rest_book")
	_check(life.state.valid_save(flow), "old v3 profile")
	var book := REST.new()
	book.record("think_new",1)
	book.record("stranger",1)
	book.record("lantern",1)
	_check(not book.available("think_new",2) and book.available("stranger",2) and not book.available("lantern",2), "daily and lifetime rules")
	for id: String in ["think_bread","think_photo","think_letter"]:
		book.record(id,2)
	_check(book.available("think_new",3), "allow after three other thoughts")
	var after: Dictionary = _quests.get_save_data()
	# The live clock schedules q06/q09 encounters even while resting.
	for snapshot: Dictionary in [start, after]:
		var slice: Dictionary = snapshot.get("vertical_slice", {})
		snapshot.vertical_slice = [slice.get("records", {}), slice.get("tracked", "")]
	_check(after == start, "no changes to quest progress, tracking or rewards")
	var coast := false
	for point: Node in life._outdoors.get_children():
		if "id" in point and point.id == "bench_view_river":
			seat = point.global_position
			coast = true
			break
	_check(coast, "riverside viewpoint exists")
	if not coast:
		return
	await _go(seat + Vector2(0,16))
	await _key(KEY_E)
	_check(r.sitting and r.water.is_finite(), "river bench and water")
	if not r.sitting or not r.water.is_finite():
		return
	life.action.elapsed = 4.1
	r.book.boat = true
	r.start_event("paper")
	_check(not r.stage.line.is_empty() and not r.book.boat, "paper boat callback")
	for group: Array in [r.EVENTS.RIVER, r.EVENTS.BUS, r.EVENTS.DAY, r.EVENTS.RARE.keys(),
			["cat","stranger","tea","tuan","dismissal","drip","coat","splash","rain","buffalo","farmer","smoke","sunset","string","think_new"]]:
		for id: String in group:
			r.start_event(id)
			for sec: float in [0.6,3.4,7.1]:
				r.stage.t = sec
				r.stage.advance(.02)
				r.stage.queue_redraw()
				await process_frame
			if id in ["lantern","skiff"]:
				if id == "lantern":
					_game.world_clock.restore_minutes(1170)
				r.stage.t = 5.0
				await _shot(id)
	_check(r.book.lantern and r.book.seen.has("mother"), "rare moments recorded")
	await _key(KEY_ESCAPE)
	await _continue()
	r = _game.player.life_rpg.rest
	_check(r.book.lantern and not r.sitting and r.book.wait > 0 and r.book.seen.has("mother"), "Continue retains history, no stale animation")
	life = _game.player.life_rpg
	_game.world_clock.start_next_day()
	_game.world_clock.restore_minutes(990)
	var school: Vector2 = life.orchard.benches.truong_hoc
	await _go(school + Vector2(0,16))
	r.book.wait = 0
	life.rest_outdoors(school)
	await _wait(.3)
	_check(r.stage.kind == "dismissal", "scheduled school exit while seated")
	r.stage.t = 4.2
	life.action.elapsed = 4.05
	await _shot("school")
	await _key(KEY_ESCAPE)
	var yard: Vector2 = life.orchard.benches.neighborhood
	await _go(yard + Vector2(0,10))
	life.rest_outdoors(yard)
	r.start_event("tuan")
	life.action.elapsed = 4.05
	r.stage.t = 3.1
	await _wait(.15)
	await _shot("tuan")
	await _key(KEY_ESCAPE)
	_check(not r.sitting and _game.player.animated_sprite.visible, "no lingering seated pose")
	_game.world_clock.restore_minutes(1195)
	var field: Vector2 = life.orchard.benches.canh_dong
	await _go(field + Vector2(0,16))
	life.rest_outdoors(field)
	life.action.elapsed = 4.05
	r.start_event("fireflies")
	r.stage.t = 4.0
	await _shot("fireflies")
	await _key(KEY_ESCAPE)
	var station: Vector2 = life.orchard.benches.ben_xe
	await _go(station + Vector2(0,16))
	_game.world_clock.restore_minutes(1020)
	life.rest_outdoors(station)
	life.action.elapsed = 4.05
	r.start_event("mother")
	r.stage.t = 8.1
	await _shot("mother")
	await _key(KEY_ESCAPE)
	var station_energy: int = life.state.energy
	life.rest_outdoors(station)
	r.start_event("umbrella")
	var old_chat: bool = root.get_node("AudioManager").chatter
	root.get_node("AudioManager").chatter = false
	r.stage.t = 3
	await _wait(.1)
	_check(not r._bubble.visible, "honor disabled dialogue")
	root.get_node("AudioManager").chatter = old_chat
	await _key(KEY_ESCAPE)
	_check(life.state.energy == station_energy, "no reward for a short visit")
	print("Rest moments failures: ", _failures)
