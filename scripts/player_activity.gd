extends Node2D

const DB = preload("res://scripts/item_database.gd")
const RULES = preload("res://scripts/life_state.gd")
const PHO_ART = preload("res://scripts/pho_art.gd")
const DINER = preload("res://scripts/pho_diner_art.gd")
var mode := ""
var elapsed := 0.0
var duration := 0.0
var recovered := 0
var _rest_target := 0
var _life: Node
var _site: Area2D
var _item: String
var _slot: int
var _icon: Texture2D
var _sprite: AnimatedSprite2D
var _seat: Vector2
var _handout := false


func configure(life: Node) -> void:
	_life = life
	_sprite = life._player.animated_sprite
	z_index = 12
	set_process(false)
	set_process_input(false)


func _begin(kind: String, seconds: float) -> void:
	mode = kind
	elapsed = 0
	duration = seconds
	recovered = 0
	_life._interaction.set_gameplay_input_locked(true)
	set_process(true)
	set_process_input(true)
	queue_redraw()


func use(index: int, delivered: String = "") -> void:
	if not mode.is_empty():
		return
	_handout = not delivered.is_empty()
	_slot = index
	_item = delivered if _handout else InventoryManager.slots[index].get("item_id", "")
	var item: Dictionary = DB.get_definition(_item)
	if _item == InventoryManager.ROD:
		_life.fishing.cast()
		return
	if _item == InventoryManager.TICKET:
		if not _life.delivery.available():
			return
		_begin("ticket", 0.8)
	elif item.get("energy", 0) > 0:
		if _life.state.energy >= 100:
			_life._panel.notify("Năng lượng đã đầy.")
			return
		var drink := _item in ["tra_da", "nuoc_mia"]
		_begin("drink" if drink else "eat", 1.5 if drink or _item == "trai_cay" else 2.0)
	else:
		return
	_icon = load(item.icon_path)


func sit(bench: Vector2) -> void:
	_seat = bench
	_rest_target = mini(_life.outdoor_rest_left(), RULES.MAX_ENERGY - _life.state.energy)
	_begin("sit", maxf(1.0, float(_rest_target) / RULES.REST_PER_SECOND))
	_sprite.hide()
	_life.rest.begin(bench)


func harvest(site: Area2D) -> void:
	if not InventoryManager.can_add_item("trai_cay"):
		_life._panel.notify("Đồ mang theo đầy. Hãy về nhà cất bớt đồ.")
		return
	_site = site
	_life._player.set_facing("up")
	_begin("pick", 7.0)


func cut_herbs(site: Area2D) -> void:
	_site = site
	_life._player.set_facing("up")
	_begin("herbs", 2.0)


func dine(id: String, at: Vector2) -> void:
	_item = id
	_icon = load(DB.get_definition(id).icon_path)
	_seat = at
	_begin("dine", 5.0)
	_sprite.hide()


func _input(event: InputEvent) -> void:
	if mode not in ["pick", "herbs", "sit"] or not event.is_pressed() or event.is_echo():
		return
	if mode == "sit" and _life.rest.handle(event):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") or (mode == "sit" and event.is_action_pressed("interact")):
		_end()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if mode in ["pick", "herbs", "sit"] and not Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down").is_zero_approx():
		_end()
		return
	elapsed += delta
	if mode == "dine" and elapsed >= 2.0 and elapsed - delta < 2.0 and _life.pho.guest == "rain":
		_life.memory_event.emit("pho_rain", "NPC_BacNam")
	var fraction := minf(1.0, elapsed / duration)
	queue_redraw()
	if mode == "sit":
		var target := mini(floori(elapsed * RULES.REST_PER_SECOND), _rest_target)
		if target > recovered and _life.outdoor_rest_available() and _life.rest.start_day == _life._clock.get_day():
			var gain: int = _life.state.recover_at_bench(_life._clock.get_day(), target - recovered)
			recovered += gain
			_life._panel.set_energy(_life.state.energy)
			if _life.outdoor_rest_left() == 0:
				_life.update_daily_hud()
			if recovered == gain or recovered == _rest_target or not _life.outdoor_rest_available():
				SaveManager.save_game()
		_life.rest.advance(delta)
		return
	if mode in ["pick", "herbs"]:
		_site.progress = fraction
		_site.queue_redraw()
	if fraction < 1.0:
		return
	var finished := mode
	_end()
	match finished:
		"ticket":
			_record_use()
			_life.delivery.open_menu()
		"pick":
			_life.finish_harvest(_site)
		"herbs":
			_life.pho.collect(_site.id)
		"dine":
			_life.pho.finish_dine(_item)
		"eat", "drink":
			if _handout:
				if _life.state.order.get("item") != _item:
					return
				_life.delivery.complete()
			elif not InventoryManager.consume_slot(_slot, _item):
				return
			else:
				_record_use()
			var gain := mini(int(DB.get_definition(_item).energy), 100 - int(_life.state.energy))
			_life.state.energy += gain
			_life.rest.last_food = _item
			if _item=="nuoc_mia" and _life.luck!=null:
				_life.luck.chance("L06",.12)
			_float_gain(gain)
			_life._commit("Đã hồi %d năng lượng." % gain)


func _record_use() -> void:
	if _life._interaction.guidance != null:
		_life._interaction.guidance.learn("item")


func _end() -> void:
	if mode in ["pick", "herbs"]:
		_site.progress = -1.0
		_site.queue_redraw()
	if mode == "dine":
		_sprite.show()
	if mode == "sit":
		_life.rest.finish()
		_sprite.show()
		if recovered > 0:
			if elapsed>=4 and _life.luck!=null:
				_life.luck.chance("L19",.25)
			_life._commit("Đã hồi %d NL. Hôm nay còn %d NL từ ghế." % [recovered, _life.outdoor_rest_left()])
	mode = ""
	set_process(false)
	set_process_input(false)
	queue_redraw()
	_life._interaction.set_gameplay_input_locked(false)


func _float_gain(amount: int) -> void:
	var label := Label.new()
	label.text = "+%d NL" % amount
	label.position = Vector2(-20, -36)
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", Color("#bdff90"))
	label.add_theme_color_override("font_outline_color", Color("#1c3431"))
	label.add_theme_constant_override("outline_size", 4)
	add_child(label)
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", -52, 0.9)
	tween.tween_property(label, "modulate:a", 0.0, 0.35)
	tween.tween_callback(label.queue_free)


func _draw_dinner() -> void:
	var p := to_local(_seat).round()
	var guest: String = _life.pho.guest
	var rain: bool = _life.pho.room.raining
	var served := elapsed >= 1.13
	var bite := maxf(0.0,elapsed-1.13)
	var has_soup := not DB.bowl_base(_item).is_empty()
	var motion := "rest"
	if served:
		motion = ["mix","lift","blow","slurp","soup","wipe"][mini(5,int(bite/.64))]
		if not has_soup:
			motion = "tea" if _item == "tra_da" else "quay"
	DINER.seated(self,p,9,motion,fmod(bite/.64,1),elapsed,1.0-bite/4 if served and has_soup else -1.0,rain,false,-1,_icon)
	if guest in ["last","rain"]:
		DINER.seated(self,p-Vector2(44,0),-1,"lift" if elapsed < 2 else "tea",fmod(elapsed,1.6)/1.6,elapsed+.6,.8,rain)
	elif guest == "cat":
		var sprite: AnimatedSprite2D = _life.get_parent().lost_cat._sprite
		var cat := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
		draw_texture_rect(cat,Rect2(p+Vector2(-56,-22),Vector2(26,26)),false)
	if served:
		var bits := DB.options_for(_item) if has_soup else 0
		if bits & DB.QUAY or guest == "cat" or _item == "quay":
			draw_texture_rect(PHO_ART.QUAY,Rect2(p+Vector2(-30,-8),Vector2(12,12)),false)
		if bits & DB.TEA or _item == "tra_da":
			draw_texture_rect(PHO_ART.TEA,Rect2(p+Vector2(-19,-9),Vector2(11,12)),false)


func _draw() -> void:
	if mode.is_empty():
		return
	var t := elapsed / duration
	var facing: StringName = _life._player.last_facing
	var side := 1 if facing == &"right" else (-1 if facing == &"left" else 0)
	if mode == "dine":
		_draw_dinner()
		return
	if mode == "sit":
		var seat := to_local(_seat).round()
		_life.rest.draw_player(self, seat, _sprite.sprite_frames)
		return
	var lift := sin(PI * clampf(t, 0, 1))
	if mode in ["pick", "herbs"]:
		for x in [-1, 1]:
			_arm(Vector2(x*6, 1), Vector2(x*10, -10 + roundf(7*sin(t*TAU*5+x))))
		return
	var hand := Vector2(side*10, roundf(7 - lift*12 + sin(t*TAU*3)))
	if facing == &"up":
		hand.x = 10
	var size := 16 if mode == "ticket" else 12
	if mode == "eat" and t > 0.65:
		size = 8
	draw_texture_rect(_icon, Rect2(hand - Vector2.ONE * (size/2.0), Vector2.ONE * size), false)
	_arm(Vector2(6 if side >= 0 else -6, 2), hand + Vector2(4 if side <= 0 else -4, 3))
	if side == 0 and facing == &"down":
		_arm(Vector2(-6,2), hand + Vector2(-4,3))


func _arm(from: Vector2, to: Vector2) -> void:
	draw_line(from, to, Color("#272130"), 5)
	draw_line(from, to, Color("#fff4cf"), 3)
	draw_rect(Rect2(to - Vector2(2,2), Vector2(4,4)), Color("#ffbe84"))


func _caption(at: Vector2, line: String) -> void:
	draw_rect(Rect2(at-Vector2(4,11), Vector2(111,16)), Color("#18282bdc"))
	draw_string(ThemeDB.fallback_font, at, line, HORIZONTAL_ALIGNMENT_CENTER, 104, 9, Color("#fff2cf"))
