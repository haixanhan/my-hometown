extends Area2D


func get_interaction_prompt() -> String:
	return get_parent().get_interaction_prompt()
