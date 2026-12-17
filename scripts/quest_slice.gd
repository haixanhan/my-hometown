extends RefCounted

signal changed(quest_id: String)

const CATALOG = preload("res://scripts/quest_slice_catalog.gd")
const MINUTES_PER_DAY := 1440
const MAX_TIME := 1_440_000_002_880
const RAIN_COOLDOWN := 110
const WALLET_WINDOW := 140
const RAIN_WINDOW := 150

enum Status { NOT_STARTED, ACTIVE, READY, COMPLETE }

var definitions: Dictionary
var points: Dictionary
var tracked: String = ""
var _records: Dictionary = {}
var _encounters: Dictionary = {}
var _committing := false


func _init(data: Dictionary) -> void:
	definitions = data["definitions"]
	points = data["points"]


func status(id: String) -> int:
	var record: Dictionary = _records.get(id, {})
	if record.is_empty() or record["failed"]:
		return Status.NOT_STARTED
	if record["claimed"]:
		return Status.COMPLETE
	return Status.READY if pending_steps(id).is_empty() else Status.ACTIVE


func was_late(id: String) -> bool:
	return _records.get(id, {}).get("failed", false)


func pending_steps(id: String) -> Array:
	var done: Array = _records.get(id, {}).get("done", [])
	for stage: Array in definitions[id]["stages"]:
		var pending: Array = stage.filter(func(step: Dictionary) -> bool: return step["id"] not in done)
		if not pending.is_empty():
			return pending
	return []


func has_done(id: String, step: String) -> bool:
	return step in _records.get(id, {}).get("done", [])


func progress(id: String) -> Vector2i:
	var total: int = 0
	for stage: Array in definitions[id]["stages"]:
		total += stage.size()
	return Vector2i(_records.get(id, {}).get("done", []).size(), total)


func decision(id: String, step: String) -> Dictionary:
	var choice: String = _records.get(id, {}).get("decisions", {}).get(step, "")
	if not choice.is_empty():
		for stage: Array in definitions[id]["stages"]:
			for objective: Dictionary in stage:
				if objective["id"] == step:
					for option: Dictionary in objective["options"]:
						if option["id"] == choice:
							return option
	return {}


func start_requirement(id: String, now: int) -> String:
	var quest: Dictionary = definitions[id]
	for prerequisite: String in quest.get("after", []):
		if status(prerequisite) != Status.COMPLETE:
			return "Hoàn thành «%s» trước." % definitions[prerequisite]["title"]
	if not is_scheduled(quest, now):
		return "Giờ nhận ca 07:00–11:00."
	var event: String = quest.get("event", "")
	if event == "wallet" and now >= int(_encounters.get("wallet_until", 0)):
		return "Chiếc ví sẽ xuất hiện vào một thời điểm ngẫu nhiên ban ngày ở chợ."
	if event == "rain" and now >= int(_encounters.get("rain_until", 0)):
		return "Ghé mái hiên chợ khi có mưa hoặc vừa tạnh."
	return ""


func start(id: String, now: int) -> String:
	if _committing or status(id) != Status.NOT_STARTED or not start_requirement(id, now).is_empty():
		return "Chưa đến lúc nhận nhiệm vụ."
	var quest: Dictionary = definitions[id]
	var kit: Dictionary = quest.get("kit", {})
	var items: Dictionary = InventoryManager.project_trade({}, kit)
	if not items["ok"]:
		return items["message"]
	var attempt: int = int(_records.get(id, {}).get("attempt", 0)) + 1
	_records[id] = {
		"started": now, "attempt": attempt, "done": [], "decisions": {},
		"claimed": false, "failed": false
	}
	tracked = id
	_commit(id, items)
	if status(id) == Status.ACTIVE:
		check_inventory()
	return ""


func advance(id: String, step_id: String, now: int, option: int = -1) -> String:
	if _committing or status(id) != Status.ACTIVE:
		return "Mục tiêu này đã được xử lý."
	if remaining(id, now) == 0:
		return "Đơn đã hết hạn. Quay lại gặp Cô Hoa."
	for step: Dictionary in pending_steps(id):
		if step["id"] != step_id:
			continue
		if not is_scheduled(step, now):
			return "Hãy quay lại đúng giờ ghi trong nhật ký."
		var choices: Array = step.get("options", [])
		if not choices.is_empty() and (option < 0 or option >= choices.size()):
			return "Hãy chọn một phương án."
		if step["type"] == "game" and int(step["answer"]) != option:
			return "Chưa đúng phiếu. Đọc lại yêu cầu rồi thử lại nhé."
		var price: int = int(step.get("price", 0))
		if price > 0 and WalletManager.get_balance() - QuestManager.get_fish_sauce_reserve() < price:
			return "Chưa đủ tiền mua."
		for item: String in step.get("has", {}):
			if not InventoryManager.has_item(item, int(step["has"][item])):
				return "Cần có vật phẩm trong túi."
		var items: Dictionary = InventoryManager.project_trade(step.get("take", {}), step.get("give", {}))
		if not items["ok"]:
			return items["message"]
		var record: Dictionary = _records[id]
		record["done"].append(step_id)
		if step["type"] == "choice":
			record["decisions"][step_id] = choices[option]["id"]
		_commit(id, items, -price)
		return ""
	return "Hãy hoàn thành mục tiêu hiện tại trước."


func claim(id: String) -> String:
	if _committing or status(id) != Status.READY:
		return "Chưa có phần thưởng để nhận."
	var quest: Dictionary = definitions[id]
	var items: Dictionary = InventoryManager.project_trade(quest.get("turn_in", {}), quest.get("reward", {}))
	if not items["ok"]:
		return items["message"]
	var money: int = int(quest["money"]) + int(_decision_totals(id).get("money", 0))
	if money > WalletManager.MAX_BALANCE - WalletManager.get_balance():
		return "Ví đã đạt giới hạn. Hãy chi bớt rồi nhận thưởng."
	_records[id]["claimed"] = true
	if tracked == id:
		tracked = ""
	_commit(id, items, money)
	return ""


func buy(item_id: String, price: int) -> String:
	if price <= 0 or not item_id in ["rau_canh", "banh_bao", "tra_da"]:
		return "Món này không có ở quầy."
	if _committing or WalletManager.get_balance() - QuestManager.get_fish_sauce_reserve() < price:
		return "Chưa đủ tiền mua."
	var items: Dictionary = InventoryManager.project_trade({}, {item_id: 1})
	if not items["ok"]:
		return items["message"]
	_commit("", items, -price)
	check_inventory()
	return ""


func _commit(id: String, trade: Dictionary, money: int = 0) -> void:
	_committing = true
	if trade["changed"]:
		InventoryManager.restore_items(trade["items"], false)
	if money != 0:
		WalletManager.restore_balance(WalletManager.get_balance() + money, false)
	if trade["changed"]:
		InventoryManager.inventory_changed.emit()
	if money != 0:
		WalletManager.balance_changed.emit(WalletManager.get_balance())
	changed.emit(id)
	_committing = false


func check_inventory() -> void:
	if _committing:
		return
	for id: String in _records:
		if status(id) != Status.ACTIVE:
			continue
		for step: Dictionary in pending_steps(id):
			if step["type"] == "bring":
				advance(id, step["id"], 0)


func track(id: String) -> void:
	if tracked != id:
		tracked = id
		changed.emit("")


func remaining(id: String, now: int) -> int:
	var duration: int = int(definitions[id].get("minutes", 0))
	if duration == 0 or not _records.has(id):
		return -1
	return maxi(0, int(_records[id]["started"]) + duration - now)


func tick(now: int, rainy: bool, outdoors: bool) -> void:
	for id: String in _records:
		if status(id) == Status.ACTIVE and remaining(id, now) == 0:
			var record: Dictionary = _records[id]
			record["done"].clear()
			record["decisions"].clear()
			record["failed"] = true
			if tracked == id:
				tracked = ""
			var take: Dictionary = {}
			for item: String in definitions[id].get("kit", {}):
				var count: int = mini(InventoryManager.get_item_quantity(item), int(definitions[id]["kit"][item]))
				if count > 0:
					take[item] = count
			_commit(id, InventoryManager.project_trade(take, {}))
	if not outdoors:
		return
	var encounter_changed := false
	var minute: int = posmod(now, MINUTES_PER_DAY)
	if status("q06") == Status.NOT_STARTED:
		var next_wallet: int = int(_encounters.get("next_wallet", 0))
		if next_wallet == 0:
			_encounters["next_wallet"] = now + randi_range(8, 42)
			encounter_changed = true
		elif now >= next_wallet and minute >= 420 and minute < 1080:
			_encounters["wallet_until"] = now + WALLET_WINDOW
			_encounters["next_wallet"] = now + WALLET_WINDOW + randi_range(40, 125)
			encounter_changed = true
	if status("q09") == Status.NOT_STARTED and rainy and now >= int(_encounters.get("rain_ready", 0)):
		_encounters["rain_until"] = now + RAIN_WINDOW
		_encounters["rain_ready"] = now + RAIN_WINDOW + RAIN_COOLDOWN
		encounter_changed = true
	if encounter_changed:
		changed.emit("")


func reputation(region: String = "") -> int:
	var total: int = 0
	for id: String in _records:
		if status(id) == Status.COMPLETE and (region.is_empty() or definitions[id]["region"] == region):
			total += int(definitions[id]["rep"]) + int(_decision_totals(id)["rep"])
	return total


func affinity(npc: String) -> int:
	var total: int = 0
	for id: String in _records:
		if status(id) != Status.COMPLETE:
			continue
		total += int(definitions[id]["friends"].get(npc, 0))
		total += int(_decision_totals(id)["friends"].get(npc, 0))
	return total


func _decision_totals(id: String) -> Dictionary:
	var total: Dictionary = {"rep": 0, "money": 0, "friends": {}}
	for step: String in _records[id]["decisions"]:
		var option: Dictionary = decision(id, step)
		total["rep"] += int(option["rep"])
		total["money"] += int(option["money"])
		if option.has("friend"):
			var npc: String = option["friend"]
			total["friends"][npc] = int(total["friends"].get(npc, 0)) + 3
	return total


func capture() -> Dictionary:
	if _records.is_empty() and _encounters.is_empty() and tracked.is_empty():
		return {}
	return {"version": 1, "records": _records.duplicate(true), "encounters": _encounters.duplicate(), "tracked": tracked}


func can_restore(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	if data.is_empty():
		return true
	if data.get("version") != 1 or not data.get("records") is Dictionary or not data.get("encounters") is Dictionary:
		return false
	var saved_track: Variant = data.get("tracked")
	if not saved_track is String or (not saved_track.is_empty() and not definitions.has(saved_track)):
		return false
	for key: Variant in data["encounters"]:
		if key not in ["next_wallet", "wallet_until", "rain_until", "rain_ready"] or not CATALOG.integer(data["encounters"][key], 1, MAX_TIME):
			return false
	for id: Variant in data["records"]:
		if not definitions.has(id) or not _valid_record(definitions[id], data["records"][id]):
			return false
		for prerequisite: String in definitions[id].get("after", []):
			var required: Variant = data["records"].get(prerequisite)
			if not required is Dictionary or required.get("claimed") != true:
				return false
	return true


func _valid_record(quest: Dictionary, record: Variant) -> bool:
	if not record is Dictionary or not CATALOG.integer(record.get("started"), 0, MAX_TIME) or not CATALOG.integer(record.get("attempt"), 1, 1000000):
		return false
	if not record.get("claimed") is bool or not record.get("failed") is bool:
		return false
	var done: Variant = record.get("done")
	var decisions: Variant = record.get("decisions")
	if not done is Array or not decisions is Dictionary:
		return false
	if record["failed"]:
		return quest.has("minutes") and done.is_empty() and decisions.is_empty() and not record["claimed"]
	var expected: Array = []
	var expected_choices := 0
	var previous_complete := true
	for stage: Array in quest["stages"]:
		var stage_complete := true
		for step: Dictionary in stage:
			if step["id"] not in done:
				stage_complete = false
				continue
			if not previous_complete:
				return false
			expected.append(step["id"])
			if step["type"] == "choice":
				var option: Variant = decisions.get(step["id"])
				if not step["options"].any(func(value: Dictionary) -> bool: return value["id"] == option):
					return false
				expected_choices += 1
		previous_complete = stage_complete
	return expected.size() == done.size() and expected_choices == decisions.size() and (not record["claimed"] or previous_complete)


func restore(data: Dictionary) -> void:
	_records = data.get("records", {}).duplicate(true)
	_encounters = data.get("encounters", {}).duplicate()
	for id: String in _records:
		_records[id]["started"] = int(_records[id]["started"])
		_records[id]["attempt"] = int(_records[id]["attempt"])
	for event: String in _encounters:
		_encounters[event] = int(_encounters[event])
	tracked = data.get("tracked", "")


static func is_scheduled(data: Dictionary, now: int) -> bool:
	if data.has("weekday") and posmod(day_at(now) - 1, 7) + 1 != int(data["weekday"]):
		return false
	var hours: Array = data.get("hours", [])
	if hours.is_empty():
		return true
	var minute: int = posmod(now, MINUTES_PER_DAY)
	if hours[0] < hours[1]:
		return minute >= hours[0] and minute < hours[1]
	return minute >= hours[0] or minute < hours[1]


@warning_ignore("integer_division")
static func day_at(now: int) -> int:
	return now / MINUTES_PER_DAY + 1
