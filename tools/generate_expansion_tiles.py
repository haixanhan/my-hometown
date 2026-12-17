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
	draw.rectangle((0, 0, 31, 31), fill="#3c777c")
	rng = Random(12)
	for _ in range(18):
		start, y, length = rng.randrange(32), rng.randrange(32), rng.randrange(3, 12)
		color = rng.choice(("#3d6b74", "#45868a", "#508e8e", "#61a3a1"))
		for index in range(length):
			x = (start + index + frame) % 32
			draw.point((x, y), fill=color)
	if bank:
		for x, tone in ((0, "#526559"), (2, "#7d8571"), (6, "#b0a58b"), (10, "#747d72"), (12, "#5a9290")):
			draw.rectangle((x, 0, x + 2, 31), fill=tone)
		for y in (0, 12, 24):
			draw.line((0, y, 10, y + 1), fill="#666f5b")


def rice(draw, mature):
	draw.rectangle((0, 0, 31, 31), fill="#779165" if mature else "#608780")
	rng = Random(170)
	for y in range(4, 32, 8):
		for x in range(3, 32, 7):
			y_base = y + rng.randrange(3)
			draw.line((x - 2, y_base + 1, x + 4, y_base + 1), fill="#506e5b")
			for side in (-1, 1):
				draw.line((x, y_base, x + side * 2, y_base - 3), fill="#426c4d")
				draw.point((x + side * 2, y_base - 3), fill="#ddbe60" if mature else "#a8bb75")
			draw.line((x, y_base, x + 1, y_base - 5), fill="#aabc68")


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
		draw.ellipse((0, 12, 31, 29), fill="#506164")
		draw.ellipse((0, 9, 31, 25), fill="#d6c9ac", outline="#859486")
		draw.ellipse((3, 12, 28, 23), fill="#529194")
		draw.arc((5, 12, 26, 21), 5, 175, fill="#8bbaba")
		draw.line((15, 17, 15, 5), fill="#c2dcd0", width=2)
		draw.arc((8, 5, 16, 17), 185, 340, fill="#a3c6bb")
		draw.arc((15, 5, 23, 17), 200, 355, fill="#a3c6bb")
	else:
		draw.rectangle((6, 10, 25, 26), fill="#ac8c66", outline="#5b5348")
		draw.polygon([(2, 13), (9, 4), (23, 4), (30, 13)], fill="#a86b4f", outline="#6f534b")
		draw.rectangle((13, 18, 18, 25), fill="#5d6e5e")


def deck(draw):
	draw.rectangle((0, 0, 31, 31), fill="#a68964")
	for y in range(0, 32, 8):
		draw.line((0, y, 31, y), fill="#674f42")
		draw.line((1, y + 1, 30, y + 1), fill="#c3a47a")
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
		draw.ellipse((x-w, y-h, x+w, y+h), fill="#435e48", outline="#384b40")
		draw.ellipse((x-w+3, y-h+2, x+w-3, y+h-5), fill="#718951")
		for _ in range(28):
			dx, dy = rng.randrange(-w, w), rng.randrange(-h, h)
			if (dx/w)**2 + (dy/h)**2 < 0.7:
				draw.line((x+dx, y+dy, x+dx+2, y+dy), fill=rng.choice(("#61794b", "#85995d", "#9aa970")))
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
