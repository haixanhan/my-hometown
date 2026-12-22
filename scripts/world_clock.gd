extends Node

signal minute_changed(minute: int)

const LIFE = preload("res://scripts/life_state.gd")
const START_MINUTES: int = 7 * 60
const MINUTES_PER_REAL_SECOND: float = 1.0
const MINUTES_PER_DAY: int = 24 * 60
const INDOOR_LIGHT := Color("#fff7ea")
const LIGHTING_TIMES: Array[int] = [
	0,
	5 * 60,
	7 * 60,
	9 * 60,
	12 * 60,
	15 * 60,
	17 * 60 + 30,
	19 * 60,
	21 * 60,
	MINUTES_PER_DAY
]
const LIGHTING_COLORS: Array[Color] = [
	Color("#4e5686"),
	Color("#77769c"),
	Color("#ffe7c5"),
	Color("#fff7e6"),
	Color(1.0, 1.0, 1.0),
	Color("#fff6e6"),
	Color("#ffcc99"),
	Color("#565f9a"),
	Color("#495286"),
	Color("#4e5686")
]

@onready var time_label: Label = \
	get_node("../UI/ScreenUI/TimeHUD/TimeLabel")
@onready var weather_icon: TextureRect = \
	get_node_or_null("../UI/ScreenUI/TimeHUD/WeatherIcon") as TextureRect
@onready var world_lighting: CanvasModulate = \
	get_node("../WorldLighting")
@onready var dialogue_manager: Node = get_node("../UI")
@onready var inventory_ui: Node = get_node("../UI/ScreenUI")
@onready var shop_ui: Node = get_node("../UI/ScreenUI/ShopWindow")

var _minutes: int = START_MINUTES
var _day: int = 1
var _elapsed_seconds: float = 0.0
var weather_cloud_cover: float = 0.0
var _indoors: bool = false
var _world_map_open: bool = false
var _activity_open: bool = false
var _weather_icon_frame := -1


func _ready() -> void:
	if weather_icon != null:
		weather_icon.texture = weather_icon.texture.duplicate()
	_update_clock_display()


func _process(delta: float) -> void:
	if _is_time_paused():
		return

	_elapsed_seconds += delta * MINUTES_PER_REAL_SECOND
	while _elapsed_seconds >= 1.0:
		_elapsed_seconds -= 1.0
		_minutes = (_minutes + 1) % MINUTES_PER_DAY
		if _minutes == 0:
			_day = mini(_day + 1, LIFE.MAX_DAY)
		_update_time_label()
		minute_changed.emit(_minutes)

	_update_lighting(float(_minutes) + _elapsed_seconds)


func get_minutes() -> int:
	return _minutes


var _festival_light := -1.0


func preview_festival_light(minute: float) -> void:
	_festival_light = minute
	_update_lighting(lighting_minutes())


func lighting_minutes() -> float:
	if _festival_light >= 0:
		return _festival_light
	return float(_minutes) + _elapsed_seconds


func sunlight() -> float:
	return smoothstep(325, 415, lighting_minutes()) * (1.0 - smoothstep(1050, 1135, lighting_minutes()))


func shadow_reach() -> float:
	var low_sun := smoothstep(930, 1060, _minutes)
	return roundf(14.0 + absf(_minutes - 720.0) * 0.055 + 14.0 * low_sun)


func get_day() -> int:
	return _day


func restore_day(day: int) -> void:
	_day = clampi(day, 1, LIFE.MAX_DAY)


func start_next_day() -> void:
	restore_day(_day + 1)
	restore_minutes(START_MINUTES)


func set_activity_open(value: bool) -> void:
	_activity_open = value


func set_indoors(value: bool) -> void:
	_indoors = value
	_update_lighting(float(_minutes) + _elapsed_seconds)


func set_weather_cloud_cover(value: float) -> void:
	if not is_equal_approx(weather_cloud_cover, value):
		weather_cloud_cover = value
		_update_lighting(float(_minutes) + _elapsed_seconds)


func set_world_map_open(value: bool) -> void:
	_world_map_open = value


func restore_minutes(saved_minutes: Variant) -> bool:
	var value_type: int = typeof(saved_minutes)
	if value_type != TYPE_INT and value_type != TYPE_FLOAT:
		push_warning("Cannot restore game time: value is not numeric.")
		return false

	var numeric_minutes: float = float(saved_minutes)
	if (
		not is_finite(numeric_minutes)
		or numeric_minutes != floorf(numeric_minutes)
		or numeric_minutes < 0.0
		or numeric_minutes >= float(MINUTES_PER_DAY)
	):
		push_warning("Cannot restore game time: value is invalid.")
		return false

	_minutes = int(numeric_minutes)
	_elapsed_seconds = 0.0
	_update_clock_display()
	minute_changed.emit(_minutes)
	return true


func _is_time_paused() -> bool:
	return (
		_world_map_open or _activity_open or bool(dialogue_manager.get("dialogue_active"))
		or bool(inventory_ui.call("is_inventory_open"))
		or bool(shop_ui.get("_is_open"))
	)


func _update_clock_display() -> void:
	_update_time_label()
	_update_lighting(float(_minutes))


func _update_lighting(time_minutes: float) -> void:
	_update_weather_icon(time_minutes)
	if _indoors:
		world_lighting.color = INDOOR_LIGHT
		return
	var sky := _get_lighting_color(time_minutes)
	# Cloud cover scatters the low sun and reduces its orange cast.
	var overcast := Color("#505785").lerp(Color("#adbfd2"), smoothstep(0.35, 0.92, sky.g))
	world_lighting.color = sky.lerp(overcast, weather_cloud_cover)


func _update_weather_icon(time_minutes: float) -> void:
	if weather_icon == null:
		return
	var frame := 0
	if weather_cloud_cover >= 0.35:
		frame = 2
	elif time_minutes < 360.0 or time_minutes >= 1110.0:
		frame = 1
	if frame == _weather_icon_frame:
		return
	_weather_icon_frame = frame
	var icon: AtlasTexture = weather_icon.texture
	icon.region = Rect2(frame * 12, 0, 12, 12)


func _update_time_label() -> void:
	var hours: int = _minutes / 60
	var minutes: int = _minutes % 60
	time_label.text = "Ngày %d  ·  %02d:%02d" % [_day, hours, minutes]
	time_label.tooltip_text = time_label.text


func _get_lighting_color(time_minutes: float) -> Color:
	for index in range(LIGHTING_TIMES.size() - 1):
		var start_time: float = float(LIGHTING_TIMES[index])
		var end_time: float = float(LIGHTING_TIMES[index + 1])
		if time_minutes < start_time or time_minutes > end_time:
			continue

		var duration: float = float(end_time - start_time)
		var progress: float = 0.0
		if duration > 0.0:
			progress = (time_minutes - start_time) / duration
		progress = smoothstep(0.0, 1.0, progress)
		return LIGHTING_COLORS[index].lerp(
			LIGHTING_COLORS[index + 1],
			progress
		)

	return LIGHTING_COLORS[0]
