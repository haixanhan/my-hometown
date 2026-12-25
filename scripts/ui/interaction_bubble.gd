extends Node2D

const STEP_SECONDS: float = 0.17
const INK := Color("#253d3a")
const PAPER := Color("#fff0ce")
const IDLE_DOT := Color("#9a9f87")
const LIVE_DOT := Color("#3b655c")

var _elapsed: float
var _step: int
var marker_clearance := 0:
	set(value):
		if marker_clearance != value:
			marker_clearance = value
			queue_redraw()


func set_active(active: bool) -> void:
	if not active:
		marker_clearance = 0
	if active and not visible:
		_step = 0
		_elapsed = 0.0
		queue_redraw()
	visible = active
	set_process(active)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed < STEP_SECONDS:
		return
	_elapsed = fposmod(_elapsed, STEP_SECONDS)
	_step = (_step + 1) % 4
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.UP * marker_clearance)
	draw_rect(Rect2(-9, -11, 18, 11), INK)
	draw_rect(Rect2(-10, -9, 20, 7), INK)
	draw_colored_polygon(PackedVector2Array([Vector2(-4, -1), Vector2(-1, 4), Vector2(4, -1)]), INK)
	draw_rect(Rect2(-8, -10, 16, 9), PAPER)
	draw_rect(Rect2(-9, -8, 18, 5), PAPER)
	draw_rect(Rect2(-3, -2, 5, 2), PAPER)
	draw_rect(Rect2(-2, 0, 2, 2), PAPER)
	for dot in range(3):
		var bright: bool = _step == dot
		var point := Vector2(-6 + 5 * dot, -7 if bright else -6)
		draw_rect(Rect2(point, Vector2(3, 3)), LIVE_DOT if bright else IDLE_DOT)
