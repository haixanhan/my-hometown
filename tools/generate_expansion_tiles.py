"""Original 32 px tiles for the town's outdoor landmarks."""

from random import Random

from PIL import Image, ImageDraw


ATLAS_NAME = "vietnam_town_expansion.png"
SIZE = 32
FULL_CELL = "PackedVector2Array(-16, -16, 16, -16, 16, 16, -16, 16)"
FOOTPRINT = "PackedVector2Array(-13, 1, 13, 1, 13, 13, -13, 13)"


def tile(draw_tile, *args):
	image = Image.new("RGBA", (SIZE, SIZE))
	draw_tile(ImageDraw.Draw(image), *args)
	return image


def water(draw, frame, bank=False):
	draw.rectangle((0, 0, 31, 31), fill="#426f71")
	rng = Random(12)
	for index in range(11):
		start, y, length = rng.randrange(32), rng.randrange(32), rng.randrange(3, 15)
		color = rng.choice(("#416a6c", "#4c7979", "#588483", "#5f8c87"))
		for index in range(length):
			x = (start + index + frame * (1 if y % 3 else 2)) % 32
			draw.point((x, y), fill=color)
	if bank:
		for y in range(32):
			edge = (y // 4 + y // 9) % 3
			draw.line((0, y, 8 + edge, y), fill="#7c8871")
			draw.line((1, y, 4, y), fill="#a7a48a")
			draw.line((9 + edge, y, 12 + edge, y), fill="#4e7772")
			if y in (3, 12, 21, 29):
				draw.line((0, y, 6, y + 1), fill="#5b7162")
			if y % 5 in (1, 2):
				draw.point((14 + edge, y), fill="#7b9e8c")


def rice(draw, mature):
	draw.rectangle((0, 0, 31, 31), fill="#728560" if mature else "#60837b")
	rng = Random(170 + int(mature))
	for row, y in enumerate(range(5, 32, 8)):
		draw.line((0, y + 1, 31, y + 1), fill="#667658" if mature else "#54766e")
		for x in range(2 + (row % 2) * 2, 32, 6):
			base = y + rng.randrange(2)
			draw.line((x - 2, base + 1, x + 3, base + 1), fill="#506b51")
			draw.line((x, base, x - 2, base - 3, x - 3, base - 3), fill="#4b704d")
			draw.line((x, base, x + 1, base - 4, x + 3, base - 5), fill="#a3a661" if mature else "#8aa479")
			draw.line((x + 1, base, x + 4, base - 2), fill="#6a8a50")
			if rng.random() < 0.64:
				draw.point((x + 3, base - 5), fill="#d1b667" if mature else "#adc397")


def school():
	image = Image.new("RGBA", (128, 96))
	draw = ImageDraw.Draw(image)
	draw.rectangle((1, 29, 126, 92), fill="#e8c892", outline="#60544e")
	draw.polygon([(3, 29), (14, 4), (113, 4), (125, 29)], fill="#b45d49", outline="#6d4543")
	for y in range(8, 29, 4):
		draw.line((11 - (y - 8) // 3, y, 116 + (y - 8) // 3, y), fill="#db8860")
		for x in range(17 + (y % 3), 113, 8):
			draw.line((x, y + 1, x + 1, y + 3), fill="#8d4b44")
	draw.rectangle((0, 29, 127, 35), fill="#92564b")
	draw.line((1, 35, 126, 35), fill="#f3d69f")
	for x in (10, 38, 76, 104):
		for y in (44, 66):
			draw.rectangle((x - 2, y - 2, x + 16, y + 13), fill="#c3976c")
			draw.rectangle((x, y, x + 14, y + 10), fill="#537277", outline="#6e6557")
			draw.line((x + 7, y, x + 7, y + 10), fill="#dfbd84")
			draw.line((x, y + 5, x + 14, y + 5), fill="#9cb3a0")
	draw.rectangle((55, 61, 73, 91), fill="#855e51")
	draw.rectangle((58, 66, 70, 88), fill="#526c69")
	draw.rectangle((49, 56, 79, 61), fill="#c66f53")
	draw.rectangle((2, 88, 125, 94), fill="#8c8d83")
	draw.line((3, 88, 124, 88), fill="#cac4a5")
	for x in (3, 34, 90, 122):
		draw.line((x, 38, x, 87), fill="#a88867", width=2)
		draw.line((x + 2, 39, x + 2, 87), fill="#f0d5a3")
	draw.rectangle((47, 78, 81, 89), fill="#ba9f79", outline="#807660")
	draw.line((49, 82, 80, 82), fill="#e3c294")
	draw.line((49, 87, 80, 87), fill="#e3c294")
	draw.rectangle((44, 40, 82, 49), fill="#70897c", outline="#5d6b58")
	for x in range(49, 79, 7):
		draw.line((x, 43, x + 4, 43), fill="#ebd29d")
		draw.line((x + 1, 46, x + 2, 46), fill="#c5c2a1")
	draw.line((91, 3, 91, 24), fill="#73644a")
	draw.polygon([(91, 4), (110, 4), (109, 13), (91, 12)], fill="#ad6551")
	draw.line((93, 5, 108, 5), fill="#d59371")
	return image


def shelter():
	image = Image.new("RGBA", (128, 64))
	draw = ImageDraw.Draw(image)
	draw.polygon([(2, 29), (16, 9), (116, 9), (125, 29)], fill="#50888b", outline="#3b555c")
	for x in range(17, 119, 8):
		draw.line((x, 11, x - 4, 26), fill="#72a4a2")
	draw.rectangle((2, 28, 125, 35), fill="#315e67")
	draw.line((4, 29, 124, 29), fill="#afbdb0")
	for x in (7, 39, 88, 116):
		draw.rectangle((x, 35, x + 3, 61), fill="#6c7775")
		draw.line((x, 36, x, 56), fill="#c7bf9f")
	draw.rectangle((43, 44, 84, 53), fill="#a47d53", outline="#5d5446")
	draw.rectangle((44, 53, 85, 55), fill="#6a5844")
	draw.rectangle((92, 36, 113, 52), fill="#ebdb9b", outline="#475e62")
	for y in (40, 43, 47, 49):
		draw.line((96, y, 109, y), fill="#85998c")
	draw.polygon([(7, 61), (117, 61), (122, 63), (8, 63)], fill=(48, 58, 54, 85))
	draw.rectangle((13, 39, 33, 53), fill="#caab79", outline="#536864")
	for x in (16, 22, 27):
		draw.line((x, 42, x + 2, 48), fill="#688780")
	draw.line((44, 46, 83, 46), fill="#cda576")
	draw.line((46, 55, 46, 59), fill="#5f584c")
	draw.line((80, 55, 80, 59), fill="#5f584c")
	for x in (7, 116):
		draw.line((x, 57, x + 3, 57), fill="#b78f5a")
	return image


def bus():
	image = Image.new("RGBA", (96, 32))
	draw = ImageDraw.Draw(image)
	draw.rounded_rectangle((1, 22, 94, 30), radius=4, fill="#454a4b")
	draw.rounded_rectangle((4, 3, 93, 25), radius=5, fill="#e6dbba", outline="#405660")
	draw.rectangle((5, 17, 91, 23), fill="#418686")
	draw.line((6, 17, 90, 17), fill="#86b5ad")
	for x in (11, 25, 39, 53, 70):
		draw.rectangle((x, 7, x + 11, 14), fill="#395d66", outline="#809d98")
		draw.line((x + 1, 12, x + 3, 8), fill="#a0b4a4")
	draw.rectangle((81, 8, 92, 17), fill="#466f73")
	draw.rectangle((78, 16, 84, 23), fill="#5c8381")
	for x in (20, 72):
		draw.ellipse((x - 4, 21, x + 5, 30), fill="#313f46")
		draw.ellipse((x - 2, 23, x + 3, 28), fill="#a5aaa0")
	draw.point((91, 21), fill="#ffe3a0")
	return image


def park_prop(draw, kind):
	if kind == "flower":
		draw.rounded_rectangle((1, 8, 30, 24), radius=5, fill="#a69877", outline="#617257")
		draw.ellipse((3, 9, 29, 21), fill="#54805a")
		for x, y in ((7, 15), (12, 11), (16, 17), (20, 13), (24, 16)):
			draw.ellipse((x, y, x + 3, y + 3), fill="#eac47c" if x % 2 else "#e78d7d")
	elif kind == "fountain":
		draw.ellipse((2, 14, 31, 30), fill=(47, 61, 51, 81))
		draw.ellipse((0, 12, 31, 28), fill="#74867c", outline="#506164")
		draw.ellipse((0, 9, 31, 25), fill="#d6c9ac", outline="#859486")
		draw.ellipse((3, 12, 28, 23), fill="#529194")
		draw.arc((4, 12, 27, 21), 5, 175, fill="#8bbaba")
		draw.arc((9, 14, 23, 21), 5, 180, fill="#91b4a5")
		draw.line((11, 20, 21, 20), fill="#5f9ca0")
		draw.point((26, 19), fill="#c0d1b3")
		draw.point((6, 19), fill="#c0d1b3")
		draw.line((15, 17, 15, 5), fill="#c2dcd0", width=2)
		draw.arc((8, 5, 16, 17), 185, 340, fill="#a3c6bb")
		draw.arc((15, 5, 23, 17), 200, 355, fill="#a3c6bb")
	else:
		draw.rectangle((6, 10, 25, 26), fill="#ac8c66", outline="#5b5348")
		draw.polygon([(2, 13), (9, 4), (23, 4), (30, 13)], fill="#a86b4f", outline="#6f534b")
		draw.rectangle((13, 18, 18, 25), fill="#5d6e5e")


def deck(draw):
	draw.rectangle((0, 0, 31, 31), fill="#a98a66")
	for y in range(0, 32, 8):
		draw.line((0, y, 31, y), fill="#674f42")
		draw.line((1, y + 1, 30, y + 1), fill="#c3a47a")
		for x in (7, 21):
			draw.line((x + y % 3, y + 3, x + 6, y + 3), fill="#927755")
			draw.line((x + 1, y + 6, x + 4, y + 6), fill="#b69b73")
	draw.arc((12, 10, 20, 15), 0, 320, fill="#8b7356")
	for x in (4, 27):
		for y in (3, 11, 19, 27):
			draw.point((x, y), fill="#6f5e4a")


def court():
	image = Image.new("RGBA", (192, 128), "#8a9b87")
	draw = ImageDraw.Draw(image)
	rng = Random(24)
	for _ in range(420):
		x, y = rng.randrange(192), rng.randrange(128)
		draw.line((x, y, min(x + 2, 191), y), fill=rng.choice(("#829683", "#94a48e", "#9da68b")))
	draw.rectangle((5, 5, 186, 122), outline="#e0d6ac", width=2)
	draw.line((96, 6, 96, 121), fill="#e0d6ac", width=2)
	draw.ellipse((79, 47, 113, 81), outline="#e0d6ac", width=2)
	for x, bounds, angles in (
		(6, (6, 45, 35, 83), (270, 90)),
		(185, (156, 45, 185, 83), (90, 270)),
	):
		draw.rectangle(bounds, outline="#e0d6ac", width=2)
		draw.arc((x - 48, 17, x + 48, 111), *angles, fill="#e0d6ac", width=2)
		draw.line((x, 54, x, 74), fill="#d0aa75", width=3)
	return image


def banyan():
	image = Image.new("RGBA", (96, 96))
	draw = ImageDraw.Draw(image)
	draw.ellipse((13, 73, 86, 93), fill=(48, 67, 51, 108))
	for points in (
		[(43, 80), (34, 74), (30, 80), (17, 85), (28, 86), (49, 84)],
		[(48, 80), (56, 74), (66, 82), (79, 87), (64, 88), (45, 85)],
		[(37, 79), (42, 66), (39, 42), (26, 25), (32, 24), (49, 44),
		 (61, 27), (66, 29), (56, 54), (56, 73), (62, 85), (46, 89)],
	):
		draw.polygon(points, fill="#806c4f", outline="#484b40")
	draw.line((32, 33, 47, 55, 46, 72, 41, 82), fill="#ba9c6f", width=3)
	draw.line((59, 34, 51, 55, 51, 75, 55, 83), fill="#5e5946", width=3)
	for x, y, bottom in ((19, 36, 66), (25, 35, 78), (67, 33, 73), (73, 31, 82), (77, 41, 70)):
		draw.line((x, y, x - 2, bottom, x - 4, bottom + 3), fill="#6a6049", width=2)
		draw.line((x - 1, y + 8, x - 3, bottom - 2), fill="#a99264")
	rng = Random("suburb banyan")
	for x, y, w, h in ((29, 36, 25, 17), (64, 36, 27, 19), (18, 28, 17, 14),
					  (47, 21, 28, 18), (70, 26, 23, 15), (45, 37, 21, 16)):
		outline = [(x-w, y), (x-w+2, y-h//2), (x-w//2, y-h+3),
				   (x-w//4, y-h+1), (x+w//4, y-h), (x+w//2, y-h+3),
				   (x+w-3, y-h//2), (x+w, y+1), (x+w//2, y+h-2),
				   (x, y+h), (x-w//2, y+h-3), (x-w+2, y+h//3)]
		draw.polygon(outline, fill="#4c694a", outline="#394f42")
		draw.polygon([(x-w+4,y-1), (x-w//2,y-h+5), (x,y-h+3), (x+w//2,y-h+6),
					  (x+w-5,y-3), (x+w//3,y+h//2), (x-w//2,y+h//2)], fill="#728a56")
		for _ in range(35):
			dx, dy = rng.randrange(-w, w), rng.randrange(-h, h)
			if (dx/w)**2 + (dy/h)**2 < 0.65:
				tone = rng.choice(("#687e50", "#879c60", "#a1ac73")) if dy < 2 else "#57744d"
				draw.line((x+dx, y+dy, x+dx+2, y+dy), fill=tone)
	return image


def reed_bank(draw, south):
	water(draw, 0)
	rng = Random(59)
	for x in range(32):
		depth = 6 + int(3 * abs(15 - x) / 15) + rng.randrange(3)
		edge = 31 if south else 0
		tip = edge - depth if south else depth
		draw.line((x, edge, x, tip), "#8d936c")
		draw.point((x, tip), "#b8af83")
		if x % 7 in (1, 2):
			draw.line((x, tip + (1 if south else -1), x, tip + (5 if south else -5)), "#657b52")


def meadow(draw, kind):
	rng = Random(kind)
	petals = {"daisies": ("#fff1be", "#dfb564"), "violets": ("#d5a7c2", "#f0c7aa")}
	for _ in range(18):
		x, y = rng.randrange(2, 30), rng.randrange(8, 32)
		height = rng.randrange(4, 8)
		draw.line((x - 2, y-height//2, x, y, x+1, y-height), fill=rng.choice(("#66844d", "#8aa65c", "#566f48")))
		if kind in petals and rng.random() < 0.43:
			flower, center = petals[kind]
			draw.line((x, y-height, x + 2, y-height), fill=flower)
			draw.line((x + 1, y-height-1, x+1, y-height+1), fill=flower)
			draw.point((x + 1, y-height), fill=center)


def write_expansion_atlas(path):
	atlas = Image.new("RGBA", (256, 384))
	for frame in range(4):
		atlas.paste(tile(water, frame), (frame * SIZE, 0))
	atlas.paste(tile(water, 0, True), (4 * SIZE, 0))
	atlas.paste(tile(deck), (5 * SIZE, 0))
	atlas.paste(tile(rice, True), (6 * SIZE, 0))
	atlas.paste(tile(rice, False), (7 * SIZE, 0))
	atlas.paste(school(), (0, SIZE))
	atlas.paste(shelter(), (4 * SIZE, SIZE))
	atlas.paste(bus(), (0, 4 * SIZE))
	for x, kind in ((3, "fountain"), (4, "flower"), (5, "hut")):
		atlas.paste(tile(park_prop, kind), (x * SIZE, 4 * SIZE))
	atlas.paste(court(), (0, 5 * SIZE))
	atlas.paste(banyan(), (0, 9 * SIZE))
	for x, south in ((3, False), (4, True)):
		atlas.paste(tile(reed_bank, south), (x * SIZE, 9 * SIZE))
	atlas.paste(tile(deck).transpose(Image.Transpose.ROTATE_90), (5 * SIZE, 9 * SIZE))
	for x, kind in ((6, "daisies"), (7, "grass")):
		atlas.paste(tile(meadow, kind), (x * SIZE, 9 * SIZE))
	atlas.paste(tile(meadow, "violets"), (3 * SIZE, 10 * SIZE))
	atlas.paste(tile(water, 0, True).transpose(Image.Transpose.FLIP_LEFT_RIGHT), (4 * SIZE, 10 * SIZE))
	atlas.save(path)


def expansion_tileset_lines():
	lines = [
		'[sub_resource type="TileSetAtlasSource" id="ExpansionAtlas"]',
		'texture = ExtResource("8_expansion")',
		'texture_region_size = Vector2i(32, 32)',
		'0:0/animation_columns = 4',
		'0:0/animation_speed = 3.0',
	]
	for frame in range(4):
		lines.append(f"0:0/animation_frame_{frame}/duration = 1.0")
	for x in (0, 4, 5, 6, 7):
		lines.append(f"{x}:0/0 = 0")
		surface = "water" if x in (0, 4) else "walk" if x == 5 else "green"
		lines.append(f'{x}:0/0/custom_data_0 = "{surface}"')
		if surface == "water":
			lines.append(f"{x}:0/0/physics_layer_0/polygon_0/points = {FULL_CELL}")
	for y, width in ((1, 8), (2, 8), (3, 4), (4, 6)):
		for x in range(width):
			lines.append(f"{x}:{y}/0 = 0")
			if y == 4:
				lines.append(f"{x}:{y}/0/y_sort_origin = 10")
			if y != 4 or x != 4:
				shape = FULL_CELL if y < 4 else FOOTPRINT
				lines.append(f"{x}:{y}/0/physics_layer_0/polygon_0/points = {shape}")
	for y in range(5, 9):
		for x in range(6):
			lines.append(f"{x}:{y}/0 = 0")
			lines.append(f'{x}:{y}/0/custom_data_0 = "walk"')
	lines.extend((
		"0:9/size_in_atlas = Vector2i(3, 3)", "0:9/0 = 0",
		"0:9/0/texture_origin = Vector2i(0, 32)", "0:9/0/y_sort_origin = 8",
		"0:9/0/physics_layer_0/polygon_0/points = PackedVector2Array(-9, 0, 8, 0, 13, 9, -12, 9)",
	))
	for x, y in ((3, 9), (4, 9), (4, 10)):
		lines.extend((f"{x}:{y}/0 = 0", f'{x}:{y}/0/custom_data_0 = "water"',
					  f"{x}:{y}/0/physics_layer_0/polygon_0/points = {FULL_CELL}"))
	lines.extend(("5:9/0 = 0", '5:9/0/custom_data_0 = "walk"'))
	lines.extend(f"{x}:{y}/0 = 0" for x, y in ((6, 9), (7, 9), (3, 10)))
	return lines
