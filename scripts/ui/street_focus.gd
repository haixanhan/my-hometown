extends Node2D
## Screen-only accents. Album cameras share World2D but never this UI CanvasLayer.
const GOLD := Color("#ffdc72")
const MINT := Color("#87f7d0")
const INK := Color("#2f2334cc")
const ITEM_POINTS := ["lantern_box","market_leaves","market_steamer"]
var game: Node
var quests: Node
var hero: CharacterBody2D
var life: Node
var manager: Node
var sprite: AnimatedSprite2D
var outlines: Dictionary = {}
var items: Array[Dictionary] = []
var time := 0.0
var refresh_in := 0.0
var locate := 2.0
var was_map := false
var was_film := false
var crowded := false
var dim := false


func setup(root: Node, activities: Node) -> void:
	game = root
	quests = activities
	hero = game.player
	life = hero.life_rpg
	manager = game.interaction_manager
	sprite = hero.animated_sprite
	texture_filter = TEXTURE_FILTER_NEAREST
	z_index = -2
	var rooms: Node = game.area_manager.get_node("Interiors")
	if not rooms.room_changed.is_connected(_room):
		rooms.room_changed.connect(_room)


func _room(id: String, _room_node: Node) -> void:
	locate = 1.5 if id.is_empty() else 0.0
	refresh_in = 0


func _process(delta: float) -> void:
	var map_open: bool = quests._world_map.visible
	var film: bool = is_instance_valid(quests._story.film) or is_instance_valid(quests.past.film)
	if was_map and not map_open:
		locate = 1
	if was_film and not film:
		locate = 2
	was_map = map_open
	was_film = film
	visible = not (film or map_open or manager.gameplay_input_locked or manager.dialogue_open or hero.playing_outside) and sprite.is_visible_in_tree()
	if not visible:
		refresh_in = 0
		return
	time += delta
	locate = maxf(0,locate-delta)
	refresh_in -= delta
	if refresh_in <= 0:
		refresh_in = 0.12
		_scan()
	queue_redraw()


func _scan() -> void:
	items.clear()
	var minute: int = game.world_clock.get_minutes()
	var outdoors: bool = not game.area_manager.is_player_indoors()
	dim = outdoors and (minute < 360 or minute >= 1080 or game.area_manager.quest_rain_active())
	crowded = false
	for group in ["area_npc","marker_occluder"]:
		for actor: Node2D in get_tree().get_nodes_in_group(group):
			if actor.is_visible_in_tree() and actor.global_position.distance_squared_to(hero.global_position) < 22*22:
				crowded = true
				break
		if crowded:
			break
	if AudioManager.marker_mode() == AudioManager.MarkerMode.OFF:
		return
	var past: Node = quests.past.world
	if not outdoors:
		if past.home.is_finite() and past.near(past.home,88) and quests.past.book.stage >= 11:
			_add(past.home+Vector2(-29,-28), "memory")
		return
	for point: Area2D in quests._points.values():
		if point.kind in ["clue","wallet"] and point.actionable and point.is_visible_in_tree():
			_add(point.global_position,point.kind,point)
	for key: String in ITEM_POINTS:
		var point: Area2D = quests._story.points.get(key)
		if point and point.actionable and point.is_visible_in_tree():
			_add(point.global_position,"main",point)
	for key: String in ["pho_onion","pho_cilantro"]:
		var field: Area2D = life.pho.points.get(key)
		if field and field.is_visible_in_tree():
			_add(field.global_position,"herb",field)
	for tree: Area2D in life.orchard.trees:
		if tree.count > 0 and tree.is_visible_in_tree():
			_add(tree.global_position,"fruit",tree)
	var luck: Node = life.luck
	if luck and luck.walk.day > 0 and luck.ready_for("L01") and luck.book.money < 25000:
		_add(luck.walk.note, "cash")
	if past.near(past.ALLEY,68) and 1 not in quests.past.book.clues:
		_add(past.ALLEY+Vector2(24,-23),"memory")
	if items.size() > 1:
		var tracked: Vector2 = quests._tracked_marker().get("position",Vector2.INF)
		for item in items:
			if item.at.distance_squared_to(tracked) < 16*16:
				item.order -= 500
		items.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return a.order < b.order)
		if items.size() > 3:
			items.resize(3)


func _add(at: Vector2, kind: String, point: Area2D = null) -> void:
	var distance := at.distance_to(hero.global_position)
	if distance > 160 or (AudioManager.marker_mode() == AudioManager.MarkerMode.NEARBY and distance > 80):
		return
	var task := kind in ["wallet","clue","main","herb"]
	if not task and AudioManager.marker_mode() == AudioManager.MarkerMode.QUEST:
		return
	items.append({"at":at,"kind":kind,"node":point,"order":distance-(170 if task else 0)})


func _draw() -> void:
	var texture := sprite.sprite_frames.get_frame_texture(sprite.animation,sprite.frame)
	if texture == null:
		return
	var bounds := texture.get_size()
	var transform_on_screen := sprite.get_global_transform_with_canvas()
	var pos := (transform_on_screen.origin + sprite.offset - bounds*0.5).round()
	if not outlines.has(texture):
		outlines[texture] = _outline(texture)
	var foot := pos+Vector2(bounds.x*0.5,bounds.y-4)
	draw_rect(Rect2(foot-Vector2(8,2),Vector2(16,3)),Color("#23172a44"))
	draw_rect(Rect2(foot-Vector2(5,3),Vector2(10,5)),Color("#23172a32"))
	var strength := 0.59 if dim or crowded else 0.4
	if outlines[texture] != null:
		draw_texture(outlines[texture],pos,Color(1,0.92,0.69,strength))
	if locate > 0 or crowded:
		var p := pos+Vector2(bounds.x*0.5,-2)
		for i in range(-3,4):
			var w := 3-absi(i)
			draw_rect(Rect2(p.x-w-1,p.y+i,2*w+3,1),INK)
			draw_rect(Rect2(p.x-w,p.y+i,2*w+1,1),GOLD)
	for item in items:
		_mark(item)


func _outline(texture: Texture2D) -> Texture2D:
	var source := texture.get_image()
	if source == null or source.is_empty():
		return null
	var mask := Image.create_empty(source.get_width(),source.get_height(),false,Image.FORMAT_RGBA8)
	for y in range(1,source.get_height()-1):
		for x in range(1,source.get_width()-1):
			if source.get_pixel(x,y).a > 0.2:
				continue
			for d: Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				if source.get_pixel(x+d.x,y+d.y).a > 0.5:
					mask.set_pixel(x,y,Color.WHITE)
					break
	return ImageTexture.create_from_image(mask)


func _mark(item: Dictionary) -> void:
	var node: Area2D = item.node
	if node and (not node.is_visible_in_tree() or not node.monitoring):
		return
	var d := hero.global_position.distance_to(item.at)
	if d > 160:
		return
	var p := (get_viewport().canvas_transform * Vector2(item.at)).round()
	var kind: String = item.kind
	var tint := {"clue":MINT,"herb":Color("#baf991"),"cash":Color.WHITE}.get(kind,GOLD) as Color
	var offset: Vector2 = {"fruit":Vector2(-11,-45),"herb":Vector2(0,-16),"main":Vector2(0,-24),"clue":Vector2(0,-9)}.get(kind,Vector2.ZERO)
	p += offset
	var pulse := fposmod(time+absf(item.at.x*0.007),4.0)
	if d > 96 and pulse > 0.6:
		return
	if kind == "memory":
		draw_circle(p,4,Color(tint,0.13+0.06*sin(time*3)))
		return
	if d <= 96 and kind in ["wallet","clue"]:
		var border := Rect2(p.x-8,p.y-5,16,11)
		draw_rect(border.grow(1),INK,false,1)
		draw_rect(border,Color(tint,1.0 if d <= 40 else 0.8),false,1)
	if kind == "main" and d <= 96:
		for i in 4:
			var y := p.y-10+i+roundf(2*sin(time*3))
			draw_rect(Rect2(p.x-4+i,y,9-2*i,1),INK)
			draw_rect(Rect2(p.x-3+i,y,7-2*i,1),tint)
	else:
		var center := p+Vector2(6,-8)
		var reach := 4 if d < 40 or pulse < 0.4 else 3
		for axis: Vector2 in [Vector2.UP,Vector2.RIGHT]:
			draw_line(center-axis*(reach+1),center+axis*(reach+1),INK,3)
		for axis: Vector2 in [Vector2.UP,Vector2.RIGHT]:
			draw_line(center-axis*reach,center+axis*reach,tint,1)
		draw_rect(Rect2(center-Vector2.ONE,Vector2(2,2)),Color.WHITE)
