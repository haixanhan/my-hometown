extends Node2D

const RULES = preload("res://scripts/life_state.gd")
const POINT = preload("res://scripts/life_point.gd")
const PANEL = preload("res://scripts/ui/life_panel.gd")
const ITEMS = preload("res://scripts/item_database.gd")
const FOOD: Array[String] = ["tra_da", "nuoc_mia", "banh_bao", "banh_trung_thu"]
const OUTDOOR_POINTS := {
	"board": ["neighborhood", Vector2(347, 326), "Bảng việc làm"],
	"market_drop": ["cho", Vector2(82, 408), "Điểm giao bưu phẩm"],
	"park_pickup": ["cong_vien", Vector2(208, 552), "Thu dọn lối dạo"],
	"park_drop": ["cong_vien", Vector2(652, 530), "Điểm tập kết rác"],
	"market_day": ["cho", Vector2(205, 429), "Quầy chợ phiên"],
	"lantern_night": ["cong_vien", Vector2(820, 528), "Đêm Trung thu"],
}
const HOME_POINTS := {
	"bed": ["RestSpot", "Nghỉ tại giường"],
	"storage": ["StorageSpot", "Mở tủ đồ"],
	"decor": ["DecorSpot", "Trang trí nhà"],
}
const MARKET_BAO_PRICE := 6500
const MARKET_TEA_VALUE := 1000
const SPRINT_PIXELS_PER_ENERGY := 56.0
const BENCH_ENERGY := 20
const BENCH_MINUTES := 10

var state := RULES.new()
var _player: CharacterBody2D
var _area: Node
var _clock: Node
var _interaction: Node
var _inventory_ui: Control
var _panel: PANEL
var _outdoors: Node2D
var _house_decor: Node2D
var _points: Dictionary[String, POINT] = {}
var _home_points: Array[POINT] = []
var _current: String = ""
var _gift_target: String = ""


func configure(player: CharacterBody2D, area: Node, clock: Node, interaction: Node, screen: Control) -> void:
	_player = player
	_area = area
	_clock = clock
	_interaction = interaction
	_inventory_ui = screen
	_outdoors = Node2D.new()
	add_child(_outdoors)
	for id: String in OUTDOOR_POINTS:
		var entry: Array = OUTDOOR_POINTS[id]
		var position: Vector2 = _area.region_origin(entry[0]) + entry[1]
		_points[id] = _add_point(_outdoors, position, id, entry[2], true)
		_area.add_activity_landmark(id, entry[2], entry[0], position)
	_panel = PANEL.new()
	_panel.name = "LifePanel"
	screen.add_child(_panel)
	_panel.dismissed.connect(_close_panel)
	_clock.minute_changed.connect(_on_minute_changed)
	_area.get_node("Interiors").room_changed.connect(_on_room_changed)
	_panel.set_energy(state.energy)
	_on_minute_changed(_clock.get_minutes())


func get_save_data() -> Dictionary:
	return state.capture(_clock.get_day())


func restore_save_data(data: Dictionary) -> void:
	if not data.is_empty():
		state.restore(data)
		_clock.restore_day(int(data["day"]))
	_panel.set_energy(state.energy)


func affinity(npc_id: String) -> int:
	return mini(100, state.affinity(npc_id) + QuestManager.slice.affinity(npc_id))


func reputation() -> int:
	return state.reputation_bonus + QuestManager.get_earned_reputation()


func can_sprint() -> bool:
	return state.energy > 0


func outdoor_rest_available() -> bool:
	return state.energy < RULES.MAX_ENERGY and state.last_outdoor_rest_day != _clock.get_day()


func rest_outdoors() -> String:
	if not outdoor_rest_available():
		return "Hôm nay bạn đã nghỉ ở ghế." if state.last_outdoor_rest_day == _clock.get_day() else "Năng lượng đang đầy."
	var restored: int = mini(BENCH_ENERGY, RULES.MAX_ENERGY - state.energy)
	state.energy += restored
	var minute: int = _clock.get_minutes() + BENCH_MINUTES
	if minute >= 1440:
		_clock.restore_day(_clock.get_day() + 1)
		minute -= 1440
	state.last_outdoor_rest_day = _clock.get_day()
	_clock.restore_minutes(minute)
	var result: String = "Đã nghỉ 10 phút. Năng lượng +%d." % restored
	_commit(result)
	return result


func record_sprint(distance: float) -> void:
	state.sprint_remainder += distance / SPRINT_PIXELS_PER_ENERGY
	if state.sprint_remainder >= 1.0:
		var used: int = floori(state.sprint_remainder)
		state.energy = maxi(0, state.energy - used)
		state.sprint_remainder = fposmod(state.sprint_remainder, 1.0)
		_panel.set_energy(state.energy)


func _add_point(parent: Node2D, position: Vector2, id: String, title: String, outdoor: bool) -> POINT:
	var point := POINT.new()
	point.name = id
	point.position = position
	point.outdoor = outdoor
	point.configure(id, title, _player, _interaction)
	parent.add_child(point)
	return point


func _on_room_changed(id: String, room: Node2D) -> void:
	for point: POINT in _home_points:
		if is_instance_valid(point):
			_interaction.unregister_npc(point)
	_home_points.clear()
	_house_decor = null
	_outdoors.visible = room == null
	if id == "player_house":
		for spot_id: String in HOME_POINTS:
			var spot: Array = HOME_POINTS[spot_id]
			var marker: Marker2D = room.get_node(spot[0])
			_home_points.append(_add_point(room, marker.position, spot_id, spot[1], false))
		_house_decor = room.get_node("UpgradeDisplay")
		_house_decor.draw.connect(_draw_house_upgrade.bind(_house_decor))
		_house_decor.queue_redraw()


func _draw_house_upgrade(anchor: Node2D) -> void:
	if not state.house_upgraded:
		return
	anchor.draw_rect(Rect2(-22, 5, 44, 8), Color("#746044"))
	anchor.draw_rect(Rect2(-22, 4, 44, 2), Color("#c6a478"))
	anchor.draw_rect(Rect2(-17, 13, 3, 8), Color("#635646"))
	anchor.draw_rect(Rect2(14, 13, 3, 8), Color("#635646"))
	anchor.draw_rect(Rect2(-12, -11, 2, 15), Color("#976744"))
	anchor.draw_colored_polygon(PackedVector2Array([
		Vector2(-19, -11), Vector2(-16, -20), Vector2(-8, -20), Vector2(-5, -11),
	]), Color("#f1ca79"))
	anchor.draw_rect(Rect2(7, -5, 9, 9), Color("#bd7757"))
	anchor.draw_rect(Rect2(11, -18, 2, 13), Color("#71805e"))
	anchor.draw_rect(Rect2(5, -16, 6, 5), Color("#80a066"))
	anchor.draw_rect(Rect2(13, -13, 6, 4), Color("#a4b87b"))


func _on_minute_changed(minute: int) -> void:
	for id: String in RULES.EVENTS:
		_points[id].set_event_lit(RULES.event_is_open(id, _clock.get_day(), minute))


func _unhandled_input(event: InputEvent) -> void:
	if _panel == null:
		return
	if not _current.is_empty() and event.is_action_pressed("ui_cancel"):
		_close_panel()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		if key == KEY_F and not _interaction.dialogue_open and (
			not _interaction.is_gameplay_input_locked() or _inventory_ui.is_inventory_open()
		):
			_use_food(_inventory_ui.get_selected_item_id())
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("toggle_life_journal"):
		if _current == "journal":
			_close_panel()
		elif not _interaction.is_gameplay_input_locked() and not _interaction.dialogue_open:
			_open_panel("journal")
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("interact") and not _interaction.is_gameplay_input_locked() and not _interaction.dialogue_open:
		var point: POINT = _interaction.get_prompt_target() as POINT
		if point != null and point.outdoor != _area.is_player_indoors() and point.overlaps_body(_player):
			_open_panel(point.id)
			get_viewport().set_input_as_handled()


func _open_panel(id: String) -> void:
	_current = id
	_gift_target = _nearby_neighbor()
	_interaction.set_gameplay_input_locked(true)
	_clock.set_activity_open(true)
	_render_panel()


func _close_panel() -> void:
	_panel.close()
	_current = ""
	_gift_target = ""
	_clock.set_activity_open(false)
	_interaction.set_gameplay_input_locked(false)


func _render_panel() -> void:
	match _current:
		"journal":
			_render_journal()
		"board":
			_render_board()
		"bed":
			_panel.display("Nghỉ tại giường", "Ngủ đến 07:00 ngày mai và hồi đầy năng lượng.")
			_panel.add_action("Ngủ đến sáng", _sleep_until_morning)
		"storage":
			_render_storage()
		"decor":
			_render_decor()
		"market_day":
			_render_market()
		"lantern_night":
			_render_festival()
		"market_drop", "park_pickup", "park_drop":
			_render_job_stop()


func _render_journal() -> void:
	var details: String = "Ngày %d  ·  Danh tiếng %d\n%s\nChợ phiên ngày 2, Trung thu ngày 3 mỗi tuần.\nF dùng món đã chọn · Giữ Shift để chạy nhanh." % [
		_clock.get_day(), reputation(), _job_summary(),
	]
	var gifted := PackedStringArray()
	for id: String in RULES.NEIGHBORS:
		if affinity(id) > 0:
			gifted.append("%s %d" % [RULES.NEIGHBORS[id], affinity(id)])
	if not gifted.is_empty():
		details += "\nThân thiết  " + " · ".join(gifted)
	_panel.display("Sổ sinh hoạt", details)
	var stop: String = state.next_job_stop()
	if not stop.is_empty():
		_panel.add_action("Ghim điểm làm việc", _guide.bind(stop))
	_panel.add_action("Ghim bảng việc làm", _guide.bind("board"))
	_panel.add_action("Ghim đêm Trung thu", _guide.bind("lantern_night"))
	if not _gift_target.is_empty():
		var label: String = "Tặng trà đá cho " + RULES.NEIGHBORS[_gift_target]
		if int(state.relationships.get(_gift_target, {}).get("day", 0)) == _clock.get_day():
			label = "Đã tặng quà hôm nay"
		_panel.add_action(label, _gift, _can_gift(_gift_target))


func _render_board() -> void:
	var details: String = _job_summary() + "\nMỗi việc trả công một lần mỗi ngày."
	_panel.display("Bảng việc làm", details)
	for id: String in RULES.JOBS:
		var job: Dictionary = RULES.JOBS[id]
		var label: String = "%s · %s · −%d NL" % [job["title"], WalletManager.format_vnd(job["wage"]), job["energy"]]
		if reputation() < job["required"]:
			label += " · cần %d danh tiếng" % job["required"]
		elif int(state.finished_jobs.get(id, 0)) == _clock.get_day():
			label = job["title"] + " · đã làm hôm nay"
		_panel.add_action(label, _accept_job.bind(id), _can_accept_job(id))
	if not state.next_job_stop().is_empty():
		_panel.add_action("Ghim điểm làm việc", _guide.bind(state.next_job_stop()))


func _job_summary() -> String:
	var stop: String = state.next_job_stop()
	if stop.is_empty():
		return "Bạn chưa nhận việc."
	return "%s → %s" % [RULES.JOBS[state.active_job]["title"], OUTDOOR_POINTS[stop][2]]


func _can_accept_job(id: String) -> bool:
	var job: Dictionary = RULES.JOBS[id]
	return (
		state.active_job.is_empty() and int(state.finished_jobs.get(id, 0)) < _clock.get_day()
		and reputation() >= job["required"] and state.energy >= job["energy"]
	)


func _accept_job(id: String) -> void:
	if _current != "board" or not _can_accept_job(id):
		return
	state.energy -= int(RULES.JOBS[id]["energy"])
	state.active_job = id
	state.job_step = 0
	_commit("Đã nhận việc. Có thể ghim điểm đến tại đây.")


func _render_job_stop() -> void:
	var title: String = OUTDOOR_POINTS[_current][2]
	if state.next_job_stop() == _current:
		_panel.display(title, "Hoàn thành phần việc tại điểm này.")
		_panel.add_action("Thực hiện công việc", _finish_job_step)
	else:
		_panel.display(title, _job_summary())
		var stop: String = state.next_job_stop()
		_panel.add_action("Ghim bảng việc làm" if stop.is_empty() else "Ghim điểm làm việc",
			_guide.bind("board" if stop.is_empty() else stop))


func _finish_job_step() -> void:
	if state.next_job_stop() != _current or _current.is_empty():
		return
	var id: String = state.active_job
	var job: Dictionary = RULES.JOBS[id]
	if state.job_step + 1 < job["stops"].size():
		state.job_step += 1
		_commit("Đã thu dọn lối dạo. Hãy mang rác tới điểm tập kết.")
		return
	state.active_job = ""
	state.job_step = 0
	state.finished_jobs[id] = _clock.get_day()
	state.add_reputation(job["reputation"])
	WalletManager.add_money(job["wage"])
	_commit("Đã nhận %s và %d danh tiếng." % [WalletManager.format_vnd(job["wage"]), job["reputation"]])


func _use_food(id: String) -> void:
	var amount: int = int(ITEMS.get_definition(id).get("energy", 0))
	if amount <= 0:
		_panel.notify("Chọn đồ ăn hoặc thức uống trước khi dùng.")
	elif state.energy == RULES.MAX_ENERGY:
		_panel.notify("Năng lượng đã đầy.")
	elif InventoryManager.remove_item(id):
		var before: int = state.energy
		state.energy = mini(RULES.MAX_ENERGY, state.energy + amount)
		_commit("Đã hồi %d năng lượng." % (state.energy - before))


func _sleep_until_morning() -> void:
	if _current != "bed":
		return
	_clock.start_next_day()
	state.energy = RULES.MAX_ENERGY
	state.sprint_remainder = 0.0
	_close_panel()
	_commit("Chào buổi sáng. Năng lượng đã đầy.")


func _render_storage() -> void:
	_panel.display("Tủ đồ", "Cất hoặc lấy một món mỗi lần.\nSố lượng hiển thị theo túi đồ và tủ.")
	for id: String in FOOD:
		var name: String = ITEMS.get_definition(id)["display_name"]
		var stored: int = int(state.storage.get(id, 0))
		var carried: int = InventoryManager.get_item_quantity(id)
		_panel.add_storage_row("%s   %d / %d" % [name, carried, stored],
			_transfer_storage.bind(id, true), _transfer_storage.bind(id, false),
			carried > 0, stored > 0 and InventoryManager.can_add_item(id))


func _transfer_storage(id: String, into_storage: bool) -> void:
	if _current != "storage" or id not in FOOD:
		return
	var stored: int = int(state.storage.get(id, 0))
	if into_storage:
		if not InventoryManager.remove_item(id):
			return
		state.storage[id] = stored + 1
	elif stored > 0 and InventoryManager.can_add_item(id):
		if stored == 1:
			state.storage.erase(id)
		else:
			state.storage[id] = stored - 1
		InventoryManager.add_item(id)
	else:
		return
	_commit("Đã cập nhật tủ đồ.")


func _render_decor() -> void:
	var can_buy: bool = _can_spend(RULES.HOUSE_UPGRADE_PRICE)
	var detail: String = "Bộ nội thất gồm bàn nhỏ, đèn và chậu cây."
	if state.house_upgraded:
		detail = "Đã lắp bàn nhỏ, đèn và chậu cây trong nhà."
	elif not can_buy:
		var available: int = maxi(0, WalletManager.get_balance() - QuestManager.get_fish_sauce_reserve())
		detail += "\nCó thể chi %s." % WalletManager.format_vnd(available)
	_panel.display("Trang trí nhà", detail)
	_panel.add_action(
		"Đã lắp bộ nội thất" if state.house_upgraded else "Mua bộ nội thất · %s" % WalletManager.format_vnd(RULES.HOUSE_UPGRADE_PRICE),
		_buy_decor, not state.house_upgraded and can_buy)


func _buy_decor() -> void:
	if _current != "decor" or state.house_upgraded or not _spend(RULES.HOUSE_UPGRADE_PRICE):
		return
	state.house_upgraded = true
	if is_instance_valid(_house_decor):
		_house_decor.queue_redraw()
	_commit("Đã lắp bộ nội thất mới.")


func _nearby_neighbor() -> String:
	var chosen: String = ""
	var distance: float = INF
	for npc: Area2D in _interaction.nearby_npcs:
		if not is_instance_valid(npc) or not RULES.NEIGHBORS.has(String(npc.name)) or not npc.overlaps_body(_player):
			continue
		var sprite: Node2D = npc.get_node("AnimatedSprite2D")
		var gap: float = _player.global_position.distance_squared_to(sprite.global_position)
		if gap < distance:
			chosen = String(npc.name)
			distance = gap
	return chosen


func _can_gift(id: String) -> bool:
	return (
		RULES.NEIGHBORS.has(id) and affinity(id) < 100
		and int(state.relationships.get(id, {}).get("day", 0)) < _clock.get_day()
		and InventoryManager.has_item(RULES.GIFT_ITEM)
	)


func _gift() -> void:
	if _current != "journal" or not _can_gift(_gift_target):
		return
	if _nearby_neighbor() != _gift_target:
		_panel.notify("Hãy đến gần người nhận quà.")
		return
	if InventoryManager.remove_item(RULES.GIFT_ITEM):
		var added: int = mini(3, 100 - affinity(_gift_target))
		state.relationships[_gift_target] = {"points": state.affinity(_gift_target) + added, "day": _clock.get_day()}
		_commit("%s nhận quà. Thân thiết +%d." % [RULES.NEIGHBORS[_gift_target], added])


func _render_market() -> void:
	var open: bool = _event_open("market_day")
	_panel.display("Chợ phiên", "Họp 08:00–11:30 vào ngày thứ 2 mỗi tuần." if not open else "Quầy bánh bao và trà đá ở chợ khu phố.")
	_panel.add_action("Mua bánh bao · %s" % WalletManager.format_vnd(MARKET_BAO_PRICE), _buy_market_food,
		open and _can_spend(MARKET_BAO_PRICE) and InventoryManager.can_add_item("banh_bao"))
	_panel.add_action("Bán trà đá · %s" % WalletManager.format_vnd(MARKET_TEA_VALUE), _sell_market_tea,
		open and InventoryManager.has_item(RULES.GIFT_ITEM))
	_add_event_wait("market_day")


func _buy_market_food() -> void:
	if _current == "market_day" and _event_open(_current) and InventoryManager.can_add_item("banh_bao") and _spend(MARKET_BAO_PRICE):
		InventoryManager.add_item("banh_bao")
		_commit("Đã mua bánh bao ở chợ phiên.")


func _sell_market_tea() -> void:
	if _current == "market_day" and _event_open(_current) and InventoryManager.remove_item(RULES.GIFT_ITEM):
		WalletManager.add_money(MARKET_TEA_VALUE)
		_commit("Đã bán một ly trà đá.")


func _render_festival() -> void:
	var open: bool = _event_open("lantern_night")
	var claimed: bool = state.last_lantern_day == _clock.get_day()
	var detail: String = "Đêm hội diễn ra 18:00–22:00 vào ngày thứ 3 mỗi tuần."
	if open:
		detail = "Đèn lồng đã lên. Ghé quầy nhận một bánh nướng nhân sen."
	_panel.display("Đêm Trung thu", detail)
	_panel.add_action("Đã nhận phần bánh" if claimed else "Nhận bánh Trung thu",
		_claim_festival, open and not claimed and InventoryManager.can_add_item("banh_trung_thu"))
	_add_event_wait("lantern_night")


func _claim_festival() -> void:
	if (
		_current != "lantern_night" or not _event_open(_current)
		or state.last_lantern_day == _clock.get_day() or not InventoryManager.can_add_item("banh_trung_thu")
	):
		return
	state.last_lantern_day = _clock.get_day()
	state.add_reputation(2)
	InventoryManager.add_item("banh_trung_thu")
	_commit("Đã nhận bánh Trung thu và 2 danh tiếng.")


func _event_open(id: String) -> bool:
	return RULES.event_is_open(id, _clock.get_day(), _clock.get_minutes())


func _add_event_wait(id: String) -> void:
	var start: int = RULES.EVENTS[id]["start"]
	if _clock.get_minutes() < start and RULES.is_event_day(id, _clock.get_day()):
		@warning_ignore("integer_division")
		_panel.add_action("Chờ đến %02d:%02d" % [start / 60, start % 60], _wait_for_event.bind(id))


func _wait_for_event(id: String) -> void:
	var start: int = RULES.EVENTS[id]["start"]
	if _current == id and _clock.get_minutes() < start and RULES.is_event_day(id, _clock.get_day()):
		_clock.restore_minutes(start)
		_commit(RULES.EVENTS[id]["title"] + " đã mở.")


func _guide(id: String) -> void:
	if _area.set_activity_waypoint(_points[id].global_position):
		_close_panel()
		_commit("Đã đặt mốc " + OUTDOOR_POINTS[id][2] + ".")


func _can_spend(amount: int) -> bool:
	return WalletManager.get_balance() - amount >= QuestManager.get_fish_sauce_reserve()


func _spend(amount: int) -> bool:
	return _can_spend(amount) and WalletManager.spend_money(amount)


func _commit(message: String) -> void:
	if not SaveManager.save_game():
		message += " Chưa ghi được bản lưu."
	_panel.set_energy(state.energy)
	_panel.notify(message)
	if not _current.is_empty():
		_render_panel()
