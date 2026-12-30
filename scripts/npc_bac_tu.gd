extends Area2D

const LOST_CAT_QUEST_ID: String = "find_lost_cat"
const NOT_FOUND: String = "not_found"
const FOLLOWING: String = "following"
const ROUTINES = preload("res://scripts/daily_routines.gd")
var _walked := -1.0
@onready var _home: Marker2D = $"../SpawnPoints/BacTuSpawn"
var _stepping := false
@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D

@onready var dialogue_manager: CanvasLayer = \
	get_node_or_null("../UI") as CanvasLayer
@onready var interaction_manager: Node = \
	get_node_or_null("../UI/InteractionManager")
@onready var return_area: Area2D = \
	get_node_or_null("ReturnArea") as Area2D
@onready var cat_returned_position: Marker2D = \
	get_node_or_null("ReturnArea/CatReturnedPosition") as Marker2D

var player_nearby: bool = false
var can_interact: bool = true
var player_in_return_area: bool = false
var cat_in_return_area: bool = false
var return_processed: bool = false
var lost_cat: Node2D


func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)

	if return_area == null:
		push_warning("NPC_BacTu is missing ReturnArea.")
	else:
		if not return_area.body_entered.is_connected(
			_on_return_body_entered
		):
			return_area.body_entered.connect(_on_return_body_entered)
		if not return_area.body_exited.is_connected(
			_on_return_body_exited
		):
			return_area.body_exited.connect(_on_return_body_exited)

	if cat_returned_position == null:
		push_warning("NPC_BacTu is missing CatReturnedPosition.")
	if dialogue_manager == null:
		push_warning("NPC_BacTu is missing DialogueManager at ../UI.")
	if interaction_manager == null:
		push_warning("NPC_BacTu is missing InteractionManager.")
	if get_node_or_null("/root/QuestManager") == null:
		push_warning("QuestManager Autoload is missing.")
	if get_node_or_null("/root/WalletManager") == null:
		push_warning("WalletManager Autoload is missing.")

	call_deferred("_validate_scene_references")


func _meet_cat(delta: float) -> void:
	var game := get_parent()
	var walking := false
	if _walked < 0.0:
		_walked = global_position.distance_to(_home.global_position)
	if _walked < 36.0 and not _gameplay_input_locked() and not game.area_manager.is_player_indoors():
		var offset: Vector2 = game.player.global_position - global_position
		if offset.length() > 42 and offset.length() < 172:
			var movement := offset.normalized() * minf(36.0 - _walked, 54.0 * delta)
			if game.area_manager.courier_clear(global_position + movement) and game.area_manager.courier_clear(cat_returned_position.global_position + movement):
				global_position += movement
				_walked += movement.length()
				_sprite.set_daily_activity(ROUTINES.Activity.WALK, movement, false)
				walking = true
	if _stepping and not walking:
		_sprite.set_daily_activity(ROUTINES.Activity.WORK, Vector2.ZERO, false)
	_stepping = walking


func _process(delta: float) -> void:
	if not return_processed and QuestManager.get_objective_progress(LOST_CAT_QUEST_ID) == FOLLOWING:
		_meet_cat(delta)
	if not Input.is_action_pressed("interact"):
		can_interact = true

	if not player_nearby or dialogue_manager == null:
		return
	if dialogue_manager.get("dialogue_active"):
		return
	if _gameplay_input_locked():
		return

	if Input.is_action_just_pressed("interact") and can_interact and interaction_manager.can_interact_with(self):
		can_interact = false
		start_conversation()


func _gameplay_input_locked() -> bool:
	return (
		interaction_manager != null
		and bool(interaction_manager.call("is_gameplay_input_locked"))
	)


func is_quest_interaction() -> bool:
	return QuestManager.get_quest_status(LOST_CAT_QUEST_ID) == QuestManager.QuestStatus.READY_TO_COMPLETE


func start_conversation() -> void:
	var quest_status: int = QuestManager.get_quest_status(
		LOST_CAT_QUEST_ID
	)

	match quest_status:
		QuestManager.QuestStatus.NOT_STARTED:
			start_first_conversation()
		QuestManager.QuestStatus.ACTIVE:
			start_active_conversation()
		QuestManager.QuestStatus.READY_TO_COMPLETE:
			complete_lost_cat_quest()
		QuestManager.QuestStatus.COMPLETED:
			start_finished_conversation()


func start_first_conversation() -> void:
	var lines: Array[String] = [
		"Bác đang tìm con mèo từ sáng đến giờ.",
		"Nó hay chạy chơi trong Công viên. Từ đây cháu đi về phía tây nam.",
		"Nếu mèo chạy né, cháu cứ đuổi theo. Áp sát rồi nhấn E để bắt nhé."
	]
	_start_dialogue(lines)

	if QuestManager.start_quest(LOST_CAT_QUEST_ID):
		print("Lost cat quest started: ", LOST_CAT_QUEST_ID)


func start_active_conversation() -> void:
	var lines: Array[String]
	var progress: String = QuestManager.get_objective_progress(
		LOST_CAT_QUEST_ID
	)

	if progress == NOT_FOUND:
		lines = [
			"Mèo hay chạy quanh lối dạo và bồn hoa trong Công viên.",
			"Khi nó chậm lại, cháu tới sát rồi nhấn E nhé."
		]
	else:
		lines = [
			"Cháu tìm thấy nó rồi à?",
			"Đưa nó lại gần bác nhé."
		]

	_start_dialogue(lines)


func complete_lost_cat_quest() -> void:
	var reward: int = QuestManager.complete_quest(
		LOST_CAT_QUEST_ID
	)
	if reward <= 0:
		push_warning("Could not grant lost-cat quest reward.")
		return

	WalletManager.add_money(reward)
	print("Lost cat reward granted: ", WalletManager.format_vnd(reward))

	var lines: Array[String] = [
		"Đúng là nó rồi. Cảm ơn cháu nhiều lắm.",
		"Bác gửi cháu " + WalletManager.format_vnd(reward) + " để cảm ơn."
	]
	_start_dialogue(lines)


func start_finished_conversation() -> void:
	var lines: Array[String] = [
		"Con mèo về nhà an toàn rồi.",
		"Cảm ơn cháu nhé."
	]
	var life: Node = get_node_or_null("../LifeRpg")
	if life != null and life.affinity("NPC_BacTu") >= 6:
		lines.append("Hôm nào rảnh, ghé hiên nhà uống trà với bác nhé.")
	_start_dialogue(lines, "NPC_BacTu")


func _start_dialogue(lines: Array[String], neighbor: String = "") -> void:
	if dialogue_manager == null:
		push_warning("Cannot start dialogue: DialogueManager is missing.")
		return

	dialogue_manager.call("start_dialogue", "Bác Tư", lines, neighbor)


func _on_return_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_in_return_area = true
	elif body.is_in_group("lost_cat"):
		cat_in_return_area = true
		lost_cat = body

	_try_complete_return()


func _on_return_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_in_return_area = false
	elif body.is_in_group("lost_cat"):
		cat_in_return_area = false
		if body == lost_cat:
			lost_cat = null


func clear_return_overlaps() -> void:
	player_in_return_area = false
	cat_in_return_area = false
	lost_cat = null


func _try_complete_return() -> void:
	if return_processed or not player_in_return_area or not cat_in_return_area:
		return
	if cat_returned_position == null:
		push_warning("Cannot return lost cat: CatReturnedPosition is missing.")
		return
	var quest_status: int = QuestManager.get_quest_status(
		LOST_CAT_QUEST_ID
	)
	if quest_status != QuestManager.QuestStatus.ACTIVE:
		return
	if QuestManager.get_objective_progress(LOST_CAT_QUEST_ID) != FOLLOWING:
		return
	if lost_cat == null or not is_instance_valid(lost_cat):
		push_warning("Cannot return lost cat: LostCat instance is missing.")
		return
	if not lost_cat.has_method("mark_returned"):
		push_warning("LostCat is missing mark_returned().")
		return

	if not QuestManager.set_objective_progress(
		LOST_CAT_QUEST_ID,
		"returned"
	):
		push_warning("Could not update lost-cat return progress.")
		return

	QuestManager.set_ready_to_complete(LOST_CAT_QUEST_ID)
	lost_cat.call(
		"mark_returned",
		cat_returned_position.global_position
	)
	return_processed = true
	_stepping = false
	_sprite.set_daily_activity(ROUTINES.Activity.WORK, Vector2.ZERO, false)
	_sprite.play(&"work")
	print("Lost cat returned to NPC_BacTu.")


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return

	player_nearby = true
	if interaction_manager != null:
		interaction_manager.call("register_npc", self)


func _on_body_exited(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return

	player_nearby = false
	if interaction_manager != null:
		interaction_manager.call("unregister_npc", self)


func _validate_scene_references() -> void:
	if get_tree().get_nodes_in_group("player").is_empty():
		push_warning("NPC_BacTu cannot find a Player in group 'player'.")
	if get_tree().get_nodes_in_group("lost_cat").is_empty():
		push_warning("NPC_BacTu cannot find a LostCat in group 'lost_cat'.")
