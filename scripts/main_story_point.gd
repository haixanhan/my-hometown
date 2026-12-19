extends "res://scripts/quest_scene_point.gd"

const TUAN: Texture2D = preload("res://assets/characters/cast/tuan_story.png")
const MARKET_VISITORS: Texture2D = preload("res://assets/characters/cast/market_visitors.png")
const GUESTS := {
	"invite_lan": preload("res://assets/characters/cast/co_lan_frames.tres"),
	"invite_sau": preload("res://assets/characters/cast/ba_sau_frames.tres"),
	"invite_mai": preload("res://assets/characters/cast/co_mai_frames.tres"),
	"alley": preload("res://assets/characters/cast/bac_tu_frames.tres"),
}

var festival_theme: String = ""
var _guests: Dictionary[String, AnimatedSprite2D] = {}
var _sample_count: int = 0
var _market_sign: String = ""


func configure(point_id: String, entry: Array, player: CharacterBody2D, interaction: Node) -> void:
	super.configure(point_id, entry, player, interaction)
	if point_id == "festival":
		_add_guests()
	if kind == "guest":
		var visitor := Sprite2D.new()
		visitor.texture = MARKET_VISITORS
		visitor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		visitor.region_enabled = true
		visitor.region_rect = Rect2(0, 160, 40, 40)
		visitor.position = Vector2(4, -15)
		add_child(visitor)
	if kind != "tuan":
		return
	var frames := SpriteFrames.new()
	frames.set_animation_speed(&"default", 1.0)
	for frame: int in 2:
		var cell := AtlasTexture.new()
		cell.atlas = TUAN
		cell.region = Rect2(frame * 40, 0, 40, 40)
		frames.add_frame(&"default", cell, 3.1 if frame == 0 else 0.16)
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position.y = -14
	add_child(sprite)
	sprite.play()


func _add_guests() -> void:
	var spots: Array[Vector2] = [Vector2(-30, -12), Vector2(25, -10), Vector2(-21, 3), Vector2(28, 6)]
	for guest: String in GUESTS:
		var sprite := AnimatedSprite2D.new()
		sprite.sprite_frames = GUESTS[guest]
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.position = spots[_guests.size()]
		sprite.hide()
		add_child(sprite)
		_guests[guest] = sprite


func set_guests(invited: Array[String]) -> void:
	for id: String in _guests:
		var guest: AnimatedSprite2D = _guests[id]
		var attending: bool = invited.has(id)
		guest.visible = attending
		if attending and not guest.is_playing():
			var direction: StringName = &"idle_left" if guest.position.x > 0 else &"idle_right"
			guest.play(direction)
		elif not attending:
			guest.stop()


func set_market_display(samples: int, sign_type: String) -> void:
	if samples == _sample_count and sign_type == _market_sign:
		return
	_sample_count = samples
	_market_sign = sign_type
	queue_redraw()


func _draw() -> void:
	super._draw()
	match id:
		"market_desk":
			_draw_market_counter()
		"market_bench":
			draw_rect(Rect2(-13, -7, 25, 8), Color("#554c3d"))
			draw_rect(Rect2(-13, -7, 25, 3), Color("#b28460"))
		"market_leaves":
			for x: int in [-8, -3, 2]:
				draw_rect(Rect2(x, -18, 6, 3), Color("#71975c"))
		"market_steamer":
			draw_rect(Rect2(-9, -21, 18, 6), Color("#bc935f"))
			draw_rect(Rect2(-7, -22, 14, 2), Color("#ead39b"))
		"greens", "fish", "dry":
			if variant:
				_draw_repaired_stall()
	if id == "shared_yard":
		draw_rect(Rect2(-19, -7, 38, 10), Color("#2b3d3866"))
		if variant:
			draw_rect(Rect2(-17, -16, 34, 12), Color("#9b634b"))
			draw_rect(Rect2(-14, -15, 28, 7), Color("#d6b383"))
			for x: int in [-14, 10]:
				draw_rect(Rect2(x, -4, 4, 6), Color("#6a4c3f"))
			draw_circle(Vector2(-6, -12), 2.5, Color("#748d74"))
		else:
			draw_rect(Rect2(-16, -6, 19, 5), Color("#706151"))
			draw_rect(Rect2(4, -9, 11, 6), Color("#826c54"))
			draw_line(Vector2(-12, -5), Vector2(13, -8), Color("#aa8664"), 2.0)
	if id == "festival" and variant:
		if festival_theme == "kitchen":
			draw_rect(Rect2(-20, -14, 40, 4), Color("#79a779"))
			draw_rect(Rect2(-12, -18, 24, 4), Color("#ceab79"))
			for x: int in [-8, 0, 8]:
				draw_circle(Vector2(x, -17), 2.0, Color("#f2db9d"))
		else:
			draw_rect(Rect2(-24, -4, 48, 12), Color("#55766f"))
			draw_rect(Rect2(-20, -1, 40, 6), Color("#bf9770"))
			for x: int in [-20, -10, 0, 10, 20]:
				draw_arc(Vector2(x, 2), 4.0, 0.0, PI, 6, Color("#f6d5a1"))


func _draw_market_counter() -> void:
	for sample: int in _sample_count:
		var x: int = -10 + sample * 7
		draw_rect(Rect2(x, -17, 6, 3), Color("#628758"))
		draw_rect(Rect2(x + 1, -19, 4, 2), Color("#efd49a"))
	if not _market_sign.is_empty():
		var paint := Color("#a85441") if _market_sign == "memo" else Color("#426a5b")
		draw_rect(Rect2(-12, -11, 24, 5), paint)
		draw_line(Vector2(-8, -9), Vector2(8, -9), Color("#ecd89c"))


func _draw_repaired_stall() -> void:
	match id:
		"greens":
			draw_rect(Rect2(-8, -17, 16, 4), Color("#a17b4f"))
			draw_rect(Rect2(-7, -20, 14, 4), Color("#698956"))
			draw_line(Vector2(-6, -20), Vector2(4, -20), Color("#a9b16c"))
		"fish":
			draw_rect(Rect2(-8, -20, 16, 2), Color("#c7cccc"))
			draw_rect(Rect2(-3, -18, 6, 3), Color("#6c8582"))
		"dry":
			draw_rect(Rect2(-8, -22, 16, 7), Color("#ded0a2"))
			draw_line(Vector2(-5, -19), Vector2(5, -19), Color("#78634d"))
