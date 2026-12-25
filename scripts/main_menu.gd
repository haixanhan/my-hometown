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


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	var sprig := TextureRect.new()
	sprig.texture = preload("res://assets/ui/neighborhood/sprig.png")
	sprig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$MenuContent/Title.add_child(sprig)
	sprig.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 5)
	if SaveManager.has_save_file() and not SaveManager.has_valid_save():
		SaveManager.reload_save()
	_refresh_save_status()
	new_game_button.pressed.connect(_on_new_game_pressed)
	continue_button.pressed.connect(_load_game.bind(false))
	settings_button.pressed.connect(_open_modal.bind(settings_panel, music_volume_slider, settings_button))
	quit_button.pressed.connect(get_tree().quit)
	settings_back_button.pressed.connect(_close_modal)
	cancel_button.pressed.connect(_close_modal)
	confirm_button.pressed.connect(_load_game.bind(true))

	music_volume_slider.set_value_no_signal(AudioManager.get_music_volume() * 100.0)
	sfx_volume_slider.set_value_no_signal(AudioManager.get_sfx_volume() * 100.0)
	music_volume_slider.value_changed.connect(_on_music_volume_changed)
	sfx_volume_slider.value_changed.connect(_on_sfx_volume_changed)
	_update_volume_labels()
	_add_marker_setting()
	_focus_main_action()


func _add_marker_setting() -> void:
	var row := HBoxContainer.new()
	var contents := settings_back_button.get_parent()
	contents.get_node("Title").text = settings_button.text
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
	options.focus_neighbor_bottom = options.get_path_to(settings_back_button)
	settings_back_button.focus_neighbor_top = settings_back_button.get_path_to(options)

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


func _load_game(start_fresh: bool) -> void:
	if _loading_game:
		return
	_close_modal()
	_loading_game = true
	menu_content.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	menu_content.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	loading.modulate.a = 0.0
	loading.show()
	var fade: Tween = create_tween()
	fade.tween_property(loading, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_SINE)
	await fade.finished
	await get_tree().process_frame
	var game := load(GAME_SCENE_PATH) as PackedScene
	if game == null:
		_finish_loading_with_error("Không mở được khu phố. Bạn có thể thử lại.")
		return
	if start_fresh:
		if not SaveManager.begin_new_game():
			_finish_loading_with_error("Không thể thay thế bản lưu hiện tại.")
			return
		QuestManager.reset_all_quests()
		InventoryManager.clear_inventory()
		WalletManager.reset_wallet()
	elif not SaveManager.reload_save():
		_finish_loading_with_error("Không đọc được bản lưu hiện tại.")
		return
	if get_tree().change_scene_to_packed(game) != OK:
		_finish_loading_with_error("Không mở được khu phố. Bạn có thể thử lại.")


func _finish_loading_with_error(message: String) -> void:
	_loading_game = false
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
