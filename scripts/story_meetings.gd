extends Node2D

const POINT = preload("res://scripts/main_story_point.gd")
const ROUTE := [Vector2(464, 624), Vector2(464, 688), Vector2(400, 688), Vector2(400, 720),
	Vector2(336, 720), Vector2(336, 784), Vector2(304, 784), Vector2(304, 848), Vector2(272, 848),
	Vector2(272, 1424), Vector2(-528, 1424)]
var host: Node
var guide: AnimatedSprite2D
var visit: AnimatedSprite2D
var walk_time := 0.0
var route_index := -1
var time_away := 0.0
var local_site := ""
var visitor := ""
var destination := Vector2.ZERO
var home := {}
var ready_here := false
var greeted := {}
var greeting_delay := 0.0
var greetings_pending := true
var guide_finished := false
const LINES := {
	"invite_sau": "Để bà mang trà ra!",
	"co_thuy": "Cô mang sổ tới rồi.",
	"children": "Chỉ tụi em làm đèn đi!",
	"drum_boy": "Nghe em tập trống nhé?",
	"co_man": "Cháu ghé xem sạp chè!",
	"food": "Để cô bày bát cho.",
}


func setup(activity: Node) -> void:
	host = activity
	for key: String in ["invite_sau", "co_thuy"]:
		home[key] = host.points[key].global_position
	guide = _actor()
	visit = _actor()
	guide.sprite_frames = _frames("tuan")
	guide.play()


func _actor() -> AnimatedSprite2D:
	var sprite := AnimatedSprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.hide()
	host.add_child(sprite)
	return sprite


func _frames(key: String) -> SpriteFrames:
	for child: Node in host.points[key].get_children():
		if child is AnimatedSprite2D:
			return child.sprite_frames
	return null


func _near(point: Vector2, radius: float) -> bool:
	return host._player.global_position.distance_to(point) < radius


func sync(active: Dictionary, offers: Dictionary) -> void:
	greetings_pending = not (host.state.did("meet_lan") and host.state.did("meet_sau"))
	if not active.has("park"):
		_end_walk()
		guide_finished = false
	elif route_index == -1 and not guide_finished and _near(host.points.tuan.global_position, 90):
		route_index = 0
		time_away = 0
		guide.global_position = host.points.tuan.global_position - Vector2(0, 14)
		guide.show()
	if not active.has("tuan_center"):
		_clear_site()
	if not local_site.is_empty():
		active[local_site] = true
	var key := ""
	if not local_site.is_empty():
		key = local_site
	elif active.has("invite_sau"):
		key = "invite_sau"
	else:
		var best := INF
		for candidate: String in ["co_thuy", "children", "drum_boy", "co_man", "food"]:
			if candidate == "food" and host.festival.status("fest_13") != host.FESTIVAL_STATE.ACTIVE:
				continue
			if not active.has(candidate):
				continue
			var gap: float = host._player.global_position.distance_to(host.points[candidate].global_position)
			if candidate == "co_thuy" and not offers.has(candidate) and _near(host.points.shared_yard.global_position, 600):
				gap = 0.0
			if offers.has(candidate):
				gap += 200
			if gap < best:
				best = gap
				key = candidate
	var coming_to_yard: bool = key == "co_thuy" and not offers.has(key) and _near(host.points.shared_yard.global_position, 600)
	if visitor == key and not (coming_to_yard and host.points[key].global_position == home[key]):
		return
	_clear_visit()
	visitor = key
	if key.is_empty():
		return
	var point: Area2D = host.points[key]
	if home.has(key) and not offers.has(key) and (key == "invite_sau" or _near(host.points.shared_yard.global_position, 600)):
		var offset := Vector2(72, 22) if key == "invite_sau" else Vector2(-72, 24)
		var place: Vector2 = host._area.nearest_walkable_position(host._player,
			host.points.shared_yard.global_position + offset, "neighborhood")
		if place.is_finite():
			point.global_position = place
			if key == "co_thuy":
				point.title = "Cô Thủy · sân chung"
	if key == "invite_sau":
		visit.sprite_frames = POINT.GUESTS.invite_sau
	elif key == "co_thuy":
		visit.sprite_frames = preload("res://assets/characters/residents/customer_frames.tres")
	elif key == "food":
		visit.sprite_frames = POINT.CO_MAN
	elif key == local_site:
		visit.sprite_frames = guide.sprite_frames
	else:
		visit.sprite_frames = _frames(key)
		for child: Node in point.get_children():
			if child is AnimatedSprite2D:
				child.hide()
	destination = point.global_position
	if key == local_site or key == "food":
		destination += Vector2(20, 0)
	var origin := _approach(destination)
	visit.global_position = origin - Vector2(0, 14)
	visit.flip_h = origin.x < destination.x
	visit.play(&"walk_left" if visit.sprite_frames.has_animation(&"walk_left") else &"default")


func _approach(end: Vector2) -> Vector2:
	for direction: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
		var clear := true
		for i in 13:
			if not host._area.courier_clear(end + direction * i * 4):
				clear = false
				break
		if clear:
			return end + direction * 48
	return end


func _clear_visit() -> void:
	visit.hide()
	ready_here = false
	if visitor.is_empty():
		return
	var point: Area2D = host.points[visitor]
	if home.has(visitor):
		point.global_position = home[visitor]
		if visitor == "co_thuy":
			point.title = host.festival.points[visitor][3]
	for child: Node in point.get_children():
		if child is AnimatedSprite2D:
			child.show()


func _clear_site() -> void:
	if local_site.is_empty():
		return
	host.points[local_site].title = host.state.points[local_site][3]
	local_site = ""
	host.state.photo_meeting = false
	host._game.quest_hud.refresh_quest_display()


func invite_tuan(target: String) -> void:
	if host._area.courier_clear(host.points[target].global_position + Vector2(20, 0)):
		local_site = target
		host.points[target].title = "Xem ảnh cùng Tuấn"
		host.state.photo_meeting = true
		host._game.quest_hud.refresh_quest_display()
		host.refresh()
		host._panel.notify("Tuấn đến xem ảnh cùng bạn. Có thể gặp lại ở Bến xe.")


func _end_walk() -> void:
	guide.hide()
	guide_finished = true
	route_index = -1
	if host != null:
		for child: Node in host.points.park.get_children():
			if child is AnimatedSprite2D:
				child.show()


func _say(key: String, actor: Node2D, line: String) -> void:
	if greeted.has(key) or not actor.is_visible_in_tree():
		return
	var crowd: Node = host._area._street_life._crowd
	if crowd.chatter.react(crowd, actor, line):
		greeted[key] = true


func _greet() -> void:
	for key: String in ["lan", "sau"]:
		if host.state.did("meet_" + key):
			continue
		var actor: Node2D = host._game.get_node("NPC_CoLan" if key == "lan" else "NPC_BaSau")
		if _near(actor.global_position, 112):
			_say(key, actor, "Bánh vừa ra lò đây!" if key == "lan" else "Cháu mới dọn đến à?")


func _process(delta: float) -> void:
	if host == null or (visitor.is_empty() and route_index < 0 and not greetings_pending):
		return
	if host._area.is_player_indoors() or host.film != null:
		visit.hide()
		_end_walk()
		return
	if host._game.interaction_manager.is_gameplay_input_locked():
		return
	if greetings_pending:
		greeting_delay -= delta
		if greeting_delay <= 0:
			greeting_delay = 0.4
			_greet()
	if route_index >= 0:
		_walk(delta)
	if visitor.is_empty():
		return
	if not local_site.is_empty() and not _near(destination, 340):
		_clear_site()
		host.refresh()
		return
	visit.visible = host.points[visitor].visible
	if not visit.visible or ready_here or not _near(destination, 175):
		return
	var goal := destination - Vector2(0, 14)
	visit.global_position = visit.global_position.move_toward(goal, delta * 66)
	if visit.global_position == goal:
		ready_here = true
		if LINES.has(visitor):
			_say(visitor, visit, LINES[visitor])
		if visit.sprite_frames.has_animation(&"idle_down"):
			visit.play(&"idle_down")


func _walk(delta: float) -> void:
	var foot := guide.global_position + Vector2(0, 14)
	var gap: float = foot.distance_to(host._player.global_position)
	time_away = time_away + delta if gap > 115 else 0.0
	guide.modulate.a = clampf(minf((260 - gap) / 90, 7 - time_away), 0.0, 1.0)
	if gap > 260 or time_away > 7:
		_end_walk()
		return
	for child: Node in host.points.park.get_children():
		if child is AnimatedSprite2D:
			child.hide()
	var target: Vector2 = ROUTE[route_index]
	if gap > 96 and foot.direction_to(target).dot(foot.direction_to(host._player.global_position)) < 0:
		return
	var next := foot.move_toward(target, delta * (168 if gap < 60 else 107))
	if not host._area.courier_clear(next):
		_end_walk()
		return
	walk_time += delta
	guide.offset.y = -roundf(absf(sin(walk_time * 10.0)) * 2.0)
	guide.flip_h = next.x > foot.x
	guide.global_position = next - Vector2(0, 14)
	if next == target:
		route_index += 1
		if route_index == ROUTE.size():
			_end_walk()
