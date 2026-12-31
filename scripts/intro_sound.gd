extends Node

const STREET := "res://assets/audio/sfx/vietnam_street_ambience.ogg"
const BED := {
	0:"outdoor_evening", 9:"street", 40:"outdoor_river", 46:"outdoor_market",
	49:"pho_room", 52:"street", 55:"outdoor_river", 58:"street"
}
var score := AudioStreamPlayer.new()
var ambience := AudioStreamPlayer.new()
var voice := AudioStreamPlayer.new()
var effect := AudioStreamPlayer.new()
var motor := AudioStreamPlayer.new()
var vibration: AudioStreamWAV
var fx := preload("res://scripts/street_play_fx.gd").new()
var previous := -1.0
var current := -1


func _ready() -> void:
	add_child(fx)
	for player: AudioStreamPlayer in [score,ambience,voice,effect,motor]:
		add_child(player)
		player.bus = &"SFX"
	score.bus = &"Music"
	score.stream = preload("res://assets/intro/home.wav")
	score.volume_db = -4
	score.pitch_scale = 0.94
	score.play()
	voice.bus = &"Voice" if AudioServer.get_bus_index(&"Voice") >= 0 else &"SFX"
	voice.volume_db = -3
	ambience.volume_db = -18
	effect.volume_db = -10
	motor.volume_db = -21
	motor.stream = _rumble(false)
	vibration = _rumble(true)


func _rumble(phone: bool) -> AudioStreamWAV:
	var sample := AudioStreamWAV.new()
	sample.mix_rate = 16000
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	var count := 9600 if phone else 32000
	var pcm := PackedByteArray()
	pcm.resize(count*2)
	for i in count:
		var t := i/16000.0
		var phase := TAU*t*(147 if phone else 49)+1.6*sin(TAU*t)
		var pulse := maxf(0,sin(TAU*t*3.5)) if phone else (0.8+0.2*sin(TAU*t*13))
		var v := (sin(phase)+0.44*sin(phase*2)+0.28*sin(phase*5))*pulse
		pcm.encode_s16(i*2,roundi(v*10000))
	sample.data = pcm
	if not phone:
		sample.loop_mode = AudioStreamWAV.LOOP_FORWARD
		sample.loop_end = count
	return sample


func speak(id: String) -> void:
	if id == "":
		return
	voice.pitch_scale = 1.06 if id == "h6" else 1.0
	voice.stream = load("res://assets/intro/"+id+".wav")
	voice.play()


func advance(t: float, special: bool) -> void:
	if previous < 9 and t >= 9 and t < 40:
		motor.play()
	if previous < 40 and t >= 40:
		motor.stop()
	for start: int in BED:
		if t >= start and start > current:
			current = start
			ambience.stream = load(STREET if BED[start]=="street" else "res://assets/audio/sfx/"+BED[start]+".wav")
			ambience.pitch_scale = 0.63 if start == 9 else 1.0
			ambience.play()
	if not ambience.playing:
		ambience.play()
	for beat: float in [1.35,6.65,7.15,8.02,22.95,37.8,59.4]:
		if previous < beat and t >= beat and (beat != 8.02 or special):
			effect.stream = fx.sounds["bell" if beat == 1.35 or beat>20 else "knock"]
			if beat == 22.95:
				effect.stream = vibration
			effect.pitch_scale = 0.48 if beat > 30 else 1.0
			effect.play()
	previous = t
	if t > 63:
		ambience.volume_db = -18-10*(t-63)


func hold(paused: bool) -> void:
	for player: AudioStreamPlayer in [score, voice, effect, motor]:
		player.stream_paused = paused


func stop() -> void:
	for player: AudioStreamPlayer in [score,ambience,voice,effect,motor]:
		player.stop()
