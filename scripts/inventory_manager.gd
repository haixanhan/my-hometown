extends Node

const INVENTORY_SLOT_COUNT: int = 27
const ITEM_DATABASE = preload("res://scripts/item_database.gd")

signal item_added(item_id: String, quantity_added: int, new_quantity: int)
signal item_removed(item_id: String, quantity_removed: int, new_quantity: int)
signal inventory_changed

var _items: Dictionary[String, int] = {}


func add_item(item_id: String, quantity: int = 1) -> void:
	if item_id.is_empty():
		push_warning("Không thể thêm vật phẩm với item ID rỗng.")
		return

	if quantity <= 0:
		push_warning("Số lượng vật phẩm phải lớn hơn 0.")
		return

	var new_quantity: int = _items.get(item_id, 0) + quantity
	_items[item_id] = new_quantity
	item_added.emit(item_id, quantity, new_quantity)
	inventory_changed.emit()
	print("Item added: ", item_id, " +", quantity, " (", new_quantity, ")")


func remove_item(item_id: String, quantity: int = 1) -> bool:
	if item_id.is_empty():
		push_warning("Không thể xóa vật phẩm với item ID rỗng.")
		return false

	if quantity <= 0:
		push_warning("Số lượng vật phẩm phải lớn hơn 0.")
		return false

	var current_quantity: int = _items.get(item_id, 0)
	if current_quantity < quantity:
		return false

	var new_quantity: int = current_quantity - quantity
	if new_quantity == 0:
		_items.erase(item_id)
	else:
		_items[item_id] = new_quantity

	item_removed.emit(item_id, quantity, new_quantity)
	inventory_changed.emit()
	print("Item removed: ", item_id, " -", quantity, " (", new_quantity, ")")
	return true


func has_item(item_id: String, quantity: int = 1) -> bool:
	if item_id.is_empty() or quantity <= 0:
		return false

	return _items.get(item_id, 0) >= quantity


func get_item_quantity(item_id: String) -> int:
	if item_id.is_empty():
		return 0

	return _items.get(item_id, 0)


func can_add_item(item_id: String, quantity: int = 1) -> bool:
	if item_id.is_empty() or quantity <= 0:
		return false

	var used_slots: int = 0
	for existing_item_id_variant in _items:
		var existing_item_id: String = str(existing_item_id_variant)
		var existing_quantity: int = int(_items[existing_item_id])
		var max_stack: int = _get_max_stack(existing_item_id)
		used_slots += ceili(float(existing_quantity) / float(max_stack))

	var current_quantity: int = _items.get(item_id, 0)
	var current_item_slots: int = 0
	if current_quantity > 0:
		current_item_slots = ceili(
			float(current_quantity) / float(_get_max_stack(item_id))
		)

	var new_item_slots: int = ceili(
		float(current_quantity + quantity)
		/ float(_get_max_stack(item_id))
	)
	return used_slots - current_item_slots + new_item_slots <= INVENTORY_SLOT_COUNT


func get_all_items() -> Dictionary:
	var item_snapshot: Dictionary = _items.duplicate()
	return item_snapshot


func project_trade(take: Dictionary, give: Dictionary) -> Dictionary:
	var items: Dictionary = _items.duplicate()
	for id: String in take:
		var count: int = int(items.get(id, 0)) - int(take[id])
		if count < 0:
			var item: Dictionary = ITEM_DATABASE.get_definition(id)
			return {"ok": false, "message": "Cần %s trong túi." % item.get("display_name", id)}
		if count == 0:
			items.erase(id)
		else:
			items[id] = count
	for id: String in give:
		items[id] = int(items.get(id, 0)) + int(give[id])
	if not give.is_empty():
		var used_slots: int = 0
		for id: String in items:
			used_slots += ceili(float(items[id]) / _get_max_stack(id))
		if used_slots > INVENTORY_SLOT_COUNT:
			return {"ok": false, "message": "Túi đồ đầy. Hãy cất bớt đồ rồi thử lại."}
	return {"ok": true, "items": items, "changed": items != _items}


func restore_items(saved_items: Dictionary, notify: bool = true) -> bool:
	var restored_items: Dictionary[String, int] = {}
	for item_id_variant in saved_items:
		if typeof(item_id_variant) != TYPE_STRING:
			push_warning("Cannot restore inventory: item ID is not a string.")
			return false

		var quantity_variant: Variant = saved_items[item_id_variant]
		if not _is_integer_value(quantity_variant):
			push_warning(
				"Cannot restore inventory quantity for: "
				+ str(item_id_variant)
			)
			return false

		var quantity: int = int(float(quantity_variant))
		if quantity <= 0:
			push_warning(
				"Cannot restore non-positive inventory quantity for: "
				+ str(item_id_variant)
			)
			return false

		restored_items[str(item_id_variant)] = quantity

	_items = restored_items
	if notify:
		inventory_changed.emit()
	return true


func clear_inventory() -> void:
	if _items.is_empty():
		return

	var previous_items: Dictionary = _items.duplicate()
	_items.clear()

	for item_id_variant in previous_items:
		var item_id: String = str(item_id_variant)
		var quantity_removed: int = int(previous_items[item_id_variant])
		item_removed.emit(item_id, quantity_removed, 0)
		print(
			"Item removed: ",
			item_id,
			" -",
			quantity_removed,
			" (0)"
		)

	inventory_changed.emit()


func _is_integer_value(value: Variant) -> bool:
	var value_type: int = typeof(value)
	if value_type != TYPE_INT and value_type != TYPE_FLOAT:
		return false

	var number: float = float(value)
	return is_finite(number) and number == floorf(number)


func _get_max_stack(item_id: String) -> int:
	var definition: Dictionary = ITEM_DATABASE.get_definition(item_id)
	return maxi(1, int(definition.get("max_stack", 1)))
