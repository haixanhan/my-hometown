extends Node2D

const COOK: Texture2D = preload("res://assets/characters/bac_nam.png")
const CAST: Texture2D = preload("res://assets/characters/residents/story.png")
const SOUP: Texture2D = preload("res://assets/items/pho_tai.png")
const QUAY: Texture2D = preload("res://assets/items/quay.png")
const TEA: Texture2D = preload("res://assets/items/tra_da.png")
const INK := Color("#352c31")
var photo := false
var time := 0.0


static func chef(c: CanvasItem, p: Vector2, frame: int) -> void:
	c.draw_texture_rect_region(COOK, Rect2(p - Vector2(20,34), Vector2(40,40)), Rect2(frame*40,0,40,40))


static func steam(c: CanvasItem, p: Vector2, t: float) -> void:
	for i: int in 3:
		var age := fposmod(t * 0.8 + i * 0.33, 1.0)
		for j: int in 4:
			var at := Vector2(i*5 - 5 + sin(age*6 + j*0.7)*2, -age*12 - j)
			c.draw_rect(Rect2(p + at.round(), Vector2(2,2)), Color(1,0.96,0.8,(1.0-age)*0.45))


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


func _draw() -> void:
	chef(self, Vector2.ZERO if photo else Vector2(-3,-4), 0 if photo else int(time*4)%8)
	if photo:
		return
	for x: int in [-19, 16]:
		draw_rect(Rect2(x,1,5,9), INK)
		draw_rect(Rect2(x+1,2,2,7), Color("#b06b42"))
	draw_rect(Rect2(-21,-11,44,17), INK)
	draw_rect(Rect2(-20,-10,42,14), Color("#8d3734"))
	draw_rect(Rect2(-20,-10,42,5), Color("#de9b5e"))
	for y: int in [-6,3]:
		draw_line(Vector2(-20,y),Vector2(21,y),Color("#ffcb71"))
	for x in range(-17,22,6):
		draw_rect(Rect2(x,-3,3,3),Color("#d86643"))
		draw_rect(Rect2(x+1,-2,1,1),Color("#ffe599"))
	draw_rect(Rect2(5,-20,16,12), INK)
	draw_rect(Rect2(6,-19,14,10), Color("#718384"))
	draw_rect(Rect2(8,-18,4,9), Color("#bec7b3"))
	draw_rect(Rect2(15,-19,2,10), Color("#526668"))
	draw_rect(Rect2(4,-21,18,3), INK)
	draw_rect(Rect2(6,-20,14,1), Color("#ffc360"))
	draw_rect(Rect2(4,-17,18,2), Color("#c3c6ac"))
	steam(self,Vector2(13,-21),time)
	draw_texture_rect(QUAY,Rect2(-8,-18,11,11),false)
	draw_texture_rect(SOUP,Rect2(-17,-19,14,14),false)
	for i: int in 2:
		var guest := Vector2(34 + 21*i, -28 + i*5 + roundi(sin(time*2+i)))
		draw_texture_rect_region(CAST,Rect2(guest-Vector2(20,0),Vector2(40,40)),Rect2(0,40*(i+3),40,40))
		draw_texture_rect(SOUP,Rect2(guest+Vector2(-9,17),Vector2(11,11)),false)
