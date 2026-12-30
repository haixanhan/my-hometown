extends "res://scripts/incident_art.gd"

const SHEET := preload("res://assets/characters/dog_chase.png")
const SKY := Color("62dfff")
const HOT := Color("ff5a37")
const MARKS := {
	"alert":[".###.",".###.",".###.",".###.","..#..","..#..",".....",".###.",".###."],
	"lost":[".#####.","##...##",".....##","...###.","..##...","..##...",".......","..##...","..##..."],
	"mad":["..##...##..","...#...#...","...#...#...","###.....###","...........","...........","...........","###.....###","...#...#...","...#...#...","..##...##.."],
	"heart":[".###.###.","#########","#########","#########",".#######.","..#####..","...###...","....#...."],
	"sweat":["......##.","..#..###.",".##..##..",".##......",".....####","......###","........."],
	"sleep":["######","...##.","..##..",".##...","######"]}


static func mark(c: Node2D, point: Vector2, id: String, color: Color) -> void:
	var pixels: Array = MARKS[id]
	var corner := point.round()-Vector2(floori(pixels[0].length()*.5),floori(pixels.size()*.5))
	for edge in [true,false]:
		for y in pixels.size():
			for x in pixels[y].length():
				if pixels[y][x]=="#":
					var at := corner+Vector2(x,y)
					if edge:
						box(c,at-Vector2.ONE,3,3,INK)
					else:
						box(c,at,1,1,color)


static func draw_scene(c: Node2D) -> void:
	var pos: Vector2 = c.lead.at.round()
	var t: float = c.age
	var play: bool = c.kind=="D07" or (c.twist=="D13" and c.switched)
	if c.partner!=null:
		animal(c,c.partner,true)
	animal(c,c.lead,false)
	var target: Vector2 = c.target()
	if target.is_finite() and c.phase in ["notice","warn","run"]:
		var top := target+Vector2(13,-32)
		if c.phase=="notice":
			mark(c,top,"heart" if play else "alert",HOT if play else GOLD)
		elif play:
			mark(c,top,"heart",HOT)
		elif c.cat==null:
			mark(c,top+Vector2(0,sin(t*18)*2),"sweat",SKY)
	if c.kind=="R01" and c.twist!="D13" and c.clock<1.7:
		label(c,c.hero.global_position+Vector2(32,-7-c.clock*11),"−8 NL",CREAM)
	if c.gain>0 and c.phase=="brake":
		label(c,c.hero.global_position+Vector2(30,-10-t*12),"+%d NL"%c.gain,Color("a8ffae"))
	if c.phase=="brake" and c.twist=="D11":
		mark(c,c.lead.home+Vector2(0,-29),"alert",GOLD)
	if c.phase=="brake" and c.twist=="D09" and c.switched:
		for i in 8:
			box(c,pos+Vector2((i-4)*t*10,-18*sin(t*PI)+i%3),2,3,SKY)


static func animal(c: Node2D, runner: RefCounted, second: bool) -> void:
	var p: Vector2 = runner.at.round()
	var t: float = c.age
	var direction: Vector2 = runner.facing
	var moving: bool = c.phase in ["run","return"]
	var run: bool = c.phase=="run"
	var play: bool = c.kind=="D07" or (c.twist=="D13" and c.switched)
	var icon := p+Vector2(0,-29)
	var frame := 8
	if moving:
		frame = int(runner.stride/5.5)%8
		if run and runner.running:
			for i in runner.prints.size():
				var foot: Vector2 = runner.prints[i]
				var offset := Vector2(0,-1-i%2*2)
				box(c,foot+offset,3,2,Color("69432499"))
				dot(c,foot+Vector2((i%2)*5,-4-fmod(c.clock*15+i*3,8)),2,Color("ffdd9988"))
			for i in 3:
				var start := p-direction*(20+i%2*4)+direction.orthogonal()*(i-1)*4-Vector2(0,10)
				c.draw_line(start.round(),(start-direction*(6+i*2)).round(),CREAM,1)
			if play:
				mark(c,icon,"heart",HOT)
			elif fmod(t,.45)<.36:
				mark(c,icon+Vector2(0,sin(t*18)),"mad",HOT)
		if run and not runner.running:
			mark(c,icon,"heart" if play else "mad",HOT)
			frame = 12 if play else (8 if fmod(t,.4)<.2 else 9)
	elif c.phase=="notice":
		mark(c,icon+Vector2(0,-5*sin(t*7.5)),"alert",GOLD)
	elif c.phase=="warn":
		frame = 9 if fmod(t,.21)<.14 else 8
		mark(c,icon,"heart" if play else "mad",HOT)
	else:
		frame = 10 if t<.24 else 11
		if play:
			frame = 12
			mark(c,icon-Vector2(0,6*t),"heart",HOT)
		elif c.twist=="D15":
			frame = 13
			mark(c,icon-Vector2(0,5*t),"sleep",SKY)
		elif c.twist=="D12" and c.switched:
			mark(c,icon-Vector2(5,0),"alert",GOLD)
			mark(c,icon+Vector2(5,0),"lost",CREAM)
		else:
			mark(c,icon,"lost",CREAM)
		if t<.35:
			for i in 6:
				dot(c,p+Vector2((i-3)*(4+10*t),-i%3-8*t),2,Color("ffe2acce"))
		p.y += roundf(sin(16*t))
	var row := 0
	if absf(direction.y)>absf(direction.x)*1.45 and moving:
		row = 1 if direction.y>0 else 2
	box(c,p-Vector2(11,1),22,3,Color("391b254f"))
	c.draw_set_transform(p,0,Vector2(-1 if row==0 and direction.x<0 else 1,1))
	var tone := Color("e3be96") if second else Color.WHITE
	c.draw_texture_rect_region(SHEET,Rect2(-24,-27,48,32),Rect2(frame*48,row*32,48,32),tone)
	c.draw_set_transform(Vector2.ZERO)
