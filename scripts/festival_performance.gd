extends Node2D
## Visuals only, in yard coordinates. No changes to bodies, schedules or quest time.
const SHEET = preload("res://assets/festival/festival.png")
const ATLAS = preload("res://assets/festival/festival.json")
const POINT = preload("res://scripts/main_story_point.gd")
const HERO_FRAMES: SpriteFrames = preload("res://pixel_chars/trung_thu/festival.tres")
const INK := Color("#281934")
const GOLD := Color("#ffcf65")
const SKIN := Color("#ffc18b")
const LAMPS := ["star", "carp", "rabbit", "carousel"]
var time := 0.0
var march := 0.0
var blocked := false
var procession := false
var beat_period := 0.4
var afternoon := false
var clock: Node
var tuan: Node2D
var phase: String
var tier: int
var reduced: bool
var route := Curve2D.new()
var player: Node2D
var hero: AnimatedSprite2D
var lamps: Array[Sprite2D] = []
var bugs: Array[Sprite2D] = []
var drummer: Texture2D
var host: POINT
var guests: Array[AnimatedSprite2D] = []


func setup(yard: Node2D, points: Dictionary) -> void:
	phase = yard.phase
	host = points.festival
	clock = yard.clock
	tuan = points.tuan
	if phase == "fireworks":
		z_index = 50
	tier = yard.tier
	reduced = yard.reduced
	player = get_tree().get_first_node_in_group("player")
	for p: Vector2 in yard.PARADE:
		route.add_point(p)
	lamps = yard.hanging
	if not reduced:
		for p: Vector2i in [Vector2i(293, 602), Vector2i(362, 575), Vector2i(587, 614)]:
			bugs.append(yard._piece("firefly", p.x, p.y, true))
	for guest: AnimatedSprite2D in points.festival._guests.values():
		guests.append(guest)
	var busy: bool = points.has("chu_bay") and points.chu_bay.is_visible_in_tree()
	for npc in get_tree().get_nodes_in_group("area_npc"):
		if npc.name == &"NPC_ChuBay" and npc.is_visible_in_tree():
			busy = true
	if not busy:
		drummer = POINT.CHU_BAY.get_frame_texture(&"idle_down", 0)


func add_cinematic_hero() -> void:
	var clip: StringName
	var foot: Vector2
	match phase:
		"sunset":
			clip = &"hold_down"
			foot = Vector2(444, 606)
		"banquet":
			clip = &"mooncake_down"
			foot = Vector2(477, 604)
		"lantern_parade":
			clip = &"parade_right"
			foot = Vector2(348, 625)
		"lion_dance":
			clip = &"clap_left"
			foot = Vector2(518, 610)
		"group_photo":
			clip = &"greet_down"
			foot = Vector2(464, 597)
		_:
			return
	hero = AnimatedSprite2D.new()
	hero.sprite_frames = HERO_FRAMES
	hero.animation = clip
	hero.material = material
	hero.position = foot - position - Vector2(0, 16)
	add_child(hero)
	_update_hero()


func _update_hero() -> void:
	# The film pauses the tree and advances this show manually.
	if hero.sprite_frames != HERO_FRAMES:
		return
	var clip := hero.animation
	var count := HERO_FRAMES.get_frame_count(clip)
	var frame_time := time * HERO_FRAMES.get_animation_speed(clip)
	match phase:
		"banquet":
			frame_time = maxf(0.0, time - 0.9) * HERO_FRAMES.get_animation_speed(clip)
		"lantern_parade":
			hero.position.x = roundf(348.0 + march * 36.0) - position.x
		"lion_dance":
			# Frames 2 and 6 are the hand contacts, four frames per drum strike.
			frame_time = 2.0 + time * 4.0 / beat_period
	if not HERO_FRAMES.get_animation_loop(clip) and frame_time >= count:
		hero.sprite_frames = player.get("animated_sprite").sprite_frames
		hero.animation = &"idle_down"
		hero.frame = 0
	else:
		hero.frame = floori(frame_time) % count


func _act() -> String:
	if phase != "night":
		return phase
	var cycle := fmod(time, 30.0)
	if cycle < 12.0:
		return "lantern_parade"
	if cycle < 22.0:
		return "lion_dance"
	return "fireworks" if cycle < 27.0 else "rest"


func _foot(i: int, clock: float) -> Vector2:
	var duration := 4.1 + i * 0.09
	var t := fposmod(clock - i * 0.16, 10.0)
	var progress := clampf(minf(t, 9.5 - t) / duration, 0, 1)
	const START := [0.0, 34.0, 71.0, 104.0]
	var distance := route.get_baked_length() - float(START[1 + tier])
	return route.sample_baked(float(START[i]) + distance * progress).round()


func _process(delta: float) -> void:
	if floori(time*5) != floori((time+delta)*5):
		host.refresh_guests()
	time += delta
	if _act() == "lantern_parade":
		blocked = false
		if player and not procession:
			var here: Vector2 = get_parent().to_local(player.global_position) + Vector2(0, 6)
			for i in 2 + tier:
				var next := _foot(i, march + delta)
				if absf(here.x - next.x) < 14 and absf(here.y - next.y) < 10:
					blocked = true
		if not blocked:
			march += delta
	if hero != null:
		_update_hero()
	if phase == "after_party":
		afternoon = clock != null and clock.get_minutes() >= 840 and clock.get_minutes() < 1320
	for lamp in lamps:
		var x := lamp.position.x
		lamp.rotation = sin(time * 1.7 - x * 0.034) * (0.045 + 0.023 * sin(time * 2.2 + x))
	for i in bugs.size():
		var t := time * (1.3 + i * 0.17) + i * 4
		bugs[i].offset = Vector2(-4 + roundf(13 * sin(t)), -8 + roundf(8 * cos(t * 1.4)))
		bugs[i].modulate.a = 0.55 + 0.45 * sin(t * 3)
	queue_redraw()


func _piece(key: String, p: Vector2, tint := Color.WHITE, trim := 0) -> void:
	var a: Array = ATLAS.data.sprites[key]
	var size := Vector2(a[2], a[3] - trim)
	draw_texture_rect_region(SHEET, Rect2(p.round() - Vector2(a[4], a[5]), size),
		Rect2(Vector2(a[0], a[1]), size), tint)


func _stroke(a: Vector2, b: Vector2, color: Color, width := 2) -> void:
	draw_line(a.round(), b.round(), INK, width + 2)
	draw_line(a.round(), b.round(), color, width)


func _draw() -> void:
	draw_set_transform(-position)
	if phase == "after_party":
		if afternoon:
			_after_party()
		return
	_tea()
	if phase == "banquet":
		if not host._guests.invite_sau.visible:
			draw_texture(POINT.GUESTS.invite_sau.get_frame_texture(&"idle_right", 0),Vector2(449,527))
		if QuestManager.story.response("theme") == "serve":
			_neighbor(0, Vector2(532 - roundf(time*5), 599))
			_piece("rice", Vector2(523 - roundf(time*5), 588))
	if phase == "group_photo":
		_neighbor(0, Vector2(435, 593))
		if hero == null:
			var photo: Texture2D = player.get("animated_sprite").sprite_frames.get_frame_texture(&"idle_down", 0)
			draw_texture(photo, Vector2(464,581) - photo.get_size()*0.5)
		_piece("clap", Vector2(526, 620))
		if tier >= 1:
			_neighbor(4, Vector2(421,620))
		if tier >= 2:
			_neighbor(3, Vector2(449,622))
	var act := _act()
	if act == "lantern_parade":
		for i in 2 + tier:
			_child(i)
	elif act == "lion_dance":
		_dance()
	elif act == "fireworks":
		_sky()
	if act not in ["lantern_parade","group_photo"]:
		_spectator(Vector2(551, 617), 0.12, act == "lion_dance")
		if tier > 0:
			_spectator(Vector2(361, 606), 1.79, act == "lion_dance")
	if act == "group_photo":
		_piece("carry", Vector2(487, 600))
		return
	for i in guests.size():
		var guest := guests[i]
		if guest.is_visible_in_tree() and fmod(time + i * 3.63, 8.7) < 1.1:
			_chat(get_parent().to_local(guest.global_position) + Vector2(0,-34), i)


func _neighbor(row: int, foot: Vector2) -> void:
	var blink := fmod(time + row*0.71, 3.7) < 0.15
	draw_texture_rect_region(POINT.STORY_CAST, Rect2(foot - Vector2(20,34),Vector2(40,40)),
		Rect2(40 if blink else 0,row*40,40,40))


func _after_party() -> void:
	_neighbor(1, Vector2(411,576))
	if not host._guests.invite_sau.visible:
		draw_texture(POINT.GUESTS.invite_sau.get_frame_texture(&"idle_left", 0),Vector2(430,540))
	if fmod(time, 5.0) < 1.8:
		_chat(Vector2(413,541),1)
	_neighbor(3, Vector2(381,594 + roundf(2*sin(time*4))))
	_neighbor(4, Vector2(538,608))
	if drummer:
		draw_texture(drummer,Vector2(541,561))
	_piece("drum",Vector2(561,611))
	_stroke(Vector2(551,578),Vector2(562,575+roundf(12*absf(sin(time*4)))),GOLD,1)
	var practice: Vector2 = get_parent().to_local(tuan.global_position) if tuan.is_visible_in_tree() else Vector2(491,613)
	if not tuan.is_visible_in_tree():
		_neighbor(0, practice)
	_piece("lion_head", practice + Vector2(17,-13+roundf(4*sin(time*3))))


func _tea() -> void:
	for i in 2:
		var p := Vector2(409 + i * 43, 571 - i * 4)
		var t := fmod(time + i * 3.7, 8.0)
		_piece("chair", p)
		var lift := roundf(6 * smoothstep(0, 0.5, t) * (1 - smoothstep(1.2, 1.7, t)))
		var row := 1 if i == 0 else 5
		draw_texture_rect_region(POINT.STORY_CAST, Rect2(p.x-20, p.y-29, 40, 28),
			Rect2(40 if t > 7.81 else 0, row*40, 40, 28))
		var side := 1 - i * 2
		var hand := p + Vector2(side * (9 - lift), -12 - lift)
		_stroke(p + Vector2(side * 5, -9), hand, SKIN)
		_piece("teacup", hand + Vector2(0, 1))
		if t > 2.2 and t < 3.6:
			_chat(p - Vector2(0, 31), i)
	for i in (1 if reduced else 4):
		var age := fmod(time * 0.64 + i * 0.27, 1)
		for j in 6:
			var h := age * 20 + j
			var x := 590 + i * 4 + sin(h * 0.4 + time) * 2 + h * 0.19
			draw_rect(Rect2(roundf(x), roundf(566-h), 2, 1), Color(1,0.92,0.8,0.8*(1-age)))


func _chat(p: Vector2, delay: int) -> void:
	for j in 3:
		var y := roundf(maxf(0, sin(time * 8 + delay - j)) * 2)
		draw_rect(Rect2(p.x-5+j*4, p.y-y, 3, 3), INK)
		draw_rect(Rect2(p.x-5+j*4, p.y-y, 2, 2), GOLD)


func _child(i: int) -> void:
	var foot := _foot(i, march)
	if procession:
		var distance := march * 56 - (1+tier-i)*34
		if distance < 0 or distance > route.get_baked_length():
			return
		foot = route.sample_baked(distance).round()
	var stride := 0.0 if blocked or not procession and foot == _foot(i, march + 0.1) else sin(march * (12 + i) + i)
	var side := -1 if not procession and fposmod(march + i * 0.1, 10) > 5.1 else 1
	draw_rect(Rect2(foot.x-8, foot.y, 16, 2), Color("#29193685"))
	draw_set_transform(foot-position, 0, Vector2(side,1))
	for leg: int in [-1,1]:
		var toe := Vector2(leg*(4+stride*2), -maxf(0, stride * leg * 3))
		_stroke(Vector2(leg*3,-9), toe, Color("#425281"), 3)
		_stroke(toe-Vector2(2,0), toe+Vector2(3,0), GOLD, 1)
	var bob := roundf(absf(stride)*2)
	var hand := Vector2(9,-13-bob)
	var tip := hand + Vector2(4,-19)
	_stroke(hand, tip, GOLD, 1)
	_piece("carry", Vector2(0,-bob), [Color.WHITE, Color("#ffce97"), Color("#f5b9ee"), Color("#afdfff")][i], 12)
	var hook := tip + Vector2(4,0)
	draw_line(tip, hook, GOLD)
	draw_set_transform(foot-position + Vector2(hook.x*side,hook.y), 0.17*sin(time*4.2+i*2))
	_piece(LAMPS[i], Vector2(0,16))
	draw_set_transform(-position)


func _spectator(p: Vector2, delay: float, dance: bool) -> void:
	var t := time - delay
	var clap := dance and fposmod(t, 4.8) < 3.35
	var gap := 1 + roundf(5 * absf(sin(t * TAU / 0.8))) if clap else 6.0
	_piece("clap", p, Color.WHITE if delay < 1 else Color("#baedff"))
	for side: int in [-1,1]:
		_stroke(p+Vector2(side*6,-12), p+Vector2(side*gap,-14 if clap else -10), SKIN, 3)
	if not dance and fposmod(t, 6) < 1:
		_chat(p-Vector2(0,32), 2)


func _dance() -> void:
	var beat := time * PI / beat_period
	var rise := smoothstep(-0.4, 0.8, -cos(time * TAU / 3.2))
	var lift := roundf(16 * rise + 3 * absf(sin(beat)))
	_piece("lion_shadow", Vector2(455,606), Color(1,1,1,1-rise*0.45))
	for x: int in [436,471]:
		for side: int in [-1,1]:
			var step := maxf(0, side * sin(beat + x*0.1))
			var foot := Vector2(x + side*6, 604 - roundf(4 * step))
			var hip := Vector2(x + side*4, 589 - lift*0.55)
			var knee := foot + Vector2(-6 + rise*4, -7 - rise*4)
			_stroke(hip, knee, Color("#c73d34"), 6)
			_stroke(knee, foot, Color("#e35824"), 5)
			_stroke(knee-Vector2(3,0), knee+Vector2(3,0), GOLD, 2)
			_stroke(foot-Vector2(4,0),foot+Vector2(3,0),GOLD,3)
	draw_set_transform(Vector2(465,604)-position, 0.24*rise)
	_piece("lion_body", Vector2(0,-lift*0.48))
	draw_set_transform(Vector2(432,604-lift)-position, 0.13*sin(beat*0.5))
	_piece("lion_head", Vector2.ZERO)
	draw_set_transform(-position)
	var center := Vector2(389,591)
	if drummer:
		draw_texture(drummer, center-Vector2(20,34))
	else:
		_piece("carry",center-Vector2(0,6))
	_piece("drum", center+Vector2(0,24))
	for side: int in [-1,1]:
		var strike: float = pow(maxf(0,side*cos(beat)), 3)
		var hand := center+Vector2(side*15, -7 + strike*9)
		var tip := center+Vector2(side*(13 - 10*strike), -21 + strike*21)
		_stroke(center+Vector2(side*6,-17), hand, SKIN, 3)
		_stroke(hand,tip,GOLD,1)
		draw_circle(tip.round(),3,INK)
		draw_circle(tip.round(),2,Color("#ff6439"))
		if strike > 0.88:
			draw_line(tip+Vector2(-4,0),tip+Vector2(4,0),Color.WHITE,2)


func _sky() -> void:
	# The dedicated sky view is a distant cutaway. Leave the playable road visible in free roam.
	if phase == "fireworks":
		for band in 64:
			draw_rect(Rect2(144, 200+band*4, 640, 4), Color("#111633").lerp(Color("#554064"), band/64.0))
		for i in 56:
			draw_rect(Rect2(144+i*143%640,231+i*73%187,1,1),Color("#ffe6bb"))
		var moon := Vector2(535, 322)
		for radius in [29, 23, 18]:
			draw_circle(moon, radius, Color("#ffbc7310"))
		draw_circle(moon, 13, Color("#ffdf99"))
		draw_circle(moon + Vector2(-1,-1), 12, Color("#fff2bc"))
		for i in 32:
			var x := 144 + i*21
			var roof := 429 - (i*7 % 18)
			draw_rect(Rect2(x,roof,22,450-roof), Color("#382947"))
			draw_rect(Rect2(x+4,roof-4,6,4), Color("#382947"))
			if i % 2:
				draw_rect(Rect2(x+12,roof+3,3,3), Color("#cb8370"))
		for i in 48:
			var x := 144 + i*14
			var top := 438 - (i*9 % 16)
			draw_rect(Rect2(x,top,16,460-top),Color("#191832"))
			draw_rect(Rect2(x-1,top-2,18,2),Color("#302446"))
			if i % 3:
				draw_rect(Rect2(x+4,top+4,3,4),Color("#ffb55c"))

	for i in (1 if reduced else 3):
		var age := fmod(time + i * 0.33, 3.2)
		var p := Vector2([454,561,348][i], [343,374,370][i])
		if age < 0.55:
			for j in 6:
				_piece("spark",p+Vector2(0,(0.55-age)*130+j*3),Color(1,1,1,1-j*0.16))
		else:
			var t := age - 0.55
			var size := 0.1 + 1.16 * ease(minf(t*1.6,1),0.38)
			draw_set_transform(p-position+Vector2(0, t*t*6),0,Vector2.ONE*size)
			_piece("peony" if i == 0 else "willow",Vector2(0,48 if i == 0 else 40),
				Color(1,1,1,1-smoothstep(0.6,2.25,t)))
			draw_set_transform(-position)

