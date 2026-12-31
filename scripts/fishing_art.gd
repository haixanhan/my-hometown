extends RefCounted

const ICONS := [preload("res://assets/items/ca_ro.png"), preload("res://assets/items/ca_loc.png"), preload("res://assets/items/ca_chep.png")]
const CREEL := preload("res://assets/items/gio_ca.png")
const DB = preload("res://scripts/item_database.gd")
const INK := Color("#231b30")
const IVORY := Color("#fff3ce")
const GOLD := Color("#ffd477")
const FOAM := Color("#c3f7e5bb")


static func _ripples(c: Node2D, p: Vector2, t: float) -> void:
	for i in 2:
		var f := fposmod(t + i*0.5, 1)
		var color := Color(FOAM, 0.9*(1-f))
		var radius := roundf(4 + 10*f)
		for side: int in [-1, 1]:
			c.draw_rect(Rect2(p + Vector2(-radius*0.5, side*roundf(radius*0.32)), Vector2(radius,1)), color)
			c.draw_rect(Rect2(p + Vector2(side*radius,-1), Vector2(2,3)), color)


static func draw_water(c: Node2D, p: Vector2, t: float, jump: float) -> void:
	var q := (p + Vector2(sin(t*1.5)*9, cos(t*2)*3)).round()
	var dark := Color("#0f35458c")
	c.draw_rect(Rect2(q-Vector2(5,2),Vector2(10,4)), dark)
	var side := -1 if cos(t*1.5) > 0 else 1
	c.draw_colored_polygon(PackedVector2Array([q+Vector2(side*4,0), q+Vector2(side*9,-3), q+Vector2(side*9,3)]), dark)
	if jump > 0:
		var f := 1.0 - jump / 0.65
		if f < 0.75:
			var lift := Vector2(16*f - 6, -sin(f*PI/0.75)*18).round()
			c.draw_texture_rect(ICONS[0], Rect2(q + lift - Vector2(7,8), Vector2(14,14)), false)
		_ripples(c, q, f)


static func _arm(c: Node2D, shoulder: Vector2, hand: Vector2) -> void:
	c.draw_line(shoulder, hand, INK, 5)
	c.draw_line(shoulder, hand, IVORY, 3)
	c.draw_rect(Rect2(hand-Vector2(2,2),Vector2(4,4)), Color("#ffbe84"))


static func draw_cast(c: Node2D) -> void:
	var stage: String = c.phase
	var t: float = c.elapsed
	var p: Vector2 = c.target
	var side := 1 if p.x >= -1 else -1
	var sit := stage in ["wait", "bite", "pull"]
	if sit:
		var top: Texture2D = c.sprite.sprite_frames.get_frame_texture(c.sprite.animation, c.sprite.frame)
		c.draw_rect(Rect2(-10,11,20,4), Color("#20203766"))
		for x: int in [-6, 1]:
			c.draw_rect(Rect2(x,5,5,9),Color("#394d65"))
			c.draw_rect(Rect2(x+side,11,6,4),INK)
		c.draw_texture_rect_region(top, Rect2(-20,-16,40,26), Rect2(0,0,40,26))
	c.draw_texture_rect(CREEL, Rect2(-side*19-9,0,18,18), false)
	var wind := smoothstep(0.05,0.43,t) if stage == "cast" else 1.0
	var yank := (1-smoothstep(0,0.38,t)) if stage in ["land", "miss"] else 0.0
	var raised := sin(t*8)*0.12+0.40 if stage == "pull" else yank
	var hand := Vector2(side*8, (5 if sit else 0)-roundf(raised*10))
	var reach := minf(29, p.length()*0.48)
	var tip := hand + Vector2(side*lerpf(-13, reach*(1.0-raised),wind), -30+wind*(11+clampf(p.y*0.14,-8,8))-raised*9).round()
	var bow := ((tip+hand)*0.5 + Vector2(0,-3)).round()
	for pair: Array in [[hand,bow],[bow,tip]]:
		c.draw_line(pair[0], pair[1], INK, 3)
		c.draw_line(pair[0], pair[1], GOLD, 1)
	for i in 3:
		var knot := hand.lerp(bow, i*0.42).round()
		c.draw_rect(Rect2(knot-Vector2.ONE,Vector2(2,2)),Color("#ae5631"))
	_arm(c, Vector2(side*4, 3), hand)
	if stage == "miss":
		c.draw_line(tip,tip+Vector2(2,22),IVORY)
		_ripples(c,p,t)
		return
	if stage == "land":
		var f := smoothstep(0,0.48,t)
		var q := p.lerp(Vector2(0,-33),f) + Vector2(0,-sin(f*PI)*18+sin(t*8)*2)
		c.draw_texture(ICONS[c.species], q.round() - Vector2(12,12))
		_arm(c, Vector2(-side*5,2), Vector2(-side*10,-roundf(f*17)))
		_ripples(c,p,t)
		return
	if stage == "cast":
		var fly := smoothstep(0.18,c.WINDUP,t)
		p = tip.lerp(p,fly) + Vector2(0, -sin(PI*fly)*12)
	else:
		_ripples(c, p, t * (3 if stage != "wait" else 0.85))
		p.y += roundf(sin(t*4))
	if stage == "pull":
		p.x += roundf(sin(t*9)*5)
		p.y += 3
	c.draw_line(tip,p+Vector2(0,-4),Color("#fff9d8dd"))
	if stage == "bite":
		c.draw_circle(p+Vector2(0,-18),9,INK)
		c.draw_string(ThemeDB.fallback_font,p+Vector2(-7,-13),"!",HORIZONTAL_ALIGNMENT_CENTER,14,15,GOLD)
		p.y += 4
	c.draw_rect(Rect2(p-Vector2(2,9),Vector2(5,10)),INK)
	c.draw_rect(Rect2(p-Vector2(1,8),Vector2(3,5)),Color("#ff422a"))
	c.draw_rect(Rect2(p-Vector2(1,3),Vector2(3,3)),IVORY)
	if stage == "bite":
		c.draw_rect(Rect2(p-Vector2(4,4),Vector2(9,5)),Color("#337d79"))


static func draw_hud(c: Node2D) -> void:
	var h: Control = c.hud
	var key := PadControls.label(0) if c.life._interaction.using_gamepad else "Space"
	var cancel := PadControls.label(1) if c.life._interaction.using_gamepad else "Esc"
	var text := "Chờ phao chìm    ·    %s thu cần" % cancel
	var color := IVORY
	var fraction := 0.0
	match c.phase:
		"bite":
			text = "Cá cắn câu!    ·    %s giật cần" % key
			fraction = 1 - c.elapsed / c.WINDOW
			color = GOLD
		"pull":
			text = "Giữ / nhả %s để lực nằm trong vùng xanh" % key
			fraction = c.progress / c.HOLD
			color = Color("#b5eb93")
		"miss": text = "Cá tuột rồi! Nhớ giữ lực trong vùng xanh." if c.lost_tension else "Hụt rồi! Đợi dấu ! rồi giật cần nhé."
		"land":
			text = "Câu được " + DB.get_definition(c.STATE.SPECIES[c.species]).display_name.to_lower() + "!"
			color = GOLD
	var box := Rect2(185,260,270,37 if c.phase == "pull" else 26)
	h.draw_rect(box,Color("#142631f5"))
	h.draw_rect(box,Color("#bd9957"),false,1)
	h.draw_string(ThemeDB.fallback_font, Vector2(185,277),text,HORIZONTAL_ALIGNMENT_CENTER,270,12,color)
	if c.phase == "pull":
		h.draw_rect(Rect2(220,281,200,7),Color("#874343"))
		h.draw_rect(Rect2(320-c.GREEN*200,281,c.GREEN*400,7),Color("#76bd67"))
		h.draw_rect(Rect2(219+roundf(c.tension*200),279,3,11),IVORY)
	if fraction > 0:
		h.draw_rect(Rect2(220,box.end.y-5,200*fraction,3),color)
