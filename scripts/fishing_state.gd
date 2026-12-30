extends RefCounted
## Quantities in the creel are separate from lifetime notebook totals.
const SPECIES := ["ca_ro", "ca_loc", "ca_chep"]
const LIMIT := 10
const DAILY := 5
const GIFTS := {2: "3 cá bất kỳ", 3: "2 cá lóc", 4: "1 cá chép"}
var basket := [0, 0, 0]
var caught := [0, 0, 0]
var shown := false
var gift := 0
var sold_day := 0
var sold := 0


func size() -> int:
	return basket[0] + basket[1] + basket[2]


func record(index: int) -> bool:
	if index not in range(3) or size() >= LIMIT:
		return false
	basket[index] += 1
	caught[index] += 1
	return true


func remaining(day: int) -> int:
	return DAILY - sold if sold_day == day else DAILY


func sell(index: int, day: int) -> bool:
	if not shown or remaining(day) <= 0 or index not in range(3) or basket[index] <= 0:
		return false
	basket[index] -= 1
	sold = DAILY - remaining(day) + 1
	sold_day = day
	return true


func can_give(points: int) -> bool:
	if not shown or gift != 0:
		return false
	return (points == 2 and size() >= 3) or (points == 3 and basket[1] >= 2) or (points == 4 and basket[2] >= 1)


func give(points: int) -> bool:
	if not can_give(points):
		return false
	if points == 2:
		# Use the least valuable fish first.
		var left := 3
		for i in 3:
			var amount := mini(left, basket[i])
			basket[i] -= amount
			left -= amount
	else:
		basket[points - 2] -= 5 - points
	gift = points
	return true


func capture() -> Dictionary:
	return {"basket": basket.duplicate(), "caught": caught.duplicate(), "shown": shown,
		"gift": gift, "sold": sold, "sold_day": sold_day}


static func _count(value: Variant, maximum: int) -> bool:
	return typeof(value) in [TYPE_INT, TYPE_FLOAT] and value >= 0 and value <= maximum and int(value) == value


static func valid(data: Variant, day: int) -> bool:
	if not data is Dictionary or not data.get("shown") is bool or not _count(data.get("gift"), 4) or data.gift == 1:
		return false
	if not _count(data.get("sold_day"), day) or not _count(data.get("sold"), DAILY) or (data.sold == 0) != (data.sold_day == 0):
		return false
	for key: String in ["basket", "caught"]:
		if not data.get(key) is Array or data[key].size() != 3:
			return false
	var total := 0
	var kept := 0
	for i in 3:
		if not _count(data.caught[i], 9007199254740991) or not _count(data.basket[i], LIMIT) or data.caught[i] < data.basket[i]:
			return false
		total += int(data.caught[i])
		kept += int(data.basket[i])
	if kept > LIMIT or (data.shown and total == 0):
		return false
	if not data.shown:
		return data.gift == 0 and data.sold == 0 and total == kept
	if data.gift >= 3:
		var i := int(data.gift) - 2
		if data.caught[i] - data.basket[i] < 5 - data.gift:
			return false
	return total - kept >= data.sold + (5 - data.gift if data.gift > 0 else 0)


func restore(data: Dictionary) -> void:
	for i in 3:
		basket[i] = int(data.basket[i])
		caught[i] = int(data.caught[i])
	shown = data.shown
	gift = int(data.gift)
	sold_day = int(data.sold_day)
	sold = int(data.sold)
