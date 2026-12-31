extends Node
## One local profile, shared by the title screen and every playthrough.
signal labels_changed
const FILE := "user://controller.cfg"
const LT := 100
const RT := 101
const DEFAULTS := {"use": JOY_BUTTON_X, "bag": JOY_BUTTON_Y, "journal": JOY_BUTTON_LEFT_SHOULDER,
	"collection": JOY_BUTTON_RIGHT_SHOULDER, "life": JOY_BUTTON_RIGHT_STICK, "map": JOY_BUTTON_BACK, "sprint": RT}
const ACTIONS := {"use":"pad_use", "bag":"toggle_inventory", "journal":"toggle_quest_journal",
	"collection":"toggle_exploration_journal", "life":"toggle_life_journal", "map":"toggle_world_map", "sprint":"pad_run"}
const TITLES := {"use":"Dùng vật phẩm", "bag":"Tủ đồ tại nhà", "journal":"Nhiệm vụ", "collection":"Sổ khám phá",
	"life":"Sổ sinh hoạt", "map":"Bản đồ", "sprint":"Chạy nhanh"}
const BUTTONS := [JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_BACK, JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]
const XBOX := ["A","B","X","Y","View","Guide","Menu","L3","R3","LB","RB","↑","↓","←","→"]
const SONY := ["✕","○","□","△","Create","PS","Options","L3","R3","L1","R1","↑","↓","←","→"]
var bindings := DEFAULTS.duplicate()
var layout := 0
var vibration := 65
var sensitivity := 100
var deadzone := 20
var device := -1
var active := false
var sony := false
var _pulse_id := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not Input.joy_connection_changed.is_connected(_connection):
		Input.joy_connection_changed.connect(_connection)
	if not Input.get_connected_joypads().is_empty():
		device = Input.get_connected_joypads()[0]
	# Keep D-pad menu navigation in ui_*, separate from physical movement.
	InputMap.add_action("pad_arrows")
	for key: String in ["left","right","up","down"]:
		InputMap.add_action("walk_" + key)
		for event in InputMap.action_get_events("ui_" + key):
			InputMap.action_add_event("pad_arrows" if event is InputEventJoypadButton else "walk_" + key, event)
	load_profile()


func load_profile() -> void:
	var cfg := ConfigFile.new()
	if FileAccess.file_exists(FILE):
		cfg.load(FILE)
	layout = _value(cfg, "layout", 0, 0, 2)
	vibration = _value(cfg, "vibration", 65, 0, 100)
	sensitivity = _value(cfg, "sensitivity", 100, 60, 160)
	deadzone = _value(cfg, "deadzone", 20, 5, 45)
	bindings = DEFAULTS.duplicate()
	var stored: Variant = cfg.get_value("pad","bindings",{})
	if stored is Dictionary and stored.size() == DEFAULTS.size():
		var used: Array[int] = []
		for key: String in DEFAULTS:
			var code: Variant = stored.get(key)
			if not code is int or code in used or not allowed(key,code):
				break
			used.append(code)
		if used.size() == DEFAULTS.size():
			bindings = stored.duplicate()
	_apply()


func _value(cfg: ConfigFile, key: String, fallback: int, lo: int, hi: int) -> int:
	var raw: Variant = cfg.get_value("pad",key,fallback)
	return clampi(raw,lo,hi) if raw is int else fallback


func save_profile() -> bool:
	_apply()
	var cfg := ConfigFile.new()
	for key: String in ["layout","vibration","sensitivity","deadzone","bindings"]:
		cfg.set_value("pad",key,get(key))
	return cfg.save(FILE) == OK


func reset_profile() -> bool:
	bindings = DEFAULTS.duplicate()
	layout = 0
	vibration = 65
	sensitivity = 100
	deadzone = 20
	return save_profile()


func allowed(key: String, code: int) -> bool:
	return key in DEFAULTS and (code in BUTTONS or (key == "sprint" and code in [LT, RT]))


func assign(key: String, code: int) -> bool:
	if not allowed(key,code):
		return false
	var other: Variant = bindings.find_key(code)
	if other != null:
		var old: int = bindings[key]
		if not allowed(other,old):
			# The previous trigger cannot activate a journal. Use the spare button.
			for button: int in BUTTONS:
				if not bindings.values().has(button):
					old = button
					break
		bindings[other] = old
	bindings[key] = code
	return save_profile()


func _apply() -> void:
	for id: String in ACTIONS:
		var action: String = ACTIONS[id]
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.4)
		for e in InputMap.action_get_events(action):
			if e is InputEventJoypadButton or e is InputEventJoypadMotion:
				InputMap.action_erase_event(action,e)
		var code: int = bindings[id]
		if code >= LT:
			var trigger := InputEventJoypadMotion.new()
			trigger.axis = JOY_AXIS_TRIGGER_LEFT if code == LT else JOY_AXIS_TRIGGER_RIGHT
			trigger.axis_value = 1.0
			trigger.device = -1
			InputMap.action_add_event(action,trigger)
		else:
			var press := InputEventJoypadButton.new()
			press.device = -1
			press.button_index = code as JoyButton
			InputMap.action_add_event(action,press)
	_detect()
	labels_changed.emit()


func _detect() -> void:
	var model := Input.get_joy_name(device).to_lower() if device >= 0 else ""
	sony = layout == 2 or (layout == 0 and (model.contains("playstation") or model.contains("dualshock") or model.contains("dualsense") or model.contains("ps4") or model.contains("ps5") or model.contains("sony")))


func key(id: String) -> String:
	return label(bindings[id])


func label(code: int) -> String:
	if code == LT:
		return "L2" if sony else "LT"
	if code == RT:
		return "R2" if sony else "RT"
	return SONY[code] if sony else XBOX[code]


func _connection(id: int, connected: bool) -> void:
	if connected and device == -1:
		device = id
	elif not connected and device == id:
		device = -1
		active = false
	else:
		return
	_detect()
	labels_changed.emit()


func observe(event: InputEvent) -> void:
	if event is InputEventJoypadMotion:
		if absf(event.axis_value) < (deadzone / 100.0 if event.axis <= JOY_AXIS_LEFT_Y else 0.55):
			return
	elif not event.is_pressed() or event.is_echo():
		return
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		if active and event.device == device:
			return
		stop()
		device = event.device
		active = true
		_detect()
	elif active and (event is InputEventKey or event is InputEventMouseButton):
		stop()
		active = false
	else:
		return
	labels_changed.emit()


func _input(event: InputEvent) -> void:
	observe(event)


func movement() -> Vector2:
	# ui_* also supports action-driven navigation tests and keyboard aliases.
	var prefix := "walk_" if Input.is_action_pressed("pad_arrows") else "ui_"
	var v := Input.get_vector(prefix+"left",prefix+"right",prefix+"up",prefix+"down",deadzone/100.0)
	if active and not v.is_zero_approx():
		return v.normalized() * pow(v.length(), 100.0/sensitivity)
	return v


func stop() -> void:
	_pulse_id += 1
	if device in Input.get_connected_joypads():
		Input.stop_joy_vibration(device)


func pulse(strength: float, duration: float, twice := false, preview := false) -> void:
	if (not active and not preview) or vibration == 0 or device not in Input.get_connected_joypads() or not DisplayServer.window_is_focused():
		return
	_pulse_id += 1
	var token := _pulse_id
	var amount := clampf(strength*vibration/100.0,0,1)
	Input.start_joy_vibration(device,amount,amount*0.7,duration)
	if twice:
		await get_tree().create_timer(duration+0.045,true).timeout
		if token == _pulse_id:
			pulse(strength,duration,false,preview)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_EXIT_TREE:
		stop()
