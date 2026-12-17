"""Draw the street expansion atlas directly on the game's 32 px grid."""

from PIL import Image, ImageDraw

ATLAS_NAME = "vietnam_street_details.png"
HOUSE_STYLES = (
	("#e7bd80", "#a2563e", "#356d62", "bread"),
	("#a8c5ae", "#456568", "#29685f", "grocery"),
	("#e3b7aa", "#ad5947", "#527379", "home"),
	("#d8d4aa", "#806447", "#5e7044", "home"),
	("#afc6cf", "#576f71", "#a05e45", "shutter"),
	("#d7a980", "#a76049", "#99583d", "market"),
)


def shade(color, amount):
	return tuple(max(0, min(255, int(color[i:i + 2], 16) + amount))
				 for i in (1, 3, 5))


def draw_house(wall, roof, trim, use):
	image = Image.new("RGBA", (96, 96))
	draw = ImageDraw.Draw(image)
	rect = draw.rectangle
	line = draw.line
	rect((1, 25, 94, 95), shade(wall, -45))
	rect((3, 27, 91, 91), wall)
	rect((4, 27, 90, 34), shade(wall, -28))
	rect((4, 61, 90, 65), shade(wall, -24))
	rect((4, 66, 90, 67), shade(wall, 13))
	rect((4, 92, 90, 95), "#77716a")
	for x in (7, 85):
		rect((x, 33, x + 3, 91), shade(wall, 14))
	for x, y in ((13, 39), (77, 57), (17, 79), (79, 72), (70, 41)):
		line((x, y, x + 4, y), shade(wall, -20))

	draw.polygon([(7, 1), (86, 1), (95, 27), (0, 27)], fill=roof)
	if use in ("shutter", "grocery"):
		for x in range(8, 89, 4):
			line((x, 2, x + (x - 48) // 6, 26), shade(roof, -25))
			line((x + 1, 2, x + (x - 48) // 6 + 1, 26), shade(roof, 22))
	else:
		for y in range(4, 27, 5):
			inset = max(1, (25 - y) // 3)
			line((inset, y, 95 - inset, y), shade(roof, -35))
			for x in range(inset + (y % 3) * 2, 95 - inset, 6):
				line((x, y - 3, x, y - 1), shade(roof, -23))
				line((x + 1, y - 3, x + 2, y - 3), shade(roof, 28))
	rect((3, 27, 92, 29), shade(roof, -48))
	line((8, 1, 85, 1), shade(roof, 32), width=2)
	for x in (20, 53):
		rect((x, 37, x + 22, 55), shade(trim, -40))
		rect((x + 4, 39, x + 18, 52), "#354b48")
		rect((x + 5, 40, x + 10, 49), "#7f9d8c")
		for shutter in (x + 1, x + 17):
			rect((shutter, 39, shutter + 4, 53), trim)
			for y in range(41, 53, 3):
				line((shutter, y, shutter + 4, y), shade(trim, 30))
	rect((15, 53, 83, 55), "#46504a")
	for x in range(17, 83, 5):
		line((x, 56, x, 61), "#5b665d")
	rect((14, 62, 84, 64), shade(wall, 15))
	if use == "shutter":
		rect((18, 69, 79, 92), shade(trim, -39))
		rect((21, 72, 76, 91), trim)
		for y in range(74, 91, 3):
			line((22, y, 75, y), shade(trim, 27))
		rect((46, 86, 51, 88), shade(trim, -28))
	elif use == "home":
		rect((25, 69, 70, 91), shade(trim, -34))
		for x in range(27, 70, 6):
			line((x, 70, x + 4, 83, x, 90), shade(trim, 18))
			line((x + 4, 70, x, 83, x + 4, 90), trim)
		rect((75, 74, 80, 80), "#e7dcd0")
		rect((76, 75, 79, 76), "#52797e")
	else:
		rect((16, 70, 80, 91), "#303e36")
		for x in range(20, 79, 8):
			if use == "bread":
				draw.ellipse((x, 81, x + 6, 84), fill="#e6a154")
				line((x + 2, 82, x + 4, 82), "#f2cd83")
			elif use == "market":
				draw.ellipse((x, 79, x + 7, 85), fill=("#94a74a", "#db8656")[(x // 8) % 2])
			else:
				rect((x, 76, x + 4, 88), ("#e9ac57", "#c47d52", "#8ba765")[(x // 8) % 3])
				rect((x + 1, 76, x + 3, 78), "#e5d4a7")
		rect((17, 85, 79, 87), "#82543d")
		rect((15, 66, 81, 72), shade(trim, -32))
		for x in range(12, 84, 8):
			draw.polygon([(x + 2, 70), (x + 9, 70), (x + 7, 77), (x, 77)],
						 fill=trim if x % 16 == 4 else "#eadac2")
		line((12, 78, 82, 78), shade(trim, -24))
	# Potted foliage tucked into the ends of the frontage.
	for x in (10, 84):
		rect((x - 2, 88, x + 3, 92), "#a86443")
		for dx, dy, color in ((-2, -3, "#598144"), (2, -5, "#80963f"),
							 (0, -7, "#689452"), (3, -1, "#3d6b4b")):
			draw.ellipse((x + dx - 2, 88 + dy - 2, x + dx + 2, 88 + dy + 1), fill=color)
	return image


def draw_street_detail(kind, frame=1):
	image = Image.new("RGBA", (32, 32))
	draw = ImageDraw.Draw(image)
	if kind == 0:  # Laundry on an upper balcony.
		draw.line((2, 13, 30, 13), fill="#625748")
		for x, color in ((4, "#f2e6ce"), (13, "#bf6863"), (22, "#92bdcf")):
			y = 20 + (frame + x) % 3
			draw.polygon([(x, 14), (x + 5, 14), (x + 5 + frame, y),
						  (x + frame, y)], fill=color)
			draw.line((x + 1, 14, x + frame + 1, y - 1), fill=shade(color, -25))
	elif kind == 1:  # Canvas valance.
		for x in range(2, 30, 4):
			color = "#627d66" if x % 8 == 2 else "#e5d1a8"
			y = 19 + (frame + x // 8) % 3
			draw.polygon([(x + 1, 9), (x + 4, 9), (x + 3, y), (x, y)], fill=color)
			draw.line((x, y, x + 3, y), fill=shade(color, -25))
		draw.line((3, 9, 29, 9), fill="#5a5c45")
	elif kind == 2:  # Bougainvillea moving on a boundary wall.
		offset = (0, 1, 2, 1)[frame]
		draw.line((15, 29, 16, 17, 10 + offset, 7), fill="#655744", width=2)
		for x, y, radius, color in ((8, 11, 6, "#3d6748"), (17, 9, 6, "#557b4b"),
									(21, 15, 5, "#3d6748"), (12, 17, 5, "#65864f")):
			x += offset
			draw.ellipse((x - radius, y - radius, x + radius, y + radius), fill=color)
			draw.rectangle((x - 3, y - 2, x, y), fill="#ce6489")
			draw.rectangle((x + 1, y + 1, x + 3, y + 2), fill="#e490a6")
	elif kind == 3:  # Wall fan.
		draw.ellipse((9, 8, 23, 22), fill="#dde2d1", outline="#63766b")
		tips = ((16, 10), (20, 11), (21, 15), (20, 19), (16, 20), (12, 19), (11, 15), (12, 11))
		for index in (frame, frame + 4):
			draw.line((16, 15, *tips[index]), fill="#51847a", width=3)
		draw.rectangle((15, 14, 17, 16), fill="#435e5a")
	elif kind == 4:  # Street lamp and electrical box.
		draw.ellipse((9, 24, 24, 29), fill=(37, 45, 43, 86))
		draw.polygon([(14, 4), (16, 3), (18, 7), (18, 27), (13, 27)],
					 fill="#99998a", outline="#29353b")
		draw.line((15, 8, 15, 23), fill="#c4b798")
		draw.line((17, 5, 20, 3, 24, 4), fill="#29353b", width=2)
		draw.rectangle((23, 4, 29, 7), fill="#555854", outline="#29353b")
		draw.line((24, 7, 28, 7), fill="#f3d8a1")
		draw.rectangle((10, 14, 14, 20), fill="#797d76", outline="#29353b")
		draw.point((12, 17), fill="#d8be84")
		draw.line((14, 24, 17, 24), fill="#a35f50")
		draw.line((14, 25, 17, 25), fill="#d5bda0")
	elif kind == 5:  # Crates and water bottles.
		draw.ellipse((3, 24, 29, 28), fill=(37, 45, 43, 80))
		draw.rectangle((4, 19, 27, 27), fill="#6e4a36", outline="#29353b")
		for x in range(6, 26, 5):
			draw.rectangle((x, 15, x + 3, 23), fill="#729da0", outline="#405659")
			draw.line((x + 1, 16, x + 1, 18), fill="#d5e0cc")
			draw.line((x + 1, 14, x + 2, 14), fill="#e2ddcb")
		draw.line((5, 24, 26, 24), fill="#c39a70")
		draw.line((6, 26, 25, 26), fill="#a07a53")
	elif kind == 6:  # Painted concrete planter.
		draw.ellipse((3, 25, 30, 30), fill=(37, 45, 43, 82))
		draw.polygon([(4, 21), (27, 21), (25, 27), (6, 27)],
					 fill="#b8946f", outline="#29353b")
		draw.line((4, 27, 27, 27), fill="#705b51")
		for x in (7, 14, 21):
			draw.ellipse((x - 2, 12 + x % 4, x + 6, 23), fill="#567845", outline="#3e6148")
			draw.line((x, 20, x + 2, 17), fill="#81935e")
			draw.ellipse((x + 2, 14, x + 5, 17), fill="#d5ab57")
			draw.point((x + 3, 15), fill="#f5d995")
		draw.line((6, 23, 25, 23), fill="#e5c597")
	elif kind == 7:  # Vent cover on a damp concrete sidewalk.
		draw.rectangle((4, 10, 27, 21), fill="#796d5f")
		for x in range(6, 27, 3):
			draw.line((x, 12, x, 19), fill="#b4a48b")
	return image


def write_street_atlas(path):
	atlas = Image.new("RGBA", (9 * 32, 12 * 32))
	for index, style in enumerate(HOUSE_STYLES):
		atlas.paste(draw_house(*style), (index % 3 * 96, index // 3 * 96))
	for kind in range(8):
		column, row = (0, 6 + kind) if kind < 4 else (kind, 10)
		for frame in range(4 if kind < 4 else 1):
			atlas.paste(draw_street_detail(kind, frame), ((column + frame) * 32, row * 32))
	for index, color in enumerate(("#a85c49", "#a48448", "#507d83")):
		canopy = Image.new("RGBA", (96, 32))
		draw = ImageDraw.Draw(canopy)
		draw.polygon([(9, 2), (87, 2), (95, 26), (0, 26)], fill=shade(color, -35))
		for x in range(1, 90, 8):
			top = 9 + x * 78 // 96
			fabric = color if x % 16 == 1 else "#e0d2b4"
			draw.polygon([(top, 4), (top + 7, 4), (x + 7, 24), (x, 24)], fill=fabric)
			draw.rectangle((x, 24, x + 6, 27), fill=shade(fabric, -19))
		draw.line((8, 3, 88, 3), fill="#e3bc89")
		atlas.paste(canopy, (index * 96, 11 * 32))
	atlas.save(path)


def street_tileset_lines():
	lines = [
		'[sub_resource type="TileSetAtlasSource" id="StreetAtlas"]',
		'texture = ExtResource("4_street")',
		"texture_region_size = Vector2i(32, 32)",
	]
	for row in range(6):
		for column in range(9):
			lines.append(f"{column}:{row}/0 = 0")
			lines.append(
				f"{column}:{row}/0/physics_layer_0/polygon_0/points = "
				"PackedVector2Array(-16, -16, 16, -16, 16, 16, -16, 16)"
			)
	for row in range(6, 10):
		lines += [
			f"0:{row}/animation_columns = 4",
			f"0:{row}/animation_speed = 2.0",
			f"0:{row}/animation_mode = 1",
			f"0:{row}/animation_frame_count = 4",
			*(f"0:{row}/animation_frame_{frame}/duration = 1.0" for frame in range(4)),
			f"0:{row}/0 = 0",
		]
	for column in range(4, 8):
		lines.append(f"{column}:10/0 = 0")
	lines.append(
		"4:10/0/physics_layer_0/polygon_0/points = "
		"PackedVector2Array(-4, 6, 4, 6, 4, 12, -4, 12)"
	)
	for column in range(9):
		lines.append(f"{column}:11/0 = 0")
	return lines
