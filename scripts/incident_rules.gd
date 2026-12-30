extends RefCounted

# Positive costs are losses. Negative costs are energy gifts.
const COSTS := {
	"R01":[8], "R02":[5], "R03":[8], "R05":[4], "R07":[10],
	"R09":[2000,3000,4000,5000], "R11":[3000], "R12":[3000],
	"R19":[-15,-5,5], "R25":[-5,3]
}
const CASH := ["R09","R11","R12"]
const DELAY := 180.0


static func fits(entries: Dictionary) -> bool:
	var losses := 0
	var money := 0
	var energy := 0
	for id: String in entries:
		var cost: Variant = entries[id]
		if not COSTS.has(id) or not (cost is int or cost is float) or int(cost) != cost or int(cost) not in COSTS[id]:
			return false
		if cost > 0:
			losses += 1
			if id in CASH:
				money += int(cost)
			else:
				energy += int(cost)
	return losses <= 2 and money <= 8000 and energy <= 15


static func allowed(book: Dictionary, day: int, id: String, cost: int, energy: int, available: int) -> bool:
	if day < 2 or book.get("cooldown",0) > 0 or book.has("bill"):
		return false
	if cost > 0 and (available < 15000 if id in CASH else energy < 20):
		return false
	var entries: Dictionary = book.entries.duplicate() if book.get("day",0) == day else {}
	if entries.has(id):
		return false
	entries[id] = cost
	return fits(entries)


static func between(v: Variant, low: float, high: float) -> bool:
	return (v is float or v is int) and v >= low and v <= high


static func valid(data: Variant, day: int) -> bool:
	if not data is Dictionary or not between(data.get("day"),2,day) or int(data.day) != data.day:
		return false
	if not between(data.get("cooldown"),0,DELAY) or not data.get("entries") is Dictionary or not fits(data.entries):
		return false
	if not data.has("bill"):
		return true
	var b: Variant = data.bill
	return (b is Dictionary and data.entries.has("R09") and between(b.get("left"),0,12)
		and b.left > 0 and between(b.get("x"),-1088,3072) and between(b.get("y"),-896,1856))
