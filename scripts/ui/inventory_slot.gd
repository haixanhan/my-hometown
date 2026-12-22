class_name InventorySlot
extends Control

signal slot_clicked

@onready var item_icon: Control = $ItemIcon
@onready var icon_texture: TextureRect = $ItemIcon/IconTexture
@onready var icon_placeholder: ColorRect = $ItemIcon/IconPlaceholder
@onready var icon_letter: Label = $ItemIcon/IconLetter
@onready var quantity_label: Label = $QuantityLabel
@onready var slot_number_label: Label = $SlotNumberLabel
@onready var selection_border: Panel = $SelectionBorder

var item_id: String = ""
var item_quantity: int = 0
var _warned_icon_paths: Dictionary[String, bool] = {}


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	$Background.remove_theme_stylebox_override("panel")
	$Background.theme_type_variation = &"SlotPaper"
	selection_border.remove_theme_stylebox_override("panel")
	selection_border.theme_type_variation = &"SlotSelected"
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
	_clear_slot()


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton:
		return

	var mouse_event: InputEventMouseButton = event as InputEventMouseButton
	if mouse_event.button_index != MOUSE_BUTTON_LEFT or not mouse_event.pressed:
		return

	if focus_mode == FOCUS_ALL:
		grab_focus()
	slot_clicked.emit()
	accept_event()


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
