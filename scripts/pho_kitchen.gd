extends RefCounted

const STATE = preload("res://scripts/pho_state.gd")
const DB = preload("res://scripts/item_database.gd")
const POINT = preload("res://scripts/pho_point.gd")
const SHOP := "pho_shop"
const SITES := {
	"pho_shop": ["neighborhood", Vector2(1416,454), "Bác Năm · Phở Gia Truyền"],
	"pho_spices": ["cho", Vector2(694,243), "Cô Hạnh · Quế và hoa hồi"],
	"pho_ginger": ["cho", Vector2(202,254), "Cô Mai · Gừng và hành tây"],
	"pho_onion": ["canh_dong", Vector2(578,592), "Cắt hành lá · Bàu Sen"],
	"pho_cilantro": ["canh_dong", Vector2(850,592), "Hái ngò rí · Bàu Sen"],
}
const STEPS := ["Nướng gừng và hành tây", "Rang quế và hoa hồi", "Rắc hành, ngò khi bưng tô"]
const HINTS := ["Làm sao cho củ thơm sém vỏ trước khi ninh?", "Gói gia vị khô của cô Hạnh cần làm gì cho dậy mùi?", "Tô vừa múc xong, còn rau ngoài đồng đây."]
var menu := preload("res://scripts/pho_menu.gd").new()
const DINING = preload("res://scripts/pho_dining_room.gd")
var room: DINING
var life: Node
var state: STATE
var points: Dictionary[String, POINT] = {}
var guest := ""
var message := ""
var _bill := 0
var _gift := ""
var _rng := RandomNumberGenerator.new()


func setup(owner: Node) -> void:
	life = owner
	menu.life = life
	state = life.state.pho
	for id: String in SITES:
		var data: Array = SITES[id]
		var spot := POINT.new()
		spot.configure(id, data[2], life._player, life._interaction, 32.0 if id == SHOP else 22.0)
		spot.position = life._area.region_origin(data[0]) + data[1]
		spot.z_index = 2 if id == SHOP else 1
		life._outdoors.add_child(spot)
		points[id] = spot
		spot.set_process(false)
		if id == SHOP:
			life._area.add_activity_landmark(id, data[2], data[0], spot.position)
	# A rejected save can return to the menu before the outdoors are mounted.
	room = DINING.new()
	room.setup(life,counter())
	refresh()


func counter() -> Vector2:
	return points[SHOP].global_position


func refresh() -> void:
	for id: String in STATE.INGREDIENTS:
		points[id].visible = state.needed(id)


func unlocked() -> bool:
	return QuestManager.story.helped_market_stalls()


func interact(id: String) -> void:
	if id == SHOP:
		message = ""
		life._open_panel(SHOP)
	elif state.needed(id):
		if id in ["pho_onion", "pho_cilantro"]:
			life.action.cut_herbs(points[id])
		else:
			life._open_panel(id)


func collect(id: String) -> void:
	if not state.needed(id):
		return
	state.basket.append(id)
	refresh()
	if life._current == id:
		life._close_panel()
	life._commit("Đủ nguyên liệu! Về quán Bác Năm." if state.basket.size() == 4 else "Đã cất vào giỏ · %d/4 phần. Mở J để ghim." % state.basket.size())


func _welcome() -> bool:
	return QuestManager.get_quest_status("deliver_bread") == QuestManager.QuestStatus.COMPLETED and not state.flags.has("welcome")


func _invitation() -> String:
	if _welcome():
		return "welcome"
	if state.done() and not state.flags.has("reward"):
		return "reward"
	if state.bowls >= 9 and (state.bowls + 1) % 10 == 0:
		return "regular"
	if life.luck!=null and life.luck.free_bowl():
		return "luck"
	return ""


func render() -> void:
	var ui: Control = life._panel
	match life._current:
		"pho_menu":
			menu.render()
		"pho_shop":
			var greeting := "«Ăn phở không con? Tái hay chín, có ăn hành không?»"
			if state.bowls == 1:
				greeting = "«Lại ghé rồi đấy à? Ngồi đây bác làm cho một tô.»"
			elif state.bowls >= 2:
				greeting = "«Như mọi khi nhé? %s, %s. Bác nhớ mà!»" % [DB.get_definition(state.favorite).display_name, DB.get_definition(state.favorite).taste.to_lower()]
			if _welcome():
				greeting = "«Cháu mới giao bánh giúp cô Lan đấy hả? Tô đầu bác mời. No rồi thì để lần khác!»"
			ui.display("Bác Năm · Phở Gia Truyền", greeting if message.is_empty() else message)
			var invite := _invitation()
			if not invite.is_empty():
				ui.add_action("Tô phở chín bác mời · Chọn khẩu vị", menu.open.bind(false, invite))
			if unlocked() and not state.done():
				var button := "Nhận việc · Nồi nước dùng buổi sớm"
				if state.flags.has("started"):
					button = "Phụ bác nấu phở" if state.basket.size() == 4 else "Xem giỏ nguyên liệu · %d/4" % state.basket.size()
				ui.add_action(button, _quest)
			ui.add_action("Gọi món tại quán", menu.open.bind(false))
			if QuestManager.story.did("take_photo") and not state.flags.has("photo"):
				ui.add_action("Đưa bác xem tấm ảnh cũ", _tell.bind("photo"))
			if state.bowls >= 7:
				ui.add_action("Nghe chuyện nồi phở năm ấy", _tell.bind("old"))
			if state.bowls >= 2 and QuestManager.story.did("closing") and not state.flags.has("ending"):
				ui.add_action("Nhường Tuấn một chỗ ngồi", _tell.bind("ending"))
		"pho_spices", "pho_ginger":
			var dry: bool = life._current == "pho_spices"
			ui.display(SITES[life._current][2], "Giỏ ghi tên Bác Năm, đã trả tiền. " + ("Cô Hạnh dặn rang thơm trước khi cho vào nồi." if dry else "Cô Mai dặn nướng xém vỏ. Hai luống rau buộc dây đỏ ở hai bên chòi Bàu Sen."))
			ui.add_action("Nhận phần của Bác Năm", collect.bind(life._current))
		"pho_recipe":
			if state.basket.size() < 4:
				journal(ui, life._close_panel)
			else:
				ui.display("Nồi nước dùng · Bước %d/3" % (state.cooking+1), message + HINTS[state.cooking])
				ui.show_progress(state.cooking, 3)
				for i: int in [1, 2, 0]:
					ui.add_action(STEPS[i], _cook.bind(i), i >= state.cooking)


func _tell(key: String) -> void:
	match key:
		"photo":
			state.flags["photo"] = true
			message = "«Cái ghế thấp trong ảnh là ghế quán bác đấy. Hôm ấy mượn đem ra sân rồi quên trả. Mà thôi, để ở đấy còn có người ngồi.»"
		"old":
			message = "«Ba giờ sáng bác đã nhóm bếp. Nhà bên đồ xôi đậu xanh. Mùi quế lẫn mùi nếp, đi hết ngõ vẫn thấy đói!»"
		"ending":
			state.flags["ending"] = true
			message = "Tuấn kéo ghế. «Cho cháu giống bạn ấy!»\n" + ("«Bạn cháu không ăn hành đấy.»\n«Thế thôi, cháu ăn hành!»" if (DB.options_for(state.favorite) & 3) == 1 else "«Bác cho hành như bạn cháu nhé?»\n«Ối, cháu xin để riêng!»")
	SaveManager.save_game()
	render()


func _quest() -> void:
	if not unlocked() or state.done():
		return
	message = ""
	life._current = "pho_recipe"
	if state.flags.has("started"):
		render()
		return
	state.flags["started"] = true
	refresh()
	life._commit("Giỏ nguyên liệu nằm trong nhật ký J.")


func _cook(i: int) -> void:
	if life._current != "pho_recipe" or state.basket.size() != 4 or state.done():
		return
	if i != state.cooking:
		message = "«Khoan đã con!» "
		render()
		return
	state.cooking += 1
	message = ""
	if state.done():
		life._current = SHOP
		if QuestManager.festival.response("open_party").is_empty() and not QuestManager.story.did("start_festival") and not QuestManager.festival.party_done:
			state.flags["festival"] = true
		message = "«Đúng mùi hồi xưa rồi! Hồi ấy xóm mình người đồ xôi, người nấu phở. Bác mời con một tô nhé.»"
		if state.flags.has("festival"):
			message += " Đêm Rằm bác sẽ mang nồi ra sân."
	life._commit("Nồi phở đã xong!" if state.done() else "Đúng rồi con!")


func journal(ui: Control, close: Callable) -> void:
	var market := int("pho_spices" in state.basket) + int("pho_ginger" in state.basket)
	var note := "Bác Năm ở Hẻm Quán Phở, gần lối sang chợ."
	if state.flags.has("started"):
		note = "Giỏ của bác · Chợ %d/2 · Bàu Sen %d/2\n" % [market, state.basket.size() - market]
		note += "«Bác ninh xương từ đêm rồi. Lấy hai túi bác đặt ở chợ, qua Xóm Vườn về phía tây, hái hai luống rau buộc dây đỏ bên chòi nhé.»" if state.basket.size() < 4 else "Về quán phụ bác nấu phở · %d/3 bước." % state.cooking
	if state.done():
		note = "Đã phụ bác nấu phở. Ghé lại quán để ăn hoặc nghe chuyện sân chung."
	ui.display("Nồi nước dùng buổi sớm", note)
	for id: String in STATE.INGREDIENTS:
		if state.needed(id):
			ui.add_action("Ghim · " + SITES[id][2], _pin.bind(id, close))
	ui.add_action("Ghim · " + SITES[SHOP][2], _pin.bind(SHOP, close))


func _pin(id: String, close: Callable) -> void:
	if life._area.set_activity_waypoint(points[id].global_position):
		close.call()
		life._commit("Đã ghim " + SITES[id][2])


func dine(id: String, cost: int, gift: String) -> void:
	if cost > 0 and not life._can_spend(cost):
		return
	if not gift.is_empty() and gift != _invitation():
		return
	_bill = cost
	_gift = gift
	guest = ""
	if not DB.bowl_base(id).is_empty():
		guest = _encounter()
	life._close_panel()
	life.action.dine(id, room.global_position + room.PLAYER_SEAT)


func _encounter() -> String:
	if state.meeting_day == life._clock.get_day():
		return ""
	if life._area.quest_rain_active() and _rng.randf() < 0.65:
		return "rain"
	if life._clock.get_minutes() >= 1200 and _rng.randf() < 0.55:
		return "last"
	if QuestManager.get_quest_status("find_lost_cat") == QuestManager.QuestStatus.COMPLETED and _rng.randf() < 0.4:
		return "cat"
	return ""


func finish_dine(id: String) -> void:
	if _bill > 0 and not life._spend(_bill):
		life._panel.notify("Không đủ tiền khả dụng.")
		return
	if _gift in ["welcome","reward"]:
		state.flags[_gift] = true
	var item := DB.get_definition(id)
	var gain := mini(item.energy, 100 - int(life.state.energy))
	life.state.energy += gain
	if life.luck!=null:
		if _gift=="luck":
			life.luck.give("L32",item.price)
		elif _bill>0 and not DB.bowl_base(id).is_empty():
			life.luck.chance("L17",.3 if state.done() else .15)
	life.state.humor["purchase"] = life._clock.get_day()
	state.served(id)
	life.rest.last_food = id
	var line := "Bác Năm mời con!" if _bill == 0 else "Cảm ơn con nhé!"
	if guest != "":
		state.meeting_day = life._clock.get_day()
		state.flags[guest] = true
		line = {"rain":"Tuấn ghé trú mưa, ngồi ăn cùng.", "cat":"Mèo của Bác Tư nhòm đĩa quẩy!", "last":"Tuấn và bạn chia nhau phần cuối ngày."}[guest]
	guest = ""
	life._commit("%s +%d NL" % [line,gain])
