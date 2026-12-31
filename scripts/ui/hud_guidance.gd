extends Node
## Tutorial progress belongs to this playthrough. Observe opened screens, not raw key presses.
const KEYBOARD := {"move":"WASD  Đi", "sprint":"Shift  Chạy", "interact":"E  Tương tác", "journal":"J  Nhiệm vụ", "collection":"K  Sổ tay", "life":"L  Sinh hoạt", "map":"M  Bản đồ", "bag":"I  Túi ở nhà", "item":"1–5  Dùng đồ"}
func _pad_hints() -> Dictionary:
	return {"move":"Cần trái  Đi", "sprint":PadControls.key("sprint")+"  Chạy", "interact":PadControls.label(0)+"  Tương tác",
		"item":"← →  Chọn  ·  "+PadControls.key("use")+"  Dùng đồ", "bag":PadControls.key("bag")+"  Túi ở nhà",
		"journal":PadControls.key("journal")+"  Nhiệm vụ", "collection":PadControls.key("collection")+"  Sổ tay",
		"life":PadControls.key("life")+"  Sinh hoạt", "map":PadControls.key("map")+"  Bản đồ"}
var game: Node
var manager: Node
var activities: Node
var panel: Control
var state: RefCounted
var walked := 0.0
var full := false
var page := 0
var chapter := 0
var elapsed := 0.0
var fade: Tween


func setup(root: Node, quests: Node) -> void:
	game = root
	manager = root.interaction_manager
	manager.guidance = self
	activities = quests
	panel = quests._panel
	state = root.player.life_rpg.state
	if not manager.input_device_changed.is_connected(_device):
		manager.input_device_changed.connect(_device)
	_device(manager.using_gamepad)
	_chapter()
	if not QuestManager.story.changed.is_connected(_chapter):
		QuestManager.story.changed.connect(_chapter)
	if not QuestManager.quest_updated.is_connected(_quest):
		QuestManager.quest_updated.connect(_quest)


func _quest(_id: String, status: int) -> void:
	if status == QuestManager.QuestStatus.COMPLETED:
		if not _id.is_empty():
			PadControls.pulse(0.4,0.15)
		_chapter()


func _chapter(_id := "") -> void:
	var active: Dictionary = QuestManager.story.current()
	if not _id.is_empty() and _id != active.get("quest",{}).get("id",""):
		PadControls.pulse(0.4,0.15)
	if active.is_empty():
		return
	var number := int(active.quest.chapter)
	if chapter > 0 and number > chapter:
		panel.notify("Chương %d · %s" % [number,QuestManager.story.chapters[number-1]],1)
	chapter = number


func learned(key: String) -> bool:
	return state.learned.get(key,0) >= state.LESSONS[key]


func learn(key: String) -> void:
	if learned(key):
		return
	state.learned[key] = int(state.learned.get(key,0))+1
	if learned(key):
		if key == "journal":
			game.quest_hud.refresh_quest_display()
		if panel._strip.visible and not full:
			if fade:
				fade.kill()
			fade = create_tween()
			fade.tween_property(panel.shortcuts,"modulate:a",0.25,0.15)
			fade.tween_callback(_refresh)
			fade.tween_property(panel.shortcuts,"modulate:a",1.0,0.15)
		else:
			_refresh()


func _device(_pad: bool) -> void:
	_refresh()
	if panel._strip.visible and full:
		panel._strip_timer.stop()


func _refresh() -> void:
	var hints := PackedStringArray()
	var keys: Dictionary = _pad_hints() if manager.using_gamepad else KEYBOARD
	for key: String in keys:
		if full or not learned(key):
			hints.append(keys[key])
	var strip: Control = panel._strip
	if manager.using_gamepad:
		hints.insert(0,"↓  Điều khiển")
	if hints.is_empty():
		strip.hide()
		return
	var lines := PackedStringArray()
	for i in range(0,hints.size(),3):
		lines.append("   ".join(hints.slice(i,i+3)))
	if not full:
		if not manager.using_gamepad:
			lines.append("F1  Xem tất cả phím")
		lines = PackedStringArray([lines[page % lines.size()]])
	elif not manager.using_gamepad:
		lines.append("F1  Đóng hướng dẫn")
	panel.shortcuts.text = "\n".join(lines)
	strip.reset_size()
	strip.call_deferred("reset_size")


func _input(event: InputEvent) -> void:
	if manager.gameplay_input_locked or manager.dialogue_open or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey and event.keycode == KEY_F1:
		full = not full
		panel._strip_timer.stop()
		panel._strip.visible = full
		if not full:
			_refresh()
			panel._strip.hide()
		else:
			_refresh()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact") and not learned("interact") and manager.get_prompt_target() != null:
		_confirm_interaction.call_deferred()


func _confirm_interaction() -> void:
	if manager.gameplay_input_locked or manager.dialogue_open:
		learn("interact")


func _process(delta: float) -> void:
	if not full and panel._strip.visible:
		elapsed += delta
		if elapsed >= 3.0:
			elapsed = 0
			page += 1
			_refresh()
	var life: Node = game.player.life_rpg
	if activities._view in ["journal","collection"]:
		learn(activities._view)
	if life._current == "journal":
		learn("life")
	if activities._world_map.visible:
		learn("map")
	if game.screen_ui.is_inventory_open():
		learn("bag")
	if manager.gameplay_input_locked or manager.dialogue_open:
		if full:
			full = false
			panel._strip.hide()
			_refresh()
		return
	if game.player.get_position_delta().length_squared() > 0:
		if game.player.velocity.length() > game.player.SPEED+1:
			learn("sprint")
		if not learned("move"):
			walked += delta
			if walked >= 1:
				walked -= 1
				learn("move")
