extends Node2D

const ART = preload("res://scripts/p7_art.gd")
const DOOR := Vector2(1072,624) # neighborhood, street_play.json door (33,19)
const ALLEY := Vector2(1104,952)
var past: Node
var host: Node
var life: Node
const BOOK = preload("res://scripts/p7_state.gd")
var book: BOOK
var points: Dictionary
var bubble := Label.new()
var timeout := 0.0
var delay := 0.0
var home := Vector2.INF
var visited := false
var hinted := {}
var last_hint := ""
var sounds: Tween


func setup(director: Node) -> void:
	past = director
	host = past.host
	life = host._life
	book = past.book
	points = host._story.points
	z_index = 1
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bubble.add_theme_font_size_override("font_size",11)
	bubble.add_theme_color_override("font_color",Color("fff1c3"))
	bubble.add_theme_color_override("font_outline_color",Color("243035"))
	bubble.add_theme_constant_override("outline_size",3)
	var backdrop := StyleBoxFlat.new()
	backdrop.bg_color = Color("142d32df")
	backdrop.set_corner_radius_all(4)
	backdrop.content_margin_left = 6
	backdrop.content_margin_right = 6
	backdrop.content_margin_top = 2
	backdrop.content_margin_bottom = 2
	bubble.add_theme_stylebox_override("normal",backdrop)
	bubble.hide()
	host._panel.get_parent().add_child(bubble)
	room_changed()


func room_changed() -> void:
	home = Vector2.INF
	for point: Node in life._home_points:
		if point.id == "storage":
			home = point.global_position
	timeout = 0
	bubble.hide()
	queue_redraw()


func think(text: String, length := 3.2) -> void:
	timeout = length
	bubble.text = text
	bubble.reset_size()


func near(at: Vector2, radius := 68.0) -> bool:
	return host._player.global_position.distance_squared_to(at) <= radius*radius


func spot(id: String) -> Vector2:
	return points[id].global_position


func options() -> Dictionary:
	var result := {}
	var story: RefCounted = past.state
	if host._area.is_player_indoors():
		if home.is_finite() and near(home,88):
			if book.stage >= 11:
				result["Mở hộp đồ mẹ gửi"] = past.box
			result["Đọc mẩu giấy của mẹ"] = past.seed.bind(2)
		return result
	if near(spot("lan"),90) and QuestManager.get_quest_status("deliver_bread") == 3:
		result["Hỏi Cô Lan về hai đầu bánh"] = past.clue.bind(2)
	if near(spot("sau"),100):
		if story.did("take_photo") and book.leads_home():
			result["Hỏi Bà Sáu về nhà có thảm đỏ"] = past.sau
		result["Xem hộp trà của Bà Sáu"] = past.seed.bind(6)
	if near(DOOR):
		result["Nhìn chậu mai bên thảm đỏ"] = past.seed.bind(4)
	if near(ALLEY):
		result["Nhìn gốc cây trong hẻm"] = past.clue.bind(1)
	if near(life.orchard.benches.get("neighborhood",Vector2.INF),45):
		result["Cúi nhìn mép ghế"] = past.clue.bind(4)
	if near(life.pho.counter(),98) and life.pho.state.bowls > 0:
		result["Hỏi Bác Năm về bát con"] = past.clue.bind(5)
	if near(spot("greens"),80) and (story.did("help_greens") or story.helped_market_stalls()):
		result["Đưa rổ giúp Cô Mai"] = past.clue.bind(6)
	var yard := near(spot("shared_yard"),82)
	var park := near(spot("lantern_box"),75)
	var tuan := yard or park or near(spot("tuan_center"))
	if park and story.did("theme") and book.stage in [12,13]:
		result["Cùng Tuấn mở thùng đèn"] = past.lamps
	if (yard or park) and book.stage == 14:
		result["Hẹn Tuấn bên cửa cũ"] = past.invite
	if yard:
		if story.did("closing") and book.stage == 15 and not book.played:
			result = {"Chơi nốt ván với Tuấn":past.final_game}.merged(result)
		if story.did("restore_yard"):
			result["Nhìn dưới mặt bàn"] = past.clue.bind(10)
			result["Xem cuốn sổ bìa nâu"] = past.seed.bind(7)
			result["Hỏi Bác Tư về vết tròn"] = past.seed.bind(9)
		if story.did("take_photo"):
			result["Tập Ô ăn quan với Tuấn"] = past.practice
		result["Nhìn chiếc ghế con dưới kệ"] = past.seed.bind(1)
	if tuan and 7 in book.clues:
		result["Hỏi Tuấn về nếp gấp"] = past.fold
	return result


func sound(at: Vector2) -> void:
	life.rest.street.play.fx.sound("knock",at)


func door(at: Vector2) -> bool:
	if not at.is_equal_approx(DOOR):
		return false
	if book.invited and book.stage == 14:
		past.play("door")
		return true
	if sounds != null and sounds.is_running():
		return true
	sound(at)
	sounds = create_tween()
	sounds.tween_interval(0.34)
	sounds.tween_callback(sound.bind(at))
	sounds.tween_interval(0.58)
	if book.stage == 15:
		sounds.tween_callback(sound.bind(at))
		sounds.tween_callback(think.bind("Tuấn · Tớ đây!"))
	else:
		sounds.tween_callback(past.observe.bind(3))
	return true


func _process(delta: float) -> void:
	timeout -= delta
	var free: bool = host._can_input() and not life.rest.sitting and not host._player.playing_outside
	bubble.visible = free and timeout > 0
	if bubble.visible:
		var pt: Vector2 = host._player.get_global_transform_with_canvas().origin
		var size := get_viewport_rect().size
		bubble.position = Vector2(clampf(pt.x-bubble.size.x/2,4,maxf(4,size.x-bubble.size.x-4)),maxf(34,pt.y-71)).round()
	delay -= delta
	if delay > 0 or not free or timeout > 0:
		return
	delay = 0.25
	if not host._area.is_player_indoors():
		if near(ALLEY,85) and 1 not in book.clues:
			past.observe(1)
			return
		if near(spot("sau"),93) and 3 not in book.seeds and book.stage == 0 and QuestManager.get_quest_status("buy_fish_sauce") == 3:
			think(past.PAGES.SEEDS[3][1],4.2)
			past.record(book.seeds,3)
			return
	elif home.is_finite() and not visited and book.stage == 15 and past.state.did("closing") and life._clock.get_day() % 2 == 0:
		visited = true
		sound(home)
		create_tween().tween_interval(0.36).tween_callback(sound.bind(home))
		think("Cốc, cốc… Tuấn tới chơi rồi!")
		return
	var choices := options()
	var first := "" if choices.is_empty() else String(choices.keys()[0])
	if first != last_hint and first != "" and not hinted.has(first):
		hinted[first] = true
		think(("["+PadControls.key("collection")+"] " if host._interaction.using_gamepad else "[K] ") + first,2.6)
	last_hint = first


func _draw() -> void:
	if home.is_finite():
		ART.prop(self,home+Vector2(-29,-8),"case")
		return
	if host._area.is_player_indoors():
		return
	ART.prop(self,ALLEY+Vector2(24,-20),"stump")
	ART.prop(self,DOOR+Vector2(22,-11),"tree")
	for y in [30,36]:
		draw_rect(Rect2(DOOR-Vector2(12,y),Vector2(5,2)),Color("ffe1a0"))
	var yard := spot("shared_yard")
	ART.prop(self,yard+Vector2(45,-10),"shelf")
	ART.prop(self,spot("sau")+Vector2(-22,-4),"tea")
	ART.prop(self,spot("lantern_box")+Vector2(20,-6),"red")
	if book.stage == 15:
		ART.prop(self,yard+Vector2(-14,-47),"red")
		ART.prop(self,yard+Vector2(14,-47),"blue")
