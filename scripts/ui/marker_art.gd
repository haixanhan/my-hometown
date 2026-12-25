extends RefCounted

# Native 7x11 and 8x12 masks keep the outline and the one-pixel gap intact.
const SIDE := [
	".#####.", "#hhhhh#", "#hyyys#", ".#yys#.", ".#yys#.", ".#sss#.",
	"..###..", ".......", "..###..", "..#y#..", "..###..",
]
const MAIN := [
	".######.", "#hhhhhh#", "#hyyyys#", "#hyyyys#", ".#yyys#.", ".#yyys#.",
	"..#ss#..", "..####..", "........", "..####..", "..#yy#..", "..####..",
]
const COLORS := {"#": Color("#422514"), "h": Color("#fff6a3"),
	"y": Color("#ffd93d"), "s": Color("#e89316")}


static func make(main: bool) -> Texture2D:
	var rows: Array = MAIN if main else SIDE
	var image := Image.create(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y: int in rows.size():
		for x: int in image.get_width():
			image.set_pixel(x, y, COLORS.get(rows[y][x], Color.TRANSPARENT))
	return ImageTexture.create_from_image(image)
