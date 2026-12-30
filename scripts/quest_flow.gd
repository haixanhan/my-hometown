extends Node2D

# Optional encounters use the same ordered transitions as the original route.
const GREET := {"NPC_CoLan": "meet_lan", "NPC_BaSau": "meet_sau"}
const TALES := {"meet_lan": "yard_lan", "meet_sau": "yard_sau"}
const RECIPES := {"help_greens": "recipe_mai", "help_dry": "recipe_hanh"}
const DISCOVERIES := {"san_hoa_sen": "school", "choi_bau_sen": "field", "cau_go": "river"}
const SITES := {
	"school": "Dưới dãy mái ngói, bọn trẻ dùng phấn kẻ hai vạch trên nền gạch.",
	"river": "Sau bụi lau là mặt cầu lát ván. Chị bán lá gánh hai sọt qua cầu.",
	"field": "Từ mái chòi thấp nhìn thẳng ra đồng sen.",
}
const VISITS := ["fest_03", "fest_04", "fest_10", "fest_11", "fest_13"]
const FEST = preload("res://scripts/festival_state.gd")
var host: Node
var story: RefCounted
var fest: RefCounted
var panel: Control
var result := ""
var offers := {}
var work := preload("res://scripts/neighborhood_tasks.gd").new()
var meetings := preload("res://scripts/story_meetings.gd").new()


func setup(activity: Node) -> void:
	host = activity
	story = host.state
	fest = host.festival
	panel = host._panel
	add_child(meetings)
	meetings.setup(host)


func prepare(active: Dictionary) -> void:
	if not story.did("read_welcome"):
		active.lan = true
		active.sau = true
	offers.clear()
	for id: String in VISITS:
		if id == "fest_13" and not story.did("prep_food"):
			continue
		if fest.status(id) == FEST.AVAILABLE:
			var target: String = fest.definitions[id].steps[0].target
			if not active.has(target):
				offers[target] = id
				active[target] = true
	meetings.sync(active, offers)


func open_extra(target: String) -> bool:
	if target == meetings.local_site:
		host._show_step(story.step_data("photo_confirm"))
	elif target in ["lan", "sau"] and not story.did("read_welcome"):
		host._show_step(story.step_data("meet_" + target))
	elif offers.has(target):
		var id: String = offers[target]
		var quest: Dictionary = fest.definitions[id]
		panel.display(quest.title, quest.steps[0].text)
		panel.add_action("Nhận · " + quest.title, _accept.bind(id))
		panel.add_action("Để sau", host._close)
	else:
		return false
	return true


func _accept(id: String) -> void:
	var target: String = fest.definitions[id].steps[0].target
	if host._area.is_player_indoors() or not host.points[target].overlaps_body(host._player):
		host._close.call()
		return
	if fest.start(id):
		var step: Dictionary = fest.pending_step(id)
		host._notice("Đã nhận · " + fest.definitions[id].title)
		if host.points[step.target].overlaps_body(host._player):
			host.render_point(step.target)
			return
	host._close.call()


func offer_observation(id: String) -> void:
	if DISCOVERIES.has(id) and not story.did("take_photo") and not story.notes.has("photo_" + DISCOVERIES[id]):
		panel.add_action("Ghi lại cảnh này", _observe.bind(id))


func _observe(id: String) -> void:
	var target: String = DISCOVERIES[id]
	var activities: Node = host.get_parent()
	if activities._view == "exploration" and activities._selected == id and activities._exploration._near(id):
		story.remember("photo_" + target)
		host._notice("Đã ghi · " + host.points[target].title)
	host._close.call()


func prepare_greeting(npc: String) -> void:
	if GREET.has(npc) and not story.did("read_welcome"):
		story.finish("read_welcome")


func append_greeting(npc: String, lines: Array) -> void:
	var id: String = GREET.get(npc, "")
	if id.is_empty() or story.did(id):
		return
	var greeting: String = story.step_data(id).text
	if not lines.has(greeting):
		lines.append(greeting)
	for line: String in context(id).strip_edges().split("\n"):
		lines.append(line.format(panel._bindings))


func tale(id: String) -> String:
	var key := "fest_05" if id == "recipe_sau" else "fest_01"
	for step: Dictionary in fest.definitions[key].steps:
		if step.id == id:
			return step.text
	return ""


func use_stories(id: String) -> void:
	if id not in ["fest_01", "fest_05"]:
		return
	for i in 2:
		var key: String = fest.pending_step(id).get("id", "")
		if not story.notes.has(key) or not fest.advance(id, key).is_empty():
			break


func context(id: String) -> String:
	if TALES.has(id):
		var welcome := ""
		if not story.did("read_welcome"):
			var next := "tiệm bánh Cô Lan bên trái" if id == "meet_sau" else "góc bếp Bà Sáu phía đông sân"
			welcome = "\nChào người mới! Ghé %s nhé. Mở {journal} để ghim, {map} để xem đường." % next
		return welcome + "\n" + tale(TALES[id])
	if RECIPES.has(id):
		return "\n" + String(story.step_data(RECIPES[id]).text)
	if id == "choose_recipe":
		return "\nCô Mai sẽ mang lá sang." if story.did("help_greens") else "\nChú Bảy sẽ mang xửng sang."
	return ""


func actions(step: Dictionary) -> void:
	if work.has_task(step.id):
		panel.add_action(work.title(step.id), work.begin.bind(host, step))
	if step.id == "park_tuan" and QuestManager.get_quest_status("find_lost_cat") == 0:
		panel.add_action("Nhận lời tìm mèo ngay cùng Tuấn", _join_search)


func _join_search() -> void:
	host._finish("park_tuan", "")
	if story.current().get("legacy") == "find_lost_cat" and QuestManager.start_quest("find_lost_cat"):
		host._notice("Tuấn · Đón ở khúc rẽ, áp sát rồi tương tác với mèo nhé!")


func after(id: String) -> void:
	result = ""
	if id == "yard_invite" and story.notes.has("market_list") and story.finish("market_list"):
		result = " · Xem bảng phân việc ngay cổng chợ."
	if TALES.has(id):
		story.remember(TALES[id])
	if RECIPES.has(id):
		story.remember(RECIPES[id])
	if id.begins_with("help_") and story.helped_market_stalls():
		for key: String in RECIPES.values():
			if story.notes.has(key):
				story.finish(key)
	if id == "choose_recipe":
		var leaves: bool = story.did("help_greens")
		if story.finish("market_leaves" if leaves else "market_steamer"):
			result = " · Cô Mai mang lá, bạn lấy xửng nhé." if leaves else " · Chú Bảy mang xửng, bạn lấy lá nhé."


func follow_up(id: String) -> bool:
	if id == "take_photo" and not _memories().is_empty():
		panel.display("Những nơi đã ghé", "Có thể dùng một ghi chép. Bạn vẫn cần đến tận nơi xem dấu thứ hai.")
		_recall_buttons()
		panel.add_action("Tự đi xem cả hai", host._close)
		return true
	if id in ["photo_school", "photo_field", "photo_river"] and story.current().get("remaining") == 1:
		var steps: Array = story.current().steps
		if steps.size() == 1 and steps[0].id == "photo_confirm":
			meetings.invite_tuan(story.step_data(id).target)
	return false


func _memories() -> Array[String]:
	var found: Array[String] = []
	var current: Dictionary = story.current()
	if story.did("take_photo") and current.get("remaining") == 2:
		for step: Dictionary in current.steps:
			if step.target in SITES and story.notes.has(step.id):
				found.append(step.id)
	return found


func _recall_buttons() -> void:
	for id: String in _memories():
		var target: String = story.step_data(id).target
		panel.add_action("Đối chiếu · " + host.points[target].title, _recall.bind(id))


func _recall(id: String) -> void:
	if _memories().has(id):
		var step: Dictionary = story.step_data(id)
		panel.display(step.title, step.text)
		panel.add_action("Dùng ghi chép này", _confirm_memory.bind(id))
		panel.add_action("Để sau", host._close)


func _confirm_memory(id: String) -> void:
	if _memories().has(id) and story.finish(id):
		host._notice("Đã đối chiếu · " + story.step_data(id).title)
	host._close.call()


func journal() -> void:
	_recall_buttons()
	var region: String = host._area.region_at_world_position(host._player.global_position)
	var listed := {}
	var activities: Node = host.get_parent()
	for id: String in QuestManager.slice.definitions:
		if QuestManager.slice.status(id) != QuestManager.QuestStatus.ACTIVE:
			continue
		for step: Dictionary in QuestManager.slice.pending_steps(id):
			var target: String = step.target
			var position: Vector2 = activities._target_position(target)
			if listed.has(target) or not position.is_finite() or host._area.region_at_world_position(position) != region:
				continue
			listed[target] = true
			panel.add_action("Gần đây · " + step.label, activities._guide.bind(target))
			if listed.size() == 3:
				return
	for quest: Dictionary in fest.quests:
		if fest.status(quest.id) != FEST.ACTIVE:
			continue
		var target: String = fest.pending_step(quest.id).target
		if listed.has(target) or host._area.region_at_world_position(host.points[target].global_position) != region:
			continue
		listed[target] = true
		panel.add_action("Gần đây · " + quest.title, host._guide_festival.bind(target))
		if listed.size() == 3:
			break
