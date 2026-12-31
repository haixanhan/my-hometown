extends RefCounted
## Pixel shapes shared by the guide and in-world prompts.
const DARK := Color("#10232c")
const CREAM := Color("#fff4d4")
const GOLD := Color("#ffd076")
const POS := [Vector2(227,99),Vector2(247,79),Vector2(207,79),Vector2(227,59),
	Vector2(119,67),Vector2(148,65),Vector2(177,67),Vector2(68,79),Vector2(183,120),
	Vector2(75,34),Vector2(221,34),Vector2(111,104),Vector2(111,136),Vector2(95,120),Vector2(127,120)]
const FACE := [Color("#87d691"),Color("#ff927f"),Color("#89ceff"),Color("#ffda75")]
const PS := [Color("#92cbff"),Color("#ff9083"),Color("#f7a4cf"),Color("#7ae5bd")]


static func text(c: CanvasItem, at: Vector2, line: String, size: int, color: Color, w: int, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	c.draw_string(ThemeDB.fallback_font,at,line,align,w,size,color)


static func plate(c: CanvasItem, box: Rect2, color: Color, cut := 3) -> void:
	c.draw_rect(Rect2(box.position+Vector2(cut,0),box.size-Vector2(2*cut,0)),color)
	c.draw_rect(Rect2(box.position+Vector2(0,cut),box.size-Vector2(0,2*cut)),color)


static func badge(c: CanvasItem, p: Vector2, id: int, lit := false) -> void:
	var key := PadControls.label(id)
	var w := maxi(18,key.length()*7+6)
	var face := id >= 0 and id < 4
	var color: Color = (PS if PadControls.sony else FACE)[id] if face else CREAM
	var rect := Rect2(p - Vector2(w/2.0,9), Vector2(w,18))
	if lit:
		plate(c,rect.grow(5),Color("#fff099"),6)
	plate(c, rect.grow(2), DARK, 5)
	plate(c,rect,GOLD if lit else color,4)
	if face and PadControls.sony:
		match id:
			0:
				for s: int in [-1,1]:
					c.draw_line(p+Vector2(-4,s*4),p+Vector2(4,-s*4),DARK,2)
			1: c.draw_circle(p,5,DARK,false,2)
			2: c.draw_rect(Rect2(p-Vector2(4,4),Vector2(8,8)),DARK,false,2)
			3: c.draw_polyline(PackedVector2Array([p+Vector2(0,-5),p+Vector2(-5,4),p+Vector2(5,4),p+Vector2(0,-5)]),DARK,2)
	else:
		text(c,rect.position+Vector2(0,13),key,11,DARK,w)


static func location(id: int) -> Vector2:
	if id >= PadControls.LT:
		return Vector2(75 if id == PadControls.LT else 221,12)
	if PadControls.sony:
		if id in [4,6]:
			return Vector2(118 if id == 4 else 178,55)
		if id == 7:
			return Vector2(111,120)
		if id in [11,12,13,14]:
			return POS[id] + Vector2(-43,-41)
	return POS[id]


static func gamepad(c: CanvasItem, origin: Vector2, highlight: int, axis: Vector2) -> void:
	var outline := PackedVector2Array([Vector2(9,164),Vector2(17,102),Vector2(33,57),Vector2(50,42),Vector2(246,42),Vector2(263,57),Vector2(279,102),Vector2(287,164),Vector2(279,181),Vector2(258,185),Vector2(238,168),Vector2(215,138),Vector2(192,147),Vector2(104,147),Vector2(81,138),Vector2(58,168),Vector2(38,185),Vector2(17,181)])
	c.draw_set_transform(origin)
	var edge := Color("#101c29")
	c.draw_colored_polygon(outline,Color("#518881"))
	outline.append(outline[0])
	c.draw_polyline(outline,edge,5)
	for side in [0,1]:
		var pos := Vector2(75 if side == 0 else 221,31)
		plate(c,Rect2(pos-Vector2(24,27),Vector2(48,38)),edge)
		c.draw_circle(pos+Vector2(-7 if side == 0 else 6,48),38,Color("#376862"))
		c.draw_line(Vector2(28 if side==0 else 268,140),Vector2(24 if side==0 else 272,167),Color("#74a89a"),4)
	c.draw_circle(Vector2(148,85),8,edge)
	c.draw_circle(Vector2(148,85),4,GOLD)
	for id in [7,8]:
		var pos := location(id)
		c.draw_circle(pos,23,edge)
		c.draw_circle(pos+(axis*6).round() if id==7 else pos,19,Color("#294b53"))
		if id==7:
			c.draw_circle(pos+(axis*6).round(),15,GOLD if highlight==7 else Color("#78a59a"),false,2)
	for id in [0,1,2,3,4,6,7,8,9,10,11,12,13,14,100,101]:
		if id != highlight:
			badge(c,location(id),id)
	if highlight in range(15) or highlight in [100,101]:
		badge(c,location(highlight),highlight,true)
	c.draw_set_transform(Vector2.ZERO)
