extends "res://tests/story_walk.gd"
## Same input, timing and completion checks as story_walk. All files stay in its isolated profile.
var _trail: Array[Array] = []
var _rows: Array[Dictionary] = []
var _ticks := 0
var _input_ms := 0
var _peak := 0.0

func _file(name: String) -> FileAccess:
	return FileAccess.open(OS.get_environment("MYHOMETOWN_WALK_ROOT").path_join(name), FileAccess.WRITE)

func _pair(p: Vector2) -> Array:
	return [roundi(p.x), roundi(p.y)]

func _build_grid() -> void:
	super._build_grid()
	var grid := _file("grid.txt")
	for y in range(_grid.region.position.y, _grid.region.end.y):
		var line := ""
		for x in range(_grid.region.position.x, _grid.region.end.x):
			line += "#" if _grid.is_point_solid(Vector2i(x,y)) else "."
		grid.store_line(line)
	grid.close()
	var data := {"origin": _pair(_grid.region.position * CELL), "npc": {}, "story": {}, "side": {}, "sites": {},
		"start": _pair(_game.player.global_position), "cat": _pair(_game.lost_cat.global_position)}
	for id: String in _area._npcs.positions:
		data.npc[id] = _pair(_area.npc_map_position(id))
	for id: String in _story.points:
		data.story[id] = _pair(_story.points[id].global_position)
	for id: String in _activities._points:
		data.side[id] = _pair(_activities._points[id].global_position)
	for id: String in _activities._exploration._sites:
		data.sites[id] = _pair(_activities._exploration.site_position(id))
	_file("anchors.json").store_string(JSON.stringify(data))
	_trail.append(_pair(_game.player.global_position))

func _record_motion(previous: Vector2) -> void:
	super._record_motion(previous)
	_ticks += 1
	var p: Vector2 = _game.player.global_position
	_peak = maxf(_peak, previous.distance_to(p) * Engine.physics_ticks_per_second)
	if p.distance_to(Vector2(_trail.back()[0], _trail.back()[1])) >= 6:
		_trail.append(_pair(p))

func _key(code: Key) -> void:
	var start := Time.get_ticks_msec()
	await super._key(code)
	_input_ms += Time.get_ticks_msec() - start

func _mark(label: String) -> void:
	super._mark(label)
	if not is_instance_valid(_game):
		return
	_rows.append({"step": label, "chapter": _chapter, "pos": _pair(_game.player.global_position),
		"px": roundi(_distance), "reverse": roundi(_reverse), "ticks": _ticks, "keys": _input_ms,
		"time": Time.get_ticks_msec() - _started, "wait": _cat_wait, "film": _film_ms,
		"speed": _peak, "n": _trail.size(), "notes": _activities._exploration.discovered().size()})
	_file("walk.json").store_string(JSON.stringify({"rows": _rows, "trail": _trail}))
