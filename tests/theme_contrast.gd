extends SceneTree
## Measure the actual center fill of each skin, excluding the decorative edges.

const SKIN: Theme = preload("res://ui/themes/main_theme.tres")
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var button := Button.new()
	button.theme = SKIN
	root.add_child(button)
	if button.get_theme_stylebox("normal") != SKIN.get_stylebox("normal", "Button"):
		push_error("Button did not resolve the project theme")
		quit(1)
		return
	for variant: String in ["Button", "CompactButton", "PrimaryButton", "DangerButton"]:
		button.theme_type_variation = &"" if variant == "Button" else StringName(variant)
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			var key := "font_color" if state == "normal" else "font_" + state + "_color"
			var fill := _fill(button.get_theme_stylebox(state))
			_check(variant + " " + state, button.get_theme_color(key), fill, 4.5)
		var base := _fill(button.get_theme_stylebox("normal"))
		_check(variant + " focused", button.get_theme_color("font_focus_color"), base, 4.5)
		var ring := button.get_theme_stylebox("focus") as StyleBoxFlat
		var backdrop := _fill(SKIN.get_stylebox("panel", "Panel")) if ring.expand_margin_left > 0 else base
		_check(variant + " outline", ring.border_color, backdrop, 3.0)
	button.free()
	var panel := _fill(SKIN.get_stylebox("panel", "Panel"))
	for variant: String in ["Label", "Heading", "MutedLabel", "StatusLabel"]:
		_check(variant, SKIN.get_color("font_color", variant), panel, 4.5)
	print("Theme contrast failures: ", failures)
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(int(failures > 0))


func _fill(style: StyleBox) -> Color:
	if style is StyleBoxFlat:
		return style.bg_color
	var pixels := (style as StyleBoxTexture).texture.get_image()
	return pixels.get_pixelv(pixels.get_size() / 2)


func _check(label: String, ink: Color, fill: Color, threshold: float) -> void:
	var a := ink.srgb_to_linear().get_luminance()
	var b := fill.srgb_to_linear().get_luminance()
	var ratio := (maxf(a, b) + 0.05) / (minf(a, b) + 0.05)
	print("%s %.2f" % [label, ratio])
	if ratio < threshold:
		failures += 1
		push_error(label + " below threshold")
