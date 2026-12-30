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
	_game.interaction_manager._set_input_device(true)
	_check(_game.interaction_manager.key_label.text == "A", "Gamepad interaction hint.")
	_check(_game.quest_hud.quest_objective.text == "Đọc bảng chào khu phố", "Gamepad objective is independent of the nearby action.")
	_game.interaction_manager._set_input_device(false)
	_check(_game.interaction_manager.key_label.text == "E", "Keyboard interaction hint.")
	_check(_game.quest_hud.quest_objective.text == "Đọc bảng chào khu phố", "Keyboard objective is independent of the nearby action.")
	await _key(KEY_J)
	_press("Cốt truyện")
	_check(_detail().contains("tiệm bánh") and _detail().contains("phía đông sân chung"), "Both first stops are explained.")
	await _check_choice_layout()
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
	_check(_game.quest_hud.quest_objective.text == "Chào Cô Lan và Bà Sáu · Xem J", "Both neighbors are named before pinning.")
	_game.interaction_manager._set_input_device(true)
	_check(_game.quest_hud.quest_objective.text.ends_with("Xem LB"), "Gamepad journal hint.")
	_game.interaction_manager._set_input_device(false)
	await _key(KEY_J)
	_press("Cốt truyện")
	_press("Ghim · Góc bếp Bà Sáu")
	var pinned: Vector2 = _story.points["sau"].global_position
	_check(_game.quest_hud.quest_objective.text == "Chào Bà Sáu ở phía đông sân chung", "The HUD shows the chosen parallel objective.")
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
	_check(_game.quest_hud.quest_objective.text == "Chào Bà Sáu ở phía đông sân chung", "Continue restores the pinned instructions.")
	await _advance_until("help_greens")
	_check(_quests.get_story_objective(_state.current()) == "Phụ 2 sạp trong chợ · Xem J", "Name the two-stall choice.")
	await _point("greens")
	_press("Đặt rau thơm vào giỏ thấp")
	_check(not _state.did("help_greens"), "Sorting the produce into the wrong basket is reversible.")
	_press("Đặt rau thơm vào rổ nhỏ")
	_check(_quests.get_story_objective(_state.current()) == "Phụ thêm 1 sạp · Xem J", "Update the count after helping one stall.")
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
	_check(_detail().contains("4 lá · 6 muỗng xôi · 3 muỗng đậu"), "All three orders share the starting supplies.")
	_press("Phần ăn thử")
	await _check_tray_layout()
	_press("Thêm đậu")
	_press("Gửi khay")
	_check(not _state.did("market_tray_three") and _detail().contains("xem lại lượng"), "A tray with the wrong quantities can be corrected.")
	_press("← Chọn phiếu khác")
	_check(_detail().contains("4 lá · 6 muỗng xôi · 3 muỗng đậu"), "Changing orders returns draft ingredients.")
	_press("Phần ăn thử")
	_press("Thêm đậu")
	_press("Bớt đậu")
	_fill_tray([1, 1, 0])
	_check(_detail().contains("3 lá · 5 muỗng xôi · 3 muỗng đậu"), "A successful order consumes its ingredients once.")
	_check(_button("Phần ăn thử") == null, "A served order cannot be sent again.")
	var staged: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	var shuffled_checkpoint: String = JSON.stringify(staged)
	await _continue()
	_check(_state.did("market_tray_three") and not _state.did("market_tray_one"), "Continue keeps an order completed out of the old sequence.")
	_check(_story.points["market_desk"].get("_sample_count") == 1, "The first prepared tray is visible after Continue.")
	var old_responses: Dictionary = staged["quests"]["main_story"]["responses"]
	staged["quests"]["main_story"]["version"] = 2
	old_responses.erase("market_tray_three")
	old_responses["market_tray_one"] = ""
	await _continue(JSON.stringify(staged))
	_check(_state.did("market_tray_one") and not _state.did("market_tray_three"), "An old v2 save retains its sequential tray progress.")
	await _continue(shuffled_checkpoint)
	await _point("market_desk")
	_press("Phần mang về")
	for index: int in 3:
		_press("Thêm đậu")
	_check(_button("Thêm đậu").disabled, "The tray cannot use more than the shared stock.")
	_press("Bớt đậu")
	_press("Bớt đậu")
	_press("Bớt đậu")
	_fill_tray([2, 3, 2])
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
	await _check_photo_route()
	_check(_save.save_game(), "The letter choice can be saved.")
	var letter_checkpoint: String = FileAccess.get_file_as_string(SAVE)
	await _check_letter_route("garden", "kitchen")
	await _check_yard()
	var validated: Dictionary = _quests.get_save_data()
	validated["main_story"]["responses"]["closing"] = ""
	_check(not _quests.can_restore_save_data(validated), "An out-of-order closing flag is rejected.")
	var before_theme: String = FileAccess.get_file_as_string(SAVE)
	await _check_festival_route(before_theme, "kitchen")
	await _check_old_festival()
	await _check_festival_route(before_theme, "games")
	await _check_festival_extras(before_theme)

	await _continue(letter_checkpoint)
	await _check_letter_route("river", "games")
	await _advance_until("theme", "games")
	_check(_story.points["shared_yard"].variant, "The riverside route also restores the courtyard.")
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
	_check(not _quests.can_restore_save_data(prior.quests), "Reject an orphaned v3 party flag.")
	# Saves predating the story also predate the festival.
	prior["quests"].erase("festival")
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
	await preload("res://tests/audio_cleanup.gd").drain(self)
	print("Main story smoke complete. Failures: ", _failures)
	quit(int(_failures > 0))


func _check_photo_route() -> void:
	await _key(KEY_K)
	_press("Tấm ảnh cũ")
	_check(_detail().contains("Ba dấu") and _activities.get("_view") == "story_document", "The photo shows the three clues.")
	_press("← Sổ tay")
	_check(_button("Lá thư chưa gửi") == null, "The letter is unavailable before visiting the archive.")
	await _key(KEY_ESCAPE)
	var start: String = FileAccess.get_file_as_string(SAVE)
	await _point("school")
	_press("Đối chiếu vạch phấn")
	await _key(KEY_J)
	_press("Cốt truyện")
	_press("Ghim · Lối xuống cầu gỗ")
	await _continue()
	var river: Area2D = _story.points["river"]
	_check(_state.did("photo_school") and _state.current()["remaining"] == 1, "Continue keeps the first observation.")
	var map: RefCounted = _area.get("_map_data")
	_check(not river.visible and not river.monitoring and map.primary_quest_position(map.quest_markers(), _game.player.position) == river.global_position,
		"The distant photo location is pinned even with its chunk unloaded.")
	await _key(KEY_K)
	_press("Tấm ảnh cũ")
	_check(_detail().contains("Hoa Sen") and not _detail().contains("Cầu gỗ"), "K only shows observed sites.")
	await _key(KEY_ESCAPE)
	await _point("river")
	_press("Ghi dấu ở cầu")
	_check(_state.current()["steps"][0]["id"] == "photo_confirm", "School and bridge lead to Tuấn.")
	await _continue(start)
	await _point("field")
	_press("Ghi dấu ở chòi")
	await _key(KEY_J)
	_press("Cốt truyện")
	_press("Ghim · Sân chờ Hoa Sen")
	await _point("river")
	_press("Ghi dấu ở cầu")
	_check(_state.tracked_target.is_empty() and _story.marker().get("position") == _story.points["tuan_center"].global_position,
		"Completing a different pair replaces the unused photo pin with Tuấn.")
	await _key(KEY_J)
	_press("Cốt truyện")
	_check(_detail().contains("vỉa hè"), "The journal suggests the public crossing while the alley is closed.")
	_press("Ghim · Tuấn")
	await _go(Vector2(224, 984))
	Input.action_press("ui_down")
	await _wait(0.55)
	Input.action_release("ui_down")
	_check(_area.get_current_area_id() == "trung_tam" and _quests.slice.status("q14") == 0,
		"Walk across the public Khu phố to Trung tâm seam without Q14.")
	await _point("tuan_center")
	_check(_detail().contains("Bàu Sen") and _detail().contains("Cầu gỗ"), "Tuấn uses the two observations actually collected.")
	_press("Tay cầu gỗ")
	_check(not _state.did("photo_confirm") and _detail().contains("nan gỗ"), "An incorrect photo match allows a retry.")
	await _check_choice_layout()
	_press("Sân trường Hoa Sen")
	await _advance_until("letter_garden")


func _check_letter_route(route: String, theme: String) -> void:
	await _key(KEY_J)
	_press("Cốt truyện")
	_check(_detail().contains("Không cần quay lại cầu gỗ"), "The bridge clue offers a route without backtracking.")
	_press("Ghim · Đầu Xóm Vườn" if route == "garden" else "Ghim · Lối xuống cầu gỗ")
	await _continue()
	_check(_story.marker().get("position") == _story.points[route].global_position, "Continue keeps the letter pin: " + route)
	await _advance_until("yard_story", theme)
	await _continue()
	_check(_state.did("letter_" + route) and _state.current()["steps"][0]["id"] == "yard_story",
		"Continue keeps the chosen recipient location: " + route)
	await _key(KEY_K)
	_press("Lá thư chưa gửi")
	var expected: String = "Đã trao ở Xóm Vườn" if route == "garden" else "Đã đọc cùng chị"
	_check(_detail().contains(expected) and _state.document_notes("letter").size() == 1, "K remembers one letter route.")
	await _key(KEY_ESCAPE)
	await _point("tuan")
	_check(_detail().contains(expected), "Tuấn remembers where the letter was read.")
	_press("Cùng Tuấn ra góc sân")


func _check_yard() -> void:
	await _point("shared_yard")
	_press("Giữa sân")
	_check(not _story.points["shared_yard"].table_placed and _detail().contains("Quả bóng"), "An obstructed spot can be corrected.")
	await _check_choice_layout()
	_press("Cạnh bồn cây")
	_check(not _state.finish("clear_yard", "planter"), "The table can only be placed once.")
	await _continue()
	var yard: Area2D = _story.points["shared_yard"]
	_check(yard.table_placed and not yard.variant and yard.actionable, "Continue preserves the bare table before setting it.")
	await _advance_until("theme")
	_check(yard.variant and yard.visible, "The garden route restores the courtyard.")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	var story: Dictionary = saved["quests"]["main_story"]
	story["responses"].erase("clear_yard")
	_check(not _quests.can_restore_save_data(saved["quests"]), "A current story cannot skip table placement.")
	for version: int in [2, 1]:
		story["version"] = version
		if version == 1:
			for step: String in ADDED_MARKET_STEPS:
				story["responses"].erase(step)
		await _continue(JSON.stringify(saved))
		_check(_state.did("clear_yard") and _state.current()["steps"][0]["id"] == "theme",
			"Earlier stories keep an already restored courtyard: v%d" % version)
	yard = _story.points["shared_yard"]
	await _go(_story.points["river"].global_position)
	await _wait(2.0)
	_check(not yard.visible and not yard.monitoring and not yard.actionable, "A distant yard unloads.")
	await _go(yard.global_position)
	_check(yard.visible and yard.variant and yard.actionable, "The restored yard returns with its chunk.")
	_check(_save.save_game(), "Save the upgraded story.")
	await _continue()
	_check(_story.points["shared_yard"].variant and _story.points["shared_yard"].visible, "Continue restores the courtyard display.")


func _check_choice_layout() -> void:
	var initial_size: Vector2i = root.size
	var panel: Control = _activities.get("_panel")
	var scroll: ScrollContainer = panel.get("_scroll")
	for size: Vector2i in [Vector2i(640, 360), Vector2i(1280, 720)]:
		root.size = size
		await process_frame
		await process_frame
		await process_frame
		var focused: Control = root.gui_get_focus_owner()
		_check(focused is Button and scroll.is_ancestor_of(focused) and scroll.get_global_rect().encloses(focused.get_global_rect()),
			"A visible choice retains keyboard focus at %s." % size)
		_check(panel.get_global_rect().encloses(panel.get("_close").get_global_rect()), "Close remains on screen at %s." % size)
	root.size = initial_size


func _check_festival_route(checkpoint: String, theme: String) -> void:
	await _continue(checkpoint)
	var kitchen: bool = theme == "kitchen"
	_check(_state.current()["steps"][0]["id"] == "theme", "Both themes begin at the same restored courtyard.")
	await _advance_until("invite_lan", theme)
	await _point("invite_lan")
	_press("Chuyển lời mời cho Cô Lan")
	await _continue()
	var assignment: String = "self_serve" if kitchen else "serve"
	_check(_state.response("theme") == assignment and _state.did("invite_lan") and _state.current()["remaining"] == 1,
		"Continue preserves the theme and first invitation.")
	await _point("invite_sau" if kitchen else "invite_mai")
	_press("Chuyển lời mời cho Bà Sáu" if kitchen else "Chuyển lời mời cho Cô Mai")
	_check(not _state.finish("invite_mai" if kitchen else "invite_sau"), "The guest list closes at two.")
	await _point("flags")
	_press("Xanh lá" if kitchen else "Vàng nắng")
	await _continue()
	var flags: Area2D = _story.points["flags"]
	_check(flags.visible and flags.variant and not flags.actionable and flags.station_layout == ("leaf" if kitchen else "sun"),
		"Continue restores the chosen bunting and prevents duplicate setup.")
	await _key(KEY_J)
	_press("Cốt truyện")
	_check(_detail().contains("Cô Lan") and _detail().contains("cờ xanh lá" if kitchen else "cờ vàng nắng"),
		"The journal lists confirmed guests and the finished station.")
	await _key(KEY_ESCAPE)
	if kitchen:
		await _point("food")
		_press("Ấm trà")
	else:
		await _point("game")
		_press("Một ô")
		_check(not _state.did("prep_game"), "An incorrect practice answer leaves the station open.")
		_press("Ba ô kế tiếp")
	_check(not _story.points["game" if kitchen else "food"].visible, "The unused station is packed away.")
	_check(_quests.get_story_objective(_state.current()).contains("việc còn thiếu"), "Check the board before the festival is ready.")
	await _key(KEY_J)
	_press("Cốt truyện")
	_check(not _detail().contains("fest_14") and _detail().contains("Bảng Chuẩn bị"), "The ending journal names the board.")
	await _check_choice_layout()
	await _key(KEY_ESCAPE)
	_prepare_party(0)
	_check(_quests.get_story_objective(_state.current()) == "Ra sân chung chọn giờ khai hội", "Offer opening time once ready.")
	await _point("festival")
	var minute: int = _game.world_clock.get_minutes()
	var opening: String = "Ngày %d lúc %02d:%02d" % [_game.world_clock.get_day(), minute / 60, minute % 60]
	_check(_detail().contains(opening), "Opening confirmation shows the current day and time.")
	_press("Để lát nữa")
	_check(not _state.did("start_festival") and not _game.interaction_manager.is_gameplay_input_locked(), "Postponing frees input.")
	await _point("festival")
	await _launch_party()
	_check(not _state.finish("start_festival") and not _story.points["festival"].market_basket, "Open once without side quests.")
	await _continue()
	var guests: Dictionary = _story.points["festival"].get("_guests")
	_check(guests["invite_lan"].is_visible_in_tree() and guests["invite_sau"].visible == kitchen
		and guests["invite_mai"].visible != kitchen and not guests["alley"].visible, "Only invited neighbors are in the yard.")
	await _point("festival")
	if kitchen:
		_press("Chia phần xôi")
		_press("Xôi thêm đậu")
		_check(_detail().contains("nghe kỹ") and not _state.did("join_festival"), "A wrong portion is retryable.")
		_press("Nửa đĩa")
		_press("Về sân hội")
		_check(not _game.interaction_manager.is_gameplay_input_locked() and not _state.did("join_festival"), "Leave sharing before the last portion.")
		await _continue()
		_check(_state.current()["steps"][0]["id"] == "join_festival", "Unfinished sharing resumes at the activity choice.")
		await _point("festival")
		_press("Chia phần xôi")
		_check(_detail().contains("Cô Lan"), "A new serving attempt restarts with the first guest.")
		_press("Nửa đĩa")
		_press("Xôi thêm đậu")
		_press("Trở lại ngày hội")
	else:
		_press("Chơi một lượt")
		_press("Về sân hội")
		_check(not _game.interaction_manager.is_gameplay_input_locked() and not _state.did("join_festival"), "Leave practice without claiming it.")
		await _point("festival")
		_press("Chơi một lượt")
		_play_o_an_quan()
	await _point("tuan")
	var before_photo: Dictionary = _state.capture()
	_press("Rủ cả xóm")
	await _check_choice_layout()
	_press("Hẹn giờ")
	_check(_detail().contains("Bà Sáu" if kitchen else "Cô Mai"), "The group photo includes the invited guest.")
	_press("← Trở lại")
	_press("Rủ cả xóm")
	_check(_button("Chụp bóng") == null, "Only the timer remains")
	_press("← Trở lại")
	_check(_state.capture() == before_photo, "Optional photos do not advance or alter the saved story.")
	_press("Xem cảnh kết")
	_check(_detail().contains("bàn trà, cờ xanh lá" if kitchen else "cờ vàng nắng, ô ăn quan")
		and _detail().contains("chia xôi" if kitchen else "chơi ô ăn quan"), "The ending lists actual stations and activity.")
	_press("Tiếp tục chơi")
	_check_ending(theme)
	var origin: Vector2 = _game.player.global_position
	Input.action_press("ui_right")
	await _wait(0.14)
	Input.action_release("ui_right")
	_check(_game.player.global_position.x > origin.x + 2.0, "The player can walk after the ending.")
	var result: Dictionary = _state.capture()
	await _continue()
	_check_ending(theme)
	_check(_state.capture() == result and not _state.finish("closing"), "Continue preserves the ending and rejects repeated completion.")
	await _point("festival")
	_press("Chia xôi cùng Tuấn")
	_press("Nửa đĩa")
	_press("Xôi thêm đậu" if kitchen else "Gói xôi")
	_press("Về sân hội")
	await _point("festival")
	_press("Tập ô ăn quan")
	_play_o_an_quan("Về sân hội")
	_check(_state.capture() == result and not _game.interaction_manager.is_gameplay_input_locked(), "Free play leaves story progress intact.")
	_check_ending(theme)


func _check_old_festival() -> void:
	var fixture: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	var raw: Dictionary = fixture["quests"]["main_story"]
	raw["responses"]["prep_food"] = ""
	raw["responses"]["prep_flags"] = ""
	_check(not _quests.can_restore_save_data(fixture["quests"]), "New station choices must be valid.")
	for version: int in [3, 2, 1]:
		raw["version"] = version
		if version < 3:
			raw["responses"].erase("clear_yard")
		if version == 1:
			for step: String in ADDED_MARKET_STEPS:
				raw["responses"].erase(step)
		await _continue(JSON.stringify(fixture))
		_check_ending("kitchen")
		_check(_story.points["food"].station_layout == "rice" and _story.points["flags"].station_layout == "sun",
			"Legacy stations restored without redoing the festival: v%d" % version)


func _check_festival_extras(checkpoint: String) -> void:
	await _continue(checkpoint)
	var side: RefCounted = _quests.slice
	var now: int = 5 * 1440 + 540
	_game.world_clock.restore_day(6)
	_game.world_clock.restore_minutes(540)
	for id: String in ["q08", "q14", "q05", "q13", "q15"]:
		_check(side.start(id, now).is_empty(), "Start " + id)
		for stage: Array in side.definitions[id]["stages"]:
			for step: Dictionary in stage:
				_check(side.advance(id, step["id"], now, int(step.get("answer", -1))).is_empty(), "Complete " + step["id"])
		_check(side.claim(id).is_empty(), "Claim " + id)
	var wallet: Node = root.get_node("WalletManager")
	var inventory: Node = root.get_node("InventoryManager")
	var balance: int = wallet.get_balance()
	var items: Dictionary = inventory.get_all_items()
	_game.get_node("LifeRpg").state.relationships["NPC_CoLan"] = {"points": 3, "day": 6}
	await _advance_until("join_festival")
	var festival: Area2D = _story.points["festival"]
	_check(festival.get("_guests")["alley"].is_visible_in_tree() and festival.market_basket and festival.bread_basket,
		"Q14 brings Bác Tư, Q15 a market basket and friendship a bread basket.")
	await _advance_until("closing")
	await _point("tuan")
	_press("Xem cảnh kết")
	_check(_detail().contains("Bác Tư") and _detail().contains("giỏ rau") and _detail().contains("bánh cuối mẻ"), "The ending credits side contributions.")
	await _check_choice_layout()
	_press("Tiếp tục chơi")
	await _go(_story.points["river"].global_position)
	await _wait(2.0)
	_check(not festival.visible and not festival.get("_guests")["alley"].is_playing(), "Guests suspend outside the loaded yard.")
	await _go(festival.global_position)
	_check(festival.get("_guests")["alley"].is_visible_in_tree(), "The additional guest returns with the chunk.")
	await _continue()
	festival = _story.points["festival"]
	_check(festival.get("_guests")["alley"].is_visible_in_tree() and festival.market_basket and festival.bread_basket,
		"Continue restores all festival contributions.")
	await _point("tuan")
	_press("Tiếp tục chơi")
	_check(not side.claim("q14").is_empty() and not side.claim("q15").is_empty() and wallet.get_balance() == balance
		and inventory.get_all_items() == items, "Replaying the ending never duplicates money or items.")


func _check_ending(theme: String) -> void:
	var assignment: String = "self_serve" if theme == "kitchen" else "serve"
	_check(_state.current().is_empty() and _state.response("theme") == assignment, "Completed story with " + assignment)
	var festival: Area2D = _story.points["festival"]
	_check(festival.visible and festival.variant and festival.festival_theme == "shared", "Festival art shows the shared party.")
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
		if step["id"] == "start_festival":
			_prepare_party(0)
			await _point("festival")
			await _launch_party()
			continue
		if step["id"] == "letter_garden" and theme == "games":
			step = progress["steps"][1]
		if step["id"] == "prep_flags" and theme == "games" and _state.did("prep_food"):
			step = progress["steps"][1]
		var target: Area2D = _story.points[step["target"]]
		if _activities.get("_selected") != target.id:
			await _point(target.id)
		if step["id"] == "read_welcome":
			_game.interaction_manager._set_input_device(true)
			_check(_detail().contains("Mở LB") and _detail().contains("Nhấn Back"), "Welcome board follows the input device.")
			_game.interaction_manager._set_input_device(false)
		var button: String = step["action"]
		var options: Array = step.get("options", [])
		if not options.is_empty():
			var chosen: String = step.get("answer", options.front()["id"])
			if step["id"] == "theme":
				chosen = "self_serve" if theme == "kitchen" else "serve"
			if step["id"] == "join_festival" and theme == "games":
				chosen = "play"
			for option: Dictionary in options:
				if option["id"] == chosen:
					button = option["label"]
		if step.has("tray"):
			_press(step["title"])
			_fill_tray(step["tray"])
		else:
			_press(button)
		if step["id"] == "join_festival":
			if theme == "games":
				_play_o_an_quan()
			else:
				for guest: String in ["invite_lan", "invite_sau", "invite_mai"]:
					if _state.did(guest):
						_press(_story.RICE_PORTIONS[guest])
				_press("Trở lại ngày hội")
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
			await _key(KEY_J)
			_press("Cốt truyện")
			_check(_detail().contains("25.000 đồng") and _detail().contains("Ngoài giờ"), "Show the actual advance and after-hours option.")
			await _key(KEY_ESCAPE)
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
			_check(_quests.get_story_objective(_state.current()) == "Đưa chai nước mắm cho Bà Sáu", "Stop recommending a purchase once the bottle is in inventory.")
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


func _button(label: String) -> Button:
	for child: Node in _activities.get("_panel").get("_actions").find_children("*", "Button", true, false):
		if child is Button and child.text.begins_with(label):
			return child as Button
	return null


func _press(label: String) -> void:
	var button: Button = _button(label)
	_check(button != null and not button.disabled, "Button is available: " + label)
	if button != null and not button.disabled:
		button.pressed.emit()


func _detail() -> String:
	return _activities.get("_panel").get("_description").text


func _check_tray_layout() -> void:
	var initial_size: Vector2i = root.size
	var panel: Control = _activities.get("_panel")
	var actions: Control = panel.get("_actions")
	var scroll: ScrollContainer = panel.get("_scroll")
	for size: Vector2i in [Vector2i(640, 360), Vector2i(1280, 720)]:
		root.size = size
		await process_frame
		await process_frame
		var focused: Control = root.gui_get_focus_owner()
		var submit: Button = _button("Gửi khay")
		_check(focused != null and actions.is_ancestor_of(focused), "The tray opens with keyboard focus.")
		_check(submit != null and scroll.get_global_rect().encloses(submit.get_global_rect()),
			"The submit button is visible at %s." % size)
	root.size = initial_size


func _fill_tray(amounts: Array) -> void:
	var labels: Array[String] = ["Thêm lá lót", "Thêm xôi", "Thêm đậu"]
	for index: int in labels.size():
		for n: int in int(amounts[index]):
			_press(labels[index])
	_press("Gửi khay")


func _play_o_an_quan(exit_label: String = "Trở lại ngày hội") -> void:
	_press("1 · 0")
	_press("2 · 2")
	_press("Rải sang trái")
	_check(_story.get("_round") == 0, "An incorrect Ô ăn quan move can be retried.")
	for move: Array in [["2 · 2", "phải"], ["5 · 2", "trái"], ["3 · 4", "phải"]]:
		_press(move[0])
		_press("Rải sang " + move[1])
	_press(exit_label)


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

# Seed only prerequisites. The party itself must run through E, the board and its real buttons.
func _prepare_party(score: int) -> void:
	var fest: RefCounted = _quests.festival
	var records := {}
	var extra := score
	for quest: Dictionary in fest.quests:
		if quest.id == "fest_14":
			continue
		if quest.type == "P":
			if extra <= 0:
				continue
			extra -= 1
		var record := {"done": [], "decisions": {}, "claimed": true}
		for step: Dictionary in quest.steps:
			record.done.append(step.id)
			if step.has("options"):
				record.decisions[step.id] = step.get("answer",step.options[0].id)
		records[quest.id] = record
	fest.restore({"version":2,"records":records})
	_story.refresh()
	_check(fest.can_open() and fest.sparkle() == score, "Eligible at score %d" % score)


func _launch_party() -> void:
	_press("Xem Bảng Chuẩn bị")
	_press("Đã đủ mọi thứ")
	_press("Khai hội ngay")
	_check(_story.film != null, "Party launched from the yard")
	while _story.film != null:
		if _story.film.stage == 5 and _story.film.photo.scene.countdown < 0:
			await _key(KEY_SPACE)
		await process_frame
	_check(_quests.festival.party_done, "Group photo opens the after-party")
