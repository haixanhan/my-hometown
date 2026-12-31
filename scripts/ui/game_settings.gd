extends Control
## Small HUD actions and modal controls share the existing gameplay lock.

const ICONS := preload("res://assets/ui/neighborhood/hud_actions.png")
enum Icon { SETTINGS, HOME, CLOSE, CONFIRM }

var _interaction: Node
var _clock: Node
var _hotbar: Control
var _actions := HBoxContainer.new()
var _shade := ColorRect.new()
var _audio := VBoxContainer.new()
var _confirm := VBoxContainer.new()
var _music: HSlider
var _sfx: HSlider
var _percentages: Dictionary[HSlider, Label] = {}
var _cancel: Button
var _message := Label.new()
var _shortcuts := Label.new()


func configure(screen: Control, interaction: Node, clock: Node) -> void:
	name = "GameSettings"
	_interaction = interaction
	_clock = clock
	_hotbar = screen.get_node("Hotbar")
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	screen.add_child(self)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_actions.name = "Actions"
	_actions.z_index = 15
	add_child(_actions)
	_actions.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	_actions.grow_horizontal = GROW_DIRECTION_BEGIN
	_actions.grow_vertical = GROW_DIRECTION_BEGIN
	_actions.position -= Vector2(10, 12)
	_actions.add_theme_constant_override("separation", 4)
	_button(_actions, Icon.SETTINGS, "Cài đặt", _open_audio)
	_button(_actions, Icon.HOME, "Về màn hình chính", _open_confirm)
	if not _hotbar.visibility_changed.is_connected(_sync_actions):
		_hotbar.visibility_changed.connect(_sync_actions)
	_sync_actions()

	_shade.color = Color("#0b101a99")
	# Notices pause with the world and must stay behind the settings header.
	_shade.z_index = 100
	_shade.hide()
	add_child(_shade)
	_shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var center := CenterContainer.new()
	_shade.add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	center.add_child(panel)
	panel.add_child(_audio)
	panel.add_child(_confirm)
	_audio.add_theme_constant_override("separation", 10)
	var header := HBoxContainer.new()
	_audio.add_child(header)
	var title := Label.new()
	title.theme_type_variation = &"Heading"
	title.text = "Cài đặt"
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	header.add_child(title)
	var controls := Button.new()
	controls.name = "Controller"
	controls.text = "Điều khiển"
	header.add_child(controls)
	var open_guide := _guide.bind(controls)
	if not controls.pressed.is_connected(open_guide):
		controls.pressed.connect(open_guide)
	_button(header, Icon.HOME, "Về màn hình chính", _open_confirm)
	_button(header, Icon.CLOSE, "Tiếp tục chơi", _close)
	_music = _volume("Music", "Nhạc nền", AudioManager.set_music_volume)
	_music.focus_neighbor_top = _music.get_path_to(controls)
	controls.focus_neighbor_bottom = controls.get_path_to(_music)
	_sfx = _volume("Sfx", "Hiệu ứng", AudioManager.set_sfx_volume)
	preload("res://scripts/ui/environment_options.gd").insert(_audio,_sfx)
	_shortcuts.theme_type_variation = &"MutedLabel"
	_shortcuts.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_audio.add_child(_shortcuts)
	if not _interaction.input_device_changed.is_connected(_show_shortcuts):
		_interaction.input_device_changed.connect(_show_shortcuts)
	_show_shortcuts(_interaction.using_gamepad)

	_confirm.add_theme_constant_override("separation", 12)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm.add_child(_message)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	_confirm.add_child(row)
	_cancel = _button(row, Icon.CLOSE, "Hủy", _close)
	_button(row, Icon.CONFIRM, "Lưu và về màn hình chính", _return_home)


func _show_shortcuts(gamepad: bool) -> void:
	_shortcuts.text = preload("res://scripts/ui/life_panel.gd").shortcut_text(gamepad)


func _button(parent: Control, icon: Icon, hint: String, action: Callable) -> Button:
	var button := Button.new()
	button.name = Icon.keys()[icon]
	button.custom_minimum_size = Vector2(24, 24)
	button.tooltip_text = hint
	button.accessibility_name = hint
	if parent == _actions:
		button.focus_mode = FOCUS_NONE
	parent.add_child(button)
	var texture := AtlasTexture.new()
	texture.atlas = ICONS
	texture.region = Rect2(icon * 16, 0, 16, 16)
	var glyph := TextureRect.new()
	glyph.texture = texture
	glyph.mouse_filter = MOUSE_FILTER_IGNORE
	button.add_child(glyph)
	glyph.set_anchors_and_offsets_preset(PRESET_CENTER, PRESET_MODE_MINSIZE)
	if not button.pressed.is_connected(action):
		button.pressed.connect(action)
	return button


func _volume(id: String, caption: String, apply_volume: Callable) -> HSlider:
	var row := HBoxContainer.new()
	_audio.add_child(row)
	row.add_theme_constant_override("separation", 8)
	var label := Label.new()
	label.text = caption
	label.custom_minimum_size.x = 62
	row.add_child(label)
	var slider := HSlider.new()
	slider.name = id
	slider.accessibility_name = caption
	slider.custom_minimum_size = Vector2(132, 20)
	slider.step = 1
	row.add_child(slider)
	var percent := Label.new()
	percent.theme_type_variation = &"StatusLabel"
	percent.custom_minimum_size.x = 36
	percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(percent)
	_percentages[slider] = percent
	var changed := func(value: float) -> void:
		percent.text = "%d%%" % roundi(value)
		apply_volume.call(value / 100.0)
	if not slider.value_changed.is_connected(changed):
		slider.value_changed.connect(changed)
	return slider


func _sync_actions() -> void:
	_actions.visible = _hotbar.visible


func _show_modal(confirm: bool) -> void:
	if not _shade.visible:
		if not _actions.is_visible_in_tree() or _interaction.is_gameplay_input_locked() or _interaction.dialogue_open:
			return
		_interaction.set_gameplay_input_locked(true)
		_clock.set_activity_open(true)
		process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().paused = true
	_audio.visible = not confirm
	_confirm.visible = confirm
	_shade.show()
	if confirm:
		_message.text = "Lưu và về màn hình chính?"
		_cancel.grab_focus()
	else:
		_music.grab_focus()


func _open_audio() -> void:
	_music.set_value_no_signal(AudioManager.get_music_volume() * 100)
	_sfx.set_value_no_signal(AudioManager.get_sfx_volume() * 100)
	for slider in _percentages:
		_percentages[slider].text = "%d%%" % roundi(slider.value)
	_show_modal(false)


func _open_confirm() -> void:
	_show_modal(true)


func _close() -> void:
	get_tree().paused = false
	process_mode = Node.PROCESS_MODE_INHERIT
	_shade.hide()
	_clock.set_activity_open(false)
	_interaction.set_gameplay_input_locked(false)


func _exit_tree() -> void:
	if _shade.visible:
		get_tree().paused = false


func _return_home() -> void:
	if not SaveManager.save_game():
		_message.text = "Chưa lưu được. Hãy thử lại."
		return
	if get_tree().change_scene_to_file("res://MainMenu.tscn") != OK:
		_message.text = "Không mở được màn hình chính."


func _guide(opener: Control = null) -> void:
	preload("res://scripts/ui/pad_guide.gd").show_over(self, opener)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var start: bool = event is InputEventJoypadButton and event.button_index == JOY_BUTTON_START
	if event is InputEventJoypadButton and event.button_index == JOY_BUTTON_DPAD_DOWN and _actions.is_visible_in_tree() and not _interaction.is_gameplay_input_locked() and not _interaction.dialogue_open:
		_guide()
	elif _shade.visible and (event.is_action_pressed("ui_cancel") or start):
		_close()
	elif _actions.is_visible_in_tree() and (start or (event is InputEventKey and event.is_action_pressed("ui_cancel"))):
		_open_audio()
	else:
		return
	get_viewport().set_input_as_handled()
