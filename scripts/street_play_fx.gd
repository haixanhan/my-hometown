extends Node2D

var bits: Array[Dictionary] = []
var sounds: Dictionary = {}
var voices: Array[AudioStreamPlayer2D] = []
var rng := RandomNumberGenerator.new()
var pose := ""
var at: Vector2
var meter := -1.0
var face := Vector2.RIGHT
var clock := 0.0
var result := ""
var remain := 0.0


func _ready() -> void:
	z_index = 3
	for i in 6:
		var source := AudioStreamPlayer2D.new()
		source.bus = &"SFX"
		source.max_distance = 350
		add_child(source)
		voices.append(source)
	# Short, non-musical impacts. Each row contains resonance, decay and noise mix.
	sounds["paw"] = impact("paw")
	var presets := {"bell":[2120,7,0.04],"knock":[165,29,0.25],"ball":[91,22,0.16],
		"can":[1250,17,0.35],"leaves":[780,13,0.93],"water":[440,15,0.55],
		"rope":[640,14,0.18],"rain":[120,9,0.85],"wings":[80,10,0.65],"dog":[275,11,0.23],
		"school_drum":[104,8,0.12],"ice_clink":[2510,30,0.13]}
	for id: String in presets:
		var spec: Array = presets[id]
		var pcm := PackedByteArray()
		pcm.resize(11026)
		for i in 5513:
			var t := i/11025.0
			var phase: float = TAU*spec[0]*t
			var wave := sin(phase+sin(phase*1.45)*0.7)
			if id in ["dog","rope","water"]:
				wave = sin(phase*(1.0-1.2*t)+sin(phase*2)*1.6)
			var v := lerpf(wave,rng.randf_range(-1,1),spec[2])
			pcm.encode_s16(i*2,roundi(v*exp(-spec[1]*t)*minf(1,t*800)*17500))
		var stream := AudioStreamWAV.new()
		stream.format = AudioStreamWAV.FORMAT_16_BITS
		stream.mix_rate = 11025
		stream.data = pcm
		sounds[id] = stream


static func impact(kind: String) -> AudioStreamWAV:
	var sample := AudioStreamWAV.new()
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate = 22050
	var noise := RandomNumberGenerator.new()
	noise.seed = 327
	var frames := 3308 if kind == "paw" else 17640
	var pcm := PackedByteArray()
	pcm.resize(frames * 2)
	var low := 0.0
	for i in frames:
		var t := float(i) / sample.mix_rate
		var n := noise.randf_range(-1.0, 1.0)
		low = lerpf(low, n, 0.075)
		var value := 0.0
		match kind:
			"paw":
				value = (0.42 * sin(TAU * 186 * t) + low) * exp(-48 * t)
				value += 0.25 * n * exp(-350 * absf(t - 0.016))
			"drum":
				var phase := TAU * (96 * t + 0.65 * (1 - exp(-55 * t)))
				value = (0.55 * sin(phase) + 0.2 * sin(phase * 1.58)) * exp(-12 * t)
				value += 0.34 * n * exp(-125 * t)
			"burst":
				value = 1.6 * low * exp(-6 * t) + 0.32 * n * exp(-40 * t)
				if t > 0.08 and noise.randf() < 0.014:
					value += n * 0.34 * exp(-3 * t)
		var envelope := minf(1, i / 26.0) * minf(1, (frames - i) / 320.0)
		pcm.encode_s16(i * 2, roundi(clampf(value, -1, 1) * envelope * 27000))
	sample.data = pcm
	return sample


func sound(id: String, point: Vector2, pitch := 1.0) -> void:
	if not sounds.has(id):
		return
	for i in [2,4,6][AudioManager.density]:
		var voice := voices[i]
		if not voice.playing:
			voice.stream = sounds[id]
			voice.volume_db = -18 if id in ["rain","paw"] else -10
			voice.global_position = point
			voice.pitch_scale = pitch*rng.randf_range(0.88,1.12)
			voice.play()
			return


func add(kind: String, p: Vector2, speed: Vector2, life: float, tint: Color) -> void:
	if kind in ["boat","foot"]:
		var cap: int = [1,2,3][AudioManager.density] if kind=="boat" else [8,16,24][AudioManager.density]
		for i in range(bits.size()-1,-1,-1):
			if bits[i].kind==kind:
				cap -= 1
				if cap==0:
					bits.remove_at(i)
					break
	if bits.size()>=[20,40,70][AudioManager.density]:
		bits.pop_front()
	bits.append({"kind":kind,"p":p,"v":speed,"life":life,"age":0.0,"color":tint})


func burst(kind: String,p: Vector2,force: float) -> void:
	sound(kind,p)
	if kind=="water":
		add("ring",p,Vector2.ZERO,0.6,Color("b7edff"))
	for i in int(8*force):
		var v := Vector2(rng.randf_range(-42,42),rng.randf_range(-70,-30))*force
		add(kind,p,v,0.55*force,Color("bae6fb") if kind=="water" else [Color("b56338"),Color("ffcf61"),Color("9eae53")][i%3])


func advance(delta: float) -> void:
	clock += delta
	remain -= delta
	for i in range(bits.size()-1,-1,-1):
		var b := bits[i]
		b.age += delta
		if b.age>=b.life:
			bits.remove_at(i)
			continue
		if b.kind in ["water","leaves"]:
			b.v.y += delta*165
		b.p += b.v*delta
	queue_redraw()


func _draw() -> void:
	for b in bits:
		var u: float = b.age/b.life
		var c: Color = b.color
		c.a *= minf(1,(1-u)*4)
		var p: Vector2 = b.p.round()
		match b.kind:
			"ring":
				draw_set_transform(p,0,Vector2(1,0.42))
				draw_arc(Vector2.ZERO,2+u*15,0,TAU,18,c,1)
				draw_set_transform(Vector2.ZERO)
			"boat":
				draw_colored_polygon(PackedVector2Array([p+Vector2(-9,-4),p,p+Vector2(9,-4),p+Vector2(4,3),p+Vector2(-4,3)]),c)
				draw_colored_polygon(PackedVector2Array([p+Vector2(-5,-2),p+Vector2(0,-9),p+Vector2(5,-2)]),Color("ffc268")*Color(1,1,1,c.a))
			"paper":
				p.y += sin(b.age*6)*7
				draw_rect(Rect2(p,Vector2(10,7)),c)
				draw_line(p+Vector2(1,2),p+Vector2(8,2),Color("835950"))
			"foot":
				draw_set_transform(p,b.v.angle())
				draw_rect(Rect2(-3,-1,6,3),c)
				draw_set_transform(Vector2.ZERO)
			"stone": draw_circle(p-Vector2(0,sin(u*PI)*12),2,c)
			"leaves": draw_line(p,p+Vector2.from_angle(u*8)*4,c,2)
			_: draw_rect(Rect2(p,Vector2(2,2)),c)
	if meter>=0:
		draw_rect(Rect2(at.x-17,at.y-43,34,6),Color("453542"))
		draw_rect(Rect2(at.x-16,at.y-42,32*meter,4),Color("ffcc61"))
		if pose=="stone":
			draw_rect(Rect2(at.x+7,at.y-42,3,4),Color("6abd72"))
	if remain>0:
		draw_rect(Rect2(at+Vector2(-59,-52),Vector2(118,18)),Color("302733e0"))
		draw_string(ThemeDB.fallback_font,at+Vector2(-68,-39),result,HORIZONTAL_ALIGNMENT_CENTER,136,11,Color("fff4c4"))
	if not pose.is_empty():
		var side := -1 if face.x<0 else 1
		var kick := pose=="ball"
		var hand := at+Vector2(4*side,-4 if kick else -13)
		var tip := hand+Vector2(side*8,sin(clock*16)*3-3)
		draw_line(hand,tip,Color("443344"),5)
		draw_line(hand,tip,Color("805137") if kick else Color("f6bd87"),3)
		if pose=="boat":
			draw_rect(Rect2(tip,Vector2(8,4)),Color("fff4d5"))
