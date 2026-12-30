extends Node2D

const CAST := preload("res://assets/characters/cast/passersby.png")
const PETS := preload("res://assets/characters/street_life.png")
const INK := Color("383448")
const SKIN := Color("ffca92")
const PAPER := Color("fff3cc")
const AQUA := Color("9feadf")

var look: int
var variant: int
var facing := 0
var gait := 0.0
var pose := ""
var age := 0.0
var scene_time := 0.0
var wet := false
var walking := false
var crossing := false
var peer := Vector2.ZERO
var serial := 0
var last_frame := -1
var alternate_kit := false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_to_group("marker_occluder")
	hide()


func place(p: Vector2, motion: Vector2, delta: float, action: String, timer: float, umbrella: bool) -> void:
	global_position = p.round()
	walking = motion.length_squared() > 0.00001
	if walking:
		facing = (2 if motion.x > 0 else 1) if absf(motion.x) >= absf(motion.y) else (0 if motion.y > 0 else 3)
		gait += motion.length() * 0.32
	elif peer != Vector2.ZERO:
		facing = 2 if peer.x > 0 else 1
	elif action == "exercise":
		facing = 0
	age += delta
	scene_time = timer
	wet = umbrella
	pose = action
	var tick := int(age*18)
	if tick != last_frame:
		last_frame = tick
		queue_redraw()


func _hand(end: Vector2, side: float) -> void:
	var shoulder := Vector2(side*4,-12)
	draw_line(shoulder,end,INK,4)
	draw_line(shoulder,end,SKIN,2)


func _draw() -> void:
	var t := scene_time
	var side := -1.0 if facing == 1 else 1.0
	var frame := int(gait)%6 if walking else (7 if fmod(age,3.7)<0.18 else 6)
	var jump := 0.0
	var period := 1.15 if pose == "racket" else 1.55
	var flight := fmod(t,period)/period
	var turn := int(t/period)%2
	var strike := flight if (peer.x>0)==(turn==0) else 1.0-flight
	var hit := maxf(0,1.0-strike*6.0)
	var kit := 1 if alternate_kit else variant
	if pose == "rope":
		jump = 6.0*maxf(0,sin(t*8))
	elif pose in ["racket","kick"]:
		jump = hit*4
	draw_rect(Rect2(-7,-2,14,3),Color(0.2,0.15,0.2,0.23))
	draw_texture_rect_region(CAST,Rect2(-20,-34-roundf(jump),40,40),
		Rect2((frame+8*kit)*40,(look*4+facing)*40,40,40))
	if wet:
		var y := -32 if look in range(9,17) else -36
		if pose=="shelter":
			y += 4
		draw_line(Vector2(7*side,y),Vector2(7*side,-12),INK,2)
		draw_rect(Rect2(-15,y,30,4),INK)
		draw_rect(Rect2(-13,y-3,26,6),Color("47759b"))
		draw_rect(Rect2(-9,y-5,18,6),Color("65b8be"))
		draw_rect(Rect2(-6,y-5,8,3),AQUA)
		if pose == "shake":
			for i in 6:
				draw_rect(Rect2(-14+i*5,y+4+fmod(t*30+i*8,18),1,3),AQUA)
		return
	match pose:
		"exercise","hello":
			for d in [-1,1]:
				_hand(Vector2(d*10,roundf(-15+sin(t*3)*9)),d)
		"read","photo":
			var y := -19 if pose == "photo" else -14
			draw_rect(Rect2(-7,y,14,8),INK)
			if pose == "photo":
				draw_circle(Vector2(1,y+4),3,AQUA)
				if fmod(t,2.8)<0.11:
					draw_circle(Vector2(6,y),4,PAPER)
			else:
				draw_rect(Rect2(-6,y+1,12,6),PAPER)
				draw_line(Vector2(0,y),Vector2(0,y+7),INK)
				draw_rect(Rect2(2,y+3,3,2),Color("cd7459"))
		"soap":
			_hand(Vector2(9*side,-17),side)
			draw_circle(Vector2(10*side,-19),3,PAPER,false)
			for i in 5:
				var u := fmod(t*0.43+i*0.2,1)
				var center := Vector2(side*(12+28*u),-19-26*u+sin(i+t*4)*2).round()
				draw_circle(center,2+i%3,AQUA,false)
				draw_rect(Rect2(center-Vector2.ONE,Vector2(2,1)),Color.WHITE)
		"rope":
			var arc := PackedVector2Array()
			for i in 19:
				arc.append(Vector2(-9+i,-11+(17*sin(t*8)+1)*sin(PI*i/18)).round())
			draw_polyline(arc,INK,2)
			draw_polyline(arc,Color("f9ab55"))
		"racket","kick","football":
			if pose == "racket":
				var head := Vector2(side*(13+hit*5),-22+hit*7)
				_hand(Vector2(side*(8+hit*4),-15-hit*2),side)
				draw_line(Vector2(side*5,-12),head,INK,2)
				draw_circle(head,5,Color("d1eef1a8"))
				draw_circle(head,5,INK,false)
				draw_circle(head,4,PAPER,false)
			else:
				draw_line(Vector2(side*3,-6),Vector2(side*(5+hit*7),-2-hit*6),INK,3)
			if peer != Vector2.ZERO and peer.x > 0:
				var u := flight if turn == 0 else 1.0-flight
				var p := peer*u+Vector2(12-24*u,-4)
				if pose == "football":
					ball(p+Vector2(0,-absf(sin(flight*PI*3))*7))
				else:
					p.y -= (12 if pose == "racket" else 4)+sin(flight*PI)*36
					draw_rect(Rect2(p.round()-Vector2(2,3),Vector2(5,5)),PAPER)
					draw_circle(p,2,Color("c64b37"))
		"dog","chase":
			var x := 20.0+sin(t*3)*7
			if pose == "dog":
				draw_texture_rect_region(PETS,Rect2(side*x-24,-26,48,32),Rect2(int(t*10)%6*48,64,48,32))
			var insect := Vector2(side*(x+13),-18+sin(t*4)*6).round()
			draw_texture_rect_region(preload("res://assets/characters/field_insects.png"),
				Rect2(insect-Vector2(8,6),Vector2(16,12)),Rect2(int(t*10)%4*16,0,16,12))


func ball(p: Vector2) -> void:
	draw_circle(p,6,INK)
	draw_circle(p,5,PAPER)
	draw_circle(p,2,INK)
	draw_circle(p+Vector2.from_angle(scene_time*8)*4,1.5,INK)
