extends "res://scripts/life_point.gd"

const ART = preload("res://scripts/pho_art.gd")

const ONION = preload("res://assets/items/luong_hanh.png")
const HERB = preload("res://assets/items/luong_ngo.png")
var progress := -1.0


func _draw() -> void:
	if id == "pho_shop":
		return
	elif id in ["pho_onion","pho_cilantro"]:
		draw_texture(ONION if id == "pho_onion" else HERB, Vector2(-32,-28))
		if progress >= 0:
			draw_rect(Rect2(-20,-28,40,5), ART.INK)
			draw_rect(Rect2(-19,-27,roundf(progress*38),3), Color("#cbef8b"))
	else:
		draw_rect(Rect2(-10,-9,20,12),ART.INK)
		draw_rect(Rect2(-9,-8,18,10),Color("#b77039"))
		for i: int in 4:
			var pos := Vector2(-7 + i*4,-9 + (i%2)*2)
			if id == "pho_ginger":
				draw_circle(pos,3,Color("#f5ce79"))
				draw_line(pos-Vector2(1,1),pos+Vector2(1,-4),Color("#66ac52"),2)
			else:
				draw_line(pos+Vector2(-1,3),pos+Vector2(2,-4),Color("#74361e"),3)
				draw_line(pos+Vector2(-1,3),pos+Vector2(2,-4),Color("#db8745"))
		draw_rect(Rect2(-10,-5,20,2),Color("#eeba73"))
		draw_rect(Rect2(-5,-26,10,10), ART.INK)
		draw_rect(Rect2(-4,-25,8,8),Color("#ffce60"))
		draw_rect(Rect2(-1,-24,2,4), ART.INK)
		draw_rect(Rect2(-1,-19,2,1), ART.INK)
