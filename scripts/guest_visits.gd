extends Node2D
## One visiting act at a time. No interaction area, quest registration or map pin.
const SHEET := preload("res://assets/characters/guest_visits.png")
const ROW := {"T01":0,"T04":1,"T05":2,"T09":3,"T10":4,"T11":5}
const LINES := {
	"pho":["Phở bò ở đây có một vị bò rất là bò.", "Bát phở nóng đến mức phải ăn lúc còn nóng."],
	"bread":["Bánh mì giòn từ bên ngoài vào đến tận bên trong."],
	"market":["Một quán ăn rất bình dân giữa lòng người dân.", "Đây là một buổi sáng rất đặc trưng của buổi sáng."],
	"bench":["Chiếc ghế này mang lại cho tôi một cảm giác ngồi rất rõ rệt."],
	"wok":["Món này ở nhà làm cũng được, nhưng đừng làm.", "Bí quyết nằm ở nguyên liệu bí mật.", "Nêm nếm vừa ăn theo khẩu vị của tôi.", "Một chút hành thôi, khoảng nửa cân."],
	"score":["Tôi chấm bánh mì này 9 điểm, trừ 1 vì hết."],
	"tea":["Trà đá ba nghìn, hơi thiếu vị trà sữa."],
	"busy":["Quán này hơi đông, chắc tại nhiều khách."],
	"rain":["Không gian mở, đặc biệt là lúc trời mưa."],
	"system":["Hệ thống yêu cầu ta mua hai nghìn rau thơm!", "Nhiệm vụ hôm nay: ra chợ mua nước mắm!", "Không ngờ ta lại xuyên không về đúng giờ cơm!"],
	"classic":["Cổ điển, tôn trọng."],
	"turn":["Hải ơi, quay xe!"]
}
# World pixels. The park bench is chosen by the save's orchard seed.
const SITES := [
	["T01","pho",Vector2(1430,600)], ["T01","bread",Vector2(174,205)],
	["T01","market",Vector2(1860,179)], ["T01","bench",Vector2.ZERO],
	["T04","wok",Vector2(1760,174)], ["T04","wok",Vector2(2620,165)],
	["T05","score",Vector2(50,208)], ["T05","tea",Vector2(840,305)],
	["T05","busy",Vector2(1320,598)], ["T05","rain",Vector2(1370,600)],
	["T09","system",Vector2(686,303)], ["T09","system",Vector2(1970,175)],
	["T10","classic",Vector2(-560,1488)], ["T11","turn",Vector2(850,655)]
]
const TURN := [Vector2(386,655),Vector2(833,655),Vector2(850,655),
	Vector2(862,659),Vector2(866,671),Vector2(862,683),Vector2(850,687),Vector2(386,687)]
var humor: Node
var life: Node
var street: Node
var code := ""
var topic := ""
var anchor := Vector2.ZERO
var bike: RefCounted
var age := 0.0
var duration := 0.0
var next_scan := 12.0
var spoken := false
var motion := Vector2.ZERO
var day := 0
var rng := RandomNumberGenerator.new()


func setup(manager: Node) -> void:
	humor = manager
	life = manager.life
	street = manager.street
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hide()


func available(id: String) -> bool:
	var today: int = life._clock.get_day()
	var count := 0
	for key in ROW:
		if life.state.humor.get(key,0)==today:
			count += 1
	return count<3 and life.state.humor.get(id,0)!=today


func site_position(site: Array) -> Vector2:
	if site[1]=="bench":
		return life.orchard.benches.cong_vien+Vector2(36,10)
	return site[2]


func _scan() -> void:
	if not AudioManager.chatter or life._clock.get_minutes() not in range(360,1260):
		return
	var options: Array[Array] = []
	var wet: bool = street._weather.rain_intensity()>.25
	for site: Array in SITES:
		if not available(site[0]) or not humor.ready_for(site[0]):
			continue
		if site[1]=="rain" and not wet:
			continue
		if site[1]=="busy" and humor.room.guests.size()<4:
			continue
		if site[0] in ["T10","T11"] and wet:
			continue
		var at := site_position(site)
		if at.distance_to(life._player.global_position)>213 or not humor.in_view(at):
			continue
		if site[0]=="T01" and rng.randf()>.38:
			continue
		options.append(site)
	while not options.is_empty():
		if begin(options.pop_at(rng.randi_range(0,options.size()-1))):
			break


func begin(site: Array) -> bool:
	if code!="" or not available(site[0]) or not humor.ready_for(site[0]):
		return false
	var at := site_position(site)
	if site[0]=="T11":
		if not street._entry_is_clear(TURN[0],&"scooter"):
			return false
		for i in range(1,TURN.size()):
			if not humor.road.clear_segment(TURN[i-1],TURN[i]):
				return false
		var route: Array[Vector2] = []
		route.assign(TURN)
		bike = street._spawn(&"vehicle",route,6,57.0,&"scooter")
		bike.id = "guest_turn"
	else:
		var found := false
		for offset in [Vector2.ZERO,Vector2(24,0),Vector2(-24,0),Vector2(0,20),Vector2(0,-20),Vector2(42,12),Vector2(-42,12)]:
			var pos: Vector2 = at+offset
			if pos.distance_to(life._player.global_position)<38 or not humor.in_view(pos):
				continue
			if not life._area.courier_clear(pos) or life._area.courier_road(pos):
				continue
			var blocked := false
			for npc: Node2D in get_tree().get_nodes_in_group("area_npc"):
				if npc.is_visible_in_tree() and npc.global_position.distance_to(pos)<32:
					blocked = true
			if blocked:
				continue
			at = pos
			found = true
			break
		if not found:
			return false
		if site[0] in ["T09","T10"]:
			for direction in [Vector2.RIGHT,Vector2.LEFT]:
				for length in [100,64,32]:
					if humor.road.clear_segment(at,at+direction*length):
						motion = direction*length
						break
				if motion!=Vector2.ZERO:
					break
			if motion==Vector2.ZERO:
				return false
	code = site[0]
	topic = site[1]
	anchor = at
	global_position = anchor
	day = life._clock.get_day()
	age = 0
	spoken = false
	duration = rng.randf_range(16,26)
	z_index = 1
	show()
	return true


func finish() -> void:
	if code!="" and humor.active==code:
		humor.dismiss()
	if bike!=null and street._actors.has(bike):
		street._release_sprite(bike)
		street._actors.erase(bike)
	bike = null
	code = ""
	topic = ""
	motion = Vector2.ZERO
	hide()
	next_scan = 24


func _process(delta: float) -> void:
	if code=="":
		if humor.idle() and humor.cooldown<=0:
			next_scan -= delta
			if next_scan<=0:
				next_scan = rng.randf_range(12,20)
				_scan()
		return
	if not is_visible_in_tree() or life._clock.get_day()!=day or not street._terrain.is_position_active(anchor) or anchor.distance_to(life._player.global_position)>415:
		finish()
		return
	if not humor.idle() or not AudioManager.chatter:
		finish()
		return
	age += delta
	var cue := age>=1.2
	if bike!=null:
		if not street._actors.has(bike) or age>45:
			finish()
			return
		global_position = bike.position
		# Ease off before the stop, turn slowly, then regain cruising speed.
		if bike.target==1:
			bike.speed = lerpf(22,57,smoothstep(0,55,833-bike.position.x))
		elif bike.target<7:
			bike.speed = 33
		else:
			bike.speed = minf(57,bike.speed+delta*35)
		cue = bike.target==2
		if cue and not spoken:
			bike.wait = 1.25
		if bike.target>2 and not spoken:
			finish()
			return
	else:
		if age>=duration:
			finish()
			return
		var fade := minf(age,duration-age)
		modulate.a = smoothstep(0,.55,fade)
		if code=="T09":
			global_position = anchor+motion*smoothstep(duration-1.8,duration-.3,age)
		elif code=="T10":
			global_position = anchor+motion*(1-smoothstep(0,2,age))
			cue = age>=2.3
	if cue and not spoken:
		var choices: Array = LINES[topic]
		if topic=="market" and life._clock.get_minutes()>=720:
			choices = [choices[0]]
		spoken = humor.say(code,self,Vector2.ZERO,choices[rng.randi_range(0,choices.size()-1)])
		if not spoken:
			finish()
			return
	queue_redraw()


func _draw() -> void:
	if code=="" or bike!=null:
		return
	var row: int = ROW[code]
	var frame := int(age*5)%8
	var flip := false
	if code=="T09" and age>duration-1.8:
		row = 6
		frame = int(age*13)%6
		flip = motion.x<0
	elif code=="T10" and age<2:
		row = 5
		frame = int(age*9)%6
		flip = motion.x>0
	draw_set_transform(Vector2.ZERO,0,Vector2(-1 if flip else 1,1))
	draw_texture_rect_region(SHEET,Rect2(-32,-49,64,56),Rect2(64*frame,56*row,64,56))
	draw_set_transform(Vector2.ZERO)
	if code!="T01" or topic=="bench":
		return
	draw_rect(Rect2(-15,0,28,4),Color("794937"))
	draw_rect(Rect2(-15,-2,28,3),Color("e0a357"))
	if topic=="bread":
		draw_rect(Rect2(-8,-6,15,5),Color("b2652e"))
		draw_rect(Rect2(-7,-7,13,4),Color("ffcc6c"))
	else:
		draw_circle(Vector2(0,-4),6,Color("fff0cc"))
		draw_rect(Rect2(-6,-7,13,4),Color("ad5932"))
		for i in 3:
			var t := fmod(age+i*.43,1.3)
			draw_line(Vector2(i*4-4,-8-t*5),Vector2(i*4-2,-11-t*5),Color(1,1,.9,.65*(1-t/1.3)*maxf(0,1-age/9)))
