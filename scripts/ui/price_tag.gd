extends Label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(80, 22)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_theme_color_override("font_color", Color("#482a21"))
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("#ffe1a5")
	paper.border_color = Color("#be7043")
	paper.border_width_left = 3
	paper.content_margin_right = 7
	paper.set_corner_radius_all(2)
	add_theme_stylebox_override("normal", paper)


func show_price(amount: int) -> void:
	text = WalletManager.format_vnd(amount)
	add_theme_font_size_override("font_size", 14 if AudioManager.large_text else 12)
