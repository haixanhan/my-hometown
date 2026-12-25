extends Node2D

const LIFE = preload("res://scripts/life_rpg.gd")
const QUEST_ACTIVITIES = preload("res://scripts/quest_activities.gd")

@onready var player: CharacterBody2D = $Player
@onready var lost_cat: Node2D = $LostCat
@onready var screen_ui: Control = $UI/ScreenUI
@onready var quest_hud: Node = $UI/ScreenUI/QuestHUD
@onready var world_clock: Node = $WorldClock
@onready var area_manager: Node = $AreaManager
@onready var interaction_manager: Node = $UI/InteractionManager


func _ready() -> void:
	var entry_fade := ColorRect.new()
	entry_fade.color = Color("#0a1213")
	entry_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	entry_fade.z_index = 100
	screen_ui.add_child(entry_fade)
	entry_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	interaction_manager.call("set_gameplay_input_locked", true)
	interaction_manager.call("configure_player", player)
	world_clock.set_process(false)
	if not area_manager.call("initialize_world"):
		_return_to_menu()
		return

	var life := LIFE.new()
	life.name = "LifeRpg"
	add_child(life)
	life.configure(player, area_manager, world_clock, interaction_manager, screen_ui)
	player.life_rpg = life
	screen_ui.get_node("ShopWindow").configure_life(life)
	if not SaveManager.register_gameplay(
		player,
		lost_cat,
		screen_ui,
		world_clock,
		area_manager,
		life
	):
		_return_to_menu()
		return
	if not area_manager.call("load_spawn_terrain") or not SaveManager.restore_gameplay():
		_return_to_menu()
		return
	area_manager.call("finish_world_start")
	var activities := QUEST_ACTIVITIES.new()
	activities.name = "QuestActivities"
	add_child(activities)
	activities.configure(self, life)
	interaction_manager.configure_markers(activities)
	# A complete physics step must run with the newly added tile bodies.
	await get_tree().physics_frame
	await get_tree().physics_frame
	SaveManager.enable_gameplay_saves()
	quest_hud.call("refresh_quest_display")
	world_clock.set_process(true)
	interaction_manager.call("set_gameplay_input_locked", false)
	AudioManager.enter_gameplay()
	var fade: Tween = entry_fade.create_tween()
	fade.tween_property(entry_fade, "modulate:a", 0.0, 0.22).set_trans(Tween.TRANS_SINE)
	fade.tween_callback(entry_fade.queue_free)


func _return_to_menu() -> void:
	push_warning("Could not start outdoor gameplay. Returning to the main menu.")
	get_tree().set_meta(&"world_startup_error", true)
	get_tree().call_deferred("change_scene_to_file", "res://MainMenu.tscn")


func _exit_tree() -> void:
	AudioManager.exit_gameplay()
	SaveManager.unregister_gameplay()
