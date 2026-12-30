extends Node2D
## A single caption for an ambient gesture. Never opens or captures dialogue.
const LINES := {
	"H11":"Thế có người yêu chưa cháu?",
	"H13":"Bác bỏ giùm cháu cả họ nhà hành nhé!",
	"H14":"Vẫn như cũ hả cháu?",
	"H15":"Hai bác giành nhau từ lúc phở còn nóng đấy!",
	"H16":"Ủa, bát cuối của mình có anh em sinh đôi à?",
	"H17":"Cháu ăn kiêng, lấy đúng hai cái quẩy thôi!",
	"H18":"Em tới rồi, mỗi tội nhầm bên đường!",
	"H20":"Ngày nào cũng tiễn chú một đoạn thế à?",
	"H23":"Ủa, quay lại đón ai nữa vậy?"
}
const DINERS := ["H13","H15","H16","H17"]
const WORK = preload("res://scripts/daily_routines.gd").Activity.WORK
var life: Node
var room: Node
var street: Node
var road := preload("res://scripts/road_humor.gd").new()
var guests := preload("res://scripts/guest_visits.gd").new()
var active := ""
var caption := ""
var remaining := 0.0
var cooldown := 0.0
var visit_used := false
var rng := RandomNumberGenerator.new()
var _speaker: Node2D
var _offset := Vector2.ZERO
var _check_in := 0.0
var _rows: Array[String] = []
var _size := 10
var _width := 0
var _box: Rect2
var _tip: Vector2


func setup(owner_life: Node) -> void:
	life = owner_life
	room = life.pho.room
	street = life._area._street_life
	z_index = 20
	life._outdoors.add_child(road)
	road.setup(self)
	life._outdoors.add_child(guests)
	guests.setup(self)


func idle() -> bool:
	return is_visible_in_tree() and not life._area.is_changing_location() and not life._clock._is_time_paused() and not life._interaction.is_gameplay_input_locked()


func ready_for(id: String) -> bool:
	if active!="" or not idle() or street._crowd.chatter.visible:
		return false
	if guests.code!="" and guests.code!=id:
		return false
	if room.scenes.current>=0 or room.scenes.joke!="" or (road.mode!="" and road.mode!=id):
		return false
	var stamps: Dictionary = life.state.humor
	var day: int = life._clock.get_day()
	if id in ["H11","H14"]:
		return AudioManager.chatter and not stamps.has(id)
	if cooldown>0 or stamps.get(id,0)==day:
		return false
	if id in DINERS:
		if visit_used or not AudioManager.chatter:
			return false
		var count := 0
		for code in DINERS:
			count += int(stamps.get(code,0)==day)
		return count<2
	return AudioManager.chatter or id in ["H20","H23"]


func in_view(point: Vector2) -> bool:
	var at: Vector2 = get_canvas_transform()*point
	return get_viewport_rect().grow_individual(-18,-68,-18,-30).has_point(at)


func say(id: String, actor: Node2D, offset := Vector2.ZERO, line := "") -> bool:
	if not ready_for(id) or not actor.is_visible_in_tree() or not in_view(actor.global_position+offset):
		return false
	var day: int = life._clock.get_day()
	life.state.humor[id] = day
	if id not in ["H11","H14"]:
		cooldown = 90
	if id in DINERS:
		visit_used = true
	if not AudioManager.chatter:
		return true
	return show_caption(id, actor, offset, line)


func show_caption(id: String, actor: Node2D, offset: Vector2, line: String) -> bool:
	if active != "" or not AudioManager.chatter or not idle() or street._crowd.chatter.visible:
		return false
	active = id
	caption = line if line!="" else LINES[id]
	_speaker = actor
	_offset = offset
	remaining = 2.6 if id=="H18" else 3.5
	_layout()
	_place()
	return true


func _layout() -> void:
	_size = 13 if AudioManager.large_text else 11
	_rows.assign([""])
	_width = 0
	var font := ThemeDB.fallback_font
	for word in caption.split(" "):
		var line: String = (_rows[-1]+" "+word).strip_edges()
		if font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,_size).x>_size*15:
			_rows.append(word)
		else:
			_rows[-1] = line
		_width = maxi(_width,ceili(font.get_string_size(_rows[-1],HORIZONTAL_ALIGNMENT_LEFT,-1,_size).x))


func _place() -> void:
	var at: Vector2 = (get_canvas_transform()*(_speaker.global_position+_offset)).round()
	var screen := get_viewport_rect()
	var span := Vector2(_width+12,(_size+4)*_rows.size()+6)
	var origin := at-Vector2(roundf(span.x/2),span.y+41)
	origin.x = clampf(origin.x,4,screen.end.x-span.x-4)
	# Use the gap below the clock instead of covering the diners below the chef.
	if active=="H23":
		origin.x = maxf(4,at.x-span.x+18)
	if active=="H20" and at.y>=span.y+105:
		# The dog occupies the strip below the scooter.
		origin.y = maxf(80,origin.y)
	elif origin.y<80 and at.y>=span.y+68 and at.x>=236 and at.x<460:
		origin.y = maxf(33,origin.y)
		origin.x = clampf(origin.x,225,491-span.x)
	elif origin.y<80:
		origin.y = at.y+9
	var inverse := get_global_transform_with_canvas().affine_inverse()
	_box = inverse*Rect2(origin,span)
	var below := origin.y>at.y
	_tip = inverse*Vector2(at.x,origin.y-6 if below else origin.y+span.y+5)
	queue_redraw()


func _draw() -> void:
	if active=="":
		return
	var ink := Color("544336")
	var fill := Color("fff3d8")
	draw_rect(_box,ink)
	draw_rect(_box.grow(-1),fill)
	var sign_y := 1 if _tip.y>_box.end.y else -1
	for i in 6:
		draw_line(_tip+Vector2(-i,-i*sign_y),_tip+Vector2(i,-i*sign_y),ink)
		if i>0:
			draw_line(_tip+Vector2(1-i,-i*sign_y),_tip+Vector2(i-1,-i*sign_y),fill)
	for i in _rows.size():
		draw_string(ThemeDB.fallback_font,_box.position+Vector2(0,3+_size+i*(_size+4)),_rows[i],HORIZONTAL_ALIGNMENT_CENTER,_box.size.x,_size,ink)


func dismiss() -> void:
	active = ""
	_speaker = null
	queue_redraw()


func _process(delta: float) -> void:
	var free_now := idle()
	if life._interaction.notices != null and life._interaction.notices.important():
		if active != "":
			dismiss()
		return
	if free_now:
		cooldown = maxf(0,cooldown-delta)
	if active!="":
		remaining -= delta
		if not free_now or remaining<=0 or not AudioManager.chatter or not is_instance_valid(_speaker) or not _speaker.is_visible_in_tree() or not in_view(_speaker.global_position+_offset) or (active=="H18" and (life.delivery._arrived or life.state.order.is_empty())):
			dismiss()
		else:
			_place()
	if not free_now:
		if not is_visible_in_tree():
			visit_used = false
		return
	_check_in -= delta
	if _check_in>0:
		return
	_check_in = 0.2
	var hero: Vector2 = life._player.global_position
	if hero.distance_to(room.global_position)>300:
		visit_used = false
	if active!="":
		return
	var flags: Dictionary = life.state.humor
	if not flags.has("H11") and QuestManager.get_quest_status("buy_fish_sauce")==QuestManager.QuestStatus.COMPLETED and life._clock.get_day()>flags.get("sauce",1):
		var ba: Node2D = life.get_parent().get_node("NPC_BaSau")
		var sprite: Node = ba.get_node("AnimatedSprite2D")
		if ba.monitoring and sprite._activity==WORK and hero.distance_to(ba.global_position)<94 and say("H11",ba):
			sprite.glance_at_player()
			return
	if not flags.has("purchase") and life.state.pho.bowls==0 and QuestManager.story.p7.stage==0 and room.serving<0 and not room._dining and hero.distance_to(life.pho.counter())<90:
		say("H14",room)


func try_delivery(bike: Node2D, target: Vector2) -> void:
	var stamp: int = life.state.delivery_day
	if life.state.humor.get("H18",0)>=stamp or not ready_for("H18") or not in_view(bike.global_position):
		return
	var start := bike.global_position
	if start.distance_to(target)<72 or life._area.courier_road(target):
		return
	# Sample the segment between two verges, not a bike approaching along the same sidewalk.
	if life._area.courier_road(start):
		return
	for i in range(1,8):
		if life._area.courier_road(start.lerp(target,i/8.0)):
			if rng.randf()<0.30:
				say("H18",bike)
			else:
				life.state.humor["H18"] = stamp
			return
