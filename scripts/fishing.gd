extends Node2D
## The optional side story shares the life journal and the normal vendor conversation.
const STATE = preload("res://scripts/fishing_state.gd")
const DB = preload("res://scripts/item_database.gd")
const CAST = preload("res://scripts/fishing_cast.gd")
const PIER := Vector2(1350, 496)
const VENDOR := "NPC_ChuBay"
var life: Node
var game := CAST.new()
var fish: STATE:
	get: return life.state.fishing


func setup(owner_life: Node) -> void:
	life = owner_life
	add_child(game)
	game.setup(life)


func cast() -> void:
	if unlocked():
		game.cast()


func unlocked() -> bool:
	return QuestManager.story.helped_market_stalls()


func _preparing() -> bool:
	return QuestManager.story.did("restore_yard") and not QuestManager.story.did("start_festival") \
		and QuestManager.festival.response("open_party").is_empty() and not QuestManager.festival.party_done


func journal_title() -> String:
	if not InventoryManager.owns_rod():
		return "Chiếc cần câu cũ  ·  Gặp Chú Bảy"
	if not fish.shown:
		return "Chiếc cần câu cũ  ·  " + ("Khoe cá" if fish.size() > 0 else "Ra cầu gỗ")
	if _preparing() and fish.gift == 0:
		return "Giỏ cá  ·  Góp cá cho đêm hội"
	return "Giỏ cá  ·  %d/10 con" % fish.size()


func _near_vendor() -> bool:
	for actor: Area2D in life._interaction.nearby_npcs:
		if is_instance_valid(actor) and actor.name == VENDOR and actor.player_nearby:
			return true
	return false


func visit() -> void:
	if _near_vendor() and unlocked() and not life._interaction.is_gameplay_input_locked() and not life._interaction.dialogue_open:
		life._open_panel("fish_vendor")


func _trading() -> bool:
	return life._current in ["fish_vendor", "fish_gift"] and _near_vendor() and unlocked()


func _guide(pier: bool) -> void:
	var point: Vector2 = life._area.region_origin("bo_song") + PIER if pier else life._area.npc_map_position(VENDOR)
	if life._area.set_activity_waypoint(point, "" if pier else VENDOR):
		life._close_panel()
		life._commit("Đã ghim đầu cầu gỗ." if pier else "Đã ghim Chú Bảy.")


func render() -> void:
	var panel: Control = life._panel
	var shop := _trading()
	var title := "Chiếc cần câu cũ"
	var rod := preload("res://assets/items/can_tre.png")
	if not InventoryManager.owns_rod():
		if shop:
			var fits := InventoryManager.can_add_item(InventoryManager.ROD)
			var line := "Chú Bảy  «Hồi bằng tuổi con, trưa nào chú cũng ra cầu gỗ câu cá. Cần tre này chú giữ mấy chục năm rồi. Con thích thì chú cho!»"
			if not fits:
				line += "\nĐồ mang theo đầy. Chừa một ô rồi quay lại nhé."
			panel.display(title, line, rod)
			panel.add_illustrated_action("Nhận cần tre và giỏ cá", DB.get_definition(InventoryManager.ROD).icon_path, _accept, fits)
		else:
			panel.display(title, "Đến chợ nói chuyện với Chú Bảy ở sạp cá. Hãy chừa một ô mang theo cho cần tre.", rod)
			panel.add_action("Ghim Chú Bảy", _guide.bind(false))
		return
	if not fish.shown and fish.size() == 0:
		var tip := "Dùng {item} để thả cần. Khi phao chìm, nhấn {strike}. Mỗi lượt tốn 2 năng lượng."
		if not InventoryManager.has_item(InventoryManager.ROD):
			tip = "Cần tre đang ở nhà. Mở túi bằng {bag} và chuyển cần vào thanh đồ trước khi đi."
		panel.display(title, "Chú Bảy  «Ra đầu cầu gỗ ở Bờ sông, câu được con đầu tiên nhớ đem về khoe chú!»\n" + tip, rod)
		panel.add_action("Ghim đầu cầu gỗ ở Bờ sông", _guide.bind(true))
		return
	if not fish.shown and shop:
		panel.display(title, "Chú Bảy  «Khéo tay quá! Hồi xưa cứ đến Rằm là tụi chú rủ nhau đi câu. Chỉ cần vài con cá chiên, cả xóm đã muốn ngồi lại ăn chung.»", rod)
		panel.add_action("Khoe cá với Chú Bảy  ·  +2 danh tiếng", _show_fish)
		return
	var day: int = life._clock.get_day()
	var detail := "Giỏ %d/10  ·  Chú Bảy còn mua %d/5 con hôm nay." % [fish.size(), fish.remaining(day)]
	if not fish.shown:
		detail += "\nMang cá đến khoe Chú Bảy ở chợ."
	elif fish.gift > 0:
		detail += "\nĐã góp %s cho mâm cỗ." % STATE.GIFTS[fish.gift]
	elif _preparing():
		detail += "\n«Con góp cá cho chú chiên đãi cả xóm nhé?» Chọn một phần trước khi khai hội."
	elif shop and not QuestManager.festival.party_done:
		detail += "\n«Khi nào kê xong bàn ngoài sân, con ghé góp cá nhé!»"
	if not shop:
		detail += "\nCá rô ở cả ba vùng. Cá lóc ưa mương Bàu Sen, cá chép hay gặp ở Bờ sông khi mưa."
	if shop and life._current == "fish_gift" and _preparing() and fish.gift == 0:
		panel.display("Góp cá cho mâm cỗ", detail, preload("res://assets/items/ca_chien.png"))
		for points: int in [4, 3, 2]:
			var label := "Góp %s  ·  +%d danh tiếng" % [STATE.GIFTS[points], points]
			if points == 2:
				label += "  ·  ưu tiên cá rẻ"
			panel.add_action(label, _give.bind(points), fish.can_give(points))
		panel.add_action("Quay lại sạp cá", life._open_panel.bind("fish_vendor"))
		return
	panel.display("Sạp cá Chú Bảy" if shop else "Sổ cá đã câu", detail, preload("res://assets/items/gio_ca.png"))
	if shop and _preparing() and fish.gift == 0:
		panel.add_illustrated_action("Góp cá cho mâm cỗ", "res://assets/items/gio_ca.png", life._open_panel.bind("fish_gift"))
	for i in 3:
		var item := DB.get_definition(STATE.SPECIES[i])
		if shop:
			var label := "Bán 1 %s  ·  %s  ·  còn %d" % [item.display_name.to_lower(), WalletManager.format_vnd(item.price), fish.basket[i]]
			panel.add_illustrated_action(label, item.icon_path, _sell.bind(i), fish.basket[i] > 0 and fish.remaining(day) > 0)
		else:
			var label := "%s  ·  Trong giỏ %d  ·  Đã câu %d" % [item.display_name, fish.basket[i], fish.caught[i]]
			panel.add_illustrated_note(label, item.icon_path)
	if not shop:
		var pins: Array[String] = ["Ghim Chú Bảy", "Ghim cầu gỗ"]
		panel.add_action_row(pins, func(index: int) -> void: _guide(index == 1), true)


func _accept() -> void:
	if _trading() and InventoryManager.add_item(InventoryManager.ROD):
		life._commit("Đã nhận cần tre và giỏ cá.")


func _show_fish() -> void:
	if _trading() and not fish.shown and fish.size() > 0:
		fish.shown = true
		life.state.add_reputation(2)
		life._commit("Chiếc cần câu cũ · +2 danh tiếng")


func _sell(index: int) -> void:
	if not _trading():
		return
	var price: int = DB.get_definition(STATE.SPECIES[index]).price
	if WalletManager.get_balance() <= WalletManager.MAX_BALANCE - price and fish.sell(index, life._clock.get_day()):
		WalletManager.add_money(price)
		life.memory_event.emit("sell", VENDOR)
		life._commit("Bán cá · +" + WalletManager.format_vnd(price))


func _give(points: int) -> void:
	if _trading() and _preparing() and fish.give(points):
		life.state.add_reputation(points)
		life._current = "fish_vendor"
		life._commit("Cá chiên cho cả xóm · +%d danh tiếng" % points)
