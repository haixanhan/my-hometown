extends Control

const SLOT_SCENE_PATH: String = "res://scenes/ui/inventory_slot.tscn"
signal use_requested(index: int)
signal home_required

const HOTBAR_SLOT_COUNT := InventoryManager.CARRY
var at_home := false
var ticket_used := false
var _carry_slots: Array[InventorySlot] = []
var _picked := -1
var _split_picked := false
var _home_label := Label.new()
var _carry_label := Label.new()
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
var _inventory_open: bool = false
var _refresh_queued: bool = false
var _selected_hotbar_index: int = 0
var _selected_inventory_index: int = 0
var _hotbar_timer := Timer.new()
var pad_hints := preload("res://scripts/ui/pad_hotbar.gd").new()


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	if name != "ScreenUI":
		push_warning("InventoryUI is expected to be attached to ScreenUI.")
	if hotbar == null:
		push_error("InventoryUI is missing Hotbar.")
		return
	_hotbar_timer.one_shot = true
	add_child(_hotbar_timer)
	_connect_signal(_hotbar_timer, &"timeout", _dim_hotbar)
	_highlight_hotbar()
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
	_connect_signal(close_button, &"pressed", close_inventory)
	_update_hints(interaction_manager.using_gamepad)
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
		_connect_signal(interaction_manager, &"gameplay_input_lock_changed", _on_gameplay_input_lock_changed)


func _input(event: InputEvent) -> void:
	if event.is_echo():
		return
	PadControls.observe(event)
	var split_button: bool = event is InputEventJoypadButton and event.button_index == JOY_BUTTON_X
	if event.is_action_pressed("toggle_inventory") and not (_inventory_open and split_button):
		if _inventory_open:
			close_inventory()
		elif _is_dialogue_active() or _is_gameplay_input_locked():
			return
		else:
			open_inventory()
		get_viewport().set_input_as_handled()
		return
	if _inventory_open:
		if event is InputEventMouseButton:
			$InventoryWindow/WindowPanel/ControlHint.text = "Kéo thả · Chuột phải tách đôi"
		elif event is InputEventKey:
			_update_hints(false)
		var split: bool = event.is_pressed() and (
			split_button
			or (event is InputEventKey and event.keycode == KEY_T)
		)
		if event.is_action_pressed("ui_cancel"):
			if _picked >= 0:
				_picked = -1
				_split_picked = false
				_refresh_inventory()
			else:
				close_inventory()
			get_viewport().set_input_as_handled()
		elif split or event.is_action_pressed("ui_accept"):
			var focused := get_viewport().gui_get_focus_owner() as InventorySlot
			if focused != null and focused.storage_index >= 0:
				if split and focused.item_quantity < 2:
					if _picked < 0:
						space_summary.text = "Cần ít nhất 2 món để tách."
				elif (split or _picked < 0) and not focused.item_id.is_empty():
					_picked = focused.storage_index
					_split_picked = split
					_inspect(_picked)
					space_summary.text = "Tách đôi · Chọn ô đích rồi xác nhận" if split else "Chọn ô đích rồi nhấn xác nhận"
				elif _picked >= 0:
					_move(_picked, focused.storage_index, _split_picked)
				get_viewport().set_input_as_handled()
		return
	if _is_gameplay_input_locked() or _is_dialogue_active() or not event.is_pressed():
		return
	if event is InputEventJoypadButton and event.button_index in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
		_cycle_carried(1 if event.button_index == JOY_BUTTON_DPAD_RIGHT else -1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pad_use"):
		if get_selected_item_id().is_empty():
			_cycle_carried(1)
		else:
			pad_hints.describe()
			_use(_selected_hotbar_index)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey:
		var key: int = event.physical_keycode if event.physical_keycode else event.keycode
		if key >= KEY_1 and key <= KEY_5:
			_use(key - KEY_1)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		select_hotbar_slot(posmod(_selected_hotbar_index + (-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1), HOTBAR_SLOT_COUNT))
		get_viewport().set_input_as_handled()


func _cycle_carried(step: int) -> void:
	for offset in range(1,HOTBAR_SLOT_COUNT+1):
		var index := posmod(_selected_hotbar_index+offset*step,HOTBAR_SLOT_COUNT)
		if not InventoryManager.slots[index].is_empty():
			select_hotbar_slot(index)
			pad_hints.describe()
			return


func _use(index: int) -> void:
	if _inventory_open or _is_gameplay_input_locked() or _is_dialogue_active():
		return
	select_hotbar_slot(index)
	if not get_selected_item_id().is_empty():
		use_requested.emit(index)


func is_inventory_open() -> bool:
	return _inventory_open


func get_selected_hotbar_index() -> int:
	return _selected_hotbar_index


func get_selected_item_id() -> String:
	return InventoryManager.slots[_selected_hotbar_index].get("item_id", "")


func set_selected_hotbar_index(index: int) -> void:
	select_hotbar_slot(clampi(index, 0, HOTBAR_SLOT_COUNT - 1))


func open_inventory() -> void:
	if _inventory_open or _is_dialogue_active() or _is_gameplay_input_locked():
		return
	if not at_home:
		home_required.emit()
		return
	_inventory_open = true
	item_description_label.add_theme_font_size_override("font_size", 13 if AudioManager.large_text else 12)
	item_name_label.add_theme_font_size_override("font_size", 16 if AudioManager.large_text else 14)
	_update_hints(interaction_manager.using_gamepad)
	inventory_window.show()
	_set_gameplay_input_locked(true)
	_refresh_inventory()
	_inventory_slots[_selected_inventory_index].grab_focus()


func close_inventory() -> void:
	if not _inventory_open:
		return
	if get_viewport().gui_is_dragging():
		get_viewport().gui_cancel_drag()
	_picked = -1
	_split_picked = false
	_inventory_open = false
	inventory_window.hide()
	_set_gameplay_input_locked(false)


func select_hotbar_slot(index: int) -> void:
	if index >= 0 and index < HOTBAR_SLOT_COUNT:
		_highlight_hotbar()
		_selected_hotbar_index = index
		_refresh_inventory()


func _highlight_hotbar() -> void:
	hotbar.modulate.a = 1.0
	_hotbar_timer.start(5.0)


func _dim_hotbar() -> void:
	hotbar.modulate.a = 0.82


func _create_slots() -> void:
	var panel: Panel = $InventoryWindow/WindowPanel
	panel.offset_top = -166
	panel.offset_bottom = 166
	panel.get_node("HeaderRow/TitleLabel").text = "Tủ đồ tại nhà"
	for caption: Label in [_home_label, _carry_label]:
		caption.theme_type_variation = &"StatusLabel"
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.size.x = 304
		panel.add_child(caption)
	_home_label.position = Vector2(14, 38)
	item_grid.position.y = 58
	_carry_label.position = Vector2(14, 129)
	space_summary.position.y = 185
	space_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var details: Panel = panel.get_node("ItemDetailsPanel")
	details.position.y = 205
	details.size.y = 81
	item_description_label.size.y = 54
	panel.get_node("ControlHint").position.y = 295
	close_button.position.y = 295
	var row := HBoxContainer.new()
	row.position = Vector2(82, 149)
	row.add_theme_constant_override("separation", 2)
	panel.add_child(row)
	for i in HOTBAR_SLOT_COUNT:
		var slot := _slot_scene.instantiate() as InventorySlot
		hotbar_slot_container.add_child(slot)
		_connect_signal(slot, &"slot_clicked", _use.bind(i))
		_hotbar_slots.append(slot)
		_carry_slots.append(_home_slot(row, i))
	for i in InventoryManager.INVENTORY_SLOT_COUNT:
		_inventory_slots.append(_home_slot(item_grid, i + HOTBAR_SLOT_COUNT))
	close_button.focus_neighbor_top = close_button.get_path_to(_carry_slots.back())


func _home_slot(parent: Container, index: int) -> InventorySlot:
	var slot := _slot_scene.instantiate() as InventorySlot
	slot.storage_index = index
	slot.focus_mode = Control.FOCUS_ALL
	parent.add_child(slot)
	_connect_signal(slot, &"focus_entered", _inspect.bind(index))
	_connect_signal(slot, &"slot_clicked", _inspect.bind(index))
	_connect_signal(slot, &"stack_dropped", _move)
	return slot


func _move(source: int, destination: int, split: bool) -> void:
	_picked = -1
	_split_picked = false
	if not at_home or not _inventory_open:
		return
	var changed := InventoryManager.move_stack(source, destination, split)
	_refresh_inventory()
	_inspect(destination)
	if split and not changed:
		space_summary.text = "Chọn ô trống hoặc cùng loại còn chỗ."
	if changed and not SaveManager.save_game():
		space_summary.text = "Chưa ghi được bản lưu."


func _refresh_inventory() -> void:
	var used := 0
	var carried := 0
	for i in InventoryManager.TOTAL:
		var entry := InventoryManager.slots[i]
		var id: String = entry.get("item_id", "")
		var item: Dictionary = ITEM_DATABASE.get_definition(id)
		var number := str(i + 1) if i < HOTBAR_SLOT_COUNT else ""
		var targets: Array[InventorySlot] = []
		if i < HOTBAR_SLOT_COUNT:
			if not id.is_empty():
				carried += 1
			targets.append(_hotbar_slots[i])
			targets.append(_carry_slots[i])
		else:
			targets.append(_inventory_slots[i - HOTBAR_SLOT_COUNT])
			if not id.is_empty():
				used += 1
		for slot in targets:
			var hotkey := "" if interaction_manager.using_gamepad else number
			slot.set_slot_data(id, entry.get("quantity", 0), hotkey, item.get("icon_path", ""))
			var spent := id == InventoryManager.TICKET and ticket_used
			slot.modulate = Color(0.58, 0.58, 0.58) if spent else Color.WHITE
			slot.tooltip_text = "Đã dùng hôm nay" if spent else item.get("display_name", id)
	for i in HOTBAR_SLOT_COUNT:
		_hotbar_slots[i].set_selected(i == _selected_hotbar_index)
	_home_label.text = "Đồ để ở nhà   ·   %d/%d" % [used, InventoryManager.INVENTORY_SLOT_COUNT]
	_carry_label.text = "Đồ mang theo   ·   %d/%d" % [carried, HOTBAR_SLOT_COUNT]
	space_summary.text = "Chọn đồ để chuyển giữa tủ và túi"
	if InventoryManager.pending_count():
		space_summary.text = "Còn đồ chờ nhận. Hãy để trống ô ở nhà."
	if _inventory_open:
		var focused := get_viewport().gui_get_focus_owner() as InventorySlot
		_inspect(focused.storage_index if focused != null and focused.storage_index >= 0 else _selected_inventory_index + HOTBAR_SLOT_COUNT)


func set_ticket_used(value: bool) -> void:
	if ticket_used != value:
		ticket_used = value
		_refresh_inventory()


func _inspect(index: int) -> void:
	if index >= HOTBAR_SLOT_COUNT:
		_selected_inventory_index = index - HOTBAR_SLOT_COUNT
	for slot in _inventory_slots + _carry_slots:
		slot.set_selected(slot.storage_index == index)
		slot.mark_transfer(_picked, _split_picked)
	var entry := InventoryManager.slots[index]
	var id: String = entry.get("item_id", "")
	var item: Dictionary = ITEM_DATABASE.get_definition(id)
	item_name_label.text = item.get("display_name", "Ô trống" if id.is_empty() else id)
	item_description_label.text = item.get("description", "Chuyển vật phẩm vào hàng mang theo.")
	if interaction_manager.using_gamepad and id == InventoryManager.ROD:
		item_description_label.text = "Thả câu bằng %s ở mép nước. Nhấn %s khi phao chìm. Tốn 2 năng lượng." % [PadControls.key("use"), PadControls.label(0)]
	selected_quantity_label.text = "" if entry.is_empty() else "× %d" % entry.quantity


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
	close_button.text = "Đóng  ·  "+(PadControls.label(1) if gamepad else "Esc")
	$InventoryWindow/WindowPanel/ControlHint.text = (
		"%s chuyển · %s tách đôi" % [PadControls.label(0),PadControls.label(2)] if gamepad else "Enter chuyển · T tách đôi"
	)
	if _hotbar_slots.size() == HOTBAR_SLOT_COUNT:
		_refresh_inventory()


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
	_highlight_hotbar()
	_queue_inventory_refresh()


func _on_wallet_balance_changed(_new_balance: int) -> void:
	_refresh_wallet_summary()


func _on_dialogue_started() -> void:
	hotbar.hide()


func _on_dialogue_closed() -> void:
	_on_gameplay_input_lock_changed(_is_gameplay_input_locked())


func _on_gameplay_input_lock_changed(locked: bool) -> void:
	hotbar.visible = not locked and not _is_dialogue_active()


