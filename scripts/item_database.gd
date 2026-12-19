extends RefCounted

const ITEM_DEFINITIONS: Dictionary = {
	"banh_mi": {
		"item_id": "banh_mi",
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
		"display_name": "Bó rau thơm", "description": "Rau thơm mua ở sạp Cô Mai.",
		"max_stack": 10, "icon_path": "res://assets/items/rau_thom.png", "price": 4000
	},
	"rau_canh": {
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


static func get_definition(item_id: String) -> Dictionary:
	var definition: Dictionary = ITEM_DEFINITIONS.get(item_id, {})
	var result: Dictionary = definition.duplicate()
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
