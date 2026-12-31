extends "res://scripts/life_point.gd"

const DB = preload("res://scripts/item_database.gd")
const BIKE = preload("res://assets/characters/shipper.png")
const STEP := 16.0
const DIRECTIONS: Array[Vector2] = [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP]
var life: Node
var _choice := "banh_bao"
var _nam := false
var _route: Array[Vector2] = []
var _exit: Array[Vector2] = []
var _target := Vector2.INF
var _arrived := false
var _leaving := false
var _facing := 0
var _elapsed := 0.0
var _cache: Dictionary = {}
var _planning := false


func setup(owner_life: Node) -> void:
	life = owner_life
	configure("courier", "Nhận đồ ăn", life._player, life._interaction, 34.0)
	add_to_group("paid_delivery")
	hide()
	z_index = 3
	set_process(true)


func is_interaction_available() -> bool:
	return _arrived and not life.state.order.is_empty()


func available() -> bool:
	if not life.state.order.is_empty():
		life._panel.notify("Đơn đã thanh toán. Shipper đang chờ giao món." if _arrived else "Đơn đang giao · còn khoảng %d giây." % ceili(life.state.order.remaining))
		return false
	if life.state.delivery_day == life._clock.get_day():
		life._panel.notify("Đã dùng phiếu hôm nay. Dùng lại sau 00:00.")
		return false
	return true


static func quote(id_item: String, distance: float, minute: int, discount := 0) -> Dictionary:
	var base: int = DB.get_definition(id_item).price - discount
	var far_rate := clampi(ceili(distance / 500.0) - 1, 0, 4) * 5
	var night_rate := 20 if minute < 360 or minute >= 1320 else (10 if minute >= 1080 else 0)
	var fee := roundi(base * 0.2)
	var far := roundi(base * far_rate / 100.0)
	var night := roundi(base * night_rate / 100.0)
	return {"base": base, "fee": fee, "far": far, "night": night, "total": base + fee + far + night,
		"eta": clampf(10.0 + distance / 100.0, 10.0, 30.0)}


func _price() -> Dictionary:
	if _nam:
		return pho_price()
	var distance: float = life._area.player_map_position().distance_to(life._area.grocery_position())
	return quote(_choice, distance, life._clock.get_minutes())


func pho_price() -> Dictionary:
	var distance: float = life._area.player_map_position().distance_to(life.pho.counter())
	return quote(life.pho.menu.product(), distance, life._clock.get_minutes(), life.pho.menu.discount())


func choose_shop(nam: bool) -> void:
	_nam = nam
	if nam:
		life.pho.menu.open(true)
	else:
		render()


func open_menu() -> void:
	if available():
		_nam = false
		life._open_panel("order")


func render() -> void:
	if life._current == "receive":
		if life.state.order.is_empty():
			return
		var id_item: String = life.state.order.item
		var item := DB.get_definition(id_item)
		var room := InventoryManager.can_add_item(id_item)
		var line: String = item.display_name + (" · " + item.taste if item.has("taste") else "")
		line += "\nDùng ngay hồi %d NL" % mini(item.energy, 100 - life.state.energy)
		if item.has("taste") and life._area.get_current_area_id() == "canh_dong" and DB.options_for(id_item) & 3 == 1:
			line += "\nBác Năm nhắn «Hành để riêng rồi. Nhớ rửa tay trước khi ăn nghen!»"
		life._panel.display("Đơn đã thanh toán", line, load(item.icon_path))
		life._panel.add_action("Uống ngay" if id_item in ["tra_da", "nuoc_mia"] else "Ăn ngay", _receive.bind(true), life.state.energy < 100)
		life._panel.add_action("Cất vào đồ mang theo" if room else "Đồ mang theo đã đầy", _receive.bind(false), room)
		return
	if _nam:
		life.pho.menu.render()
		return
	var price := _price()
	var money := WalletManager.format_vnd
	var details := "Tiền món %s    ·    Giao hàng %s\nĐường xa %s    ·    Ban đêm %s\nTổng %s    ·    Ví %s    ·    ~%d giây" % [
		money.call(price.base), money.call(price.fee), money.call(price.far), money.call(price.night),
		money.call(price.total), money.call(WalletManager.get_balance()), ceili(price.eta)]
	life._panel.display("Phiếu giao hàng · Cô Hoa", details, preload("res://assets/items/phieu_giao_hang.png"))
	life._panel.add_action("Chọn quán phở Bác Năm →", choose_shop.bind(true))
	for product in DB.get_shop_item_ids():
		var item := DB.get_definition(product)
		if not item.has("energy"):
			continue
		life._panel.add_product(item, product == _choice, _select.bind(product))
	var affordable: bool = life._can_spend(price.total)
	life._panel.add_action("Đặt hàng · " + money.call(price.total) if affordable else "Không đủ tiền khả dụng", _confirm, affordable)


func _select(product: String) -> void:
	if life._current == "order":
		_choice = product
		render()


func _confirm() -> void:
	if life._current != "order" or not InventoryManager.has_item(InventoryManager.TICKET) or not available():
		return
	if _nam and not life.pho.menu.editing:
		return
	var cost := _price()
	var product: String = life.pho.menu.product() if _nam else _choice
	if not life._spend(cost.total):
		return
	life.state.delivery_day = life._clock.get_day()
	life.state.order = {"item": product, "remaining": cost.eta, "shop": "nam" if _nam else "hoa", "paid": cost.total}
	if _nam:
		life.state.humor["purchase"] = life.state.delivery_day
	if _nam and life.pho.menu.discount() > 0:
		life.state.order["gift"] = true
	_reset_route()
	life._close_panel()
	life.update_daily_hud()
	life._commit("Đã đặt %s. Giao sau khoảng %d giây." % [DB.get_definition(product).display_name, ceili(cost.eta)])


func _receive(eat: bool) -> void:
	if life._current != "receive" or not is_interaction_available():
		return
	var product: String = life.state.order.item
	if eat:
		if life.state.energy >= 100:
			return
		life._close_panel()
		life.action.use(-1, product)
	elif InventoryManager.add_item(product):
		complete()
		life._close_panel()
		life._commit("Đã nhận " + str(DB.get_definition(product).display_name) + ".")


func complete() -> void:
	var product: String = life.state.order.item
	if not DB.bowl_base(product).is_empty():
		life.state.pho.served(product)
		if life._area.get_current_area_id() == "canh_dong":
			life.memory_event.emit("pho_field", "NPC_BacNam")
	life.state.order = {}
	_arrived = false
	_leaving = true
	_elapsed = 0
	_route = _exit.duplicate()
	life._area.track_courier(Vector2.INF)
	queue_redraw()


func _reset_route() -> void:
	_arrived = false
	_leaving = false
	_route.clear()
	_exit.clear()
	_target = Vector2.INF
	_elapsed = 0
	hide()
	life._area.track_courier(Vector2.INF)


func _process(delta: float) -> void:
	if not _leaving and life.state.order.is_empty():
		return
	if life._clock._is_time_paused() or life._area.is_changing_location():
		return
	_elapsed += delta
	if _leaving:
		if _elapsed > 0.8:
			_ride(delta, 120.0)
			if _route.is_empty():
				_reset_route()
		queue_redraw()
		return
	var order: Dictionary = life.state.order
	order.remaining = maxf(0, float(order.remaining) - delta)
	var destination: Vector2 = life._area.player_map_position()
	if order.remaining > 5:
		var origin: Vector2 = life.pho.counter() if order.get("shop", "hoa") == "nam" else life._area.grocery_position()
		life._area.track_courier(origin)
		return
	if _planning:
		return
	if _target.distance_to(destination) > 12.0 and (_elapsed > 0.45 or not visible):
		_plan(destination)
		_elapsed = 0
	if not visible or _planning:
		return
	if not _arrived:
		var speed := clampf(_route.size() * STEP / maxf(0.1, order.remaining), 52, 185)
		_ride(delta, speed)
		if order.get("shop","") == "nam" and order.remaining >= 2.6:
			life.humor.try_delivery(self, destination)
		if life.humor.active=="H18" and life.humor.remaining>2.12:
			var across := destination-global_position
			_facing = (2 if across.x>0 else 1) if absf(across.x)>absf(across.y) else (0 if across.y>0 else 3)
		if _route.is_empty() and order.remaining <= 0:
			_arrived = true
			life._panel.notify("Shipper chờ ngoài cửa." if life._area.is_player_indoors() else "Shipper đã đến! Nhấn {interact} nhận món.")
	life._area.track_courier(global_position)
	queue_redraw()


func _ride(delta: float, speed: float) -> void:
	if _route.is_empty():
		return
	var diff := _route[0] - global_position
	if not diff.is_zero_approx():
		_facing = (2 if diff.x > 0 else 1) if absf(diff.x) > absf(diff.y) else (0 if diff.y > 0 else 3)
	global_position = global_position.move_toward(_route.front(), speed*delta)
	if global_position.is_equal_approx(_route.front()):
		_route.pop_front()


func _clear(point: Vector2) -> bool:
	if not _cache.has(point):
		_cache[point] = life._area.courier_clear(point)
	return _cache[point]


# Search backwards from the doorstep, preferring a connected road outside the camera.
func _plan(destination: Vector2) -> void:
	_planning = true
	_target = destination
	destination = destination.round()
	_arrived = false
	_cache.clear()
	# Park beside the player, with a clear approach for the interaction ray.
	var start := destination
	for offset in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		var spot: Vector2 = destination + offset * 24.0
		if _clear(spot) and _clear(spot - offset * 8.0) and _clear(spot - offset * 16.0):
			start = spot
			break
	var queue: Array[Vector2] = [start]
	var parent := {start: Vector2.INF}
	var index := 0
	var start_point := queue[0]
	var best := -INF
	var camera: Vector2 = destination if life._area.is_player_indoors() else get_viewport().get_camera_2d().get_screen_center_position()
	var view := Rect2(camera - Vector2(350, 204), Vector2(700, 408))
	var redirect := visible and global_position.distance_to(destination) < 420
	var deadline := Time.get_ticks_usec() + 1800
	while index < queue.size() and index < 1200:
		if Time.get_ticks_usec() >= deadline:
			await get_tree().process_frame
			deadline = Time.get_ticks_usec() + 1800
		var point := queue[index]
		index += 1
		var score := -point.distance_to(global_position) if redirect else point.distance_to(destination)
		if not redirect and not view.has_point(point):
			score += 1000
			if life._area.courier_road(point):
				score += 1000
		if score > best:
			start_point = point
			best = score
		if (redirect and best > -12) or best > 2000:
			break
		for dir in DIRECTIONS:
			var next := point + dir * STEP
			if not parent.has(next) and _clear(next) and _clear(point + dir * (STEP / 2)):
				parent[next] = point
				queue.append(next)
	_route.clear()
	global_position = start_point
	while parent[start_point] != Vector2.INF:
		_route.append(parent[start_point])
		start_point = parent[start_point]
	if not redirect:
		_exit = _route.duplicate()
		_exit.reverse()
		_exit.append(global_position)
	else:
		var back := _route.duplicate()
		back.reverse()
		_exit = back + _exit
		if _exit.size() > 64:
			_exit.resize(64)
	_planning = false
	show()


func _draw() -> void:
	var moving := not _route.is_empty() and (not _leaving or _elapsed > 0.8)
	var frame := int(_elapsed * 10) % 6 if moving else 0
	var minute: int = life._clock.get_minutes()
	if minute < 360 or minute >= 1080:
		var direction := DIRECTIONS[_facing]
		var lamp := direction * 20 - Vector2(0, 6)
		draw_circle(lamp + direction * 10, 17, Color("#ffe79655"))
		draw_circle(lamp, 3, Color("#fff4ab"))
	var chased: bool = moving and life.humor!=null and life.humor.road.pack.kind=="D06" and life.humor.road.pack.phase=="run"
	var bounce := roundf(sin(_elapsed*36)) if chased else 0.0
	draw_texture_rect_region(BIKE, Rect2(-24,-26+bounce,48,32), Rect2(frame*48,_facing*32,48,32))
	if _arrived or (_leaving and _elapsed < 0.8):
		var y := -37 + roundf(2*sin(_elapsed * 5))
		var x := 0.0
		if _leaving:
			var shift := to_local(_player.global_position) * minf(1, _elapsed / 0.8)
			x += shift.x
			y += shift.y + 27 * _elapsed
		draw_rect(Rect2(x-6,y,12,10), Color("#443432"))
		draw_rect(Rect2(x-5,y+1,10,8), Color("#ffc467"))
		draw_rect(Rect2(x-1,y+1,2,5), Color("#fff6cd"))
