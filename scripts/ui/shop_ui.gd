extends Control

const ITEM_DATABASE = preload("res://scripts/item_database.gd")
const ROUTINES = preload("res://scripts/daily_routines.gd")
const PANEL_WIDTH: float = 416.0
const PRICE_TAG := preload("res://scripts/ui/price_tag.gd")
const FISH_SAUCE_QUEST_ID: String = "buy_fish_sauce"
const FISH_SAUCE_ITEM_ID: String = "nuoc_mam"

@onready var interaction_manager: Node = \
	get_node("../../InteractionManager")

var _balance_label: Label
var _status_label: Label
var _close_button: Button
var _is_open: bool = false
var _routines: ROUTINES
var _clock: Node
var _buy_buttons: Dictionary = {}
var _price_labels: Dictionary = {}
var _product_notes: Dictionary[String, Label] = {}
var _life: Node


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_shop_window()
	if not interaction_manager.input_device_changed.is_connected(_update_hint):
		interaction_manager.input_device_changed.connect(_update_hint)
	hide()
	if not WalletManager.balance_changed.is_connected(_on_balance_changed):
		WalletManager.balance_changed.connect(_on_balance_changed)
	InventoryManager.inventory_changed.connect(_on_inventory_changed)


func _update_hint(gamepad: bool) -> void:
	_close_button.text = "Đóng  ·  "+PadControls.label(1) if gamepad else "Đóng  ·  Esc"


func _unhandled_input(event: InputEvent) -> void:
	if not _is_open or not event.is_action_pressed("ui_cancel"):
		return

	close_shop()
	get_viewport().set_input_as_handled()


func configure_hours(routines: ROUTINES, clock: Node) -> void:
	_routines = routines
	_clock = clock


func configure_life(life: Node) -> void:
	_life = life


func storefront_status() -> String:
	if _routines == null:
		return ""
	return _routines.shop_status(_clock.get_minutes())


func get_counter_prompt() -> String:
	if _regular_service():
		return "Mua hàng"
	if _quest_service():
		return "Mua nước mắm"
	return "Hỏi giờ mở cửa"


func open_shop() -> void:
	if _is_open or interaction_manager.is_gameplay_input_locked():
		return
	if not _regular_service() and not _quest_service():
		var dialogue: Node = interaction_manager.get_parent()
		var message: Array[String] = [
			"Tiệm mở lại lúc %s. Cháu ghé lại nhé." % _routines.next_opening(_clock.get_minutes())
		]
		dialogue.start_dialogue("Cô Hoa", message)
		return

	_is_open = true
	_update_balance(WalletManager.get_balance())
	show()
	interaction_manager.call("set_gameplay_input_locked", true)
	_refresh_purchase_buttons(true)
	_focus_purchase()


func close_shop() -> void:
	if not _is_open:
		return

	_is_open = false
	hide()
	interaction_manager.call("set_gameplay_input_locked", false)


func purchase_item(item_id: String) -> bool:
	var definition: Dictionary = ITEM_DATABASE.get_definition(item_id)
	if definition.is_empty() or not bool(definition.get("shop_item", false)):
		push_warning("Không tìm thấy mặt hàng trong cửa hàng: " + item_id)
		return false

	var item_name: String = str(definition.get("display_name", item_id))
	var price_variant: Variant = definition.get("price", 0)
	if typeof(price_variant) != TYPE_INT or int(price_variant) <= 0:
		push_warning("Giá mặt hàng không hợp lệ: " + item_id)
		return false
	var base := _regular_price(item_id,price_variant)
	var offer := _offer(item_id,base)
	var price: int = base-offer[1]

	var problem: String = _purchase_blocker(item_id, price)
	if not problem.is_empty():
		_set_status(_blocker_detail(problem), true)
		return false
	if price>0 and not WalletManager.spend_money(price):
		_set_status("Bạn không đủ tiền để mua %s." % item_name, true)
		return false

	InventoryManager.add_item(item_id)
	var lucky_line := ""
	if _life!=null and _life.luck!=null and _is_open:
		_life.luck.book.bought = true
		if offer[0]!="" and _life.luck.give(offer[0],offer[1]):
			lucky_line = _life.luck.Rules.LINES[offer[0]] + " · " + _life.luck.feedback
			_life.luck.pending = false
			_life.luck.event = ""
	var clue := false
	if (
		item_id == FISH_SAUCE_ITEM_ID
		and QuestManager.get_quest_status(FISH_SAUCE_QUEST_ID)
			== QuestManager.QuestStatus.ACTIVE
		and QuestManager.get_objective_progress(FISH_SAUCE_QUEST_ID)
			== "need_fish_sauce"
	):
		if not QuestManager.set_objective_progress(
			FISH_SAUCE_QUEST_ID,
			"has_fish_sauce"
		):
			push_warning("Could not update fish-sauce quest progress.")
		else:
			clue = true
			QuestManager.story.remember("market_list")
	AudioManager.play_purchase_sfx()
	if item_id == "banh_bao" and _life != null and visible:
		_life.memory_event.emit("snack", "NPC_CoHoa")
	_refresh_purchase_buttons()
	if SaveManager.save_game():
		var status := "Cô Hoa gửi giấy · Xem bảng ở cổng chợ" if clue else "Đã mua %s · −%s" % [item_name, WalletManager.format_vnd(price)]
		_set_status(status if lucky_line=="" else lucky_line, true)
	else:
		_set_status("Đã mua %s, nhưng chưa ghi được bản lưu." % item_name, true)
		push_warning("Không thể tự lưu sau khi mua " + item_id + ".")
	return true


func _build_shop_window() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color("#101f23c9")
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.name = "ShopPanel"
	panel.custom_minimum_size.x = PANEL_WIDTH
	center.add_child(panel)

	var contents: VBoxContainer = VBoxContainer.new()
	contents.add_theme_constant_override("separation", 6)
	panel.add_child(contents)

	var header := HBoxContainer.new()
	contents.add_child(header)
	var store := TextureRect.new()
	store.texture = preload("res://assets/ui/neighborhood/store.png")
	store.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	header.add_child(store)
	var title: Label = Label.new()
	title.text = "Tạp hóa Cô Hoa"
	title.theme_type_variation = &"Heading"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	_balance_label = Label.new()
	_balance_label.theme_type_variation = &"StatusLabel"
	_balance_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(_balance_label)

	var separator: HSeparator = HSeparator.new()
	contents.add_child(separator)

	for item_id in ITEM_DATABASE.get_shop_item_ids():
		_create_item_row(contents, item_id)

	contents.add_child(HSeparator.new())
	_status_label = Label.new()
	_status_label.custom_minimum_size.y = 30.0
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	contents.add_child(_status_label)

	_close_button = Button.new()
	_close_button.text = "Đóng  ·  Esc"
	_close_button.theme_type_variation = &"CompactButton"
	_close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	_close_button.pressed.connect(close_shop)
	contents.add_child(_close_button)


func _create_item_row(contents: VBoxContainer, item_id: String) -> void:
	var definition: Dictionary = ITEM_DATABASE.get_definition(item_id)
	if definition.is_empty():
		push_warning("Thiếu định nghĩa vật phẩm cửa hàng: " + item_id)
		return

	var row: HBoxContainer = HBoxContainer.new()
	row.custom_minimum_size.y = 32.0
	row.add_theme_constant_override("separation", 8)
	contents.add_child(row)

	var icon: TextureRect = TextureRect.new()
	icon.texture_filter = TEXTURE_FILTER_NEAREST
	icon.custom_minimum_size = Vector2(24.0, 24.0)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var icon_path: String = str(definition.get("icon_path", ""))
	if not icon_path.is_empty() and ResourceLoader.exists(icon_path):
		icon.texture = load(icon_path) as Texture2D
	row.add_child(icon)

	var details: VBoxContainer = VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 0)
	row.add_child(details)

	var item_name: Label = Label.new()
	item_name.text = str(definition.get("display_name", item_id))
	details.add_child(item_name)

	var note := Label.new()
	note.theme_type_variation = &"MutedLabel"
	details.add_child(note)
	_product_notes[item_id] = note

	var price_label := PRICE_TAG.new()
	row.add_child(price_label)
	_price_labels[item_id] = price_label

	var buy_button: Button = Button.new()
	buy_button.text = "Mua"
	buy_button.theme_type_variation = &"CompactButton"
	buy_button.custom_minimum_size = Vector2(112.0, 27.0)
	buy_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	buy_button.pressed.connect(purchase_item.bind(item_id))
	row.add_child(buy_button)
	_buy_buttons[item_id] = buy_button


func _regular_service() -> bool:
	return _routines == null or _routines.shop_is_open(_clock.get_minutes())


func _quest_service() -> bool:
	return (
		QuestManager.get_quest_status(FISH_SAUCE_QUEST_ID) == QuestManager.QuestStatus.ACTIVE
		and QuestManager.get_objective_progress(FISH_SAUCE_QUEST_ID) == "need_fish_sauce"
		and not InventoryManager.has_item(FISH_SAUCE_ITEM_ID)
	)


func _can_buy(item_id: String) -> bool:
	return _regular_service() or (item_id == FISH_SAUCE_ITEM_ID and _quest_service())


func _purchase_blocker(id: String, price: int) -> String:
	if not _can_buy(id):
		return "Giờ nghỉ"
	if not InventoryManager.can_add_item(id):
		return "Túi đã đầy"
	if price>0 and not WalletManager.can_afford(price):
		return "Thiếu tiền"
	if id != FISH_SAUCE_ITEM_ID and WalletManager.get_balance() - price < QuestManager.get_fish_sauce_reserve():
		return "Tiền dành sẵn"
	return ""


func _blocker_detail(problem: String) -> String:
	match problem:
		"Giờ nghỉ": return "Tiệm mở lại lúc %s." % _routines.next_opening(_clock.get_minutes())
		"Túi đã đầy": return "Đồ mang theo đã đầy. Hãy về nhà cất bớt đồ."
		"Thiếu tiền": return "Bạn không đủ tiền để mua món này."
		"Tiền dành sẵn":
			return "Cần giữ lại %s để mua nước mắm cho Bà Sáu." % WalletManager.format_vnd(
				QuestManager.get_fish_sauce_reserve()
			)
	return ""


func _refresh_purchase_buttons(opening := false) -> void:
	var focused: Control = get_viewport().gui_get_focus_owner()
	var lost_selection: bool = false
	var any_available := false
	var reserved := false
	for id: String in _buy_buttons:
		var item := ITEM_DATABASE.get_definition(id)
		var price: int = _price_for(id, int(item.price))
		var problem: String = _purchase_blocker(id, price)
		any_available = any_available or problem.is_empty()
		reserved = reserved or problem == "Tiền dành sẵn"
		var button: Button = _buy_buttons[id]
		button.disabled = not problem.is_empty()
		button.focus_mode = Control.FOCUS_NONE if button.disabled else Control.FOCUS_ALL
		button.text = problem if button.disabled else "Mua"
		button.tooltip_text = _blocker_detail(problem)
		_price_labels[id].show_price(price)
		var note := _product_notes[id]
		note.text = "Hồi %d NL" % item.energy if item.has("energy") else "Đồ nhiệm vụ"
		if price < item.price:
			note.text += "  ·  Giảm %d%%" % roundi(100.0 * (1.0 - float(price) / item.price))
		note.add_theme_color_override("font_color", Color("#ffdc84") if price < item.price else Color("#c9dac3"))
		note.add_theme_font_size_override("font_size", 13 if AudioManager.large_text else 12)
		button.accessibility_name = "%s · %s · %s · %s" % [button.text, item.display_name, note.text, _price_labels[id].text]
		lost_selection = lost_selection or (focused == button and button.disabled)
	if lost_selection:
		_focus_purchase()
	if opening:
		_show_counter_hint(any_available, reserved)


func _show_counter_hint(any_available: bool, reserved: bool) -> void:
	if not _regular_service():
		_set_status("Giờ nghỉ · Cô Hoa chỉ bán nước mắm cho Bà Sáu.")
		return
	if any_available and _offer("tra_da",int(ITEM_DATABASE.get_definition("tra_da").price))[0]=="L36":
		_set_status("Cô Hoa trúng số · Chọn một món ăn uống miễn phí!",true)
	elif reserved:
		_set_status(_blocker_detail("Tiền dành sẵn"), true)
	elif not any_available:
		_set_status("Chưa mua được món nào. Xem lý do bên cạnh giá.", true)
	else:
		_set_status("Chọn món muốn mua.")


func _focus_purchase() -> void:
	for button: Button in _buy_buttons.values():
		if not button.disabled:
			button.grab_focus()
			return
	_close_button.grab_focus()


func _set_status(message: String, emphasize: bool = false) -> void:
	_status_label.theme_type_variation = &"StatusLabel" if emphasize else &"MutedLabel"
	_status_label.text = message


func _price_for(id: String, base: int) -> int:
	var regular := _regular_price(id,base)
	return regular-_offer(id,regular)[1]


func _offer(id: String, base: int) -> Array:
	if _is_open and _life!=null and _life.luck!=null:
		return _life.luck.shop_offer(id,base)
	return ["",0]


func _regular_price(id: String, base: int) -> int:
	if _life != null and id in ["tra_da", "nuoc_mia"] and _life.affinity("NPC_CoHoa") >= 3:
		return roundi(base * 0.8)
	return base


func _update_balance(new_balance: int) -> void:
	if _balance_label == null:
		return
	_balance_label.text = "Ví " + WalletManager.format_vnd(new_balance)


func _on_balance_changed(new_balance: int) -> void:
	_update_balance(new_balance)
	_on_inventory_changed()


func _on_inventory_changed() -> void:
	if _is_open:
		_refresh_purchase_buttons()
