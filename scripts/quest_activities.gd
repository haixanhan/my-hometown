extends Node2D

const SLICE = preload("res://scripts/quest_slice.gd")
const POINT = preload("res://scripts/quest_scene_point.gd")
const EXPLORATION = preload("res://scripts/town_exploration.gd")
const PANEL = preload("res://scripts/ui/life_panel.gd")
const LIFE = preload("res://scripts/life_state.gd")
const ITEMS = preload("res://scripts/item_database.gd")
const MAIN_STORY = preload("res://scripts/main_story_activity.gd")
const RECORDER = preload("res://scripts/memory_recorder.gd")
const ROLL = preload("res://scripts/ui/memory_roll.gd")
const WEEKEND := {"weekday": 6, "hours": [480, 720]}
const WHITE_CAT := {"hours": [1140, 300]}
const STATUS_TEXT := ["Có thể nhận", "Đang làm", "Chờ trả", "Hoàn thành"]

var _quests: SLICE
var _points: Dictionary[String, POINT] = {}
var _player: CharacterBody2D
var _area: Node
var _clock: Node
var _life: Node
var _interaction: Node
var _dialogue: Node
var _hud: Node
var _panel: PANEL
var _world_map: Control
var _view: String = ""
var _selected: String = ""
var _feedback: String = ""
var _exploration: EXPLORATION
var _visit_delay: float = 0.0
var _wallet_visible := false
var _rain_offer := false
var _story: MAIN_STORY
var memories := RECORDER.new()
var _roll: ROLL
var past := preload("res://scripts/p7_activity.gd").new()


func configure(game: Node2D, life: Node) -> void:
	_quests = QuestManager.slice
	_player = game.player
	_area = game.area_manager
	_clock = game.world_clock
	_life = life
	_interaction = game.interaction_manager
	_dialogue = _interaction.get_parent()
	add_child(memories)
	memories.configure(life)
	_hud = game.quest_hud
	y_sort_enabled = true
	for id: String in _quests.points:
		var entry: Array = _quests.points[id]
		var point := POINT.new()
		point.position = _area.region_origin(entry[0]) + Vector2(entry[1][0], entry[1][1])
		point.configure(id, entry, _player, _interaction)
		add_child(point)
		_points[id] = point
		if entry[3] in ["visit", "produce", "festival"]:
			_area.add_activity_landmark("quest_" + id, entry[2], entry[0], point.global_position)
	_panel = PANEL.new()
	_panel.name = "QuestPanel"
	_panel.quest_mode = true
	game.screen_ui.add_child(_panel)
	_world_map = game.screen_ui.get_node("WorldMap")
	if not _panel.preview_requested.is_connected(_preview_destination):
		_panel.preview_requested.connect(_preview_destination)
	_panel.dismissed.connect(_close)
	_quests.changed.connect(_on_quest_changed)
	_clock.minute_changed.connect(_on_minute)
	_dialogue.dialogue_started.connect(_on_dialogue_started)
	_dialogue.dialogue_closed.connect(_on_dialogue_closed)
	InventoryManager.inventory_changed.connect(_quests.check_inventory, CONNECT_DEFERRED)
	_story = MAIN_STORY.new()
	_story.name = "MainStory"
	add_child(_story)
	_story.configure(game, _panel, _open, _close)
	add_child(past)
	past.setup(self)
	_area.get_node("Interiors").room_changed.connect(_on_room_changed)
	_area.set_quest_marker_provider(_tracked_marker)
	_exploration = EXPLORATION.new()
	_exploration.name = "TownExploration"
	add_child(_exploration)
	_exploration.configure(game, life)
	for change: Signal in [QuestManager.story.changed, QuestManager.festival.changed]:
		if not change.is_connected(_exploration.record_story_stop):
			change.connect(_exploration.record_story_stop, CONNECT_DEFERRED)
	_hud.update_game_minute(_now())
	_refresh_points()
	_quests.check_inventory()


func _exit_tree() -> void:
	if _quests != null and InventoryManager.inventory_changed.is_connected(_quests.check_inventory):
		InventoryManager.inventory_changed.disconnect(_quests.check_inventory)


func _unhandled_input(event: InputEvent) -> void:
	if _panel == null or _world_map.visible or is_instance_valid(_roll) or is_instance_valid(past.film):
		return
	if event.is_action_pressed("toggle_life_journal") and _view in ["journal", "collection", "quest", "story"]:
		_close()
		_life._open_panel("journal")
		get_viewport().set_input_as_handled()
		return
	if not _view.is_empty() and event.is_action_pressed("ui_cancel"):
		_close()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("toggle_quest_journal") or event.is_action_pressed("toggle_exploration_journal"):
		var next: String = "journal" if event.is_action_pressed("toggle_quest_journal") else "collection"
		if _life._current == "journal":
			_life._close_panel()
		if _view == next or (_view == "quest" and next == "journal"):
			_close()
		elif not _view.is_empty() or _can_input():
			_open(next)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("interact") and _can_input():
		var target: Area2D = _interaction.get_prompt_target()
		if _story.owns_target(target):
			_open("story_point", target.get("id"))
			get_viewport().set_input_as_handled()
			return
		var discovery: String = _exploration.site_id(target)
		if not discovery.is_empty():
			_open("exploration", discovery)
			var notice: String = _exploration.discover(discovery)
			if not notice.is_empty():
				_panel.notify(notice)
			get_viewport().set_input_as_handled()
			return
		var point := target as POINT
		if point != null and point.actionable and _near(point.id):
			_open("point", point.id)
			get_viewport().set_input_as_handled()


func _preview_destination(destination: Vector2, caption: String) -> void:
	if _view not in ["quest", "story"] or _world_map.visible:
		return
	var focus := get_viewport().gui_get_focus_owner()
	var scroll := _panel._scroll.scroll_vertical
	_panel.close()
	_world_map.preview_destination(destination, caption, _resume_journal.bind(focus, scroll))


func _resume_journal(focus: Control, scroll: int) -> void:
	_panel._overlay.show()
	if is_instance_valid(focus) and focus.is_visible_in_tree():
		focus.grab_focus()
	else:
		_panel._close.grab_focus()
	_panel._scroll.set_deferred("scroll_vertical", scroll)


func _can_input() -> bool:
	return not _interaction.is_gameplay_input_locked() and not _interaction.dialogue_open


func _open(view: String, id: String = "") -> void:
	if view == "story_point":
		memories.preview_point(id)
	_view = view
	_selected = id
	_feedback = ""
	_story.clear_feedback()
	if view.begins_with("story"):
		_panel.clear_notice()
	_interaction.set_gameplay_input_locked(true)
	_clock.set_activity_open(true)
	_render()


func _close() -> void:
	_panel.close()
	_view = ""
	_selected = ""
	_feedback = ""
	_clock.set_activity_open(false)
	_interaction.set_gameplay_input_locked(false)


func _render() -> void:
	match _view:
		"journal": _render_journal()
		"pho": _life.pho.journal(_panel, _close)
		"quest": _render_quest(_selected)
		"collection": _render_collection()
		"note": _panel.display("Sổ tay khu phố", _feedback)
		"point": _render_point(_selected)
		"exploration": _render_exploration(_selected)
		"discovery": _render_discovery(_selected)
		"story": _story.render_journal()
		"story_point": _story.render_point(_selected)
		"story_tray": _story.render_tray(_selected)
		"story_document": _story.render_document(_selected)
		"story_ending": _story.render_ending()
		"story_game": _story.render_game()
		"story_share": _story.render_sharing()
		"festival_board": _story.render_festival_board()
		"festival_quest": _story.render_festival_quest(_selected)


func _render_journal() -> void:
	var complete: int = 0
	var sections: Array[Array] = [[], [], [], [], [], []]
	for id: String in _quests.definitions:
		var quest: Dictionary = _quests.definitions[id]
		var status: int = _quests.status(id)
		if status == SLICE.Status.COMPLETE:
			sections[5].append(id)
			complete += 1
		elif status == SLICE.Status.READY:
			sections[0].append(id)
		elif status == SLICE.Status.ACTIVE:
			sections[1].append(id)
		elif not _quests.start_requirement(id, _now()).is_empty():
			sections[4].append(id)
		elif _near(quest["offer"]):
			sections[2].append(id)
		else:
			sections[3].append(id)
	_panel.display("Nhật ký nhiệm vụ", "%d/%d hoàn thành · Danh tiếng Khu phố %d · Chợ %d\nĐến gần người giao rồi nhấn {journal} để nhận hoặc trả nhiệm vụ." % [
		complete, _quests.definitions.size(), QuestManager.get_earned_reputation("neighborhood"), QuestManager.get_earned_reputation("cho")
	])
	_panel.show_journal_links()
	_story.add_journal_entry()
	if _life.pho.unlocked():
		_panel.add_action("Nồi nước dùng buổi sớm · " + ("Đã xong" if _life.state.pho.done() else "Bác Năm"), _open.bind("pho"))
	var tracked: String = _quests.tracked
	if not tracked.is_empty() and _quests.definitions.has(tracked):
		_panel.add_action("◆ " + _quests.definitions[tracked]["title"] + " · " + _status_text(tracked), _open.bind("quest", tracked))
	var headings := ["Chờ nhận thưởng", "Đang làm", "Ở gần bạn", "Việc hàng xóm", "Cần đủ điều kiện", "Đã hoàn thành"]
	for index in sections.size():
		sections[index].erase(tracked)
		if sections[index].is_empty():
			continue
		_panel.add_section(headings[index])
		for id: String in sections[index]:
			var title: String = "%s · %s" % [_quests.definitions[id]["title"], _status_text(id)]
			_panel.add_action(title, _open.bind("quest", id))


func _status_text(id: String) -> String:
	if _quests.was_late(id):
		return "Đã quá hạn"
	var status: int = _quests.status(id)
	if status == SLICE.Status.NOT_STARTED:
		if not _quests.start_requirement(id, _now()).is_empty():
			return "Có điều kiện"
		if not _near(_quests.definitions[id]["offer"]):
			return "Đến điểm giao việc"
	return STATUS_TEXT[status]


func _render_quest(id: String) -> void:
	var quest: Dictionary = _quests.definitions[id]
	var status: int = _quests.status(id)
	var description: String = quest["description"]
	if status == SLICE.Status.COMPLETE:
		description = quest["thanks"]
		var decision: Dictionary = _quests.decision(id, "return_wallet")
		if not decision.is_empty():
			description += "\n" + String(decision["result"])
	elif status == SLICE.Status.NOT_STARTED:
		var reason: String = _quests.start_requirement(id, _now())
		description += "\nGiao việc · " + _target_title(quest["offer"])
		if not reason.is_empty():
			description += "\n" + reason
	else:
		var count: Vector2i = _quests.progress(id)
		description = "%s · %d/%d mục tiêu" % [STATUS_TEXT[status], count.x, count.y]
		if status == SLICE.Status.READY:
			description += "\n" + QuestManager.get_quest_objective(id).trim_suffix(" · Xem J")
		else:
			if quest.has("minutes") or count.x > 0:
				description += "\n" + QuestManager.get_quest_objective(id, _now())
			if count.x == 0:
				description += "\n" + quest.get("active_note", quest["description"])
	var feedback: String = "\n" + _feedback if not _feedback.is_empty() else ""
	_panel.display(quest["title"], description + feedback)
	_panel.add_action("← Danh sách nhiệm vụ", _open.bind("journal"))
	if status != SLICE.Status.COMPLETE:
		_panel.add_action("Bỏ ghim" if _quests.tracked == id else "Theo dõi trên bản đồ", _toggle_track.bind(id))
		var destination: String = quest["offer"] if status == SLICE.Status.NOT_STARTED else quest["finish"]
		if status == SLICE.Status.ACTIVE:
			var pending := _quests.pending_steps(id)
			destination = "" if pending.is_empty() else pending.front()["target"]
		if not destination.is_empty():
			_panel.add_map_preview(_target_position(destination), _target_title(destination))
	if status == SLICE.Status.NOT_STARTED:
		var can_start: bool = _near(quest["offer"]) and _quests.start_requirement(id, _now()).is_empty()
		var action_text: String = "Nhận lại" if _quests.was_late(id) else "Nhận nhiệm vụ"
		if not _near(quest["offer"]):
			action_text = "Nhận tại điểm giao việc"
		_panel.add_action(action_text, _start.bind(id), can_start)
		if quest.has("hours") and _near(quest["offer"]) and not can_start:
			_panel.add_action("Chờ đến 07:00 sáng mai", _wait_until.bind(420, 0))
	elif status == SLICE.Status.READY:
		var finish: String = quest["finish"]
		_panel.add_action("Nhận thưởng", _claim.bind(id), finish.is_empty() or _near(finish))
	elif status == SLICE.Status.ACTIVE:
		for step: Dictionary in _quests.pending_steps(id):
			_panel.add_action(step.get("hud", step["label"]) + "  ↗", _guide.bind(step["target"]))
			if step["target"] == "white" and _close_to_point("white") and not SLICE.is_scheduled(WHITE_CAT, _now()):
				_panel.add_action("Chờ đến 19:00 tại đầu hẻm", _wait_until.bind(1140, 0))
			if step["target"] == "alley_gate":
				_panel.add_action("Xem lại hai manh mối", _show_alley_notes)


func _render_collection() -> void:
	var entries: Array[Dictionary] = []
	for id: String in ["q07", "q08", "q12"]:
		for group: Array in _quests.definitions[id]["stages"]:
			for step: Dictionary in group:
				if _quests.has_done(id, step["id"]):
					entries.append(step)
	var discoveries: PackedStringArray = _exploration.discovered()
	_panel.display("Sổ tay khu phố", "%d/%d dấu tích đã khám phá · %d/9 ghi chép nhiệm vụ" % [
		discoveries.size(), _exploration.total(), entries.size(),
	])
	_panel.show_journal_links()
	_panel.add_action("Lưu bút khu phố", _open_roll)
	var has_past := past.collection()
	_story.add_keepsakes()
	if not has_past and discoveries.is_empty() and entries.is_empty() and not QuestManager.story.did("take_photo"):
		_panel.show_empty("Chưa có ghi chép. Thử đọc một tấm biển ở đầu ngõ để bắt đầu.")
	for id: String in discoveries:
		_panel.add_action(_exploration.entry(id)["title"], _open.bind("discovery", id))
	for entry: Dictionary in entries:
		_panel.add_action(_target_title(entry["target"]), _show_note.bind(entry["note"]))


func _open_roll() -> void:
	if _view != "collection" or is_instance_valid(_roll):
		return
	_panel.close()
	_roll = ROLL.new()
	_panel.add_child(_roll)
	if not _roll.dismissed.is_connected(_return_to_collection):
		_roll.dismissed.connect(_return_to_collection)
	_roll.present(memories.pages(), QuestManager.story.did("closing"), _interaction.using_gamepad)


func _return_to_collection() -> void:
	_roll = null
	_render_collection()


func _show_note(note: String) -> void:
	_view = "note"
	_feedback = note
	_render()
	_panel.add_action("← Sổ tay", _open.bind("collection"))


func _show_alley_notes() -> void:
	_view = "note"
	_feedback = "Dấu phấn vẽ một chiếc lá. Sơ đồ dặn gạt chốt trùng với hình vẽ."
	_render()
	_panel.add_action("← Bí mật con hẻm", _open.bind("quest", "q14"))


func _render_discovery(id: String) -> void:
	var entry: Dictionary = _exploration.entry(id)
	_panel.display(entry["title"], entry["note"])
	_panel.add_action("← Sổ tay", _open.bind("collection"))
	_panel.add_action("Đặt mốc trên bản đồ", _guide_discovery.bind(id))


func _render_exploration(id: String) -> void:
	var entry: Dictionary = _exploration.entry(id)
	var content: String = entry["note"]
	if not _feedback.is_empty():
		content += "\n" + _feedback
	if _story.flow.DISCOVERIES.has(id) and not _story.state.did("take_photo"):
		content += "\n" + _story.flow.SITES[_story.flow.DISCOVERIES[id]]
	_panel.display(entry["title"], content)
	_story.flow.offer_observation(id)
	match entry["kind"]:
		"rest":
			var label := "Ngồi nghỉ · +%d NL/giây · Còn %d NL" % [LIFE.REST_PER_SECOND, _life.outdoor_rest_left()]
			if not _exploration.rest_available():
				label = "Ngồi nghỉ · Ngắm phố"
			_panel.add_action(label, _rest_at_bench.bind(id))
		"shop":
			_panel.add_action("Mua trà đá · " + WalletManager.format_vnd(_exploration.tea_price()), _buy_exploration_tea.bind(id))


func _rest_at_bench(id: String) -> void:
	if _view == "exploration" and _selected == id:
		_close()
		_exploration.rest(id)


func _buy_exploration_tea(id: String) -> void:
	if _view == "exploration" and _selected == id:
		_feedback = _exploration.buy_tea(id)
		_render()


func _guide_discovery(id: String) -> void:
	if _area.set_activity_waypoint(_exploration.site_position(id)):
		_close()
		SaveManager.save_game()


func _render_point(point_id: String) -> void:
	var detail: String = "Chọn việc muốn làm."
	match point_id:
		"herbs": detail = "Rau được hái từ sáng nay. Cô Mai để rau thơm và rau nấu canh riêng."
		"alley_gate":
			detail = "Cửa đã mở, có thể đi qua." if _quests.has_done("q14", "open_gate") else "Trên cửa có ba chốt khắc hình khác nhau."
		"market_desk": detail = "Bàn thông tin có một cuốn sổ ghi những món thất lạc."
		"weekend_stall": detail = "Phiên chợ ngày 6 mỗi tuần · 08:00–12:00."
	if not _feedback.is_empty():
		detail += "\n" + _feedback
	_panel.display(_points[point_id].title, detail)
	_add_related_actions(point_id)
	if point_id == "herbs":
		_add_product("rau_canh", maxi(3500, 5000 - 250 * _life.affinity("NPC_CoMai")))
	elif point_id == "weekend_stall" and _market_prepared():
		if SLICE.is_scheduled(WEEKEND, _now()):
			var price: int = 5500 if QuestManager.get_earned_reputation("cho") >= 18 else 6500
			_add_product("banh_bao", price)
			_add_product("rau_canh", 3500)
		else:
			_panel.add_action("Chờ đến phiên chợ tiếp theo", _wait_until.bind(480, 6))


func _add_related_actions(point_id: String) -> void:
	for id: String in _quests.definitions:
		var quest: Dictionary = _quests.definitions[id]
		match _quests.status(id):
			SLICE.Status.NOT_STARTED:
				if quest["offer"] == point_id and _quests.start_requirement(id, _now()).is_empty():
					_panel.add_action("Nhận · " + String(quest["title"]), _start.bind(id))
			SLICE.Status.ACTIVE:
				for step: Dictionary in _quests.pending_steps(id):
					if step["target"] == point_id and step["type"] not in ["visit", "bring"]:
						_add_step(id, step)
			SLICE.Status.READY:
				if quest["finish"] == point_id:
					_panel.add_action("Nhận thưởng · " + String(quest["title"]), _claim.bind(id))


func _add_step(id: String, step: Dictionary) -> void:
	if not SLICE.is_scheduled(step, _now()):
		return
	match step["type"]:
		"game", "choice":
			_panel.add_action(step["label"], _open_step.bind(id, step))
		"buy":
			_panel.add_action("%s · %s" % [step["label"], WalletManager.format_vnd(int(step["price"]))], _finish_step.bind(id, step, -1))
		_:
			_panel.add_action(step["label"], _finish_step.bind(id, step, -1))


func _open_step(id: String, step: Dictionary) -> void:
	var text: String = step["detail"]
	if not _feedback.is_empty():
		text += "\n" + _feedback
	_panel.display(step["label"], text)
	var options: Array = step["options"]
	for index: int in range(options.size()):
		var option: Variant = options[index]
		var label: String = option["label"] if option is Dictionary else option
		_panel.add_action(label, _finish_step.bind(id, step, index))
	_panel.add_action("← Quay lại", _open.bind("point", step["target"]))


func _add_product(id: String, price: int) -> void:
	var item: Dictionary = ITEMS.get_definition(id)
	_panel.add_action("Mua %s · %s" % [item["display_name"], WalletManager.format_vnd(price)], _buy.bind(id, price))


func _buy(id: String, price: int) -> void:
	if _view != "point" or not _near(_selected):
		return
	if _selected == "weekend_stall" and not SLICE.is_scheduled(WEEKEND, _now()):
		return
	var error: String = _quests.buy(id, price)
	_feedback = error if not error.is_empty() else "Đã thêm %s vào túi." % ITEMS.get_definition(id)["display_name"]
	_render()


func _start(id: String) -> void:
	if not _near(_quests.definitions[id]["offer"]):
		return
	_feedback = _quests.start(id, _now())
	if _feedback.is_empty():
		QuestManager.story.set_tracked(false)
		_panel.notify("Đã nhận · " + QuestManager.get_quest_title(id), 1)
		_open("quest", id)
	else:
		_render()


func _claim(id: String) -> void:
	var quest: Dictionary = _quests.definitions[id]
	var finish: String = quest["finish"]
	if not finish.is_empty() and not _near(finish):
		return
	var before := WalletManager.get_balance()
	var reputation: int = _quests.reputation()
	_feedback = _quests.claim(id)
	if _feedback.is_empty():
		var gains: PackedStringArray = []
		if WalletManager.get_balance() > before:
			gains.append("+" + WalletManager.format_vnd(WalletManager.get_balance()-before))
		if _quests.reputation() > reputation:
			gains.append("+%d danh tiếng" % (_quests.reputation()-reputation))
		for item: String in quest.get("reward",{}):
			var definition := preload("res://scripts/item_database.gd").get_definition(item)
			gains.append("+%d %s" % [quest.reward[item],definition.get("display_name",item)])
		var summary := "" if gains.is_empty() else "\n" + " · ".join(gains)
		_panel.notify("Hoàn thành · " + quest["title"] + summary, 1)
		_open("quest", id)
	else:
		_render()


func _finish_step(id: String, step: Dictionary, option: int) -> void:
	if not _near(step["target"]):
		return
	_feedback = _quests.advance(id, step["id"], _now(), option)
	if _feedback.is_empty():
		_feedback = step.get("note", "Đã ghi nhận mục tiêu.")
		if step["type"] == "choice":
			_open("quest", id)
			return
	elif option >= 0:
		_open_step(id, step)
		return
	_render()


func _toggle_track(id: String) -> void:
	QuestManager.story.set_tracked(false)
	_quests.track("" if _quests.tracked == id else id)
	_render()


func _guide(target: String) -> void:
	var position: Vector2 = _target_position(target)
	if position.is_finite() and _area.set_activity_waypoint(position, "" if _points.has(target) else target):
		_close()
		_panel.notify("Đã đặt mốc · " + _target_title(target))
		SaveManager.save_game()


func _target_position(target: String) -> Vector2:
	return _points[target].global_position if _points.has(target) else _area.npc_map_position(target)


func _target_title(target: String) -> String:
	return _points[target].title if _points.has(target) else LIFE.NEIGHBORS.get(target, target)


func _near(target: String) -> bool:
	if _points.has(target):
		return _close_to_point(target)
	for npc: Area2D in _interaction.nearby_npcs:
		if is_instance_valid(npc) and String(npc.name) == target and npc.overlaps_body(_player):
			return true
	return false


func _close_to_point(id: String) -> bool:
	return not _area.is_player_indoors() and _points[id].overlaps_body(_player)


func available_npc_offers() -> Dictionary:
	var offers := {}
	var now := _now()
	for id: String in _quests.definitions:
		var quest: Dictionary = _quests.definitions[id]
		var npc: String = quest["offer"]
		if not npc.begins_with("NPC_") or _quests.status(id) != SLICE.Status.NOT_STARTED:
			continue
		if not _quests.start_requirement(id, now).is_empty():
			continue
		if quest.has("kit") and not InventoryManager.project_trade({}, quest.kit)["ok"]:
			continue
		if not offers.has(npc) or id == _quests.tracked:
			offers[npc] = id
	var legacy: String = QuestManager.story.current().get("legacy", "")
	for id: String in MAIN_STORY.START_NPCS:
		if QuestManager.get_quest_status(id) != QuestManager.QuestStatus.NOT_STARTED:
			continue
		if id == "deliver_bread" and not InventoryManager.can_add_item("banh_mi"):
			continue
		var npc: String = MAIN_STORY.START_NPCS[id]
		if id == legacy or not offers.has(npc):
			offers[npc] = id
	return offers


func _tracked_marker() -> Dictionary:
	var id: String = _quests.tracked
	if id.is_empty():
		return _story.marker()
	var target: String
	match _quests.status(id):
		SLICE.Status.NOT_STARTED:
			if not _quests.start_requirement(id, _now()).is_empty():
				return {}
			target = _quests.definitions[id]["offer"]
		SLICE.Status.ACTIVE:
			target = _quests.pending_steps(id).front()["target"]
		SLICE.Status.READY:
			target = _quests.definitions[id]["finish"]
	var position: Vector2 = _target_position(target)
	return {"id": id, "position": position} if position.is_finite() else {}


func _wait_until(minute: int, weekday: int) -> void:
	var day: int = _clock.get_day()
	if weekday > 0:
		var skip: int = posmod(weekday - 1 - posmod(day - 1, 7), 7)
		day += 7 if skip == 0 and _clock.get_minutes() >= minute else skip
	elif _clock.get_minutes() >= minute:
		day += 1
	_clock.restore_day(day)
	_clock.restore_minutes(minute)
	_feedback = "Đã đến giờ."
	_render()
	SaveManager.save_game()


func _on_minute(_minute: int) -> void:
	_quests.tick(_now(), _area.quest_rain_active(), not _area.is_player_indoors())
	_hud.update_game_minute(_now())
	_refresh_points()


func _on_room_changed(_id: String, _room: Node2D) -> void:
	past.world.room_changed()
	_refresh_points()
	_story.refresh()


func _now() -> int:
	return (_clock.get_day() - 1) * SLICE.MINUTES_PER_DAY + _clock.get_minutes()


func _on_quest_changed(id: String) -> void:
	_refresh_points()
	_story.refresh()
	if not id.is_empty() and _quests.was_late(id):
		_panel.notify("Đã hết hạn · " + QuestManager.get_quest_title(id), 1)


func _speaker_id() -> Variant:
	for actor: Area2D in _interaction.nearby_npcs:
		if is_instance_valid(actor) and "display_name" in actor and actor.display_name == _dialogue.current_speaker:
			return String(actor.name)
	return LIFE.NEIGHBORS.find_key(_dialogue.current_speaker)


func _on_dialogue_started() -> void:
	var npc: Variant = _speaker_id()
	if npc != null:
		_story.flow.append_greeting(npc, _dialogue.dialogue_lines)
		if past.book.stage == 15 and npc in ["NPC_CoLan","NPC_BaSau","NPC_CoMai"] and _dialogue.casual_npc == npc:
			_dialogue.dialogue_lines.append("Tí này, rảnh lại ghé chơi nhé.")
	if npc != null and not LIFE.NEIGHBORS.has(npc):
		for step: Dictionary in QuestManager.story.current().get("steps", []):
			if step.get("npc") == npc:
				_dialogue.dialogue_lines.append(step["text"])
	for id: String in ["q05", "q15"]:
		if _quests.status(id) == SLICE.Status.ACTIVE:
			for step: Dictionary in _quests.pending_steps(id):
				if step["type"] == "talk" and step["target"] == npc and step.has("line"):
					_dialogue.dialogue_lines.append(step["line"])


func _on_dialogue_closed() -> void:
	if _dialogue.current_line_index < _dialogue.dialogue_lines.size():
		return
	var npc: Variant = _speaker_id()
	if npc == null:
		return
	var casual: bool = not _dialogue.casual_npc.is_empty() and _dialogue.casual_npc == npc
	for step: Dictionary in QuestManager.story.current().get("steps", []):
		if step.get("npc") == npc:
			casual = false
	_story.hear_neighbor(npc)
	if npc == "NPC_ChuBay" and _life.fishing.unlocked():
		_life.fishing.visit.call_deferred()
	for id: String in ["q05", "q15"]:
		if _quests.status(id) == SLICE.Status.ACTIVE:
			for step: Dictionary in _quests.pending_steps(id):
				if step["type"] == "talk" and step["target"] == npc:
					casual = false
					if _quests.advance(id, step["id"], _now()).is_empty():
						_panel.notify(step["label"])
	if casual:
		_life.memory_event.emit("visit_lan" if npc == "NPC_CoLan" else "visit_tu", npc)


func _physics_process(delta: float) -> void:
	_visit_delay -= delta
	if _visit_delay > 0.0 or _quests == null:
		return
	_visit_delay = 0.2
	if _area.is_player_indoors() or not _can_input() or _quests.status("q08") != SLICE.Status.ACTIVE:
		return
	for step: Dictionary in _quests.pending_steps("q08"):
		if _player.global_position.distance_squared_to(_points[step["target"]].global_position) <= 34.0 * 34.0:
			if _quests.advance("q08", step["id"], _now()).is_empty():
				_panel.notify("Đã ghi vào sổ tay · " + _target_title(step["target"]))


func _market_prepared() -> bool:
	return _quests.has_done("q15", "prep_mai") and _quests.has_done("q15", "prep_bay") and _quests.has_done("q15", "prep_hanh")


func _refresh_points() -> void:
	var now: int = _now()
	var outdoors: bool = not _area.is_player_indoors()
	var active: Dictionary = {}
	for id: String in _quests.definitions:
		var quest: Dictionary = _quests.definitions[id]
		match _quests.status(id):
			SLICE.Status.NOT_STARTED:
				if _points.has(quest["offer"]) and _quests.start_requirement(id, now).is_empty():
					active[quest["offer"]] = true
			SLICE.Status.ACTIVE:
				for step: Dictionary in _quests.pending_steps(id):
					if step["type"] not in ["visit", "bring", "talk"] and SLICE.is_scheduled(step, now):
						active[step["target"]] = true
			SLICE.Status.READY:
				active[quest["finish"]] = true
	var wallet_visible: bool = active.has("wallet")
	var rain_offer: bool = _quests.status("q09") == SLICE.Status.NOT_STARTED and active.has("rain_awning")
	var at_market: bool = outdoors and _area.get_current_area_id() == "cho"
	if _wallet_visible and not (at_market and wallet_visible):
		_panel._notice.cancel("market_wallet")
	if _rain_offer and not (at_market and rain_offer):
		_panel._notice.cancel("market_rain")
	if at_market:
		if wallet_visible and not _wallet_visible:
			_panel.notify("Có một chiếc ví rơi trên lối chợ. Xem mục Chiếc ví thất lạc trong {journal}.", 2, "market_wallet")
		elif rain_offer and not _rain_offer:
			_panel.notify("Mưa ở chợ · Ghé mái hiên giúp cất ghế.", 3, "market_rain")
	_wallet_visible = at_market and wallet_visible
	_rain_offer = at_market and rain_offer
	var prepared: bool = _market_prepared()
	for id: String in _points:
		var point: POINT = _points[id]
		var shown: bool = outdoors
		var alternate := false
		match point.kind:
			"wallet": shown = outdoors and wallet_visible
			"cat":
				if id == "white":
					shown = outdoors and SLICE.is_scheduled(WHITE_CAT, now)
			"chair": shown = outdoors and not _quests.has_done("q09", id)
			"awning": alternate = _quests.progress("q09").x > 0
			"gate": alternate = _quests.has_done("q14", "open_gate")
			"festival": alternate = prepared
			"clue": shown = outdoors and _quests.status("q14") > SLICE.Status.NOT_STARTED
		point.quest_relevant = active.has(id)
		var service: bool = id == "herbs" or (id == "weekend_stall" and prepared)
		point.present(shown, shown and (point.quest_relevant or service), alternate, true)
