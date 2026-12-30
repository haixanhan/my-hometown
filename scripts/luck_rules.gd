extends RefCounted

const RARE := ["L32","L33","L34","L35","L36","L37"]
const ENERGY := {"L11":8,"L12":12,"L13":5,"L15":5,"L16":15,"L17":10,"L18":8,
	"L19":10,"L21":5,"L23":25,"L27":15,"L30":5,"L33":10,"L35":20}
const MONEY := {"L02":[5000,10000,15000,20000],"L03":[5000,10000,20000],
	"L04":[5000,10000,15000],"L06":[10000,15000,20000,30000],
	"L10":[10000,15000,20000],"L28":[15000],"L33":[10000],"L34":[20000]}
const LINES := {
	"L01":"Ơ, tiền thật này!",
	"L02":"Cầm lấy mà ăn quà, đừng nói mẹ nhé!",
	"L03":"Ủa, quần này vẫn còn tiền!",
	"L04":"Trời nắng thế này, cầm thêm uống nước nhé!",
	"L06":"Trúng thưởng dưới nắp chai rồi!",
	"L07":"Thôi, cô lấy chẵn cho dễ thối!",
	"L10":"Cháu hay giúp cô, cầm ít tiền ăn sáng nhé!",
	"L11":"Nắng thế này, uống cốc trà đã cháu!",
	"L12":"Quả bác vừa hái đấy, ăn thử đi!",
	"L13":"Tao không có cá đâu đấy.",
	"L15":"Ôi, mát rượi!",
	"L16":"Bánh vừa ra lò, cô để phần con đây!",
	"L17":"Bác lỡ tay cho thêm thịt rồi!",
	"L18":"Đúng lúc đang đói!",
	"L19":"Chợp mắt tí mà khỏe hẳn!",
	"L21":"Con nhà ai mà xinh thế nhỉ?",
	"L22":"Khách mở hàng, cô bớt cho!",
	"L23":"Ơ kìa, vào làm mấy miếng rồi đi!",
	"L26":"Mang về cho mẹ ăn nữa!",
	"L27":"Thừa miếng bánh, ăn hộ cô cái!",
	"L28":"Bác vừa lĩnh lương, hôm nay bác bao!",
	"L30":"Cho một miếng bim bim thôi đấy!",
	"L32":"Hôm nay bác đãi một tô!",
	"L33":"Lân vào ngõ, lộc vào nhà!",
	"L34":"Mày kiếm tiền còn giỏi hơn tao…",
	"L35":"Lâu lắm rồi mới thấy cầu vồng…",
	"L36":"Hôm nay cô trúng số, chọn một món cô bao!",
	"L37":"Hôm nay cả xóm có chuyện gì mà vui thế!"
}


static func week(day: int) -> int:
	return floori((day-1)/7.0)


static func start(day: int, old: Dictionary) -> Dictionary:
	var same := week(int(old.get("day",0))) == week(day)
	return {"day":day,"used":[],"rare":int(old.rare) if same else 0,
		"money":0,"energy":0,"cool":old.get("cool",75),"wait":old.get("wait",0),"jackpot":false,
		"bought":false,"visits":0,"walk":0}


static func valid(b: Variant, day: int) -> bool:
	if not b is Dictionary or not b.get("used") is Array or b.used.size()>5 or not b.get("bought") is bool:
		return false
	var limits := {"day":day,"money":25000,"energy":35,"rare":2,"cool":120,"wait":900,"visits":1000000,"walk":1000000}
	for key: String in limits:
		var v: Variant = b.get(key)
		if not (v is int or v is float) or not is_finite(v) or v<0 or v>limits[key]:
			return false
		if key not in ["cool","wait"] and int(v)!=v:
			return false
	if not b.get("jackpot") is bool or (b.jackpot and not ("L01" in b.used or "L06" in b.used)):
		return false
	var seen := {}
	var count := int(b.jackpot)
	for id: Variant in b.used:
		if not id is String or (not LINES.has(id) and id!="D13") or seen.has(id):
			return false
		seen[id] = true
		count += int(id in RARE)
	return b.day>=1 and count<=1 and count<=b.rare


static func eligible(b: Dictionary, id: String) -> bool:
	if (not LINES.has(id) and id!="D13") or b.cool>0 or id in b.used or b.used.size()>=5:
		return false
	if id in RARE:
		if b.rare>=2 or b.jackpot:
			return false
		for previous in b.used:
			if previous in RARE:
				return false
	return true


static func record(b: Dictionary, id: String, money: int, energy: int, delay: int) -> void:
	b.used.append(id)
	if money>25000 and id in ["L01","L06"]:
		b.jackpot = true
		b.rare += 1
	elif id in RARE:
		b.rare += 1
	else:
		b.money += money
		b.energy += energy
	b.cool = delay
	b.wait = 0
