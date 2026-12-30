extends RefCounted
## The target leaves a short trail around bends. Record the actual chase separately for the return.
var road: Node
var at: Vector2
var home: Vector2
var facing := Vector2.RIGHT
var trail: Array[Vector2] = []
var path: Array[Vector2] = []
var prints: Array[Vector2] = []
var stride := 0.0
var stuck := 0.0
var running := false


func _init(source: Node, point: Vector2, target: Vector2) -> void:
	road = source
	home = point
	at = point
	path.append(home)
	trail.append(target)
	look(target)


func look(goal: Vector2) -> void:
	if goal.distance_to(at)>1:
		facing = at.direction_to(goal)


func track(goal: Vector2) -> void:
	if trail.is_empty() or trail.back().distance_to(goal)>=5:
		trail.append(goal)
		if trail.size()>110:
			trail.pop_front()


func move(goal: Vector2, amount: float) -> bool:
	var next: Vector2 = at.move_toward(goal,amount)
	if not road.clear_segment(at,next):
		return false
	look(goal)
	stride += at.distance_to(next)
	at = next
	if prints.is_empty() or at.distance_to(prints.back())>8:
		prints.append(at)
		if prints.size()>5:
			prints.pop_front()
	return true


func follow(goal: Vector2, delta: float, speed: float, gap: float) -> void:
	track(goal)
	running = false
	var direct: bool = at.distance_to(goal)<96 and road.clear_segment(at,goal)
	if direct:
		trail.clear()
		trail.append(goal)
	while trail.size()>1 and at.distance_to(trail.front())<3:
		trail.pop_front()
	var next: Vector2 = goal if direct else trail.front()
	var distance := at.distance_to(next)
	var step := minf(speed*delta,maxf(0,distance-(gap if next==goal else 0)))
	if step<=0:
		look(goal)
		return
	if move(next,step):
		running = true
		stuck = 0
		if path.back().distance_to(at)>=4:
			path.append(at)
	else:
		stuck += delta


func retreat(delta: float, speed: float) -> bool:
	var left := delta*speed
	while left>0 and not path.is_empty():
		var next: Vector2 = path.back()
		var length := at.distance_to(next)
		if not move(next,left):
			return true
		left -= length
		if at.is_equal_approx(next):
			path.pop_back()
	return path.is_empty()
