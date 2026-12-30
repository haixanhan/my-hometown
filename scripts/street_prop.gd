extends Area2D

const LABEL := {"ball":"Sút bóng", "boat":"Thả thuyền giấy", "stone":"Ném đá", "bike":"Bấm chuông", "door":"Gõ cửa", "swing":"Ngồi xích đu", "mimosa":"Chạm lá"}
const INK := Color("443847")
const WHITE := Color("fff2cb")
const RED := Color("cc5443")
const TEAL := Color("4c9994")
const GOLD := Color("fabb51")
var kind: String
var home: Vector2
var motion := Vector2.ZERO
var lift := 0.0
var rise := 0.0
var spin := 0.0
var rest := 0.0
var taps := 0
var phase := 0.0
var sitting := false
var rider: Texture2D
var registered := false
var contact := false
var wet := false


func setup(id: String, point: Vector2) -> void:
	kind = id
	home = point
	position = point
	collision_layer = 0
	collision_mask = 0
	monitorable = false
	monitoring = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if LABEL.has(kind):
		add_to_group("street_toy")


func get_interaction_prompt() -> String:
	return "Xuống xích đu" if sitting else LABEL.get(kind,"")


func box(x: float,y: float,w: int,h: int,c: Color) -> void:
	draw_rect(Rect2(roundf(x),roundf(y),w,h),c)


func _draw() -> void:
	var shake := roundf(sin(rest*36)*minf(rest*3,2))
	match kind:
		"can","ball":
			if rest>2: return
			box(-6,-1,12,3,Color("33223055"))
			draw_set_transform(Vector2(0,-6-lift).round(),spin)
			if kind=="ball":
				draw_circle(Vector2.ZERO,7,INK)
				draw_circle(Vector2.ZERO,6,WHITE)
				draw_circle(Vector2.ZERO,2,INK)
				for i in 5:
					draw_circle((Vector2.from_angle(i*TAU/5)*5).round(),1.5,INK)
			else:
				box(-5,-3,11,7,INK)
				box(-4,-2,9,5,RED)
				box(-4,-2,1,5,WHITE)
				box(4,-2,1,5,WHITE)
				box(-1,-2,2,5,GOLD)
				box(-3,-2,6,1,WHITE)
		"bike":
			for x in [-10,10]:
				draw_circle(Vector2(x,-6),7,INK,false,2)
				draw_circle(Vector2(x,-6),5,WHITE,false)
			draw_polyline(PackedVector2Array([Vector2(-10,-6),Vector2(-3,-14),Vector2(8,-14),Vector2(0,-6),Vector2(-10,-6)]),TEAL,2)
			draw_line(Vector2(-5,-18),Vector2(0,-6),INK,2)
			draw_line(Vector2(10,-6),Vector2(7+shake,-20),INK,2)
			box(-9,-19,8,3,INK)
			box(4+shake,-21,8,2,INK)
			box(5+shake,-23,4,3,GOLD)
		"bin":
			box(-8,-19,16,20,INK)
			box(-7,-18,14,17,TEAL)
			box(-9,-20,18,4,INK)
			box(-4,-13,8,7,WHITE)
			box(-2,-12,4,5,TEAL)
		"door":
			box(-11,-15,22,7,INK)
			box(-10,-14,20,5,Color("aa5943"))
			box(-8,-12,16,1,GOLD)
			if rest>0:
				for i in 3:
					box(7+i*4+shake,-33-i*4,2,4,GOLD)
		"swing":
			for d in [-1,1]:
				draw_line(Vector2(15*d,-44),Vector2(21*d,1),INK,4)
				draw_line(Vector2(15*d,-44),Vector2(21*d,1),TEAL,2)
				draw_line(Vector2(10*d,-42),Vector2(10*d+spin,-6-lift),INK,1)
			box(-20,-45,40,4,INK)
			box(-19,-44,38,2,RED)
			box(spin-12,-7-lift,24,5,INK)
			box(spin-11,-7-lift,22,3,GOLD)
			if sitting and rider!=null:
				var seat := Vector2(spin,-7-lift).round()
				draw_texture_rect_region(rider,Rect2(seat+Vector2(-20,-30),Vector2(40,28)),Rect2(0,0,40,28))
				for x in [-6,1]:
					box(spin+x,seat.y-3,5,6,Color("3a5063"))
					box(spin+x,seat.y+3,6,3,INK)
					box(spin+x,seat.y+4,5,1,WHITE)
		"awning":
			for x in [-30,29]:
				box(x,-39,3,40,INK)
			box(-34,-49,68,14,INK)
			for i in 11:
				box(-33+i*6,-48,6,12+(i%2),WHITE if i%2 else RED)
			if wet:
				for i in 5:
					box(i*15-30,-34+fmod(phase*65+i*19,38),1,4,Color("b4e9ff"))
		"flowers","mimosa":
			var fold := clampf(minf(rest,10-rest)*2,0,1) if kind=="mimosa" else 0.0
			for i in 5:
				var x := i*5-10
				var tip := Vector2(x+shake,-6-i%3*3+fold*4)
				draw_line(Vector2(x,1),tip,Color("38633f"),2)
				for d in [-1,1]:
					draw_line(tip+Vector2(0,4),tip+Vector2(d*(4-4*fold),1+fold*6),Color("76a349"),2)
				draw_circle(tip,2,Color("ef91ae") if kind=="mimosa" else GOLD)
		"leaves":
			if rest<=0:
				for i in 17:
					box(i*13%29-14,i*7%9-5,4,2,[Color("905436"),GOLD,Color("cb7634")][i%3])
		"boat","stone":
			box(-6,-3,14,4,INK)
			if kind=="boat":
				draw_colored_polygon(PackedVector2Array([Vector2(-8,-8),Vector2(0,-4),Vector2(8,-8),Vector2(4,-1),Vector2(-4,-1)]),WHITE)
				draw_colored_polygon(PackedVector2Array([Vector2(-4,-6),Vector2(0,-12),Vector2(4,-6)]),GOLD)
			else:
				for i in 3:
					box(i*4-6,-5-i%2*3,5,4,Color("97a1a7"))
