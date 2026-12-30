extends Node2D

# Ambient lines never open DialogueManager or register an interaction.
const PATH := "res://data/world/ambient_dialogue.json"
const FONT_SIZE := 10
const CALLS := ["sticky","bread","pole","cream"]
var bank: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
var recent: Array[String] = []
var delay := 4.0
var speaker: Node2D
var serial := -1
var lane: RefCounted
var exchange := PackedStringArray()
var turn := 0
var elapsed := 0.0
var duration := 0.0
var rows := PackedStringArray()
var box: Rect2
var bowls := -1
var just_ate := 0.0
var just_ran := 0.0
var reacting := false


func _ready() -> void:
	z_index = 100
	hide()


func cancel() -> void:
	reacting = false
	hide()
	speaker = null
	lane = null
	exchange.clear()
	delay = maxf(delay,1.5)


func topics(crowd: Node, route: RefCounted) -> Array[String]:
	if route == null:
		return ["vendor"]
	var person: Node2D = route.people[0]
	if person.look in range(17,21):
		return [CALLS[person.look-17]]
	if person.look in range(9,17):
		return ["play" if route.role in ["yard","play"] else "pupil"]
	var list: Array[String] = [route.region,route.region]
	if route.role=="neighbors" and route.people.size()==2:
		list.append_array(["neighbors","neighbors","neighbors"])
	if crowd.rain>0.25:
		list.append_array(["rain","rain","rain"])
	elif crowd.events.after_rain>0:
		list.append_array(["after","after"])
	elif crowd.minute<600:
		list.append("morning")
	elif crowd.minute<840:
		list.append("noon")
	elif crowd.minute<1020:
		list.append("sun")
	elif crowd.minute>=1110:
		list.append("evening")
	var story: RefCounted = QuestManager.story
	if story != null:
		if story.did("closing"):
			list.append("closing")
		elif story.did("start_festival"):
			list.append("party")
		elif story.did("restore_yard"):
			list.append("festival")
		if story.did("take_photo"):
			list.append("photo")
		if route.region=="cho" and story.helped_market_stalls():
			list.append("market")
	if route.region in ["neighborhood","cong_vien"]:
		var cat := QuestManager.get_quest_status("find_lost_cat")
		if cat==QuestManager.QuestStatus.ACTIVE and QuestManager.get_objective_progress("find_lost_cat")=="not_found":
			list.append("cat")
		elif cat==QuestManager.QuestStatus.COMPLETED:
			list.append("returned")
		if QuestManager.get_quest_status("deliver_bread")==QuestManager.QuestStatus.COMPLETED:
			list.append("bread_done")
	var life: Node = crowd.player.life_rpg
	if life != null:
		if life.state.pho.done():
			list.append("pho")
		if life.state.energy<=20:
			list.append("energy")
		if life.delivery.is_interaction_available():
			list.append("delivery")
		if life.state.fishing.caught.max()>0 and route.region=="bo_song":
			list.append("fish")
		if just_ate>0:
			list.append("ate")
		if just_ran>0:
			list.append("run")
	return list


func _can_show(crowd: Node) -> bool:
	if not is_instance_valid(speaker) or not speaker.is_visible_in_tree() or speaker.modulate.a<0.8:
		return false
	if serial >= 0 and speaker.serial != serial:
		return false
	var distance := speaker.global_position.distance_to(crowd.player.global_position)
	if (distance<60 and not reacting) or distance>220:
		return false
	var canvas := speaker.get_global_transform_with_canvas()
	var top := (canvas*Vector2(0,-41 if crowd.rain>0.25 else -34)).round()
	if reacting:
		top.y -= 30
	box.position.x = -roundf(box.size.x*0.5)
	var area := Rect2(top+box.position,box.size)
	var screen := get_viewport_rect()
	var hero: Vector2 = crowd.player.get_global_transform_with_canvas().origin
	var reserved := Rect2(hero-Vector2(32,57),Vector2(64,72))
	if area.intersects(reserved):
		# Keep the tail over its speaker even when a longer reply needs extra room.
		var shift := reserved.end.x-area.position.x if top.x>hero.x else reserved.position.x-area.end.x
		if absf(shift)>minf(16,box.size.x*0.5-6):
			return false
		box.position.x += roundf(shift)
		area.position = top+box.position
	if not screen.grow_individual(-6,-60,-6,-45).encloses(area):
		return false
	for control in crowd.player.get_parent().screen_ui.get_children():
		if control is Control and control.visible and control.size.x<screen.size.x and control.get_global_rect().grow(3).intersects(area):
			return false
	for npc: Node2D in get_tree().get_nodes_in_group("area_npc"):
		if npc!=speaker and npc.is_visible_in_tree():
			var anchor := npc.get_global_transform_with_canvas().origin
			if area.intersects(Rect2(anchor-Vector2(18,60),Vector2(36,62))):
				return false
	for actor in crowd.pool:
		if actor!=speaker and actor.visible:
			var at: Vector2 = actor.get_global_transform_with_canvas().origin
			if area.intersects(Rect2(at-Vector2(10,31),Vector2(20,22))):
				return false
	global_transform = get_canvas_transform().affine_inverse()*Transform2D(0,top)
	return true


func _layout(crowd: Node, actor: Node2D) -> bool:
	speaker = actor
	serial = actor.serial if lane != null else -1
	var font := ThemeDB.fallback_font
	var value := exchange[turn]
	rows = PackedStringArray([""])
	var width := 0.0
	for word in value.split(" "):
		var line := (rows[-1]+" "+word).strip_edges()
		if font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,FONT_SIZE).x>121:
			rows.append(word)
		else:
			rows[-1] = line
		width = maxf(width,font.get_string_size(rows[-1],HORIZONTAL_ALIGNMENT_LEFT,-1,FONT_SIZE).x)
	if rows.size()>2:
		return false
	box = Rect2(-ceilf(width/2)-5,-10-rows.size()*13,ceilf(width/2)*2+10,6+rows.size()*13)
	return _can_show(crowd)


func _begin(crowd: Node, actor: Node2D) -> bool:
	# Do not start a conversation if a reply is already obscured by the HUD.
	if turn==0 and exchange.size()>1:
		for i in range(1,exchange.size()):
			turn = i
			if not _layout(crowd,lane.people[i%2]):
				turn = 0
				return false
		turn = 0
	if not _layout(crowd,actor):
		return false
	elapsed = 0
	duration = clampf(1.65+exchange[turn].length()*0.055,2.5,3.5)
	modulate.a = 0
	queue_redraw()
	show()
	return true


func _choose(crowd: Node) -> void:
	var options: Array = []
	for route in crowd.active:
		if not route.leaving and not route.people[0].crossing:
			options.append([route.people[0],route])
	for actor in crowd.street._actors:
		if actor.kind==&"vendor" and actor.sprite!=null:
			options.append([actor.sprite,null])
	# Keep quest icons unobstructed even when their display mode is changed.
	var offers: Dictionary = crowd.player.get_parent().get_node("QuestActivities").available_npc_offers()
	for npc: Area2D in get_tree().get_nodes_in_group("area_npc"):
		var id := String(npc.name)
		if not bank.has(id) or offers.has(id) or not npc.monitoring or not npc.is_visible_in_tree():
			continue
		var sprite := npc.get_node_or_null("AnimatedSprite2D")
		if sprite != null and sprite.get("_activity")==preload("res://scripts/daily_routines.gd").Activity.WORK:
			options.append([npc,null])
	var origin: Vector2 = crowd.player.global_position
	options.sort_custom(func(a: Array, b: Array) -> bool:
		return origin.distance_squared_to(a[0].global_position) < origin.distance_squared_to(b[0].global_position))
	while not options.is_empty():
		var sample: Array = options.pop_front()
		lane = sample[1]
		var groups := topics(crowd,lane)
		var group: String = String(sample[0].name) if sample[0] is Area2D else groups[crowd.rng.randi_range(0,groups.size()-1)]
		var choices: Array = bank[group].duplicate()
		for line in recent:
			choices.erase(line)
		if choices.is_empty():
			continue
		var text: String = choices[crowd.rng.randi_range(0,choices.size()-1)]
		exchange = text.split("~")
		turn = 0
		if _begin(crowd,sample[0]):
			if exchange.size()>1:
				lane.pause = exchange.size()*3.4
			recent.append(text)
			if recent.size()>9:
				recent.pop_front()
			delay = crowd.rng.randf_range(12,25)
			return
	cancel()
	delay = 1.8


func react(crowd: Node, actor: Node2D, line: String) -> bool:
	if visible or not AudioManager.chatter or (crowd.player.life_rpg!=null and crowd.player.life_rpg.humor.active!=""):
		return false
	reacting = true
	lane = null
	exchange = PackedStringArray([line])
	turn = 0
	if not _begin(crowd,actor):
		cancel()
		return false
	delay = 12
	return true


func advance(crowd: Node, delta: float) -> void:
	var life: Node = crowd.player.life_rpg
	if life != null:
		if life.humor.active != "" or life.humor.road.mode!="" or (life.humor.guests.code!="" and not life.humor.guests.spoken):
			cancel()
			return
		var dining: Node = life.pho.room
		if is_instance_valid(dining) and dining.running and dining.scenes.current>=0 and dining.scenes.elapsed<4.7:
			cancel()
			return
		var count: int = life.state.pho.bowls
		just_ate = 23.0 if bowls>=0 and count>bowls else just_ate-delta
		bowls = count
	just_ran = 8.0 if crowd.player.velocity.length()>105 else just_ran-delta
	var interaction: Node = crowd.player.interaction_manager
	if interaction.notices != null and interaction.notices.important():
		cancel()
		return
	if not AudioManager.chatter or (interaction.interaction_prompt.visible and (not reacting or not is_instance_valid(interaction._shown_target) or not interaction._shown_target.is_in_group("street_toy"))):
		cancel()
		return
	if not visible:
		delay -= delta
		if delay<=0:
			_choose(crowd)
		return
	var last_x := box.position.x
	if not _can_show(crowd):
		cancel()
		return
	if box.position.x!=last_x:
		queue_redraw()
	elapsed += delta
	modulate.a = clampf(minf(elapsed,duration-elapsed)/0.2,0,1)
	if elapsed>=duration+0.18:
		turn += 1
		if turn>=exchange.size() or lane==null or lane.people.size()<2 or not _begin(crowd,lane.people[turn%2]):
			cancel()


func _draw() -> void:
	var ink := Color("544336")
	var fill := Color("fff3d8f5")
	draw_rect(box,ink)
	draw_rect(box.grow(-1),fill)
	draw_colored_polygon(PackedVector2Array([Vector2(-4,-5),Vector2(0,0),Vector2(4,-5)]),ink)
	draw_colored_polygon(PackedVector2Array([Vector2(-3,-6),Vector2(0,-2),Vector2(3,-6)]),fill)
	for i in rows.size():
		draw_string(ThemeDB.fallback_font,box.position+Vector2(1,13+i*13),rows[i],
			HORIZONTAL_ALIGNMENT_CENTER,box.size.x-2,FONT_SIZE,ink)
