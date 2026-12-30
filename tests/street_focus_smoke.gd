extends "res://tests/hud_smoke.gd"


func _run() -> void:
	_profile = OS.get_environment("MYHOMETOWN_BLOCK_TEST_ROOT").replace("\\","/")
	var directory := ProjectSettings.globalize_path("user://").replace("\\","/")
	if not _profile.get_file().begins_with("block-test-") or not directory.begins_with(_profile+"/") or FileAccess.file_exists("user://savegame.json"):
		quit(2)
		return
	root.size = Vector2i(640,360)
	_prefix = "focus"
	if not root.get_node("SaveManager").begin_new_game() or change_scene_to_file("res://scenes/neighborhood_gameplay.tscn") != OK:
		quit(1)
		return
	await scene_changed
	await create_timer(0.5).timeout
	var game := current_scene
	var layer: Node2D = game.interaction_manager.get_node("StreetFocus")
	var quests := game.get_node("QuestActivities")
	var life: Node = game.player.life_rpg
	_check(layer.locate > 0 and layer.visible and not layer.outlines.is_empty(), "Initial player locator")
	await _shot("start")
	quests._quests._encounters["wallet_until"] = quests._now()+100
	quests._refresh_points()
	var wallet: Area2D = quests._points.wallet
	await _visit(wallet.global_position)
	quests._refresh_points()
	await _shot("market")
	_check(_marked(layer,wallet), "Active wallet is marked")
	quests._quests._encounters.erase("wallet_until")
	quests._refresh_points()
	await create_timer(0.25).timeout
	_check(not _marked(layer,wallet), "Inactive wallet is hidden")
	var onion: Area2D = life.pho.points.pho_onion
	await _visit(onion.global_position)
	_check(not _marked(layer,onion),"No hint before the kitchen unlocks")
	life.state.pho.flags["started"] = true
	life.pho.refresh()
	await _shot("field")
	_check(_marked(layer,onion),"Field marker")
	life.state.pho.basket.append("pho_onion")
	life.pho.refresh()
	await create_timer(0.25).timeout
	_check(not _marked(layer,onion),"Cut herbs disappear")
	var tree: Area2D = life.orchard.trees[0]
	tree.ripen(1,0)
	await _visit(tree.global_position)
	await _shot("fruit")
	_check(_marked(layer,tree), "Ripe fruit")
	tree.ripen(0,0)
	await create_timer(0.25).timeout
	_check(not _marked(layer,tree),"Empty tree")
	for id in ["school","park"]:
		await _visit(quests._story.points[id].global_position)
		await _shot(id)
	game.world_clock.restore_minutes(1200)
	game.area_manager._street_weather.restore_save_data({"rain":0.85,"rain_goal":0.85,"wetness":0.8,"wind":24.0,"wind_goal":24.0,"wind_wait":12.0,"minutes_until_change":200},1200)
	await create_timer(0.6).timeout
	_check(layer.dim and layer.visible, "Night and rain")
	await _shot("rain")
	await _key(KEY_M)
	_check(not layer.visible,"Map hides aids")
	await _key(KEY_ESCAPE)
	_check(layer.visible and layer.locate > 0,"Return locator")
	await _finish_ui()


func _marked(layer: Node2D, point: Area2D) -> bool:
	return layer.items.any(func(item: Dictionary) -> bool: return item.node == point)


func _visit(at: Vector2) -> void:
	for offset in [Vector2(56,0),Vector2(-56,0),Vector2(0,56),Vector2(0,-56),Vector2(72,32),Vector2(-48,48)]:
		if await current_scene.area_manager.teleport_player(at+offset):
			await create_timer(0.35).timeout
			return
	_check(false,"Reachable item %s" % at)
