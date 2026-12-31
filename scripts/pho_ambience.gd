extends Node2D

const LOOPS := [preload("res://assets/audio/sfx/pho_pot.wav"), preload("res://assets/audio/sfx/pho_room.wav"), preload("res://assets/audio/sfx/pho_rain.wav")]
const EFFECTS := {"chair": preload("res://assets/audio/sfx/pho_chair.wav"),
	"bowl": preload("res://assets/audio/sfx/pho_bowl.wav"),
	"pour": preload("res://assets/audio/sfx/pho_pour.wav"),
	"ice": preload("res://assets/audio/sfx/pho_ice.wav")}
var loops: Array[AudioStreamPlayer2D] = []
var effects: Array[AudioStreamPlayer2D] = []
var cooldown := 0.0


func _source() -> AudioStreamPlayer2D:
	var source := AudioStreamPlayer2D.new()
	source.bus = &"SFX"
	source.max_distance = 310
	source.attenuation = 1.6
	source.volume_db = -18
	add_child(source)
	return source


func _ready() -> void:
	for sample: AudioStreamWAV in LOOPS:
		var sound := _source()
		var loop := sample.duplicate() as AudioStreamWAV
		loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
		loop.loop_end = roundi(loop.get_length() * loop.mix_rate)
		sound.stream = loop
		sound.volume_linear = 0.0
		loops.append(sound)
	for i in 3:
		effects.append(_source())


func mix(delta: float, diners: int, rain: bool) -> void:
	cooldown = maxf(0,cooldown-delta)
	var gains := [0.15, minf(0.32, 0.045 * diners), 0.19 if rain else 0.0]
	for i in loops.size():
		var sound := loops[i]
		var level := move_toward(sound.volume_linear,gains[i],delta*.35)
		sound.volume_linear = level
		if level > .001 and not sound.playing:
			sound.play()
		elif level < .001 and sound.playing:
			sound.stop()


func play(key: String, pos: Vector2) -> void:
	if cooldown > 0 or not EFFECTS.has(key):
		return
	for fx in effects:
		if not fx.playing:
			fx.position = pos
			fx.stream = EFFECTS[key]
			fx.play()
			cooldown = 0.38
			break


func silence() -> void:
	for sound in loops:
		sound.stop()
		sound.volume_linear = 0
	for fx in effects:
		fx.stop()
