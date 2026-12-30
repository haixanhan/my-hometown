extends RefCounted
## Drawn by FestivalPerformance in yard coordinates while the film has the tree paused.

const VISITORS := preload("res://assets/characters/residents/visitors.png")
const BAY := preload("res://pixel_chars/cho/chu_bay/frames.tres")
const STOVE := preload("res://assets/items/bep_than.png")
const FRIED := preload("res://assets/items/ca_chien.png")
const MARKET := preload("res://assets/characters/cast/market_visitors.png")
const RESIDENTS := preload("res://assets/characters/residents/people.png")
const INK := Color("#301b2b")
const GOLD := Color("#ffcd65")
# Leave the street lamp at x=495 in the gap between the second and third mats.
const TABLES := [Vector2(343, 634), Vector2(443, 647), Vector2(566, 633)]
const SHIRTS := ["#f08a62", "#58aab4", "#9965ad", "#8bbb65", "#db6357", "#54908a"]
const MEALS := [["rice", "sweet_soup", "rice"], ["baked", "teapot", "snow"], ["rice", "sweet_soup", "baked"]]
const TOAST_AT := [3.85, 4.15, 4.46]


static func draw_tables(show: Node2D, time: float, extra_guests: bool, posing := false) -> void:
	var contributed: bool = show.player.life_rpg.state.fishing.gift > 0
	if contributed and not posing:
		var frame := 0 if show.reduced else int(time*4) % BAY.get_frame_count(&"work")
		show.draw_texture(BAY.get_frame_texture(&"work", frame), Vector2(523, 537))
		show.draw_texture(STOVE, Vector2(531, 565))
		if not show.reduced:
			_steam(show, Vector2(545, 568), time)
	# Bà Sáu starts the toast, then each table answers in turn.
	var lift := _gesture(time, 3.62, 4.13, 5.65, 6.27)
	if lift > 0 and not posing:
		var cup := Vector2(487, 555 - roundf(13 * lift))
		show._stroke(Vector2(482, 548), cup, show.SKIN, 2)
		show._piece("teacup", cup + Vector2(0, 3))
	for i in TABLES.size():
		var p: Vector2 = TABLES[i]
		var toast: float = time - TOAST_AT[i]
		_mat(show, p, i)
		if not posing:
			_back_guest(show, p, i, toast, extra_guests)
		show._piece("banquet", p, [Color.WHITE, Color("#fff1c6"), Color("#ffd5db")][i])
		for dish in 3:
			if contributed and dish == 1:
				show.draw_texture(FRIED, p - Vector2(12, 34))
			else:
				show._piece(MEALS[i][dish], p + Vector2((dish - 1) * 14, -15 if dish != 1 else -18))
		for side: int in [-1, 1]:
			var index := i * 2 + (1 if side > 0 else 0)
			if posing and time >= departure(index):
				show._piece("chair", p + Vector2(side * 34, 1))
			else:
				_diner(show, p + Vector2(side * 31, 1), index, -side, time, toast)
		if not show.reduced:
			_steam(show, p + Vector2(0, -29), time + i * 0.43)


static func departure(index: int) -> float:
	return 0.12 + 0.12 * index


static func _gesture(t: float, start: float, up: float, down: float, end: float) -> float:
	return smoothstep(start, up, t) * (1.0 - smoothstep(down, end, t))


static func _mat(show: Node2D, p: Vector2, index: int) -> void:
	var weave := Color("#78403a") if index == 1 else Color("#854938")
	show.draw_rect(Rect2(p + Vector2(-46, -16), Vector2(92, 24)), Color("#21162cc0"))
	show.draw_rect(Rect2(p + Vector2(-45, -17), Vector2(90, 23)), weave)
	for y: int in [-16, 3, 5]:
		show.draw_line(p + Vector2(-44, y), p + Vector2(44, y), Color("#ce8550"))
	for x in range(-43, 45, 4):
		show.draw_rect(Rect2(p + Vector2(x, 4), Vector2(2, 1)), GOLD)


static func _back_guest(show: Node2D, p: Vector2, i: int, t: float, extra: bool) -> void:
	var count := 2 if extra and i == 1 else 1
	for seat in count:
		var anchor := p + Vector2((seat * 2 - 1) * 11 if count == 2 else 0, -16)
		var lift := _gesture(t, 0.08, 0.69, 1.92, 2.85)
		var bob := roundf(lift * 2)
		show._piece("chair", anchor)
		var source: Texture2D = [VISITORS, RESIDENTS, MARKET][i] if seat == 0 else VISITORS
		var row: int = [4, 21, 0][i] if seat == 0 else 8
		show.draw_texture_rect_region(source, Rect2(anchor - Vector2(20, 30 + bob), Vector2(40, 27)),
			Rect2(0, 40 * row, 40, 27))
		var side := -1 if seat == 0 else 1
		var hand := anchor + Vector2(side * (12 + roundf(2 * lift)), -10 - roundf(14 * lift))
		show._stroke(anchor + Vector2(5 * side, -10), hand, show.SKIN)
		show._piece("teacup", hand + Vector2(0, 3))
		if t > 0.64 and t < 1.62 and seat == 0:
			show._chat(anchor - Vector2(0, 36), i)


static func _diner(show: Node2D, seat: Vector2, index: int, side: int, time: float, toast: float) -> void:
	var t := toast - (index % 2) * 0.14
	var lift := _gesture(t, 0.0, 0.62, 2.16, 2.95)
	var sip := _gesture(t, 1.5, 2.02, 2.48, 2.86)
	var eat := _gesture(fmod(time + index * 0.48, 2.45), 0.18, 0.88, 1.2, 1.97)
	var cup := t > -0.18 and t < 3.15
	var lean := roundf(3 * lift if cup else eat)
	var shirt := Color(SHIRTS[index])
	var body := seat + Vector2(side * lean, -11 - roundf(2 * lift))
	show._piece("chair", seat - Vector2(side * 3, 0))
	# Bent legs, shoes and lap stay on the seat as the upper body leans in.
	for leg: int in [-1, 1]:
		var knee := seat + Vector2(side * (6 + leg), -6 + leg * 2)
		var shoe := knee + Vector2(-side, 6)
		show._stroke(seat + Vector2(0, -7), knee, Color("#46516a"), 3)
		show._stroke(knee, shoe, Color("#495772"), 3)
		show._stroke(shoe, shoe + Vector2(side * 3, 0), Color("#edb76c"), 2)
	show._stroke(seat + Vector2(0, -8), body + Vector2(0, -3), shirt, 9)
	var source := VISITORS if index % 2 == 0 else MARKET
	var row := (index / 2) * 4 + (2 if side == 1 else 1)
	show.draw_texture_rect_region(source, Rect2(body - Vector2(20, 20), Vector2(40, 18)),
		Rect2(0, row * 40, 40, 18))
	var hand: Vector2
	if cup:
		hand = body + Vector2(side * roundf(10 + lift - 5 * sip), -3 - roundf(9 * lift - 5 * sip))
	else:
		hand = body + Vector2(side * roundf(10 - 4 * eat), -2 - roundf(4 * eat))
	var elbow := body + Vector2(side * 4, 2 - roundf(6 * lift))
	show._stroke(body - Vector2(0, 3), elbow, shirt.lightened(0.18), 4)
	show._stroke(elbow, hand, show.SKIN, 3)
	if cup:
		show._piece("teacup", hand + Vector2(0, 3))
		if t > 0.58 and t < 1.05:
			show._piece("spark", hand + Vector2(side * 5, -6))
	else:
		var tip := hand + Vector2(side * roundf(9 - 10 * eat), -4)
		for dy in 2:
			show.draw_line(hand + Vector2(0, dy * 2), tip + Vector2(0, dy), INK, 1)
		if eat > 0.32:
			show.draw_rect(Rect2(tip - Vector2(1, 1), Vector2(3, 3)), Color("#fff2bd"))


static func _steam(show: Node2D, p: Vector2, t: float) -> void:
	for i in 2:
		var age := fmod(t * 0.67 + i * 0.5, 1.0)
		for j in 4:
			var y := 12 * age + j
			var pos := p + Vector2(i * 4 - 2 + 1.6 * sin(y * 0.62 + t), -y)
			show.draw_rect(Rect2(pos.round(), Vector2(2, 1)), Color(1, 0.93, 0.82, 0.65 * (1 - age)))
