extends "res://tests/fishing_smoke.gd"


func _key(key: Key) -> void:
	await preload("res://tests/pad_input.gd").tap(self,key)
