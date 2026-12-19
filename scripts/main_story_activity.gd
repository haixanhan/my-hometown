extends Node2D

const POINT = preload("res://scripts/main_story_point.gd")
const PANEL = preload("res://scripts/ui/life_panel.gd")
const STATE = preload("res://scripts/main_story_state.gd")
const DOCUMENTS := {
	"photo": preload("res://assets/items/story_photo.png"),
	"letter": preload("res://assets/items/story_letter.png"),
}
const START_NPCS := {
	"deliver_bread": "NPC_CoLan", "find_lost_cat": "NPC_BacTu", "buy_fish_sauce": "NPC_BaSau",
}
const SIDE_QUESTS := [["q07", "q08"], ["q01", "q03", "q04", "q05", "q10", "q13"], ["q14"], ["q15"]]
const MARKET_STALLS := {"greens": "help_greens", "fish": "help_fish", "dry": "help_dry"}
const TRAY_STEPS: Array[String] = ["market_tray_one", "market_tray_two", "market_tray_three"]
const TRAY_ITEMS: Array[String] = ["Lá lót", "Xôi", "Đậu"]
const TRAY_LIMIT: int = 4
const GAME_ROUNDS := [
	{"stones": [0, 2, 0, 3, 0], "goal": 4, "hint": "Ô 2 có hai quân. Nếu rải sang phải, quân cuối rơi vào ô 4."},
	{"stones": [3, 0, 1, 0, 2], "goal": 3, "hint": "Thử lấy hai quân ở ô 5 và rải về bên trái."},
	{"stones": [2, 1, 4, 0, 2], "goal": 2, "hint": "Rải bốn quân từ ô 3 sang phải. Sau ô 5 sẽ vòng lại ô 1."},
]

var state: STATE
var points: Dictionary[String, POINT] = {}
var _panel: PANEL
var _area: Node
var _player: CharacterBody2D
var _life: Node
var _open: Callable
var _close: Callable
var _feedback: String = ""
var _round: int = 0
var _pit: int = -1
var _round_result: String = ""
var _game_step: String = ""
var _tray: Array[int] = [0, 0, 0]


func configure(game: Node2D, panel: PANEL, open_view: Callable, close_view: Callable) -> void:
	state = QuestManager.story
	_panel = panel
	_area = game.area_manager
	_player = game.player
	_life = game.get_node("LifeRpg")
	_open = open_view
	_close = close_view
	y_sort_enabled = true
	for id: String in state.points:
		var entry: Array = state.points[id]
		var location: Vector2 = _area.region_origin(entry[0]) + Vector2(entry[1], entry[2])
		var point := POINT.new()
		var kind: String = {"note": "clue", "board": "visit", "table": "desk", "stall": "festival"}.get(entry[4], entry[4])
		point.configure(id, [entry[0], [], entry[3], kind], _player, game.interaction_manager)
		point.quest_relevant = true
		point.position = _area.nearest_walkable_position(_player, location, entry[0])
		assert(point.position.is_finite(), "Điểm truyện không thể tiếp cận: " + id)
		add_child(point)
		points[id] = point
	state.changed.connect(_on_state_changed)
	QuestManager.quest_updated.connect(_on_legacy_changed)
	refresh()


func add_journal_entry() -> void:
	var current: Dictionary = state.current()
	var text: String = "Cốt truyện · Đã xem cảnh kết"
	if not current.is_empty():
		text = "Cốt truyện · %s" % current["quest"]["title"]
	_panel.add_action(text, _open.bind("story", ""))


func render_journal() -> void:
	var current: Dictionary = state.current()
	if current.is_empty():
		render_ending()
		return
	var quest: Dictionary = current["quest"]
	var chapter: int = int(quest["chapter"])
	var detail: String = "Chương %d/4 · %s\n%s" % [chapter, state.chapters[chapter - 1], quest["summary"]]
	if current.has("legacy"):
		var legacy: String = current["legacy"]
		var objective: String = QuestManager.get_quest_objective(legacy)
		detail += "\n" + (current["text"] if objective.is_empty() else objective)
		if legacy == "buy_fish_sauce" and QuestManager.get_objective_progress(legacy) == "need_fish_sauce":
			detail += "\nNgoài giờ, quầy Cô Hoa vẫn bán phần nước mắm cho Bà Sáu."
	else:
		var remaining: int = current["remaining"]
		if remaining == 1 and current["steps"].size() == 1:
			var target: String = current["steps"][0]["target"]
			detail += "\nĐiểm đến · %s (%s)" % [points[target].title, _area.region_title(state.points[target][0])]
		elif remaining == current["steps"].size():
			detail += "\nCòn %d mục tiêu dưới đây." % remaining
		else:
			detail += "\nChọn %d trong %d mục tiêu dưới đây." % [remaining, current["steps"].size()]
	_panel.display(quest["title"], detail)
	_panel.add_action("Theo dõi cốt truyện", _track_and_close)
	for step: Dictionary in current.get("steps", []):
		var target: String = step["target"]
		var region: String = _area.region_title(state.points[target][0])
		_panel.add_action("Ghim · %s (%s)" % [points[target].title, region], _track_and_close.bind(target))
	if chapter == 2 and _has_recipe_notes():
		_panel.add_action("Ghi chép công thức", _open.bind("story_document", "recipe"))
	for id: String in SIDE_QUESTS[chapter - 1]:
		if QuestManager.slice.status(id) != QuestManager.QuestStatus.COMPLETED:
			_panel.add_action("Việc phụ · " + QuestManager.get_quest_title(id), _open.bind("quest", id))
	if state.did("take_photo"):
		_panel.add_action("Xem tấm ảnh cũ", _open.bind("story_document", "photo"))
	if state.did("read_letter"):
		_panel.add_action("Đọc lá thư cũ", _open.bind("story_document", "letter"))
	_panel.add_action("← Nhật ký nhiệm vụ", _open.bind("journal", ""))


func render_point(id: String) -> void:
	for step: Dictionary in state.current().get("steps", []):
		if step["target"] == id:
			_show_step(step)
			return
	if id == "tuan" and state.did("closing"):
		render_ending()
	elif id == "festival" and state.did("closing"):
		_panel.display(_theme_name(), "Bàn trà vẫn mở. Tuấn đã xếp lại quân cho người muốn tập.")
		_panel.add_action("Tập ô ăn quan", _start_game.bind(""))
	else:
		render_journal()


func _show_step(step: Dictionary) -> void:
	var detail: String = step["text"]
	if not _feedback.is_empty():
		detail += "\n" + _feedback
	if step["id"] == "join_festival":
		detail += "\nChủ đề · " + _theme_name()
	if step["id"] == "market_guest":
		var memory: bool = state.response("market_demo") == "memo"
		detail = ("«Bà nhớ hồi ai mang xửng ra cũng múc cho cả sân.»\n" if memory else (
			"«Vị đậu này giống xửng xôi bà từng ăn ở sân chung.»\n"
		)) + detail
	if step["id"] == "closing":
		detail += "\nTuấn cất quân vào hộp." if state.response("join_festival") == "play" else "\nTuấn gom lá chuối trên mâm xôi."
	if step.has("tray"):
		_render_tray(step, detail)
		return
	_panel.display(step["title"], detail)
	if DOCUMENTS.has(step.get("document")):
		_panel.add_illustration(DOCUMENTS[step["document"]])
	var options: Array = step.get("options", [])
	if options.is_empty():
		_panel.add_action(step["action"], _finish.bind(step["id"], ""))
	for option: Dictionary in options:
		var callback: Callable = _finish.bind(step["id"], option["id"])
		if step["id"] == "join_festival" and option["id"] == "play":
			callback = _start_game.bind("join_festival")
		_panel.add_action(option["label"], callback)


func _render_tray(step: Dictionary, detail: String) -> void:
	_panel.display(step["title"], detail + "\nChọn món để thêm một phần. Qua %d sẽ trở về 0." % TRAY_LIMIT)
	var labels: Array[String] = []
	for index: int in TRAY_ITEMS.size():
		labels.append("%s · %d" % [TRAY_ITEMS[index], _tray[index]])
	_panel.add_action_row(labels, _add_to_tray.bind(step), true)
	_panel.add_action(step["action"], _submit_tray.bind(step))
	_panel.add_action("Xếp lại khay", _clear_tray.bind(step), _tray != [0, 0, 0])


func _add_to_tray(index: int, step: Dictionary) -> void:
	_tray[index] = (_tray[index] + 1) % (TRAY_LIMIT + 1)
	_feedback = ""
	_show_step(step)


func _clear_tray(step: Dictionary) -> void:
	clear_feedback()
	_show_step(step)


func _submit_tray(step: Dictionary) -> void:
	for index: int in TRAY_ITEMS.size():
		if _tray[index] != int(step["tray"][index]):
			_feedback = "Cô Mai nhắc xem lại lượng %s trên phiếu." % TRAY_ITEMS[index].to_lower()
			_show_step(step)
			return
	_finish(step["id"], "")


func _start_game(step: String) -> void:
	_round = 0
	_pit = -1
	_round_result = ""
	_game_step = step
	_open.call("story_game", "")


func render_game() -> void:
	var finished: bool = _round == GAME_ROUNDS.size()
	var detail: String = "Tuấn đặt quân vào bàn. Chọn một ô có quân rồi rải lần lượt sang trái hoặc phải."
	if finished:
		_panel.display("Ô ăn quan · Đã tập xong", _round_result)
		if _game_step.is_empty():
			_panel.add_action("Tập lại", _start_game.bind(""))
			_panel.add_action("Về sân hội", _close)
		else:
			_panel.add_action("Trở lại ngày hội", _finish.bind(_game_step, "play"))
		return
	var round: Dictionary = GAME_ROUNDS[_round]
	detail += "\nQuân cuối cần rơi vào ô %d." % round["goal"]
	if not _round_result.is_empty():
		detail += "\n" + _round_result
	_panel.display("Ô ăn quan · Lượt %d/%d" % [_round + 1, GAME_ROUNDS.size()], detail)
	var labels: Array[String] = []
	for index: int in round["stones"].size():
		labels.append("%s%d · %d" % ["› " if index == _pit else "", index + 1, round["stones"][index]])
	_panel.add_action_row(labels, _select_pit, true)
	if _pit != -1:
		_panel.add_action("Rải sang trái", _sow.bind(-1))
		_panel.add_action("Rải sang phải", _sow.bind(1))
	_panel.add_action("Hỏi Tuấn", _show_game_hint)
	_panel.add_action("Về sân hội", _close)


func _select_pit(index: int) -> void:
	if int(GAME_ROUNDS[_round]["stones"][index]) == 0:
		_round_result = "Ô %d đang trống. Chọn một ô có quân." % (index + 1)
		_pit = -1
	else:
		_pit = index
		_round_result = "Đã nhấc %d quân từ ô %d." % [GAME_ROUNDS[_round]["stones"][index], index + 1]
	render_game()


func _show_game_hint() -> void:
	_round_result = GAME_ROUNDS[_round]["hint"]
	render_game()


func _sow(direction: int) -> void:
	var round: Dictionary = GAME_ROUNDS[_round]
	var board: Array = round["stones"].duplicate()
	var count: int = board[_pit]
	board[_pit] = 0
	var finish: int = _pit
	for stone: int in count:
		finish = posmod(finish + direction, board.size())
		board[finish] += 1
	_pit = -1
	_round_result = "Quân cuối rơi vào ô %d · Bàn sau lượt: %s." % [
		finish + 1, " / ".join(board.map(func(value: int) -> String: return str(value)))
	]
	if finish + 1 == int(round["goal"]):
		_round += 1
	else:
		_round_result += " Tuấn xếp lại bàn để thử tiếp."
	render_game()


func render_document(id: String) -> void:
	if id == "recipe":
		var notes: PackedStringArray = []
		if state.did("recipe_mai"):
			notes.append("Cô Mai · Ngâm nếp nguyên hạt từ đêm, hấp rồi mang cả xửng đến sân chung.")
		if state.did("recipe_hanh"):
			notes.append("Cô Hạnh · Đậu xanh đãi vỏ trộn với nếp hấp. Bà cụ ở cầu mang lá chuối đến lót đĩa.")
		_panel.display("Ghi chép công thức", "\n".join(notes))
		_panel.add_action("← Cốt truyện", _open.bind("story", ""))
		return
	var photo: bool = id == "photo"
	_panel.display("Tấm ảnh cũ" if photo else "Lá thư chưa gửi", (
		"Mái ngói, hai vạch phấn và mấy người đang mang đồ qua sân."
		if photo else "Gửi người mang lá chuối qua cầu. Nếu hội lại mở, mình xin giữ một bàn nhỏ ở sân chung."
	))
	_panel.add_illustration(DOCUMENTS[id])
	_panel.add_action("← Cốt truyện", _open.bind("story", ""))


func add_keepsakes() -> void:
	if _has_recipe_notes():
		_panel.add_action("Ghi chép công thức · Chợ", _open.bind("story_document", "recipe"))
	if state.did("take_photo"):
		_panel.add_action("Tấm ảnh cũ · Một Góc Phố Nhỏ", _open.bind("story_document", "photo"))
	if state.did("read_letter"):
		_panel.add_action("Lá thư chưa gửi · Một Góc Phố Nhỏ", _open.bind("story_document", "letter"))


func _has_recipe_notes() -> bool:
	return state.did("recipe_mai") or state.did("recipe_hanh")


func render_ending() -> void:
	var detail: String = "Chương 4/4 · %s\nBàn ở sân chung lại có người ghé. Tấm ảnh và lá thư đã có một chỗ trong sổ tay." % _theme_name()
	detail += "\nỞ lại chơi tự do, ghé hội hoặc làm tiếp những việc còn lại."
	if QuestManager.slice.status("q14") == 3:
		detail += "\nCửa hẻm đã mở, hàng xóm ghé sân theo lối quen."
	if QuestManager.slice.status("q15") == 3:
		detail += "\nCác tiểu thương kể thêm về phiên chợ đã cùng chuẩn bị."
	if _life.affinity("NPC_CoLan") >= 3:
		detail += "\nCô Lan để riêng mấy ổ bánh cuối mẻ cho những người đã giúp cô."
	_panel.display("Một Góc Phố Nhỏ", detail)
	_panel.add_action("Tiếp tục chơi", _close)
	_panel.add_action("Xem lại tấm ảnh", _open.bind("story_document", "photo"))


func marker() -> Dictionary:
	if not state.tracked:
		return {}
	var current: Dictionary = state.current()
	if current.is_empty():
		return {}
	var id: String = current["quest"]["id"]
	if current.has("legacy"):
		var legacy: String = current["legacy"]
		if QuestManager.get_quest_status(legacy) != QuestManager.QuestStatus.NOT_STARTED:
			return {}
		return {"id": id, "position": _area.npc_map_position(START_NPCS[legacy])}
	var first: Dictionary = current["steps"].front()
	var target: String = first["target"]
	var origin: Vector2 = _area.player_map_position()
	var closest: float = origin.distance_squared_to(points[target].global_position)
	for step: Dictionary in current["steps"]:
		var candidate: String = step["target"]
		if candidate == state.tracked_target:
			target = candidate
			break
		var gap: float = origin.distance_squared_to(points[candidate].global_position)
		if gap < closest:
			closest = gap
			target = candidate
	return {"id": id, "position": points[target].global_position}


func owns_target(target: Area2D) -> bool:
	var point := target as POINT
	if point == null or points.get(point.id) != point:
		return false
	return point.actionable and point.overlaps_body(_player)


func hear_neighbor(npc: String) -> void:
	for step: Dictionary in state.current().get("steps", []):
		if step.get("npc") == npc and state.finish(step["id"]):
			_notice("Cốt truyện · " + step["title"])
			return


func refresh() -> void:
	var outdoors: bool = not _area.is_player_indoors()
	var active: Dictionary = {}
	var trays: int = TRAY_STEPS.filter(state.did).size()
	var market_sign: String = state.response("market_demo")
	for step: Dictionary in state.current().get("steps", []):
		active[step["target"]] = true
	for id: String in points:
		var point: POINT = points[id]
		var scenery: bool = (id == "shared_yard" and state.did("restore_yard")) or (
			id == "festival" and state.did("start_festival")
		)
		if MARKET_STALLS.has(id):
			scenery = state.did(MARKET_STALLS[id])
		elif id == "market_desk":
			scenery = trays > 0
			point.set_market_display(trays, market_sign)
		var ending: bool = id == "tuan" and state.did("closing")
		var replay: bool = id == "festival" and state.did("closing")
		point.festival_theme = state.response("theme")
		var available: bool = outdoors and (active.has(id) or ending or replay)
		var visible_outdoors: bool = outdoors and (scenery or id == "shared_yard")
		point.present(available or visible_outdoors, available, scenery, scenery)
		if id == "festival" and outdoors and scenery:
			var invited: Array[String] = []
			for guest: String in ["invite_lan", "invite_sau", "invite_mai"]:
				if state.did(guest):
					invited.append(guest)
			if QuestManager.slice.status("q14") == QuestManager.QuestStatus.COMPLETED:
				invited.append("alley")
			point.set_guests(invited)


func _finish(id: String, option: String) -> void:
	for step: Dictionary in state.current().get("steps", []):
		if step["id"] != id:
			continue
		var point: POINT = points[step["target"]]
		if _area.is_player_indoors() or not point.overlaps_body(_player):
			_close.call()
			return
		if state.finish(id, option):
			_feedback = ""
			var confirmation: String = "Cốt truyện · " + step["title"]
			for answer: Dictionary in step.get("options", []):
				if answer["id"] == option:
					confirmation = answer["feedback"]
					break
			_notice(confirmation)
			if id == "closing":
				_open.call("story_ending", "")
			else:
				var pending: Array = state.current().get("steps", [])
				if pending.any(func(next: Dictionary) -> bool: return next["target"] == point.id):
					_open.call("story_point", point.id)
				else:
					_close.call()
			return
		for answer: Dictionary in step.get("options", []):
			if answer["id"] == option:
				_feedback = answer["feedback"]
				_show_step(step)
				return


func clear_feedback() -> void:
	_feedback = ""
	_tray.fill(0)


func _theme_name() -> String:
	return "Bếp hàng xóm" if state.response("theme") == "kitchen" else "Sân chơi tuổi thơ"


func _track_and_close(id: String = "") -> void:
	if not QuestManager.slice.tracked.is_empty():
		QuestManager.slice.track("")
	state.set_tracked(true, id)
	_close.call()
	_notice("Đã theo dõi cốt truyện." if id.is_empty() else "Đã ghim · " + points[id].title)


func _notice(message: String) -> void:
	if not SaveManager.save_game():
		message += " · Chưa ghi được bản lưu."
	_panel.notify(message)


func _on_state_changed(_id: String) -> void:
	refresh()
	_area.refresh_activity_markers()


func _on_legacy_changed(id: String, _status: int) -> void:
	if START_NPCS.has(id):
		refresh()
		_area.refresh_activity_markers()
