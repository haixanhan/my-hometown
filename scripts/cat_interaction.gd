extends Area2D


func get_interaction_prompt() -> String:
	return get_parent().get_interaction_prompt()


func is_interaction_available() -> bool:
	return QuestManager.get_quest_status("find_lost_cat") != QuestManager.QuestStatus.READY_TO_COMPLETE
