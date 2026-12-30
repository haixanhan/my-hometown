extends Node2D

const CUSTOMER = preload("res://scripts/pho_customer.gd")
const ART = preload("res://scripts/pho_art.gd")
const DRAW = preload("res://scripts/pho_diner_art.gd")
const KITCHEN = preload("res://assets/tilesets/pho_kitchen.png")
const SCENES = preload("res://scripts/pho_encounters.gd")
const PLAYER_SEAT := Vector2(-42,120)
const HOURS := [[300,0,1],[360,1,2],[540,5,8],[660,2,4],[780,4,6],[960,0,2],[1080,2,4],[1260,4,6],[1380,1,2],[1440,0,1]]
var guests: Array[CUSTOMER] = []
var _idle: Array[CUSTOMER] = []
var dirty: Array[int] = []
var scenes := SCENES.new()
var sound := preload("res://scripts/pho_ambience.gd").new()
var rng := RandomNumberGenerator.new()
var life: Node
var running := false
var raining := false
var target := 0
var period := -1
var day := -1
var elapsed := 0.0
var next_guest := 0.0
var serving := -1
var cleaning := false
var trip := 0.0
var _frame := -1
var _dining := false


func setup(owner_life: Node, counter: Vector2) -> void:
	life = owner_life
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	position = counter - Vector2(8,14)
	z_index = 1
	life._outdoors.add_child(self)
	for i in 8:
		_idle.append(CUSTOMER.new())
	add_child(sound)
	sound.position = Vector2(0,45)


func cat_available() -> bool:
	return QuestManager.get_quest_status("find_lost_cat") == QuestManager.QuestStatus.COMPLETED and not life.get_parent().lost_cat.is_following


func _spawn(initial: bool) -> void:
	var seats: Array[int] = []
	var looks: Array[int] = []
	seats.assign(CUSTOMER.SEATS)
	for i in 8:
		looks.append(i)
	for guest in guests:
		seats.erase(guest.seat)
		looks.erase(guest.look)
	for index in dirty:
		seats.erase(index)
	if seats.is_empty() or looks.is_empty() or _idle.is_empty():
		return
	var seat := seats[rng.randi_range(0,mini(2,seats.size()-1))]
	var look := looks[rng.randi_range(0,looks.size()-1)]
	var fraction := rng.randf_range(.03,.78) if initial else 0.0
	var diner: CUSTOMER = _idle.pop_back()
	diner.arrive(seat,look,fraction,rng)
	guests.append(diner)


func clear_tables() -> void:
	scenes.stop()
	_idle.append_array(guests)
	guests.clear()
	dirty.clear()
	serving = -1
	next_guest = 0.0


func _schedule() -> void:
	var minute: int = life._clock.get_minutes()
	var slot := 0
	while slot < HOURS.size()-1 and minute >= HOURS[slot][0]:
		slot += 1
	var today: int = life._clock.get_day()
	if slot == period and day == today:
		return
	if day != today:
		clear_tables()
	day = today
	period = slot
	target = rng.randi_range(HOURS[slot][1],HOURS[slot][2])
	if not running or guests.is_empty():
		for i in target:
			_spawn(true)
	elif guests.size() > target:
		for i in guests.size()-target:
			var guest := guests[i]
			if guest.phase == "eat":
				guest.age = maxf(guest.age,guest.duration-5-2*i)


func _process(delta: float) -> void:
	if not is_visible_in_tree() or life._player.global_position.distance_squared_to(global_position) > 490*490:
		if running:
			sound.silence()
			clear_tables()
			running = false
			queue_redraw()
			period = -1
		return
	_schedule()
	running = true
	var wet: bool = life._area.quest_rain_active()
	if wet and not raining:
		scenes.delay = minf(scenes.delay,2.0)
	raining = wet
	if life._clock._is_time_paused():
		return
	elapsed += delta
	sound.mix(delta,guests.size(),raining)
	var eating: bool = life.action.mode == "dine"
	if eating and not _dining:
		scenes.stop()
		sound.play("pour",Vector2.ZERO)
		dirty.erase(8)
		# Requeue interrupted work. Never make the player wait on the crowd.
		serving = -1
	elif not eating and _dining:
		dirty.append(8)
	elif eating and life.action.elapsed >= 1.13 and life.action.elapsed-delta < 1.13:
		sound.play("bowl",PLAYER_SEAT)
	_dining = eating
	if not eating:
		scenes.tick(delta,self)
		if scenes.joke=="" and life.humor.active!="H14":
			_service(delta)
	var paying := false
	for customer in guests:
		if customer.phase == "money":
			paying = true
	for i in range(guests.size()-1,-1,-1):
		var guest := guests[i]
		var before := guest.phase
		if before == "pay" and paying and guest.at.y < 47:
			continue
		guest.advance(delta)
		if guest.phase == "money":
			paying = true
		if before == "rise" and guest.phase == "pay":
			dirty.append(guest.seat)
		if guest.phase == "gone":
			_idle.append(guest)
			guests.remove_at(i)
		if guest.sound != "":
			sound.play(guest.sound,guest.at)
	next_guest -= delta
	if guests.size() < target and next_guest <= 0:
		next_guest = rng.randf_range(5,11)
		_spawn(false)
	if int(elapsed*15) != _frame:
		_frame = int(elapsed*15)
		queue_redraw()


func _service(delta: float) -> void:
	if serving < 0:
		trip = 0
		cleaning = false
		for guest in guests:
			if guest.phase == "order" and guest.age > 1.5:
				serving = guest.seat
				sound.play("pour",Vector2.ZERO)
				return
		if not dirty.is_empty():
			serving = dirty.front()
			cleaning = true
		return
	var before := trip
	trip += delta
	if before < 1.75 and trip >= 1.75:
		sound.play("bowl",CUSTOMER.TABLES[serving/3])
		if cleaning:
			dirty.erase(serving)
		else:
			for guest in guests:
				if guest.seat == serving:
					guest.change("eat")
					break
	if trip > 3.5:
		serving = -1


func _draw() -> void:
	if not running:
		return
	_draw_kitchen()
	for index in dirty:
		if index == 8 and _dining:
			continue
		DRAW.bowl(self,CUSTOMER.TABLES[index/3]+Vector2((index%3-1)*22,-1),0,elapsed,false)
	for guest in guests:
		if guest.phase in ["sit","order","eat","rise"]:
			_draw_guest(guest)
	for guest in guests:
		if guest.phase not in ["sit","order","eat","rise"]:
			_draw_guest(guest)
	_draw_chef()
	if scenes.current >= 0:
		_draw_encounter()


func _draw_kitchen() -> void:
	draw_texture(KITCHEN,Vector2(-108,-68))
	for i in 4:
		var h := 2 + int(elapsed*9+i*3)%4
		draw_rect(Rect2(-54+i*6, -9-h,4,h),Color("#ff8728"))
		draw_rect(Rect2(-53+i*6, -10,2,2),Color("#fff095"))
	ART.steam(self,Vector2(-43,-28),elapsed)
	var fan := Vector2(28,-24)
	draw_circle(fan,9,ART.INK)
	draw_circle(fan,8,Color("#849889"))
	for i in 4:
		var end := fan+(Vector2.RIGHT.rotated(elapsed*7+i*PI/2)*6).round()
		draw_line(fan,end,Color("#384d48"),3)
	draw_circle(fan,2,DRAW.MILK)
	for side in [-1,1]:
		var x: int = side*64
		for i in 9:
			var y := 12+roundi(sin(elapsed*2+i*.6))
			var color := Color("#aa392b") if i%2 == 0 else Color("#eec892")
			draw_rect(Rect2(x-36+i*8,y,8,5),ART.INK)
			draw_rect(Rect2(x-35+i*8,y,7,4),color)
		for dx in [-34,34]:
			draw_line(Vector2(x+dx,10),Vector2(x+dx,20),ART.INK)
			draw_circle(Vector2(x+dx,21),2,Color("#ffdb87"))
		# A cord across the lower tables holds a second light and pennants.
		for i in 8:
			var px := x-36+9*i
			var a := Vector2(px,74+roundf(sin(i*PI/8)*5))
			var b := Vector2(px+9,74+roundf(sin((i+1)*PI/8)*5))
			draw_line(a,b,Color("#6a4e35"))
			if i in [0,2,5,7]:
				var mid := (a+b)*.5
				var tip := mid+Vector2(roundf(sin(elapsed*3+i)*2),5)
				draw_colored_polygon(PackedVector2Array([a+Vector2(1,0),b-Vector2(1,0),tip]),Color("#ae4032") if i%2 else Color("#f4b44d"))
		for dy in [56,120]:
			var edge := Vector2(x+side*35,dy+8)
			DRAW.box(self,edge-Vector2(4,6),8,5,Color("#b24829"))
			for i in 4:
				draw_line(edge+Vector2(i*2-4,-6),edge+Vector2(i*3-6,-11-i%3),Color("#40884d"),2)
	if raining:
		for x in [-100,100]:
			draw_line(Vector2(x,5),Vector2(x,12+int(elapsed*30)%8),Color("#aaccddaa"))


func _draw_chef() -> void:
	if not _dining and (life.humor.active=="H14" or scenes.joke in ["H13","H15"]):
		DRAW.walker(self,Vector2.ZERO,8,0,0)
		if scenes.joke=="H15":
			for side in [-1,1]:
				DRAW.hand(self,Vector2(side*7,-13),Vector2(-side*4,-10))
		else:
			var reach := minf(1.0,(3.5-life.humor.remaining)*2) if scenes.joke=="" else 1.0-smoothstep(.45,1.4,scenes.elapsed)
			var palm := Vector2(6+roundf(7*reach),-16+roundf(9*reach))
			DRAW.bowl(self,Vector2(12,-4),.9,elapsed,false)
			DRAW.hand(self,Vector2(5,-13),palm)
			if scenes.joke=="H13":
				DRAW.box(self,palm,5,3,Color("#86bc55"))
		return
	var step := trip
	if scenes.joke=="H16":
		step = minf(3.5,scenes.elapsed)
	var table: int = scenes.actors[0].seat/3 if scenes.joke=="H16" else serving/3
	var icon: Texture2D = ART.SOUP
	var carry := not cleaning or scenes.joke=="H16"
	if _dining:
		step = life.action.elapsed * 1.55
		table = 2
		icon = life.action._icon
		carry = true
	if (serving < 0 and not _dining and scenes.joke!="H16") or step >= 3.5:
		var busy := guests.size() >= 4
		var task := int(elapsed/3)%8
		var stops := [-23,-23,0,11,0,-23,-10,0]
		var x := lerpf(stops[(task+7)%8],stops[task],smoothstep(0,.55,fmod(elapsed,3)))
		var p := Vector2(roundf(x),0)
		var wave := roundi(sin(elapsed*6)*4)
		if task in [0,1,5]:
			ART.chef(self,p,int(elapsed*5)%8)
			var ladle := Vector2(-42+wave,-27+roundf(cos(elapsed*5)*2))
			draw_line(p+Vector2(-7,-13),ladle,ART.INK,3)
			draw_line(p+Vector2(-7,-13),ladle,Color.SILVER)
			draw_circle(ladle,2,Color("#f9cc73"))
		else:
			DRAW.walker(self,p,8,0,0)
			var a := p+Vector2(6,-14)
			match task:
				2:
					var wipe := p+Vector2(6+wave*2,-5)
					DRAW.hand(self,a,wipe)
					DRAW.box(self,wipe,8,3,DRAW.MILK)
				3:
					DRAW.box(self,p+Vector2(6,-7),9,3,Color("#c66e4c") if busy else Color("#86bc55"))
					DRAW.hand(self,a,p+Vector2(7,-10+wave))
					draw_line(p+Vector2(6,-10+wave),p+Vector2(14,-10+wave),Color.SILVER,2)
				4:
					var reach := p+Vector2(5,-18+wave)
					DRAW.hand(self,a,reach)
					DRAW.box(self,reach-Vector2(3,3),5,4,DRAW.MILK if busy else DRAW.BLUE)
				6:
					for i in 3:
						DRAW.box(self,p+Vector2(3,-6-i*3),9,2,DRAW.MILK)
					DRAW.hand(self,a,p+Vector2(7,-15+wave))
				7:
					DRAW.bowl(self,p+Vector2(6,-6),.85,elapsed,raining)
					DRAW.hand(self,a,p+Vector2(8+wave,-15))
					for i in 3:
						draw_rect(Rect2(p+Vector2(5+i*2,-14+int(elapsed*14+i*3)%8),Vector2(2,2)),Color("#77b14f"))
		return
	var end: Vector2 = CUSTOMER.TABLES[table]
	var dist := 1.0-absf(step-1.75)/1.75
	var lane := signf(end.x)*20*smoothstep(0,.20,dist)
	var pos := Vector2(lane+signf(end.x)*4*smoothstep(.70,1,dist),lerpf(2,end.y+5,minf(1,dist*1.25))).round()
	var dir := 0 if step < 1.75 else 1
	if dist > .80:
		dir = 2 if end.x < 0 else 3
	DRAW.walker(self,pos,8,dir,elapsed)
	var tray := pos+Vector2(signf(end.x)*(6+roundf(dist*8)),-8)
	if not carry and step >= 1.75:
		DRAW.bowl(self,tray,0,elapsed,false)
	elif carry and step < 1.75:
		draw_texture_rect(icon,Rect2(tray-Vector2(7,9),Vector2(14,14)),false)
	elif not carry and dist > .82:
		DRAW.box(self,tray,7,3,DRAW.MILK)


func _draw_guest(g: CUSTOMER) -> void:
	var p := g.at.round()
	if g.phase in ["arrive","leave","money","pay"]:
		DRAW.walker(self,p,g.look,g.facing,g.age if g.phase != "money" else 0.0)
		if g.phase == "money":
			DRAW.box(self,p+Vector2(7,-20),7,4,Color("#aaca82"))
		return
	var act := g.motion
	var u := g.progress
	var left := 1-g.portion if g.phase == "eat" else -1.0
	var side := 1 if g.seat%3 == 0 else -1
	if g.phase in ["sit","rise"]:
		act = "stand"
		u = g.age/.68
		var slide := u if g.phase == "sit" else 1-u
		p.y -= roundi((1-slide)*5)
		var stool := g.chair+Vector2(-7,-12-roundf((1-slide)*5))
		DRAW.box(self,stool,14,6,Color("#237b84") if g.seat%3==1 else Color("#d94030"))
		draw_line(stool+Vector2(2,1),stool+Vector2(12,1),DRAW.MILK)
		if g.phase == "rise":
			left = 0
	elif g.special != "":
		act = g.special
		if act=="H16" and scenes.elapsed>=1.75:
			left = 1
		u = scenes.elapsed/5.6
		if scenes.actors.size() == 2:
			side = 1 if p.x < scenes.actors[1-scenes.actors.find(g)].at.x else -1
	DRAW.seated(self,p,g.look,act,u,elapsed+g.offset,left,raining,g.special != "",side)
	if g.look == 5:
		DRAW.box(self,p+Vector2(-7,10),10,5,Color("#b87539"))
		draw_arc(p+Vector2(-2,10),4,PI,2*PI,8,ART.INK)


func _draw_encounter() -> void:
	var g := scenes.actors[0]
	if g.special == "cat":
		var sprite: AnimatedSprite2D = life.get_parent().lost_cat._sprite
		var cat := sprite.sprite_frames.get_frame_texture(sprite.animation,int(elapsed*5)%sprite.sprite_frames.get_frame_count(sprite.animation))
		var x := roundi(48*pow(absf(scenes.elapsed/2.8-1),3))
		var tail := g.at+Vector2(x+6,13)
		var tip := tail+Vector2(roundf(5*sin(elapsed*8)),-7)
		draw_line(tail,tip,ART.INK,3)
		draw_line(tail,tip,Color("#c98646"))
		draw_texture_rect(cat,Rect2(g.at+Vector2(x-12,1),Vector2(24,24)),false)
	if scenes.elapsed > 4.7 or not AudioManager.chatter or life.get_parent().interaction_manager.is_gameplay_input_locked():
		return
	var line: String = SCENES.LINES[scenes.current]
	var font := ThemeDB.fallback_font
	var width := ceilf(font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x)
	var p := g.at-Vector2(roundf(width*.5),47)
	DRAW.box(self,p-Vector2(4,10),int(width)+8,15,Color("#fff3ce"))
	draw_string(font,p,line,HORIZONTAL_ALIGNMENT_LEFT,-1,10,ART.INK)
