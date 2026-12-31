extends Node2D

signal memory_event(key: String, npc: String)

const RULES = preload("res://scripts/life_state.gd")
const POINT = preload("res://scripts/life_point.gd")
const PANEL = preload("res://scripts/ui/life_panel.gd")
const ITEMS = preload("res://scripts/item_database.gd")
const OUTDOOR_POINTS := {
	"board": ["neighborhood", Vector2(347, 326), "Bảng việc làm"],
	"market_drop": ["cho", Vector2(82, 408), "Điểm giao bưu phẩm"],
	"park_pickup": ["cong_vien", Vector2(208, 552), "Thu dọn lối dạo"],
	"park_drop": ["cong_vien", Vector2(652, 530), "Điểm tập kết rác"],
	"market_day": ["cho", Vector2(205, 429), "Quầy chợ phiên"],
}
const HOME_POINTS := {
	"bed": ["RestSpot", "Nghỉ tại giường"],
	"storage": ["StorageSpot", "Mở tủ đồ"],
}
const MARKET_BAO_PRICE := 6500
const MARKET_TEA_VALUE := 1000
const SPRINT_PIXELS_PER_ENERGY := 192.0
const ACTION = preload("res://scripts/player_activity.gd")
const DELIVERY = preload("res://scripts/food_delivery.gd")
const ORCHARD = preload("res://scripts/orchard.gd")
const FISHING = preload("res://scripts/fishing.gd")
const HUMOR = preload("res://scripts/neighborhood_humor.gd")

var action := ACTION.new()
const REST = preload("res://scripts/rest_moments.gd")
var rest: REST
var past: Node
var incidents: Node
var luck: Node
var delivery := DELIVERY.new()
var humor: HUMOR
var orchard := ORCHARD.new()
var fishing := FISHING.new()
var pho := preload("res://scripts/pho_kitchen.gd").new()

var state := RULES.new()
var _player: CharacterBody2D
var _area: Node
var _clock: Node
var _interaction: Node
var _inventory_ui: Control
var _panel: PANEL
var _outdoors: Node2D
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
	if not _panel.dismissed.is_connected(_close_panel):
		_panel.dismissed.connect(_close_panel)
	if not _panel.preview_requested.is_connected(_preview_notice):
		_panel.preview_requested.connect(_preview_notice)
	if not _clock.minute_changed.is_connected(_on_minute_changed):
		_clock.minute_changed.connect(_on_minute_changed)
	var interiors: Node = _area.get_node("Interiors")
	if not interiors.room_changed.is_connected(_on_room_changed):
		interiors.room_changed.connect(_on_room_changed)
	action.configure(self)
	_player.add_child(action)
	_player.add_child(fishing)
	fishing.setup(self)
	screen.pad_hints.setup(screen,self)
	delivery.setup(self)
	_outdoors.add_child(delivery)
	if not screen.use_requested.is_connected(action.use):
		screen.use_requested.connect(action.use)
	var home_hint := _panel.notify.bind("Chỉ có thể sắp xếp đồ mang theo ở nhà.")
	if not screen.home_required.is_connected(home_hint):
		screen.home_required.connect(home_hint)
	_panel.set_energy(state.energy)
	_on_minute_changed(_clock.get_minutes())


func start_outdoors() -> void:
	humor = HUMOR.new()
	orchard.setup(self)
	pho.setup(self)
	_outdoors.add_child(humor)
	humor.setup(self)
	incidents = preload("res://scripts/street_incidents.gd").new()
	_outdoors.add_child(incidents)
	incidents.setup(self)
	rest = REST.new()
	add_child(rest)
	rest.setup(self)
	luck = preload("res://scripts/neighborhood_luck.gd").new()
	add_child(luck)
	luck.setup(self)
	update_daily_hud()


func update_daily_hud() -> void:
	_inventory_ui.set_ticket_used(state.delivery_day == _clock.get_day())
	_area.set_rest_markers(orchard.benches, outdoor_rest_left() == 0)


func finish_harvest(site: Area2D) -> void:
	orchard.collect(site)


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
	return maxi(0, state.reputation_bonus + QuestManager.get_earned_reputation() - state.fines)


func can_sprint() -> bool:
	return state.energy > 0


func outdoor_rest_left() -> int:
	return state.rest_left(_clock.get_day())


func outdoor_rest_available() -> bool:
	return state.energy < RULES.MAX_ENERGY and outdoor_rest_left() > 0


func rest_outdoors(bench: Vector2) -> String:
	if not action.mode.is_empty() or _area.is_player_indoors():
		return ""
	action.sit(bench)
	return ""


func record_sprint(distance: float) -> void:
	state.sprint_remainder += distance / SPRINT_PIXELS_PER_ENERGY
	if state.sprint_remainder >= 1.0:
		var used: int = floori(state.sprint_remainder)
		state.sprint_remainder = fposmod(state.sprint_remainder, 1.0)
		spend_energy(used)


func spend_energy(amount: int) -> void:
	state.energy = maxi(0, state.energy - amount)
	if _panel != null:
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
	if luck != null and _inventory_ui.at_home and room == null:
		luck.leaving_home = true
	_panel.clear_notice()
	_inventory_ui.at_home = id == "player_house"
	for point: POINT in _home_points:
		if is_instance_valid(point):
			_interaction.unregister_npc(point)
	_home_points.clear()
	_outdoors.visible = room == null
	if room != null:
		room.configure_lighting(_clock)
	if id == "player_house":
		for spot_id: String in HOME_POINTS:
			var spot: Array = HOME_POINTS[spot_id]
			var marker: Marker2D = room.get_node(spot[0])
			_home_points.append(_add_point(room, marker.position, spot_id, spot[1], false))


func _on_minute_changed(minute: int) -> void:
	if not orchard.benches.is_empty() and state.harvest_day != _clock.get_day():
		orchard.new_day()
		update_daily_hud()
	for id: String in RULES.EVENTS:
		_points[id].set_event_lit(RULES.event_is_open(id, _clock.get_day(), minute))
		var event: Dictionary = RULES.EVENTS[id]
		if minute == event.end-15 and RULES.is_event_day(id, _clock.get_day()) and _area.get_current_area_id() == OUTDOOR_POINTS[id][0]:
			_panel.notify("%s sắp kết thúc · Còn 15 phút." % event.title, 1)


func _unhandled_input(event: InputEvent) -> void:
	if _panel == null or (_current == "board" and not _panel._overlay.visible):
		return
	if not _current.is_empty() and event.is_action_pressed("ui_cancel"):
		_close_panel()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("toggle_life_journal"):
		if _current == "journal":
			_close_panel()
		elif not _interaction.is_gameplay_input_locked() and not _interaction.dialogue_open:
			_open_panel("journal")
		else:
			return
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("interact") and not _interaction.is_gameplay_input_locked() and not _interaction.dialogue_open:
		var point: POINT = _interaction.get_prompt_target() as POINT
		if point != null and point.outdoor != _area.is_player_indoors() and point.overlaps_body(_player):
			if pho.points.has(point.id):
				pho.interact(point.id)
			elif point.id == "storage":
				_inventory_ui.open_inventory()
			elif point.id.begins_with("bench_"):
				rest_outdoors(point.global_position)
			elif point.id.begins_with("tree_"):
				action.harvest(point)
			elif point == delivery:
				_open_panel("receive")
			else:
				_open_panel(point.id)
			get_viewport().set_input_as_handled()


func _open_panel(id: String) -> void:
	_panel.clear_notice()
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
	if _current.begins_with("pho_"):
		pho.render()
		return
	match _current:
		"journal":
			_render_journal()
		"fish_book", "fish_vendor", "fish_gift":
			fishing.render()
		"board":
			_render_board()
		"bed":
			_panel.display("Nghỉ tại giường", "Ngủ đến 07:00 ngày mai và hồi đầy năng lượng.")
			_panel.add_action("Ngủ đến sáng", _sleep_until_morning)
		"order", "receive":
			delivery.render()
		"caught":
			orchard.render_event()
		"market_day":
			_render_market()
		"market_drop", "park_pickup", "park_drop":
			_render_job_stop()


func _render_journal() -> void:
	var details: String = "Ngày %d  ·  Danh tiếng %d  ·  Năng lượng %d/100\n%s\nChợ phiên ngày 2 mỗi tuần.\n{item} dùng đồ · {bag} mở túi ở nhà · Giữ {sprint} để chạy nhanh." % [
		_clock.get_day(), reputation(), state.energy, _job_summary(),
	]
	var gifted := PackedStringArray()
	for id: String in RULES.NEIGHBORS:
		if affinity(id) > 0:
			gifted.append("%s %d" % [RULES.NEIGHBORS[id], affinity(id)])
	if not gifted.is_empty():
		details += "\nThân thiết  " + " · ".join(gifted)
	var who: String = SaveManager.opening.name
	_panel.display("Sổ sinh hoạt" if who.is_empty() else "Sổ sinh hoạt · " + who, details)
	_panel.show_journal_links()
	var stop: String = state.next_job_stop()
	if not stop.is_empty():
		_panel.add_action("Ghim điểm làm việc", _guide.bind(stop))
	_panel.add_action("Ghim bảng việc làm", _guide.bind("board"))
	if fishing.unlocked():
		_panel.add_action(fishing.journal_title(), _open_panel.bind("fish_book"))
	if not _gift_target.is_empty():
		var label: String = "Tặng trà đá cho " + RULES.NEIGHBORS[_gift_target]
		if int(state.relationships.get(_gift_target, {}).get("day", 0)) == _clock.get_day():
			label = "Đã tặng quà hôm nay"
		_panel.add_action(label, _gift, _can_gift(_gift_target))


func _preview_notice(destination: Vector2, caption: String) -> void:
	var chart := _inventory_ui.get_node("WorldMap")
	if _current != "board" or chart.visible:
		return
	var focus := get_viewport().gui_get_focus_owner()
	_panel.close()
	chart.preview_destination(destination, caption, _resume_board.bind(focus), "bảng")


func _resume_board(focus: Control) -> void:
	_panel._overlay.show()
	if is_instance_valid(focus) and _panel._overlay.is_ancestor_of(focus):
		focus.grab_focus()
	else:
		_panel._close.grab_focus()


func _render_board() -> void:
	var details: String = _job_summary() + "\nMỗi việc trả công một lần mỗi ngày."
	var guide: bool = not QuestManager.story.did("read_welcome")
	if guide:
		details += "\nTìm bảng chào? Đi sang phải rồi xuống dưới."
	_panel.display("Bảng việc làm", details)
	if guide:
		var point: Array = QuestManager.story.points["notice"]
		var destination: Vector2 = _area.region_origin(point[0]) + Vector2(point[1], point[2])
		_panel.add_map_preview(destination, point[3])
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
	if id == "delivery" and luck != null:
		luck.chance("L04",.35)
	_commit("Đã nhận %s và %d danh tiếng." % [WalletManager.format_vnd(job["wage"]), job["reputation"]])


func _sleep_until_morning() -> void:
	if _current != "bed":
		return
	_clock.start_next_day()
	state.energy = RULES.MAX_ENERGY
	state.sprint_remainder = 0.0
	_close_panel()
	_commit("Chào buổi sáng. Năng lượng đã đầy.")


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
		memory_event.emit("tea", _gift_target)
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
