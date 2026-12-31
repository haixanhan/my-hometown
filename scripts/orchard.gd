extends RefCounted

const SITE = preload("res://scripts/rest_site.gd")
const OUTCOMES := [
	[25, 0, 1, "Thôi, lần này bác cho. Lần sau nhớ hỏi trước nghen!"],
	[50, 2000, 1, "Nhà có người mà sao cháu không gọi một tiếng?"],
	[75, 5000, 2, "Quả chín bác để dành đem ra chợ. Cháu gửi lại tiền nhé."],
	[90, 10000, 3, "Lại hái trộm hả? Bác đã treo bảng ngay cổng rồi mà!"],
	[100, 20000, 5, "Trời đất! Cháu làm gãy cả cành rồi!"],
]

var life: Node
var benches: Dictionary = {}
var trees: Array[SITE] = []
var event_text := ""
var owner_style := 0


func setup(controller: Node) -> void:
	life = controller
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/rest_sites.json"))
	var rng := RandomNumberGenerator.new()
	rng.seed = life.state.site_seed
	for region: String in data.benches:
		var choices: Array = data.benches[region]
		var pair: Array = choices[rng.randi_range(0, choices.size()-1)]
		var at := Vector2(pair[0], pair[1])
		benches[region] = at
		if region != "neighborhood":
			_spawn("bench_" + region, "Ngồi nghỉ", at)
	for pair: Array in data.trees:
		var base := Vector2(pair[0], pair[1])
		trees.append(_spawn("tree_%d_%d" % [base.x, base.y], "Hái quả", base + Vector2(0, 22)))
	new_day()


func _spawn(id: String, title: String, at: Vector2) -> SITE:
	var site := SITE.new()
	site.configure(id, title, life._player, life._interaction)
	site.position = at
	site.z_index = 4 if id.begins_with("tree_") else 0
	life._outdoors.add_child(site)
	return site


func new_day() -> void:
	var day: int = life._clock.get_day()
	if life.state.harvest_day != day:
		life.state.harvest_day = day
		life.state.picked.clear()
	for tree in trees:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([life.state.site_seed, tree.id, day])
		var total := rng.randi_range(1, 3) if rng.randf() < 0.45 else 0
		tree.ripen(maxi(0, total - int(life.state.picked.get(tree.id, 0))), posmod(tree.id.hash(), SITE.FRUIT.size()))


func collect(tree: SITE) -> void:
	if tree.count <= 0 or not tree.overlaps_body(life._player) or not InventoryManager.add_item("trai_cay"):
		life._panel.notify("Chưa hái được quả.")
		return
	tree.ripen(tree.count - 1, tree.kind)
	life.state.picked[tree.id] = int(life.state.picked.get(tree.id, 0)) + 1
	var caught := randf() < 0.2
	if caught:
		apply_fine(randi_range(1, 100))
	life._commit("Đã hái 1 quả %s · +5 NL khi ăn." % SITE.FRUIT[tree.kind])
	if caught:
		PadControls.pulse(1.0,0.3)
		life._open_panel("caught")


func apply_fine(roll: int) -> void:
	for row: Array in OUTCOMES:
		if roll > row[0]:
			continue
		var available := maxi(0, WalletManager.get_balance() - QuestManager.get_fish_sauce_reserve())
		var amount := mini(available, row[1])
		var points := mini(row[2], life.reputation())
		if amount > 0:
			WalletManager.spend_money(amount)
		life.state.fines += points
		owner_style = 0 if roll <= 50 else (1 if roll <= 75 else 2)
		event_text = "“%s”\n\nTiền phạt   %s     ·     Danh tiếng   −%d" % [row[3], WalletManager.format_vnd(amount), points]
		return


func render_event() -> void:
	life._panel.display("Chủ vườn bắt gặp!", event_text)
	life._panel.add_portrait(_draw_owner)
	life._panel.add_action("Dạ, cháu nhớ rồi!", life._close_panel)


func _draw_owner(canvas: Control) -> void:
	var ink := Color("#382737")
	var skin := Color("#ffca95")
	var coat := Color(["#8cb86e", "#d98762", "#7299ad"][owner_style])
	var hair := Color(["#e1d2b8", "#653c33", "#52444a"][owner_style])
	canvas.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * 2)
	canvas.draw_rect(Rect2(0,0,28,28), ink)
	canvas.draw_rect(Rect2(1,1,26,26), Color("#fed588"))
	canvas.draw_rect(Rect2(2,2,24,24), Color("#427570"))
	canvas.draw_rect(Rect2(5,21,18,5), ink)
	canvas.draw_rect(Rect2(6,22,16,4), coat)
	canvas.draw_rect(Rect2(12,20,4,3), skin)
	canvas.draw_rect(Rect2(5,7,18,11), ink)
	canvas.draw_rect(Rect2(7,5,14,16), ink)
	canvas.draw_rect(Rect2(6,8,16,8), hair)
	canvas.draw_rect(Rect2(8,6,12,6), hair)
	canvas.draw_rect(Rect2(8,11,12,8), skin)
	canvas.draw_rect(Rect2(10,18,8,2), skin)
	for x in [10,17]:
		canvas.draw_rect(Rect2(x,13,1,2), ink)
		canvas.draw_rect(Rect2(x-1,16,3,1), Color("#e98b70"))
	if owner_style == 0:
		canvas.draw_rect(Rect2(11,3,6,3), hair)
		for x in [8,15]:
			canvas.draw_rect(Rect2(x,12,5,4), ink, false, 1)
	elif owner_style == 1:
		canvas.draw_rect(Rect2(4,7,20,3), ink)
		canvas.draw_rect(Rect2(5,8,18,1), coat)
	else:
		canvas.draw_rect(Rect2(7,5,14,5), coat)
		canvas.draw_rect(Rect2(6,9,16,1), ink)
		canvas.draw_rect(Rect2(12,17,4,1), hair)
