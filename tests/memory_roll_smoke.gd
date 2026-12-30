extends "res://tests/main_story_smoke.gd"

const BOOK = preload("res://scripts/memory_book.gd")
var graphical := false


func _run() -> void:
	var profile := OS.get_environment("MYHOMETOWN_STORY_TEST_ROOT").replace("\\", "/")
	var directory := ProjectSettings.globalize_path("user://").replace("\\", "/")
	if not profile.get_file().begins_with("story-test-") or not directory.begins_with(profile + "/") or FileAccess.file_exists(SAVE):
		quit(2)
		return
	_check_selection()
	graphical = DisplayServer.get_name() != "headless"
	_save = root.get_node("SaveManager")
	_quests = root.get_node("QuestManager")
	change_scene_to_file(MENU)
	await scene_changed
	if OS.get_cmdline_user_args().has("--compare"):
		seed(2712) # Same lost-wallet schedule for both new games.
	current_scene.new_game_button.pressed.emit()
	await scene_changed
	await _bind_game()
	if OS.get_cmdline_user_args().has("--compare"):
		await _compare_routes()
		await _finish_test()
		return
	await _open_book(0)
	await _shot("empty")
	await _back()
	await _advance_until("meet_tuan")
	_check(_activities.memories.book.rows.size() == 1, "Bread delivery and quest dialogue are not casual encounters")
	await _open_book(1)
	await _shot("first")
	await _back()
	await _talk("NPC_CoLan")
	await _advance_until("park_tuan")
	await _wait(0.3)
	var book: BOOK = _activities.memories.book
	_check(book.has("visit_lan") and book.has("meet_tuan"), "Return visit and meeting recorded")
	_check(_save.save_game(), "Normal save with memories")
	await _continue()
	book = _activities.memories.book
	_check(book.rows.size() == 3, "Three memories survive Continue")
	await _check_roll()
	if not OS.get_cmdline_user_args().has("--quick"):
		await _advance_until("market_arrival")
		_check(book.has("cat") and not book.has("visit_tu"), "Reward is not a second visit")
		await _npc("NPC_BacTu")
		# The returned cat can stand between Bác Tư and the player.
		_game.get_node("NPC_BacTu").start_finished_conversation()
		await _finish_dialogue()
		_game.world_clock.restore_minutes(540)
		root.get_node("WalletManager").add_money(30000)
		await _npc("NPC_CoHoa")
		var shop: Control = _game.get_node("UI/ScreenUI/ShopWindow")
		shop.open_shop()
		_check(shop.visible and shop.purchase_item("banh_bao"), "Successful snack purchase")
		shop.close_shop()
		_check(book.has("snack") and book.has("visit_tu"), "Three distinct casual interactions")
		_game.player.life_rpg.state.add_reputation(50)
		await _advance_until("")
		await _wait(0.5)
		_check(book.rows.size() == 13 and book.has("lantern_parade") and book.has("group_photo"), "Full journey without fishing")
		var saved: Dictionary = book.snapshot().duplicate(true)
		_check(_save.save_game(), "Save complete journey")
		await _continue()
		book = _activities.memories.book
		_check(book.rows.size() == saved.rows.size() and book.folder == saved.folder, "Restored completed album")
		await _check_roll()
		if graphical:
			# Only the disposable profile created above contains these photos.
			var bad := FileAccess.open(book.path(book.rows[0]), FileAccess.WRITE)
			bad.store_string("invalid")
			bad.close()
			await _open_book(13)
			_check(_activities._roll.pages[0].note.text == "Minh họa", "Bad PNG falls back without losing progress")
			await _back()
		var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		old.life.erase("memory_book")
		await _continue(JSON.stringify(old))
		_check(_activities.memories.book.rows.size() == 10, "Old save restores only confirmed milestones")
		await _open_book(10)
		await _shot("illustrated")
		await _back()
	await _finish_test()


func _finish_test() -> void:
	await _menu()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	print("Memory roll smoke failures: ", _failures)
	quit(1 if _failures else 0)


func _compare_routes() -> void:
	# The second run follows the same scripted route, with the observer disconnected.
	var recorded := await _route_result()
	var first: BOOK = _activities.memories.book
	_check(first.has("group_photo"), "Recorded route reaches the closing photo")
	await _menu()
	seed(2712)
	current_scene._load_game(true)
	await scene_changed
	await _bind_game()
	var observer: Node = _activities.memories
	_check(observer.book.rows.is_empty() and observer.book.folder != first.folder, "New game has a separate book")
	_quests.story.changed.disconnect(observer._changed)
	_quests.festival.changed.disconnect(observer._changed)
	_quests.quest_updated.disconnect(observer._quest_updated)
	_game.player.life_rpg.memory_event.disconnect(observer._event)
	var baseline := await _route_result()
	_check(observer.book.rows.is_empty(), "Baseline wrote no memories")
	for key: String in baseline:
		_check(recorded[key] == baseline[key], "Recording preserves " + key)
		if key == "quests" and recorded[key] != baseline[key]:
			for section: String in baseline[key]:
				if recorded[key].get(section) != baseline[key][section]:
					print("Different section ", section, " ", recorded[key].get(section), " vs ", baseline[key][section])


func _route_result() -> Dictionary:
	await _advance_until("")
	var inv: Node = root.get_node("InventoryManager")
	return {
		"quests": _quests.get_save_data().duplicate(true),
		"wallet": root.get_node("WalletManager").get_balance(),
		"inventory": inv.get_all_items().duplicate(true),
		"reputation": _game.player.life_rpg.reputation(),
	}


func _check_selection() -> void:
	var sets := {}
	for trial in 32:
		var book := BOOK.new()
		book.rng.seed = trial
		book.encounter("visit_lan", "NPC_CoLan", 1)
		_check(book.encounter("visit_lan", "NPC_CoLan", 1).is_empty(), "Ignore repeated visits")
		book.encounter("tea", "NPC_CoLan", 1)
		book.encounter("visit_tu", "NPC_BacTu", 1)
		book.encounter("snack", "NPC_CoHoa", 1)
		book.encounter("sell", "NPC_ChuBay", 1)
		var people: Dictionary = {}
		for row: Dictionary in book.rows:
			people[row.npc] = true
		_check(people.size() == 3 and book.rows.size() == 3, "Prefer three different neighbors")
		sets[str(people.keys())] = true
		book.publish()
		var restored := BOOK.new()
		restored.restore(JSON.parse_string(JSON.stringify(book.snapshot())), [], 1)
		_check(restored.rows.size() == 3 and restored.encounter("tea", "NPC_CoMai", 2).is_empty(), "Published selections stay fixed")
		restored.restore({"version":1, "folder":"../../junk", "rows":[null]}, ["read_welcome"], 1)
		_check(restored.rows.size() == 1 and restored.has("read_welcome"), "Ignore bad metadata")
	_check(sets.size() > 1, "Selection varies by journey")


func _open_book(expected: int) -> void:
	await _key(KEY_K)
	_check(root.gui_get_focus_owner() == _button("Lưu bút khu phố"), "Initial notebook focus")
	await _key(KEY_ENTER)
	await _wait(0.15)
	var roll: Node = _activities._roll
	_check(roll != null and roll.pages.size() == expected, "Expected %d photographs" % expected)
	_check(_game.interaction_manager.is_gameplay_input_locked(), "Roll holds notebook lock")


func _back() -> void:
	await _key(KEY_ESCAPE)
	_check(_activities._view == "collection" and _activities._roll == null, "Escape returns to notebook")
	_check(root.gui_get_focus_owner() == _button("Lưu bút khu phố"), "Focus returns to roll button")
	await _key(KEY_ESCAPE)
	_check(not _game.interaction_manager.is_gameplay_input_locked(), "Leaving notebook releases input")


func _check_roll() -> void:
	var book: BOOK = _activities.memories.book
	var story_before: Dictionary = _quests.get_save_data().duplicate(true)
	var before := FileAccess.get_file_as_string(SAVE)
	var minute: int = _game.world_clock.get_minutes()
	if graphical:
		for row: Dictionary in book.rows:
			_check(FileAccess.file_exists(book.path(row)), "PNG exists: " + row.key)
	var expected := book.rows.size()
	if not graphical:
		expected = book.rows.filter(func(entry: Dictionary) -> bool: return not entry.has("npc")).size()
	await _open_book(expected)
	var roll: Node = _activities._roll
	_check(roll.playing, "Automatic playback")
	await _shot("start")
	for frame in 120:
		roll._advance(1.0 / 60)
	_check(roll.offset > 0 and roll.offset < 30, "Intro followed by continuous scrolling")
	await _key(KEY_SPACE)
	_check(not roll.playing, "Pause")
	var paused_at: float = roll.offset
	await _wait(0.15)
	_check(roll.offset == paused_at, "Pause keeps position")
	await _key(KEY_DOWN)
	_check(roll.offset > 0 and not roll.playing, "Step to next photo")
	await _key(KEY_DOWN)
	await _shot("scroll")
	await _pad(JOY_BUTTON_A)
	_check(roll.playing, "Controller resumes the roll")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	_check(not roll.playing, "Controller can seek")
	await _key(KEY_HOME)
	_check(roll.playing and roll.offset == 0, "Start again")
	if graphical and roll.pages.size() > 4:
		for i in roll.pages.size():
			roll._seek(roll.pages[i].center - 163, false)
			await _shot("photo_" + str(i))
	roll._seek(roll.limit - 0.1, true)
	roll._advance(0.04)
	_check(not roll.playing and roll.offset == roll.limit, "Last picture stays in frame")
	await _shot("end")
	_check(_game.world_clock.get_minutes() == minute, "Clock does not advance")
	_check(_quests.get_save_data() == story_before and FileAccess.get_file_as_string(SAVE) == before, "Playback never mutates quests or writes save")
	await _back()


func _pad(number: JoyButton) -> void:
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = number
		event.pressed = down
		Input.parse_input_event(event)
		await _wait(0.06)


func _shot(label: String) -> void:
	if not graphical:
		return
	await RenderingServer.frame_post_draw
	var path := "user://" + label + ".png"
	_check(root.get_texture().get_image().save_png(path) == OK, "Capture " + label)
	print("Memory roll screenshot ", ProjectSettings.globalize_path(path))
