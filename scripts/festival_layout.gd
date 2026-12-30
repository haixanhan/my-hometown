extends Node2D
## Neighborhood pixels. All physics and interaction stay on the story points.
const SHEET: Texture2D = preload("res://assets/festival/festival.png")
const ATLAS: JSON = preload("res://assets/festival/festival.json")
const POINT = preload("res://scripts/main_story_point.gd")
const LIGHTING = preload("res://scripts/festival_lighting.gd")
const YARD_POINTS := ["festival", "shared_yard", "game", "flags", "food"]
const SEATS := {
	"invite_lan": Vector2(382, 581), "invite_sau": Vector2(537, 597),
	"invite_mai": Vector2(514, 586), "alley": Vector2(348, 620),
}
const PHOTO := {
	"invite_lan": Vector2(408, 595), "invite_sau": Vector2(514, 593),
	"invite_mai": Vector2(540, 598), "alley": Vector2(375, 596),
}
const PARADE := [Vector2(370, 602), Vector2(405, 602), Vector2(447, 606), Vector2(489, 606), Vector2(539, 607)]
const RING := preload("res://scripts/festival_performance.gd").DRUM_CENTER
const PHOTO_SPOT := Vector2(464, 594)
var _choices: Array = []
var _lit := CanvasItemMaterial.new()
var phase := ""
var vendor: AnimatedSprite2D
var tier := -1
var program := -1
var set_lanterns: Callable
var reduced := OS.get_cmdline_user_args().has("--reduced-fx")
var lighting: LIGHTING
const SHOW = preload("res://scripts/festival_performance.gd")
var show: SHOW
var clock: Node
var pho: RefCounted
var hanging: Array[Sprite2D] = []


func _init() -> void:
	name = "FestivalLayout"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	y_sort_enabled = true
	_lit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED


static func decoration_tier(score: int) -> int:
	return 2 if score >= 6 else (1 if score > 0 else 0)


func present(points: Dictionary, scene: String, score: int, show_program: int = -1) -> void:
	var level := decoration_tier(score)
	var host: POINT = points["festival"]
	var choices := [points["flags"].station_layout, points["food"].station_layout,
		points["flags"].variant, points["food"].variant, points["game"].variant,
		host.market_basket, host.bread_basket, reduced]
	if phase == scene and tier == level and choices == _choices and program == show_program:
		return
	hanging.clear()
	_choices = choices
	phase = scene
	program = show_program
	tier = level
	for child in get_children():
		child.free()
	var active := phase != "" and phase != "before"
	visible = active
	for id: String in YARD_POINTS:
		points[id].yard_layout = active
	var seats: Dictionary[String, Vector2] = {}
	if active:
		var arrangement := PHOTO if phase == "group_photo" else SEATS
		for id: String in arrangement:
			seats[id] = to_global(arrangement[id])
	if phase == "banquet":
		seats["invite_sau"] = to_global(Vector2(477, 561))
		seats["invite_mai"] = to_global(Vector2(555, 568))
		seats["alley"] = to_global(Vector2(352, 578))
	if phase == "after_party":
		seats["invite_sau"] = to_global(Vector2(450, 571))
	host.arrange_guests(seats)
	host._guests.invite_sau.material = null
	if phase in ["group_photo", "watch_sky"]:
		for guest: AnimatedSprite2D in host._guests.values():
			if guest.visible:
				guest.play(&"idle_down" if phase == "group_photo" else &"idle_up")
	show = null
	lighting = null
	if active and phase != "preparation":
		lighting = LIGHTING.new()
		add_child(lighting)
		lighting.configure(tier, reduced, phase == "after_party")
	else:
		set_lanterns.call(null)
	if not active:
		return
	if pho != null and pho.flags.has("festival") and phase in ["sunset", "banquet", "group_photo", "after_party"]:
		var nam := preload("res://scripts/pho_art.gd").new()
		nam.name = "BacNam"
		nam.photo = phase == "group_photo"
		nam.position = Vector2(491,620) if nam.photo else Vector2(530,581)
		nam.z_index = 3
		nam.process_mode = Node.PROCESS_MODE_ALWAYS
		nam.material = _lit
		add_child(nam)
	_gate()
	_stations(points)
	if phase == "preparation":
		_piece("chair", 581, 589)
		_piece("market_basket", 607, 587)
		_piece("toys", 328, 589)
		if points.flags.variant:
			_young_helper(3, Vector2(344, 574))
		if points.game.variant:
			_young_helper(4, Vector2(417, 584))
		if points.food.variant and QuestManager.festival.pending_step("fest_13").is_empty():
			_actor(POINT.CO_MAN, 517, 567)
		return
	_canopies()
	if phase == "after_party":
		_piece("chair", 590, 581)
		_piece("chair", 450, 570)
		_piece("board", 399, 571)
		_add_show(points)
		set_lanterns.call(lighting)
		return
	_piece("cake_cart", 593, 583)
	_piece("toys", 307, 599)
	_piece("stand", 526, 579)
	_piece("fruit", 526, 580, false, -8)
	var dining := phase in ["banquet", "group_photo"]
	vendor = _actor(POINT.CO_MAN, 509 if dining else 584, 561 if dining else 601)
	vendor.visible = not points.has("co_man") or not points.co_man.is_visible_in_tree()
	if phase == "watch_sky":
		vendor.play(&"idle_up")
	if phase == "banquet":
		vendor.material = _lit
		host._guests.invite_sau.material = _lit
	if tier >= 1:
		_piece("stand", 456, 580)
		_piece("pomelo_pup", 456, 581, false, -8)
		if not dining:
			_piece("tea_table", 619, 611)
			_piece("tray", 619, 612, false, -15)
	if tier >= 2:
		_piece("earth_mask", 345, 576)
		_piece("pinwheel", 357, 580)
		if not dining:
			_piece("pinwheel", 600, 611, false, -12)
	if host.market_basket:
		_piece("market_basket", 525, 602)
	if host.bread_basket:
		_piece("bread_basket", 636 if dining else 609, 588 if dining else 614)
	if dining:
		_piece("sweet_soup", 491, 586, false, -14)
		if QuestManager.festival.did("fest_13"):
			_piece("stand", 544, 589)
			_piece("fruit" if QuestManager.festival.response("potluck") == "mai" else "baked", 544, 590, false, -8)
	_add_show(points)
	set_lanterns.call(lighting)


func _add_show(points: Dictionary) -> void:
	show = SHOW.new()
	show.position.y = 604
	show.material = _lit
	add_child(show)
	show.setup(self, points)


func _gate() -> void:
	_piece("gate", 321, 593)
	if phase == "preparation":
		return
	_piece("plaque", 321, 550, true)
	var label := Label.new()
	label.name = "GateTitle"
	add_child(label)
	label.text = "Đêm hội trăng rằm"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 9)
	label.add_theme_color_override("font_color", Color("#fff0c2"))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.material = _lit
	label.z_index = 2
	label.reset_size()
	label.position = (Vector2(321, 539) - label.size * 0.5).round()
	for x in [291, 351]:
		_piece("red", x, 570, true)
	_piece("star_ring", 321, 532, true)


func _stations(points: Dictionary) -> void:
	var flags: POINT = points["flags"]
	if flags.variant:
		var strand := "flags_leaf" if flags.station_layout == "leaf" else "flags_sun"
		_piece(strand, 405, 535, true)
		_piece(strand, 321, 572 if phase == "preparation" else 565, true)
	_piece("chair", 396, 565)
	if points["game"].variant:
		_piece("board", 399, 571)
	_piece("tea_table", 431, 571)
	_piece("teapot", 425, 572, false, -15)
	_piece("teacup", 440, 572, false, -14)
	# All dishes sort at the front edge of their table, in front of the planters.
	_piece("banquet", 491, 584)
	if points["food"].variant:
		if points["food"].station_layout == "tea":
			_piece("teapot", 485, 585, false, -15)
			_piece("teacup", 502, 585, false, -15)
		else:
			_piece("rice", 479, 585, false, -14)
			_piece("rice", 493, 585, false, -15)
			_piece("sweet_soup", 506, 585, false, -14)


func _canopies() -> void:
	if QuestManager.festival.response("hang_lanterns") == "three":
		_piece("bulbs", 633, 498, true)
		_piece("star_ring", 647, 510, true)
	for x in [462, 558]:
		_piece("bulbs", x, 497, true)
		_piece("red", x-31, 508, true)
		_piece("star_ring" if x == 462 else "carousel", x, 512, true)
		_piece("gold", x+31, 508, true)
	if tier >= 1:
		_piece("bulbs", 366, 497, true)
		_piece("carousel", 366, 512, true)
		_piece("gold", 397, 508, true)
		_piece("carp", 335, 502, true)
	if tier >= 2:
		_piece("carp", 566, 541, true)
		_piece("rabbit", 625, 541, true)
		_piece("star", 406, 547, true)
		_piece("bulbs", 318, 472, true)
		_piece("red", 302, 486, true)
		_piece("gold", 329, 486, true)


func _piece(key: String, x: int, y: int, luminous := false, lift := 0) -> Sprite2D:
	var entry: Array = ATLAS.data["sprites"][key]
	var sprite := Sprite2D.new()
	sprite.name = key
	sprite.texture = SHEET
	sprite.region_enabled = true
	sprite.region_rect = Rect2(entry[0], entry[1], entry[2], entry[3])
	sprite.region_filter_clip_enabled = true
	sprite.centered = false
	sprite.position = Vector2(x, y)
	sprite.offset = Vector2(-float(entry[4]), lift - float(entry[5]))
	if luminous:
		if key in LIGHTING.PAPER and key != "bulbs":
			hanging.append(sprite)
		if key in LIGHTING.PAPER or key in ["plaque", "firefly", "peony", "willow", "spark"]:
			sprite.material = _lit
		sprite.z_index = 1
	add_child(sprite)
	if lighting:
		lighting.register_piece(sprite, key)
	return sprite


func _young_helper(row: int, spot: Vector2) -> void:
	var helper := Sprite2D.new()
	helper.texture = POINT.STORY_CAST
	helper.region_enabled = true
	helper.region_rect = Rect2(0, row * 40, 40, 40)
	helper.position = spot
	helper.offset.y = -14
	add_child(helper)
	if not reduced:
		var motion := helper.create_tween().set_loops()
		motion.tween_interval(1.2 + row * 0.23)
		motion.tween_property(helper, "offset:y", -17.0, 0.24)
		motion.tween_property(helper, "offset:y", -14.0, 0.24)


func _actor(frames: SpriteFrames, x: int, y: int) -> AnimatedSprite2D:
	var actor := AnimatedSprite2D.new()
	actor.sprite_frames = frames
	actor.position = Vector2(x, y)
	actor.offset.y = -14
	actor.play(&"idle_left" if x > PHOTO_SPOT.x else &"idle_right")
	add_child(actor)
	return actor
