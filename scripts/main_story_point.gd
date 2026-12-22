extends "res://scripts/quest_scene_point.gd"

const STORY_CAST: Texture2D = preload("res://assets/characters/residents/story.png")
const STORY_ROWS := {"ba_hai": 1, "electric_box": 2, "children": 3, "drum_boy": 4, "market_bench": 5}
const CHU_BAY: SpriteFrames = preload("res://assets/characters/residents/chu_bay_frames.tres")
const RESIDENTS := {"invite_lan": "NPC_CoLan", "invite_sau": "NPC_BaSau", "invite_mai": "NPC_CoMai", "alley": "NPC_BacTu"}
const GUESTS := {
	"invite_lan": preload("res://assets/characters/residents/co_lan_frames.tres"),
	"invite_sau": preload("res://assets/characters/residents/ba_sau_frames.tres"),
	"invite_mai": preload("res://assets/characters/residents/co_mai_frames.tres"),
	"alley": preload("res://assets/characters/residents/bac_tu_frames.tres"),
}
const CO_MAN: SpriteFrames = preload("res://assets/characters/residents/co_man_frames.tres")

var festival_theme: String = ""
var station_layout: String = ""
var market_basket: bool = false
var bread_basket: bool = false
var table_placed: bool = false:
	set(value):
		if table_placed != value:
			table_placed = value
			queue_redraw()
var _invited: Array[String] = []
var _guests: Dictionary[String, AnimatedSprite2D] = {}
var _sample_count: int = 0
var _market_sign: String = ""
var yard_layout := false:
	set(value):
		if yard_layout != value:
			yard_layout = value
			queue_redraw()


func configure(point_id: String, entry: Array, player: CharacterBody2D, interaction: Node) -> void:
	super.configure(point_id, entry, player, interaction)
	if point_id == "festival":
		_add_guests()
	if kind == "co_man" or point_id == "chu_bay":
		var sprite := AnimatedSprite2D.new()
		sprite.sprite_frames = CO_MAN if kind == "co_man" else CHU_BAY
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.position.y = -14
		add_child(sprite)
		sprite.play(&"idle_left")
		return
	if kind != "tuan" and not STORY_ROWS.has(point_id):
		return
	var row: int = STORY_ROWS.get(point_id, 0)
	var frames := SpriteFrames.new()
	frames.set_animation_speed(&"default", 1.0)
	for frame: int in 2:
		var cell := AtlasTexture.new()
		cell.atlas = STORY_CAST
		cell.region = Rect2(frame * 40, row * 40, 40, 40)
		cell.filter_clip = true
		frames.add_frame(&"default", cell, 3.1 if frame == 0 else 0.16)
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = Vector2(0, -14) if kind == "tuan" else Vector2(4, -15)
	add_child(sprite)
	sprite.play()


func _add_guests() -> void:
	for guest: String in GUESTS:
		var sprite := AnimatedSprite2D.new()
		sprite.sprite_frames = GUESTS[guest]
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.hide()
		add_child(sprite)
		_guests[guest] = sprite
	arrange_guests({})


func arrange_guests(seats: Dictionary) -> void:
	y_sort_enabled = not seats.is_empty()
	var original: Array[Vector2] = [Vector2(-30, -12), Vector2(25, -10), Vector2(-21, 3), Vector2(28, 6)]
	for index in GUESTS.size():
		var key: String = GUESTS.keys()[index]
		var sprite: AnimatedSprite2D = _guests[key]
		sprite.position = to_local(seats[key]) if seats.has(key) else original[index]
		sprite.offset.y = -14 if seats.has(key) else 0
		if sprite.visible:
			sprite.play(&"idle_left" if sprite.position.x > 0 else &"idle_right")


func set_festival(theme: String, invited: Array[String], market: bool, bread: bool) -> void:
	if festival_theme != theme or market_basket != market or bread_basket != bread:
		festival_theme = theme
		market_basket = market
		bread_basket = bread
		queue_redraw()
	_invited.assign(invited)
	refresh_guests()


func refresh_guests() -> void:
	var residents := get_tree().get_nodes_in_group("area_npc")
	for id: String in _guests:
		var guest: AnimatedSprite2D = _guests[id]
		var attending: bool = _invited.has(id)
		if attending:
			for resident in residents:
				if resident.name == RESIDENTS[id] and resident.is_visible_in_tree():
					attending = false
					break
		guest.visible = attending
		if attending and not guest.is_playing():
			var direction: StringName = &"idle_left" if guest.position.x > 0 else &"idle_right"
			guest.play(direction)
			guest.speed_scale = 0.87 + GUESTS.keys().find(id) * 0.11
		elif not attending:
			guest.stop()


func set_station(layout: String) -> void:
	if station_layout != layout:
		station_layout = layout
		queue_redraw()


func set_market_display(samples: int, sign_type: String) -> void:
	if samples == _sample_count and sign_type == _market_sign:
		return
	_sample_count = samples
	_market_sign = sign_type
	queue_redraw()


func _draw() -> void:
	if yard_layout:
		_draw_action_marker()
		return
	super._draw()
	match id:
		"lantern_box":
			draw_rect(Rect2(-12, -10, 24, 10), Color("#8b684f"))
			draw_line(Vector2(-7, -17), Vector2(0, -25), GOLD, 2.0)
			draw_line(Vector2(0, -25), Vector2(7, -17), GOLD, 2.0)
			draw_line(Vector2(7, -17), Vector2(-6, -22), GOLD, 2.0)
			draw_line(Vector2(-6, -22), Vector2(6, -22), GOLD, 2.0)
			draw_line(Vector2(6, -22), Vector2(-7, -17), GOLD, 2.0)
		"co_man":
			draw_rect(Rect2(-18, -10, 36, 8), Color("#7d5a46"))
			draw_circle(Vector2(-8, -13), 5.0, Color("#d5a96f"))
			draw_rect(Rect2(2, -17, 11, 7), Color("#79a291"))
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
		"flags", "food", "game":
			if variant:
				_draw_station()
	if id == "shared_yard":
		draw_rect(Rect2(-19, -7, 38, 10), Color("#2b3d3866"))
		if table_placed:
			draw_rect(Rect2(-17, -16, 34, 12), Color("#9b634b"))
			draw_rect(Rect2(-14, -15, 28, 7), Color("#d6b383"))
			for x: int in [-14, 10]:
				draw_rect(Rect2(x, -4, 4, 6), Color("#6a4c3f"))
			if variant:
				draw_rect(Rect2(-10, -16, 20, 11), Color("#f2db9d"))
				draw_rect(Rect2(-10, -8, 20, 2), Color("#bc605b"))
				draw_circle(Vector2(-4, -13), 3.0, Color("#55766f"))
				draw_rect(Rect2(3, -14, 3, 3), Color("#9b634b"))
				for x: int in [-10, 4]:
					draw_rect(Rect2(x, -2, 7, 6), Color("#6a4c3f"))
					draw_rect(Rect2(x, -3, 7, 4), Color("#ceab79"))
		else:
			draw_rect(Rect2(-16, -6, 19, 5), Color("#706151"))
			draw_rect(Rect2(4, -9, 11, 6), Color("#826c54"))
			draw_line(Vector2(-12, -5), Vector2(13, -8), Color("#aa8664"), 2.0)
	if id == "festival" and variant:
		draw_rect(Rect2(-20, -14, 40, 4), Color("#79a779"))
		draw_rect(Rect2(-12, -18, 24, 4), Color("#ceab79"))
		for x: int in [-8, 0, 8]:
			draw_circle(Vector2(x, -17), 2.0, Color("#f2db9d"))
		draw_rect(Rect2(-24, -4, 48, 12), Color("#55766f"))
		draw_rect(Rect2(-20, -1, 40, 6), Color("#bf9770"))
		for x: int in [-20, -10, 0, 10, 20]:
			draw_arc(Vector2(x, 2), 4.0, 0.0, PI, 6, Color("#f6d5a1"))
		if market_basket:
			_draw_basket(-14, false)
		if bread_basket:
			_draw_basket(14, true)


func _draw_food() -> void:
	draw_rect(Rect2(-18, -16, 36, 6), Color("#f2db9d"))
	if station_layout == "tea":
		draw_circle(Vector2(-6, -20), 5, Color("#55766f"))
		draw_rect(Rect2(-9, -26, 6, 2), GOLD)
		for x: int in [2, 9]:
			draw_rect(Rect2(x, -19, 5, 4), Color("#fff0d8"))
			draw_rect(Rect2(x, -19, 5, 1), WOOD)
	else:
		for x: int in [-14, -4, 6]:
			draw_rect(Rect2(x, -18, 9, 4), Color("#628758"))
			draw_rect(Rect2(x + 1, -21, 7, 4), Color("#efd49a"))
			draw_rect(Rect2(x + 3, -22, 3, 1), Color("#fff0d8"))


func _draw_station() -> void:
	match id:
		"food":
			_draw_food()
		"flags":
			var leaf: bool = station_layout == "leaf"
			for x: int in [-16, 15]:
				draw_rect(Rect2(x, -32, 2, 33), WOOD)
			draw_line(Vector2(-15, -32), Vector2(16, -32), DARK)
			for i: int in 4:
				var x: int = i * 8 - 15
				var color := Color("#648d75") if leaf else Color("#bc605b")
				if i % 2 == 1:
					color = Color("#fff0d8") if leaf else GOLD
				draw_colored_polygon(PackedVector2Array([Vector2(x, -31), Vector2(x + 7, -31), Vector2(x + 3, -22)]), color)
		"game":
			draw_rect(Rect2(-16, -17, 32, 12), Color("#55766f"))
			for x: int in [-12, -6, 0, 6, 12]:
				draw_rect(Rect2(x - 2, -15, 5, 8), Color("#bf9770"))
				draw_circle(Vector2(x, -13), 1, Color("#fff0d8"))
				draw_circle(Vector2(x, -9), 1, DARK)


func _draw_basket(x: int, bread: bool) -> void:
	draw_rect(Rect2(x - 6, -19, 12, 6), WOOD)
	for offset: int in [-4, 0, 4]:
		if bread:
			draw_rect(Rect2(x + offset - 1, -24, 3, 7), Color("#f2db9d"))
			draw_rect(Rect2(x + offset - 1, -22, 2, 1), WOOD)
		else:
			draw_circle(Vector2(x + offset, -20), 3, Color("#89a75d") if offset else Color("#d67a54"))
	draw_rect(Rect2(x - 6, -18, 12, 2), GOLD)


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
