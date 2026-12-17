extends Node2D

const FIREFLIES = preload("res://scripts/night_fireflies.gd")
const WALL_NOTICES: Texture2D = preload("res://assets/tilesets/wall_notices.png")
const NOTICE_SIZE := Vector2(58, 33)
const LIGHT_LIMIT := 9
const LIGHT_REACH := 105.0
const REFRESH_SECONDS := 0.10
const FIXTURES := {
	"street": {"color": Color("#ffd092"), "size": 1.13, "energy": 0.86},
	"porch": {"color": Color("#ffc086"), "size": 0.74, "energy": 0.80},
	"lantern": {"color": Color("#ff9e63"), "size": 0.67, "energy": 0.68},
	"kitchen": {"color": Color("#ffd8a0"), "size": 0.91, "energy": 0.86},
}

var _world_clock: Node
var _weather: Node
var _lights: Array[PointLight2D] = []
var _fixtures: Array[Dictionary] = []
var _active: Array[Dictionary] = []
var _steam: Array
var _smoke: Array
var _drips: Array
var _shadows: Array
var _floor_overlay: Node2D
var _notices: Node2D
var _fireflies: Node2D
var _view := Rect2()
var _refresh_left := 0.0
var _elapsed := 0.0
var _night := 0.0
var _kitchen := 0.0
var _cooking := 0.0
var _rain := 0.0
var _wind := 0.0
var _drawn_steam := 0
var _drawn_drips := 0
var _drawn_smoke := 0


func rebuild(layout: Dictionary, world_clock: Node, weather: Node, roads: TileMapLayer, buildings: TileMapLayer) -> void:
	_world_clock = world_clock
	_weather = weather
	_steam = layout["steam"]
	_smoke = layout["smoke"]
	_drips = layout["drips"]
	_shadows = layout["shadows"]
	var featured: Array = layout["fixtures"]
	_fixtures.assign(featured)
	for pair: Array in layout["lights"]:
		var point := Vector2(pair[0], pair[1])
		if not featured.any(func(fixture: Dictionary) -> bool: return point.distance_squared_to(fixture["position"]) < 20.0 * 20.0):
			_fixtures.append({"kind": "street", "position": point})
	var glow: GradientTexture2D = _make_glow()
	for index in range(LIGHT_LIMIT):
		var light := PointLight2D.new()
		light.texture = glow
		light.range_z_max = 1
		light.enabled = false
		add_child(light)
		_lights.append(light)
	_floor_overlay = Node2D.new()
	_floor_overlay.name = "ContactShadows"
	_floor_overlay.draw.connect(_draw_shadows)
	roads.add_child(_floor_overlay)
	_mount_notices(layout["notices"], buildings)
	_fireflies = FIREFLIES.new()
	_fireflies.name = "NightFireflies"
	add_child(_fireflies)
	_fireflies.configure(layout["fireflies"], world_clock, weather)

	for sign: Dictionary in layout.get("signs", []):
		var panel := PanelContainer.new()
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#3a5848")
		style.border_color = Color("#c6ad79")
		style.set_border_width_all(1)
		style.content_margin_left = 3.0
		style.content_margin_right = 3.0
		panel.add_theme_stylebox_override("panel", style)
		var label := Label.new()
		label.text = sign["text"]
		label.add_theme_font_size_override("font_size", 8)
		label.add_theme_color_override("font_color", Color("#fff2c9"))
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(label)
		add_child(panel)
		panel.size = panel.get_combined_minimum_size()
		var point: Array = sign["position"]
		panel.position = Vector2(float(point[0]), float(point[1])) - panel.size / 2.0


func _mount_notices(notices: Array, buildings: TileMapLayer) -> void:
	_notices = Node2D.new()
	_notices.name = "WallNotices"
	buildings.add_child(_notices)
	for notice: Dictionary in notices:
		var plaque := Sprite2D.new()
		plaque.texture = WALL_NOTICES
		plaque.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		plaque.region_enabled = true
		plaque.region_filter_clip_enabled = true
		plaque.region_rect = Rect2(Vector2(float(notice["look"]) * NOTICE_SIZE.x, 0), NOTICE_SIZE)
		plaque.position = notice["position"]
		_notices.add_child(plaque)
		var text := Label.new()
		text.text = notice["text"]
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		text.add_theme_font_size_override("font_size", 7)
		text.add_theme_color_override("font_color", Color("#4b4a3e"))
		text.add_theme_constant_override("line_spacing", -1)
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plaque.add_child(text)
		text.position = -NOTICE_SIZE / 2.0 + Vector2(2, 0)
		text.size = NOTICE_SIZE - Vector2(4, 2)


func set_outdoors(outdoors: bool) -> void:
	visible = outdoors
	_floor_overlay.visible = outdoors
	_notices.visible = outdoors
	_fireflies.set_outdoors(outdoors)
	set_process(outdoors)
	_refresh_left = 0.0
	if not outdoors:
		_active.clear()
		_drawn_steam = 0
		_drawn_drips = 0
		_drawn_smoke = 0
		for light: PointLight2D in _lights:
			light.enabled = false


func _process(delta: float) -> void:
	_elapsed += delta
	_rain = _weather.rain_intensity()
	_wind = _weather.wind_speed()
	_refresh_left -= delta
	if _refresh_left <= 0.0:
		_refresh_left = REFRESH_SECONDS
		_view = get_canvas_transform().affine_inverse() * get_viewport_rect()
		_update_lights()
		_floor_overlay.queue_redraw()
	queue_redraw()


func _update_lights() -> void:
	var minute: int = _world_clock.get_minutes()
	_night = maxf(1.0 - smoothstep(320.0, 390.0, minute), smoothstep(1035.0, 1125.0, minute))
	_kitchen = smoothstep(995.0, 1030.0, minute) * (1.0 - smoothstep(1295.0, 1350.0, minute))
	var breakfast: float = smoothstep(325.0, 365.0, minute) * (1.0 - smoothstep(510.0, 600.0, minute))
	_cooking = maxf(breakfast, _kitchen)
	_active.clear()
	for fixture: Dictionary in _fixtures:
		var point: Vector2 = fixture["position"]
		if not _view.grow(LIGHT_REACH).has_point(point):
			continue
		var kind: String = fixture["kind"]
		var intensity: float = maxf(_night, smoothstep(0.44, 0.88, _rain) * 0.38)
		if kind == "kitchen":
			intensity = maxf(intensity * 0.22, _kitchen)
		if intensity <= 0.015:
			continue
		var score: float = point.distance_squared_to(_view.get_center())
		if kind != "street":
			score -= 110.0 * 110.0
		var style: Dictionary = FIXTURES[kind]
		_active.append({"position": point, "kind": kind, "color": style["color"],
			"size": style["size"], "energy": intensity * float(style["energy"]), "score": score})
	_active.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["score"] < b["score"])
	_active.resize(mini(_active.size(), LIGHT_LIMIT))
	for index in _lights.size():
		var light: PointLight2D = _lights[index]
		light.enabled = index < _active.size()
		if light.enabled:
			var source: Dictionary = _active[index]
			light.position = source["position"]
			light.color = source["color"]
			light.texture_scale = source["size"]
			light.energy = source["energy"]


func reflected_light(point: Vector2) -> Color:
	var strength := 0.0
	var result := Color.TRANSPARENT
	for source: Dictionary in _active:
		var distance: float = point.distance_to(source["position"])
		var coverage: float = float(source["energy"]) * (1.0 - smoothstep(14.0, 75.0, distance))
		if coverage > strength:
			strength = coverage
			result = source["color"]
			result.a = coverage
	return result


func effect_counts() -> Dictionary:
	return {"lights": _active.size(), "steam": _drawn_steam, "drips": _drawn_drips,
		"fireflies": _fireflies.active_count(), "smoke": _drawn_smoke}


func _draw_shadows() -> void:
	var offset := Vector2(lerpf(3.0, 0.0, _night), 3.0)
	for shadow: Dictionary in _shadows:
		var point: Vector2 = shadow["position"]
		if _view.grow(48.0).has_point(point):
			var half: float = shadow["width"]
			_floor_overlay.draw_rect(Rect2(point + offset - Vector2(half, 1), Vector2(half * 2, 4)), Color(0.12, 0.17, 0.20, 0.19))
			_floor_overlay.draw_rect(Rect2(point + Vector2(-half + 2, 1), Vector2(half * 2 - 4, 2)), Color(0.09, 0.13, 0.14, 0.24))


func _draw() -> void:
	_drawn_steam = 0
	_drawn_drips = 0
	_drawn_smoke = 0
	if not visible:
		return
	for source: Dictionary in _active:
		var point: Vector2 = source["position"]
		var power: float = source["energy"]
		var tint: Color = source["color"]
		tint.a = clampf(power, 0.0, 1.0)
		if source["kind"] == "lantern":
			var swing: float = roundf(sin(_elapsed * 2.5 + point.x) * minf(3.0, absf(_wind) * 0.085))
			var center: Vector2 = point + Vector2(swing, 8)
			draw_line(point, center, Color("#625349"))
			draw_rect(Rect2(center - Vector2(4, 1), Vector2(9, 7)), Color("#a76049"))
			draw_rect(Rect2(center - Vector2(2, 0), Vector2(5, 5)), tint)
			draw_rect(Rect2(center + Vector2(0, 1), Vector2(2, 3)), Color("#fff2c5"))
			draw_line(center + Vector2(1, 6), center + Vector2(1, 9), Color("#b57954"))
		elif source["kind"] != "street":
			draw_rect(Rect2(point - Vector2(3, 1), Vector2(7, 4)), Color("#8d684f"))
			draw_rect(Rect2(point - Vector2(2, 0), Vector2(5, 2)), tint)
	if _kitchen > 0.05:
		for index in _steam.size():
			var point: Vector2 = _steam[index]
			if not _view.grow(26.0).has_point(point):
				continue
			_drawn_steam += 1
			for plume in 3:
				var phase: float = fposmod(_elapsed * 0.61 + index * 0.27 + plume / 3.0, 1.0)
				var drift: float = sin(phase * 6.0 + index) * 2.5 + _wind * phase * 0.37
				var center: Vector2 = (point + Vector2(drift, -phase * 20.0)).round()
				var alpha: float = sin(phase * PI) * (0.54 - _rain * 0.16) * _kitchen
				draw_rect(Rect2(center, Vector2(4 + roundf(phase * 4), 2)), Color(0.97, 0.91, 0.79, alpha))
				draw_rect(Rect2(center + Vector2(2, -2), Vector2(3, 2)), Color(1.0, 0.93, 0.80, alpha * 0.75))
	_draw_kitchen_smoke()
	if _rain > 0.22:
		for index in _drips.size():
			var point: Vector2 = _drips[index]
			if not _view.grow(22.0).has_point(point):
				continue
			_drawn_drips += 1
			var fall: float = fposmod(_elapsed * 2.4 + index * 0.31, 1.0)
			var drop: Vector2 = (point + Vector2(fall * _wind * 0.035, fall * fall * 22.0)).round()
			draw_line(drop - Vector2(0, 3), drop, Color(0.73, 0.87, 0.95, _rain * 0.83))


func _draw_kitchen_smoke() -> void:
	for index in _smoke.size():
		var source: Vector2 = _smoke[index]
		if not _view.grow(58.0).has_point(source):
			continue
		draw_rect(Rect2(source - Vector2(2, 1), Vector2(5, 5)), Color("#666b63"))
		draw_rect(Rect2(source - Vector2(3, 2), Vector2(7, 2)), Color("#929184"))
		if _cooking < 0.04:
			continue
		_drawn_smoke += 1
		for puff in 5:
			var age: float = fposmod(_elapsed * 0.37 + index * 0.31 + puff * 0.2, 1.0)
			var drift: float = sin(index * 1.8 + age * 6.0) * age * 7.0 + _wind * age * 0.58
			var center: Vector2 = (source + Vector2(drift, -age * 42.0)).round()
			var radius: float = roundf(lerpf(3.0, 9.0, age))
			var opacity: float = sin(age * PI) * _cooking * (0.76 - _rain * 0.24)
			draw_rect(Rect2(center - Vector2(radius, 1), Vector2(radius * 2 + 1, 4)), Color(0.63, 0.65, 0.66, opacity))
			draw_rect(Rect2(center - Vector2(radius - 2, 4), Vector2(radius * 2 - 2, 5)), Color(0.91, 0.88, 0.82, opacity * 0.83))
			draw_rect(Rect2(center - Vector2(radius - 4, 5), Vector2(radius * 2 - 5, 1)), Color(0.96, 0.92, 0.86, opacity * 0.65))


func _make_glow() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.add_point(0.45, Color(1.0, 1.0, 1.0, 0.34))
	gradient.set_color(2, Color(1.0, 1.0, 1.0, 0.0))
	var texture := GradientTexture2D.new()
	texture.width = 168
	texture.height = 168
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.gradient = gradient
	return texture
