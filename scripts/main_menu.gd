extends Control

const GAME_SCENE_PATH: String = "res://scenes/neighborhood_gameplay.tscn"
const TITLE_ENTRANCE_DURATION: float = 0.35

@onready var title_label: Label = $MenuContent/Title
@onready var new_game_button: Button = \
	$MenuContent/MenuPanel/MenuButtons/NewGameButton
@onready var continue_button: Button = \
	$MenuContent/MenuPanel/MenuButtons/ContinueButton
@onready var settings_button: Button = \
	$MenuContent/MenuPanel/MenuButtons/SettingsButton
@onready var quit_button: Button = \
	$MenuContent/MenuPanel/MenuButtons/QuitButton
@onready var settings_overlay: ColorRect = $SettingsOverlay
@onready var settings_panel: Panel = $SettingsPanel
@onready var settings_back_button: Button = $SettingsPanel/BackButton
@onready var music_volume_slider: HSlider = \
	$SettingsPanel/MusicVolumeSlider
@onready var music_volume_value: Label = \
	$SettingsPanel/MusicVolumeValue
@onready var sfx_volume_slider: HSlider = \
	$SettingsPanel/SfxVolumeSlider
@onready var sfx_volume_value: Label = \
	$SettingsPanel/SfxVolumeValue

var new_game_confirmation: ConfirmationDialog


func _ready() -> void:
	continue_button.disabled = not SaveManager.has_valid_save()
	if not QuestManager.has_valid_catalog():
		new_game_button.disabled = true
		new_game_button.tooltip_text = "Danh mục nhiệm vụ bị thiếu hoặc không hợp lệ."
		continue_button.tooltip_text = new_game_button.tooltip_text
	elif not continue_button.disabled and SaveManager.is_using_backup():
		continue_button.tooltip_text = "Tiếp tục từ bản lưu dự phòng."
	settings_overlay.hide()
	settings_panel.hide()

	if not new_game_button.pressed.is_connected(_on_new_game_pressed):
		new_game_button.pressed.connect(_on_new_game_pressed)
	if not continue_button.pressed.is_connected(_on_continue_pressed):
		continue_button.pressed.connect(_on_continue_pressed)
	if not settings_button.pressed.is_connected(_on_settings_pressed):
		settings_button.pressed.connect(_on_settings_pressed)
	if not quit_button.pressed.is_connected(_on_quit_pressed):
		quit_button.pressed.connect(_on_quit_pressed)
	if not settings_back_button.pressed.is_connected(_on_settings_back_pressed):
		settings_back_button.pressed.connect(_on_settings_back_pressed)
	if not music_volume_slider.value_changed.is_connected(
		_on_music_volume_changed
	):
		music_volume_slider.value_changed.connect(_on_music_volume_changed)
	if not sfx_volume_slider.value_changed.is_connected(
		_on_sfx_volume_changed
	):
		sfx_volume_slider.value_changed.connect(_on_sfx_volume_changed)

	music_volume_slider.set_value_no_signal(
		AudioManager.get_music_volume() * 100.0
	)
	sfx_volume_slider.set_value_no_signal(
		AudioManager.get_sfx_volume() * 100.0
	)
	_update_volume_labels()

	_create_new_game_confirmation()
	if new_game_button.disabled:
		settings_button.grab_focus()
	else:
		new_game_button.grab_focus()
	_play_title_entrance()


func _unhandled_input(event: InputEvent) -> void:
	if settings_panel.visible and event.is_action_pressed("ui_cancel"):
		_close_settings()
		get_viewport().set_input_as_handled()


func _play_title_entrance() -> void:
	var title_position: Vector2 = title_label.position
	title_label.position = title_position + Vector2(0.0, 7.0)
	title_label.modulate.a = 0.0

	var title_tween: Tween = create_tween()
	title_tween.set_parallel(true)
	title_tween.tween_property(
		title_label,
		"modulate:a",
		1.0,
		TITLE_ENTRANCE_DURATION
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	title_tween.tween_property(
		title_label,
		"position",
		title_position,
		TITLE_ENTRANCE_DURATION
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _on_new_game_pressed() -> void:
	if SaveManager.has_save_file():
		new_game_confirmation.popup_centered(Vector2i(400, 150))
		return

	_start_new_game()


func _on_new_game_confirmed() -> void:
	_start_new_game()


func _start_new_game() -> void:
	if not SaveManager.begin_new_game():
		push_warning("Không thể bắt đầu trò chơi mới vì chưa xóa được file lưu.")
		return

	QuestManager.reset_all_quests()
	InventoryManager.clear_inventory()
	WalletManager.reset_wallet()
	_change_to_gameplay()


func _on_continue_pressed() -> void:
	if not SaveManager.reload_save():
		continue_button.disabled = true
		return

	_change_to_gameplay()


func _change_to_gameplay() -> void:
	var error: Error = get_tree().change_scene_to_file(GAME_SCENE_PATH)
	if error != OK:
		push_error("Không thể mở scene gameplay: " + GAME_SCENE_PATH)


func _create_new_game_confirmation() -> void:
	new_game_confirmation = ConfirmationDialog.new()
	new_game_confirmation.title = "Bắt đầu trò chơi mới"
	new_game_confirmation.dialog_text = (
		"Đã có file lưu. Bắt đầu trò chơi mới sẽ xóa dữ liệu hiện tại. "
		+ "Bạn có chắc chắn muốn tiếp tục không?"
	)
	new_game_confirmation.ok_button_text = "Chơi mới"
	add_child(new_game_confirmation)
	new_game_confirmation.get_cancel_button().text = "Hủy"
	new_game_confirmation.confirmed.connect(_on_new_game_confirmed)


func _on_settings_pressed() -> void:
	settings_overlay.show()
	settings_panel.show()
	settings_back_button.grab_focus()


func _on_settings_back_pressed() -> void:
	_close_settings()


func _close_settings() -> void:
	settings_panel.hide()
	settings_overlay.hide()
	settings_button.grab_focus()


func _on_music_volume_changed(value: float) -> void:
	AudioManager.set_music_volume(value / 100.0)
	_update_volume_labels()


func _on_sfx_volume_changed(value: float) -> void:
	AudioManager.set_sfx_volume(value / 100.0)
	_update_volume_labels()


func _update_volume_labels() -> void:
	music_volume_value.text = "%d%%" % roundi(music_volume_slider.value)
	sfx_volume_value.text = "%d%%" % roundi(sfx_volume_slider.value)


func _on_quit_pressed() -> void:
	get_tree().quit()
