extends Node2D

const LIMIT := 20
const VIEW_MARGIN := 72.0

class Firefly:
	var anchor: Vector2
	var position: Vector2
	var heading: float
	var target_heading: float
	var turn_left: float
	var speed: float
	var pulse: float
	var blink_rate: float
	var life: float
	var age := 0.0

var _anchors: Array = []
var _flies: Array[Firefly] = []
var _rng := RandomNumberGenerator.new()
var _clock: Node
var _weather: Node
var _spawn_left := 0.0
var _strength := 0.0


func configure(anchors: Array, clock: Node, weather: Node) -> void:
	_anchors = anchors
	_clock = clock
	_weather = weather
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = glow


func set_outdoors(outdoors: bool) -> void:
	set_process(outdoors)
	if not outdoors:
		_flies.clear()
		_strength = 0.0
		_spawn_left = 0.0
		queue_redraw()


func active_count() -> int:
	return _flies.size()


func _process(delta: float) -> void:
	var minute: int = _clock.get_minutes()
	var darkness: float = maxf(
		smoothstep(1110.0, 1180.0, minute), 1.0 - smoothstep(270.0, 340.0, minute)
	)
	var weather: float = 1.0 - smoothstep(0.28, 0.65, _weather.rain_intensity())
	var desired: float = darkness * weather
	_strength = move_toward(_strength, desired, delta * 0.85)
	if _strength <= 0.01 and _flies.is_empty():
		return
	var view: Rect2 = (get_canvas_transform().affine_inverse() * get_viewport_rect()).grow(VIEW_MARGIN)
	for index in range(_flies.size() - 1, -1, -1):
		var fly: Firefly = _flies[index]
		fly.age += delta
		if fly.age >= fly.life or not view.has_point(fly.position) or _strength <= 0.01:
			_flies.remove_at(index)
			continue
		fly.turn_left -= delta
		if fly.position.distance_squared_to(fly.anchor) > 61.0 * 61.0:
			fly.target_heading = fly.position.angle_to_point(fly.anchor)
			fly.turn_left = 1.0
		elif fly.turn_left <= 0.0:
			fly.target_heading += _rng.randf_range(-1.55, 1.55)
			fly.turn_left = _rng.randf_range(0.45, 1.65)
		fly.heading = rotate_toward(fly.heading, fly.target_heading, delta * 2.0)
		fly.position += Vector2.from_angle(fly.heading) * fly.speed * delta
		fly.pulse += delta * fly.blink_rate
	_spawn_left -= delta
	var cap: int = [8,14,LIMIT][AudioManager.density]
	if desired > 0.14 and _spawn_left <= 0.0 and _flies.size() < cap:
		_spawn_left = _rng.randf_range(0.38, 1.02) / maxf(desired, 0.36)
		var nearby: Array[Vector2] = []
		for anchor: Vector2 in _anchors:
			if view.has_point(anchor):
				nearby.append(anchor)
		if not nearby.is_empty():
			var anchor: Vector2 = nearby[_rng.randi_range(0, nearby.size() - 1)]
			for index in mini(cap - _flies.size(), _rng.randi_range(1, 3)):
				_spawn(anchor)
	queue_redraw()


func _spawn(anchor: Vector2) -> void:
	var fly := Firefly.new()
	fly.anchor = anchor
	fly.position = anchor + Vector2.from_angle(_rng.randf_range(0.0, TAU)) * _rng.randf_range(8.0, 47.0)
	fly.heading = _rng.randf_range(0.0, TAU)
	fly.target_heading = fly.heading
	fly.turn_left = _rng.randf_range(0.2, 1.3)
	fly.speed = _rng.randf_range(7.0, 20.0)
	fly.pulse = _rng.randf_range(0.0, TAU)
	fly.blink_rate = _rng.randf_range(1.4, 4.0)
	fly.life = _rng.randf_range(3.8, 9.8)
	_flies.append(fly)


func _draw() -> void:
	for fly: Firefly in _flies:
		var point: Vector2 = (fly.position + Vector2(0.0, sin(fly.pulse * 0.7) * 3.0)).round()
		var life_fade: float = minf(smoothstep(0.0, 1.0, fly.age), smoothstep(0.0, 1.2, fly.life - fly.age))
		var brightness: float = pow(maxf(0.0, sin(fly.pulse)), 0.9) * life_fade * _strength
		if brightness <= 0.035:
			continue
		draw_circle(point, 4.7, Color(0.75, 0.91, 0.35, brightness * 0.22))
		draw_circle(point, 2.4, Color(0.82, 0.95, 0.44, brightness * 0.40))
		draw_rect(Rect2(point - Vector2(1, 1), Vector2(2, 2)), Color(0.98, 1.0, 0.66, brightness))
