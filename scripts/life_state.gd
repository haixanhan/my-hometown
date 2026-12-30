extends RefCounted

const MAX_ENERGY := 100
const DAILY_REST := 20
const REST_PER_SECOND := 2
const FISHING = preload("res://scripts/fishing_state.gd")
const PHO = preload("res://scripts/pho_state.gd")
var pho := PHO.new()
# Day stamps, independent of the seven legacy dining events.
var humor: Dictionary = {}
var incidents: Dictionary = {}
var dog_chases: Dictionary = {}
var luck: Dictionary = {}
var fishing := FISHING.new()
const MAX_DAY := 1_000_000_000
const REPUTATION_LIMIT := 1_000_000
const GIFT_ITEM := "tra_da"
const DISCOVERY_LIMIT := 256
const NEIGHBORS := {
	"NPC_CoLan": "Cô Lan", "NPC_KhachHang": "Khách hàng", "NPC_BacTu": "Bác Tư",
	"NPC_CoHoa": "Cô Hoa", "NPC_BaSau": "Bà Sáu", "NPC_CoMai": "Cô Mai",
	"NPC_ChuBay": "Chú Bảy", "NPC_CoHanh": "Cô Hạnh",
}
const JOBS := {
	"delivery": {
		"title": "Giao bưu phẩm", "energy": 25, "wage": 18000,
		"reputation": 2, "required": 0, "stops": ["market_drop"],
	},
	"cleanup": {
		"title": "Dọn công viên", "energy": 35, "wage": 26000,
		"reputation": 3, "required": 5, "stops": ["park_pickup", "park_drop"],
	},
}
const EVENTS := {
	"market_day": {"title": "Chợ phiên", "day": 2, "start": 480, "end": 690},
}

var energy: int = MAX_ENERGY
var reputation_bonus: int = 0
var sprint_remainder: float = 0.0
var storage: Dictionary = {}
var relationships: Dictionary = {}
var finished_jobs: Dictionary = {}
var active_job: String = ""
var job_step: int = 0
var last_lantern_day: int = 0
var last_outdoor_rest_day: int = 0
var outdoor_rest_used: int = 0
var site_seed: int = randi_range(1, 2147483647)
var harvest_day: int = 0
var picked: Dictionary = {}
var fines: int = 0
var delivery_day: int = 0
var order: Dictionary = {}
var discovered_places: Dictionary = {}
var memory_book: Dictionary = {}
var learned: Dictionary = {}
const LESSONS := {"move":5,"sprint":1,"interact":3,"journal":1,"collection":1,"life":1,"map":1,"bag":1,"item":1}


var skip_record := 0
const REST_BOOK = preload("res://scripts/rest_book.gd")
var rest_book := REST_BOOK.new()


func capture(day: int) -> Dictionary:
	var result: Dictionary = {
		"day": day, "energy": energy, "reputation_bonus": reputation_bonus,
		"sprint_remainder": sprint_remainder,
		"house_upgraded": true, # Older v3 readers require this flag.
		"storage": storage.duplicate(), "relationships": relationships.duplicate(true),
		"finished_jobs": finished_jobs.duplicate(), "active_job": active_job,
		"job_step": job_step, "last_lantern_day": last_lantern_day,
		"site_seed": site_seed, "harvest_day": harvest_day, "picked": picked.duplicate(),
		"fines": fines, "delivery_day": delivery_day, "order": order.duplicate(),
	}
	if not luck.is_empty():
		result["luck"] = luck.duplicate(true)
	if not dog_chases.is_empty():
		result["dog_chases"] = dog_chases.duplicate()
	if not incidents.is_empty():
		result["incidents"] = incidents.duplicate(true)
	if not humor.is_empty():
		result["humor"] = humor.duplicate()
	var moments := rest_book.capture()
	if not moments.is_empty():
		result["rest_book"] = moments
	if skip_record>0:
		result["skip_record"] = skip_record
	if not discovered_places.is_empty():
		var ids: Array = discovered_places.keys()
		ids.sort()
		result["discovered_places"] = ids
	if last_outdoor_rest_day > 0:
		result["last_outdoor_rest_day"] = last_outdoor_rest_day
		result["outdoor_rest_used"] = outdoor_rest_used
	if fishing.caught != [0, 0, 0]:
		result["fishing"] = fishing.capture()
	if pho.bowls > 0 or not pho.flags.is_empty() or pho.scenes != 0:
		result["pho"] = pho.capture()
	if not learned.is_empty():
		result["learned"] = learned.duplicate()
	if not memory_book.is_empty():
		result["memory_book"] = memory_book.duplicate(true)
	return result


func restore(data: Dictionary) -> void:
	learned.clear()
	if data.get("learned") is Dictionary:
		for key: String in LESSONS:
			var n: Variant = data.learned.get(key)
			if _whole(n,1,LESSONS[key]):
				learned[key] = int(n)
	humor = data.get("humor", {}).duplicate()
	incidents = data.get("incidents", {}).duplicate(true)
	dog_chases = data.get("dog_chases", {}).duplicate()
	luck = data.get("luck", {}).duplicate(true)
	rest_book.restore(data.get("rest_book", {}))
	skip_record = int(data.get("skip_record",0)) if _whole(data.get("skip_record",0),0,8) else 0
	memory_book = data.memory_book.duplicate(true) if data.get("memory_book") is Dictionary else {}
	fishing = FISHING.new()
	pho = PHO.new()
	if data.has("pho"):
		pho.restore(data.pho)
	if data.has("fishing"):
		fishing.restore(data.fishing)
	energy = int(data["energy"])
	reputation_bonus = int(data["reputation_bonus"])
	sprint_remainder = float(data["sprint_remainder"])
	# Legacy cabinet contents are imported by InventoryManager.
	storage.clear()
	site_seed = int(data.get("site_seed", site_seed))
	harvest_day = int(data.get("harvest_day", 0))
	picked.clear()
	for key: String in data.get("picked", {}):
		picked[key] = int(data.picked[key])
	fines = int(data.get("fines", 0))
	delivery_day = int(data.get("delivery_day", 0))
	order = data.get("order", {}).duplicate()
	relationships = data["relationships"].duplicate(true)
	finished_jobs = data["finished_jobs"].duplicate()
	active_job = data["active_job"]
	job_step = int(data["job_step"])
	last_lantern_day = int(data["last_lantern_day"])
	last_outdoor_rest_day = int(data.get("last_outdoor_rest_day", 0))
	# Older v3 saves spent the entire allowance on the first point.
	outdoor_rest_used = int(data.get("outdoor_rest_used", DAILY_REST if last_outdoor_rest_day > 0 else 0))
	discovered_places.clear()
	for id: String in data.get("discovered_places", []):
		discovered_places[id] = true


func rest_left(day: int) -> int:
	return DAILY_REST - outdoor_rest_used if last_outdoor_rest_day == day else DAILY_REST


func recover_at_bench(day: int, amount: int) -> int:
	var gain := clampi(amount, 0, mini(MAX_ENERGY - energy, rest_left(day)))
	if gain > 0:
		outdoor_rest_used = DAILY_REST - rest_left(day) + gain
		last_outdoor_rest_day = day
		energy += gain
	return gain


func affinity(id: String) -> int:
	return int(relationships.get(id, {}).get("points", 0))


func next_job_stop() -> String:
	if active_job.is_empty():
		return ""
	return JOBS[active_job]["stops"][job_step]


func add_reputation(points: int) -> void:
	reputation_bonus = mini(REPUTATION_LIMIT, reputation_bonus + points)


static func event_is_open(id: String, day: int, minute: int) -> bool:
	var event: Dictionary = EVENTS[id]
	return is_event_day(id, day) and minute >= event["start"] and minute < event["end"]


static func is_event_day(id: String, day: int) -> bool:
	return posmod(day - 1, 7) + 1 == EVENTS[id]["day"]


static func valid_save(data: Variant) -> bool:
	if (
		not data is Dictionary
		or not _whole(data.get("day"), 1, MAX_DAY)
		or not _whole(data.get("energy"), 0, MAX_ENERGY)
		or not _whole(data.get("reputation_bonus"), 0, REPUTATION_LIMIT)
		or not _number(data.get("sprint_remainder"), 0.0, 1.0)
		or float(data["sprint_remainder"]) == 1.0
		or not data.get("house_upgraded", true) is bool
	):
		return false
	var day: int = int(data["day"])
	if data.has("luck") and not preload("res://scripts/luck_rules.gd").valid(data.luck, day):
		return false
	if data.has("incidents") and not preload("res://scripts/incident_rules.gd").valid(data.incidents, day):
		return false
	if data.has("dog_chases") and not preload("res://scripts/dog_chase_rules.gd").valid(data.dog_chases,day):
		return false
	var jokes: Variant = data.get("humor", {})
	if not jokes is Dictionary:
		return false
	for key: Variant in jokes:
		if key not in ["sauce","purchase","H11","H13","H14","H15","H16","H17","H18","H20","H23",
				"T01","T04","T05","T09","T10","T11"] or not _whole(jokes[key],1,day):
			return false
	if not REST_BOOK.valid(data.get("rest_book", {}), day):
		return false
	if data.has("pho") and not PHO.valid(data.pho, day):
		return false
	if data.has("fishing") and not FISHING.valid(data.fishing, day):
		return false
	if not _whole(data.get("site_seed", 1), 1, 2147483647) or not _whole(data.get("fines", 0), 0, 9007199254740991):
		return false
	if not _whole(data.get("delivery_day", 0), 0, day) or not _whole(data.get("harvest_day", 0), 0, day):
		return false
	var fruit: Variant = data.get("picked", {})
	if not fruit is Dictionary or fruit.size() > 512:
		return false
	for key: Variant in fruit:
		if not key is String or not key.begins_with("tree_") or not _whole(fruit[key], 1, 3):
			return false
	var parcel: Variant = data.get("order", {})
	if not parcel is Dictionary:
		return false
	if not parcel.is_empty() and (
		int(data.get("delivery_day", 0)) == 0 or not PHO.valid_order(parcel)
		or not _number(parcel.get("remaining"), 0, 30)
	):
		return false
	if not _whole(data.get("last_lantern_day"), 0, day):
		return false
	if not _whole(data.get("last_outdoor_rest_day", 0), 0, day):
		return false
	if data.has("outdoor_rest_used") and (
		int(data.get("last_outdoor_rest_day", 0)) == 0
		or not _whole(data.outdoor_rest_used, 1, DAILY_REST)
	):
		return false
	var places: Variant = data.get("discovered_places", [])
	if not places is Array or places.size() > DISCOVERY_LIMIT:
		return false
	var found: Dictionary = {}
	for id: Variant in places:
		if not id is String or not id.is_valid_identifier() or id.length() > 64 or found.has(id):
			return false
		found[id] = true
	var job: Variant = data.get("active_job")
	if not job is String or (not job.is_empty() and not JOBS.has(job)):
		return false
	var last_step: int = 0 if job.is_empty() else JOBS[job]["stops"].size() - 1
	if not _whole(data.get("job_step"), 0, last_step):
		return false
	var jobs: Variant = data.get("finished_jobs")
	var gifts: Variant = data.get("relationships")
	var saved_storage: Variant = data.get("storage")
	if not jobs is Dictionary or not gifts is Dictionary or not saved_storage is Dictionary:
		return false
	for id: Variant in jobs:
		if not JOBS.has(id) or not _whole(jobs[id], 1, day):
			return false
	if int(jobs.get(job, 0)) == day:
		return false
	for id: Variant in gifts:
		var gift: Variant = gifts[id]
		if (
			not NEIGHBORS.has(id) or not gift is Dictionary
			or not _whole(gift.get("day"), 1, day) or not _whole(gift.get("points"), 1, 100)
		):
			return false
	for id: Variant in saved_storage:
		if not id is String or id.is_empty() or not _whole(saved_storage[id], 1, 9007199254740991.0):
			return false
	return true


static func _number(value: Variant, minimum: float, maximum: float) -> bool:
	return (value is float or value is int) and is_finite(float(value)) and float(value) >= minimum and float(value) <= maximum


static func _whole(value: Variant, minimum: float, maximum: float) -> bool:
	return _number(value, minimum, maximum) and float(value) == floorf(float(value))
