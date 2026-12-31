extends Node2D

const FILM = preload("res://scripts/festival_cinematic.gd")
var film: FILM
var _game: Node2D
const POINT = preload("res://scripts/main_story_point.gd")
const YARD = preload("res://scripts/festival_layout.gd")
const PANEL = preload("res://scripts/ui/life_panel.gd")
const STATE = preload("res://scripts/main_story_state.gd")
const FESTIVAL_STATE = preload("res://scripts/festival_state.gd")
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
const TRAY_POINT := "market_desk"
const GUEST_NAMES := {"invite_lan": "Cô Lan", "invite_sau": "Bà Sáu", "invite_mai": "Cô Mai"}
const GUEST_REQUESTS := {
	"invite_lan": "Cô vừa ăn thử bánh, cho cô một phần nhỏ thôi nhé.",
	"invite_sau": "Bà thích đậu xanh. Cháu rắc thêm cho bà một chút nhé.",
	"invite_mai": "Cô còn phải về sạp. Gói giúp cô một phần mang đi nhé.",
}
const RICE_PORTIONS := {"invite_lan": "Nửa đĩa xôi", "invite_sau": "Xôi thêm đậu", "invite_mai": "Gói xôi lá chuối"}
const STATIONS := {"food": "prep_food", "flags": "prep_flags", "game": "prep_game"}
const GAME_ROUNDS := [
	{"stones": [0, 2, 0, 3, 0], "goal": 4, "hint": "Ô 2 có hai quân. Nếu rải sang phải, quân cuối rơi vào ô 4."},
	{"stones": [3, 0, 1, 0, 2], "goal": 3, "hint": "Thử lấy hai quân ở ô 5 và rải về bên trái."},
	{"stones": [2, 1, 4, 0, 2], "goal": 2, "hint": "Rải bốn quân từ ô 3 sang phải. Sau ô 5 sẽ vòng lại ô 1."},
]

var state: STATE
var festival: FESTIVAL_STATE
var points: Dictionary[String, POINT] = {}
var yard := YARD.new()
var flow := preload("res://scripts/quest_flow.gd").new()
var _panel: PANEL
var _area: Node
var _streamer: Node
var _player: CharacterBody2D
var _life: Node
var _clock: Node
var _open: Callable
var _close: Callable
var _feedback: String = ""
var _round: int = 0
var _pit: int = -1
var _round_result: String = ""
var _game_step: String = ""
var _tray: Array[int] = [0, 0, 0]
var _served_note: String = ""
var _portions_served: int = 0


func configure(game: Node2D, panel: PANEL, open_view: Callable, close_view: Callable) -> void:
	_game = game
	state = QuestManager.story
	festival = QuestManager.festival
	_panel = panel
	_area = game.area_manager
	_streamer = _area.get_node("ChunkStreamer")
	_player = game.player
	_life = game.get_node("LifeRpg")
	_clock = game.world_clock
	_open = open_view
	_close = close_view
	y_sort_enabled = true
	for id: String in state.points:
		var entry: Array = state.points[id]
		var location: Vector2 = _area.region_origin(entry[0]) + Vector2(entry[1], entry[2])
		var point := POINT.new()
		var kind: String = {"note": "clue", "board": "visit", "table": "desk", "stall": "festival"}.get(entry[4], entry[4])
		if id == "food":
			kind = "stall"
		point.configure(id, [entry[0], [], entry[3], kind], _player, game.interaction_manager)
		point.quest_relevant = true
		point.position = _area.nearest_walkable_position(_player, location, entry[0])
		assert(point.position.is_finite(), "Điểm truyện không thể tiếp cận: " + id)
		add_child(point)
		points[id] = point
	for id: String in festival.points:
		var entry: Array = festival.points[id]
		var location: Vector2 = _area.region_origin(entry[0]) + Vector2(entry[1], entry[2])
		var point := POINT.new()
		point.configure(id, [entry[0], [], entry[3], entry[4]], _player, game.interaction_manager)
		point.quest_relevant = true
		point.position = _area.nearest_walkable_position(_player, location, entry[0])
		assert(point.position.is_finite(), "Điểm festival không thể tiếp cận: " + id)
		add_child(point)
		points[id] = point
	add_child(flow)
	flow.setup(self)
	yard.clock = _clock
	yard.pho = game.player.life_rpg.state.pho
	yard.position = _area.region_origin("neighborhood")
	yard.set_lanterns = _area.set_festival_lanterns
	add_child(yard)
	state.changed.connect(_on_state_changed)
	festival.changed.connect(_on_festival_changed)
	_streamer.active_chunks_changed.connect(refresh)
	QuestManager.quest_updated.connect(_on_legacy_changed)
	refresh()


func add_journal_entry() -> void:
	var current: Dictionary = state.current()
	var text: String = "Cốt truyện · Đã xem cảnh kết"
	if not current.is_empty():
		text = "Cốt truyện · %s" % current["quest"]["title"]
	_panel.add_action(text, _open.bind("story", ""))
	if festival != null and festival.board_open():
		_panel.add_action("Trung thu · Bảng Chuẩn bị", _open.bind("festival_board", ""))
	if _life.fishing.unlocked() and not _life.state.fishing.shown:
		_panel.add_action(_life.fishing.journal_title(), _open_fishing)


func _open_fishing() -> void:
	_close.call()
	_life._open_panel("fish_book")


func _legacy_instructions(current: Dictionary, objective: String) -> String:
	var id: String = current["legacy"]
	match QuestManager.get_quest_status(id):
		QuestManager.QuestStatus.NOT_STARTED:
			return current["quest"]["summary"] + "\n" + objective
		QuestManager.QuestStatus.ACTIVE:
			match QuestManager.get_objective_progress(id):
				"":
					return QuestManager.get_quest_description(id)
				"not_found":
					return QuestManager.get_quest_description(id) + "\n" + objective
				"need_fish_sauce":
					return QuestManager.get_quest_description(id) + "\nNgoài giờ, Cô Hoa vẫn bán nước mắm cho Bà Sáu."
	return objective


func render_journal() -> void:
	var current: Dictionary = state.current()
	if current.is_empty():
		render_ending()
		return
	var quest: Dictionary = current["quest"]
	var chapter: int = int(quest["chapter"])
	var detail: String = "Chương %d/4 · %s" % [chapter, state.chapters[chapter - 1]]
	var objective := QuestManager.get_story_objective(current).trim_suffix(" · Xem J").trim_suffix(" · E")
	if current.has("legacy"):
		detail += "\n" + _legacy_instructions(current, objective)
	else:
		var remaining: int = current["remaining"]
		if current["intro"]:
			detail += "\n" + quest["summary"]
		if not current["intro"] or current["steps"][0]["id"] == "start_festival" or not state.tracked_target.is_empty():
			detail += "\n" + objective
		if remaining == 1 and current["steps"].size() == 1:
			var target: String = current["steps"][0]["target"]
			detail += "\nĐiểm đến · %s (%s)" % [points[target].title, _area.region_title(state.points[target][0])]
		elif not state.tracked_target.is_empty():
			detail += "\nCòn %d việc trong bước này." % remaining
		if current["steps"][0]["id"] == "photo_confirm" and not QuestManager.slice.has_done("q14", "open_gate"):
			detail += "\nTheo vỉa hè phía nam Chợ xuống Bến xe, hoặc đi về phía đông từ Trung tâm."
		if current["steps"][0]["id"] == "letter_garden" and state.did("photo_river"):
			detail += "\nChị bán lá ở đầu Xóm Vườn. Không cần quay lại cầu gỗ."
	if chapter == 4 and state.did("theme"):
		detail += "\n" + _festival_summary()
	_panel.display(quest["title"], detail)
	_panel.add_action("Theo dõi cốt truyện", _track_and_close)
	var destination := _journal_destination(current)
	if not destination.is_empty():
		_panel.add_map_preview(destination["position"], destination["caption"])
	elif current.has("legacy"):
		_panel.add_map_preview(_area.active_quest_destination(current["legacy"]), objective)
	flow.journal()
	var listed_targets: Dictionary = {}
	for step: Dictionary in current.get("steps", []):
		var target: String = step["target"]
		if listed_targets.has(target):
			continue
		listed_targets[target] = true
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
	var active_festival: Dictionary = festival.active_at(id)
	if id == "festival" and festival.watching_pending():
		_panel.display("Đêm Rằm", "Đêm hội chưa kết thúc. Xem lại từ lúc thắp đèn nhé?")
		_panel.add_action("Xem Đêm Rằm", _play_party)
		_panel.add_action("Để sau", _close)
		return
	# Keep the lantern and opening sequences accessible on the shared stage.
	if id == "festival" and not active_festival.is_empty():
		_show_festival_step(active_festival)
		return
	if flow.open_extra(id):
		return
	var pending: Array = state.current().get("steps", [])
	for step: Dictionary in pending:
		if step["target"] == id:
			if step.has("tray"):
				_render_orders(pending)
			else:
				_show_step(step)
			if not active_festival.is_empty():
				_panel.add_action("Trung thu · " + active_festival.quest.title, _show_festival_step.bind(active_festival))
			return
	if not active_festival.is_empty():
		_show_festival_step(active_festival)
		return
	if id == "tuan" and state.did("closing"):
		render_ending()
	elif id == "festival" and festival.party_done:
		_panel.display(_theme_name(), _program_summary() + "\nBàn trà vẫn mở. Tuấn đã xếp lại quân cho người muốn tập.")
		_panel.add_action("Xem lại Đêm Rằm", _play_party)
		_panel.add_action("Tập ô ăn quan", _start_game.bind(""))
		_panel.add_action("Chia xôi cùng Tuấn", _start_sharing)
		_panel.add_action("Về sân hội", _close)
	else:
		render_journal()


func _show_step(step: Dictionary) -> void:
	var detail: String = step["text"]
	if step["id"] == "photo_confirm":
		detail += "\n" + "\n".join(state.document_notes("photo"))
	elif step["id"] == "market_arrival" and QuestManager.slice.status("q04") == QuestManager.QuestStatus.ACTIVE:
		detail = "Giao kiện cho Chú Bảy ở sạp cá bên phải, tiện tay kê cân. Trên đường về, ghé hàng khô của Cô Hạnh hoặc sạp rau của Cô Mai để giúp việc thứ hai rồi hỏi chuyện món ngày hội."
	elif step["id"] == "read_letter" and state.did("photo_river"):
		detail += "\nTuấn nhắc «Chị bán lá nói nhà chị ở đầu Xóm Vườn đấy. Mình ghé nhà chị luôn nhé?»"
	elif step["id"] == "yard_story":
		detail = "\n".join(state.document_notes("letter")) + "\n" + detail
	if not _feedback.is_empty():
		detail += "\n" + _feedback
	if step["id"] == "start_festival":
		var minute: int = _clock.get_minutes()
		detail += "\n" + _festival_summary()
		detail += "\nNgày %d lúc %02d:%02d" % [_clock.get_day(), minute / 60, minute % 60]
	elif step["id"] == "join_festival":
		detail += "\nMâm xôi, dây đèn và ô ăn quan đều đã sẵn sàng trong cùng một buổi tiệc."
	if step["id"] == "market_demo" and not _served_note.is_empty():
		detail = _served_note + "\n" + detail
		_served_note = ""
	if step["id"] == "market_guest":
		var memory: bool = state.response("market_demo") == "memo"
		detail = ("«Bà nhớ hồi ai mang xửng ra cũng múc cho cả sân.»\n" if memory else (
			"«Vị đậu này giống xửng xôi bà từng ăn ở sân chung.»\n"
		)) + detail
	if step["id"] == "closing":
		detail += "\nTuấn cất quân vào hộp." if state.response("join_festival") == "play" else "\nTuấn gom lá chuối trên mâm xôi."
	detail += flow.context(step.id)
	_panel.display(String(step["title"]).trim_suffix(" · E"), detail)
	flow.actions(step)
	if DOCUMENTS.has(step.get("document")):
		_panel.add_illustration(DOCUMENTS[step["document"]])
	var options: Array = step.get("options", [])
	if step["id"] == "start_festival":
		if festival.can_open():
			_panel.add_action("Xem Bảng Chuẩn bị", _check_party)
		else:
			_panel.add_action("Xem việc còn thiếu", render_festival_board)
		_panel.add_action("Để lát nữa", _close)
	elif options.is_empty():
		_panel.add_action(step["action"], _finish.bind(step["id"], ""))
	for option: Dictionary in options:
		var callback: Callable = _finish.bind(step["id"], option["id"])
		if step["id"] == "join_festival":
			callback = _start_game.bind("join_festival") if option["id"] == "play" else _start_sharing
		_panel.add_action(option["label"], callback)
	if step["id"] == "join_festival":
		_panel.add_action("Xem lại Đêm Rằm", _play_party)
	if step["id"] == "closing":
		_panel.add_action("Hỏi Tuấn về tấm ảnh", _reminisce.bind(step, true))
		_panel.add_action("Hỏi Tuấn về chiếc bàn", _reminisce.bind(step, false))
		_panel.add_action("Rủ cả xóm chụp ảnh", _gather_neighbors.bind(step))


func _gather_neighbors(step: Dictionary) -> void:
	var detail: String = "Tuấn đếm người trong ảnh cũ. «Thiếu ba mình. Năm ấy ba đứng sau máy. Lần này chụp sao cho đủ mặt nhỉ?»"
	_panel.display("Một tấm ảnh cho năm sau", detail)
	_panel.add_illustration(DOCUMENTS["photo"])
	_panel.add_action("Hẹn giờ trên bàn", _group_photo.bind(step))
	_panel.add_action("← Trở lại với Tuấn", _show_step.bind(step))


func _group_photo(step: Dictionary) -> void:
	var detail := "Tuấn dựng điện thoại trên bàn, chạy vội về phía bồn cây."
	detail += " Bà Sáu kéo Tuấn ngồi xuống tay ghế, vừa kịp lúc máy chụp." if state.did("invite_sau") else " Cô Mai giơ tàu lá che nắng cho Tuấn. Trong ảnh, cả hai xanh như lá."
	detail += "\n«Mai mình in một tấm kẹp sau ảnh cũ. Để ba xem có tìm ra mình không.»"
	_panel.display("Đủ mặt cả xóm", detail)
	_panel.add_action("← Trở lại với Tuấn", _show_step.bind(step))


func _reminisce(step: Dictionary, photo: bool) -> void:
	var detail: String
	if photo:
		detail = "Tuấn chỉ vào người đứng cuối hàng. «Đấy là mẹ mình, nhận ra nhờ cái xửng móp một bên. Hồi nhỏ mình cứ tưởng hôm ấy mẹ đi bán xôi.»"
		detail += "\n«Nhờ dòng chữ cậu viết ở chợ, bà mới nhớ ra ai giữ ảnh.»" if state.response("market_demo") == "memo" else "\n«Bà bảo chỉ cần ngửi mùi đậu là nhớ ngay cái xửng ấy.»"
	else:
		detail = "«Chị bán lá kể ba chị đóng bàn từ mấy tấm ván thừa. Chân bàn khắc tên bọn trẻ, có cả tên mình.»" if state.did("letter_garden") else "«Hồi chị bán lá còn nhỏ, cứ tan chợ là chị chạy từ chân cầu về đây làm bài. Chị đọc lá thư rồi mới nhớ ra cái bàn.»"
		detail += "\n«Mai mình mang phấn ra kẻ ô rồi đem phần xôi còn lại cho bọn trẻ nhé.»"
	_panel.display("Chuyện bên bàn trà", detail)
	_panel.add_illustration(DOCUMENTS["photo" if photo else "letter"])
	_panel.add_action("← Trở lại với Tuấn", _show_step.bind(step))


func _start_sharing() -> void:
	_portions_served = 0
	_open.call("story_share", "")


func render_sharing() -> void:
	var guests: Array = GUEST_NAMES.keys().filter(state.did)
	if _portions_served == guests.size():
		_panel.display("Mâm xôi đã vơi", "Hai vị khách đã nhận đúng phần. Tuấn gấp lá chuối, chừa chỗ trên bàn cho ấm trà.")
		if state.did("join_festival"):
			_panel.add_action("Về sân hội", _close)
		else:
			_panel.add_action("Trở lại ngày hội", _finish.bind("join_festival", "share"))
		return
	var guest: String = guests[_portions_served]
	var detail: String = "%s · «%s»" % [GUEST_NAMES[guest], GUEST_REQUESTS[guest]]
	if not _feedback.is_empty():
		detail += "\n" + _feedback
	_panel.display("Chia xôi · %d/%d" % [_portions_served + 1, guests.size()], detail)
	for portion: String in RICE_PORTIONS:
		_panel.add_action(RICE_PORTIONS[portion], _serve_portion.bind(guest, portion))
	_panel.add_action("Về sân hội", _close)


func _program_summary() -> String:
	var rep: int = _life.reputation()
	var locked := festival.program != FESTIVAL_STATE.Program.UNSET
	var level := festival.program if locked else FESTIVAL_STATE.program_for(rep)
	var program: String = FESTIVAL_STATE.PROGRAM_NAMES[level]
	if locked:
		return "Đã khai hội · " + program
	var detail := "Danh tiếng %d · %s\n" % [rep, program]
	match level:
		FESTIVAL_STATE.Program.BASIC:
			return detail + "Mâm cỗ chung · Thêm %d điểm để rước đèn và múa lân." % (FESTIVAL_STATE.PARADE_REPUTATION - rep)
		FESTIVAL_STATE.Program.PARADE:
			return detail + "Có rước đèn và múa lân · Thêm %d điểm để bắn pháo hoa." % (FESTIVAL_STATE.FIREWORKS_REPUTATION - rep)
	return detail + "Mâm cỗ chung · Rước đèn · Múa lân · Pháo hoa"


func _show_program_progress() -> void:
	if festival.program == FESTIVAL_STATE.Program.UNSET:
		var rep: int = _life.reputation()
		var goal := FESTIVAL_STATE.PARADE_REPUTATION if rep < FESTIVAL_STATE.PARADE_REPUTATION else FESTIVAL_STATE.FIREWORKS_REPUTATION
		_panel.show_progress(rep, goal)


func render_festival_board() -> void:
	var missing: PackedStringArray = []
	for key: String in festival.pillars:
		if not festival.pillar_complete(key):
			missing.append(pillars_title(key))
	var detail := "Đã chuẩn bị đủ năm mục" if missing.is_empty() else "Còn thiếu · " + ", ".join(missing)
	_panel.display("Trung thu · Bảng Chuẩn bị", "Rực rỡ %d/6 · %s\n%s" % [festival.sparkle(), detail, _program_summary()], preload("res://assets/items/banh_trung_thu.png"))
	_show_program_progress()
	for id: String in FESTIVAL_STATE.F2_IDS + FESTIVAL_STATE.F3_IDS + FESTIVAL_STATE.F4_IDS:
		var fest_status: int = festival.status(id)
		if fest_status == FESTIVAL_STATE.LOCKED:
			continue
		var quest: Dictionary = festival.definitions[id]
		var label: String = quest["title"]
		if fest_status == FESTIVAL_STATE.AVAILABLE:
			label = "Nhận · " + label
		elif fest_status == FESTIVAL_STATE.ACTIVE:
			label = "Tiếp tục · " + label
		elif fest_status == FESTIVAL_STATE.READY:
			label = "Nhận thưởng · " + label
		else:
			label = "Đã xong · " + label
		_panel.add_action(label, _festival_action.bind(id), fest_status != FESTIVAL_STATE.COMPLETE)
	_panel.add_action("← Nhật ký", _open.bind("journal", ""))


func pillars_title(pillar: String) -> String:
	return {
		"food": "Món ăn chung", "light": "Đèn và trang trí",
		"lion": "Múa lân", "fireworks": "Pháo hoa", "union": "Đoàn kết",
	}[pillar]


func render_festival_quest(id: String) -> void:
	var quest: Dictionary = festival.definitions.get(id, {})
	if quest.is_empty():
		render_festival_board()
		return
	var fest_status: int = festival.status(id)
	var detail: String = quest["summary"]
	if fest_status == FESTIVAL_STATE.ACTIVE:
		var step: Dictionary = festival.pending_step(id)
		if step != quest["steps"].front():
			detail = step["action"]
		var target: String = step["target"]
		var region: String = _area.region_at_world_position(points[target].global_position)
		if target == "co_thuy" and region == "neighborhood":
			detail = "Cô Thủy mang sổ đăng ký tới sân chung. Cùng cô kiểm tra vùng an toàn nhé."
		detail += "\nĐiểm đến · %s (%s)" % [points[target].title, _area.region_title(region)]
	if quest["type"] == "P":
		detail += "\nTự chọn · +1 Rực rỡ"
	_panel.display(quest["title"], detail)
	if fest_status == FESTIVAL_STATE.AVAILABLE:
		_panel.add_action("Nhận việc", _start_festival.bind(id))
	elif fest_status == FESTIVAL_STATE.ACTIVE:
		var step: Dictionary = festival.pending_step(id)
		_panel.add_action("Ghim · " + points[step["target"]].title, _guide_festival.bind(step["target"]))
	elif fest_status == FESTIVAL_STATE.READY:
		_panel.add_action("Nhận %s" % WalletManager.format_vnd(int(quest["reward_money"])), _claim_festival.bind(id))
	_panel.add_action("← Bảng Chuẩn bị", _open.bind("festival_board", ""))


func _festival_action(id: String) -> void:
	var fest_status: int = festival.status(id)
	if fest_status == FESTIVAL_STATE.AVAILABLE:
		_start_festival(id)
	elif fest_status == FESTIVAL_STATE.READY:
		_claim_festival(id)
	else:
		_open.call("festival_quest", id)


func _start_festival(id: String) -> void:
	if festival.start(id):
		flow.use_stories(id)
		_notice("Đã nhận · " + festival.definitions[id]["title"])
	_open.call("festival_quest", id)


func _claim_festival(id: String) -> void:
	var message: String = festival.claim(id)
	if message.is_empty():
		message = "Hoàn thành · " + festival.definitions[id]["title"]
	_notice(message)
	render_festival_board()


func _guide_festival(target: String) -> void:
	if _area.set_activity_waypoint(points[target].global_position):
		_close.call()
		_notice("Đã ghim · " + points[target].title)


func _check_party() -> void:
	if festival.start("fest_14"):
		_notice("Tuấn mở bảng chuẩn bị.")
	render_point("festival")


func _play_party() -> void:
	if film != null or not points.festival.overlaps_body(_player):
		return
	if not festival.party_done and not festival.watching_pending():
		return
	_close.call()
	film = FILM.new()
	add_child(film)
	film.begin(_game, self)


func end_party(wish: String) -> void:
	film = null
	if festival.finish_party(wish):
		_notice("Đêm Rằm đã khép lại." if festival.did("fest_14") else "Đêm Rằm đã khép lại. Mở bảng Trung thu để nhận thưởng.")
	refresh()


func _show_festival_step(active: Dictionary) -> void:
	if active.step.id == "watch":
		if not state.did("start_festival"):
			state.finish("start_festival")
		_panel.display("Đêm Rằm", "Sân hội đã sẵn sàng.")
		_panel.add_action("Xem Đêm Rằm", _play_party)
		return
	var step: Dictionary = active["step"]
	var opening: bool = step.id in ["check_board", "open_party"]
	var detail: String = step["text"]
	if opening:
		detail += "\n" + _program_summary()
	if step.id == "stall_peace":
		detail += "\nBà Sáu kể thêm về nồi chè. " + flow.tale("recipe_sau")
	_panel.display(active["quest"]["title"] + " · " + step["title"], detail)
	if opening:
		_show_program_progress()
	var options: Array = step.get("options", [])
	if options.is_empty():
		_panel.add_action(step["action"], _finish_festival.bind(active["id"], step["id"], ""))
	else:
		for option: Dictionary in options:
			var label: String = option["label"]
			if option.id == "later" and _clock.get_minutes() >= 1140:
				label = "Đợi thêm 30 phút"
			_panel.add_action(label, _finish_festival.bind(active["id"], step["id"], option["id"]))
	for quest: Dictionary in festival.quests:
		if quest.id == active.id or festival.status(quest.id) != FESTIVAL_STATE.ACTIVE:
			continue
		var other: Dictionary = festival.pending_step(quest.id)
		if other.get("target") == step.target:
			_panel.add_action("Cùng chỗ · " + quest.title, _show_festival_step.bind({"id": quest.id, "quest": quest, "step": other}))
	if step.id != "check_board":
		_panel.add_action("Chuẩn bị thêm" if opening else "Để sau", _close)


func _finish_festival(id: String, step_id: String, option: String) -> void:
	var step: Dictionary = festival.pending_step(id)
	if step.get("id") != step_id:
		return
	var point: POINT = points[step["target"]]
	if _area.is_player_indoors() or not point.overlaps_body(_player):
		_close.call()
		return
	var message: String = festival.advance(id, step_id, option, _life.reputation())
	if not message.is_empty():
		_panel.notify(message)
		_show_festival_step({"id": id, "quest": festival.definitions[id], "step": step})
		return
	if step_id == "stall_peace":
		state.remember("recipe_sau")
	var confirmation: String = "Trung thu · " + step["title"]
	for answer: Dictionary in step.get("options", []):
		if answer["id"] == option:
			confirmation = answer["feedback"]
	if step_id == "open_party":
		if not state.finish("start_festival"):
			_close.call()
			return
		if option == "later":
			var later: int = 1140 if _clock.get_minutes() < 1140 else _clock.get_minutes() + 30
			if later >= 1440:
				_clock.restore_day(_clock.get_day() + 1)
			_clock.restore_minutes(later % 1440)
		_notice(confirmation)
		_play_party()
		return
	_notice(confirmation)
	if step_id == "check_board" and option == "wait":
		_close.call()
		return
	var next: Dictionary = festival.pending_step(id)
	if festival.status(id) == FESTIVAL_STATE.ACTIVE and next.get("target") == point.id:
		_show_festival_step({"id": id, "quest": festival.definitions[id], "step": next})
	else:
		_close.call()


func _serve_portion(guest: String, portion: String) -> void:
	if guest == portion:
		_portions_served += 1
		_feedback = ""
	else:
		_feedback = "Tuấn giữ lại đĩa xôi. Thử nghe kỹ lời khách dặn nhé."
	render_sharing()


func _render_orders(pending: Array) -> void:
	var stock: Array[int] = _tray_stock(pending)
	var detail: String = "Đã giao %d/%d phiếu · Chọn phiếu phục vụ tiếp.\nCòn %s." % [
		TRAY_STEPS.size() - pending.size(), TRAY_STEPS.size(), _tray_summary(stock)
	]
	if not _served_note.is_empty():
		detail += "\n" + _served_note
		_served_note = ""
	_panel.display("Phiếu quầy xôi", detail)
	for step: Dictionary in pending:
		_panel.add_action(step["title"], _open.bind("story_tray", step["id"]))


func render_tray(id: String) -> void:
	var pending: Array = state.current().get("steps", [])
	for step: Dictionary in pending:
		if step["id"] == id and step.has("tray"):
			_render_tray(step, _tray_stock(pending))
			return
	render_point(TRAY_POINT)


func _tray_stock(pending: Array) -> Array[int]:
	var stock: Array[int] = [0, 0, 0]
	for step: Dictionary in pending:
		for index: int in TRAY_ITEMS.size():
			stock[index] += int(step["tray"][index])
	return stock


func _tray_summary(amounts: Array[int]) -> String:
	return "%d lá · %d muỗng xôi · %d muỗng đậu" % [amounts[0], amounts[1], amounts[2]]


func _render_tray(step: Dictionary, stock: Array[int]) -> void:
	var detail: String = step["text"] + "\nTrên khay · " + _tray_summary(_tray)
	if not _feedback.is_empty():
		detail += "\n" + _feedback
	_panel.display(step["title"], detail)
	var add_labels: Array[String] = []
	var remove_labels: Array[String] = []
	var no_add: Array[int] = []
	var no_remove: Array[int] = []
	for index: int in TRAY_ITEMS.size():
		var label: String = TRAY_ITEMS[index].to_lower()
		add_labels.append("Thêm " + label)
		remove_labels.append("Bớt " + label)
		if _tray[index] >= stock[index]:
			no_add.append(index)
		if _tray[index] == 0:
			no_remove.append(index)
	_panel.add_action_row(add_labels, _change_tray.bind(1, step, stock), true, no_add)
	_panel.add_action_row(remove_labels, _change_tray.bind(-1, step, stock), true, no_remove)
	_panel.add_action(step["action"], _submit_tray.bind(step))
	_panel.add_action("← Chọn phiếu khác", _open.bind("story_point", TRAY_POINT))


func _change_tray(index: int, change: int, step: Dictionary, stock: Array[int]) -> void:
	_tray[index] = clampi(_tray[index] + change, 0, stock[index])
	_feedback = ""
	_render_tray(step, stock)


func _submit_tray(step: Dictionary) -> void:
	for index: int in TRAY_ITEMS.size():
		if _tray[index] != int(step["tray"][index]):
			_feedback = "Cô Mai nhắc xem lại lượng %s trên phiếu." % TRAY_ITEMS[index].to_lower()
			render_tray(step["id"])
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
	var detail: String = (
		"Ba dấu trong ảnh · Mái ngói dài, nền gạch phẳng và hai vạch phấn."
		if photo else "«Gửi người mang lá chuối qua cầu. Nếu hội lại mở, mình xin giữ một bàn nhỏ ở sân chung để mọi người còn chỗ ngồi.»\nMặt sau · Đầu Xóm Vườn, cạnh lối xuống cầu."
	)
	for note: String in state.document_notes(id):
		detail += "\n" + note
	if photo and state.did("photo_confirm"):
		detail += "\nTuấn đã xác nhận ảnh chụp từ sân trường Hoa Sen."
	_panel.display("Tấm ảnh cũ" if photo else "Lá thư chưa gửi", detail)
	_panel.add_illustration(DOCUMENTS[id])
	if photo and state.did("take_photo"):
		_panel.add_action("Xem góc ảnh", _life.past.clue.bind(8))
	_panel.add_action("← Cốt truyện", _open.bind("story", ""))
	_panel.add_action("← Sổ tay", _open.bind("collection", ""))


func add_keepsakes() -> void:
	if _has_recipe_notes():
		_panel.add_action("Ghi chép công thức · Chợ", _open.bind("story_document", "recipe"))
	if state.did("take_photo"):
		_panel.add_action("Tấm ảnh cũ · Một Góc Phố Nhỏ", _open.bind("story_document", "photo"))
	if state.did("read_letter"):
		_panel.add_action("Lá thư chưa gửi · Một Góc Phố Nhỏ", _open.bind("story_document", "letter"))


func _has_recipe_notes() -> bool:
	return state.did("recipe_mai") or state.did("recipe_hanh")


func _festival_summary() -> String:
	var guests: PackedStringArray = []
	for id: String in GUEST_NAMES:
		if state.did(id):
			guests.append(GUEST_NAMES[id])
	var stations: PackedStringArray = []
	if state.did("prep_food"):
		stations.append("bàn trà" if state.response("prep_food") == "tea" else "mâm xôi")
	if state.did("prep_flags"):
		stations.append("cờ xanh lá" if state.response("prep_flags") == "leaf" else "cờ vàng nắng")
	if state.did("prep_game"):
		stations.append("ô ăn quan")
	var detail: String = _theme_name()
	if not guests.is_empty():
		detail += " · Đã mời " + ", ".join(guests)
	if not stations.is_empty():
		detail += "\nĐã chuẩn bị · " + ", ".join(stations)
	return detail


func render_ending() -> void:
	var detail: String = _festival_summary() + "\n" + _program_summary()
	detail += "\nBạn đã chơi ô ăn quan cùng Tuấn." if state.response("join_festival") == "play" else "\nBạn đã chia xôi cho hàng xóm."
	if QuestManager.slice.status("q04") == QuestManager.QuestStatus.COMPLETED:
		detail += "\nChú Bảy nhờ gửi lời cảm ơn Cô Hoa về kiện hàng."
	if QuestManager.slice.status("q14") == QuestManager.QuestStatus.COMPLETED:
		detail += "\nBác Tư ghé qua lối hẻm bạn đã mở."
	if QuestManager.slice.status("q15") == QuestManager.QuestStatus.COMPLETED:
		detail += "\nCó cả giỏ rau từ phiên chợ cuối tuần."
	if _life.affinity("NPC_CoLan") >= 3:
		detail += "\nCô Lan gửi thêm bánh cuối mẻ."
	detail += "\nHội vẫn mở. Bạn có thể ở lại hoặc đi tiếp."
	_panel.display("Một Góc Phố Nhỏ", detail + _life.past.ending())
	_panel.add_action("Tiếp tục chơi", _close)
	_panel.add_action("Xem lại tấm ảnh", _open.bind("story_document", "photo"))
	if state.p7.stage == 15 and not state.p7.played:
		_panel.add_action("Chơi nốt ván với Tuấn", _life.past.final_game)


func marker() -> Dictionary:
	if not state.tracked:
		return {}
	var current: Dictionary = state.current()
	if current.is_empty():
		return {}
	return _journal_destination(current)


func _journal_destination(current: Dictionary) -> Dictionary:
	var id: String = current["quest"]["id"]
	if current.has("legacy"):
		var legacy: String = current["legacy"]
		if QuestManager.get_quest_status(legacy) != QuestManager.QuestStatus.NOT_STARTED:
			return {}
		return {"id": id, "position": _area.npc_map_position(START_NPCS[legacy]), "caption": current["quest"]["title"]}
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
	return {"id": id, "position": points[target].global_position, "caption": points[target].title}


func owns_target(target: Area2D) -> bool:
	var point := target as POINT
	if point == null or points.get(point.id) != point:
		return false
	return point.actionable and point.overlaps_body(_player)


func hear_neighbor(npc: String) -> void:
	flow.prepare_greeting(npc)
	for step: Dictionary in state.current().get("steps", []):
		if step.get("npc") == npc and state.finish(step["id"]):
			flow.after(step.id)
			_notice("Cốt truyện · " + step["title"])
			return


func refresh() -> void:
	if film != null:
		return
	var outdoors: bool = not _area.is_player_indoors()
	var active: Dictionary = {}
	var trays: int = TRAY_STEPS.filter(state.did).size()
	var market_sign: String = state.response("market_demo")
	for step: Dictionary in state.current().get("steps", []):
		active[step["target"]] = true
	for fest_id: String in FESTIVAL_STATE.F2_IDS + FESTIVAL_STATE.F3_IDS + FESTIVAL_STATE.F4_IDS:
		if festival.status(fest_id) == FESTIVAL_STATE.ACTIVE:
			var festival_step: Dictionary = festival.pending_step(fest_id)
			active[festival_step["target"]] = true
	flow.prepare(active)
	for id: String in points:
		var point: POINT = points[id]
		var loaded: bool = outdoors and _streamer.is_position_active(point.global_position)
		if point.monitoring != loaded:
			point.monitoring = loaded
		var scenery: bool = (id == "shared_yard" and state.did("restore_yard")) or (
			id == "festival" and state.did("start_festival")
		)
		if festival.points.has(id):
			scenery = _festival_point_relevant(id)
		if id == "shared_yard":
			point.table_placed = state.did("clear_yard")
		elif STATIONS.has(id):
			# The neighbors host the remaining station. Its quest response stays empty.
			scenery = state.did(STATIONS[id]) or state.did("start_festival")
			point.set_station(state.response(STATIONS[id]))
		elif MARKET_STALLS.has(id):
			scenery = state.did(MARKET_STALLS[id])
		elif id == "market_desk":
			scenery = trays > 0
			point.set_market_display(trays, market_sign)
		var ending: bool = id == "tuan" and state.did("closing")
		var replay: bool = id == "festival" and festival.party_done
		var available: bool = loaded and (active.has(id) or ending or replay)
		var visible_outdoors: bool = loaded and (scenery or id == "shared_yard")
		point.present(available or visible_outdoors, available, scenery, scenery)
		if id == "festival":
			var invited: Array[String] = []
			if loaded and scenery:
				for guest: String in GUEST_NAMES:
					if state.did(guest):
						invited.append(guest)
				if QuestManager.slice.status("q14") == QuestManager.QuestStatus.COMPLETED:
					invited.append("alley")
			point.set_festival("shared", invited,
				scenery and QuestManager.slice.status("q15") == QuestManager.QuestStatus.COMPLETED,
				scenery and _life.affinity("NPC_CoLan") >= 3)
	var phase := ""
	if outdoors and _streamer.is_position_active(points["festival"].global_position):
		if state.did("start_festival"):
			phase = "after_party" if festival.party_done else "preparation"
		elif STATIONS.values().any(state.did):
			phase = "preparation"
	yard.present(points, phase, festival.sparkle())


func _festival_point_relevant(point_id: String) -> bool:
	for id: String in FESTIVAL_STATE.F2_IDS + FESTIVAL_STATE.F3_IDS + FESTIVAL_STATE.F4_IDS:
		var quest: Dictionary = festival.definitions[id]
		if festival.status(id) == FESTIVAL_STATE.LOCKED:
			continue
		for step: Dictionary in quest["steps"]:
			if step["target"] == point_id:
				return true
	return false


func _finish(id: String, option: String) -> void:
	if id in ["meet_lan", "meet_sau"]:
		var greeting := state.step_data(id)
		if not _area.is_player_indoors() and points[greeting.target].overlaps_body(_player):
			flow.prepare_greeting(greeting.npc)
	for step: Dictionary in state.current().get("steps", []):
		if step["id"] != id:
			continue
		var point: POINT = points[step["target"]]
		if id == "photo_confirm" and not flow.meetings.local_site.is_empty() and not point.overlaps_body(_player):
			point = points[flow.meetings.local_site]
		if _area.is_player_indoors() or not point.overlaps_body(_player):
			_close.call()
			return
		if state.finish(id, option):
			flow.after(id)
			_feedback = ""
			var confirmation: String = step.get("served", "Cốt truyện · " + step["title"])
			for answer: Dictionary in step.get("options", []):
				if answer["id"] == option:
					confirmation = answer["feedback"]
					break
			var notice: String = _notice(confirmation + flow.result)
			if flow.follow_up(id):
				return
			if id == "closing":
				_open.call("story_ending", "")
			else:
				var pending: Array = state.current().get("steps", [])
				if pending.any(func(next: Dictionary) -> bool: return next["target"] == point.id):
					if step.has("tray"):
						_served_note = notice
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
	return "Đêm Rằm ở sân chung"


func _track_and_close(id: String = "") -> void:
	if not QuestManager.slice.tracked.is_empty():
		QuestManager.slice.track("")
	state.set_tracked(true, id)
	_close.call()
	_notice("Đã theo dõi cốt truyện." if id.is_empty() else "Đã ghim · " + points[id].title)


func _notice(message: String) -> String:
	if not SaveManager.save_game():
		message += " · Chưa ghi được bản lưu."
	_panel.notify(message, 1)
	return message


func _on_state_changed(_id: String) -> void:
	refresh()
	_area.refresh_activity_markers()
	if _id == "story_04" and _life.fishing.unlocked() and not InventoryManager.owns_rod():
		_life._panel.notify("Chú Bảy có cần câu tặng bạn. Xem sổ sinh hoạt ({life}).")
	if _id == "story_09" and state.did("restore_yard"):
		_life._panel.notify("Chú Bảy đang gom cá cho mâm cỗ. Xem sổ sinh hoạt ({life}).")


func _on_festival_changed(_id: String) -> void:
	refresh()
	_area.refresh_activity_markers()


func _on_legacy_changed(id: String, _status: int) -> void:
	if START_NPCS.has(id):
		refresh()
		_area.refresh_activity_markers()
