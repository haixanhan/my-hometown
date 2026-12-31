extends Node2D

const STATE = preload("res://scripts/fishing_state.gd")
const ART = preload("res://scripts/fishing_art.gd")
const SCENERY = preload("res://scripts/district_scenery.gd")
const DB = preload("res://scripts/item_database.gd")
const COST := 2
const WINDUP := 0.52
const WINDOW := 1.65
const HOLD := 1.35
const GREEN := 0.18
const PIER_ZONE := Rect2(1190, 461, 207, 94)
var life: Node
var rng := RandomNumberGenerator.new()
var phase := ""
var elapsed := 0.0
var wait_time := 0.0
var species := 0
var target := Vector2.ZERO
var tension := 0.5
var progress := 0.0
var lost_tension := false
var hud := Control.new()
var sprite: AnimatedSprite2D
var ambient := Vector2.INF
var _scan := 0.0
var _jump := 0.0
var _jump_in := 0.0
var _held := false


func setup(controller: Node) -> void:
	life = controller
	sprite = life._player.animated_sprite
	z_index = 12
	texture_filter = TEXTURE_FILTER_NEAREST
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.z_index = 90
	life._inventory_ui.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not hud.draw.is_connected(_draw_hud):
		hud.draw.connect(_draw_hud)
	hud.hide()
	set_process_input(false)


func _open_water(point: Vector2, region: String) -> bool:
	var area: Node = life._area
	var ground: TileMapLayer = area._ground
	var cell := ground.local_to_map(ground.to_local(point))
	if ground.get_cell_source_id(cell) != 7 or ground.get_cell_atlas_coords(cell) != Vector2i.ZERO \
			or area._roads.get_cell_source_id(cell) >= 0 or area._props.get_cell_source_id(cell) >= 0:
		return false
	var local: Vector2 = point - area.region_origin(region)
	for site: Array in SCENERY.SITES[region]:
		if site[0] in [SCENERY.BOAT, SCENERY.SAMPAN, SCENERY.POSTS]:
			if Rect2(site[1]-49, site[2]-47, 98, 55).has_point(local):
				return false
	return true


func water(region: String) -> Vector2:
	if life._area.is_player_indoors() or region not in ["ngoai_o", "bo_song", "canh_dong"]:
		return Vector2.INF
	if region == "canh_dong":
		var best := Vector2.INF
		for site: Array in SCENERY.SITES[region]:
			if site[0] != SCENERY.CHANNEL:
				continue
			var p: Vector2 = life._area.region_origin(region) + Vector2(site[1], site[2] - 7)
			p.x += clampf(global_position.x - p.x, -33, 33)
			if p.distance_to(global_position) < 72 and p.distance_to(global_position) < best.distance_to(global_position):
				best = p
		return best
	var facing: Vector2 = life._area.player_map_direction()
	for radius: float in [60.0, 78.0, 94.0, 43.0]:
		for offset: int in [0, 1, -1, 2, -2, 3, -3, 4]:
			var p := (global_position + facing.rotated(offset * PI / 4) * radius).round()
			if _open_water(p, region):
				return p
	return Vector2.INF


static func choose(region: String, minute: int, rain: bool, roll: int) -> int:
	# Channels favour snakehead. Carp prefer the open river, especially in rain.
	var carp := (14 if region == "bo_song" else 5) + (7 if rain else 0)
	var snake := (38 if region == "canh_dong" else 20) + (8 if minute < 360 or minute >= 1080 else 0)
	return 2 if roll < carp else (1 if roll < carp + snake else 0)


func blocked_reason() -> String:
	var fish: STATE = life.state.fishing
	if fish.size() >= STATE.LIMIT:
		return "Giỏ cá đầy. Gặp Chú Bảy để bán cá."
	if life.state.energy < COST:
		return "Cần 2 năng lượng để câu cá."
	var region: String = life._area.get_current_area_id()
	var first := fish.caught == [0, 0, 0]
	if first and (region != "bo_song" or not PIER_ZONE.has_point(global_position - life._area.region_origin(region))):
		return "Ra đầu cầu gỗ ở Bờ sông. Nhấn {life} để ghim."
	var point := water(region)
	if not point.is_finite() or point.distance_to(global_position) < 20:
		return "Đứng sát bờ sông hoặc cạnh mương ở Bàu Sen."
	return ""


func cast() -> void:
	if phase != "" or life._interaction.is_gameplay_input_locked() or not InventoryManager.has_item(InventoryManager.ROD):
		return
	var reason := blocked_reason()
	if not reason.is_empty():
		life._panel.notify(reason)
		return
	var region: String = life._area.get_current_area_id()
	var first: bool = life.state.fishing.caught == [0,0,0]
	target = to_local(water(region))
	var side := "left" if target.x < 0 else "right"
	life._player.set_facing(side if absf(target.x) > absf(target.y) else ("up" if target.y < 0 else "down"))
	species = 0 if first else choose(region, life._clock.get_minutes(), life._area.quest_rain_active(), rng.randi_range(0, 99))
	wait_time = rng.randf_range(3.0, 10.0)
	lost_tension = false
	ambient = Vector2.INF
	life.spend_energy(COST)
	life._interaction.set_gameplay_input_locked(true)
	life._panel.clear_notice()
	set_process_input(true)
	hud.show()
	_switch("cast")
	if life._interaction.guidance != null:
		life._interaction.guidance.learn("item")
	if not SaveManager.save_game():
		life._panel.notify("Chưa ghi được bản lưu.")


func _switch(next: String) -> void:
	if phase == "pull" or phase == "bite":
		PadControls.stop()
	if next == "bite":
		PadControls.pulse(0.45,0.075,true)
	elif next == "land":
		PadControls.pulse(0.65,0.25)
	phase = next
	elapsed = 0
	sprite.visible = phase not in ["wait", "bite", "pull"]
	queue_redraw()
	hud.queue_redraw()


func _finish() -> void:
	_switch("")
	hud.hide()
	set_process_input(false)
	life._interaction.set_gameplay_input_locked(false)


func _input(event: InputEvent) -> void:
	PadControls.observe(event)
	if event.is_echo():
		return
	if event.is_action_pressed("ui_cancel"):
		_finish()
	elif event.is_action("ui_accept"):
		_held = event.is_pressed()
		if _held and phase in ["cast", "wait"]:
			_switch("miss")
		elif _held and phase == "bite":
			if species == 0:
				_land()
			else:
				tension = 0.5
				progress = 0
				_switch("pull")
	else:
		return
	get_viewport().set_input_as_handled()


func _land() -> void:
	var fish: STATE = life.state.fishing
	if not fish.record(species):
		_finish()
		return
	life._player.set_facing("down")
	_switch("land")
	if fish.caught[0] + fish.caught[1] + fish.caught[2] == 1:
		life.memory_event.emit("fish", "")
	life._commit("Mang cá về khoe Chú Bảy!" if not fish.shown else "Giỏ cá · %d/10" % fish.size())


func _process(delta: float) -> void:
	elapsed += delta
	if phase == "":
		_ambient(delta)
		return
	match phase:
		"cast":
			if elapsed >= WINDUP:
				_switch("wait")
		"wait":
			if elapsed >= wait_time:
				_switch("bite")
		"bite":
			if elapsed >= WINDOW:
				_switch("miss")
		"pull":
			if floori(elapsed*10) != floori((elapsed-delta)*10):
				PadControls.pulse(0.18+0.55*tension,0.115)
			tension += delta * (0.55 if _held else -0.43)
			if absf(tension - 0.5) <= GREEN:
				progress += delta
			if tension <= 0 or tension >= 1 or elapsed > 7:
				lost_tension = true
				_switch("miss")
			elif progress >= HOLD:
				_land()
		"land", "miss":
			if elapsed > (1.65 if phase == "land" else 1.0):
				_finish()
	queue_redraw()
	hud.queue_redraw()


func _ambient(delta: float) -> void:
	_scan -= delta
	if _scan <= 0:
		_scan = 0.28
		var region: String = life._area.get_current_area_id()
		if region not in ["ngoai_o", "bo_song"] or life._area.is_player_indoors():
			ambient = Vector2.INF
		elif not ambient.is_finite() or ambient.distance_to(global_position) > 245:
			ambient = water(region)
			if ambient.is_finite():
				# Keep the swimming animation on the same wet tile while the player walks.
				var ground: TileMapLayer = life._area._ground
				ambient = ground.to_global(ground.map_to_local(ground.local_to_map(ground.to_local(ambient))))
				if not _open_water(ambient, region):
					ambient = Vector2.INF
				_jump_in = rng.randf_range(3, 10)
				_jump = 0
		queue_redraw()
	if not ambient.is_finite():
		return
	_jump_in -= delta
	if _jump_in <= 0:
		_jump_in = rng.randf_range(5, 14)
		_jump = 0.65
	_jump = maxf(0, _jump - delta)
	queue_redraw()


func _draw() -> void:
	if phase != "":
		ART.draw_cast(self)
	elif ambient.is_finite() and not life._area.is_player_indoors():
		ART.draw_water(self, to_local(ambient), elapsed, _jump)


func _draw_hud() -> void:
	ART.draw_hud(self)
