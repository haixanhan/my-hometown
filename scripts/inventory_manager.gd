extends Node

const INVENTORY_SLOT_COUNT := 14
const CARRY := 5
const TOTAL := CARRY + INVENTORY_SLOT_COUNT
const TICKET := "phieu_giao_hang"
const ROD := "can_tre"
const DB = preload("res://scripts/item_database.gd")

signal item_added(item_id: String, quantity_added: int, new_quantity: int)
signal item_removed(item_id: String, quantity_removed: int, new_quantity: int)
signal inventory_changed

# Indices 0–4 are carried. Only the next fourteen are accessible at home.
var slots: Array[Dictionary] = []
var _quest: Dictionary = {}
var _pending: Dictionary = {}


func _init() -> void:
	for i in TOTAL:
		slots.append({})


func _special(id: String) -> bool:
	return DB.ITEM_DEFINITIONS.get(id, {}).get("quest_item", false)


func _limit(id: String) -> int:
	return DB.ITEM_DEFINITIONS.get(id, {}).get("max_stack", 1)


func _pack(target: Array[Dictionary], id: String, count: int, first: int, end: int) -> int:
	var limit := _limit(id)
	for empty: bool in [false, true]:
		for i in range(first, end):
			var slot := target[i]
			if slot.is_empty() != empty or slot.get("item_id", id) != id:
				continue
			var old: int = slot.get("quantity", 0)
			var amount := mini(limit - old, count)
			target[i] = {"item_id": id, "quantity": old + amount}
			count -= amount
			if count == 0:
				return 0
	return count


func _take(target: Array[Dictionary], id: String, count: int) -> void:
	for i in CARRY:
		if target[i].get("item_id") == id:
			var used := mini(count, target[i].quantity)
			target[i].quantity -= used
			count -= used
			if target[i].quantity == 0:
				target[i] = {}
			if not count:
				return


func can_add_item(id: String, count: int = 1) -> bool:
	if id == ROD and (count != 1 or owns_rod()):
		return false
	if id.is_empty() or count <= 0 or id == TICKET and (count != 1 or owns_ticket()):
		return false
	return _special(id) or _pack(slots.duplicate(true), id, count, 0, CARRY) == 0


func add_item(id: String, count: int = 1) -> bool:
	if not can_add_item(id, count):
		return false
	if _special(id):
		_quest[id] = int(_quest.get(id, 0)) + count
	else:
		_pack(slots, id, count, 0, CARRY)
	item_added.emit(id, count, get_item_quantity(id))
	inventory_changed.emit()
	return true


func remove_item(id: String, count: int = 1) -> bool:
	if id in [TICKET, ROD] or not has_item(id, count):
		return false
	if _special(id):
		_quest[id] -= count
		if not _quest[id]:
			_quest.erase(id)
	else:
		_take(slots, id, count)
	item_removed.emit(id, count, get_item_quantity(id))
	inventory_changed.emit()
	return true


func consume_slot(index: int, id: String) -> bool:
	if index < 0 or index >= CARRY or slots[index].get("item_id") != id or id in [TICKET, ROD]:
		return false
	slots[index].quantity -= 1
	if not slots[index].quantity:
		slots[index] = {}
	item_removed.emit(id, 1, get_item_quantity(id))
	inventory_changed.emit()
	return true


func get_all_items() -> Dictionary:
	var result := _quest.duplicate()
	for i in CARRY:
		var slot := slots[i]
		if not slot.is_empty():
			result[slot.item_id] = int(result.get(slot.item_id, 0)) + int(slot.quantity)
	return result


func has_item(id: String, count: int = 1) -> bool:
	return count > 0 and get_item_quantity(id) >= count


func get_item_quantity(id: String) -> int:
	return get_all_items().get(id, 0)


func owns_rod() -> bool:
	return _pending.has(ROD) or slots.any(func(s: Dictionary) -> bool: return s.get("item_id") == ROD)


func owns_ticket() -> bool:
	return _pending.has(TICKET) or slots.any(func(s: Dictionary) -> bool: return s.get("item_id") == TICKET)


func grant_ticket() -> void:
	if owns_ticket() or add_item(TICKET):
		return
	_store_legacy(TICKET, 1)
	inventory_changed.emit()


func move_stack(source: int, destination: int, split: bool = false) -> bool:
	if source < 0 or destination < 0 or maxi(source, destination) >= TOTAL or source == destination:
		return false
	var a := slots[source]
	var b := slots[destination]
	if a.is_empty() or (split and a.quantity < 2):
		return false
	if not b.is_empty() and b.item_id != a.item_id:
		if split:
			return false
		slots[destination] = a
		slots[source] = b
	else:
		var count: int = ceili(a.quantity * 0.5) if split else a.quantity
		var existing: int = b.get("quantity", 0)
		count = mini(count, _limit(a.item_id) - existing)
		if count <= 0:
			return false
		slots[destination] = {"item_id": a.item_id, "quantity": existing + count}
		a.quantity -= count
		if not a.quantity:
			slots[source] = {}
	_refill_home()
	inventory_changed.emit()
	return true


func project_trade(take: Dictionary, give: Dictionary) -> Dictionary:
	var items := get_all_items()
	var trial := slots.duplicate(true)
	for id: String in take:
		if id in [TICKET, ROD] or not has_item(id, take[id]):
			return {"ok": false, "message": "Cần %s trong túi." % DB.get_definition(id).get("display_name", id)}
		items[id] -= int(take[id])
		if items[id] == 0:
			items.erase(id)
		if not _special(id):
			_take(trial, id, take[id])
	for id: String in give:
		if not _special(id) and _pack(trial, id, give[id], 0, CARRY) > 0:
			return {"ok": false, "message": "Đồ mang theo đã đầy. Hãy về nhà cất bớt đồ."}
		items[id] = int(items.get(id, 0)) + int(give[id])
	return {"ok": true, "items": items, "changed": items != get_all_items(), "slots": trial}


func apply_trade(trade: Dictionary) -> void:
	slots.assign(trade.slots)
	_restore_quest(trade.items)


func _restore_quest(items: Dictionary) -> void:
	_quest.clear()
	for id: String in items:
		if _special(id):
			_quest[id] = int(items[id])


func _store_legacy(id: String, count: int) -> void:
	var leftover := _pack(slots, id, count, CARRY, TOTAL)
	if leftover:
		_pending[id] = int(_pending.get(id, 0)) + leftover


func _refill_home() -> void:
	var waiting := _pending
	_pending = {}
	for id: String in waiting:
		_store_legacy(id, waiting[id])


func pending_count() -> int:
	return _pending.size()


func capture_layout() -> Dictionary:
	return {"slots": slots.duplicate(true), "pending": _pending.duplicate()}


func _valid_count(value: Variant) -> bool:
	return (value is int or value is float) and value > 0 and value <= 9007199254740991 and value == floorf(value)


func valid_layout(layout: Variant, items: Dictionary) -> bool:
	if not layout is Dictionary or not layout.get("slots") is Array or layout.slots.size() != TOTAL or not layout.get("pending") is Dictionary:
		return false
	var remaining := items.duplicate()
	var tickets: int = 0
	var rods := 0
	for i in TOTAL:
		var slot: Variant = layout.slots[i]
		if not slot is Dictionary:
			return false
		if slot.is_empty():
			continue
		if not slot.get("item_id") is String or slot.item_id.is_empty() or _special(slot.item_id):
			return false
		if not _valid_count(slot.get("quantity")) or slot.quantity > _limit(slot.item_id):
			return false
		if slot.item_id == TICKET:
			tickets += 1
		if slot.item_id == ROD:
			rods += 1
		if i < CARRY:
			remaining[slot.item_id] = int(remaining.get(slot.item_id, 0)) - int(slot.quantity)
	for id: String in remaining:
		if not _special(id) and remaining[id] != 0:
			return false
	for id: Variant in layout.pending:
		if not id is String or id.is_empty() or _special(id) or not _valid_count(layout.pending[id]):
			return false
		if id == TICKET:
			tickets += int(layout.pending[id])
	return tickets <= 1 and rods + int(layout.pending.get(ROD, 0)) <= 1


func restore_items(items: Dictionary, notify: bool = true, layout: Dictionary = {}, storage: Dictionary = {}) -> bool:
	for id: Variant in items:
		if not id is String or id.is_empty() or not _valid_count(items[id]):
			return false
	if not layout.is_empty() and not valid_layout(layout, items):
		return false
	_restore_quest(items)
	_pending = {}
	if layout.is_empty():
		for i in TOTAL:
			slots[i] = {}
		var ids := items.keys()
		ids.sort()
		for id: String in ids:
			if not _special(id):
				var rest := _pack(slots, id, items[id], 0, CARRY)
				if rest:
					_store_legacy(id, rest)
		for id: String in storage:
			if _special(id):
				_quest[id] = int(_quest.get(id, 0)) + int(storage[id])
			else:
				_store_legacy(id, storage[id])
	else:
		slots.assign(layout.slots.duplicate(true))
		for slot in slots:
			if not slot.is_empty():
				slot.quantity = int(slot.quantity)
		_pending = layout.pending.duplicate()
		_refill_home()
	if notify:
		inventory_changed.emit()
	return true


func clear_inventory() -> void:
	var previous := get_all_items()
	restore_items({}, false)
	for id: String in previous:
		item_removed.emit(id, previous[id], 0)
	inventory_changed.emit()
