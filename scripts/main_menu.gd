extends Control

const GAME_SCENE_PATH: String = "res://main.tscn"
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


func _ready() -> void:
	continue_button.disabled = true
	settings_overlay.hide()
	settings_panel.hide()

	if not new_game_button.pressed.is_connected(_on_new_game_pressed):
		new_game_button.pressed.connect(_on_new_game_pressed)
	if not settings_button.pressed.is_connected(_on_settings_pressed):
		settings_button.pressed.connect(_on_settings_pressed)
	if not quit_button.pressed.is_connected(_on_quit_pressed):
		quit_button.pressed.connect(_on_quit_pressed)
	if not settings_back_button.pressed.is_connected(_on_settings_back_pressed):
		settings_back_button.pressed.connect(_on_settings_back_pressed)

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
	var error: Error = get_tree().change_scene_to_file(GAME_SCENE_PATH)
	if error != OK:
		push_error("Không thể mở scene gameplay: " + GAME_SCENE_PATH)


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


func _on_quit_pressed() -> void:
	get_tree().quit()
