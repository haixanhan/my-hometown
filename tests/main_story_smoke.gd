extends SceneTree

const MENU := "res://MainMenu.tscn"
const SAVE := "user://savegame.json"
const BREAD := "deliver_bread"
const CAT := "find_lost_cat"
const SAUCE := "buy_fish_sauce"
const LIFE = preload("res://scripts/life_state.gd")
const ADDED_MARKET_STEPS := [
	"market_leaves", "market_steamer", "market_tray_one", "market_tray_two", "market_tray_three", "market_guest",
]

var _failures: int = 0
var _game: Node2D
var _area: Node
var _activities: Node
var _story: Node
var _state: RefCounted
var _quests: Node
var _save: Node
var _chapter: int = 0
var _started: int


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var sandbox: String = OS.get_environment("MYHOMETOWN_STORY_TEST_ROOT").replace("\\", "/").trim_suffix("/")
	var directory: String = ProjectSettings.globalize_path("user://").replace("\\", "/")
	if not sandbox.contains("story-test-") or not directory.begins_with(sandbox + "/"):
		push_error("Main story smoke requires an isolated save directory.")
		quit(2)
		return
	create_timer(420.0).timeout.connect(func() -> void:
		push_error("Main story smoke timed out.")
		quit(2)
	)
	_save = root.get_node("SaveManager")
	_quests = root.get_node("QuestManager")
	change_scene_to_file(MENU)
	await scene_changed
	_started = Time.get_ticks_msec()
	current_scene.new_game_button.pressed.emit()
	await scene_changed
	await _bind_game()
	if not is_instance_valid(_story):
		quit(2)
		return
	_check(_state.quests.size() == 12, "Loaded all 12 story quests.")
	_check(_game.quest_hud.visible, "The HUD advertises the first story objective.")
	await _key(KEY_J)
	_press("Cốt truyện")
	_press("Ghim · Bảng chào")
	_check(_activities._tracked_marker().get("id") == "story_01", "The journal pins a story objective on the world map.")
	var all_steps: Array = []
	for quest: Dictionary in _state.quests:
		for stage: Dictionary in quest["stages"]:
			all_steps.append_array(stage.get("steps", []))
	for step: Dictionary in all_steps:
		var point: Area2D = _story.points[step["target"]]
		_check(point.global_position.is_finite(), "Story point is on terrain: " + step["target"])

	await _advance_until("meet_lan")
	await _key(KEY_J)
	_press("Cốt truyện")
	_press("Ghim · Góc bếp Bà Sáu")
	var pinned: Vector2 = _story.points["sau"].global_position
	_check(_game.quest_hud.quest_objective.text == "Bếp nhà Bà Sáu", "The HUD shows the chosen parallel objective.")
	_check(_quests.start_quest(BREAD), "Set up an active core quest competing for the minimap.")
	var map_data: RefCounted = _area.get("_map_data")
	var competing: Vector2 = _area.npc_map_position("NPC_KhachHang")
	_check(map_data.primary_quest_position(map_data.quest_markers(), competing) == pinned,
		"The minimap favors the expressly pinned story goal over the latest core quest.")
	_quests.reset_quest(BREAD)
	var before: Dictionary = _state.capture()
	await _continue()
	_check(_state.capture() == before and _state.current()["quest"]["id"] == "story_01", "Continue restores the first journal checkpoint.")
	_check(_activities._tracked_marker().get("position") == _story.points["sau"].global_position, "Continue restores the specific pinned story point.")
	await _advance_until("help_greens")
	await _point("greens")
	_press("Đặt rau thơm vào giỏ thấp")
	_check(not _state.did("help_greens"), "Sorting the produce into the wrong basket is reversible.")
	_press("Đặt rau thơm vào rổ nhỏ")
	_check(_story.points["greens"].variant, "The sorted basket remains visible after the task.")
	await _advance_until("choose_recipe")
	await _key(KEY_K)
	_press("Ghi chép công thức")
	_check(_detail().contains("Cô Mai") and _detail().contains("Cô Hạnh"), "Both recipe clues are available in K.")
	await _key(KEY_ESCAPE)
	await _point("market_desk")
	_press("Canh rau thơm")
	_check(not _state.did("choose_recipe") and _activities.get("_selected") == "market_desk", "An incorrect recipe gives feedback and allows retry.")
	_press("Xôi đậu xanh")
	await _advance_until("market_tray_one")
	await _point("market_desk")
	_press("Xôi · 0")
	_press("Gửi khay")
	_check(not _state.did("market_tray_one") and _detail().contains("xem lại lượng"), "A tray with the wrong quantities can be corrected.")
	_press("Xếp lại khay")
	_fill_tray([1, 2, 1])
	await _continue()
	_check(_state.did("market_tray_one") and not _state.did("market_tray_two"), "Continue resumes at the next tray.")
	_check(_story.points["market_desk"].get("_sample_count") == 1, "The first prepared tray is visible after Continue.")
	await _advance_until("market_demo")
	_check(_save.save_game(), "Save the market sign checkpoint.")
	var market_checkpoint: String = FileAccess.get_file_as_string(SAVE)
	await _advance_until("market_guest")
	await _point("market_bench")
	_check(_detail().contains("múc cho cả sân"), "The customer responds to the story on the sign.")
	_press("Hẹn nhận ảnh ở quầy")
	await _continue(market_checkpoint)
	await _point("market_desk")
	_press("Ghi món và nguyên liệu")
	await _point("market_bench")
	_check(_detail().contains("Vị đậu này"), "The ingredient sign gives the customer a different line.")
	_press("Hẹn nhận ảnh ở quầy")
	await _advance_until("photo_school")
	_check(_save.save_game(), "The acquired photo has been saved.")
	await _check_market_migration()
	await _key(KEY_K)
	_press("Tấm ảnh cũ")
	_check(_activities.get("_view") == "story_document", "The photo can be opened from the collection.")
	await _key(KEY_ESCAPE)
	await _advance_until("letter_garden")
	_check(_save.save_game(), "The letter choice can be saved.")
	var letter_checkpoint: String = FileAccess.get_file_as_string(SAVE)
	await _advance_until("theme")
	_check(_state.did("letter_garden") and _story.points["shared_yard"].variant, "The garden route restores the courtyard.")
	await _continue()
	_check(_story.points["shared_yard"].variant, "Continue restores the courtyard display.")
	var validated: Dictionary = _quests.get_save_data()
	validated["main_story"]["responses"]["closing"] = ""
	_check(not _quests.can_restore_save_data(validated), "An out-of-order closing flag is rejected.")
	await _advance_until("", "kitchen")
	_check_ending("kitchen")
	await _continue()
	_check_ending("kitchen")

	await _continue(letter_checkpoint)
	await _advance_until("", "games")
	_check(_state.did("letter_river") and not _state.did("letter_garden"), "The riverside route also reaches the ending.")
	_check_ending("games")
	await _continue()
	_check_ending("games")
	await _point("tuan")
	_check(_activities.get("_view") == "story_point" and _state.current().is_empty(), "Tuấn can reopen the ending.")
	_press("Tiếp tục chơi")
	_check(not _game.interaction_manager.is_gameplay_input_locked(), "Ending returns control to the player.")

	var prior: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	prior["quests"].erase("main_story")
	await _continue(JSON.stringify(prior))
	_check(_state.current()["quest"]["id"] == "story_01" and _quests.get_quest_status(BREAD) == 3, "An existing v3 save starts the story with legacy completion intact.")
	await _advance_until("meet_tuan")
	_check(_state.current()["quest"]["id"] == "story_02", "A completed core quest is credited without replay.")
	await _menu()
	current_scene.new_game_button.pressed.emit()
	current_scene.confirm_button.pressed.emit()
	await scene_changed
	await _bind_game()
	_check(_state.capture().is_empty() and not _story.points["festival"].visible, "New game resets the story and festival.")
	unload_current_scene()
	await create_timer(0.45).timeout
	print("Main story smoke complete. Failures: ", _failures)
	quit(int(_failures > 0))


func _check_ending(theme: String) -> void:
	_check(_state.current().is_empty() and _state.response("theme") == theme, "Completed story with " + theme)
	var festival: Area2D = _story.points["festival"]
	_check(festival.visible and festival.variant and festival.festival_theme == theme, "Festival art shows " + theme)
	_check(_quests.slice.status("q06") == 0 and _quests.slice.status("q15") == 0, "Side quests are optional.")
	_check(root.get_node("WalletManager").get_balance() == 10000, "Legacy quests paid once, after spending the earlier earnings.")


func _check_market_migration() -> void:
	var fixture: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	var raw: Dictionary = fixture["quests"]["main_story"]
	for step: String in ADDED_MARKET_STEPS:
		raw["responses"].erase(step)
	_check(not _quests.can_restore_save_data(fixture["quests"]), "A current save cannot skip required market steps.")
	raw["version"] = 1
	var old_after_photo: String = JSON.stringify(fixture)
	raw["responses"].erase("take_photo")
	await _continue(JSON.stringify(fixture))
	_check(_state.did("market_tray_three") and _state.response("market_demo") == "food", "A v1 market sign credits preparation and keeps the choice.")
	_check(_state.current()["steps"][0]["id"] == "market_guest", "A v1 save before the photo can continue at the customer.")
	await _continue(old_after_photo)
	_check(_state.did("market_guest") and _state.did("take_photo"), "A v1 save with the photo credits the customer.")
	_check(_state.current()["quest"]["id"] == "story_07", "A v1 save with the photo continues into Chapter 3.")


func _advance_until(stop: String, theme: String = "kitchen") -> void:
	for index: int in 80:
		var progress: Dictionary = _state.current()
		if progress.is_empty():
			_check(stop.is_empty(), "Reached the requested checkpoint: " + stop)
			return
		var chapter: int = int(progress["quest"]["chapter"])
		if chapter > _chapter:
			_chapter = chapter
			print("Chapter ", chapter, " · smoke elapsed ", (Time.get_ticks_msec() - _started) / 1000.0, " s")
		if progress.has("legacy"):
			await _legacy(progress["legacy"])
			if _quests.get_quest_status(progress["legacy"]) != 3:
				return
			continue
		var step: Dictionary = progress["steps"].front()
		if step["id"] == stop:
			return
		if step["id"] == "letter_garden" and theme == "games":
			step = progress["steps"][1]
		if step["id"] == "prep_flags" and theme == "games" and _state.did("prep_food"):
			step = progress["steps"][1]
		var target: Area2D = _story.points[step["target"]]
		if _activities.get("_selected") != target.id:
			await _point(target.id)
		var button: String = step["action"]
		var options: Array = step.get("options", [])
		if not options.is_empty():
			var chosen: String = step.get("answer", options.front()["id"])
			if step["id"] == "theme":
				chosen = theme
			if step["id"] == "join_festival" and theme == "games":
				chosen = "play"
			for option: Dictionary in options:
				if option["id"] == chosen:
					button = option["label"]
		if step.has("tray"):
			_fill_tray(step["tray"])
		else:
			_press(button)
		if step["id"] == "join_festival" and theme == "games":
			_play_o_an_quan()
		if not _state.did(step["id"]):
			_check(false, "Story advances: " + step["id"])
			return
		if _activities.get("_view") == "story_ending":
			_press("Tiếp tục chơi")
	print("Could not reach checkpoint ", stop)
	_failures += 1


func _legacy(id: String) -> void:
	match id:
		BREAD:
			await _talk("NPC_CoLan")
			await _talk("NPC_KhachHang")
			await _talk("NPC_CoLan")
		CAT:
			await _talk("NPC_BacTu")
			var cat: CharacterBody2D = _game.lost_cat
			await _go(cat.global_position)
			await _key(KEY_E)
			await _finish_dialogue()
			_check(cat.is_following, "The quest cat follows after capture.")
			var neighbor: Area2D = _game.get_node("NPC_BacTu")
			# This corner caught the following cat on the real walk from the park.
			cat.global_position = Vector2(475, 325)
			await _go(neighbor.position + Vector2(0, 24))
			for frame: int in 180:
				if _quests.get_quest_status(CAT) == 2:
					break
				await physics_frame
			_check(_quests.get_quest_status(CAT) == 2, "The following cat catches up from the blocked corner.")
			await _talk("NPC_BacTu")
		SAUCE:
			await _talk("NPC_BaSau")
			_game.world_clock.restore_minutes(23 * 60)
			var cash: Node = root.get_node("WalletManager")
			_check(cash.get_balance() - _quests.get_fish_sauce_reserve() == 35000, "The core quest reserves its advance.")
			_check(cash.spend_money(35000) and cash.get_balance() == 25000, "The player can spend their earlier earnings before shopping.")
			await _npc("NPC_CoHoa")
			await _key(KEY_E)
			var shop: Control = _game.get_node("UI/ScreenUI/ShopWindow")
			_check(shop.visible and shop.purchase_item("nuoc_mam"), "Night counter honors the fish-sauce quest.")
			_check(cash.get_balance() == 0, "The reserved advance covers the full purchase.")
			shop.close_shop()
			await _talk("NPC_BaSau")
	_check(_quests.get_quest_status(id) == 3, "Completed core quest: " + id)


func _talk(id: String) -> void:
	await _npc(id)
	await _key(KEY_E)
	var dialog: Node = _game.get_node("UI")
	_check(dialog.dialogue_active and dialog.current_speaker == LIFE.NEIGHBORS.get(id, dialog.current_speaker),
		"E opens dialog for %s, speaker was %s" % [id, dialog.current_speaker])
	await _finish_dialogue()


func _finish_dialogue() -> void:
	var dialog: Node = _game.get_node("UI")
	for iteration: int in 18:
		if not dialog.dialogue_active:
			break
		await _key(KEY_E)
		if dialog.closing_dialogue:
			await _wait(0.28)


func _npc(id: String) -> void:
	var position: Vector2 = _area.npc_map_position(id) + Vector2(0, 12)
	var region: String = _area.region_at_world_position(position)
	await _go(_area.nearest_walkable_position(_game.player, position, region))


func _point(id: String) -> void:
	await _go(_story.points[id].global_position)
	await _key(KEY_E)
	_check(_activities.get("_view") == "story_point" and _activities.get("_selected") == id, "E opens story point: " + id)


func _go(position: Vector2) -> void:
	_check(await _area.teleport_player(position), "Reach world position %s." % position)
	await _wait(0.21)


func _press(label: String) -> void:
	for child: Node in _activities.get("_panel").get("_actions").find_children("*", "Button", true, false):
		if child is Button and child.text.begins_with(label) and not child.disabled:
			child.pressed.emit()
			return
	_check(false, "Button is available: " + label)


func _detail() -> String:
	return _activities.get("_panel").get("_description").text


func _fill_tray(amounts: Array) -> void:
	var labels: Array[String] = ["Lá lót", "Xôi", "Đậu"]
	for index: int in labels.size():
		for n: int in int(amounts[index]):
			_press("%s · %d" % [labels[index], n])
	_press("Gửi khay")


func _play_o_an_quan() -> void:
	_press("1 · 0")
	_press("2 · 2")
	_press("Rải sang trái")
	_check(_story.get("_round") == 0, "An incorrect Ô ăn quan move can be retried.")
	for move: Array in [["2 · 2", "phải"], ["5 · 2", "trái"], ["3 · 4", "phải"]]:
		_press(move[0])
		_press("Rải sang " + move[1])
	_press("Trở lại ngày hội")


func _key(key: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = down
		Input.parse_input_event(event)
		await _wait(0.06)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _bind_game() -> void:
	await _wait(0.35)
	_game = current_scene
	_area = _game.get_node_or_null("AreaManager")
	_activities = _game.get_node_or_null("QuestActivities")
	if _activities == null:
		push_error("Story activities were not loaded.")
		quit(2)
		return
	_story = _activities.get_node("MainStory")
	_state = _story.state
	_game.get_node("UI").typewriter_enabled = false


func _menu() -> void:
	change_scene_to_file(MENU)
	await scene_changed


func _continue(checkpoint: String = "") -> void:
	await _menu()
	if not checkpoint.is_empty():
		var file: FileAccess = FileAccess.open(SAVE, FileAccess.WRITE)
		file.store_string(checkpoint)
		file.close()
	current_scene.continue_button.pressed.emit()
	await scene_changed
	await _bind_game()


func _check(condition: bool, description: String) -> void:
	if not condition:
		_failures += 1
		push_error("Main story: " + description)
