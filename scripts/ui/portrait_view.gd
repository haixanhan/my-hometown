extends Control
## Keep export controls outside the printed postcard.
const TITLES := ["Ảnh gốc", "Viền giấy", "Một Góc Phố Nhỏ", "Trung thu năm ấy"]
var source: Texture2D
var style := 0
var pad := false
var message := ""
var busy := false
var hint := 3.0


func present(texture: Texture2D, gamepad: bool) -> void:
	source = texture
	pad = gamepad
	size = Vector2(640,360)
	mouse_filter = MOUSE_FILTER_STOP
	texture_filter = TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	if hint > 0:
		hint -= delta
		if hint <= 0:
			queue_redraw()


func control(event: InputEvent) -> void:
	if busy:
		return
	pad = event is InputEventJoypadButton
	if event.is_action_pressed("ui_cancel"):
		hide()
		queue_free()
		return
	hint = 3
	message = ""
	if event.is_action_pressed("ui_right") or event.is_action_pressed("ui_left"):
		style = posmod(style + (1 if event.is_action_pressed("ui_right") else -1), TITLES.size())
	elif (event is InputEventKey and event.keycode == KEY_P) or (pad and event.button_index == JOY_BUTTON_A):
		var pictures := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
		var directory := pictures.path_join("MyHomeTown") if not pictures.is_empty() else "user://MyHomeTown"
		var path := await export_png(directory)
		if path.is_empty() and not directory.begins_with("user://"):
			path = await export_png("user://MyHomeTown")
		message = "Không thể ghi ảnh PNG." if path.is_empty() else "Đã lưu  ·  " + path
		hint = 5
	queue_redraw()


func export_png(directory: String) -> String:
	if busy or DirAccess.make_dir_recursive_absolute(directory) != OK:
		return ""
	busy = true
	var image := source.get_image()
	if style != 0:
		var print_view := SubViewport.new()
		print_view.size = Vector2i(672,418)
		print_view.world_2d = World2D.new()
		print_view.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(print_view)
		var paper := Node2D.new()
		print_view.add_child(paper)
		paper.draw.connect(_paper.bind(paper))
		await RenderingServer.frame_post_draw
		image = print_view.get_texture().get_image()
		print_view.queue_free()
	var base := directory.path_join("Trung-thu-" + Time.get_datetime_string_from_system().replace(":","-"))
	var path := base + ".png"
	var n := 1
	while FileAccess.file_exists(path):
		path = "%s-%d.png" % [base,n]
		n += 1
	busy = false
	return path if image != null and image.save_png(path) == OK else ""


func _paper(canvas: CanvasItem) -> void:
	canvas.draw_rect(Rect2(0,0,672,418),Color("#fff0cd"))
	var height := 320 if source.get_width() == 320 else 360
	canvas.draw_texture_rect(source,Rect2(16,196-height/2.0,640,height),false)
	if style > 1:
		canvas.draw_string(ThemeDB.fallback_font,Vector2(0,403),TITLES[style],HORIZONTAL_ALIGNMENT_CENTER,672,18,Color("#653744"))


func _draw() -> void:
	draw_rect(Rect2(0,0,640,360),Color("#151020"))
	if style == 0:
		var height := 320 if source.get_width() == 320 else 360
		draw_texture_rect(source,Rect2(0,180-height/2.0,640,height),false)
	else:
		draw_set_transform(Vector2(34,2),0,Vector2.ONE*0.85)
		_paper(self)
		draw_set_transform(Vector2.ZERO)
	if hint > 0:
		draw_rect(Rect2(0,330,640,30),Color("#14162ceb"))
		var keys := "%s  Xuất PNG     %s  Trở lại" % [PadControls.label(0),PadControls.label(1)] if pad else "P  Xuất PNG     Esc  Trở lại"
		var text := "←  %s  →       %s" % [TITLES[style],keys] if message.is_empty() else message
		draw_string(ThemeDB.fallback_font,Vector2(8,350),text,HORIZONTAL_ALIGNMENT_CENTER,624,13,Color("#fff4d0"))
