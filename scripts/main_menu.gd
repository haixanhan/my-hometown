extends Control

const GAME_SCENE_PATH := "res://scenes/neighborhood_gameplay.tscn"
const STARTUP_ERROR := &"world_startup_error"

@onready var menu_content: VBoxContainer = $MenuContent
@onready var new_game_button: Button = $MenuContent/MenuButtons/NewGameButton
@onready var continue_button: Button = $MenuContent/MenuButtons/ContinueButton
@onready var settings_button: Button = $MenuContent/MenuButtons/SettingsButton
@onready var quit_button: Button = $MenuContent/MenuButtons/QuitButton
@onready var save_status: Label = $MenuContent/SaveStatus
@onready var modal_backdrop: ColorRect = $ModalBackdrop
@onready var settings_panel: PanelContainer = $ModalBackdrop/ModalCenter/SettingsPanel
@onready var restart_panel: PanelContainer = $ModalBackdrop/ModalCenter/RestartPanel
@onready var settings_back_button: Button = settings_panel.get_node("Contents/BackButton")
@onready var music_volume_slider: HSlider = settings_panel.get_node("Contents/Volumes/MusicSlider")
@onready var music_volume_value: Label = settings_panel.get_node("Contents/Volumes/MusicValue")
@onready var sfx_volume_slider: HSlider = settings_panel.get_node("Contents/Volumes/SfxSlider")
@onready var sfx_volume_value: Label = settings_panel.get_node("Contents/Volumes/SfxValue")
@onready var cancel_button: Button = restart_panel.get_node("Contents/Actions/CancelButton")
@onready var confirm_button: Button = restart_panel.get_node("Contents/Actions/ConfirmButton")
@onready var loading: ColorRect = $Loading

var _active_modal: PanelContainer
var _return_focus: Button
var _loading_game: bool = false
var replay := Button.new()
var film: Control
# Scripted SceneTree runners launch gameplay directly unless explicitly testing the opening.
var play_intro := true


var motion_toggle := CheckBox.new()
var _resources: Array[Resource] = []
var _paths: Array[String] = []
var _quitting := false
var _prepared_game: PackedScene
var _pending_game: Node
var vsync_toggle := CheckBox.new()
var sprig := TextureRect.new()
var petals := Control.new()
var drift: Tween


func _ready() -> void:
	if not PadControls.labels_changed.is_connected(_control_hints):
		PadControls.labels_changed.connect(_control_hints)
	_control_hints()
	texture_filter = TEXTURE_FILTER_NEAREST
	play_intro = get_tree().get_script() == null or OS.get_cmdline_user_args().has("--intro")
	replay.text = "Xem lại mở đầu"
	replay.alignment = HORIZONTAL_ALIGNMENT_LEFT
	replay.custom_minimum_size.y = 30
	quit_button.get_parent().add_child(replay)
	replay.get_parent().move_child(replay,settings_button.get_index())
	if not replay.pressed.is_connected(_replay):
		replay.pressed.connect(_replay)
	_style_title(false)
	sprig.texture = preload("res://assets/ui/neighborhood/sprig.png")
	sprig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$MenuContent/Title.add_child(sprig)
	sprig.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 5)
	if SaveManager.has_save_file() and not SaveManager.has_valid_save():
		SaveManager.reload_save()
	_refresh_save_status()
	if SaveManager.has_reunited_friends():
		replay.text = "Xem lại mở đầu  ✧"
	var motif := Control.new()
	motif.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(motif)
	move_child(motif, $MenuContent.get_index())
	petals.mouse_filter = Control.MOUSE_FILTER_IGNORE
	motif.add_child(petals)
	if not petals.draw.is_connected(_draw_petals):
		petals.draw.connect(_draw_petals)
	_set_drift(AudioManager.menu_motion)
	motif.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if OS.has_feature("closed_beta_d10"):
		var badge := Label.new()
		badge.text = "  BẢN THỬ · D10  "
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_theme_font_size_override("font_size", 12)
		badge.add_theme_color_override("font_color", Color("#ffe4a4"))
		var background := StyleBoxFlat.new()
		background.bg_color = Color("#103b38")
		badge.add_theme_stylebox_override("normal", background)
		motif.add_child(badge)
		badge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 6)
	var paint := preload("res://scripts/p7_art.gd").menu.bind(motif,SaveManager.has_reunited_friends())
	if not motif.draw.is_connected(paint):
		motif.draw.connect(paint)
	new_game_button.pressed.connect(_on_new_game_pressed)
	continue_button.pressed.connect(_load_game.bind(false))
	settings_button.pressed.connect(_open_modal.bind(settings_panel, music_volume_slider, settings_button))
	quit_button.pressed.connect(_quit_game)
	settings_back_button.pressed.connect(_close_modal)
	cancel_button.pressed.connect(_close_modal)
	confirm_button.pressed.connect(_load_game.bind(true))

	music_volume_slider.set_value_no_signal(AudioManager.get_music_volume() * 100.0)
	sfx_volume_slider.set_value_no_signal(AudioManager.get_sfx_volume() * 100.0)
	music_volume_slider.value_changed.connect(_on_music_volume_changed)
	sfx_volume_slider.value_changed.connect(_on_sfx_volume_changed)
	_update_volume_labels()
	_add_marker_setting()
	_prepare_game()
	_focus_main_action()


func _control_hints() -> void:
	settings_back_button.text = "Quay lại  ·  " + (PadControls.label(1) if PadControls.active else "Esc")


func _quit_game() -> void:
	if _loading_game or _quitting:
		return
	_quitting = true
	# Let the mixer release its active Ogg playback before the tree disappears.
	for button: Button in [new_game_button, continue_button, settings_button, quit_button, replay]:
		button.disabled = true
	AudioManager.stop_menu_music()
	await get_tree().create_timer(0.16).timeout
	if is_inside_tree():
		get_tree().quit()


func _style_title(alternate: bool) -> void:
	sprig.visible = not alternate
	var sign := StyleBoxFlat.new()
	sign.bg_color = Color("682f2b") if alternate else Color("103b38")
	sign.set_content_margin_all(0)
	sign.set_expand_margin_all(6)
	sign.set_corner_radius_all(2)
	sign.border_color = Color("efbb72")
	if alternate:
		sign.set_border_width_all(2)
	else:
		sign.border_width_left = 3
		sign.set_expand_margin(SIDE_LEFT, 11)
	$MenuContent/Title.add_theme_stylebox_override("normal", sign)
	$MenuContent/Title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if alternate else HORIZONTAL_ALIGNMENT_LEFT


func _draw_petals() -> void:
	for point: Vector2 in [Vector2(326, 67), Vector2(467, 177), Vector2(534, 93)]:
		petals.draw_rect(Rect2(point, Vector2(4, 2)), Color("f59696"))
		petals.draw_rect(Rect2(point + Vector2(1, -1), Vector2(2, 2)), Color("ffd1ae"))


func _set_drift(enabled: bool) -> void:
	if enabled != AudioManager.menu_motion:
		AudioManager.set_menu_motion(enabled)
	petals.visible = enabled
	if drift:
		drift.kill()
	if enabled:
		drift = create_tween().set_loops()
		drift.tween_method(_move_petals, 0.0, 1.0, 7.0)


func _move_petals(t: float) -> void:
	petals.position = Vector2(24 * t + sin(t * TAU) * 9, 72 * t).round()
	petals.modulate.a = smoothstep(0, 0.15, t) * (1.0 - smoothstep(0.8, 1, t))


func _add_marker_setting() -> void:
	var row := HBoxContainer.new()
	var contents := settings_back_button.get_parent()
	contents.get_node("Title").text = settings_button.text
	motion_toggle.text = "Cánh hoa bay"
	motion_toggle.button_pressed = AudioManager.menu_motion
	contents.get_node("Title").add_child(motion_toggle)
	motion_toggle.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE)
	if not motion_toggle.toggled.is_connected(_set_drift):
		motion_toggle.toggled.connect(_set_drift)
	vsync_toggle.text = "VSync"
	vsync_toggle.tooltip_text = "Bật nếu hình bị xé. Tắt nếu chuyển động bị giật."
	vsync_toggle.button_pressed = DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED
	contents.get_node("Title").add_child(vsync_toggle)
	vsync_toggle.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE)
	vsync_toggle.position.x -= motion_toggle.size.x + 6
	if not vsync_toggle.toggled.is_connected(AudioManager.set_vsync):
		vsync_toggle.toggled.connect(AudioManager.set_vsync)
	music_volume_slider.focus_neighbor_top = music_volume_slider.get_path_to(motion_toggle)
	settings_back_button.focus_neighbor_bottom = settings_back_button.get_path_to(vsync_toggle)
	for toggle: CheckBox in [motion_toggle, vsync_toggle]:
		toggle.focus_neighbor_top = toggle.get_path_to(settings_back_button)
		toggle.focus_neighbor_bottom = toggle.get_path_to(music_volume_slider)
	motion_toggle.focus_neighbor_left = motion_toggle.get_path_to(vsync_toggle)
	vsync_toggle.focus_neighbor_right = vsync_toggle.get_path_to(motion_toggle)
	contents.add_child(row)
	contents.move_child(row, settings_back_button.get_index())
	var title := Label.new()
	title.text = "Dấu giao nhiệm vụ"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	var options := OptionButton.new()
	options.name = "InteractionMarkers"
	options.add_item("Tất cả", AudioManager.MarkerMode.ALL)
	options.add_item("Chỉ ở gần", AudioManager.MarkerMode.NEARBY)
	options.add_item("Tắt", AudioManager.MarkerMode.OFF)
	var index := options.get_item_index(AudioManager.marker_mode())
	options.select(maxi(0, index)) # Old Quest Only saves now match All.
	row.add_child(options)
	var save_mode := func(i: int) -> void: AudioManager.set_marker_mode(options.get_item_id(i))
	if not options.item_selected.is_connected(save_mode):
		options.item_selected.connect(save_mode)
	sfx_volume_slider.focus_neighbor_bottom = sfx_volume_slider.get_path_to(options)
	options.focus_neighbor_top = options.get_path_to(sfx_volume_slider)
	preload("res://scripts/ui/environment_options.gd").insert(contents,options,settings_back_button)
	var controls := Button.new()
	controls.name = "Controller"
	controls.text = "Điều khiển"
	row.add_child(controls)
	options.focus_neighbor_right = options.get_path_to(controls)
	controls.focus_neighbor_left = controls.get_path_to(options)
	controls.focus_neighbor_top = controls.get_path_to(sfx_volume_slider)
	controls.focus_neighbor_bottom = options.focus_neighbor_bottom
	var guide := preload("res://scripts/ui/pad_guide.gd").show_over.bind(self,controls)
	if not controls.pressed.is_connected(guide):
		controls.pressed.connect(guide)

	if get_tree().has_meta(STARTUP_ERROR):
		get_tree().remove_meta(STARTUP_ERROR)
		_show_error("Khu phố chưa mở được. Bạn có thể thử lại.")


func _unhandled_input(event: InputEvent) -> void:
	if _active_modal != null and not _loading_game and event.is_action_pressed("ui_cancel"):
		_close_modal()
		get_viewport().set_input_as_handled()


func _refresh_save_status() -> void:
	var valid_catalog: bool = QuestManager.has_valid_catalog()
	var has_save: bool = SaveManager.has_valid_save()
	new_game_button.disabled = not valid_catalog
	continue_button.disabled = not valid_catalog or not has_save
	new_game_button.focus_mode = Control.FOCUS_NONE if new_game_button.disabled else Control.FOCUS_ALL
	continue_button.focus_mode = Control.FOCUS_NONE if continue_button.disabled else Control.FOCUS_ALL
	new_game_button.theme_type_variation = &"PrimaryButton" if not has_save else &""
	continue_button.theme_type_variation = &"PrimaryButton"
	continue_button.tooltip_text = ""
	save_status.theme_type_variation = &"MutedLabel"
	save_status.text = ""
	if not valid_catalog:
		_show_error("Không đọc được danh mục nhiệm vụ.")
	elif not has_save:
		if SaveManager.has_save_file():
			_show_error("Không đọc được bản lưu hiện tại.")
		else:
			save_status.text = "Chưa có bản lưu."
	elif SaveManager.is_using_backup():
		save_status.text = "Có thể tiếp tục từ bản lưu dự phòng."
		continue_button.tooltip_text = save_status.text


func _focus_main_action() -> void:
	if not continue_button.disabled:
		continue_button.grab_focus()
	elif not new_game_button.disabled:
		new_game_button.grab_focus()
	else:
		settings_button.grab_focus()


func _on_new_game_pressed() -> void:
	if _loading_game or new_game_button.disabled:
		return
	if SaveManager.has_save_file():
		_open_modal(restart_panel, cancel_button, new_game_button)
	else:
		_load_game(true)


func _open_modal(panel: PanelContainer, initial: Control, opener: Button) -> void:
	if _active_modal != null or _loading_game:
		return
	_active_modal = panel
	_return_focus = opener
	menu_content.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	menu_content.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	modal_backdrop.show()
	panel.show()
	initial.grab_focus()


func _close_modal() -> void:
	if _active_modal == null:
		return
	_active_modal.hide()
	modal_backdrop.hide()
	_active_modal = null
	menu_content.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	menu_content.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	_return_focus.grab_focus()
	_return_focus = null


func _replay() -> void:
	if _loading_game or _active_modal != null or is_instance_valid(film):
		return
	await _show_opening(true)
	menu_content.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	menu_content.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	replay.grab_focus()


func _show_opening(view_only: bool) -> Dictionary:
	menu_content.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	menu_content.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	AudioManager.pause_menu_music(true)
	film = preload("res://scripts/intro_film.gd").new()
	add_child(film)
	film.start(view_only,SaveManager.has_reunited_friends(),SaveManager.replay_profile())
	var result: Dictionary = await film.finished
	film = null
	AudioManager.pause_menu_music(false)
	return result


func _prepare_game() -> void:
	# Keep dependencies alive until the scene owns them. Loading scripts on the
	# main thread avoids orphan RefCounteds on exit in Godot 4.7.2.
	# The scene exposes its direct dependencies, but not nested script preloads.
	var groups: Array[String] = [
		"ui/life_panel", "rest_vignette", "rest_moments", "pho_dining_room",
		"pho_kitchen", "guest_visits", "neighborhood_humor", "fishing",
		"player_activity", "food_delivery", "orchard", "street_incidents", "life_rpg",
		"festival_performance", "festival_layout", "festival_cinematic", "story_meetings",
		"quest_flow", "main_story_activity", "town_exploration", "p7_activity", "quest_activities",
		"area_street_details", "street_play", "street_life", "street_weather", "ui/world_map",
		"neighborhood_block", "architecture", "district_scenery", "chunk_streamer",
		"npc_streamer", "interior_manager",
	]
	_paths.clear()
	for id in groups:
		_paths.append("res://scripts/%s.gd" % id)
	for dependency in ResourceLoader.get_dependencies(GAME_SCENE_PATH):
		var path := dependency.get_slice("::", 0)
		if not ResourceLoader.has_cached(path):
			_paths.append(path)
	set_process(true)


func _process(_delta: float) -> void:
	if _quitting or _active_modal != null or is_instance_valid(film):
		return
	var start := Time.get_ticks_usec()
	while _resources.size() < _paths.size():
		_resources.append(load(_paths[_resources.size()]))
		if Time.get_ticks_usec() - start >= 6000:
			if loading.visible:
				$Loading/Message.text = "Đang tải khu phố… %d/%d" % [_resources.size(), _paths.size() + 1]
			return
	_prepared_game = load(GAME_SCENE_PATH) as PackedScene
	_resources.clear()
	set_process(false)


func _await_game() -> PackedScene:
	if _prepared_game != null:
		return _prepared_game
	while is_processing():
		await get_tree().process_frame
	return _prepared_game


func _load_game(start_fresh: bool) -> void:
	if _quitting or _loading_game or is_instance_valid(film):
		return
	_close_modal()
	_loading_game = true
	var profile := {}
	if start_fresh and play_intro:
		profile = await _show_opening(false)
	menu_content.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	menu_content.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	loading.modulate.a = 0.0
	$Loading/Message.text = "Đang mở khu phố…"
	loading.show()
	var fade: Tween = create_tween()
	fade.tween_property(loading, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_SINE)
	await fade.finished
	await get_tree().process_frame
	var load_start := Time.get_ticks_usec()
	var game := await _await_game()
	if OS.get_cmdline_user_args().has("--trace-startup"):
		print("Scene resource wait ms ", (Time.get_ticks_usec() - load_start) / 1000.0)
	if game == null:
		_finish_loading_with_error("Không mở được khu phố. Bạn có thể thử lại.")
		return
	$Loading/Message.text = "Đang mở khu phố…" if start_fresh else "Đang khôi phục bản lưu…"
	_pending_game = game.instantiate()
	if _pending_game == null:
		_finish_loading_with_error("Không mở được khu phố. Bạn có thể thử lại.")
		return
	await get_tree().process_frame
	if start_fresh:
		if not SaveManager.begin_new_game():
			_finish_loading_with_error("Không thể thay thế bản lưu hiện tại.")
			return
		SaveManager.opening = SaveManager.opening_profile({"opening":profile})
		QuestManager.reset_all_quests()
		InventoryManager.clear_inventory()
		WalletManager.reset_wallet()
	elif not SaveManager.reload_save():
		_finish_loading_with_error("Không đọc được bản lưu hiện tại.")
		return
	var next := _pending_game
	# Continue must finish restoring actors before the first physics tick.
	next.set("staged_entry", start_fresh)
	_pending_game = null
	if get_tree().change_scene_to_node(next) != OK:
		next.free()
		_finish_loading_with_error("Không mở được khu phố. Bạn có thể thử lại.")


func _exit_tree() -> void:
	if is_instance_valid(_pending_game):
		_pending_game.free()


func _finish_loading_with_error(message: String) -> void:
	if is_instance_valid(_pending_game):
		_pending_game.free()
		_pending_game = null
	_loading_game = false
	if _prepared_game == null:
		_prepare_game()
	loading.hide()
	menu_content.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	menu_content.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	_refresh_save_status()
	_show_error(message)
	_focus_main_action()


func _show_error(message: String) -> void:
	save_status.theme_type_variation = &"StatusLabel"
	save_status.text = message


func _on_music_volume_changed(value: float) -> void:
	AudioManager.set_music_volume(value / 100.0)
	_update_volume_labels()


func _on_sfx_volume_changed(value: float) -> void:
	AudioManager.set_sfx_volume(value / 100.0)
	_update_volume_labels()


func _update_volume_labels() -> void:
	music_volume_value.text = "%d%%" % roundi(music_volume_slider.value)
	sfx_volume_value.text = "%d%%" % roundi(sfx_volume_slider.value)
