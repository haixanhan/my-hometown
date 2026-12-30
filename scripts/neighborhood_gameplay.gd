extends Node2D

const LIFE = preload("res://scripts/life_rpg.gd")
const QUEST_ACTIVITIES = preload("res://scripts/quest_activities.gd")
const GAME_SETTINGS = preload("res://scripts/ui/game_settings.gd")

var staged_entry := false

@onready var player: CharacterBody2D = $Player
@onready var lost_cat: Node2D = $LostCat
@onready var screen_ui: Control = $UI/ScreenUI
@onready var quest_hud: Node = $UI/ScreenUI/QuestHUD
@onready var world_clock: Node = $WorldClock
@onready var area_manager: Node = $AreaManager
@onready var interaction_manager: Node = $UI/InteractionManager


func _ready() -> void:
	var start := Time.get_ticks_usec()
	var entry_fade := ColorRect.new()
	entry_fade.color = Color("#0a1213")
	entry_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	entry_fade.z_index = 100
	screen_ui.add_child(entry_fade)
	entry_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	interaction_manager.call("set_gameplay_input_locked", true)
	interaction_manager.call("configure_player", player)
	world_clock.set_process(false)
	# Nothing in this scene may tick while the terrain and saved actors disagree.
	var normal_mode := process_mode
	if staged_entry:
		process_mode = Node.PROCESS_MODE_DISABLED
	if not area_manager.call("initialize_world"):
		_return_to_menu()
		return
	if OS.get_cmdline_user_args().has("--trace-startup"):
		print("Area initialized ms ", (Time.get_ticks_usec() - start) / 1000.0)
	if staged_entry:
		await get_tree().process_frame
		if not is_inside_tree():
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
	if OS.get_cmdline_user_args().has("--trace-startup"):
		print("Spawn restored ms ", (Time.get_ticks_usec() - start) / 1000.0)
	area_manager.call("finish_world_start")
	life.start_outdoors()
	var activities := QUEST_ACTIVITIES.new()
	activities.name = "QuestActivities"
	add_child(activities)
	activities.configure(self, life)
	interaction_manager.configure_markers(activities)
	var guide := preload("res://scripts/ui/hud_guidance.gd").new()
	add_child(guide)
	guide.setup(self, activities)
	var focus := preload("res://scripts/ui/street_focus.gd").new()
	focus.name = "StreetFocus"
	interaction_manager.add_child(focus)
	focus.setup(self,activities)
	GAME_SETTINGS.new().configure(screen_ui, interaction_manager, world_clock)
	process_mode = normal_mode
	if OS.get_cmdline_user_args().has("--trace-startup"):
		print("World setup ms ", (Time.get_ticks_usec() - start) / 1000.0)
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
