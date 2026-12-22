extends Control

const SLOT_SCENE_PATH: String = "res://scenes/ui/inventory_slot.tscn"
const HOTBAR_SLOT_COUNT: int = 9
const ITEM_DATABASE = preload("res://scripts/item_database.gd")

@onready var hotbar: Control = get_node_or_null("Hotbar") as Control
@onready var hotbar_slot_container: HBoxContainer = \
	get_node_or_null("Hotbar/SlotContainer") as HBoxContainer
@onready var inventory_window: Control = \
	get_node_or_null("InventoryWindow") as Control
@onready var item_grid: GridContainer = \
	get_node_or_null("InventoryWindow/WindowPanel/ItemGrid") as GridContainer
@onready var item_name_label: Label = \
	get_node_or_null("InventoryWindow/WindowPanel/ItemDetailsPanel/ItemNameLabel") as Label
@onready var item_description_label: Label = \
	get_node_or_null("InventoryWindow/WindowPanel/ItemDetailsPanel/ItemDescriptionLabel") as Label
@onready var selected_quantity_label: Label = \
	get_node_or_null("InventoryWindow/WindowPanel/ItemDetailsPanel/SelectedQuantityLabel") as Label
@onready var wallet_summary: Label = \
	get_node_or_null("InventoryWindow/WindowPanel/HeaderRow/WalletSummary") as Label
@onready var space_summary: Label = $InventoryWindow/WindowPanel/SpaceSummary
@onready var close_button: Button = $InventoryWindow/WindowPanel/CloseButton
@onready var dialogue_manager: Node = get_parent()
@onready var interaction_manager: Node = \
	get_node_or_null("../InteractionManager")

var _inventory_manager: Node
var _wallet_manager: Node
var _slot_scene: PackedScene
var _hotbar_slots: Array[InventorySlot] = []
var _inventory_slots: Array[InventorySlot] = []
var _item_entries: Array[Dictionary] = []
var _warned_unknown_item_ids: Dictionary[String, bool] = {}
var _inventory_open: bool = false
var _refresh_queued: bool = false
var _overflow_warning_emitted: bool = false
var _selected_hotbar_index: int = 0
var _selected_inventory_index: int = 0


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	if name != "ScreenUI":
		push_warning("InventoryUI is expected to be attached to ScreenUI.")
	if hotbar == null:
		push_error("InventoryUI is missing Hotbar.")
	if hotbar_slot_container == null:
		push_error("InventoryUI is missing Hotbar/SlotContainer.")
	if inventory_window == null:
		push_error("InventoryUI is missing InventoryWindow.")
	if item_grid == null:
		push_error("InventoryUI is missing InventoryWindow ItemGrid.")
	if interaction_manager == null:
		push_warning("InventoryUI cannot find InteractionManager.")

	_inventory_manager = get_node_or_null("/root/InventoryManager")
	if _inventory_manager == null:
		push_warning("InventoryManager Autoload is missing.")
	_wallet_manager = get_node_or_null("/root/WalletManager")
	if _wallet_manager == null:
		push_warning("WalletManager Autoload is missing.")

	_slot_scene = ResourceLoader.load(SLOT_SCENE_PATH) as PackedScene
	if _slot_scene == null:
		push_error("InventoryUI cannot load slot scene: " + SLOT_SCENE_PATH)

	if (
		hotbar_slot_container == null
		or item_grid == null
		or inventory_window == null
		or _slot_scene == null
	):
		return

	_create_slots()
	var header: HBoxContainer = $InventoryWindow/WindowPanel/HeaderRow
	var bag := TextureRect.new()
	bag.texture = preload("res://assets/ui/neighborhood/bag.png")
	bag.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	bag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(bag)
	header.move_child(bag, 0)
	$Hotbar/HotbarBackground.hide()
	_connect_signal(interaction_manager, &"input_device_changed", _update_hints)
	close_button.pressed.connect(close_inventory)
	inventory_window.hide()
	_inventory_open = false

	if _inventory_manager != null:
		_connect_signal(
			_inventory_manager,
			&"item_added",
			_on_item_added
		)
		_connect_signal(
			_inventory_manager,
			&"item_removed",
			_on_item_removed
		)
		_connect_signal(
			_inventory_manager,
			&"inventory_changed",
			_on_inventory_changed
		)
		_refresh_inventory()

	if _wallet_manager != null:
		_connect_signal(
			_wallet_manager,
			&"balance_changed",
			_on_wallet_balance_changed
		)
		_refresh_wallet_summary()

	if dialogue_manager != null:
		_connect_signal(
			dialogue_manager,
			&"dialogue_started",
			_on_dialogue_started
		)
		_connect_signal(
			dialogue_manager,
			&"dialogue_closed",
			_on_dialogue_closed
		)

	if interaction_manager != null:
		interaction_manager.gameplay_input_lock_changed.connect(_on_gameplay_input_lock_changed)


func _input(event: InputEvent) -> void:
	if (
		event.is_action_pressed("toggle_inventory")
		and not _is_key_echo(event)
	):
		if _inventory_open:
			close_inventory()
		elif not _is_dialogue_active() and not _is_gameplay_input_locked():
			open_inventory()
		get_viewport().set_input_as_handled()
		return

	if (
		_inventory_open
		and event.is_action_pressed("ui_cancel")
		and not _is_key_echo(event)
	):
		close_inventory()
		get_viewport().set_input_as_handled()
		return

	if not _inventory_open and _is_gameplay_input_locked():
		return

	if event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if not key_event.pressed or key_event.echo:
			return
		var hotbar_index: int = _get_hotbar_index_for_key(
			key_event.physical_keycode
		)
		if hotbar_index >= 0 and (
			_inventory_open or not _is_dialogue_active()
		):
			select_hotbar_slot(hotbar_index)
			get_viewport().set_input_as_handled()
			return

	if event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event as InputEventMouseButton
		if not mouse_event.pressed:
			return
		var wheel_direction: int = 0
		if mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP:
			wheel_direction = -1
		elif mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			wheel_direction = 1

		if wheel_direction != 0 and not _is_dialogue_active():
			var next_index: int = posmod(
				_selected_hotbar_index + wheel_direction,
				HOTBAR_SLOT_COUNT
			)
			select_hotbar_slot(next_index)
			get_viewport().set_input_as_handled()


func is_inventory_open() -> bool:
	return _inventory_open


func get_selected_hotbar_index() -> int:
	return _selected_hotbar_index


func get_selected_item_id() -> String:
	var index: int = _selected_inventory_index if _inventory_open else _selected_hotbar_index
	return String(_item_entries[index]["item_id"]) if index < _item_entries.size() else ""


func set_selected_hotbar_index(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= HOTBAR_SLOT_COUNT:
		push_warning("Invalid hotbar slot index: " + str(slot_index))
		return

	select_hotbar_slot(slot_index)


func open_inventory() -> void:
	if (
		_inventory_open
		or _is_dialogue_active()
		or _is_gameplay_input_locked()
	):
		return
	if inventory_window == null:
		push_error("Cannot open InventoryWindow: node is missing.")
		return

	_inventory_open = true
	inventory_window.show()
	_set_gameplay_input_locked(true)
	_refresh_selected_item_details()
	_inventory_slots[_selected_inventory_index].grab_focus()


func close_inventory() -> void:
	if not _inventory_open:
		return

	_inventory_open = false
	if inventory_window != null:
		inventory_window.hide()
	_set_gameplay_input_locked(false)


func select_hotbar_slot(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= HOTBAR_SLOT_COUNT:
		push_warning("Invalid hotbar slot index: " + str(slot_index))
		return

	_selected_hotbar_index = slot_index
	_selected_inventory_index = slot_index
	_update_slot_selection()
	_refresh_selected_item_details()
	if _inventory_open:
		_inventory_slots[slot_index].grab_focus()


func _create_slots() -> void:
	for index in range(HOTBAR_SLOT_COUNT):
		var hotbar_slot: InventorySlot = _slot_scene.instantiate() as InventorySlot
		if hotbar_slot == null:
			push_error("Inventory slot scene root must use InventorySlot.")
			return
		hotbar_slot.name = "Slot%02d" % (index + 1)
		hotbar_slot.slot_clicked.connect(_on_hotbar_slot_clicked.bind(index))
		hotbar_slot_container.add_child(hotbar_slot)
		hotbar_slot.set_slot_data("", 0, str(index + 1), "")
		_hotbar_slots.append(hotbar_slot)

	item_grid.columns = HOTBAR_SLOT_COUNT
	for index in range(InventoryManager.INVENTORY_SLOT_COUNT):
		var inventory_slot: InventorySlot = \
			_slot_scene.instantiate() as InventorySlot
		if inventory_slot == null:
			push_error("Inventory slot scene root must use InventorySlot.")
			return
		inventory_slot.name = "GridSlot%02d" % (index + 1)
		var slot_number: String = str(index + 1) if index < HOTBAR_SLOT_COUNT else ""
		inventory_slot.slot_clicked.connect(
			_on_inventory_slot_clicked.bind(index)
		)
		inventory_slot.focus_mode = Control.FOCUS_ALL
		inventory_slot.focus_entered.connect(_on_inventory_slot_clicked.bind(index))
		item_grid.add_child(inventory_slot)
		if index >= InventoryManager.INVENTORY_SLOT_COUNT - HOTBAR_SLOT_COUNT:
			inventory_slot.focus_neighbor_bottom = inventory_slot.get_path_to(close_button)
		inventory_slot.set_slot_data("", 0, slot_number, "")
		_inventory_slots.append(inventory_slot)
	close_button.focus_neighbor_top = close_button.get_path_to(_inventory_slots.back())


func _refresh_inventory() -> void:
	if _inventory_manager == null:
		return

	var item_snapshot: Dictionary = _inventory_manager.call("get_all_items")
	var item_ids: Array[String] = []
	for item_id_variant in item_snapshot.keys():
		item_ids.append(str(item_id_variant))
	item_ids.sort()

	_item_entries.clear()
	for item_id in item_ids:
		var definition: Dictionary = _get_item_definition(item_id)
		var max_stack: int = maxi(1, int(definition.get("max_stack", 1)))
		var remaining_quantity: int = int(item_snapshot.get(item_id, 0))
		while remaining_quantity > 0:
			var stack_quantity: int = mini(remaining_quantity, max_stack)
			_item_entries.append({
				"item_id": item_id,
				"quantity": stack_quantity
			})
			remaining_quantity -= stack_quantity

	if _item_entries.size() > InventoryManager.INVENTORY_SLOT_COUNT:
		if not _overflow_warning_emitted:
			push_warning(
				"InventoryUI has more than 27 stacks; excess stacks are not displayed."
			)
			_overflow_warning_emitted = true
	else:
		_overflow_warning_emitted = false

	_update_slot_data(_hotbar_slots, HOTBAR_SLOT_COUNT)
	_update_slot_data(
		_inventory_slots,
		InventoryManager.INVENTORY_SLOT_COUNT
	)
	_update_slot_selection()
	space_summary.text = "%d / %d ô đã dùng" % [
		mini(_item_entries.size(), InventoryManager.INVENTORY_SLOT_COUNT),
		InventoryManager.INVENTORY_SLOT_COUNT,
	]
	_refresh_selected_item_details()


func _update_slot_data(slots: Array[InventorySlot], slot_count: int) -> void:
	for index in range(mini(slots.size(), slot_count)):
		var item_id: String = ""
		var quantity: int = 0
		var icon_path: String = ""
		if index < _item_entries.size():
			var entry: Dictionary = _item_entries[index]
			item_id = str(entry.get("item_id", ""))
			quantity = int(entry.get("quantity", 0))
			var definition: Dictionary = _get_item_definition(item_id)
			icon_path = str(definition.get("icon_path", ""))

		var slot_number: String = ""
		if index < HOTBAR_SLOT_COUNT:
			slot_number = str(index + 1)
		slots[index].set_slot_data(
			item_id,
			quantity,
			slot_number,
			icon_path
		)


func _refresh_selected_item_details() -> void:
	if (
		item_name_label == null
		or item_description_label == null
		or selected_quantity_label == null
	):
		return

	if (
		_selected_inventory_index < 0
		or _selected_inventory_index >= _item_entries.size()
	):
		item_name_label.text = "Túi đồ đang trống" if _item_entries.is_empty() else "Ô trống"
		item_description_label.text = (
			"Đồ nhặt được và hàng mua sẽ xuất hiện ở đây."
			if _item_entries.is_empty() else "Chọn một ô có vật phẩm để xem chi tiết."
		)
		selected_quantity_label.text = ""
		return

	var entry: Dictionary = _item_entries[_selected_inventory_index]
	var item_id: String = str(entry.get("item_id", ""))
	var quantity: int = int(entry.get("quantity", 0))
	var definition: Dictionary = _get_item_definition(item_id)
	item_name_label.text = str(definition.get("display_name", item_id))
	item_description_label.text = str(
		definition.get("description", "Chưa có mô tả.")
	)
	selected_quantity_label.text = "× %d" % quantity


func _update_slot_selection() -> void:
	for index in range(_hotbar_slots.size()):
		_hotbar_slots[index].set_selected(index == _selected_hotbar_index)
	for index in range(_inventory_slots.size()):
		_inventory_slots[index].set_selected(
			index == _selected_inventory_index
		)


func _get_item_definition(item_id: String) -> Dictionary:
	var definition: Dictionary = ITEM_DATABASE.get_definition(item_id)
	if definition.is_empty():
		if not _warned_unknown_item_ids.has(item_id):
			_warned_unknown_item_ids[item_id] = true
			push_warning("Missing item definition: " + item_id)
		return {
			"item_id": item_id,
			"display_name": item_id,
			"description": "Chưa có mô tả.",
			"max_stack": 1,
			"icon_path": ""
		}
	return definition


func _set_gameplay_input_locked(is_locked: bool) -> void:
	if interaction_manager == null:
		return
	if not interaction_manager.has_method("set_gameplay_input_locked"):
		push_warning("InteractionManager cannot set gameplay input lock.")
		return
	interaction_manager.call("set_gameplay_input_locked", is_locked)


func _is_gameplay_input_locked() -> bool:
	return (
		interaction_manager != null
		and bool(interaction_manager.call("is_gameplay_input_locked"))
	)


func _is_dialogue_active() -> bool:
	return (
		dialogue_manager != null
		and bool(dialogue_manager.get("dialogue_active"))
	)


func _update_hints(gamepad: bool) -> void:
	close_button.text = "Đóng  ·  B" if gamepad else "Đóng  ·  Esc"
	$InventoryWindow/WindowPanel/ControlHint.text = (
		"D-pad  ·  Chọn ô" if gamepad else "1–9  Chọn nhanh  ·  F  Dùng món"
	)


func _get_hotbar_index_for_key(physical_keycode: int) -> int:
	match physical_keycode:
		KEY_1:
			return 0
		KEY_2:
			return 1
		KEY_3:
			return 2
		KEY_4:
			return 3
		KEY_5:
			return 4
		KEY_6:
			return 5
		KEY_7:
			return 6
		KEY_8:
			return 7
		KEY_9:
			return 8
	return -1


func _is_key_echo(event: InputEvent) -> bool:
	if event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		return key_event.echo
	return false


func _connect_signal(
	source: Node,
	signal_name: StringName,
	callback: Callable
) -> void:
	if not source.has_signal(signal_name):
		push_warning("Missing signal " + String(signal_name) + " on " + source.name)
		return
	if not source.is_connected(signal_name, callback):
		source.connect(signal_name, callback)


func _queue_inventory_refresh() -> void:
	if _refresh_queued:
		return
	_refresh_queued = true
	call_deferred("_run_queued_inventory_refresh")


func _run_queued_inventory_refresh() -> void:
	_refresh_queued = false
	_refresh_inventory()


func _refresh_wallet_summary() -> void:
	if wallet_summary == null:
		return
	if _wallet_manager == null:
		wallet_summary.text = "-- đ"
		return
	wallet_summary.text = str(
		_wallet_manager.call(
			"format_vnd",
			int(_wallet_manager.call("get_balance"))
		)
	)


func _on_item_added(
	_item_id: String,
	_quantity_added: int,
	_new_quantity: int
) -> void:
	_queue_inventory_refresh()


func _on_item_removed(
	_item_id: String,
	_quantity_removed: int,
	_new_quantity: int
) -> void:
	_queue_inventory_refresh()


func _on_inventory_changed() -> void:
	_queue_inventory_refresh()


func _on_wallet_balance_changed(_new_balance: int) -> void:
	_refresh_wallet_summary()


func _on_dialogue_started() -> void:
	hotbar.hide()


func _on_dialogue_closed() -> void:
	_on_gameplay_input_lock_changed(_is_gameplay_input_locked())


func _on_gameplay_input_lock_changed(locked: bool) -> void:
	hotbar.visible = not locked and not _is_dialogue_active()


func _on_hotbar_slot_clicked(slot_index: int) -> void:
	select_hotbar_slot(slot_index)


func _on_inventory_slot_clicked(slot_index: int) -> void:
	if (
		slot_index < 0
		or slot_index >= InventoryManager.INVENTORY_SLOT_COUNT
	):
		push_warning("Invalid inventory slot index: " + str(slot_index))
		return
	_selected_inventory_index = slot_index
	if slot_index < HOTBAR_SLOT_COUNT:
		_selected_hotbar_index = slot_index
	_update_slot_selection()
	_refresh_selected_item_details()
