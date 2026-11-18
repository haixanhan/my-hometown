extends Node

signal inventory_updated(item_id: String, new_quantity: int)

var items: Dictionary[String, int] = {
	"banh_mi": 0
}


func add_item(item_id: String, quantity: int) -> void:
	if item_id.is_empty():
		push_warning("Không thể thêm vật phẩm với item ID rỗng.")
		return

	if quantity <= 0:
		push_warning("Số lượng vật phẩm phải lớn hơn 0.")
		return

	if not items.has(item_id):
		items[item_id] = 0

	items[item_id] += quantity
	inventory_updated.emit(item_id, items[item_id])

	print("Đã thêm vật phẩm: ", item_id, " x", quantity)


func remove_item(item_id: String, quantity: int) -> bool:
	if quantity <= 0:
		push_warning("Số lượng vật phẩm phải lớn hơn 0.")
		return false

	if not has_item(item_id, quantity):
		return false

	items[item_id] -= quantity
	inventory_updated.emit(item_id, items[item_id])

	print("Đã lấy vật phẩm: ", item_id, " x", quantity)
	return true


func has_item(item_id: String, quantity: int) -> bool:
	if item_id.is_empty() or quantity <= 0:
		return false

	return items.get(item_id, 0) >= quantity


func get_item_quantity(item_id: String) -> int:
	if item_id.is_empty():
		return 0

	return items.get(item_id, 0)
