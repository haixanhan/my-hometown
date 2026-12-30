extends RefCounted

const TITLES := {
	"help_greens": "Tự tay chia rau",
	"help_fish": "Xếp khay cá cùng Chú Bảy",
	"help_dry": "Ghép bảng giá cùng Cô Hạnh",
	"clear_yard": "Cùng Tuấn khiêng bàn",
}
const GREENS := ["Húng quế", "Rau ngót", "Tía tô", "Mồng tơi", "Kinh giới", "Rau dền"]
const FISH := ["Cá rô", "Cá lóc", "Cá trắm"]
const DRY := ["Đậu", "Nếp", "Gạo"]
var host: Node
var step: Dictionary
var count: int
var slot: int


func has_task(id: String) -> bool:
	return TITLES.has(id)


func title(id: String) -> String:
	return TITLES[id]


func begin(activity: Node, data: Dictionary) -> void:
	host = activity
	step = data
	count = 0
	slot = 2
	_render()


func _render(hint: String = "") -> void:
	var panel: Control = host._panel
	var labels: Array[String] = []
	var text := ""
	match step.id:
		"help_greens":
			text = "Cô Mai · Rau thơm vào rổ nhỏ, rau nấu canh vào giỏ thấp.\nBó %d/6 · %s" % [count + 1, GREENS[count]]
			labels.assign(["Rổ nhỏ", "Giỏ thấp"])
		"help_fish":
			text = "Chú Bảy · Chừa lối giữa. Khay nhỏ bên trái, khay lớn bên phải.\n%s · %s" % [FISH[count], ["nhỏ", "lớn", "nhỏ"][count]]
			labels.assign(["Bên trái", "Lối giữa", "Bên phải"])
		"help_dry":
			text = "Cô Hạnh · Gạo 18 nghìn, đậu 24 nghìn, nếp 32 nghìn một ký.\nBảng %d/3 · %s" % [count + 1, DRY[count]]
			labels.assign(["18 nghìn", "24 nghìn", "32 nghìn"])
		"clear_yard":
			text = "Tuấn · Bồn cây bên trái, cổng bên phải. Chừa khoảng giữa cho bọn nhỏ chạy nhé!"
			labels.assign(["← Sang trái", "Hạ bàn", "Sang phải →"])
	panel.display(title(step.id), text + ("\n" + hint if not hint.is_empty() else ""))
	panel.add_illustration(_preview())
	panel.add_action_row(labels, _choose, true)
	panel.add_action("Trở lại · Chọn nhanh", host._show_step.bind(step))


func _choose(index: int) -> void:
	if step.id == "clear_yard":
		if index != 1:
			slot = clampi(slot + index - 1, 0, 4)
			_render("Đã sát bồn cây. Hạ bàn nhé!" if slot <= 1 else "")
			return
		if slot > 1:
			_render("Còn chắn đường. Dịch về bên trái một chút.")
			return
	else:
		var expected := count % 2
		var hint := "Húng, tía tô và kinh giới là rau thơm."
		if step.id == "help_fish":
			expected *= 2
			hint = "Chừa lối giữa, khay nhỏ ở trái, khay lớn ở phải."
		elif step.id == "help_dry":
			expected = (count + 1) % 3
			hint = "Nhìn lại giá mỗi ký ở trên nhé."
		if index != expected:
			_render(hint)
			return
		count += 1
		if count < (6 if step.id == "help_greens" else 3):
			_render()
			return
	host._finish(step.id, step.answer)


func _preview() -> ImageTexture:
	var pic := Image.create(192, 38, false, Image.FORMAT_RGBA8)
	pic.fill(Color("f1d8a7"))
	if step.id == "clear_yard":
		pic.fill_rect(Rect2i(4, 7, 21, 24), Color("577445"))
		pic.fill_rect(Rect2i(163, 2, 22, 34), Color("a56843"))
		for i in 4:
			pic.fill_rect(Rect2i(95, i * 10, 3, 6), Color("fff4d9"))
		var x := 29 + slot * 26
		pic.fill_rect(Rect2i(x, 10, 31, 20), Color("674132"))
		pic.fill_rect(Rect2i(x + 2, 12, 27, 13), Color("c88c52"))
	else:
		var total := 6 if step.id == "help_greens" else 3
		for i in total:
			var x := (i * 192 + 96) / total
			pic.fill_rect(Rect2i(x - 13, 6, 26, 26), Color("935735" if i == count else "cfaa77"))
			pic.fill_rect(Rect2i(x - 11, 8, 22, 22), Color("fff4d9"))
			if i < count:
				pic.fill_rect(Rect2i(x - 7, 18, 5, 5), Color("38734a"))
				pic.fill_rect(Rect2i(x - 2, 14, 8, 6), Color("38734a"))
			elif step.id == "help_greens":
				for j in 3:
					pic.fill_rect(Rect2i(x - 8 + j * 5, 12 + j % 2 * 3, 5, 10), Color("669444"))
				pic.fill_rect(Rect2i(x - 3, 21, 5, 6), Color("99aa58"))
			elif step.id == "help_fish":
				pic.fill_rect(Rect2i(x - 6, 15, 14, 8), Color("437d89"))
				pic.fill_rect(Rect2i(x - 9, 14, 4, 10), Color("69a5ae"))
				pic.fill_rect(Rect2i(x + 4, 16, 2, 2), Color("132836"))
			else:
				pic.fill_rect(Rect2i(x - 8, 13, 16, 11), Color("bb7741"))
				pic.fill_rect(Rect2i(x - 5, 17, 10, 2), Color("ffe9be"))
	return ImageTexture.create_from_image(pic)
