extends Node2D
## Unshaded glass and enamel. Ground illumination stays in AreaStreetDetails' pool.

const POST: Texture2D = preload("res://assets/lighting/promenade.png")
const GLASS: Texture2D = preload("res://assets/lighting/electric_glass.png")
const BOXES: Texture2D = preload("res://assets/lighting/lightboxes.png")
const AMBER := Color("#ffb16a")
const JADE := Color("#85e5c5")
const SIGN_COLORS := {
	"BÁNH MÌ CÔ LAN": AMBER, "TẠP HÓA CÔ HOA": JADE, "TIỆM HOA ĐẦU NGÕ": AMBER,
	"PHỞ GIA TRUYỀN · BÁC NĂM": AMBER, "TRÀ ĐÁ · SÂN CHUNG": JADE,
	"CHỢ KHU PHỐ": JADE, "KHU ĂN UỐNG": AMBER, "TRÁI CÂY MIỆT VƯỜN": AMBER,
	"CÁ TƯƠI CHÚ BẢY": JADE, "HÀNG KHÔ · CÂN LẺ": AMBER,
	"HIỆU SÁCH": JADE, "SỬA ĐIỆN": AMBER, "CÀ PHÊ VỈA HÈ": JADE,
	"BẾN XE KHU PHỐ": JADE, "GỬI HÀNG": AMBER, "TẠP HÓA BẾN XE": AMBER,
}

var _posts: Array[Vector2] = []
var _globes: Dictionary[Vector2, bool] = {}
var _bulbs: Array[Vector2] = []
var _signs: Array[Dictionary] = []
var _view: Rect2
var _night := 0.0
var _power := 0.0


func install(fixtures: Array[Dictionary], emission: Material) -> void:
	name = "ElectricLighting"
	material = emission
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for fixture in fixtures:
		if fixture.kind in ["post", "globe"]:
			_posts.append(fixture.position)
			if fixture.kind == "globe":
				_globes[fixture.position] = true
			fixture.position -= Vector2(0, _height(fixture.position))
			fixture.kind = "lamp"
		elif fixture.kind == "lamp":
			_bulbs.append(fixture.position)
	var poles := Node2D.new()
	poles.name = "PromenadePosts"
	poles.z_as_relative = false
	poles.z_index = -1
	poles.draw.connect(_draw_posts.bind(poles))
	add_child(poles)


func register_sign(label: Label, center: Vector2, fixtures: Array[Dictionary]) -> void:
	if not SIGN_COLORS.has(label.text):
		return
	var color: Color = SIGN_COLORS[label.text]
	_signs.append({"label": label, "center": center, "color": color})
	# Porches and kitchens already cast light on some shop fronts.
	for fixture in fixtures:
		if center.distance_squared_to(fixture.position) < 48.0 * 48.0:
			return
	fixtures.append({"position": center, "kind": "lightbox", "color": color})


func refresh(view: Rect2, night: float, power: float) -> void:
	_view = view.grow(100)
	_night = night
	_power = power
	queue_redraw()


func _height(foot: Vector2) -> int:
	return 41 if _globes.has(foot) else 48


func _draw_posts(canvas: Node2D) -> void:
	for foot in _posts:
		var x := 32 if _globes.has(foot) else 0
		canvas.draw_texture_rect_region(POST, Rect2(foot - Vector2(16, 60), Vector2(32, 64)),
			Rect2(x, 0, 32, 64))


func _draw() -> void:
	if _power > 0.0:
		var tint := Color(1, 1, 1, _power)
		for point in _bulbs:
			if _view.has_point(point):
				draw_texture_rect_region(GLASS, Rect2(point-Vector2(32, 32), Vector2(64, 64)),
					Rect2(0, 0, 64, 64), tint)
		for foot in _posts:
			if _view.has_point(foot):
				var x := 128 if _globes.has(foot) else 64
				draw_texture_rect_region(GLASS, Rect2(foot-Vector2(32, 32+_height(foot)), Vector2(64, 64)),
					Rect2(x, 0, 64, 64), tint)
	if _night > 0.0:
		for sign in _signs:
			if _view.has_point(sign.center):
				_draw_box(sign.label, sign.center, sign.color)


func _draw_box(label: Label, center: Vector2, color: Color) -> void:
	var font := label.get_theme_font("font")
	var size := label.get_theme_font_size("font_size")
	var width := ceili(font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	var half := ceili(width * 0.5) + 7
	var row := 48 if color == JADE else 0
	var tint := Color(1, 1, 1, _night)
	# Keep the two brass end caps intact, stretching only the flat centre.
	var start := center - Vector2(half+12, 24)
	var middle := 2*half-16
	draw_texture_rect_region(BOXES, Rect2(start, Vector2(20, 48)), Rect2(0, row, 20, 48), tint)
	draw_texture_rect_region(BOXES, Rect2(start+Vector2(20, 0), Vector2(middle, 48)), Rect2(20, row, 24, 48), tint)
	draw_texture_rect_region(BOXES, Rect2(start+Vector2(20+middle, 0), Vector2(20, 48)), Rect2(44, row, 20, 48), tint)
	var baseline := roundf((font.get_ascent(size) - font.get_descent(size)) * 0.5)
	draw_string(font, center + Vector2(-floorf(width*0.5), baseline), label.text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(1.0, 0.96, 0.79, _night))
