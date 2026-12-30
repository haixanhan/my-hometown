extends Node2D
## Dog detours and the farm crossing share one street performance slot.
const FOWL = preload("res://scripts/garden_flocks.gd")
const CROSS := Vector2(400,-368)
const PORCH := Vector2(123,315)
var humor: Node
var street: Node
var mode := ""
var bike: RefCounted
var pack := preload("res://scripts/dog_chase.gd").new()
var age := 0.0
var waiting := 0.0
var zone := ""
var eligible := false
var scan := 0.0
var spoke := false


func setup(manager: Node) -> void:
	humor = manager
	street = humor.street
	street.comedy = self
	add_child(pack)
	pack.setup(self)
	z_index = 2
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func holds(actor: RefCounted) -> bool:
	if humor.life.luck!=null and humor.life.luck.walk.cat==actor:
		return true
	if humor.life.incidents != null and humor.life.incidents.pet == actor:
		return true
	if actor==pack.dog:
		return true
	return mode=="H23" and actor==bike and bike.position.x>=CROSS.x-56 and age<5.5


func finish() -> void:
	if pack.dog!=null:
		pack.finish()
		return
	if mode=="H23":
		street._flocks.crossing = false
	if humor.active==mode:
		humor.dismiss()
	bike = null
	mode = ""
	spoke = false
	age = 0
	waiting = 0
	queue_redraw()


func _process(delta: float) -> void:
	var hero: Vector2 = street._player.global_position
	if pack.dog!=null:
		pack.tick(delta)
		return
	if mode=="H23":
		if not is_visible_in_tree() or not street._terrain.is_position_active(CROSS) or hero.distance_to(CROSS)>420 or not street._actors.has(bike):
			finish()
			return
		cross(delta)
		return
	pack.scan(delta)
	if mode!="":
		return
	if humor.life.incidents != null and humor.life.incidents.pet != null:
		return
	scan -= delta
	if scan>0:
		return
	scan = .15
	var next := ""
	if is_visible_in_tree() and street._clock.get_minutes() in range(360,1140) and street._weather.rain_intensity()<.65:
		if hero.distance_to(PORCH)<155:
			next = "H20"
		elif hero.distance_to(CROSS)<148:
			next = "H23"
	if next!=zone:
		zone = next
		eligible = zone!="" and humor.rng.randf()<.25
	if not eligible or not humor.ready_for(zone):
		return
	if zone=="H20":
		try_dog()
	else:
		try_flock()


func clear_segment(a: Vector2,b: Vector2) -> bool:
	var steps := ceili(a.distance_to(b)/6.0)
	for i in steps+1:
		if not humor.life._area.courier_clear(a.lerp(b,float(i)/maxi(steps,1))):
			return false
	return true


func try_dog() -> void:
	for pet in street._actors:
		if pet.id!="neighborhood/pets/0" or street.play.dog==pet or pet.position.y>335:
			continue
		for vehicle in street._actors:
			if vehicle.mode!=&"scooter" or vehicle.facing_left or absf(vehicle.position.y-275)>4:
				continue
			var gap: float = pet.position.x-vehicle.position.x
			if gap>=42 and gap<=110 and vehicle.sprite!=null and pack.begin(pet,"H20",vehicle):
				humor.cooldown = 90
				return


func try_flock() -> void:
	if not humor.in_view(CROSS) or not clear_segment(CROSS-Vector2(0,48),CROSS+Vector2(0,48)):
		return
	var route: Array[Vector2] = [Vector2(2,CROSS.y),Vector2(667,CROSS.y)]
	if not clear_segment(route[0],route[1]):
		return
	bike = street._spawn(&"vehicle",route,6,119.0,&"scooter")
	street._flocks.crossing = true
	eligible = false
	mode = "H23"


func cross(delta: float) -> void:
	if bike.position.x<CROSS.x-56:
		waiting += delta
		if waiting>7:
			finish()
		return
	age += delta
	if age>=2.65 and not spoke:
		spoke = true
		if bike.sprite!=null:
			humor.say("H23",bike.sprite)
	if age>6.2:
		finish()
	queue_redraw()


func _draw() -> void:
	if mode!="H23":
		return
	for i in 3:
		var u := smoothstep(.65*i,2.9+.65*i,age)
		if i==2:
			u = .5*smoothstep(1.3,2.65,age)-.33*smoothstep(2.65,3.35,age)+.83*smoothstep(3.45,5.1,age)
		var point := CROSS+Vector2((i-1)*9+roundf(sin(7*u)*3),roundf(47-94*u))
		var back := (i==2 and age>=2.65 and age<3.45) or (i==0 and age>2.9 and age<4.1)
		draw_set_transform(point,0,Vector2(-1 if back else 1,1))
		var frame := int(age*12)%6 if u>0 and u<1 else 6
		var row := FOWL.Pose.HEN if i==0 else FOWL.Pose.CHICK
		var alpha := smoothstep(0,.6,waiting)*(1-smoothstep(5.55,6.2,age))
		draw_rect(Rect2(-6,-1,12,3),Color(.25,.15,.11,.4*alpha))
		draw_texture_rect_region(FOWL.SHEET,Rect2(Vector2(-16,-21),FOWL.FRAME),
			Rect2(Vector2(frame,row)*FOWL.FRAME,FOWL.FRAME),Color(1,1,1,alpha))
	draw_set_transform(Vector2.ZERO)
