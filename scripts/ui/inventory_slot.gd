class_name InventorySlot
extends Control

signal slot_clicked
signal stack_dropped(source: int, destination: int, split: bool)

var storage_index := -1

@onready var item_icon: Control = $ItemIcon
@onready var icon_texture: TextureRect = $ItemIcon/IconTexture
@onready var icon_placeholder: ColorRect = $ItemIcon/IconPlaceholder
@onready var icon_letter: Label = $ItemIcon/IconLetter
@onready var quantity_label: Label = $QuantityLabel
@onready var slot_number_label: Label = $SlotNumberLabel
@onready var selection_border: Panel = $SelectionBorder

var item_id: String = ""
var item_quantity: int = 0
var _transfer_mark := Label.new()
var _warned_icon_paths: Dictionary[String, bool] = {}


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	$Background.remove_theme_stylebox_override("panel")
	$Background.theme_type_variation = &"SlotPaper"
	selection_border.remove_theme_stylebox_override("panel")
	selection_border.theme_type_variation = &"SlotSelected"
	if storage_index >= 0:
		var rim := StyleBoxFlat.new()
		rim.draw_center = false
		rim.set_border_width_all(2)
		rim.border_color = Color("#fff1a2")
		rim.set_corner_radius_all(3)
		rim.anti_aliasing = false
		selection_border.add_theme_stylebox_override("panel", rim)
	item_icon.position = Vector2(3, 3)
	item_icon.size = Vector2(24, 24)
	slot_number_label.position = Vector2(4, 2)
	slot_number_label.add_theme_color_override("font_color", Color("#4a2530"))
	slot_number_label.add_theme_color_override("font_outline_color", Color("#ffedb7"))
	slot_number_label.add_theme_constant_override("outline_size", 2)
	quantity_label.position = Vector2(14, 16)
	quantity_label.add_theme_color_override("font_outline_color", Color("#291e2c"))
	quantity_label.add_theme_constant_override("outline_size", 4)
	quantity_label.add_theme_font_size_override("font_size", 10)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_transfer_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_transfer_mark.position = Vector2(17, 0)
	_transfer_mark.add_theme_font_size_override("font_size", 13)
	_transfer_mark.add_theme_color_override("font_outline_color", Color("#261d24"))
	_transfer_mark.add_theme_constant_override("outline_size", 4)
	_transfer_mark.hide()
	add_child(_transfer_mark)
	_clear_slot()


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton:
		return

	var mouse_event: InputEventMouseButton = event as InputEventMouseButton
	if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_RIGHT and storage_index >= 0 and item_quantity > 1:
		force_drag(_payload(true), _preview())
		accept_event()
		return
	if mouse_event.button_index != MOUSE_BUTTON_LEFT or not mouse_event.pressed:
		return

	if focus_mode == FOCUS_ALL:
		grab_focus()
	slot_clicked.emit()
	accept_event()


func _payload(split: bool) -> Dictionary:
	return {"source": storage_index, "split": split, "item": item_id}


func _preview() -> Control:
	var preview := TextureRect.new()
	preview.texture = icon_texture.texture
	preview.texture_filter = TEXTURE_FILTER_NEAREST
	preview.modulate.a = 0.9
	return preview


func _get_drag_data(_at: Vector2) -> Variant:
	if storage_index < 0 or item_id.is_empty():
		return null
	set_drag_preview(_preview())
	return _payload(false)


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return storage_index >= 0 and data is Dictionary and data.has_all(["source", "split", "item"]) and data.source != storage_index and _can_receive(data.item, data.split)


func _can_receive(source_item: String, split: bool) -> bool:
	if item_id.is_empty():
		return true
	if item_id != source_item:
		return not split
	return item_quantity < int(preload("res://scripts/item_database.gd").get_definition(item_id).get("max_stack", 1))


func _notification(what: int) -> void:
	if storage_index < 0 or not is_node_ready():
		return
	if what == NOTIFICATION_DRAG_BEGIN:
		var data: Variant = get_viewport().gui_get_drag_data()
		if data is Dictionary and data.has_all(["source", "split", "item"]):
			mark_transfer(data.source, data.split)
	elif what == NOTIFICATION_DRAG_END:
		mark_transfer(-1, false)


func mark_transfer(source: int, split: bool) -> void:
	_transfer_mark.hide()
	if source < 0 or source >= InventoryManager.slots.size():
		return
	if storage_index == source:
		_transfer_mark.text = "↗"
		_transfer_mark.add_theme_color_override("font_color", Color("#ffed91"))
	elif not _can_receive(InventoryManager.slots[source].get("item_id", ""), split):
		_transfer_mark.text = "×"
		_transfer_mark.add_theme_color_override("font_color", Color("#ff9385"))
	else:
		return
	_transfer_mark.show()


func _drop_data(_at: Vector2, data: Variant) -> void:
	stack_dropped.emit(data.source, storage_index, data.split)


func set_slot_data(
	new_item_id: String,
	new_quantity: int,
	slot_number: String,
	icon_path: String
) -> void:
	item_id = new_item_id
	item_quantity = maxi(0, new_quantity)
	slot_number_label.text = slot_number
	slot_number_label.visible = not slot_number.is_empty()

	if item_id.is_empty() or item_quantity == 0:
		_clear_item()
		return

	quantity_label.text = str(item_quantity)
	quantity_label.visible = item_quantity > 1
	_show_item_icon(icon_path)


func set_selected(is_selected: bool) -> void:
	$Background.theme_type_variation = &"SlotActive" if is_selected else &"SlotPaper"
	$Background.modulate = Color("#728887") if storage_index >= 0 and item_id.is_empty() and not is_selected else Color.WHITE
	selection_border.visible = is_selected


func _show_item_icon(icon_path: String) -> void:
	item_icon.show()

	if icon_path.is_empty():
		_show_placeholder()
		return

	if not ResourceLoader.exists(icon_path):
		_warn_missing_icon(icon_path)
		_show_placeholder()
		return

	var loaded_resource: Resource = load(icon_path)
	var texture: Texture2D = loaded_resource as Texture2D
	if texture == null:
		_warn_missing_icon(icon_path)
		_show_placeholder()
		return

	icon_texture.texture = texture
	icon_texture.show()
	icon_placeholder.hide()
	icon_letter.hide()


func _show_placeholder() -> void:
	icon_texture.texture = null
	icon_texture.hide()
	icon_placeholder.show()
	icon_letter.text = item_id.substr(0, 1).to_upper()
	icon_letter.show()


func _clear_slot() -> void:
	item_id = ""
	item_quantity = 0
	slot_number_label.text = ""
	slot_number_label.hide()
	selection_border.hide()
	_clear_item()


func _clear_item() -> void:
	item_icon.hide()
	quantity_label.text = ""
	quantity_label.hide()


func _warn_missing_icon(icon_path: String) -> void:
	if _warned_icon_paths.has(icon_path):
		return

	_warned_icon_paths[icon_path] = true
	push_warning("Inventory slot icon is missing or invalid: " + icon_path)
