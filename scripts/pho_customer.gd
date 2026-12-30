extends RefCounted

# Positions are local to the counter. Table C is reserved for the player.
const TABLES := [Vector2(-64,56), Vector2(64,56), Vector2(-64,120), Vector2(64,120)]
const SEATS := [0,3,9,2,5,11,1,4,10]
const HABITS := ["phone","paper","watch","talk","tea","lime","chili","photo"]
const BITES := ["mix","lift","blow","slurp","rest","meat","talk","tea","quay","rest"]
const DURATIONS := [56.0,93.0,54.0,70.0,65.0,78.0,87.0,90.0]
var seat: int
var look: int
var at: Vector2
var chair: Vector2
var phase := "arrive"
var age := 0.0
var duration := 0.0
var offset := 0.0
var facing := 1
var path: Array[Vector2] = []
var motion := ""
var progress := 0.0
var portion := 0.0
var sound := ""
var special := ""


func arrive(index: int, identity: int, start: float, random: RandomNumberGenerator) -> void:
	phase = "arrive"
	age = 0
	motion = ""
	progress = 0
	portion = 0
	sound = ""
	special = ""
	path.clear()
	seat = index
	look = identity
	chair = TABLES[seat / 3] + Vector2((seat % 3 - 1)*22,0)
	offset = random.randf_range(0,8)
	duration = DURATIONS[look] + random.randf_range(-4,4)
	if start > 0:
		at = chair
		phase = "eat"
		age = start * duration
		animate()
	else:
		at = Vector2(-207,181)
		var lane := -12 if chair.x < 0 else 12
		path.assign([Vector2(lane,181), Vector2(lane,chair.y-25), chair+Vector2(0,-25), chair])


func change(next: String) -> void:
	age = 0
	phase = next
	if next == "sit" or next == "rise":
		sound = "chair"
	if next == "pay":
		path.assign([chair+Vector2(0,-26),Vector2(10,chair.y-26),Vector2(10,19)])
	if next == "leave":
		path.assign([Vector2(-12,22),Vector2(-12,181),Vector2(-207,181)])


func walk(delta: float) -> bool:
	if path.is_empty():
		return true
	var diff: Vector2 = path.front() - at
	facing = (3 if diff.x > 0 else 2) if absf(diff.x) > absf(diff.y) else (0 if diff.y > 0 else 1)
	at = at.move_toward(path.front(),delta*73)
	if at == path.front():
		path.pop_front()
	return path.is_empty()


func advance(delta: float) -> void:
	sound = ""
	if special != "":
		return
	age += delta
	match phase:
		"arrive":
			if walk(delta):
				change("sit")
		"sit":
			if age >= 0.68:
				change("order")
		"order":
			motion = "wave" if age < 1.5 else HABITS[look]
			progress = fmod(age,1.5)/1.5
		"eat":
			animate()
			if age >= duration:
				change("rise")
		"rise":
			if age >= 0.68:
				change("pay")
		"pay":
			if walk(delta):
				change("money")
		"money":
			if age > 1.65:
				change("leave")
		"leave":
			if walk(delta):
				change("gone")


func animate() -> void:
	portion = age/duration
	var previous := motion
	if age < 6:
		motion = ["take",HABITS[look],"lime"][int(age/2)]
		progress = fmod(age,2)/2
	elif duration-age < 6:
		motion = "soup" if duration-age > 3 else "wipe"
		progress = 1.0-fmod(duration-age,3)/3
	else:
		var beat := (age-6)/(1.25+0.07*look)
		var step := int(beat) % BITES.size()
		motion = HABITS[look] if step == 9 else BITES[step]
		progress = fmod(beat,1)
	if previous != motion and motion in ["mix","tea","take"]:
		sound = "ice" if motion == "tea" else "bowl"
