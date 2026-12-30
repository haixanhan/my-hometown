extends RefCounted

const CUSTOMER = preload("res://scripts/pho_customer.gd")
const EVENTS := ["hot","cat","photo","long","rain","nap","share"]
const LINES := ["Cho chú thêm ly trà đá!", "Miếng này của ai đây?", "Khoan ăn! Chụp cái đã!",
	"Sợi này dài tới chợ rồi!", "Mưa rồi, ngồi sát vào!", "Bác ơi, phở nguội kìa!", "Miếng cuối, bạn ăn đi!"]
var joke := ""
var scan := 0.0
var current := -1
var elapsed := 0.0
var delay := 12.0
var actors: Array[CUSTOMER] = []


func stop() -> void:
	for diner in actors:
		diner.special = ""
	actors.clear()
	joke = ""
	current = -1
	elapsed = 0


func begin(index: int, guests: Array[CUSTOMER], state: RefCounted, day: int) -> bool:
	if current >= 0 or joke!="" or (state.scene_day == day and state.scenes & (1 << index)):
		return false
	var pair: bool = EVENTS[index] in ["share","photo","rain"]
	for diner in guests:
		if diner.phase != "eat" or diner.portion > 0.9:
			continue
		if EVENTS[index] == "nap" and diner.look != 1:
			continue
		if EVENTS[index] == "hot" and diner.look not in [0,4,6]:
			continue
		if pair:
			for friend in guests:
				if friend.phase == "eat" and abs(friend.seat-diner.seat) == 1 and friend.seat/3 == diner.seat/3:
					actors.append(friend)
					break
			if actors.is_empty():
				continue
		current = index
		actors.push_front(diner)
		if day != state.scene_day:
			state.scenes = 0
			state.scene_day = day
		state.scenes |= 1 << index
		for guest in actors:
			guest.special = EVENTS[index] if guest == diner or EVENTS[index] in ["rain","share"] else "wait"
		return true
	return false


func try_joke(room: Node) -> bool:
	var humor: Node = room.life.humor
	if room.serving>=0 or humor.visit_used or humor.cooldown>0 or not AudioManager.chatter:
		return false
	for diner in room.guests:
		var partner: CUSTOMER = null
		var code := ""
		if diner.phase=="eat" and diner.portion>.80:
			for other in room.guests:
				if other.phase=="eat" and other.portion>.75 and diner.seat/3==other.seat/3 and abs(diner.seat-other.seat)==1:
					partner = other
					code = "H15"
					break
		elif diner.phase=="order":
			for other in room.guests:
				if other.phase=="eat" and other.age<9 and diner.seat/3!=other.seat/3:
					partner = other
					code = "H16"
					break
			if code=="":
				# Leave some first orders unclaimed for the two-table punchline.
				if room.guests.size()>2 and diner.look%3==0 and humor.ready_for("H16"):
					continue
				code = "H13" if humor.rng.randf()<.5 else "H17"
				if not humor.ready_for(code):
					code = "H17" if code=="H13" else "H13"
		if code=="" or not humor.in_view(room.global_position+diner.at):
			continue
		var at: Vector2 = Vector2.ZERO if code=="H15" else (partner.at if code=="H16" else diner.at)
		if not humor.say(code,room,at):
			continue
		joke = code
		elapsed = 0
		actors.append(diner)
		diner.special = code
		if partner!=null:
			actors.append(partner)
			partner.special = "H15" if code=="H15" else "last_bowl"
		return true
	return false


func tick(delta: float, room: Node) -> void:
	if joke!="":
		elapsed += delta
		if joke=="H16" and elapsed>=1.75 and actors[0].phase=="order":
			actors[0].change("eat")
			room.sound.play("bowl",actors[0].at)
		if elapsed>=5.6:
			stop()
		return
	if current >= 0:
		elapsed += delta
		if elapsed >= 5.6:
			stop()
		return
	if room.life.humor.active!="" or room.life.humor.road.mode!="" or room.life.humor.guests.code!="":
		return
	scan -= delta
	if scan<=0:
		scan = .35
		if try_joke(room):
			return
	delay -= delta
	if delay > 0:
		return
	var start: int = room.rng.randi_range(0,EVENTS.size()-1)
	if room.raining:
		start = 4
	delay = 6
	for i in EVENTS.size():
		var index := (start+i)%EVENTS.size()
		if index == 4 and not room.raining:
			continue
		if index == 1 and not room.cat_available():
			continue
		if begin(index,room.guests,room.life.state.pho,room.life._clock.get_day()):
			delay = room.rng.randf_range(28,53)
			return
