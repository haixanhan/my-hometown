extends RefCounted

const BOWLS := ["pho_chin", "pho_tai", "pho_dac_biet"]
const ONIONS := ["Hành vừa", "Không hành", "Ít hành", "Nhiều hành"]
const LIME := 4
const CHILI := 8
const QUAY := 16
const TEA := 32
const ITEM_DEFINITIONS: Dictionary = {
	"pho_chin": {"display_name": "Phở chín", "energy": 55, "price": 15000, "icon_path": "res://assets/items/pho_chin.png"},
	"pho_tai": {"display_name": "Phở tái", "energy": 65, "price": 18000, "icon_path": "res://assets/items/pho_tai.png"},
	"pho_dac_biet": {"display_name": "Phở đặc biệt", "energy": 85, "price": 25000, "icon_path": "res://assets/items/pho_dac_biet.png"},
	"quay": {"display_name": "Quẩy", "energy": 6, "price": 2000, "max_stack": 10, "icon_path": "res://assets/items/quay.png", "description": "Quẩy giòn của Bác Năm. Hồi 6 năng lượng."},
	"can_tre": {
		"display_name": "Cần câu tre", "max_stack": 1,
		"description": "Quà của Chú Bảy. Dùng bên mép nước, nhấn Space khi phao chìm. Mỗi lượt tốn 2 năng lượng.",
		"icon_path": "res://assets/items/can_tre.png"
	},
	"ca_ro": {"display_name": "Cá rô đồng", "price": 2000, "icon_path": "res://assets/items/ca_ro.png"},
	"ca_loc": {"display_name": "Cá lóc", "price": 5000, "icon_path": "res://assets/items/ca_loc.png"},
	"ca_chep": {"display_name": "Cá chép", "price": 8000, "icon_path": "res://assets/items/ca_chep.png"},
	"phieu_giao_hang": {
		"display_name": "Phiếu giao hàng", "max_stack": 1,
		"description": "Quà của Bà Sáu. Đặt món ở tiệm Cô Hoa hoặc quán phở Bác Năm. Mỗi ngày một đơn.",
		"icon_path": "res://assets/items/phieu_giao_hang.png"
	},
	"trai_cay": {
		"display_name": "Trái cây", "max_stack": 10, "energy": 5,
		"description": "Quả chín vừa hái. Hồi 5 năng lượng.",
		"icon_path": "res://assets/items/trai_cay.png"
	},
	"banh_mi": {
		"item_id": "banh_mi",
		"quest_item": true,
		"display_name": "Bánh mì",
		"description": "Bánh mì cần giao cho khách của Cô Lan.",
		"max_stack": 10,
		"icon_path": "res://assets/items/banh_mi.png",
		"price": 0,
		"shop_item": false
	},
	"tra_da": {
		"item_id": "tra_da",
		"display_name": "Trà đá",
		"description": "Ly trà đá mát lạnh. Hồi 12 năng lượng hoặc dùng làm quà.",
		"max_stack": 10,
		"icon_path": "res://assets/items/tra_da.png",
		"price": 3000,
		"energy": 12,
		"shop_item": true
	},
	"nuoc_mia": {
		"item_id": "nuoc_mia",
		"display_name": "Nước mía",
		"description": "Nước mía ép ngọt mát. Hồi 26 năng lượng.",
		"max_stack": 10,
		"icon_path": "res://assets/items/nuoc_mia.png",
		"price": 10000,
		"energy": 26,
		"shop_item": true
	},
	"nuoc_mam": {
		"item_id": "nuoc_mam",
		"quest_item": true,
		"display_name": "Nước mắm",
		"description": "Chai nước mắm dùng trong bữa cơm.",
		"max_stack": 10,
		"icon_path": "res://assets/items/nuoc_mam.png",
		"price": 25000,
		"shop_item": true
	},
	"banh_bao": {
		"item_id": "banh_bao",
		"display_name": "Bánh bao",
		"description": "Bánh bao nóng. Hồi 34 năng lượng.",
		"max_stack": 10,
		"icon_path": "res://assets/items/banh_bao.png",
		"price": 8000,
		"energy": 34,
		"shop_item": true
	},
	"rau_thom": {
		"quest_item": true,
		"display_name": "Bó rau thơm", "description": "Rau thơm mua ở sạp Cô Mai.",
		"max_stack": 10, "icon_path": "res://assets/items/rau_thom.png", "price": 4000
	},
	"rau_canh": {
		"quest_item": true,
		"display_name": "Giỏ rau canh", "description": "Giỏ cải và rau nấu canh cho bữa cơm chiều.",
		"max_stack": 10, "icon_path": "res://assets/items/rau_canh.png", "price": 5000
	},
	"goi_banh_mi": {
		"display_name": "Phần bánh giao", "description": "Bánh mì gói dây của Cô Lan.",
		"max_stack": 10, "icon_path": "res://assets/items/goi_banh_mi.png", "quest_item": true
	},
	"kien_cho": {
		"display_name": "Kiện hàng chợ", "description": "Kiện niêm phong gửi cho Chú Bảy.",
		"max_stack": 1, "icon_path": "res://assets/items/kien_cho.png", "quest_item": true
	},
	"goi_giao_gap": {
		"display_name": "Gói hàng giao gấp", "description": "Kiện buộc dây đỏ cần giao trước giờ xe đi.",
		"max_stack": 1, "icon_path": "res://assets/items/goi_giao_gap.png", "quest_item": true
	},
	"vi_that_lac": {
		"display_name": "Ví thất lạc", "description": "Trong ví có ảnh gia đình và phiếu mua hàng.",
		"max_stack": 1, "icon_path": "res://assets/items/vi_that_lac.png", "quest_item": true
	},
	"banh_trung_thu": {
		"item_id": "banh_trung_thu",
		"display_name": "Bánh Trung thu",
		"description": "Bánh nướng nhân sen từ đêm hội. Hồi 45 năng lượng.",
		"max_stack": 10,
		"icon_path": "res://assets/items/banh_trung_thu.png",
		"energy": 45
	}
}


# One slot per takeout bowl. Its ID carries the recipe through storage and save v3.
static func pack_bowl(base: String, options: int) -> String:
	return base if options == 0 else "%s_%d" % [base, options]


static func bowl_base(id: String) -> String:
	if id in BOWLS:
		return id
	if not id.begins_with("pho_"):
		return ""
	var stem := id.left(id.rfind("_"))
	var bits := id.substr(stem.length() + 1).to_int()
	return stem if stem in BOWLS and bits in range(1, 64) and pack_bowl(stem, bits) == id else ""


static func options_for(id: String) -> int:
	return 0 if id in BOWLS else id.get_slice("_", id.get_slice_count("_") - 1).to_int()


static func get_definition(item_id: String) -> Dictionary:
	var bowl := bowl_base(item_id)
	var definition: Dictionary = ITEM_DEFINITIONS.get(item_id if bowl.is_empty() else bowl, {})
	var result: Dictionary = definition.duplicate()
	if not bowl.is_empty():
		var flags := options_for(item_id)
		var notes: PackedStringArray = [ONIONS[flags & 3]]
		if flags & LIME:
			notes.append("chanh")
		if flags & CHILI:
			notes.append("ớt")
		for side: String in ["quay", "tra_da"]:
			if flags & (QUAY if side == "quay" else TEA):
				var extra: Dictionary = ITEM_DEFINITIONS[side]
				result.energy += extra.energy
				result.price += extra.price
				notes.append(extra.display_name.to_lower())
		result["taste"] = ", ".join(notes)
		result["description"] = "%s. Hồi %d năng lượng." % [result.taste, result.energy]
		result["max_stack"] = 1
	if not result.is_empty():
		result["item_id"] = item_id
	return result


static func get_shop_item_ids() -> Array[String]:
	var item_ids: Array[String] = []
	for item_id_variant in ITEM_DEFINITIONS:
		var item_id: String = str(item_id_variant)
		if bool(ITEM_DEFINITIONS[item_id].get("shop_item", false)):
			item_ids.append(item_id)
	return item_ids
