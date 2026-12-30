extends RefCounted

const THOUGHTS := {
	"new": "Không biết mình có quen được với nơi này không nhỉ?",
	"bread": "Mùi bánh mì vẫn còn trên tay.",
	"cat": "Không biết giờ nó lại chạy đi đâu rồi.",
	"market": "Mấy cô ở chợ nhớ chuyện ngày xưa giỏi thật.",
	"photo": "Hồi đó mọi người cũng từng ngồi ở đây sao?",
	"letter": "Có những lời để lâu quá, chắc khó nói thành lời.",
	"party": "Tối hôm đó sân chung sẽ trông thế nào nhỉ?",
	"home": "Hình như mình đã quen với con phố này rồi.",
	"rain": "Mưa thế này mà có bát phở nóng thì ngon.",
	"noon": "Giờ này chắc cả xóm đang ngủ.",
	"night": "Nhà ai đang nấu cơm thơm thế.",
	"poor": "Mai chắc phải kiếm việc gì làm thôi.",
	"full": "No rồi, ngồi thêm chút nữa vậy.",
	"tired": "Lần sau đi chậm chút cũng được mà.",
}
const NEIGHBORS := {
	"NPC_CoLan": "Cháu nghỉ chân cho đỡ mỏi nhé!",
	"NPC_BaSau": "Mệt rồi hả cháu?",
	"NPC_BacTu": "Nhìn kìa, nó lại lim dim rồi.",
	"NPC_CoHoa": "Trưa nắng đừng chạy nhiều quá.",
	"NPC_CoMai": "Cho cô đặt nhờ giỏ rau một lát.",
	"NPC_ChuBay": "Sáng nay chú tuột mất con cá to thế này!",
	"NPC_BacNam": "Đói thì ghé bác nhé!",
}
const TUAN := ["Mình là Tuấn. Bạn mới dọn đến à?", "Hồi bé mình đi chợ toàn quên hành.",
	"Cái sân trong ảnh trông rộng ghê.", "Treo đèn lên chắc đẹp lắm!", "Mai lại ra đây nhé?"]
const STRANGERS := ["Ngày trước chỗ này toàn là ruộng.", "Đi chợ một vòng mà quên mất mua gì rồi.",
	"Ước gì hôm nay là chủ nhật.", "Ngồi chút rồi về, nhà cũng gần mà.",
	"Gió hôm nay dễ chịu ghê.", "Hồi trẻ chú cũng hay ngồi chỗ này.", ""]
const RAIN := ["Mưa kiểu này chắc còn lâu mới tạnh.", "Hồi nãy nắng thế mà.",
	"Có mang áo mưa không cháu?", "Mưa một chút cho mát đường."]
const TEA := ["Cái ghế cháu ngồi đấy, ngày trước ông Tư ngồi suốt.",
	"Quán này mở từ hồi đường còn chưa trải nhựa cơ.", "Khách quen hôm nay chưa tới nhỉ?"]
const BUS := ["farewell", "homecoming", "late", "doze", "waiting", "tickets"]
const RIVER := ["skiff", "fish", "leaf", "dragonfly", "angler", "paper", "bird", "lights"]
const DAY := ["morning", "shopping", "siesta", "schoolkids", "commute", "evening", "night"]
const CATS := ["paws", "jump", "rub", "curl", "look", "miss"]
const RARE := {"sleepcat": 8, "chase": 5, "chess": 8, "ice": 5, "vendor": 6, "umbrella": 8,
	"fireflies": 10, "kite": 6, "friends": 4, "mother": 3, "nap": 5, "lantern": 3}


static func period(m: int) -> int:
	if m < 360 or m >= 1320:
		return 6
	for i in 5:
		if m < [480, 660, 840, 1020, 1140][i]:
			return i
	return 5


static func tuan_line() -> String:
	var s: RefCounted = QuestManager.story
	if s.p7.played:
		return "Tí, mai làm ván nữa nhé. Tớ để chỗ này cho cậu."
	if s.p7.stage >= 13:
		return "Tí ngồi sát vào đây. Bên này có bóng mát."
	if s.did("closing"):
		return TUAN[4]
	if s.did("restore_yard"):
		return TUAN[3]
	if s.did("take_photo"):
		return TUAN[2]
	return TUAN[1] if s.did("market_arrival") else TUAN[0]


static func thoughts(r: Node, m: int, rain: bool) -> Array:
	var s: RefCounted = QuestManager.story
	var options := ["new"]
	if QuestManager.get_quest_status("deliver_bread") == 3:
		options = ["bread"]
	if QuestManager.get_quest_status("find_lost_cat") == 3:
		options = ["cat"]
	for pair: Array in [["market_arrival","market"], ["take_photo","photo"], ["read_letter","letter"],
			["restore_yard","party"], ["closing","home"]]:
		if s.did(pair[0]):
			options = [pair[1]]
	if rain:
		options.append("rain")
	if period(m) == 2:
		options.append("noon")
	if period(m) >= 5:
		options.append("night")
	if WalletManager.get_balance() < 5000:
		options.append("poor")
	if r.last_food.begins_with("pho"):
		options.append("full")
	if r.initial_energy <= 5:
		options.append("tired")
	return options.map(func(key: String) -> String: return "think_" + key)


static func candidates(r: Node, bucket: int) -> Array:
	var m: int = r.life._clock.get_minutes()
	var area: String = r.region
	var wet: bool = r.weather.rain_intensity() > 0.1
	var field := area in ["canh_dong", "ngoai_o"]
	var town := area in ["neighborhood", "cong_vien", "bo_song"]
	var time := period(m)
	var result := []
	match bucket:
		1:
			if wet:
				return ["rain", "coat", "splash", "drip"]
			if area == "bo_song" and r.water.is_finite():
				result = RIVER.duplicate()
				if time < 5:
					result.erase("lights")
				if r.book.boat:
					result.append_array(["paper", "paper"])
			elif area == "ben_xe":
				result = BUS.duplicate()
				if time < 5:
					result.erase("tickets")
			elif field and m >= 990 and m <= 1110:
				result = ["sunset", "buffalo", "farmer", "smoke", "string"]
			else:
				result = [DAY[time]]
			if town and time < 6:
				result.append("cat")
			if area in ["neighborhood", "cho", "ben_xe"] and time < 6:
				result.append("tea")
		2:
			return thoughts(r, m, wet)
		3:
			if time < 6 and not wet:
				if area in ["cong_vien", "ben_xe", "bo_song", "trung_tam"]:
					result.append("stranger")
				if r.tuan_free():
					result.append("tuan")
				for id: String in NEIGHBORS:
					if r.neighbor_near(id):
						result.append(id)
				if town:
					result.append("cat")
			elif wet:
				result.append("rain")
		4:
			if wet:
				return ["umbrella"]
			if town and time == 2:
				result.append("sleepcat")
			if area == "neighborhood" and time < 5:
				result.append("chase")
			if area == "cong_vien" and time == 0:
				result.append("chess")
			if area == "truong_hoc" and time < 5:
				result.append("ice")
			if time == 2 and area in ["cho", "neighborhood", "ben_xe"]:
				result.append("vendor")
			if area == "canh_dong" and time >= 5:
				result.append("fireflies")
			if area == "ngoai_o" and time in [3,4] and absf(r.weather.wind_speed()) > 8:
				result.append("kite")
			if area in ["cho","ben_xe"] and time < 6:
				result.append("friends")
			if area == "ben_xe" and time in [4,5]:
				result.append("mother")
			if r.tuan_free() and QuestManager.story.did("theme"):
				result.append("nap")
			if area == "bo_song" and time >= 5 and r.water.is_finite() and QuestManager.festival.party_done:
				result.append("lantern")
	return result


static func choose(r: Node, roll: int) -> String:
	if roll < 40:
		return ""
	var bucket := 1 if roll < 70 else (2 if roll < 85 else (3 if roll < 95 else 4))
	var pool := []
	for id: String in candidates(r, bucket):
		if not r.book.available(id, r.start_day):
			continue
		for i in int(RARE.get(id, 1)):
			pool.append(id)
	return "" if pool.is_empty() else pool[r.rng.randi_range(0, pool.size()-1)]
