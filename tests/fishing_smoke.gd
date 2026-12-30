extends "res://tests/main_story_smoke.gd"
const FISH = preload("res://scripts/fishing_state.gd")
var life: Node
var inv: Node
var rod: Node
var cast_key: Key
var capture := false


func _run() -> void:
	var folder := OS.get_environment("MYHOMETOWN_STORY_TEST_ROOT").replace("\\", "/")
	if not folder.get_file().begins_with("story-test-") or not ProjectSettings.globalize_path("user://").replace("\\", "/").begins_with(folder + "/") or FileAccess.file_exists(SAVE):
		quit(2)
		return
	create_timer(100).timeout.connect(func() -> void: quit(2))
	capture = "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	_save = root.get_node("SaveManager")
	_quests = root.get_node("QuestManager")
	inv = root.get_node("InventoryManager")
	change_scene_to_file(MENU)
	await scene_changed
	current_scene.new_game_button.pressed.emit()
	await scene_changed
	await _bind_game()
	_link()
	_check(not life.fishing.unlocked(), "Fishing stays locked before visiting the market")
	var fixture: Dictionary = _quests.get_save_data()
	for core: Dictionary in fixture.quests.values():
		core.status = 3
	_check(_quests.restore_save_data(fixture), "Core prerequisites")
	_advance("recipe_mai")
	_check(life.fishing.unlocked() and not _state.did("help_fish"), "Any two stalls unlock the offer")
	_game.world_clock.restore_minutes(540)
	await _key(KEY_J)
	_press("Chiếc cần câu cũ")
	_check(life._current == "fish_book", "Optional journal entry")
	await _key(KEY_ESCAPE)
	await _talk("NPC_ChuBay")
	_click("Nhận cần")
	_check(inv.has_item(inv.ROD) and not inv.add_item(inv.ROD), "Only one rod")
	for i in 5:
		if inv.slots[i].get("item_id") == inv.ROD:
			cast_key = KEY_1 + i as Key
	_click("Ghim đầu")
	var slot := int(cast_key) - KEY_1
	_check(inv.move_stack(slot,5) and not inv.has_item(inv.ROD) and not inv.add_item(inv.ROD), "No second rod when stored")
	_check(inv.move_stack(5,slot), "Retrieve the same rod")
	await _key(cast_key)
	_check(rod.phase == "", "No land cast")
	await _go(_area.region_origin("bo_song") + life.fishing.PIER)
	var energy: int = life.state.energy
	life.state.energy = 1
	await _key(cast_key)
	_check(rod.phase == "" and life.state.energy == 1, "Reject low energy")
	life.state.energy = energy
	await _key(cast_key)
	_check(rod.phase == "cast" and life.state.energy == energy - 2, "Hotbar cast spends two energy")
	await _wait(0.65)
	_check(rod.phase == "wait" and rod.wait_time >= 3 and rod.wait_time <= 10, "Bite delay")
	await _shot("pier")
	await _key(KEY_ESCAPE)
	_check(rod.sprite.visible and not _game.interaction_manager.is_gameplay_input_locked(), "Cancel restores control")
	await _key(cast_key)
	await _key(KEY_SPACE)
	_check(rod.phase == "miss", "Early strike")
	await _wait(1.2)
	await _key(cast_key)
	await _wait(rod.wait_time + 0.55)
	_check(rod.phase == "bite", "The bobber sinks")
	await _shot("bite")
	await _key(KEY_SPACE)
	_check(rod.phase == "land" and life.state.fishing.size() == 1, "First catch")
	_check(_activities.memories.book.has("fish"), "First catch enters the roll")
	await _wait(0.55)
	await _shot("catch")
	await _wait(1.25)
	await _go(Vector2(722, -609))
	await _key(cast_key)
	_check(rod.phase == "cast" and _area.get_current_area_id() == "ngoai_o", "Xóm Vườn bridge")
	await _key(KEY_ESCAPE)
	await _go(_area.region_origin("canh_dong") + Vector2(560, 289))
	await _key(cast_key)
	await _wait(0.6)
	_check(rod.phase == "wait", "Rice channel")
	rod.species = 1
	rod.elapsed = rod.wait_time
	await _wait(0.1)
	await _key(KEY_SPACE)
	_check(rod.phase == "pull", "Large fish")
	await _shot("channel")
	for i in 12:
		if rod.phase != "pull":
			break
		await _wait(0.025)
		await _key(KEY_SPACE)
	_check(life.state.fishing.size() == 2, "Feather pressure to land snakehead")
	await _wait(2)
	await _talk("NPC_ChuBay")
	var rep: int = life.reputation()
	_click("Khoe cá")
	life.fishing._show_fish()
	_check(life.reputation() == rep + 2 and life.state.fishing.shown, "Show, keep the fish and reward once")
	_check(not life.fishing._preparing(), "No early donation")
	await _key(KEY_ESCAPE)
	_advance("theme")
	var fish: FISH = life.state.fishing
	fish.record(2)
	for i in 7:
		fish.record(0)
	_check(fish.size() == 10 and not fish.record(0), "Ten in basket")
	energy = life.state.energy
	await _key(cast_key)
	_check(life.state.energy == energy and rod.phase == "", "Full basket spends no energy")
	await _key(KEY_L)
	_click("Giỏ cá")
	await _shot("book")
	await _key(KEY_ESCAPE)
	await _talk("NPC_ChuBay")
	await _shot("vendor")
	rep = life.reputation()
	_click("Góp cá cho mâm cỗ")
	await _shot("gift")
	_click("Góp 1 cá chép")
	life.fishing._give(2)
	_check(life.reputation() == rep + 4 and fish.gift == 4 and fish.size() == 9, "One gift before the celebration")
	_check(not _activities.memories.book.has("sell"), "A contribution is not a sale")
	var wallet: Node = root.get_node("WalletManager")
	var before: int = wallet.get_balance()
	for i in 5:
		_click("Bán 1 cá rô")
	life.fishing._sell(0)
	_check(wallet.get_balance() == before + 10000 and fish.size() == 4, "Five sales per day")
	_check(_activities.memories.book.rows.filter(func(row: Dictionary) -> bool: return row.key == "sell").size() == 1, "Five trades make one memory")
	await _key(KEY_ESCAPE)
	_check(_save.save_game(), "Save basket and contribution")
	await _continue()
	_link()
	fish = life.state.fishing
	_check(fish.gift == 4 and fish.caught == [8,1,1] and fish.size() == 4 and inv.owns_rod(), "Continue")
	_check(fish.remaining(_game.world_clock.get_day()) == 0 and fish.remaining(_game.world_clock.get_day()+1) == 5, "Daily restock")
	var bad := fish.capture()
	bad.basket[0] = 12
	_check(not FISH.valid(bad, 100), "Reject corrupted basket")
	for reward in [2,3,4]:
		var branch := FISH.new()
		for i in [0,0,0,1,1,2]:
			branch.record(i)
		branch.shown = true
		_check(branch.give(reward) and not branch.give(2) and FISH.valid(branch.capture(),1), "Single gift %d" % reward)
	_advance("start_festival")
	_prepare_party(0)
	await _point("festival")
	_press("Xem Bảng Chuẩn bị")
	_press("Đã đủ mọi thứ")
	_press("Khai hội ngay")
	_check(_story.film != null and not life.fishing._preparing(), "Opening closes contributions")
	await _wait(6.35)
	if _story.film != null:
		_check(_story.film._line.text.contains("cậu câu"), "Tuấn remembers the catch")
		await _shot("banquet")
	while _story.film != null:
		if _story.film.stage == 5 and _story.film.photo.scene.countdown < 0:
			await _key(KEY_SPACE)
		await process_frame
	_check(_activities.memories.book.has("fish_dinner") and not _activities.memories.book.has("banquet"), "Fish appears once on the banquet page")
	unload_current_scene()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	print("Fishing smoke failures: ", _failures)
	quit(int(_failures > 0))


func _advance(stop: String) -> void:
	for i in 100:
		var step: Dictionary = _state.current().steps[0]
		if step.id == stop:
			return
		if step.id == "help_fish":
			step = _state.current().steps[1]
		var option: String = step.get("answer", step.options[0].id if step.has("options") else "")
		if not _state.finish(step.id, option):
			_check(false, step.id)
			return


func _link() -> void:
	life = _game.player.life_rpg
	rod = life.fishing.game


func _click(prefix: String) -> void:
	for b: Button in life._panel._actions.find_children("*","Button",true,false):
		if b.text.begins_with(prefix) and not b.disabled:
			b.pressed.emit()
			return
	_check(false, "Missing " + prefix + " on " + life._current)


func _shot(label: String) -> void:
	if not capture:
		return
	await RenderingServer.frame_post_draw
	const OUT := "res://docs/screenshots/fishing/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_check(root.get_texture().get_image().save_png(OUT + label + ".png") == OK, label)
