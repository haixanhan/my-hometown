extends SceneTree

const GAME := "res://scenes/neighborhood_gameplay.tscn"
var failures := 0
var game: Node
var inventory: Node
var life: Node
var wallet: Node
var save: Node
var screen: Node
var capture := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var folder := OS.get_environment("MYHOMETOWN_ERRANDS_TEST_ROOT").replace("\\", "/")
	if not folder.get_file().begins_with("errands-test-") or not ProjectSettings.globalize_path("user://").replace("\\", "/").begins_with(folder + "/"):
		quit(2)
		return
	capture = "--capture" in OS.get_cmdline_user_args()
	create_timer(165.0).timeout.connect(func() -> void:
		if current_scene == null:
			return
		push_error("Errands timeout")
		quit(2))
	inventory = root.get_node("InventoryManager")
	wallet = root.get_node("WalletManager")
	save = root.get_node("SaveManager")
	_check(save.begin_new_game(), "new isolated game")
	_check(inventory.restore_items({"tra_da": 270}, true, {}, {"banh_bao": 2}), "migrate 27 stacks and cabinet")
	_check(inventory.get_item_quantity("tra_da") == 50 and inventory.pending_count() == 2, "keep excess out of carried stock")
	var layout: Dictionary = inventory.capture_layout()
	_check(inventory.valid_layout(layout, inventory.get_all_items()), "round trip overflow")
	layout.slots[0].quantity = -1
	_check(not inventory.valid_layout(layout, inventory.get_all_items()), "reject corrupted stack")
	inventory.clear_inventory()
	await _start()
	await _home()
	await _delivery()
	await _outdoor()
	await _saved_harvest()
	_check(life != null and life.state.fines >= 5, "end of the full route")
	unload_current_scene()
	for child in root.get_node("AudioManager").get_children():
		if child is AudioStreamPlayer:
			child.stop()
	var until := Time.get_ticks_msec() + 450
	while Time.get_ticks_msec() < until:
		await process_frame
	print("Errands smoke complete. Failures: ", failures)
	quit(int(failures > 0))


func _start() -> void:
	change_scene_to_file(GAME)
	await scene_changed
	await _wait(0.6)
	game = current_scene
	screen = game.screen_ui
	life = game.get_node("LifeRpg")


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout
	await physics_frame


func _key(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = down
		Input.parse_input_event(event)
		await _wait(0.06)


func _shot(label: String) -> void:
	if not capture:
		return
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png("res://.godot/errands-" + label + ".png") == OK, label)


func _drag(source: Control, destination: Control, split: bool) -> void:
	var start := source.get_global_rect().get_center()
	var finish := destination.get_global_rect().get_center()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_RIGHT if split else MOUSE_BUTTON_LEFT
	press.position = start
	press.pressed = true
	root.push_input(press, true)
	await process_frame
	var motion := InputEventMouseMotion.new()
	motion.position = finish
	motion.relative = finish - start
	motion.button_mask = MOUSE_BUTTON_MASK_RIGHT if split else MOUSE_BUTTON_MASK_LEFT
	root.push_input(motion, true)
	await process_frame
	motion.relative = Vector2.ZERO
	root.push_input(motion, true)
	await process_frame
	press.position = finish
	press.pressed = false
	root.push_input(press, true)
	if split and root.gui_is_dragging():
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = true
		root.push_input(press, true)
		press.pressed = false
		root.push_input(press, true)
	await _wait(0.1)


func _home() -> void:
	_check(not inventory.owns_ticket(), "no early ticket")
	await _key(KEY_I)
	_check(not screen.is_inventory_open(), "no outdoor bag")
	var quests := root.get_node("QuestManager")
	quests.start_quest("buy_fish_sauce")
	inventory.add_item("nuoc_mam")
	game.get_node("NPC_BaSau").deliver_fish_sauce()
	game.get_node("UI").close_dialogue()
	await _wait(0.4)
	_check(inventory.get_item_quantity("phieu_giao_hang") == 1 and wallet.get_balance() == 10000, "both fish sauce rewards")
	inventory.add_item("tra_da", 5)
	inventory.add_item("banh_bao", 2)
	inventory.add_item("nuoc_mia", 3)
	inventory.add_item("trai_cay", 2)
	_check(not inventory.can_add_item("banh_trung_thu"), "full hotbar")
	_check(await game.area_manager.teleport_player(Vector2(112,534)), "house door")
	await _wait(0.25)
	await _key(KEY_E)
	await _wait(0.7)
	await _key(KEY_I)
	_check(screen.is_inventory_open() and screen._carry_slots.size() == 5 and screen._inventory_slots.size() == 14, "home grids")
	await _drag(screen._carry_slots[1], screen._inventory_slots[0], true)
	_check(inventory.get_item_quantity("tra_da") == 2 and inventory.slots[5].get("quantity") == 3, "split in half")
	await _drag(screen._carry_slots[0], screen._carry_slots[4], false)
	_check(inventory.slots[4].item_id == "phieu_giao_hang", "swap hotbar")
	await _wait(0.2)
	await _shot("bag")
	await _drag(screen._inventory_slots[0], screen._carry_slots[1], false)
	_check(inventory.get_item_quantity("tra_da") == 5 and inventory.slots[5].is_empty(), "merge")
	screen._move(4, 18, false)
	_check(not inventory.has_item("phieu_giao_hang"), "ticket can be left home")
	await _key(KEY_ESCAPE)
	_check(save.save_game(), "save in house")
	unload_current_scene()
	_check(save.reload_save(), "read house")
	await _start()
	_check(inventory.slots[18].get("item_id") == "phieu_giao_hang" and not inventory.has_item("phieu_giao_hang"), "Continue never clones a stored ticket")
	await _key(KEY_I)
	screen._move(18, 4, false)
	await _key(KEY_ESCAPE)
	var room: Node = game.area_manager.get_node("Interiors").get("_room")
	game.player.global_position = room.get_node("Exit").global_position
	await _wait(0.2)
	await _key(KEY_E)
	await _wait(0.8)
	_check(not game.area_manager.is_player_indoors(), "exit home")
	_check(await game.area_manager.teleport_player(Vector2(320,304)), "open street")
	await _wait(0.2)


func _delivery() -> void:
	var DELIVERY: GDScript = life.delivery.get_script()
	_check(DELIVERY.quote("banh_bao",500,360).total == 9600, "base rate")
	_check(DELIVERY.quote("banh_bao",1200,1080).total == 11200, "evening rate")
	_check(DELIVERY.quote("banh_bao",2010,1320).total == 12800, "night cap")
	game.world_clock.restore_minutes(1350)
	wallet.restore_balance(50000)
	life.spend_energy(60)
	await _key(KEY_5)
	await _wait(1.0)
	_check(life._current == "order", "number 5 opens the ticket")
	await _shot("order")
	await _key(KEY_ESCAPE)
	_check(life.state.delivery_day == 0 and wallet.get_balance() == 50000, "closing is free")
	await _key(KEY_5)
	await _wait(1)
	var price: Dictionary = life.delivery._price()
	life.delivery._confirm()
	life.delivery._confirm()
	_check(wallet.get_balance() == 50000 - price.total and life.state.delivery_day == 1, "one payment")
	await _wait(1)
	_check(not life.state.order.is_empty() and save.save_game(), "persist in-flight order")
	unload_current_scene()
	_check(save.reload_save(), "read paid order")
	await _start()
	await _wait(price.eta + 1)
	_check(life.delivery.is_interaction_available() and game.interaction_manager.get_prompt_target() == life.delivery, "courier reaches the player")
	await _shot("courier")
	await _key(KEY_E)
	_check(life._current == "receive", "receive with E")
	life.delivery._receive(true)
	await _wait(0.8)
	await _shot("eat")
	await _wait(1.5)
	_check(life.state.energy == 74 and life.state.order.is_empty() and wallet.get_balance() == 50000 - price.total, "eat paid food once")
	await _key(KEY_5)
	_check(life._current == "" and life.action.mode == "", "ticket spent")
	game.world_clock.start_next_day()
	_check(life.delivery.available() and not screen.ticket_used, "daily reset")
	await _key(KEY_1)
	await _wait(1.6)
	_check(life.state.energy == 79 and inventory.get_item_quantity("trai_cay") == 1, "fruit animation restores five")


func _outdoor() -> void:
	_check(life.orchard.benches.size() == 9, "one bench in each region")
	for region: String in life.orchard.benches:
		var pt: Vector2 = life.orchard.benches[region]
		_check(game.area_manager.region_at_world_position(pt) == region and game.area_manager.courier_clear(pt + Vector2(0,16)), "reachable bench " + region)
	var park: Vector2 = life.orchard.benches.cong_vien
	_check(await game.area_manager.teleport_player(park + Vector2(0,16)), "approach park bench")
	await _wait(0.3)
	await _key(KEY_E)
	await _key(KEY_E)
	_check(life.outdoor_rest_left() == 20 and life.state.energy == 79, "interruption before first point is free")
	await _key(KEY_E)
	await _wait(2.55)
	await _shot("rest")
	await _key(KEY_E)
	_check(life.outdoor_rest_left() == 15 and life.state.energy == 84, "partial rest keeps the other 15 points")
	_check(not game.area_manager._map_data.rest_used, "bench markers stay active after partial rest")
	var found := false
	for site: Area2D in life.orchard.trees:
		if site.count == 0 or not await game.area_manager.teleport_player(site.global_position + Vector2(0,7)):
			continue
		await _wait(0.3)
		if game.interaction_manager.get_prompt_target() != site:
			continue
		found = true
		var count: int = site.count
		await _key(KEY_E)
		await _wait(2)
		await _shot("fruit")
		await _key(KEY_ESCAPE)
		_check(site.count == count and life.action.mode == "", "cancel harvest")
		await _key(KEY_E)
		await _wait(6.65)
		_check(site.count == count and site.progress > 0.9, "seven-second progress")
		await _wait(0.5)
		_check(site.count == count-1 and inventory.get_item_quantity("trai_cay") == 2, "harvest once")
		if life._current == "caught":
			await _key(KEY_ESCAPE)
		break
	_check(found, "reachable fruit")
	wallet.restore_balance(2000)
	life.state.reputation_bonus = 10
	life.orchard.apply_fine(100)
	_check(wallet.get_balance() == 0 and life.reputation() == 5, "cap cash and reduce reputation")
	life._open_panel("caught")
	await _wait(0.3)
	await _shot("fine")
	life._close_panel()


func _saved_harvest() -> void:
	var benches: Dictionary = life.orchard.benches.duplicate()
	var picked: Dictionary = life.state.picked.duplicate()
	var fines: int = life.state.fines
	_check(save.save_game(), "save picked tree")
	unload_current_scene()
	_check(save.reload_save(), "read picked tree")
	await _start()
	_check(life.orchard.benches == benches, "keep seats")
	_check(life.state.picked == picked, "keep harvest %s vs %s" % [life.state.picked, picked])
	_check(life.state.fines == fines, "keep fines")
	_check(life.outdoor_rest_left() == 15 and life.state.energy == 84, "Continue keeps the remaining daily points")
	var market: Vector2 = life.orchard.benches.cho
	# At the western market seat, the parcel stand is only 8 px to the south.
	_check(await game.area_manager.teleport_player(market - Vector2(0,7)), "change benches after Continue")
	game.player.set_facing("up")
	await _wait(0.3)
	_check(game.interaction_manager.prompt_text.text.begins_with("Ngồi nghỉ"), "face the market seat at %s" % market)
	await _key(KEY_E)
	await _wait(7.6)
	_check(life.state.energy == 99 and life.action.mode == "sit", "remain seated after using the remaining allowance")
	_check(not life.outdoor_rest_available() and game.area_manager._map_data.rest_used, "spent allowance disables recovery")
	await _key(KEY_ESCAPE)
	game.world_clock.start_next_day()
	_check(life.state.picked.is_empty() and life.outdoor_rest_left() == 20 and not game.area_manager._map_data.rest_used, "new day resets harvest and rest")
	await _key(KEY_E)
	await _wait(0.6)
	_check(life.state.energy == 100 and life.outdoor_rest_left() == 19 and not life.outdoor_rest_available(), "full energy saves unused points")
	await _key(KEY_ESCAPE)
	life.spend_energy(1)
	wallet.restore_balance(50000)
	await _key(KEY_5)
	await _wait(1)
	life.delivery._select("tra_da")
	life.delivery._confirm()
	_check(await game.area_manager.teleport_player(Vector2(1712, 157)), "change region after paying")
	await _wait(32)
	_check(life.delivery.is_interaction_available() and game.player.global_position.distance_to(life.delivery.global_position) <= 35, "courier redirects to current region")
	await _key(KEY_E)
	life.delivery._receive(false)
	_check(inventory.get_item_quantity("tra_da") == 6 and life.state.order.is_empty(), "put delivered drink in stack")
	_check(save.save_game(), "save received order")
	game.world_clock.start_next_day()
	_check(await game.area_manager.teleport_player(Vector2(112,534)), "return to house")
	await _wait(0.3)
	await _key(KEY_E)
	await _wait(0.8)
	_check(game.area_manager.is_player_indoors(), "order from inside")
	await _key(KEY_5)
	await _wait(1)
	life.delivery._select("nuoc_mia")
	life.delivery._confirm()
	await _wait(31)
	_check(life.delivery.is_interaction_available() and not life.delivery.is_visible_in_tree(), "courier waits outside")
	var exit: Marker2D = game.area_manager.get_node("Interiors").get("_room").get_node("Exit")
	game.player.global_position = exit.global_position
	await _wait(0.2)
	await _key(KEY_E)
	await _wait(1.0)
	_check(life.delivery.is_visible_in_tree() and game.player.global_position.distance_to(life.delivery.global_position) <= 36, "meet the courier on leaving home")


func _check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		push_error("V5: " + why)
