extends "res://tests/main_story_smoke.gd"

const DB = preload("res://scripts/item_database.gd")
const PHO = preload("res://scripts/pho_state.gd")
var folder: String
var life: Node
var inv: Node
var wallet: Node


func _run() -> void:
	folder = OS.get_environment("MYHOMETOWN_STORY_TEST_ROOT").replace("\\", "/")
	if not folder.get_file().begins_with("story-test-") or not ProjectSettings.globalize_path("user://").replace("\\", "/").begins_with(folder + "/") or FileAccess.file_exists(SAVE):
		quit(2)
		return
	create_timer(200).timeout.connect(func() -> void: quit(2))
	_save = root.get_node("SaveManager")
	_quests = root.get_node("QuestManager")
	inv = root.get_node("InventoryManager")
	wallet = root.get_node("WalletManager")
	await _menu()
	current_scene.new_game_button.pressed.emit()
	await scene_changed
	await _bind_game()
	life = _game.player.life_rpg
	await _test()
	unload_current_scene()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	print("Pho smoke failures: ", _failures)
	quit(int(_failures > 0))


func _shot(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await _wait(0.22)
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(folder.path_join(label + ".png")) == OK, "shot")


func _visit_pho(id: String) -> void:
	var point: Area2D = life.pho.points[id]
	var at: Vector2 = point.global_position
	_check(point.is_visible_in_tree(), id + " visible")
	var pos: Vector2 = at + Vector2(0,20)
	_check(await _area.teleport_player(pos), "walkable approach to " + id)
	_game.player.set_facing("up")
	await _wait(0.3)
	_check(_game.interaction_manager.get_prompt_target() == point, "E selects " + id + " at " + str(_game.player.global_position))
	await _shot(id)
	await _key(KEY_E)


func _click(label: String) -> void:
	for b: Button in life._panel._actions.find_children("*","Button",true,false):
		if b.text.begins_with(label) and not b.disabled:
			b.pressed.emit()
			return
	_check(false, "Missing action " + label + " in " + life._current)


func _advance(stop: String) -> void:
	for i in 100:
		var step: Dictionary = _state.current().steps[0]
		if step.id == stop:
			return
		var option: String = step.get("answer", step.options[0].id if step.has("options") else "")
		if not _state.finish(step.id, option):
			_check(false, step.id)
			return


func _test() -> void:
	for base: String in DB.BOWLS:
		for bits: int in 64:
			var pack := DB.pack_bowl(base, bits)
			_check(DB.bowl_base(pack) == base and DB.options_for(pack) == bits and DB.get_definition(pack).max_stack == 1, pack)
	_check(PHO.valid_order({"item":"banh_bao","remaining":6}), "Legacy ticket")
	_check(not PHO.valid_order({"shop":"nam","paid":23000,"item":"pho_tai_64"}), "Reject unknown options")
	_check(not life.pho.unlocked(), "Ingredients locked before market")
	var fixture: Dictionary = _quests.get_save_data()
	for core: Dictionary in fixture.quests.values():
		core.status = 3
	_check(_quests.restore_save_data(fixture), "Core prerequisites")
	_advance("recipe_mai")
	_check(life.pho.unlocked(), "Two stalls")
	if not inv.has_item(inv.TICKET):
		inv.add_item(inv.TICKET)
	wallet.restore_balance(100000)
	_game.world_clock.restore_minutes(640)
	await _visit_pho("pho_shop")
	await _shot("intro")
	_click("Tô phở chín")
	_check(not life.state.pho.flags.has("welcome"), "Can postpone the invitation")
	await _key(KEY_ESCAPE)
	life.spend_energy(70)
	await _key(KEY_E)
	_click("Tô phở chín")
	_click("Hành vừa")
	_click("Dùng tại quán")
	await _wait(1.0)
	await _shot("dine")
	await _wait(4.2)
	_check(life.state.energy == 85 and life.state.pho.bowls == 1 and wallet.get_balance() == 100000, "Free first serving")
	await _key(KEY_E)
	_click("Nhận việc")
	await _shot("quest")
	await _key(KEY_ESCAPE)
	await _key(KEY_J)
	_press("Nồi nước dùng")
	_press("Ghim · Cô Hạnh")
	_check(_area._map_data.waypoint == life.pho.points.pho_spices.global_position, "Pin ingredients")
	for id: String in ["pho_ginger","pho_spices"]:
		await _visit_pho(id)
		_click("Nhận phần")
	_check(life.state.pho.basket.size() == 2 and not inv.has_item("rau_thom"), "Separate prepaid basket")
	await _continue()
	life = _game.player.life_rpg
	_check(not life.pho.points.pho_spices.visible and life.state.pho.basket.size() == 2, "Partial basket after Continue")
	await _visit_pho("pho_onion")
	await _key(KEY_ESCAPE)
	_check(life.state.pho.basket.size() == 2, "Harvest cancelled")
	await _key(KEY_E)
	await _wait(2.2)
	await _visit_pho("pho_cilantro")
	await _wait(2.2)
	_check(life.state.pho.basket.size() == 4, "Both herbs")
	if _failures:
		return
	await _deliver()
	if _failures:
		return
	await _visit_pho("pho_shop")
	_click("Phụ bác")
	_click("Rang")
	_check(life.state.pho.cooking == 0, "Retry wrong step")
	_click("Nướng")
	await _key(KEY_ESCAPE)
	await _continue()
	life = _game.player.life_rpg
	await _key(KEY_E)
	_click("Phụ bác")
	await _shot("cook")
	_click("Rang")
	_click("Rắc")
	_check(life.state.pho.done() and life.state.pho.flags.has("festival"), "Stall invited")
	await _key(KEY_ESCAPE)
	_advance("start_festival")
	_prepare_party(0)
	await _point("festival")
	_press("Xem Bảng Chuẩn bị")
	_press("Đã đủ mọi thứ")
	_press("Khai hội ngay")
	_check(_story.film != null, "Party opens")
	var stages: Array[int] = []
	while _story.film != null:
		if _story.film.stage == 5 and _story.film.photo.scene.countdown < 0:
			await _key(KEY_SPACE)
		var i: int = _story.film.stage
		if i in [1,5] and i not in stages and _story.film.elapsed > 1.0:
			stages.append(i)
			_check(_story.yard.has_node("BacNam"), "Bác Năm appears in stage %d" % i)
			await _shot("banquet" if i == 1 else "group")
		await process_frame
	_check(stages == [1,5] and _quests.festival.party_done, "Dinner and photo")
	_check(_state.finish("join_festival","share") and _state.finish("closing"), "After the party")
	await _continue()
	life = _game.player.life_rpg
	_check(life.state.pho.flags.has("festival") and life.state.pho.done(), "Recipe and invitation survive Continue")
	await _visit_pho("pho_shop")
	_click("Đưa bác xem")
	_check(life.pho.message.contains("ghế"), "Photo conversation")
	_click("Nhường Tuấn")
	_check(life.pho.message.contains("không ăn hành"), "Ending remembers the order")
	_click("Gọi món")
	_click("Như mọi khi")
	_check(life.pho.menu.product() == "pho_tai_49", "Repeat order")
	await _key(KEY_ESCAPE)
	await _regular()


func _regular() -> void:
	var cash: int = wallet.get_balance()
	# A cat visiting the first meal can already have used today's encounter.
	_game.world_clock.start_next_day()
	_area._street_weather._rain = 0.8
	_area._street_weather._rain_goal = 0.8
	for n in 20:
		life.pho._rng.seed = n
		if life.pho._encounter() == "rain":
			life.pho._rng.seed = n
			break
	await _key(KEY_E)
	_click("Tô phở chín")
	_click("Dùng tại quán")
	_check(life.pho.guest == "rain", "Tuấn visits on a new rainy day")
	await _wait(2.5)
	await _shot("rain")
	await _wait(2.8)
	_check(life.state.pho.bowls == 3 and life.state.pho.flags.has("reward") and wallet.get_balance() == cash, "Claim cooking meal once")
	_check(_activities.memories.book.has("pho_rain"), "Rain encounter photographed")
	life.spend_energy(90)
	life.state.pho.served("pho_tai")
	await _key(KEY_E)
	_click("Gọi món")
	_click("Phở chín")
	_check(life.pho.menu.discount() == 2000 and life.pho.menu.product() == "pho_chin_16", "Gift on fifth bowl")
	_click("Dùng tại quán")
	await _wait(5.25)
	_check(wallet.get_balance() == cash - 15000 and life.state.energy == 71 and life.state.pho.bowls == 5, "Charged for bowl only")
	_check(_save.save_game(), "Save last conversation")
	await _continue()
	life = _game.player.life_rpg
	_check(life.state.pho.flags.has("ending") and life.pho._invitation().is_empty(), "No duplicate welcome or cooking gift")
	life.state.pho.served("quay")
	life.state.pho.served("tra_da")
	_check(life.state.pho.bowls == 5, "Sides alone do not count as bowls")
	for i in 4:
		life.state.pho.served("pho_tai")
	cash = wallet.get_balance()
	await _key(KEY_E)
	_click("Nghe chuyện nồi")
	_check(life.pho.message.contains("xôi đậu xanh"), "Regular's story")
	_click("Tô phở chín")
	_click("Dùng tại quán")
	await _wait(5.25)
	_check(life.state.pho.bowls == 10 and wallet.get_balance() == cash and life.pho._invitation().is_empty(), "Tenth bowl invitation used once")


func _deliver() -> void:
	life.spend_energy(85)
	var key := KEY_1
	for i in 5:
		if inv.slots[i].get("item_id") == inv.TICKET:
			key = KEY_1 + i as Key
	await _key(key)
	await _wait(1.0)
	_click("Chọn quán phở")
	await _shot("menu")
	_click("Phở tái")
	_click("Quẩy")
	_click("Trà +")
	await _shot("bill")
	var id: String = life.pho.menu.product()
	var price: Dictionary = life.delivery._price()
	_check(id == "pho_tai_49" and DB.get_definition(id).energy == 83 and life.delivery.quote(id,800,660).total == 28750, "Full set quote")
	var cash: int = wallet.get_balance()
	wallet.restore_balance(0)
	life.delivery._confirm()
	_check(life.state.order.is_empty() and life.state.delivery_day == 0, "No money no charge")
	wallet.restore_balance(cash)
	_click("Đặt giao")
	_check(wallet.get_balance() == cash - price.total and life.state.order.item == id, "Charge once")
	await _continue()
	life = _game.player.life_rpg
	_check(life.state.order.get("shop") == "nam" and life.state.order.paid == price.total, "Reload paid order")
	await _wait(0.2)
	_check(_area._map_data.courier == life.pho.counter(), "Courier starts from the saved restaurant")
	await _wait(32)
	await _shot("courier")
	await _key(KEY_E)
	await _shot("receive")
	_click("Cất vào")
	_check(inv.has_item(id) and life.state.order.is_empty() and not life.delivery.available(), "One packed slot, shared daily limit")
	_check(life.state.pho.bowls == 2 and _activities.memories.book.has("pho_field"), "Delivery counts once and records field")
	await _continue()
	life = _game.player.life_rpg
	_check(inv.has_item(id) and life.state.pho.favorite == id, "Stored flavor")
	for i in 5:
		if inv.slots[i].get("item_id") == id:
			await _key(KEY_1 + i as Key)
			break
	await _wait(2.2)
	_check(life.state.energy == 83 and not inv.has_item(id) and life.state.pho.bowls == 2, "Consume packed bowl only once")
