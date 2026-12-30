extends SceneTree

const MENU := "res://MainMenu.tscn"
const CATALOG = preload("res://scripts/quest_slice_catalog.gd")
const SAVE := "user://savegame.json"

var _failures: int = 0
var _finishing := false
var _game: Node2D
var _area: Node
var _clock: Node
var _quests: Node
var _slice: RefCounted
var _activity: Node2D
var _wallet: Node
var _inventory: Node
var _save: Node


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var sandbox: String = OS.get_environment("MYHOMETOWN_QUEST_SLICE_TEST_ROOT").replace("\\", "/").trim_suffix("/")
	var directory: String = ProjectSettings.globalize_path("user://").replace("\\", "/")
	if not sandbox.contains("quest-slice-test-") or not directory.begins_with(sandbox + "/"):
		push_error("Kiểm thử cần thư mục lưu riêng.")
		quit(2)
		return
	create_timer(200.0).timeout.connect(func() -> void:
		if not _finishing:
			push_error("Kiểm thử nhiệm vụ đã hết thời gian.")
			quit(2)
	)
	_save = root.get_node("SaveManager")
	_quests = root.get_node("QuestManager")
	_wallet = root.get_node("WalletManager")
	_inventory = root.get_node("InventoryManager")
	if not _quests.has_valid_catalog() or change_scene_to_file(MENU) != OK:
		quit(2)
		return
	await scene_changed
	current_scene.new_game_button.pressed.emit()
	await scene_changed
	await _bind_game()
	_check(_slice.definitions.size() == 15, "Có đủ Q01–Q15 trong catalog.")
	_check_catalog()
	await _check_positions()
	await _check_travel()
	await _check_townscape_walk()
	await _deliveries_and_friends()
	await _events_and_exploration()
	await _jobs_and_night()
	await _world_changes()
	await _continue()
	for id: String in _slice.definitions:
		_check(_slice.status(id) == 3, "%s hoàn thành qua thao tác trong game và qua Continue." % id)
	await _verify_reset()
	_finishing = true
	unload_current_scene()
	for child: Node in root.get_node("AudioManager").get_children():
		if child is AudioStreamPlayer:
			child.stop()
	var drained_at: int = Time.get_ticks_msec() + 450
	while Time.get_ticks_msec() < drained_at:
		await process_frame
	print("Quest slice smoke complete. Failures: ", _failures)
	quit(int(_failures > 0))


func _bind_game() -> void:
	await _wait(0.24)
	_game = current_scene as Node2D
	_area = _game.get_node("AreaManager")
	_clock = _game.get_node("WorldClock")
	_activity = _game.get_node("QuestActivities")
	_slice = _quests.slice
	_game.get_node("UI").typewriter_enabled = false


func _check_catalog() -> void:
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CATALOG.PATH))
	raw["quests"][0]["stages"][0][0]["target"] = "missing_point"
	_check(CATALOG.validate(raw).has("error"), "Từ chối mục tiêu trỏ đến địa điểm thiếu.")
	raw["quests"][0]["stages"][0][0]["target"] = "herbs"
	raw["quests"][0]["after"] = ["q01"]
	_check(CATALOG.validate(raw).has("error"), "Từ chối vòng lặp dependency.")
	raw["quests"][0].erase("after")
	raw["quests"][0]["stages"][0][0]["give"] = {"missing_item": 1}
	_check(CATALOG.validate(raw).has("error"), "Từ chối vật phẩm không tồn tại.")


func _check_positions() -> void:
	for id: String in _slice.points:
		var point: Area2D = _activity.get("_points")[id]
		var position: Vector2 = point.global_position
		var region: String = _slice.points[id][0]
		var near: Vector2 = _area.nearest_walkable_position(_game.player, position, region)
		_check(position == near, "Địa điểm %s đi được tại %s, gợi ý vị trí hợp lệ %s." % [id, position, near])


func _check_travel() -> void:
	_check(await _area.teleport_player(Vector2(1488, 256)), "Có thể đến đường nối Khu phố và Chợ.")
	await _walk("ui_right", 150)
	_check(_area.get_current_area_id() == "cho", "Đi bộ qua đường nối sang Chợ trong một scene.")
	await _walk("ui_left", 164)
	_check(_area.get_current_area_id() == "neighborhood", "Đi bộ quay lại Khu phố trong một scene.")

	_check(await _area.teleport_player(Vector2(1712, 293)), "Đến đầu phía nam của vạch qua đường chợ.")
	await _walk("ui_up", 106)
	_check(_game.player.global_position.y < 195.0, "Đi thẳng qua vạch và bó vỉa phía bắc.")
	await _walk("ui_right", 284)
	await _walk("ui_down", 26)
	var gate: Vector2 = _activity.get("_points")["market_gate"].global_position
	_check(_game.player.global_position.distance_to(gate) < 24.0, "Từ vạch qua đường đi bộ đến giữa cổng chợ.")
	var landmarks: Dictionary = _area.get("_map_data").landmarks
	var marker_count: int = 0
	for landmark: Dictionary in landmarks.values():
		if gate.distance_to(landmark["position"]) <= 32.0:
			marker_count += 1
	_check(marker_count == 1, "Cổng chợ có một dấu địa danh.")

	_check(await _area.teleport_player(Vector2(1856, -61)), "Có lối đứng từ khu bốc dỡ.")
	await _walk("ui_up", 68)
	_check(_area.get_current_area_id() == "bo_song", "Đi qua nhánh bắc sang Bờ sông.")
	await _walk("ui_down", 80)
	_check(_area.get_current_area_id() == "cho", "Đi bộ từ Bờ sông quay lại Chợ.")


func _walk(action: StringName, pixels: float) -> void:
	var ticks := roundi(pixels * Engine.physics_ticks_per_second / float(_game.player.get_script().SPEED))
	await physics_frame
	Input.action_press(action)
	for tick in ticks:
		await physics_frame
	Input.action_release(action)


func _check_townscape_walk() -> void:
	_check(await _area.teleport_player(Vector2(95, 394)), "Đi được tới lối sau dãy nhà ống.")
	await _walk("ui_right", 68)
	_check(_game.player.global_position.x > 155.0, "Lối sau dãy nhà vẫn thông.")

	_check(await _area.teleport_player(Vector2(432, 591)), "Đi được tới sân trà đá của khu phố.")
	await _walk("ui_up", 58)
	_check(_game.player.global_position.y > 568.0, "Bàn trà chặn chân nhân vật trong sân.")
	await _walk("ui_right", 48)
	_check(_game.player.global_position.x > 462.0, "Có thể đi vòng bàn trà trên sân chung.")

	_check(await _area.teleport_player(Vector2(2256, 645)), "Đi được tới lối giữa khu ăn uống.")
	await _walk("ui_up", 128)
	_check(_game.player.global_position.y < 535.0, "Lối giữa bàn và mái bạt thông suốt.")


func _deliveries_and_friends() -> void:
	await _npc("NPC_CoLan")
	await _journal("q02")
	_press("Nhận nhiệm vụ")
	_check(_inventory.get_item_quantity("goi_banh_mi") == 3, "Nhận đủ ba bánh giao riêng.")
	_check(_activity._tracked_marker().get("id") == "q02", "Ghim nhiệm vụ hiện trên bản đồ.")
	await _close()
	for entry: Array in [["bread_corner", "Giao bánh"], ["bread_home", "Giao bánh"], ["bread_stall", "Giao bánh"]]:
		await _point(entry[0])
		_press(entry[1])
		_check(_button(entry[1]) == null, "Cùng địa chỉ chỉ được giao một lần.")
		await _close()
	await _npc_claim("q02")
	_check(_wallet.get_balance() == 29000, "Q02 cấp tiền công một lần.")

	await _journal("q01")
	_press("Nhận nhiệm vụ")
	_check(_activity.get("_panel").get("_description").text.contains("Mẻ bánh mới"), "Nhật ký giữ lý do mua rau khi nhận việc.")
	_check(_game.quest_hud.quest_objective.text == "Mua 1 bó rau thơm ở sạp Cô Mai", "HUD nêu điểm mua rau.")
	await _close()
	await _point("herbs")
	_press("Mua một bó rau thơm")
	_check(_game.quest_hud.quest_objective.text == "Mang rau thơm về tiệm bánh Cô Lan", "HUD chuyển sang điểm trả sau khi mua.")
	_check(_inventory.has_item("rau_thom") and _wallet.get_balance() == 25000, "Q01 mua rau bằng ví và đưa vào túi.")
	await _close()
	await _npc_claim("q01")
	_check(not _inventory.has_item("rau_thom"), "Trả Q01 đã giao rau thực tế.")

	await _npc("NPC_BaSau")
	await _journal("q03")
	_press("Nhận nhiệm vụ")
	await _close()
	await _point("herbs")
	_press("Mua Giỏ rau canh")
	_check(_slice.status("q03") == 2 and _inventory.has_item("rau_canh"), "Q03 theo dõi rau có thực trong túi.")
	await _close()
	await _npc_claim("q03")
	await _npc("NPC_CoHoa")
	await _journal("q04")
	_press("Nhận nhiệm vụ")
	await _close()
	await _point("fish_stall")
	_press("Giao kiện hàng")
	_press("Nhận thưởng")
	_check(not _inventory.has_item("kien_cho"), "Kiện hàng Q04 được giao và lấy ra khỏi túi.")
	await _close()

	await _npc("NPC_CoMai")
	await _journal("q05")
	_press("Nhận nhiệm vụ")
	await _close()
	await _talk("NPC_CoMai")
	await _talk("NPC_CoMai")
	_check(_slice.progress("q05").x == 1, "Chỉ tính mỗi tiểu thương một lần.")
	await _talk("NPC_CoHanh")
	await _talk("NPC_ChuBay")
	await _npc_claim("q05")
	_check(_game.get_node("LifeRpg").affinity("NPC_CoMai") >= 3, "Điểm quan hệ góp vào sổ sinh hoạt.")


func _events_and_exploration() -> void:
	_clock.restore_minutes(480)
	var schedule: Dictionary = _slice.capture()["encounters"]
	var next: int = int(schedule["next_wallet"])
	if next > _activity._now():
		_clock.restore_minutes(posmod(next, 1440))
	_check(_activity.get("_points")["wallet"].visible, "Ví xuất hiện trong cửa sổ ngẫu nhiên đã lưu.")
	var window: Dictionary = _slice.capture()["encounters"]
	await _continue()
	_check(_slice.capture()["encounters"] == window, "Continue giữ lịch và thời gian hồi của ví.")
	await _point("wallet")
	_press("Nhận ·")
	await _close()
	await _point("market_desk")
	_press("Chọn cách trả ví")
	_press("Mời Cô Hạnh")
	_check(_slice.decision("q06", "return_wallet").get("id") == "owner", "Lựa chọn Q06 được ghi nhận.")
	await _continue()
	await _journal("q06")
	_check(_activity.get("_panel").get("_description").text.contains("Nhận thưởng trong nhật ký"), "Q06 không yêu cầu tới NPC trả việc.")
	_press("Nhận thưởng")
	var reward: int = _wallet.get_balance()
	_check(not _slice.claim("q06").is_empty() and _wallet.get_balance() == reward, "Một nhánh đã nhận thưởng không thể trả tiền lần hai.")
	await _close()
	_check(_game.get_node("LifeRpg").affinity("NPC_CoHanh") == 5, "Nhánh trả cho chủ tăng quan hệ với Cô Hạnh.")

	await _npc("NPC_BacTu")
	await _journal("q07")
	_press("Nhận nhiệm vụ")
	await _close()
	await _journal("q08")
	_press("Nhận nhiệm vụ")
	await _close()
	for id: String in ["calico", "ginger", "gray"]:
		await _point(id)
		_press("Quan sát")
		await _close()
	for id: String in ["east_gate", "west_crossing", "south_walk", "front_lane", "market_gate"]:
		await _go(_activity.get("_points")[id].global_position)
	await _npc_claim("q07")
	await _npc_claim("q08")
	await _key(KEY_K)
	_check(_button("Mèo tam thể") != null and _button("Cổng vào chợ") != null, "Sổ K có hồ sơ mèo và mốc đã ghé.")
	await _close()

	var weather: Node = _area.get("_street_weather")
	weather.set("_rain", 0.9)
	_clock.restore_minutes(_clock.get_minutes() + 1)
	await _point("rain_awning")
	_press("Nhận ·")
	await _close()
	weather.set("_rain", 0.0)
	for id: String in ["chair_b", "chair_a", "chair_d", "chair_c"]:
		await _point(id)
		_press("Cất ghế")
		_check(not _activity.get("_points")[id].visible, "Ghế đã cất biến mất khỏi chỗ cũ.")
		await _close()
	await _point("rain_awning")
	_press("Nhận thưởng")
	await _close()


func _jobs_and_night() -> void:
	await _npc("NPC_CoHoa")
	await _journal("q10")
	_press("Nhận nhiệm vụ")
	await _close()
	await _point("cashier")
	_press("Soạn đơn số 1")
	_press("2 ly nước mía")
	_check(_slice.progress("q10").x == 0, "Đơn sai không tiến bước.")
	_press("2 ly trà đá")
	await _close()
	await _continue()
	_check(_slice.progress("q10").x == 1, "Lưu giữa ca giữ đơn đã làm.")
	await _point("cashier")
	_press("Soạn đơn số 2")
	_press("1 bánh bao và 1 nước mía")
	_press("Soạn đơn số 3")
	_press("1 nước mắm và 2 bánh bao")
	await _close()
	await _npc_claim("q10")

	_clock.restore_minutes(1430)
	await _npc("NPC_CoHoa")
	await _journal("q11")
	_press("Nhận nhiệm vụ")
	await _close()
	_clock.restore_day(_clock.get_day() + 1)
	_clock.restore_minutes(2)
	_check(_slice.remaining("q11", _activity._now()) in range(60, 65), "Hạn Q11 tính đúng qua nửa đêm.")
	var deadline: String = "%d phút · Giao gói hàng ở quầy gửi hàng Bến xe" % _slice.remaining("q11", _activity._now())
	_check(_game.quest_hud.quest_objective.text == deadline, "HUD hiển thị thời gian và nơi giao đơn gấp.")
	await _continue()
	_clock.restore_minutes(80)
	_check(_slice.was_late("q11") and not _inventory.has_item("goi_giao_gap"), "Hết hạn thu hồi kiện cũ.")
	await _npc("NPC_CoHoa")
	await _journal("q11")
	_press("Nhận lại")
	await _close()
	await _point("urgent_drop")
	_press("Giao gói hàng")
	_press("Nhận thưởng")
	await _close()

	_clock.restore_minutes(420)
	await _npc("NPC_BacTu")
	await _journal("q12")
	_press("Nhận nhiệm vụ")
	await _close()
	_check(not _activity.get("_points")["white"].visible, "Mèo trắng chỉ hiện ban đêm.")
	await _go(_activity.get("_points")["white"].global_position)
	await _journal("q12")
	_press("Chờ đến 19:00")
	await _close()
	await _point("white")
	_press("Quan sát Bông")
	await _close()
	await _npc_claim("q12")

	await _npc("NPC_CoMai")
	await _journal("q13")
	_check(_button("Nhận nhiệm vụ").disabled, "Ca sạp rau chưa mở vào ban đêm.")
	_press("Chờ đến 07:00")
	_press("Nhận nhiệm vụ")
	await _close()
	await _point("veg_trays")
	_press("Xếp mẻ cải")
	_press("Khay lá")
	_press("Xếp mẻ cà rốt")
	_press("Khay củ")
	_press("Xếp mẻ húng")
	_press("Khay gia vị")
	await _close()
	await _npc_claim("q13")


func _world_changes() -> void:
	await _npc("NPC_BacTu")
	await _journal("q14")
	_press("Nhận nhiệm vụ")
	await _close()
	var gate: Area2D = _activity.get("_points")["alley_gate"]
	_check(not gate.get("_gate").disabled and not gate.actionable, "Cửa hẻm đóng và có va chạm trước khi có manh mối.")
	for entry: Array in [["alley_chalk", "Đọc hàng dấu"], ["alley_plan", "Đọc sơ đồ"]]:
		await _point(entry[0])
		_press(entry[1])
		await _close()
	await _point("alley_gate")
	_press("Ghép manh mối")
	_press("Chốt hình tròn")
	_check(not gate.get("_gate").disabled, "Chọn sai chốt không làm mở cửa.")
	_press("Chốt hình chiếc lá")
	_press("Nhận thưởng")
	await _close()
	_check(gate.get("_gate").disabled and gate.variant, "Cửa đổi vật thể và tắt va chạm.")

	await _npc("NPC_CoMai")
	await _journal("q15")
	_press("Nhận nhiệm vụ")
	await _close()
	for id: String in ["NPC_ChuBay", "NPC_CoMai", "NPC_CoHanh"]:
		await _talk(id)
	_check(_activity.get("_points")["weekend_stall"].variant, "Gian chợ đổi mái và treo cờ khi ba sạp đã chuẩn bị.")
	await _point("weekend_stall")
	_press("Chờ đến phiên chợ")
	_press("Dự phiên chợ")
	var before: Dictionary = _inventory.get_all_items()
	var coins: int = _wallet.get_balance()
	_inventory.restore_items({"fixture_full": 27})
	_press("Nhận thưởng")
	_check(_slice.status("q15") == 2 and _wallet.get_balance() == coins, "Túi đầy giữ thưởng Q15 ở trạng thái chờ.")
	_inventory.restore_items(before)
	_press("Nhận thưởng")
	_check(_wallet.get_balance() == coins + 40000 and _inventory.get_item_quantity("banh_bao") == 2, "Thử lại cấp đủ tiền và vật phẩm đúng một lần.")
	await _close()


func _continue() -> void:
	_check(_save.save_game(), "Ghi được cùng một snapshot ví, túi và nhiệm vụ.")
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	_check(_quests.can_restore_save_data(raw["quests"]), "Bản lưu nhiệm vụ hợp lệ.")
	var changed: Dictionary = raw["quests"].duplicate(true)
	changed["vertical_slice"]["records"]["q02"]["done"].append("corner")
	_check(not _quests.can_restore_save_data(changed), "Từ chối một mục tiêu bị nhân đôi trong bản lưu.")
	_check(change_scene_to_file(MENU) == OK, "Quay lại menu.")
	await scene_changed
	current_scene.continue_button.pressed.emit()
	await scene_changed
	await _bind_game()
	if _slice.status("q15") == 3:
		_check(_activity.get("_points")["weekend_stall"].variant, "Continue giữ hình ảnh phiên chợ.")
		_check(_activity.get("_points")["alley_gate"].get("_gate").disabled, "Continue giữ trạng thái cửa hẻm đã mở.")
		_check(not _activity.get("_points")["chair_c"].visible, "Continue giữ ghế đã cất.")


func _verify_reset() -> void:
	change_scene_to_file(MENU)
	await scene_changed
	current_scene.new_game_button.pressed.emit()
	current_scene.confirm_button.pressed.emit()
	await scene_changed
	await _bind_game()
	_check(_slice.status("q02") == 0 and _slice.status("q15") == 0 and _wallet.get_balance() == 0, "Chơi mới xóa tiến độ Vertical Slice.")
	_check(not _activity.get("_points")["weekend_stall"].variant and _activity.get("_points")["chair_c"].visible, "Chơi mới khôi phục vật thể mặc định.")


func _talk(id: String) -> void:
	await _npc(id)
	await _key(KEY_E)
	var dialogue: Node = _game.get_node("UI")
	_check(dialogue.dialogue_active, "E mở hội thoại với " + id)
	for ignored: int in range(5):
		if not dialogue.dialogue_active:
			break
		await _key(KEY_E)
		if dialogue.closing_dialogue:
			await _wait(0.18)


func _npc_claim(id: String) -> void:
	await _npc(_slice.definitions[id]["finish"])
	await _journal(id)
	_press("Nhận thưởng")
	await _close()


func _npc(id: String) -> void:
	var position: Vector2 = _area.npc_map_position(id)
	var region: String = _area.region_at_world_position(position)
	position = _area.nearest_walkable_position(_game.player, position, region)
	await _go(position)
	_check(_activity._near(id), "Đứng trong vùng hội thoại của " + id)


func _point(id: String) -> void:
	await _go(_activity.get("_points")[id].global_position)
	await _key(KEY_E)
	_check(_activity.get("_view") == "point" and _activity.get("_selected") == id, "E mở đúng địa điểm " + id)


func _go(position: Vector2) -> void:
	_check(await _area.teleport_player(position), "Tải được địa hình tại %s." % position)
	await _wait(0.24)


func _journal(id: String) -> void:
	await _key(KEY_J)
	_press(_slice.definitions[id]["title"], true)


func _button(label: String, contains: bool = false) -> Button:
	for child: Node in _activity.get("_panel").get("_actions").get_children():
		if child is Button and (child.text.contains(label) if contains else child.text.begins_with(label)):
			return child
	return null


func _press(label: String, contains: bool = false) -> void:
	var button: Button = _button(label, contains)
	_check(button != null and not button.disabled, "Có nút khả dụng «%s» trong %s/%s." % [label, _activity.get("_view"), _activity.get("_selected")])
	if button != null and not button.disabled:
		button.pressed.emit()


func _close() -> void:
	await _key(KEY_ESCAPE)


func _key(key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = true
	Input.parse_input_event(event)
	await _wait(0.065)
	event = InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	Input.parse_input_event(event)
	await _wait(0.065)


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, true).timeout
	await physics_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error("Quest slice: " + message)
