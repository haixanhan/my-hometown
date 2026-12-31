extends Node2D
## Yard visuals and synchronized impacts. No changes to bodies, schedules or quest time.
const SHEET = preload("res://assets/festival/festival.png")
const VISITORS: Texture2D = preload("res://assets/characters/residents/visitors.png")
const ATLAS = preload("res://assets/festival/festival.json")
const POINT = preload("res://scripts/main_story_point.gd")
const FESTIVAL = preload("res://scripts/festival_state.gd")
const BANQUET = preload("res://scripts/festival_banquet.gd")
const HERO_FRAMES: SpriteFrames = preload("res://pixel_chars/trung_thu/festival.tres")
const INK := Color("#281934")
const GOLD := Color("#ffcf65")
const DRUM_CENTER := Vector2(450,591)
const SKIN := Color("#ffc18b")
const LAMPS := ["star", "carp", "rabbit", "carousel"]
const SPARK_COLORS := [Color("#ffbe47"), Color("#7ceaff"), Color("#ff87b4")]
const RUNNER_SHIRTS := [Color.WHITE, Color("#b4ceff"), Color("#ffb592")]
var time := 0.0
var march := 0.0
var blocked := false
var procession := false
var beat_period := 0.4
var _impact: AudioStreamPlayer
static var _samples: Dictionary = {}
var afternoon := false
var clock: Node
var tuan: Node2D
var phase: String
var posing := false
var tier: int
var extra_guests: bool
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
	if phase in ["banquet", "lion_dance", "fireworks", "moonlight", "watch_sky", "sparkler_run"]:
		z_index = 50
	extra_guests = yard.program >= FESTIVAL.Program.PARADE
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
			foot = Vector2(563, 623)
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


func _play_impact(kind: String, pitch: float) -> void:
	if not _samples.has(kind):
		_samples[kind] = preload("res://scripts/street_play_fx.gd").impact(kind)
	if not is_instance_valid(_impact):
		_impact = AudioStreamPlayer.new()
		_impact.bus = &"SFX"
		_impact.max_polyphony = 3
		add_child(_impact)
	if _impact.stream != _samples[kind]:
		_impact.stream = _samples[kind]
	_impact.pitch_scale = pitch
	_impact.volume_db = -10 if kind == "drum" else -8
	_impact.play()


func _process(delta: float) -> void:
	if phase == "lion_dance" and (time == 0 or floori(time / beat_period) != floori((time + delta) / beat_period)):
		_play_impact("drum", 1.0 if floori((time + delta) / beat_period) % 2 == 0 else 1.06)
	if phase == "fireworks":
		for i in (1 if reduced else 3):
			var age := fmod(time+i*0.33,3.2)
			if age < 0.55 and age+delta >= 0.55:
				PadControls.pulse(0.35,0.10)
				_play_impact("burst", 0.92 + i * 0.08)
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
	if posing:
		draw_rect(Rect2(180,410,550,330),Color("#1a12333b"))
		BANQUET.draw_tables(self, time, extra_guests, true)
		return
	if phase in ["moonlight", "fireworks"]:
		_sky()
		return
	if phase == "watch_sky":
		_watch_sky()
		return
	if phase == "after_party":
		if afternoon:
			_after_party()
		return
	_tea()
	if phase == "sparkler_run":
		_sparkler_run()
		return
	if phase == "banquet":
		draw_set_transform(Vector2(-5, -17) - position)
		_play_shuttlecock()
		draw_set_transform(-position)
		if not host._guests.invite_sau.visible:
			draw_texture(POINT.GUESTS.invite_sau.get_frame_texture(&"idle_right", 0),Vector2(449,527))
		if QuestManager.story.response("theme") == "serve":
			var x := 539 - roundf(minf(time * 5, 24))
			_neighbor(0, Vector2(x, 599))
			_piece("rice", Vector2(x - 9, 588))
		BANQUET.draw_tables(self, time, extra_guests)
		return
	if phase == "group_photo":
		_neighbor(0, Vector2(435, 593))
		if hero == null:
			var photo: Texture2D = player.get("animated_sprite").sprite_frames.get_frame_texture(&"idle_down", 0)
			draw_texture(photo, Vector2(464,581) - photo.get_size()*0.5)
		_piece("clap", Vector2(526, 620))
		if extra_guests or tier >= 1:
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
		var dancing := act == "lion_dance"
		_spectator(Vector2(585, 604) if dancing else Vector2(551, 617), 0.12, dancing)
		if extra_guests or tier > 0:
			_spectator(Vector2(315, 604) if dancing else Vector2(361, 606), 1.79, dancing)
		if extra_guests:
			_neighbor(4, Vector2(337, 623) if dancing else Vector2(399, 625))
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


func _sparkler_run() -> void:
	# Stagger the starts and draw the far side of the loop behind the near side.
	var lap := maxf(0.0, time - 0.55) * TAU / 3.65
	for near: bool in [false, true]:
		for i in 3:
			var angle := lap + i * TAU / 3.0 + 0.45
			var depth := sin(angle)
			if (depth >= 0.0) != near:
				continue
			# Keep the loop on the paving between the bicycle and street lamp.
			var foot := Vector2(450 + 40 * cos(angle), 613 + 21 * depth).round()
			var side := -1 if near else 1
			var stride := sin(lap * 9.0 + i * 1.6) if lap > 0 else 0.0
			var lift := roundf(absf(stride) * 2.0)
			draw_rect(Rect2(foot.x - 8, foot.y, 16, 2), Color("#29193695"))
			draw_set_transform(foot - position, 0, Vector2(side, 1))
			for leg: int in [-1, 1]:
				var toe := Vector2(roundf(leg * (2 + 5 * stride)), -roundf(maxf(0, -leg * stride * 5)))
				_stroke(Vector2(leg * 3, -8 - lift), toe, Color("#485382"), 3)
				_stroke(toe, toe + Vector2(3, 0), SPARK_COLORS[i], 2)
			_piece("carry", Vector2(0, -lift), RUNNER_SHIRTS[i], 12)
			var tip := Vector2(19, -26 - lift)
			_stroke(Vector2(10, -14 - lift), tip, Color("#ffde95"), 1)
			draw_set_transform(-position)
			_sparkler(foot + Vector2(side * tip.x, tip.y), i, side)


func _sparkler(tip: Vector2, child: int, side: int) -> void:
	var lit := time - 0.08 - child * 0.16
	if lit < 0.0:
		return
	var color: Color = SPARK_COLORS[child]
	var strength := smoothstep(0.0, 0.15, lit) * (1.0 - smoothstep(5.05, 5.55, time))
	for radius in [17, 11, 6]:
		draw_circle(tip, radius, Color(color, 0.15 * strength))
	# Each spark keeps its own launch direction until it falls and fades.
	for j in (6 if reduced else 17):
		var cycle := lit * (2.4 + 0.25 * (j % 4)) + j * 0.618
		var age := fmod(cycle, 1.0)
		var angle := j * 2.4 + floorf(cycle) * 1.7 + child
		var velocity := Vector2.from_angle(angle) * (9 + 3 * (j % 4))
		var p := tip + velocity * age + Vector2(-side * 4, 8) * age * age
		var tail := (p - velocity * 0.16).round()
		draw_line(tail, p.round(), Color(color, (1.0 - age) * strength), 1)
		draw_rect(Rect2(p.round(), Vector2.ONE), Color(Color.WHITE, strength * (1.0 - age)))
	for axis: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
		var ray := axis * (3 if reduced else 3 + roundi(sin(lit * 18)))
		draw_line(tip - ray, tip + ray, Color(Color.WHITE, strength), 1)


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
	var center := DRUM_CENTER
	# Mirror the entire pair of dancers, including their steps and head tilt.
	for facing: int in [-1, 1]:
		var anchor := Vector2(center.x + facing * (72 - roundf(6 * rise)), 604) - position
		var flip := Vector2(facing, 1)
		draw_set_transform(anchor, 0, flip)
		_piece("lion_shadow", Vector2(0,2), Color(1,1,1,1-rise*0.45))
		for x: int in [-19,16]:
			for side: int in [-1,1]:
				var step := maxf(0, side * sin(beat + (PI if x > 0 else 0.0)))
				var foot := Vector2(x + side*6, -roundf(4 * step))
				var hip := Vector2(x + side*4, -15 - lift*0.55)
				var knee := foot + Vector2(-6 + rise*4, -7 - rise*4)
				_stroke(hip, knee, Color("#c73d34"), 6)
				_stroke(knee, foot, Color("#e35824"), 5)
				_stroke(knee-Vector2(3,0), knee+Vector2(3,0), GOLD, 2)
				_stroke(foot-Vector2(4,0),foot+Vector2(3,0),GOLD,3)
		draw_set_transform(anchor + Vector2(10*facing,0), facing*0.24*rise, flip)
		_piece("lion_body", Vector2(0,-lift*0.48))
		draw_set_transform(anchor + Vector2(-23*facing,-lift), facing*0.13*sin(beat*0.5), flip)
		_piece("lion_head", Vector2.ZERO)
	draw_set_transform(-position)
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


func _play_shuttlecock() -> void:
	# The two children take turns keeping the shuttlecock off the ground.
	var t := fmod(time, 1.6) / 0.8
	var arc := t if t < 1.0 else 2.0 - t
	_neighbor(3, Vector2(411, 613 - roundf(3 * maxf(0, 1 - arc * 6))))
	_neighbor(4, Vector2(448, 613 - roundf(3 * maxf(0, arc * 6 - 5))))
	var p := Vector2(419 + 22 * arc, 606 - 128 * arc * (1.0 - arc)).round()
	draw_rect(Rect2(p - Vector2(1, 0), Vector2(4, 3)), Color("#ed5540"))
	draw_line(p, p + Vector2(-2, -5), Color("#fff0ae"), 2)
	draw_line(p, p + Vector2(2, -5), Color.WHITE, 2)


func _visitor(look: int, facing: int, foot: Vector2) -> void:
	var cell := Rect2(0, (look * 4 + facing) * 40, 40, 40)
	draw_texture_rect_region(VISITORS, Rect2(foot - Vector2(20, 34), Vector2(40, 40)), cell)


func _watch_sky() -> void:
	_visitor(1, 3, Vector2(404, 605))
	_visitor(0, 3, Vector2(431, 613))
	_visitor(2, 3, Vector2(511, 608))
	var frames: SpriteFrames = player.get("animated_sprite").sprite_frames
	var back := frames.get_frame_texture(&"idle_up", 0)
	draw_texture(back, Vector2(457, 593) - back.get_size() * 0.5)
	# Soft pools of reflected light under the guests, fading between bursts.
	for i in 3:
		var glow: Color = [Color("#ffbe65"), Color("#ff89af"), Color("#89dcff")][i]
		var power := 0.3 if reduced else pow(maxf(0.0, sin(time * 2.3 - i * 1.8)), 2.0)
		var center := Vector2(368 + 88 * i, 594)
		draw_set_transform(center - position, 0, Vector2(1, 0.39))
		for radius in [94, 74, 54, 34]:
			draw_circle(Vector2.ZERO, radius, Color(glow, 0.065 * power))
	draw_set_transform(-position)
	for i in 3:
		var flight := maxf(0, time - 0.55 - i * 0.32)
		var rise := flight * (22 + i * 3) + flight * flight * 2.2
		var drift := 3 * flight + 5 * sin(flight * 1.9 + i)
		var start: Vector2 = [Vector2(447, 569), Vector2(398, 581), Vector2(503, 581)][i]
		_paper_lantern(start + Vector2(drift, -rise), 9 - int(rise / 36), i)


func _paper_lantern(center: Vector2, half: int, index: int) -> void:
	paper_lantern(self,center,half,index,time,reduced)


static func paper_lantern(canvas: CanvasItem, center: Vector2, half: int, index: int, seconds: float, still: bool) -> void:
	var p := center.round()
	var flicker := 0.0 if still else sin(seconds * 6.0 + index * 1.7)
	for radius in [3.0, 2.0, 1.5]:
		canvas.draw_circle(p, roundf(half * radius), Color(1, 0.47, 0.12, 0.085 + 0.012 * flicker))
	# Tapered silk sides, a bright paper panel and a narrow open rim.
	var height := roundi(half * 1.35)
	for y in range(-height, height):
		var t := float(y + height) / (2 * height)
		var width := half - roundi(half * (maxf(0.0, t - 0.42) * 0.6 + maxf(0.0, 0.14 - t) * 1.9))
		var shade := Color("#e84927").lerp(Color("#ffd05b"), t)
		canvas.draw_rect(Rect2(p.x - width, p.y + y, 2 * width + 1, 1), shade)
		canvas.draw_rect(Rect2(p.x - width + 2, p.y + y, maxi(1, width * 2 - 3), 1), shade.lerp(Color("#fff5a6"), t * 0.83))
	var base := p + Vector2(0, height)
	var rim := maxi(1, roundi(half * 0.65))
	canvas.draw_rect(Rect2(base.x - rim, base.y, 2 * rim + 1, 2), Color("#ad3d24"))
	canvas.draw_rect(Rect2(base.x - 1, base.y - rim, 3, rim + 1), Color("#fffdd0"))
	canvas.draw_rect(Rect2(base.x - 1, base.y + 1, 3, 2), GOLD)


func _sky() -> void:
	# The dedicated sky view is a distant cutaway. Leave the playable road visible in free roam.
	if phase in ["fireworks", "moonlight"]:
		for band in 64:
			draw_rect(Rect2(144, 200+band*4, 640, 4), Color("#111633").lerp(Color("#554064"), band/64.0))
		for i in 56:
			draw_rect(Rect2(144+i*143%640,231+i*73%187,1,1),Color("#ffe6bb"))
		var moon := Vector2(535, 322)
		for radius in [29, 23, 18]:
			draw_circle(moon, radius, Color("#ffbc7310"))
		draw_circle(moon, 13, Color("#ffdf99"))
		draw_circle(moon + Vector2(-1,-1), 12, Color("#fff2bc"))
		if phase == "fireworks":
			for i in (4 if reduced else 9):
				var age := fmod(time * (0.115 + (i % 3) * 0.014) + i * 0.37, 1.0)
				var x := 318 + (i * 83) % 281
				if x > 507 and x < 558:
					x += 46
				x += 7 * sin(time * 0.85 + i)
				_paper_lantern(Vector2(x, 443 - age * 174), 4 + i % 3 - int(age * 2), i)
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

	if phase == "moonlight":
		return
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

