extends Node2D

const PAGES = preload("res://scripts/p7_pages.gd")
const ART = preload("res://scripts/p7_art.gd")
const FILM = preload("res://scripts/p7_film.gd")
const WORLD = preload("res://scripts/p7_world.gd")
const BOOK = preload("res://scripts/p7_state.gd")
var book: BOOK
var state: RefCounted
var host: Node
var panel: Control
var world := WORLD.new()
var film: Control


func setup(owner_activities: Node) -> void:
	host = owner_activities
	panel = host._panel
	state = QuestManager.story
	book = state.p7
	host._life.past = self
	add_child(world)
	world.setup(self)


func commit() -> void:
	world.queue_redraw()
	SaveManager.save_game()


func record(list: Array[int], id: int) -> bool:
	if id in list:
		return false
	list.append(id)
	commit()
	return true


func observe(n: int) -> void:
	if record(book.clues,n):
		world.think(line(n))


func line(n: int) -> String:
	if book.stage >= 13 or (book.stage >= 12 and n in [1,3,4,7,8,10]):
		return PAGES.LATE[n]
	return PAGES.CLUES[n][1]


func collection() -> bool:
	var nearby := world.options()
	for title: String in nearby:
		panel.add_action(title, nearby[title])
	if book.journal():
		panel.add_action("Những điều thấy quen", journal)
	return not nearby.is_empty() or book.journal()


func page(title: String, detail: String, art := "") -> void:
	host._view = "past"
	panel.clear_notice()
	panel.display(title, detail)
	if art in ["before","after"]:
		var sprite: AnimatedSprite2D = host._player.animated_sprite
		panel.add_portrait(ART.friends.bind(art,sprite.sprite_frames.get_frame_texture(&"idle_down",0)))
	elif not art.is_empty():
		panel.add_portrait(ART.portrait.bind(art))


func back() -> void:
	panel.add_action("← Sổ tay",host._open.bind("collection"))


func journal() -> void:
	var hint := "Ở sân chung còn có người nhớ chuyện cũ. Thử mở {notebook} bên chiếc bàn."
	if book.stage == 15:
		hint = "Tuấn đã gõ lại rồi." if book.played else "Còn một ván ở sân chung. Hẹn nhau khi tan hội."
	elif book.stage == 14:
		hint = "Gõ hai tiếng ở nhà có chậu mai, phía bắc Hẻm Hoa Giấy." if book.invited else "Hẹn Tuấn ở thùng đèn Công viên hoặc sân chung."
	elif book.stage == 13:
		hint = "Hai nửa dấu sao… Ra thùng đèn ở Công viên cùng Tuấn."
	elif book.stage == 12:
		hint = "Mình là Tí. Khi chuẩn bị hội, thử mang đèn xanh tới thùng đèn gần đài phun Hoa Sứ."
	elif book.stage == 11:
		hint = "Mẹ gửi hộp đồ rồi. Thử mở {notebook} cạnh tủ ở nhà xem."
	elif book.leads_home():
		var links: Array[String] = []
		for id: int in [8,9,10,4,6]:
			if id in book.clues and links.size() < 2:
				links.append(PAGES.CLUES[id][0])
		for id: int in book.clues:
			if links.size() < 2 and not links.has(PAGES.CLUES[id][0]):
				links.append(PAGES.CLUES[id][0])
		hint = " · ".join(links) + "\nKhi đã nhận ảnh cũ, thử hỏi Bà Sáu bên bếp về nhà có thảm đỏ."
	elif 8 not in book.clues and state.did("take_photo"):
		hint = "Mình chưa nhìn kỹ hai đứa trẻ trong góc tấm ảnh cũ."
	elif 3 not in book.clues:
		hint = "Ngõ phía bắc Hẻm Hoa Giấy có chậu mai bên tấm thảm đỏ. Thử gõ cửa xem."
	elif 4 not in book.clues:
		hint = "Có nét khắc trên ghế nghỉ trong khu phố. Mở {notebook} ngay cạnh ghế thử xem."
	page("Những điều thấy quen",hint)
	for n: int in book.clues:
		panel.add_action(PAGES.CLUES[n][0],read_note.bind(n))
	back()


func read_note(n: int) -> void:
	page(PAGES.CLUES[n][0],PAGES.CLUES[n][2])
	panel.add_action("← Những điều thấy quen",journal)


func clue(n: int) -> void:
	if n == 5:
		record(book.seeds,5)
	record(book.clues,n)
	var art: String = {4:"star",5:"bowl",8:"photo",9:"stone",10:"table"}.get(n,"")
	page(PAGES.CLUES[n][0],line(n),art)
	if n == 5:
		panel.add_action("Bẻ ăn giòn",taste.bind(true))
		panel.add_action("Ngâm mềm",taste.bind(false))
	if n == 8:
		panel.add_action("← Xem cả tấm ảnh",host._open.bind("story_document","photo"))
	back()


func taste(crisp: bool) -> void:
	page("Bác Năm","«Bẻ sát tai mới nghe rõ tiếng rộp!»" if crisp else "«Ừ, để nó ngấm hết nước dùng mới ngon.»")
	back()


func seed(n: int) -> void:
	record(book.seeds,n)
	var art: String = {1:"chair",4:"tree",6:"tea",7:"book",8:"case",9:"table"}.get(n,"")
	page(PAGES.SEEDS[n][0],PAGES.SEEDS[n][1],art)
	back()


func fold() -> void:
	page("Tuấn · Mũi thuyền","«Để thuyền biết đường quay về, có đứa từng bảo mình thế.»" if book.stage < 13 else "«Tí, cậu còn nhớ cách gấp thuyền cho nó biết đường về nữa cơ à?»")
	back()


func practice() -> void:
	page("Tuấn · Tập Ô ăn quan","Tuấn chia đủ quân rồi. Một viên sỏi trắng vẫn nằm giữa hai đứa. «Còn viên này thì sao?»","stone")
	panel.add_action("Để riêng viên trắng",clue.bind(9))
	panel.add_action("Cất đi để lần sau",host._close)


func sau(topic := 0) -> void:
	if book.stage == 0:
		book.stage = 11
		commit()
	var text := "Bà Sáu chỉ ra ngõ. «Con thấy hai vạch bên cửa có thảm đỏ không? Hồi đó cứ đầu tháng là hai đứa lại đòi đo.»"
	if topic > 0:
		record(book.topics,topic)
		text = PAGES.QUESTIONS[topic-1][1]
	page("Bà Sáu · Căn nhà cũ",text)
	for i in PAGES.QUESTIONS.size():
		panel.add_action(PAGES.QUESTIONS[i][0],sau.bind(i+1))
	panel.add_action("Xem tin nhắn của mẹ",message)
	back()


func message() -> void:
	page("Mẹ","«Mẹ gửi cả hộp đồ con để quên trên nóc tủ đấy. Về nhà con xem cạnh tủ nhé.»")
	back()


func box() -> void:
	page("Hộp đồ mẹ gửi","Mẹ buộc dây thành hai tai thỏ, chỉ kéo một cái là bung. Dưới đáy hộp vẫn còn mùi gỗ long não.")
	for i in PAGES.BOX.size():
		panel.add_action(PAGES.BOX[i][0],object_page.bind(i+1))
	panel.add_action("Nhìn xuống quai vali",seed.bind(8))
	back()


func object_page(n: int) -> void:
	record(book.objects,n)
	page(PAGES.BOX[n-1][0],PAGES.BOX[n-1][1],["shirt","stone","family","photo","blue"][n-1])
	if n == 3:
		panel.add_action("Lật mặt sau",identity)
	panel.add_action("← Hộp đồ",box)


func identity() -> void:
	if book.stage == 11:
		book.stage = 12
		commit()
	page("Nét chữ của mẹ","“Tí, bốn tuổi. Mẹ và con trước nhà, đầu Hẻm Hoa Giấy.”\nTên mẹ, đúng căn nhà ấy, chiếc áo có ngôi sao thiếu cánh… Đứa bé ấy là mình.","shirt")
	if book.stage == 12:
		panel.add_action("Mang đèn xanh theo",journal)
	panel.add_action("← Hộp đồ",box)


func lamps() -> void:
	if book.stage == 13:
		page("Hai chiếc đèn","Tuấn xoay cán đèn, ghép lại dấu sao. «Tí, cậu còn nhớ hôm tụi mình buộc đôi đèn này không?»","pair")
		panel.add_action("Nhớ lại đêm ấy",play.bind("past"))
		panel.add_action("Để sau",host._close)
		return
	if book.stage == 12:
		book.stage = 13
		commit()
	page("Hai chiếc đèn","Tuấn ghép hai nửa dấu sao. «Bên dưới cán có mấy vạch?»\n“Có hai. Một dài, một ngắn.”\nTuấn ngước lên. «…Tí đấy à?»","pair")
	panel.add_action("Nhớ lại đêm ấy",play.bind("past"))
	panel.add_action("Để sau",host._close)


func invite() -> void:
	book.invited = true
	commit()
	page("Hai tiếng gọi","Tuấn cất đèn. «Tớ ra ngõ trước nhé. Cậu cứ gõ như hồi bé ấy. Hai tiếng thôi.»\nCánh cửa có chậu mai và thảm đỏ, phía bắc Hẻm Hoa Giấy.")
	panel.add_action("Ra ngõ",host._close)


func play(kind: String) -> void:
	if is_instance_valid(film):
		return
	host._view = "past"
	host._interaction.set_gameplay_input_locked(true)
	host._clock.set_activity_open(true)
	panel.close()
	film = FILM.new()
	panel.get_parent().add_child(film)
	film.start(kind,self)


func finish_film(kind: String, saw_mother: bool) -> void:
	film.queue_free()
	film = null
	if kind == "past":
		book.stage = 14
		if saw_mother and 10 not in book.seeds:
			book.seeds.append(10)
		commit()
		page("Đầu ngõ","Mình đã đi trước khi kịp chào Tuấn. Cậu ấy vẫn giữ chiếc đèn đỏ.")
		panel.add_action("Rủ Tuấn về cửa cũ",invite)
		panel.add_action("Hẹn sau",host._close)
	else:
		book.stage = 15
		book.invited = false
		if 11 not in book.seeds:
			book.seeds.append(11)
		commit()
		if state.did("closing"):
			world.think("Tuấn · Ra sân chơi nốt ván hồi bé nhé?")
		host._close()


func ending() -> String:
	if book.stage == 15 or not book.journal():
		return ""
	if book.stage >= 13:
		return "\nTuấn khẽ nhắc «Còn cái hẹn ở đầu ngõ, Tí nhớ nhé.»"
	if book.stage == 12:
		return "\nHay là mình mang chiếc đèn xanh đến cho Tuấn xem?"
	return "\nTuấn nhìn ra ngõ. «Không biết đứa bạn hồi nhỏ của mình giờ ở đâu nhỉ?»"


func final_game(choice := -1) -> void:
	if book.played or book.stage != 15 or not state.did("closing"):
		return
	if choice >= 0:
		book.reply = choice
		commit()
	record(book.seeds,12)
	if book.reply < 0:
		page("Ván còn dở","Dưới hai chiếc đèn, Tuấn kéo ghế lại gần. «Tớ vẫn để dành chỗ cho cậu.»","before")
		for i in 3:
			panel.add_action(PAGES.CHOICES[i],final_game.bind(i))
	else:
		page("Ván còn dở","Tuấn cười. «%s»" % PAGES.REPLIES[book.reply],"before")
		panel.add_action("Đặt viên sỏi vào ô",put_stone)
	panel.add_action("Để lát nữa",host._close)


func put_stone() -> void:
	book.played = true
	commit()
	page("Hai đứa mình","Không còn viên nào nằm ngoài.\nCó những lời hứa phải mất cả một tuổi thơ mới thực hiện được.","after")
	panel.add_action("Ngồi thêm một lát rồi về",host._close)
