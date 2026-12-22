extends Node2D
## Coordinates are relative to Khu phố. The street pool samples this rig and
## its paper lanterns together, including the first frame after a restore.
const CORONA = preload("res://assets/lighting/corona.png")
const PAPER := ["red", "gold", "carp", "rabbit", "star", "star_ring", "carousel", "bulbs"]
const FEET := {
	"cake_cart": 32, "banquet": 22, "tea_table": 15, "chair": 8, "stand": 13,
	"board": 17, "toys": 14, "market_basket": 9, "bread_basket": 9, "drum": 12,
	"carry": 7, "clap": 7,
}
const MOON := Vector2(464, 551)
const GATE := 1080.0
const CART := 1112.0
const FADE := 7.0
const WET_STONE := [
	Vector2(328, 603), Vector2(405, 584), Vector2(485, 597),
	Vector2(604, 597), Vector2(538, 620), Vector2(364, 625),
]
var reflections: Dictionary[Vector2, Color] = {}
var sources: Array[Dictionary] = []
var reduced := false
var _paper: Array[Dictionary] = []
var _fireflies: Array[Sprite2D] = []
var _feet: Array[Vector3] = []
var _additive := CanvasItemMaterial.new()
var _sun := 0.0
var _reach := 0.0
var _night := 0.0
var _minute := 0.0


func configure(tier: int, simple: bool, after: bool) -> void:
	name = "FestivalShadows"
	z_index = -1
	# The shadows and reflected colors already include the incident light.
	var surface := CanvasItemMaterial.new()
	surface.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = surface
	reduced = simple
	_additive.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_source("moonlight", MOON, 0.0)
	_source("gate", Vector2(321, 553), GATE)
	if tier >= 1 and not reduced:
		_source("eaves", Vector2(366, 498), 1088)
	_source("eaves", Vector2(462, 498), 1096)
	if tier >= 2 and not reduced:
		_source("eaves", Vector2(558, 498), 1104)
	_source("feast", Vector2(477, 567), 1098)
	if not after:
		_source("cart", Vector2(593, 532), CART)


func _source(kind: String, anchor: Vector2, start: float) -> void:
	sources.append({"kind": kind, "position": to_global(anchor), "start": start, "power": 0.0})


func register_piece(sprite: Sprite2D, key: String) -> void:
	var p := sprite.position
	if key == "firefly":
		_fireflies.append(sprite)
	if FEET.has(key):
		_feet.append(Vector3(p.x, p.y, FEET[key]))
	if key not in PAPER:
		return
	var start := GATE
	if p.y <= 512:
		start = 1088.0 if p.x < 415 else (1096.0 if p.x < 511 else 1104.0)
		if p.y < 490:
			start = 1084.0
	elif p.x > 550:
		start = CART
	elif p.x > 370:
		start = 1096.0
	var glow: Sprite2D
	if key != "bulbs" and not reduced:
		glow = Sprite2D.new()
		glow.texture = CORONA
		glow.material = _additive
		glow.show_behind_parent = true
		glow.position = sprite.offset + sprite.region_rect.size / 2
		sprite.add_child(glow)
	_paper.append({"sprite": sprite, "start": start, "glow": glow})


func refresh(clock: Node, rain: float) -> void:
	var minute: float = clock.lighting_minutes()
	_sun = clock.sunlight() * (1.0 - rain)
	_reach = clock.shadow_reach()
	_night = maxf(1.0 - smoothstep(310, 396, minute), smoothstep(1050, 1140, minute))
	_minute = minute
	for bug in _fireflies:
		bug.self_modulate.a = _night * (1.0 - rain) if not reduced else 0.0
	for source in sources:
		if source.kind == "moonlight":
			source.power = _night * (1.0 - rain * 0.6)
		else:
			source.power = _power(minute, source.start)
	for lamp in _paper:
		var intensity := _power(minute, lamp.start)
		var sprite: Sprite2D = lamp.sprite
		# Keep ink and bamboo ribs dark even with several overlapping sources.
		var off := Color("#c0876a").lerp(Color("#685779"), _night)
		sprite.self_modulate = off.lerp(Color(1.18, 1.05, 0.87), intensity)
		if lamp.glow:
			lamp.glow.self_modulate = Color(1.0, 0.48, 0.14, 0.34 * intensity)
	queue_redraw()


func _power(minute: float, start: float) -> float:
	return maxf(1.0 - smoothstep(320, 390, minute), smoothstep(start, start + FADE, minute))


func reflect_paving(wetness: float, sample: Callable) -> void:
	reflections.clear()
	if wetness < 0.02:
		return
	for p: Vector2 in WET_STONE:
		var light: Color = sample.call(to_global(p))
		if light.a > 0.035:
			light.a = clampf(light.a * 1.8, 0.22, 0.9) * wetness
			reflections[p] = light


func _draw() -> void:
	# The roof beam projects across the paving. Leave the opening between posts clear.
	var dx := roundf(_reach * 0.82)
	var dy := roundf(dx * 0.57)
	var ink := Color(0.095, 0.063, 0.19, 0.32 * _sun + 0.08 * _night)
	if not reduced:
		for x: int in [275, 367]:
			_cast(Vector2(x, 593), 4, Vector2(dx, dy), ink)
		draw_rect(Rect2(266 + dx, 592 + dy, 110, 5), ink)
		for x in range(270, 373, 12):
			draw_rect(Rect2(x + dx, 597 + dy, 5, 2), ink)
		_cast(Vector2(465, 543), 41, Vector2(dx, dy), ink)
		_cast(Vector2(542, 566), 24, Vector2(dx, dy), ink)
	for x: int in [275, 367]:
		_contact(Vector2(x, 593), 7)
	for foot in _feet:
		var point := Vector2(foot.x, foot.y)
		var half := int(foot.z)
		if not reduced:
			var scale_factor := 0.9 if half == 32 else 0.28
			var lamp_x := 321 if point.x < 390 else (462 if point.x < 545 else 593)
			var away := Vector2(clampf((point.x - lamp_x) * 0.21, -9, 9), 6)
			var local := _power(_minute, GATE if lamp_x == 321 else (CART if lamp_x == 593 else 1096.0))
			var cast := (Vector2(dx, dy) * scale_factor).lerp(away, local)
			var shade := Color(0.09, 0.05, 0.16, 0.28 * _sun + 0.23 * local)
			_cast(point, half, cast.round(), shade)
		_contact(point, half)
	for p in reflections:
		var light := reflections[p]
		var width := int(p.x) % 7 + 7
		draw_rect(Rect2(p - Vector2(width, 2), Vector2(width * 2, 5)), Color("#22254472"))
		draw_rect(Rect2(p - Vector2(width - 2, 1), Vector2(width, 1)), light)
		draw_rect(Rect2(p + Vector2(-3, 1), Vector2(width, 1)), light)
		if not reduced:
			var glint := light.lerp(Color(1, 0.94, 0.77, light.a), 0.58)
			draw_rect(Rect2(p - Vector2(2, 3), Vector2(4, 1)), glint)
			draw_rect(Rect2(p + Vector2(-4, 3), Vector2(6, 1)), glint)
			draw_rect(Rect2(p + Vector2(1, 5), Vector2(2, 1)), light)


func _cast(p: Vector2, half: int, offset: Vector2, color: Color) -> void:
	var a := p - Vector2(half, 0)
	var b := p + Vector2(half, 0)
	draw_colored_polygon(PackedVector2Array([a, b, b + offset, a + offset]), color)


func _contact(p: Vector2, half: int) -> void:
	draw_rect(Rect2(p - Vector2(half, 1), Vector2(half * 2, 4)), Color("#21142e80"))
	draw_rect(Rect2(p - Vector2(half - 2, 0), Vector2(half * 2 - 4, 2)), Color("#180e2690"))
