extends RefCounted

const DB = preload("res://scripts/item_database.gd")
var life: Node
var delivery := false
var invitation := ""
var dish := "pho_chin"
var options := 0
var editing := false


func open(to_go: bool, gift: String = "") -> void:
	delivery = to_go
	invitation = gift
	var favorite: String = life.state.pho.favorite
	dish = DB.bowl_base(favorite)
	options = DB.options_for(favorite)
	editing = not gift.is_empty()
	if editing:
		dish = "pho_chin"
		options &= 15
	life._current = "order" if delivery else "pho_menu"
	render()


func _free_side() -> bool:
	return dish in DB.BOWLS and life.state.pho.bowls == 4 and not life.state.order.get("gift", false)


func product() -> String:
	return DB.pack_bowl(dish, options | (DB.QUAY if _free_side() else 0)) if dish in DB.BOWLS else dish


func discount() -> int:
	if not invitation.is_empty():
		return DB.get_definition(product()).price
	return int(DB.get_definition("quay").price) if _free_side() else 0


func render() -> void:
	var ui: Control = life._panel
	var history: RefCounted = life.state.pho
	if not editing:
		var title := "Phiếu giao hàng · Phở Bác Năm" if delivery else "Thực đơn · Phở Bác Năm"
		var summary := "Ví %s   ·   Năng lượng %d/100" % [WalletManager.format_vnd(WalletManager.get_balance()), life.state.energy]
		ui.display(title, summary, preload("res://assets/items/pho_chin.png"))
		if history.bowls >= 2:
			var old := DB.get_definition(history.favorite)
			ui.add_action("Như mọi khi · " + old.display_name + " · " + old.taste, _select.bind(history.favorite))
		ui.add_section("Phở · Chọn tô rồi dặn bác khẩu vị nhé")
		for id: String in DB.BOWLS:
			ui.add_product(DB.get_definition(id), false, _select.bind(id))
		ui.add_section("Ăn kèm & nước uống · Có thể gọi riêng")
		for id: String in ["quay", "tra_da"]:
			ui.add_product(DB.get_definition(id), false, _select.bind(id))
		ui.add_action("Chọn tiệm Cô Hoa" if delivery else "Trò chuyện với bác", _back)
		return
	var id_item := product()
	var item := DB.get_definition(id_item)
	var value: int = item.price - discount()
	var details := ""
	if item.has("taste"):
		details = item.taste + ". "
	if _free_side():
		details += "Tô thứ 5, bác tặng quẩy! "
	elif not invitation.is_empty():
		details += "Tô này bác mời. "
	var money := WalletManager.format_vnd
	if delivery:
		var bill: Dictionary = life.delivery.pho_price()
		details += "\nMón %s · Phí %s · ~%d giây" % [money.call(bill.base), money.call(bill.total - bill.base), ceili(bill.eta)]
		value = bill.total
	details += "\nHồi %d NL · Ví %s" % [mini(item.energy, 100 - life.state.energy), money.call(WalletManager.get_balance())]
	ui.display(("Giao tận nơi · " if delivery else "Tại quán · ") + item.display_name, details.strip_edges(), load(item.icon_path))
	if dish in DB.BOWLS:
		var taste: Array[String] = [DB.ONIONS[options & 3] + " ›", _tick("Chanh", DB.LIME), _tick("Ớt", DB.CHILI)]
		ui.add_action_row(taste, _season, true)
		if invitation.is_empty():
			var sides: Array[String] = ["Quẩy tặng" if _free_side() else _tick("Quẩy +" + money.call(DB.get_definition("quay").price), DB.QUAY), _tick("Trà +" + money.call(DB.get_definition("tra_da").price), DB.TEA)]
			var disabled: Array[int] = []
			if _free_side():
				disabled.append(0)
			ui.add_action_row(sides, _side, true, disabled)
	var can_eat: bool = delivery or life.state.energy < 100
	var afford: bool = value == 0 or life._can_spend(value)
	var label: String = ("Đặt giao" if delivery else "Dùng tại quán") + " · " + money.call(value)
	if not can_eat:
		label = "Đang đầy sức · Hẹn bác lần sau"
	elif not afford:
		label = "Thiếu tiền · " + money.call(value)
	ui.add_illustrated_action(label, item.icon_path, _confirm, can_eat and afford)
	ui.add_action("Chọn món khác" if invitation.is_empty() else "Hẹn bác lần sau", _cancel)


func _tick(label: String, bit: int) -> String:
	return ("✓ " if options & bit else "") + label


func _season(i: int) -> void:
	if i == 0:
		options = (options & ~3) | ((options + 1) & 3)
	else:
		options ^= DB.LIME if i == 1 else DB.CHILI
	render()


func _side(i: int) -> void:
	options ^= DB.QUAY if i == 0 else DB.TEA
	render()


func _select(id: String) -> void:
	dish = DB.bowl_base(id)
	if dish.is_empty():
		dish = id
		options = 0
	elif id == life.state.pho.favorite:
		options = DB.options_for(id)
	else:
		options = DB.options_for(life.state.pho.favorite) & 15
	editing = true
	render()


func _cancel() -> void:
	if not invitation.is_empty():
		_back()
	else:
		editing = false
		render()


func _back() -> void:
	if delivery:
		life.delivery.choose_shop(false)
	else:
		life._current = "pho_shop"
		life._render_panel()


func _confirm() -> void:
	if delivery:
		life.delivery._confirm()
	elif life._current == "pho_menu" and editing and life.state.energy < 100:
		var id := product()
		life.pho.dine(id, DB.get_definition(id).price - discount(), invitation)
