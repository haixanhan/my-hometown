extends Node
## A temporary viewport shares the world canvas, never the HUD or dialogue layers.
const BOOK = preload("res://scripts/memory_book.gd")
const FESTIVAL = preload("res://scripts/festival_state.gd")
const PARTY := ["banquet", "lantern_parade", "group_photo"]
var book := BOOK.new()
var _life: Node
var _exposures: Dictionary[String, Dictionary] = {}
var _stills: Dictionary = {}
var _writes: Array[int] = []
var _cache: Dictionary = {}


func configure(life: Node) -> void:
	_life = life
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	book.restore(life.state.memory_book, _milestones(), life._clock.get_day())
	_sync()
	for change: Signal in [QuestManager.story.changed, QuestManager.festival.changed]:
		if not change.is_connected(_changed):
			change.connect(_changed)
	if not QuestManager.quest_updated.is_connected(_quest_updated):
		QuestManager.quest_updated.connect(_quest_updated)
	if not life.memory_event.is_connected(_event):
		life.memory_event.connect(_event)


func _sync() -> void:
	_life.state.memory_book = book.snapshot() if not book.rows.is_empty() else {}


func _milestones() -> Array[String]:
	var story: RefCounted = QuestManager.story
	var result: Array[String] = []
	for key: String in ["read_welcome", "meet_tuan"]:
		if story.did(key):
			result.append(key)
	if QuestManager.get_quest_status("find_lost_cat") == QuestManager.QuestStatus.COMPLETED:
		result.append("cat")
	if story.did("recipe_mai") and story.did("recipe_hanh"):
		result.append("recipe")
	if _life.state.fishing.caught != [0, 0, 0]:
		result.append("fish")
	for key: String in ["take_photo", "read_letter", "restore_yard"]:
		if story.did(key):
			result.append(key)
	if QuestManager.festival.party_done:
		result.append("fish_dinner" if _life.state.fishing.gift > 0 else "banquet")
		if QuestManager.festival.program >= FESTIVAL.Program.PARADE:
			result.append("lantern_parade")
		result.append("group_photo")
	return result


func _quest_updated(id: String, status: int) -> void:
	if id == "find_lost_cat" and status == QuestManager.QuestStatus.COMPLETED:
		_changed(id)


func preview_point(target: String) -> void:
	# A point such as Tuấn moves away immediately on confirmation. Keep the
	# actual encounter in RAM while its panel is open, never credit it early.
	for step: Dictionary in QuestManager.story.current().get("steps", []):
		if step.target != target:
			continue
		var key: String = step.id
		if key in ["recipe_mai", "recipe_hanh"]:
			if not QuestManager.story.did("recipe_hanh") and not QuestManager.story.did("recipe_mai"):
				continue
			key = "recipe"
		if key in ["read_welcome", "meet_tuan", "take_photo", "read_letter", "recipe", "restore_yard"]:
			_stills.erase(key)
			_capture({}, key)
			break


func stage_portrait(image: Image) -> void:
	if not book.has("group_photo"):
		_stills["group_photo"] = image


func _changed(_id: String) -> void:
	for key: String in _milestones():
		var row := book.add_once(key)
		if row.is_empty():
			continue
		var scene := "banquet" if key == "fish_dinner" else key
		if _stills.has(scene):
			_store(row, _stills[scene])
			_stills.erase(scene)
		elif _exposures.has(scene):
			# Consecutive steps at a shared point can finish in one frame.
			_exposures[scene].row = row
		elif scene not in PARTY:
			_capture(row)
	_sync()


func _event(key: String, npc: String) -> void:
	if key == "fish":
		_changed(key)
	elif key in PARTY:
		if not QuestManager.festival.party_done:
			_capture({}, key)
	else:
		var row := book.encounter(key, npc, _life._clock.get_day())
		_sync()
		if not row.is_empty():
			_capture(row)


func _capture(row: Dictionary, scene: String = "") -> void:
	if DisplayServer.get_name() == "headless":
		return
	var key: String = row.photo if scene.is_empty() else scene
	if _exposures.has(key):
		return
	var root := get_viewport()
	var camera := SubViewport.new()
	camera.disable_3d = true
	camera.size = Vector2i(640, 360)
	camera.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	camera.world_2d = root.world_2d
	camera.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(camera)
	camera.canvas_transform = root.canvas_transform
	var center := Vector2i(320, 180)
	var frame_size := Vector2i(560, 280)
	if scene not in PARTY:
		center = Vector2i(root.canvas_transform * _life._player.global_position) - Vector2i(0, 22)
		frame_size = Vector2i(320, 160)
	var origin := (center - frame_size / 2).clamp(Vector2i.ZERO, camera.size - frame_size)
	_exposures[key] = {"camera": camera, "rect": Rect2i(origin, frame_size), "row": row}
	if not RenderingServer.frame_post_draw.is_connected(_develop):
		RenderingServer.frame_post_draw.connect(_develop, CONNECT_ONE_SHOT)


func _develop() -> void:
	for key: String in _exposures:
		var shot: Dictionary = _exposures[key]
		var camera: SubViewport = shot.camera
		var image := camera.get_texture().get_image()
		camera.queue_free()
		if image == null or image.is_empty():
			continue
		image = image.get_region(shot.rect)
		image.resize(320, 160, Image.INTERPOLATE_NEAREST)
		var row: Dictionary = shot.row
		if row.is_empty():
			_stills[key] = image
		elif row in book.rows:
			_store(row, image)
	_exposures.clear()


func _store(row: Dictionary, image: Image) -> void:
	var path := book.path(row)
	_cache[path] = image
	_writes.append(WorkerThreadPool.add_task(_write.bind(path, image)))
	set_process(true)


static func _write(path: String, image: Image) -> void:
	if DirAccess.make_dir_recursive_absolute(path.get_base_dir()) == OK:
		if image.save_png(path) == OK:
			return
	push_warning("Lưu bút không ghi được ảnh. Tiến độ nhiệm vụ vẫn được giữ.")


func _process(_delta: float) -> void:
	for i in range(_writes.size() - 1, -1, -1):
		if WorkerThreadPool.is_task_completed(_writes[i]):
			WorkerThreadPool.wait_for_task_completion(_writes[i])
			_writes.remove_at(i)
	if _writes.is_empty():
		_cache.clear()
		set_process(false)


func _exit_tree() -> void:
	if RenderingServer.frame_post_draw.is_connected(_develop):
		RenderingServer.frame_post_draw.disconnect(_develop)
	for task: int in _writes:
		WorkerThreadPool.wait_for_task_completion(task)
	_writes.clear()


func pages() -> Array[Dictionary]:
	book.publish()
	var result: Array[Dictionary] = []
	for row: Dictionary in book.rows:
		var page := book.describe(row)
		if _cache.has(page.path):
			page.image = _cache[page.path]
		elif page.fallback < 0 and not FileAccess.file_exists(page.path):
			continue
		result.append(page)
	return result
