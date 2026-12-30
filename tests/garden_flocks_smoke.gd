extends "res://tests/living_world_smoke.gd"

const STOPS := {
	"garden": Vector2(915, -134),
	"bridge": Vector2(722, -609),
	"river": Vector2(2821, -399),
	"meadow": Vector2(-766, -468),
}


func _run() -> void:
	var profile := OS.get_environment("MYHOMETOWN_PHASE8_TEST_ROOT").replace("\\", "/")
	var user_dir := ProjectSettings.globalize_path("user://").replace("\\", "/")
	if not profile.get_file().begins_with("phase8-test-") or not user_dir.begins_with(profile + "/"):
		quit(2)
		return
	create_timer(180.0).timeout.connect(_on_timeout)
	_save = root.get_node("SaveManager")
	if not _save.begin_new_game() or change_scene_to_file(GAME) != OK:
		quit(2)
		return
	await scene_changed
	await _wait(0.3)
	var area: Node = current_scene.area_manager
	var clock: Node = current_scene.world_clock
	var birds: Node2D = area.get("_street_life").get_node("GardenFlocks")
	var wallet := root.get_node("WalletManager")
	var inventory := root.get_node("InventoryManager")
	var quests := root.get_node("QuestManager")
	var balance: int = wallet.get_balance()
	var items: Dictionary = inventory.capture_layout()
	var life: Node = current_scene.get_node("LifeRpg")
	var reputation: int = life.reputation()
	var capture := OS.get_cmdline_user_args().has("--capture") and DisplayServer.get_name() != "headless"
	clock.set_process(false)
	clock.restore_minutes(600)
	_set_weather(area, clock, 0.0)
	if capture:
		current_scene.get_node("UI").hide()
	for id: String in STOPS:
		var stop: Vector2 = STOPS[id]
		stop = area.nearest_walkable_position(current_scene.player, stop, area.region_at_world_position(stop))
		_check(await area.teleport_player(stop), "Reach " + id)
		await _wait(0.3)
		var sample_seed: int = {"garden": 322, "river": 78, "bridge": 72, "meadow": 6}[id]
		birds._rng.seed = sample_seed
		birds.configure(birds._world, birds._layers)
		# Sample the flock alone. Changing the weather below also schedules a Q09 encounter.
		var progress: Dictionary = quests.get_save_data()
		var location: Vector2 = current_scene.player.global_position
		for frame in 120:
			birds.advance(1.0 / 60, 600, 0.0, location)
		if id == "river":
			_check(not birds._fits(area.region_origin("bo_song") + Vector2(1312, 452), true), "Avoid moored boat")
		if id == "bridge":
			_check(not birds._fits(stop, true), "No swimming on the bridge")
		_check(quests.get_save_data() == progress, "Flock updates never write quest state")
		if capture:
			birds._rng.seed = sample_seed
			birds.configure(birds._world, birds._layers)
		await _observe(birds, id, capture)
		clock.restore_minutes(1260)
		await _wait(0.9)
		_check(birds._flocks.is_empty(), "Roost at night")
		clock.restore_minutes(600)
	_set_weather(area, clock, 0.85)
	await _wait(2.0)
	_check(birds._flocks.is_empty(), "Shelter from rain")
	_set_weather(area, clock, 0.0)
	_check(await area.teleport_player(Vector2(320, 304)), "Return to town")
	await _wait(1.5)
	_check(birds._flocks.is_empty(), "No flock in town")
	_check(birds.get_child_count() == 0, "No bodies, triggers or interaction nodes")
	_check(wallet.get_balance() == balance and inventory.capture_layout() == items and life.reputation() == reputation,
		"Ambient flocks leave money, inventory and reputation untouched")
	_finishing = true
	unload_current_scene()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	print("Poultry smoke failures: ", _failures)
	quit(int(_failures > 0))


func _observe(birds: Node2D, id: String, capture: bool) -> void:
	var water := id in ["river", "bridge"]
	var moved := false
	var seen: Dictionary = {}
	var best := -INF
	var image: Image
	for sample in (48 if capture else 140):
		await _wait(0.2)
		_check(birds._flocks.size() <= 2, "Two families at most")
		for flock in birds._flocks:
			_check(flock.rows.size() <= 4 and flock.rows.size() >= 2, "Family size")
			for point: Vector2 in flock.trail:
				_check(birds._fits(point, flock.water), "Stay in habitat at %s" % point)
			if flock.water != water:
				continue
			seen[flock.rows[0]] = true
			moved = moved or flock.remaining > 0
			if not capture or flock.age < 0.9:
				continue
			var frame := Rect2(24, 30, 592, 308)
			var transform := birds.get_global_transform_with_canvas()
			if not frame.has_point(transform * flock.head) or not frame.has_point(transform * flock.trail.back()):
				continue
			var center: Vector2 = (flock.head + flock.trail.back()) / 2
			var screen := birds.get_global_transform_with_canvas() * center
			var score: float = flock.rows.size() * 14 - screen.distance_to(Vector2(320, 180)) * 0.3
			score += absf(flock.head.x - flock.trail.back().x)
			if score > best:
				await RenderingServer.frame_post_draw
				best = score
				image = root.get_texture().get_image()
	_check(moved, "Flock moves in " + id)
	print("Flock ", id, " rows ", seen.keys())
	if capture:
		_check(image != null and image.save_png("res://docs/screenshots/wildlife/" + id + "_fowl.png") == OK, "Capture " + id)
