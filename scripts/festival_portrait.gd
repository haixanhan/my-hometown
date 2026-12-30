extends Node2D
## Posed guests use the same yard coordinates and tables as the banquet.
const ART = preload("res://scripts/festival_performance.gd")
const CAST = preload("res://scripts/main_story_point.gd")
const PHO = preload("res://scripts/pho_art.gd")
const PEOPLE = preload("res://assets/characters/cast/passersby.png")
const PETS = preload("res://assets/characters/street_life.png")
const BREAD = preload("res://assets/items/banh_mi.png")
var rows: Array[Array] = []
var moment: String
var show_node: Node2D
var clock := 0.0
var countdown := -1.0
var frozen := false
var lantern := "star"
var lion := false
var fireworks := false


func arrange(story: Node, life: RefCounted) -> void:
	lion = story.festival.program >= ART.FESTIVAL.Program.PARADE
	fireworks = story.festival.program == ART.FESTIVAL.Program.FIREWORKS
	lantern = "star" if story.festival.response("children_lanterns") == "teach" else "carp"
	var back := ["v0", "worker", "v2", "v4", "v6", "v7"]
	var middle := ["alley", "bay", "hai", "hero", "tuan", "man"]
	var front := ["clap", "child", "drummer", "carry"]
	var options := ["dog", "cat", "late", "ears", "pets", "butterfly", "peace"]
	for id: String in ["invite_mai", "invite_sau", "invite_lan"]:
		if story.state.did(id):
			if middle.size() < 7:
				middle.append(id)
			else:
				back[2 if id == "invite_sau" else 4] = id
	if middle.size() < 7:
		middle.append("v8")
	if story.state.did("invite_lan"):
		options.append("bread")
	if life.pho.flags.has("festival"):
		back.append("pho")
		options.append("soup")
	if life.fishing.gift > 0:
		front.append("v11")
	if fireworks:
		options.append("spark")
	rows = [back, middle, front]
	# Avoid consuming the gameplay random stream.
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	moment = options[rng.randi_range(0, options.size() - 1)]


func _piece(key: String, p: Vector2) -> void:
	var a: Array = ART.ATLAS.data.sprites[key]
	var size := Vector2(a[2], a[3])
	draw_texture_rect_region(ART.SHEET, Rect2(p - Vector2(a[4], a[5]), size), Rect2(Vector2(a[0], a[1]), size))


const BANQUET = preload("res://scripts/festival_banquet.gd")
const PHONE := Vector2(443, 621)


func update_poses() -> void:
	var foot := Vector2(477,604).lerp(Vector2(455,592),smoothstep(0.27,1.22,clock))
	show_node.hero.position = foot.round() - show_node.position - Vector2(0,16)
	show_node.hero.z_index = 2
	queue_redraw()


func _draw() -> void:
	if fireworks:
		_celebration()
	if lion:
		_lion_pair()
	for r in rows.size():
		var row := rows[r]
		for i in row.size():
			var id: String = row[i]
			if id == "hero":
				continue
			var foot := Vector2(455 + (i-(row.size()-1)*0.5)*[32,32,31][r], [568,592,614][r])
			if r == 0 and row.size() == 7:
				if lion:
					foot.y -= 3
				else:
					foot.x -= 16
			if lion:
				foot.x = 455 + (foot.x - 455) * 0.87
			var start := foot + Vector2(-45 if foot.x < 455 else 45,15)
			var delay := i*0.09
			if r == 0 and i < 6:
				start = BANQUET.TABLES[i/2] + Vector2(-31 if i%2 == 0 else 31,1)
				delay = BANQUET.departure(i)
				if not frozen and clock < delay:
					continue
			elif id == "tuan":
				start = Vector2(399,568)
				foot = Vector2(425,634).lerp(foot,clampf(countdown/(2.85 if moment == "late" else 1.8),0,1))
				delay = 0
			var progress := 1.0 if frozen else smoothstep(delay, delay+0.95, clock)
			var p := start.lerp(foot,progress)
			if not frozen:
				var walking := progress < 1 or (id == "tuan" and countdown >= 0 and foot.y > 592)
				p.y += roundf(sin(clock*(19 if walking else 3)+i)*(2 if walking else 0.6))
				if r == 0:
					p.y += 5*(1-smoothstep(delay,delay+0.18,clock))
			_person(id,p.round(),i,progress < 1)
	if moment in ["dog","pets"]:
		_pet(Vector2(517,643),3 if moment == "pets" else 2)
	if moment == "pets":
		_pet(Vector2(389,645),4)
	if moment == "spark":
		for i in 6:
			_piece("spark",Vector2(389+i*27,506+i%2*5))
	if moment == "butterfly":
		var pos := Vector2(476,541)+Vector2(cos(clock*3)*5,sin(clock*5)*3).round()
		for side in [-1,1]:
			draw_circle(pos+Vector2(side*2,-1),2,Color("#fff293"))
		draw_rect(Rect2(pos,Vector2(1,3)),ART.INK)
	if moment == "ears":
		for x in [-5,3]:
			draw_rect(Rect2(455+x,555,3,9),ART.SKIN)
	if clock > 0.85:
		var phone := Vector2(429,616).lerp(PHONE, smoothstep(0.85,1.25,clock)).round()
		if clock < 1.35:
			draw_line(Vector2(431,625),phone + Vector2(0,4),ART.SKIN,2)
		draw_rect(Rect2(phone,Vector2(13,7)),ART.INK)
		draw_rect(Rect2(phone+Vector2.ONE,Vector2(11,5)),Color("#6da6af"))
		draw_rect(Rect2(phone+Vector2(2,2),Vector2(3,3)),ART.INK)
		draw_rect(Rect2(phone+Vector2(3,3),Vector2.ONE),Color.WHITE)


func _lion_pair() -> void:
	var beat := 0.0 if frozen or show_node.reduced else sin(clock*5.0)
	var lift := roundf(beat*3)
	for facing: int in [-1,1]:
		var anchor := Vector2(455 + facing*127, 598)
		var flip := Vector2(facing, 1)
		draw_set_transform(anchor, 0, flip)
		_piece("lion_shadow", Vector2(0,1))
		for x in [-9,10]:
			for side in [-1,1]:
				var toe := Vector2(x+side*5,-roundf(maxf(0,side*beat)*3))
				var knee := Vector2(x+side*4-2,-9)
				draw_line(Vector2(x,-20),knee,Color("#c73d34"),5)
				draw_line(knee,toe,Color("#ef6027"),4)
				draw_line(toe-Vector2(3,0),toe+Vector2(3,0),ART.GOLD,3)
		draw_set_transform(anchor+Vector2(8*facing,-4),facing*0.1*beat,flip*0.8)
		_piece("lion_body",Vector2.ZERO)
		draw_set_transform(anchor+Vector2(-8*facing,-13-lift),facing*(-0.11+0.09*beat),flip*0.83)
		_piece("lion_head",Vector2.ZERO)
	draw_set_transform(Vector2.ZERO)


func _celebration() -> void:
	# Fade only the upper roofs into the night. Never paint over the rows of guests.
	for y in range(450,536,2):
		var shade := 0.86*(1.0-smoothstep(483,536,y))
		draw_rect(Rect2(220,y,480,2),Color(0.075,0.04,0.19,shade))
	var still: bool = frozen or show_node.reduced
	for i in 3:
		var center: Vector2 = [Vector2(369,505),Vector2(458,503),Vector2(548,508)][i]
		var tint: Color = [Color("#ffab52"), Color("#ff769c"), Color("#65e7ff")][i]
		var phase := 0.75 if still else fmod(clock*0.64+i*0.31,1.0)
		phase = lerpf(phase,0.75,smoothstep(2.4,3.0,countdown))
		var radius := (26 if i == 1 else 24)*sqrt(phase)
		var alpha := 1.0-smoothstep(0.82,1.0,phase)
		draw_circle(center,radius,Color(tint,0.09*alpha))
		draw_circle(center + Vector2(0,1),2,Color("#fff9bb", alpha))
		for j in 24:
			var ray := Vector2.RIGHT.rotated(TAU*j/24.0+i)
			var length := radius*(0.72 if j%2 else 1.0)
			var trail := center + ray*length
			draw_line((center+ray*length*0.46+Vector2(0,1)).round(),(trail+Vector2(0,phase*phase*6)).round(),Color(tint,alpha*0.55),1)
			for k in 5:
				var p := center+ray*length*(1.0-k*0.14)
				p.y += phase*phase*(6-k)
				var color := tint.lerp(Color("#fffacd"),0.8 if k==0 else 0.1)
				draw_rect(Rect2(p.round(),Vector2.ONE*(2 if k==0 else 1)),Color(color,alpha*(1-k*0.15)))
	for i in 4:
		var pos: Vector2 = [Vector2(319,514),Vector2(411,510),Vector2(502,517),Vector2(588,500)][i]
		if not still:
			pos += Vector2(sin(clock+i)*3,8*sin(clock*0.7+i))*(1.0-smoothstep(2.0,3.0,countdown))
		ART.paper_lantern(self,pos,6 if i%2 else 5,i,clock,still)


func _pet(p: Vector2, row: int) -> void:
	draw_texture_rect_region(PETS,Rect2(p-Vector2(24,26),Vector2(48,32)),Rect2(int(clock*8)%6*48,row*32,48,32))


func _person(id: String, p: Vector2, index: int, walking: bool) -> void:
	draw_rect(Rect2(p-Vector2(10,1),Vector2(20,3)),Color("#28173390"))
	var frames: SpriteFrames = CAST.GUESTS.get(id)
	if id == "man":
		frames = CAST.CO_MAN
	if id == "bay":
		frames = CAST.CHU_BAY
	if frames:
		var clip := &"walk_up" if walking and frames.has_animation(&"walk_up") else &"idle_down"
		var tex := frames.get_frame_texture(clip,int(clock*8)%frames.get_frame_count(clip) if walking else 0)
		draw_texture(tex,p-Vector2(tex.get_width()/2.0,tex.get_height()/2.0+14))
	elif id == "pho":
		PHO.chef(self,p,0)
		draw_texture_rect(PHO.SOUP,Rect2(p.x+3,p.y-18,15,15),false)
		if moment == "soup":
			PHO.steam(self,p+Vector2(12,-15),clock)
	elif id in ["clap","carry"]:
		_piece(id,p)
	elif id.begins_with("v"):
		draw_texture_rect_region(PEOPLE,Rect2(p-Vector2(20,34),Vector2(40,40)),Rect2(int(clock*10)%6*40 if walking else 240,int(id.substr(1))*160 + (40 if walking else 0),40,40))
	else:
		var row: int = ["tuan","hai","worker","child","drummer"].find(id)
		draw_texture_rect_region(CAST.STORY_CAST,Rect2(p-Vector2(20,34),Vector2(40,40)),Rect2(0,row*40,40,40))
	if id == "alley" and moment == "cat":
		draw_texture_rect_region(PETS,Rect2(p.x-10,p.y-42,22,15),Rect2(0,128,48,32))
	if id == "tuan" and moment == "late" and frozen:
		draw_line(p+Vector2(10,-26),p+Vector2(14,-29),ART.GOLD,2)
		draw_line(p+Vector2(12,-23),p+Vector2(16,-23),ART.GOLD,2)
	if id == "invite_lan" and moment == "bread":
		draw_texture_rect(BREAD,Rect2(p.x+6,p.y-30,16,16),false)
	if id == "child":
		_piece(lantern,p+Vector2(-12,-8))
	if id == "tuan" and countdown < 0:
		return
	if moment == "peace" or id == "tuan" or (id == "invite_mai" and index%2 == 0):
		var hand := p+Vector2(10,-15)
		draw_line(hand+Vector2(-3,4),hand,ART.INK,4)
		draw_line(hand+Vector2(-3,4),hand,ART.SKIN,2)
		draw_rect(Rect2(hand-Vector2(1,1),Vector2(4,3)),ART.SKIN)
		for side in [-1,1]:
			var tip := hand+Vector2(0.5+side*2.5,-4)
			draw_line(hand+Vector2(0.5,0),tip,ART.INK,3)
			draw_line(hand+Vector2(0.5,0),tip,ART.SKIN,1)
