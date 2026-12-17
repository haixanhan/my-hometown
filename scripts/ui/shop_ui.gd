extends Control

const ITEM_DATABASE = preload("res://scripts/item_database.gd")
const ROUTINES = preload("res://scripts/daily_routines.gd")
const PANEL_SIZE: Vector2 = Vector2(380.0, 252.0)
const FISH_SAUCE_QUEST_ID: String = "buy_fish_sauce"
const FISH_SAUCE_ITEM_ID: String = "nuoc_mam"

@onready var interaction_manager: Node = \
	get_node("../../InteractionManager")

var _balance_label: Label
var _status_label: Label
var _is_open: bool = false
var _routines: ROUTINES
var _clock: Node
var _buy_buttons: Dictionary = {}
var _price_labels: Dictionary = {}
var _life: Node


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_shop_window()
	hide()
	if not WalletManager.balance_changed.is_connected(_on_balance_changed):
		WalletManager.balance_changed.connect(_on_balance_changed)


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
	if _is_open:
		return
	if not _regular_service() and not _quest_service():
		var dialogue: Node = interaction_manager.get_parent()
		var message: Array[String] = [
			"Tiệm mở lại lúc %s. Cháu ghé lại nhé." % _routines.next_opening(_clock.get_minutes())
		]
		dialogue.start_dialogue("Cô Hoa", message)
		return

	_is_open = true
	_status_label.text = "" if _regular_service() else "Cô Hoa bán nước mắm cho nhiệm vụ trong giờ nghỉ."
	_refresh_purchase_buttons()
	_update_balance(WalletManager.get_balance())
	show()
	interaction_manager.call("set_gameplay_input_locked", true)


func close_shop() -> void:
	if not _is_open:
		return

	_is_open = false
	hide()
	interaction_manager.call("set_gameplay_input_locked", false)


func purchase_item(item_id: String) -> bool:
	if not _can_buy(item_id):
		_status_label.text = "Tiệm mở lại lúc %s." % _routines.next_opening(_clock.get_minutes())
		return false
	var definition: Dictionary = ITEM_DATABASE.get_definition(item_id)
	if definition.is_empty() or not bool(definition.get("shop_item", false)):
		push_warning("Không tìm thấy mặt hàng trong cửa hàng: " + item_id)
		return false

	var item_name: String = str(definition.get("display_name", item_id))
	var price_variant: Variant = definition.get("price", 0)
	if typeof(price_variant) != TYPE_INT or int(price_variant) <= 0:
		push_warning("Giá mặt hàng không hợp lệ: " + item_id)
		return false
	var price: int = _price_for(item_id, price_variant)

	if not InventoryManager.can_add_item(item_id):
		_status_label.text = "Túi đồ đã đầy, không thể mua thêm."
		return false
	if not WalletManager.can_afford(price):
		_status_label.text = "Bạn không đủ tiền để mua " + item_name + "."
		return false
	var reserved_amount: int = QuestManager.get_fish_sauce_reserve()
	if item_id != FISH_SAUCE_ITEM_ID and WalletManager.get_balance() - price < reserved_amount:
		_status_label.text = "Cần giữ lại %s để mua nước mắm cho Bà Sáu." % WalletManager.format_vnd(reserved_amount)
		return false
	if not WalletManager.spend_money(price):
		_status_label.text = "Bạn không đủ tiền để mua " + item_name + "."
		return false

	InventoryManager.add_item(item_id)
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
	AudioManager.play_purchase_sfx()
	_refresh_purchase_buttons()
	_status_label.text = "Đã mua " + item_name + "."
	if not SaveManager.save_game():
		_status_label.text = (
			"Đã mua "
			+ item_name
			+ ", nhưng chưa lưu được dữ liệu."
		)
		push_warning("Không thể tự lưu sau khi mua " + item_id + ".")
	return true


func _build_shop_window() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.035, 0.066, 0.074, 0.78)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.name = "ShopPanel"
	panel.custom_minimum_size = PANEL_SIZE
	center.add_child(panel)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)

	var contents: VBoxContainer = VBoxContainer.new()
	contents.add_theme_constant_override("separation", 6)
	margin.add_child(contents)

	var title: Label = Label.new()
	title.text = "TẠP HÓA CÔ HOA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	contents.add_child(title)

	_balance_label = Label.new()
	_balance_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	contents.add_child(_balance_label)

	var separator: HSeparator = HSeparator.new()
	contents.add_child(separator)

	for item_id in ITEM_DATABASE.get_shop_item_ids():
		_create_item_row(contents, item_id)

	_status_label = Label.new()
	_status_label.custom_minimum_size.y = 22.0
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	contents.add_child(_status_label)

	var close_hint: Label = Label.new()
	close_hint.text = "Esc: Đóng cửa hàng"
	close_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	close_hint.add_theme_font_size_override("font_size", 10)
	contents.add_child(close_hint)


func _create_item_row(contents: VBoxContainer, item_id: String) -> void:
	var definition: Dictionary = ITEM_DATABASE.get_definition(item_id)
	if definition.is_empty():
		push_warning("Thiếu định nghĩa vật phẩm cửa hàng: " + item_id)
		return

	var row: HBoxContainer = HBoxContainer.new()
	row.custom_minimum_size.y = 38.0
	row.add_theme_constant_override("separation", 8)
	contents.add_child(row)

	var icon: TextureRect = TextureRect.new()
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

	var price_label: Label = Label.new()
	price_label.add_theme_font_size_override("font_size", 10)
	price_label.text = WalletManager.format_vnd(int(definition.get("price", 0)))
	details.add_child(price_label)
	_price_labels[item_id] = price_label

	var buy_button: Button = Button.new()
	buy_button.text = "Mua"
	buy_button.custom_minimum_size.x = 64.0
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


func _refresh_purchase_buttons() -> void:
	for id: String in _buy_buttons:
		_buy_buttons[id].disabled = not _can_buy(id)
		var base: int = int(ITEM_DATABASE.get_definition(id)["price"])
		_price_labels[id].text = WalletManager.format_vnd(_price_for(id, base))


func _price_for(id: String, base: int) -> int:
	if _life != null and id in ["tra_da", "nuoc_mia"] and _life.affinity("NPC_CoHoa") >= 3:
		return roundi(base * 0.8)
	return base


func _update_balance(new_balance: int) -> void:
	if _balance_label == null:
		return
	_balance_label.text = "Tiền: " + WalletManager.format_vnd(new_balance)


func _on_balance_changed(new_balance: int) -> void:
	_update_balance(new_balance)
