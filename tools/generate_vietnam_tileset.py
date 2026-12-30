from __future__ import annotations

import hashlib
import random
import zlib
from collections.abc import Callable
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont
from generate_block_details import ATLAS_NAME as BLOCK_ATLAS_NAME
from generate_block_details import TILES as BLOCK_TILES, block_tileset_lines, write_block_atlas
from generate_expansion_tiles import ATLAS_NAME as EXPANSION_ATLAS_NAME
from generate_expansion_tiles import expansion_tileset_lines, write_expansion_atlas
from generate_street_details import ATLAS_NAME, street_tileset_lines, write_street_atlas
from generate_street_network import ATLAS_NAME as NETWORK_ATLAS_NAME
from generate_street_network import VARIANTS as NETWORK_TILES, network_tileset_lines, write_street_network_atlas
from generate_townscape import ATLAS_NAME as TOWNSCAPE_ATLAS_NAME
from generate_townscape import townscape_tileset_lines, write_townscape_atlas


ROOT = Path(__file__).resolve().parents[1]
TILE_SIZE = 32
ATLAS_COLUMNS = 8
ATLAS_ROWS = 8

PALETTE: dict[str, str] = {
	"outline": "#27343B",
	"shadow": "#39464A",
	"highlight": "#FFF0CE",
	"cream": "#F2DFB5",
	"grass": "#6F9667",
	"grass_light": "#91AE75",
	"grass_dark": "#4E7153",
	"leaf": "#597D50",
	"grass_mid": "#7F9D67",
	"grass_moss": "#66895D",
	"flower_warm": "#E4C27D",
	"dirt": "#A77D5A",
	"dirt_dark": "#805D48",
	"stone": "#958E80",
	"stone_light": "#B6AA91",
	"concrete": "#AAA497",
	"concrete_light": "#C8BDA8",
	"concrete_dark": "#777C78",
	"paving_seam": "#958E81",
	"asphalt": "#515B63",
	"asphalt_light": "#636D73",
	"asphalt_dark": "#414A53",
	"asphalt_patch": "#48535C",
	"white_paint": "#E7E1CC",
	"yellow_paint": "#D5AE56",
	"plaster": "#D8BD83",
	"plaster_light": "#E8D19A",
	"blue_wall": "#75999A",
	"blue_light": "#9BB5A9",
	"gray_wall": "#858B88",
	"brick": "#A85F4D",
	"brick_dark": "#7F493E",
	"roof": "#687578",
	"roof_light": "#8A9995",
	"teal": "#4D8A87",
	"teal_light": "#75A89C",
	"red": "#C15E4C",
	"red_dark": "#8F463D",
	"wood": "#8B634B",
	"silver": "#BCC4B8",
	"green": "#4E7957",
	"pot": "#B9674F",
	"produce_red": "#D85A46",
	"produce_yellow": "#E2B650",
	"fish": "#6F9296",
	"fish_light": "#C2D3CA",
	"meat": "#A84E4D",
	"plastic_blue": "#3C7F93",
	"ice": "#D9E7E2",
}

GROUND_ROWS: tuple[tuple[str, ...], ...] = (
	(
		"grass base", "grass variation", "compact dirt", "compact dirt variation",
		"concrete ground", "concrete variation", "tiled shop floor",
		"tiled shop floor variation",
	),
	(
		"asphalt road", "asphalt road variation", "asphalt road center",
		"road edge top", "road edge bottom", "concrete sidewalk",
		"sidewalk variation", "sidewalk curb",
	),
	(
		"drainage gutter", "simple white road marking", "simple yellow road marking",
		"pedestrian crossing fragment A", "pedestrian crossing fragment B",
		"pedestrian crossing fragment C", "pedestrian crossing fragment D",
		"manhole cover",
	),
	(
		"grass clump A", "grass clump B", "gravel dirt", "leafy dirt",
		"square concrete", "patched concrete", "shop tile pattern A",
		"shop tile pattern B",
	),
	(
		"light asphalt", "dark asphalt", "road edge left", "road edge right",
		"road shoulder", "sidewalk corner", "cracked sidewalk", "tile border",
	),
	(
		"gutter segment A", "gutter segment B", "short white marking",
		"long white marking", "short yellow marking", "crossing stripe horizontal",
		"crossing stripe vertical", "manhole variation",
	),
	(
		"soft grass shadow", "sparse grass", "wheel-marked dirt",
		"grass-edged dirt", "light concrete", "dark concrete", "light shop tiles",
		"dark shop tiles",
	),
	(
		"grass corner", "grass upper border", "grass lower border", "dirt corner",
		"concrete corner", "sidewalk corner variation", "asphalt shoulder variation",
		"shop tile border variation",
	),
)

OBJECT_ROWS: tuple[tuple[str, ...], ...] = (
	(
		"pale yellow plaster wall", "faded blue wall", "grey concrete wall",
		"red-brown brick wall", "corrugated metal roof",
		"blue corrugated metal roof", "flat rooftop edge left",
		"flat rooftop edge right",
	),
	(
		"tube-house lower facade A", "tube-house lower facade B",
		"tube-house upper facade A", "tube-house upper facade B",
		"shuttered upper window", "window with shade", "narrow balcony",
		"facade vent block",
	),
	(
		"rolling metal shop door", "glass shop door", "door frame left",
		"door frame right", "shop counter", "striped street-food awning",
		"plain street-food awning", "bakery shopfront window",
	),
	(
		"blue plastic chair", "red plastic stool", "small stainless-steel table",
		"tea thermos", "bread display cart", "parked motorbike side-facing",
		"parked motorbike front-facing", "outdoor air-conditioning unit",
	),
	(
		"electric meter box", "utility pole", "overhead cable junction",
		"street lamp", "red plastic crate", "bottled-drink crate",
		"trash bin", "neighborhood signboard blank",
	),
	(
		"small potted plant", "street tree", "young street tree",
		"tree shadow or base", "shrub", "banana plant", "small flower planter",
		"compact shop counter",
	),
	(
		"yellow tube-house facade variation", "blue tube-house facade variation",
		"brick tube-house facade variation", "partially open rolling door",
		"open glass shop door", "corrugated roof edge", "blue roof edge",
		"projecting window sill",
	),
	(
		"blue chair variation", "red stool variation", "steel table variation",
		"motorbike side variation", "motorbike front variation",
		"potted plant variation", "street tree canopy variation",
		"blank signboard variation",
	),
)

MARKET_ROWS: tuple[tuple[str, ...], ...] = (
	(
		"vegetable market stall", "fish market stall", "meat market stall",
		"vegetable basket", "empty woven basket", "woven tray",
		"blue wash basin", "steel wash basin",
	),
	(
		"market weighing scale", "blue foam cooler", "red foam cooler",
		"handcart", "red market awning", "blue market awning",
		"green market awning", "yellow market awning",
	),
	(
		"ice fish basin", "fish display tray", "meat display tray",
		"vegetable crate", "stacked baskets", "loaded handcart",
		"blank market signboard", "empty market counter",
	),
	(
		"red striped market awning", "blue striped market awning",
		"green striped market awning", "yellow striped market awning",
		"wooden produce tray", "plastic wash tub", "meat hook rack",
		"ice cooler box",
	),
)

SOLID_OBJECTS: set[str] = {
	"pale yellow plaster wall",
	"faded blue wall",
	"grey concrete wall",
	"red-brown brick wall",
	"flat rooftop edge left",
	"flat rooftop edge right",
	"tube-house lower facade A",
	"tube-house lower facade B",
	"tube-house upper facade A",
	"tube-house upper facade B",
	"shuttered upper window",
	"narrow balcony",
	"rolling metal shop door",
	"door frame left",
	"door frame right",
	"shop counter",
	"bakery shopfront window",
	"small stainless-steel table",
	"bread display cart",
	"parked motorbike side-facing",
	"parked motorbike front-facing",
	"outdoor air-conditioning unit",
	"utility pole",
	"street lamp",
	"red plastic crate",
	"bottled-drink crate",
	"trash bin",
	"street tree",
	"young street tree",
	"compact shop counter",
	"yellow tube-house facade variation",
	"blue tube-house facade variation",
	"brick tube-house facade variation",
	"partially open rolling door",
	"open glass shop door",
	"projecting window sill",
	"motorbike side variation",
	"motorbike front variation",
}

SOLID_MARKET_OBJECTS: set[str] = {
	"vegetable market stall",
	"fish market stall",
	"meat market stall",
	"market weighing scale",
	"blue foam cooler",
	"red foam cooler",
	"handcart",
	"vegetable crate",
	"stacked baskets",
	"loaded handcart",
	"empty market counter",
	"meat hook rack",
	"ice cooler box",
}


def color(name: str) -> tuple[int, int, int]:
	value = PALETTE[name].lstrip("#")
	return tuple(int(value[index:index + 2], 16) for index in (0, 2, 4))


def fill_rect(
	draw: ImageDraw.ImageDraw,
	box: tuple[int, int, int, int],
	shade: str,
) -> None:
	draw.rectangle(box, fill=color(shade))


def line(
	draw: ImageDraw.ImageDraw,
	points: list[tuple[int, int]],
	shade: str,
	width: int = 1,
) -> None:
	draw.line(points, fill=color(shade), width=width)


def seeded_random(name: str) -> random.Random:
	return random.Random(zlib.crc32(name.encode("utf-8")))


def draw_ground_texture(
	draw: ImageDraw.ImageDraw,
	name: str,
	base: str,
	details: tuple[str, ...],
	count: int,
) -> None:
	fill_rect(draw, (0, 0, 31, 31), base)
	rng = seeded_random(name)
	for _ in range(count):
		x = rng.randint(2, 27)
		y = rng.randint(2, 27)
		shade = details[rng.randrange(len(details))]
		fill_rect(draw, (x, y, x + rng.randint(0, 2),
						 y + rng.randint(0, 1)), shade)


def draw_ground_tile(name: str) -> Image.Image:
	image = Image.new("RGBA", (TILE_SIZE, TILE_SIZE), (0, 0, 0, 0))
	draw = ImageDraw.Draw(image)
	rng = seeded_random(name)

	if "grass" in name:
		draw_ground_texture(draw, name, "grass", ("grass_mid", "grass_moss"), 16)
		dense = any(word in name for word in ("clump", "variation", "leafy"))
		for index in range(5 if dense else 3):
			x, y = rng.randint(4, 27), rng.randint(5, 27)
			line(draw, [(x - 2, y), (x + 2, y)], "grass_moss")
			line(draw, [(x - 1 - index % 2, y - 2), (x, y), (x + 2, y - 1)], "grass_moss")
			line(draw, [(x + index % 2, y - 3), (x, y - 1)], "grass_light" if dense else "grass_mid")
		if "clump" in name:
			for x, y in ((8, 8), (20, 22)):
				draw.point((x, y), fill=color("flower_warm"))
	elif "dirt" in name:
		draw_ground_texture(draw, name, "dirt", ("dirt_dark", "stone", "stone_light"), 19)
	elif "asphalt" in name or ("road" in name and "marking" not in name):
		base = "asphalt"
		if name.startswith("light"):
			base = "asphalt_light"
		elif name.startswith("dark"):
			base = "asphalt_dark"
		draw_ground_texture(draw, name, base, ("asphalt_light", "asphalt_dark"), 15)
		if "variation" in name or "shoulder" in name:
			x, y = rng.randint(6, 13), rng.randint(9, 22)
			line(draw, [(x, y), (x + 5, y + 1), (x + 9, y - 1),
						(x + 14, y)], "asphalt_patch")
	elif "concrete" in name or "sidewalk" in name or "curb" in name:
		draw_ground_texture(draw, name, "concrete", ("concrete_light", "stone"), 13)
		if "sidewalk" in name or "square concrete" in name or "curb" in name:
			# Matched edges allow the staggered grout to continue across tile seams.
			for y in (7, 15, 23, 30):
				line(draw, [(0, y), (31, y)], "paving_seam")
				line(draw, [(2, y - 1), (29, y - 1)], "concrete_light")
			for top, bottom, columns in ((1, 7, (7, 19, 27)), (8, 15, (3, 15, 23)),
										 (16, 23, (7, 19, 27)), (24, 30, (3, 15, 23))):
				for x in columns:
					line(draw, [(x, top), (x, bottom)], "paving_seam")
	elif "shop" in name or "tile" in name:
		fill_rect(draw, (0, 0, 31, 31), "cream")
		for y in (7, 15, 23):
			line(draw, [(0, y), (31, y)], "stone_light")
		for x in (7, 15, 23):
			line(draw, [(x, 0), (x, 31)], "stone_light")
		for cell_x, cell_y in ((4, 4), (20, 12), (12, 20), (28, 28)):
			fill_rect(draw, (cell_x, cell_y, cell_x + 1, cell_y + 1), "plaster")
		rng = seeded_random(name)
		for _ in range(4):
			x = rng.randint(2, 27)
			y = rng.randint(2, 27)
			fill_rect(draw, (x, y, x + 1, y + 1), "stone")
	elif "gutter" in name:
		fill_rect(draw, (0, 0, 31, 31), "concrete_dark")
		if name == "drainage gutter":
			for y in (4, 12, 20, 28):
				line(draw, [(0, y), (31, y)], "shadow")
			line(draw, [(0, 2), (31, 2)], "concrete_light")
		elif name == "gutter segment A":
			for x in (5, 11, 17, 23, 29):
				line(draw, [(x, 5), (x, 26)], "shadow", 2)
		else:
			for y in (7, 13, 19, 25):
				line(draw, [(3, y), (28, y)], "shadow", 2)
			line(draw, [(3, 3), (28, 3)], "concrete_light")
	elif "manhole" in name:
		draw_ground_texture(draw, name, "asphalt", ("asphalt_dark",), 11)
		draw.ellipse((4, 8, 27, 24), fill=color("outline"))
		draw.ellipse((6, 8, 25, 22), fill=color("concrete_dark"), outline=color("silver"))
		draw.ellipse((8, 10, 23, 21), outline=color("shadow"))
		for y in (13, 16, 19):
			for x in (11, 15, 19):
				line(draw, [(x, y), (x + 1, y)], "outline")
	elif "crossing" in name or "marking" in name:
		draw_ground_texture(draw, name, "asphalt", ("asphalt_dark",), 4)
		if "yellow" in name:
			left, right = (4, 27) if "short" in name else (0, 31)
			fill_rect(draw, (left, 14, right, 17), "yellow_paint")
		elif "vertical" in name:
			fill_rect(draw, (13, 0, 18, 31), "white_paint")
		elif "white" in name or "crossing" in name:
			left, right = (4, 27) if "short" in name else (0, 31)
			fill_rect(draw, (left, 13, right, 18), "white_paint")
		for x, y in ((11, 14), (21, 17), (25, 14)):
			if image.getpixel((x, y))[:3] in (color("white_paint"), color("yellow_paint")):
				draw.point((x, y), fill=color("asphalt_light"))
	elif "edge top" in name or "border" in name:
		draw_ground_texture(draw, name, "asphalt", ("asphalt_dark",), 4)
		line(draw, [(0, 0), (31, 0)], "asphalt_light", 2)
		line(draw, [(0, 3), (31, 3)], "concrete_dark")
	elif "edge bottom" in name or "edge left" in name or "edge right" in name:
		draw_ground_texture(draw, name, "asphalt", ("asphalt_dark",), 4)
		if "bottom" in name:
			line(draw, [(0, 28), (31, 28)], "asphalt_light", 2)
			line(draw, [(0, 31), (31, 31)], "concrete_dark")
		elif "left" in name:
			line(draw, [(0, 0), (0, 31)], "asphalt_light", 2)
			line(draw, [(3, 0), (3, 31)], "concrete_dark")
		else:
			line(draw, [(28, 0), (28, 31)], "asphalt_light", 2)
			line(draw, [(31, 0), (31, 31)], "concrete_dark")
	else:
		draw_ground_texture(draw, name, "concrete", ("concrete_light", "stone"), 8)

	if "curb" in name or "sidewalk corner" in name:
		line(draw, [(0, 25), (31, 25)], "stone")
		line(draw, [(0, 27), (31, 27)], "concrete_light")
	if "cracked" in name:
		line(draw, [(10, 4), (13, 9), (11, 14), (16, 19)], "concrete_dark")
	if "wheel" in name:
		line(draw, [(7, 1), (10, 30)], "dirt_dark", 2)
		line(draw, [(20, 1), (23, 30)], "dirt_dark", 2)
	return image


def draw_wall_pattern(draw: ImageDraw.ImageDraw, base: str) -> None:
	fill_rect(draw, (0, 0, 31, 31), base)
	for y in range(0, 32, 8):
		line(draw, [(0, y), (31, y)], "shadow")
	for x in range(0, 32, 8):
		line(draw, [(x, 0), (x, 31)], "shadow")


def draw_facade(draw: ImageDraw.ImageDraw, name: str) -> None:
	base = "plaster"
	if "blue" in name:
		base = "blue_wall"
	elif "brick" in name:
		base = "brick"
	elif "upper" in name or "vent" in name:
		base = "blue_wall"
	fill_rect(draw, (0, 0, 31, 31), base)
	fill_rect(draw, (2, 2, 29, 29), "plaster_light" if base == "plaster" else "blue_light")

	if "lower" in name:
		if name.endswith("A"):
			fill_rect(draw, (4, 10, 27, 31), "shadow")
			fill_rect(draw, (6, 12, 25, 31), "wood")
			fill_rect(draw, (9, 14, 22, 28), "teal")
			line(draw, [(15, 14), (15, 28)], "cream")
		else:
			fill_rect(draw, (4, 8, 27, 20), "outline")
			fill_rect(draw, (6, 10, 25, 18), "teal")
			line(draw, [(6, 19), (25, 19)], "cream", 2)
			fill_rect(draw, (4, 22, 27, 31), "wood")
	elif name == "shuttered upper window":
		fill_rect(draw, (5, 5, 26, 23), "outline")
		fill_rect(draw, (7, 7, 24, 20), "roof")
		for y in (9, 12, 15, 18):
			line(draw, [(8, y), (23, y)], "silver")
	elif "upper" in name:
		if name.endswith("A"):
			fill_rect(draw, (6, 5, 25, 21), "outline")
			fill_rect(draw, (8, 7, 23, 18), "teal")
			line(draw, [(7, 20), (24, 20)], "cream", 2)
			line(draw, [(15, 7), (15, 18)], "cream")
		else:
			fill_rect(draw, (5, 4, 26, 22), "outline")
			fill_rect(draw, (7, 6, 14, 17), "teal")
			fill_rect(draw, (17, 6, 24, 17), "teal")
			line(draw, [(7, 19), (24, 19)], "cream", 2)
	elif name == "window with shade":
		fill_rect(draw, (6, 10, 25, 26), "outline")
		fill_rect(draw, (8, 12, 23, 22), "teal")
		line(draw, [(15, 12), (15, 22)], "cream")
		fill_rect(draw, (4, 6, 27, 10), "red")
		line(draw, [(5, 11), (26, 11)], "cream", 2)
	elif name == "bakery shopfront window":
		fill_rect(draw, (3, 6, 28, 27), "outline")
		fill_rect(draw, (5, 8, 26, 23), "teal")
		fill_rect(draw, (7, 10, 24, 16), "blue_light")
		fill_rect(draw, (8, 18, 23, 21), "wood")
		for x in (10, 15, 20):
			draw.ellipse((x - 1, 17, x + 1, 19), fill=color("cream"))
		line(draw, [(4, 25), (27, 25)], "cream", 2)
	elif name == "facade vent block":
		fill_rect(draw, (5, 7, 26, 24), "outline")
		fill_rect(draw, (7, 9, 24, 22), "concrete_light")
		for y in (11, 14, 17, 20):
			line(draw, [(8, y), (23, y)], "concrete_dark")
	elif "balcony" in name:
		fill_rect(draw, (4, 8, 27, 18), "blue_wall")
		fill_rect(draw, (6, 10, 25, 16), "teal")
		line(draw, [(4, 19), (27, 19)], "outline", 2)
		line(draw, [(4, 22), (27, 22)], "silver", 2)
		for x in (7, 12, 17, 22, 26):
			line(draw, [(x, 19), (x, 27)], "silver")
	elif name == "projecting window sill":
		fill_rect(draw, (3, 7, 28, 21), "blue_wall")
		fill_rect(draw, (5, 9, 26, 18), "teal")
		line(draw, [(4, 19), (27, 19)], "cream", 2)
		fill_rect(draw, (2, 21, 29, 25), "concrete_light")
	elif name == "narrow balcony":
		fill_rect(draw, (6, 4, 25, 20), "outline")
		fill_rect(draw, (8, 6, 23, 15), "teal")
		line(draw, [(5, 19), (26, 19)], "silver", 2)
		for x in (7, 13, 19, 25):
			line(draw, [(x, 19), (x, 27)], "silver")
		fill_rect(draw, (3, 27, 28, 30), "concrete_dark")
	else:
		for y in (5, 10, 15, 20, 25, 29):
			line(draw, [(2, y), (29, y)], "brick_dark" if base == "brick" else "shadow")
		line(draw, [(9, 3), (9, 8)], "brick_dark")
		line(draw, [(22, 13), (22, 18)], "brick_dark")


def draw_roof(
	draw: ImageDraw.ImageDraw,
	blue: bool = False,
	edge: bool = False,
) -> None:
	base = "blue_wall" if blue else "roof"
	ridge = "teal_light" if blue else "roof_light"
	fill_rect(draw, (0, 0, 31, 31), "shadow")
	for y in range(2, 32, 5):
		line(draw, [(0, y), (31, y)], base, 3)
		line(draw, [(0, y), (31, y)], ridge)
	for x in (4, 12, 20, 28):
		line(draw, [(x, 0), (x, 31)], "outline")
	if edge:
		fill_rect(draw, (0, 25, 31, 31), "concrete_dark")
		line(draw, [(0, 24), (31, 24)], "silver", 2)


def draw_flat_rooftop_edge(draw: ImageDraw.ImageDraw, right: bool) -> None:
	fill_rect(draw, (0, 7, 31, 16), "concrete_dark")
	fill_rect(draw, (0, 5, 31, 10), "concrete_light")
	line(draw, [(0, 4), (31, 4)], "highlight")
	if right:
		fill_rect(draw, (25, 4, 31, 18), "shadow")
		fill_rect(draw, (25, 4, 29, 11), "concrete_light")
	else:
		fill_rect(draw, (0, 4, 6, 18), "shadow")
		fill_rect(draw, (2, 4, 6, 11), "concrete_light")
	fill_rect(draw, (0, 17, 31, 31), "plaster")


def draw_door_or_window(draw: ImageDraw.ImageDraw, name: str) -> None:
	if "rolling" in name:
		fill_rect(draw, (2, 0, 29, 31), "outline")
		fill_rect(draw, (5, 2, 26, 31), "roof")
		for y in range(5, 30, 4):
			line(draw, [(6, y), (25, y)], "silver")
		if "partially" in name:
			fill_rect(draw, (6, 22, 25, 30), "asphalt_dark")
	elif name in ("door frame left", "door frame right"):
		x = 4 if name.endswith("left") else 23
		fill_rect(draw, (x, 0, x + 5, 31), "outline")
		fill_rect(draw, (x + 2, 0, x + 3, 31), "wood")
	elif name in ("glass shop door", "open glass shop door"):
		fill_rect(draw, (5, 0, 26, 31), "outline")
		fill_rect(draw, (8, 2, 23, 30), "teal")
		fill_rect(draw, (9, 3, 20, 15), "blue_light")
		line(draw, [(15, 3), (15, 29)], "cream")
		fill_rect(draw, (20, 17, 21, 18), "yellow_paint")
		if name == "open glass shop door":
			fill_rect(draw, (17, 3, 23, 29), "shadow")
			fill_rect(draw, (19, 5, 22, 27), "teal")
			line(draw, [(18, 5), (18, 27)], "cream")


def draw_awning(draw: ImageDraw.ImageDraw, striped: bool) -> None:
	fill_rect(draw, (1, 7, 30, 13), "red")
	fill_rect(draw, (2, 14, 29, 17), "red_dark")
	if striped:
		for x in (4, 10, 16, 22, 28):
			fill_rect(draw, (x, 7, x + 2, 14), "cream")
	for x in (3, 10, 17, 24):
		fill_rect(draw, (x, 17, x + 3, 20), "red_dark")
	line(draw, [(2, 6), (29, 6)], "outline", 2)


def draw_chair(
	draw: ImageDraw.ImageDraw,
	red: bool = False,
	variation: bool = False,
) -> None:
	main = "red" if red else "teal"
	light = "red_dark" if red else "teal_light"
	fill_rect(draw, (6, 8, 25, 18), "outline")
	fill_rect(draw, (8, 9, 23, 16), "teal_light" if variation and not red else main)
	line(draw, [(10, 10), (21, 10)], light)
	fill_rect(draw, (7, 18, 24, 21), main)
	if variation:
		line(draw, [(8, 21), (9, 29)], "outline", 2)
		line(draw, [(23, 21), (22, 29)], "outline", 2)
		fill_rect(draw, (13, 12, 15, 14), "yellow_paint")
	else:
		line(draw, [(9, 21), (7, 29)], "outline", 2)
		line(draw, [(22, 21), (24, 29)], "outline", 2)
	line(draw, [(10, 23), (22, 23)], light)
	line(draw, [(9, 19), (22, 19)], "silver")
	draw.point((9, 12), fill=color("cream"))


def draw_stool(draw: ImageDraw.ImageDraw, variation: bool = False) -> None:
	fill_rect(draw, (7, 15, 24, 20), "outline")
	fill_rect(draw, (9, 16, 22, 18), "red_dark" if variation else "red")
	line(draw, [(9, 16), (21, 16)], "plaster_light")
	if variation:
		line(draw, [(10, 20), (11, 29)], "outline", 2)
		line(draw, [(21, 20), (20, 29)], "outline", 2)
		line(draw, [(10, 17), (21, 17)], "yellow_paint")
	else:
		line(draw, [(10, 20), (8, 29)], "outline", 2)
		line(draw, [(21, 20), (23, 29)], "outline", 2)


def draw_table(draw: ImageDraw.ImageDraw, variation: bool = False) -> None:
	fill_rect(draw, (4, 10, 27, 15), "outline")
	fill_rect(draw, (6, 11, 25, 13), "silver")
	line(draw, [(8, 15), (7, 28)], "outline", 2)
	line(draw, [(23, 15), (24, 28)], "outline", 2)
	line(draw, [(9, 18), (22, 18)], "concrete_light")
	if variation:
		line(draw, [(8, 12), (23, 12)], "teal")
		fill_rect(draw, (13, 8, 18, 10), "cream")


def draw_motorbike(
	draw: ImageDraw.ImageDraw,
	front: bool = False,
	variation: bool = False,
) -> None:
	if front:
		draw.ellipse((8, 22, 23, 31), fill=color("outline"))
		draw.ellipse((11, 24, 20, 29), fill=color("silver"))
		fill_rect(draw, (9, 8, 22, 22), "outline")
		fill_rect(draw, (11, 10, 20, 20), "red" if variation else "teal")
		fill_rect(draw, (10, 6, 21, 10), "silver")
		fill_rect(draw, (12, 4, 19, 7), "yellow_paint")
		line(draw, [(8, 18), (5, 24)], "outline", 2)
		line(draw, [(23, 18), (26, 24)], "outline", 2)
		if variation:
			line(draw, [(12, 13), (19, 13)], "cream", 2)
	else:
		draw.ellipse((2, 27, 30, 30), fill=color("shadow"))
		for x in (7, 25):
			draw.ellipse((x - 5, 20, x + 5, 29), fill=color("outline"))
			draw.ellipse((x - 3, 22, x + 3, 27), fill=color("silver"))
			line(draw, [(x - 1, 22), (x + 1, 26)], "shadow")
		body = "red" if variation else "teal"
		trim = "plaster" if variation else "teal_light"
		draw.polygon([(2, 17), (15, 17), (19, 22), (22, 13), (26, 14), (30, 20),
					  (26, 22), (9, 24), (3, 22)], fill=color(body), outline=color("outline"))
		fill_rect(draw, (6, 14, 16, 16), "outline")
		line(draw, [(5, 18), (13, 18), (18, 22)], trim)
		line(draw, [(22, 16), (25, 24)], "silver", 2)
		line(draw, [(22, 14), (21, 9), (25, 6)], "outline")
		line(draw, [(25, 6), (28, 6)], "silver")
		line(draw, [(27, 16), (28, 17)], "highlight")
		draw.point((3, 19), fill=color("red"))


def leaf_crown(draw: ImageDraw.ImageDraw, groups: tuple, seed: str) -> None:
	rng = seeded_random(seed)
	for x, y, rx, ry, base in groups:
		points = [
			(x - rx, y + ry // 4), (x - rx + 1, y - ry // 2),
			(x - rx // 2, y - ry + 1), (x - rx // 4, y - ry),
			(x + rx // 5, y - ry + 1), (x + rx // 2, y - ry + 2),
			(x + rx - 1, y - ry // 3), (x + rx, y + ry // 4),
			(x + rx // 2, y + ry - 1), (x + rx // 5, y + ry),
			(x - rx // 3, y + ry - 1), (x - rx + 2, y + ry // 2),
		]
		draw.polygon(points, fill=color(base), outline=color("leaf"))
		for _ in range(max(4, rx)):
			dx = rng.randrange(-rx + 1, rx)
			dy = rng.randrange(-ry + 1, ry)
			if (dx / rx) ** 2 + (dy / ry) ** 2 < 0.67:
				shade = "grass_light" if dx + dy < -rx // 2 else "grass_mid" if dy < 0 else "grass_dark"
				line(draw, [(x + dx, y + dy), (x + dx + 1, y + dy)], shade)


def draw_tree(
	draw: ImageDraw.ImageDraw,
	young: bool = False,
	canopy_only: bool = False,
) -> None:
	if not canopy_only:
		draw.ellipse((5, 26, 27, 30), fill=color("grass_dark"))
		draw.polygon([(12, 30), (14, 25), (14, 17), (17, 14), (18, 27), (20, 30)],
					 fill=color("wood"), outline=color("outline"))
		line(draw, [(16, 20), (16, 27), (15, 29)], "stone_light")
	if young:
		groups = ((11, 13, 6, 5, "green"), (22, 12, 5, 5, "green"),
				  (16, 8, 7, 6, "grass_moss"), (17, 15, 5, 4, "grass_light"))
	else:
		shift = -2 if canopy_only else 0
		groups = ((8, 13, 6, 6, "green"), (23, 12, 7, 6, "green"),
				  (15, 9 + shift, 8, 7, "grass_moss"), (16, 17 + shift, 7, 5, "grass_mid"),
				  (11, 8, 4, 4, "grass_light"))
	leaf_crown(draw, groups, "young_tree" if young else "street_tree")


def draw_potted_plant(draw: ImageDraw.ImageDraw, variation: bool = False) -> None:
	draw.ellipse((6, 26, 25, 30), fill=color("shadow"))
	draw.polygon([(7, 21), (25, 21), (21, 28), (11, 28)],
				 fill=color("pot"), outline=color("outline"))
	line(draw, [(10, 23), (13, 27)], "plaster")
	draw.ellipse((7, 18, 25, 23), fill=color("red_dark"), outline=color("outline"))
	line(draw, [(16, 21), (15, 10), (21, 7)], "wood", 2)
	leaf_crown(draw, ((10, 13, 5, 4, "green"), (22, 14, 5, 4, "grass_moss"),
					  (16, 9, 5, 4, "grass_mid")), "pot")
	if variation:
		for x, y in ((12, 10), (18, 8), (24, 13)):
			draw.ellipse((x - 1, y - 1, x + 1, y + 1), fill=color("yellow_paint"))
			draw.point((x, y), fill=color("highlight"))


def draw_crate(draw: ImageDraw.ImageDraw, bottled: bool = False) -> None:
	fill_rect(draw, (4, 12, 27, 28), "outline")
	fill_rect(draw, (6, 14, 25, 26), "red")
	for x in (9, 15, 21):
		line(draw, [(x, 15), (x, 25)], "red_dark", 2)
	line(draw, [(6, 19), (25, 19)], "yellow_paint")
	if bottled:
		for x in (8, 14, 20):
			fill_rect(draw, (x, 7, x + 3, 16), "teal")
			fill_rect(draw, (x + 1, 5, x + 2, 7), "cream")


def draw_shop_counter(draw: ImageDraw.ImageDraw, compact: bool = False) -> None:
	if compact:
		fill_rect(draw, (5, 15, 26, 26), "outline")
		fill_rect(draw, (7, 17, 24, 23), "wood")
		fill_rect(draw, (4, 13, 27, 16), "silver")
		line(draw, [(9, 26), (8, 30)], "outline", 2)
		line(draw, [(22, 26), (23, 30)], "outline", 2)
	else:
		fill_rect(draw, (2, 13, 29, 25), "outline")
		fill_rect(draw, (4, 15, 27, 23), "wood")
		fill_rect(draw, (3, 10, 28, 14), "silver")
		fill_rect(draw, (8, 4, 23, 10), "teal")
		line(draw, [(9, 7), (22, 7)], "cream")
		fill_rect(draw, (5, 25, 8, 30), "outline")
		fill_rect(draw, (23, 25, 26, 30), "outline")


def draw_bread_cart(draw: ImageDraw.ImageDraw) -> None:
	draw.ellipse((3, 26, 30, 31), fill=color("shadow"))
	fill_rect(draw, (4, 9, 27, 25), "outline")
	fill_rect(draw, (5, 17, 26, 23), "silver")
	fill_rect(draw, (7, 9, 24, 15), "blue_wall")
	line(draw, [(6, 8), (9, 6), (24, 6), (27, 8)], "silver", 2)
	line(draw, [(5, 10), (5, 16), (27, 16), (27, 10)], "silver")
	line(draw, [(15, 8), (15, 15)], "blue_light")
	for x in (9, 16, 22):
		draw.ellipse((x - 2, 12, x + 2, 14), fill=color("produce_yellow"))
		draw.point((x, 12), fill=color("highlight"))
	line(draw, [(7, 19), (24, 19)], "plaster_light")
	line(draw, [(8, 22), (22, 22)], "gray_wall")
	draw.ellipse((5, 24, 11, 30), fill=color("outline"))
	draw.ellipse((21, 24, 27, 30), fill=color("outline"))
	draw.ellipse((7, 26, 9, 28), fill=color("silver"))
	draw.ellipse((23, 26, 25, 28), fill=color("silver"))
	draw.point((8, 27), fill=color("outline"))
	draw.point((24, 27), fill=color("outline"))


def draw_signboard(draw: ImageDraw.ImageDraw, variation: bool = False) -> None:
	line(draw, [(8, 15), (8, 30)], "wood", 2)
	line(draw, [(24, 15), (24, 30)], "wood", 2)
	fill_rect(draw, (3, 5, 28, 18), "outline")
	fill_rect(draw, (5, 7, 26, 16), "plaster_light")
	if variation:
		fill_rect(draw, (7, 9, 24, 14), "blue_wall")
		line(draw, [(9, 10), (22, 10)], "cream")
		line(draw, [(11, 13), (20, 13)], "yellow_paint")
	else:
		line(draw, [(9, 10), (22, 10)], "red")
		line(draw, [(11, 13), (20, 13)], "blue_wall")


def draw_market_stall(draw: ImageDraw.ImageDraw, kind: str) -> None:
	fill_rect(draw, (6, 18, 10, 29), "outline")
	fill_rect(draw, (22, 18, 26, 29), "outline")
	fill_rect(draw, (7, 19, 9, 28), "wood")
	fill_rect(draw, (23, 19, 25, 28), "wood")
	fill_rect(draw, (4, 13, 27, 21), "outline")
	fill_rect(draw, (6, 15, 25, 19), "wood")
	fill_rect(draw, (3, 11, 28, 15), "outline")
	fill_rect(draw, (5, 12, 26, 14), "silver")
	line(draw, [(6, 15), (25, 15)], "highlight")

	if kind == "vegetable":
		for x, y, shade in (
			(7, 7, "produce_yellow"),
			(11, 6, "produce_red"),
			(15, 7, "green"),
			(19, 6, "grass_light"),
			(23, 7, "produce_red"),
		):
			draw.ellipse((x - 2, y - 2, x + 2, y + 2), fill=color(shade))
		for x in (8, 14, 20, 24):
			line(draw, [(x, 8), (x - 1, 11)], "grass_dark")
	elif kind == "fish":
		fill_rect(draw, (6, 7, 25, 12), "ice")
		for x, y in ((9, 9), (15, 8), (21, 10)):
			draw.ellipse((x - 3, y - 1, x + 3, y + 1), fill=color("fish"))
			line(draw, [(x + 2, y), (x + 4, y - 2), (x + 4, y + 2),
						(x + 2, y)], "silver")
			fill_rect(draw, (x - 2, y, x - 1, y), "outline")
	elif kind == "meat":
		fill_rect(draw, (6, 7, 25, 12), "wood")
		for x, y in ((9, 8), (15, 10), (21, 8)):
			draw.ellipse((x - 3, y - 2, x + 3, y + 2), fill=color("meat"))
			fill_rect(draw, (x - 1, y - 1, x + 1, y), "produce_red")
			line(draw, [(x - 2, y + 2), (x + 2, y + 2)], "cream")


def draw_market_basket(
	draw: ImageDraw.ImageDraw,
	contents: bool = False,
	stacked: bool = False,
) -> None:
	if stacked:
		fill_rect(draw, (6, 15, 25, 27), "outline")
		fill_rect(draw, (8, 17, 23, 24), "wood")
		line(draw, [(8, 20), (23, 20)], "wood")
		fill_rect(draw, (8, 7, 23, 18), "outline")
		fill_rect(draw, (10, 9, 21, 15), "wood")
		line(draw, [(10, 12), (21, 12)], "dirt_dark")
	else:
		draw.ellipse((4, 12, 27, 28), fill=color("outline"))
		draw.ellipse((6, 14, 25, 25), fill=color("wood"))
		for y in (17, 20, 23):
			line(draw, [(7, y), (24, y)], "dirt_dark")
		line(draw, [(7, 14), (24, 14)], "highlight", 2)
	if contents:
		for x, y, shade in (
			(10, 12, "grass_light"),
			(15, 10, "produce_red"),
			(20, 12, "produce_yellow"),
		):
			draw.ellipse((x - 2, y - 2, x + 2, y + 2), fill=color(shade))


def draw_market_tray(
	draw: ImageDraw.ImageDraw,
	kind: str,
) -> None:
	draw.ellipse((2, 15, 29, 29), fill=color("outline"))
	draw.ellipse((4, 16, 27, 26), fill=color("wood"))
	line(draw, [(5, 20), (26, 20)], "dirt_dark")
	line(draw, [(7, 24), (24, 24)], "highlight")
	if kind == "produce":
		for x, y, shade in (
			(8, 15, "produce_red"),
			(14, 13, "green"),
			(20, 15, "produce_yellow"),
		):
			draw.ellipse((x - 3, y - 2, x + 3, y + 2), fill=color(shade))
	elif kind == "fish":
		fill_rect(draw, (5, 14, 26, 18), "ice")
		for x in (10, 17, 23):
			draw.ellipse((x - 3, 15, x + 2, 18), fill=color("fish"))
			line(draw, [(x + 1, 16), (x + 3, 14), (x + 3, 18),
						(x + 1, 16)], "silver")
	elif kind == "meat":
		for x in (9, 16, 23):
			draw.ellipse((x - 3, 14, x + 3, 19), fill=color("meat"))
			fill_rect(draw, (x - 1, 15, x + 1, 16), "produce_red")


def draw_market_basin(
	draw: ImageDraw.ImageDraw,
	material: str,
	contents: bool = False,
) -> None:
	fill_rect(draw, (4, 16, 27, 26), "outline")
	fill_rect(draw, (6, 17, 25, 24), "plastic_blue" if material == "plastic" else "silver")
	fill_rect(draw, (3, 14, 28, 18), "outline")
	fill_rect(draw, (5, 15, 26, 16), "teal_light" if material == "plastic" else "highlight")
	if contents:
		fill_rect(draw, (7, 17, 24, 20), "ice")
		for x in (10, 16, 22):
			draw.ellipse((x - 2, 17, x + 2, 20), fill=color("fish"))


def draw_market_scale(draw: ImageDraw.ImageDraw) -> None:
	fill_rect(draw, (7, 22, 24, 27), "outline")
	fill_rect(draw, (9, 24, 22, 25), "silver")
	fill_rect(draw, (14, 10, 18, 23), "outline")
	fill_rect(draw, (15, 11, 17, 21), "silver")
	fill_rect(draw, (5, 7, 26, 14), "outline")
	fill_rect(draw, (7, 9, 24, 12), "plastic_blue")
	line(draw, [(9, 10), (14, 10)], "ice")
	draw.ellipse((17, 9, 22, 13), fill=color("cream"))
	line(draw, [(19, 10), (21, 11)], "produce_red")
	line(draw, [(6, 16), (26, 16)], "silver")
	for x in (8, 24):
		line(draw, [(x, 16), (x - 3, 20)], "outline")
		line(draw, [(x, 16), (x + 3, 20)], "outline")
		line(draw, [(x - 3, 20), (x + 3, 20)], "silver")


def draw_foam_cooler(
	draw: ImageDraw.ImageDraw,
	red: bool = False,
	ice_only: bool = False,
) -> None:
	body = "red" if red else "plastic_blue"
	body_light = "red_dark" if red else "teal"
	fill_rect(draw, (4, 12, 27, 28), "outline")
	fill_rect(draw, (6, 15, 25, 26), body)
	fill_rect(draw, (3, 9, 28, 15), "outline")
	fill_rect(draw, (5, 10, 26, 13), "ice" if ice_only else "cream")
	line(draw, [(7, 16), (24, 16)], body_light, 2)
	line(draw, [(8, 23), (23, 23)], "highlight")
	if ice_only:
		for x, y in ((10, 18), (16, 19), (21, 17)):
			fill_rect(draw, (x, y, x + 2, y + 2), "highlight")


def draw_market_cart(
	draw: ImageDraw.ImageDraw,
	loaded: bool = False,
) -> None:
	line(draw, [(7, 14), (3, 8), (1, 8)], "outline", 2)
	fill_rect(draw, (7, 13, 26, 22), "outline")
	fill_rect(draw, (9, 15, 24, 20), "wood")
	for y in (16, 19):
		line(draw, [(9, y), (24, y)], "dirt_dark")
	for x in (8, 23):
		draw.ellipse((x - 4, 22, x + 4, 30), fill=color("outline"))
		draw.ellipse((x - 2, 24, x + 2, 28), fill=color("silver"))
	if loaded:
		for x, y, shade in (
			(11, 12, "produce_red"),
			(16, 10, "grass_light"),
			(21, 12, "produce_yellow"),
		):
			draw.ellipse((x - 3, y - 3, x + 3, y + 2), fill=color(shade))
			line(draw, [(x, y - 2), (x, y - 5)], "grass_dark")


def draw_market_awning(
	draw: ImageDraw.ImageDraw,
	shade: str,
	striped: bool = False,
) -> None:
	fill_rect(draw, (2, 5, 29, 10), "outline")
	fill_rect(draw, (4, 6, 27, 8), shade)
	fill_rect(draw, (2, 10, 29, 17), "outline")
	fill_rect(draw, (4, 10, 27, 15), shade)
	for x in (5, 11, 17, 23):
		draw.ellipse((x - 2, 14, x + 2, 19), fill=color(shade))
	if striped:
		for x in (7, 15, 23):
			fill_rect(draw, (x, 6, x + 2, 17), "cream")
			draw.ellipse((x - 1, 14, x + 3, 18), fill=color("cream"))
	line(draw, [(3, 5), (28, 5)], "highlight")


def draw_blank_market_signboard(draw: ImageDraw.ImageDraw) -> None:
	line(draw, [(8, 16), (8, 30)], "wood", 2)
	line(draw, [(24, 16), (24, 30)], "wood", 2)
	fill_rect(draw, (2, 4, 29, 18), "outline")
	fill_rect(draw, (4, 6, 27, 16), "plaster_light")
	line(draw, [(5, 7), (26, 7)], "highlight")


def draw_market_hook_rack(draw: ImageDraw.ImageDraw) -> None:
	line(draw, [(4, 7), (27, 7)], "outline", 2)
	line(draw, [(7, 6), (7, 11)], "silver", 2)
	line(draw, [(16, 6), (16, 11)], "silver", 2)
	line(draw, [(25, 6), (25, 11)], "silver", 2)
	for x, y in ((7, 14), (16, 15), (25, 14)):
		line(draw, [(x, 10), (x, 13)], "silver")
		draw.ellipse((x - 3, y - 1, x + 3, y + 5), fill=color("meat"))
		line(draw, [(x - 1, y), (x + 1, y + 2)], "produce_red")


def draw_market_prop(draw: ImageDraw.ImageDraw, name: str) -> None:
	if name == "vegetable market stall":
		draw_market_stall(draw, "vegetable")
	elif name == "fish market stall":
		draw_market_stall(draw, "fish")
	elif name == "meat market stall":
		draw_market_stall(draw, "meat")
	elif name == "vegetable basket":
		draw_market_basket(draw, contents=True)
	elif name == "empty woven basket":
		draw_market_basket(draw)
	elif name in ("woven tray", "wooden produce tray"):
		draw_market_tray(draw, "produce" if "produce" in name else "empty")
	elif name == "fish display tray":
		draw_market_tray(draw, "fish")
	elif name == "meat display tray":
		draw_market_tray(draw, "meat")
	elif name == "blue wash basin":
		draw_market_basin(draw, "plastic")
	elif name == "steel wash basin":
		draw_market_basin(draw, "steel")
	elif name == "plastic wash tub":
		fill_rect(draw, (2, 15, 29, 27), "outline")
		fill_rect(draw, (5, 18, 26, 24), "plastic_blue")
		fill_rect(draw, (1, 12, 30, 17), "outline")
		fill_rect(draw, (4, 13, 27, 15), "teal_light")
		line(draw, [(7, 20), (24, 20)], "blue_light")
	elif name == "ice fish basin":
		draw_market_basin(draw, "steel", contents=True)
	elif name == "market weighing scale":
		draw_market_scale(draw)
	elif name == "blue foam cooler":
		draw_foam_cooler(draw)
	elif name == "red foam cooler":
		draw_foam_cooler(draw, red=True)
	elif name == "ice cooler box":
		draw_foam_cooler(draw, ice_only=True)
	elif name == "handcart":
		draw_market_cart(draw)
	elif name == "loaded handcart":
		draw_market_cart(draw, loaded=True)
	elif name == "stacked baskets":
		draw_market_basket(draw, stacked=True)
	elif name == "vegetable crate":
		fill_rect(draw, (4, 13, 27, 28), "outline")
		fill_rect(draw, (6, 15, 25, 26), "wood")
		for x in (10, 16, 22):
			line(draw, [(x, 16), (x, 25)], "dirt_dark", 2)
		for x, shade in ((9, "green"), (15, "produce_red"), (21, "produce_yellow")):
			draw.ellipse((x - 3, 8, x + 3, 16), fill=color(shade))
	elif name == "red market awning":
		draw_market_awning(draw, "red")
	elif name == "blue market awning":
		draw_market_awning(draw, "blue_wall")
	elif name == "green market awning":
		draw_market_awning(draw, "green")
	elif name == "yellow market awning":
		draw_market_awning(draw, "yellow_paint")
	elif name == "red striped market awning":
		draw_market_awning(draw, "red", striped=True)
	elif name == "blue striped market awning":
		draw_market_awning(draw, "blue_wall", striped=True)
	elif name == "green striped market awning":
		draw_market_awning(draw, "green", striped=True)
	elif name == "yellow striped market awning":
		draw_market_awning(draw, "yellow_paint", striped=True)
	elif name == "blank market signboard":
		draw_blank_market_signboard(draw)
	elif name == "empty market counter":
		draw_market_stall(draw, "empty")
	elif name == "meat hook rack":
		draw_market_hook_rack(draw)
	else:
		raise ValueError(f"Unknown market tile name: {name}")


def draw_prop(draw: ImageDraw.ImageDraw, name: str) -> None:
	if name in ("blue plastic chair", "blue chair variation"):
		draw_chair(draw, variation=name == "blue chair variation")
	elif name in ("red plastic stool", "red stool variation"):
		draw_stool(draw, variation=name == "red stool variation")
	elif name in ("small stainless-steel table", "steel table variation"):
		draw_table(draw, variation=name == "steel table variation")
	elif name == "tea thermos":
		fill_rect(draw, (10, 8, 21, 27), "outline")
		fill_rect(draw, (12, 10, 19, 25), "silver")
		fill_rect(draw, (13, 5, 18, 9), "red")
		fill_rect(draw, (14, 3, 17, 5), "outline")
		line(draw, [(13, 13), (18, 13)], "cream")
	elif name in ("parked motorbike side-facing", "motorbike side variation"):
		draw_motorbike(draw, variation=name == "motorbike side variation")
	elif name in ("parked motorbike front-facing", "motorbike front variation"):
		draw_motorbike(
			draw,
			front=True,
			variation=name == "motorbike front variation",
		)
	elif name == "street tree":
		draw_tree(draw)
	elif name == "young street tree":
		draw_tree(draw, young=True)
	elif name == "street tree canopy variation":
		draw_tree(draw, canopy_only=True)
	elif name == "tree shadow or base":
		draw.ellipse((3, 19, 28, 28), fill=color("grass_dark"))
		draw.ellipse((7, 21, 24, 26), fill=color("shadow"))
	elif name in ("small potted plant", "potted plant variation"):
		draw_potted_plant(draw, variation=name == "potted plant variation")
	elif name == "banana plant":
		fill_rect(draw, (14, 18, 17, 30), "wood")
		for box in ((3, 9, 14, 14), (7, 4, 20, 10), (17, 8, 29, 14), (10, 2, 23, 8)):
			draw.ellipse(box, fill=color("green"), outline=color("outline"))
		line(draw, [(5, 11), (26, 11)], "grass_light", 2)
	elif name == "small flower planter":
		draw_potted_plant(draw, variation=True)
		for x, y in ((10, 8), (19, 7), (23, 13)):
			draw.ellipse((x - 2, y - 2, x + 2, y + 2), fill=color("yellow_paint"))
	elif name == "shrub":
		for box in ((3, 14, 14, 26), (10, 8, 22, 25), (17, 13, 29, 26)):
			draw.ellipse(box, fill=color("green"), outline=color("outline"))
		for x, y in ((7, 17), (14, 12), (21, 17), (14, 21)):
			fill_rect(draw, (x, y, x + 2, y + 2), "grass_light")
	elif name == "striped street-food awning":
		draw_awning(draw, True)
	elif name == "plain street-food awning":
		draw_awning(draw, False)
	elif name in (
		"rolling metal shop door",
		"partially open rolling door",
		"glass shop door",
		"open glass shop door",
		"door frame left",
		"door frame right",
	):
		draw_door_or_window(draw, name)
	elif name in ("corrugated metal roof", "blue corrugated metal roof"):
		draw_roof(draw, blue=name == "blue corrugated metal roof")
	elif name in ("corrugated roof edge", "blue roof edge"):
		draw_roof(draw, blue=name == "blue roof edge", edge=True)
	elif name in ("utility pole",):
		draw.ellipse((10, 26, 22, 30), fill=color("shadow"))
		draw.polygon([(14, 1), (17, 1), (19, 29), (12, 29)],
					 fill=color("concrete_dark"), outline=color("outline"))
		line(draw, [(14, 5), (14, 26)], "silver")
		line(draw, [(7, 6), (24, 6)], "outline", 2)
		for x in (9, 21):
			fill_rect(draw, (x, 3, x + 2, 6), "silver")
		draw.arc((2, 1, 28, 15), start=12, end=171, fill=color("shadow"))
		fill_rect(draw, (16, 16, 21, 22), "outline")
		fill_rect(draw, (17, 17, 20, 20), "gray_wall")
	elif name == "overhead cable junction":
		line(draw, [(1, 8), (31, 8)], "outline", 2)
		line(draw, [(1, 10), (31, 10)], "shadow")
		fill_rect(draw, (12, 5, 20, 14), "outline")
		fill_rect(draw, (14, 7, 18, 12), "silver")
	elif name == "street lamp":
		line(draw, [(22, 5), (22, 30)], "outline", 3)
		line(draw, [(22, 8), (9, 8), (9, 11)], "outline", 2)
		fill_rect(draw, (5, 10, 13, 14), "yellow_paint")
		fill_rect(draw, (6, 11, 12, 12), "highlight")
	elif name == "outdoor air-conditioning unit":
		fill_rect(draw, (4, 7, 27, 25), "outline")
		fill_rect(draw, (6, 9, 25, 19), "silver")
		line(draw, [(8, 22), (23, 22)], "concrete_dark", 2)
		for x in (10, 14, 18, 22):
			line(draw, [(x, 23), (x, 25)], "shadow")
	elif name == "electric meter box":
		fill_rect(draw, (8, 6, 23, 27), "outline")
		fill_rect(draw, (10, 8, 21, 24), "gray_wall")
		fill_rect(draw, (12, 10, 19, 16), "teal")
		draw.ellipse((14, 11, 17, 14), fill=color("cream"))
		line(draw, [(12, 20), (19, 20)], "silver")
	elif name in ("red plastic crate", "bottled-drink crate"):
		draw_crate(draw, bottled=name == "bottled-drink crate")
	elif name == "trash bin":
		fill_rect(draw, (8, 10, 23, 29), "outline")
		fill_rect(draw, (10, 12, 21, 27), "teal")
		fill_rect(draw, (7, 8, 24, 11), "silver")
		line(draw, [(12, 15), (12, 25)], "teal_light")
		line(draw, [(19, 15), (19, 25)], "teal_light")
	elif name in ("neighborhood signboard blank", "blank signboard variation"):
		draw_signboard(draw, variation=name == "blank signboard variation")
	elif name == "shop counter":
		draw_shop_counter(draw)
	elif name == "compact shop counter":
		draw_shop_counter(draw, compact=True)
	elif name == "bread display cart":
		draw_bread_cart(draw)
	else:
		raise ValueError(f"Unknown object tile name: {name}")


def draw_object_tile(name: str) -> Image.Image:
	image = Image.new("RGBA", (TILE_SIZE, TILE_SIZE), (0, 0, 0, 0))
	draw = ImageDraw.Draw(image)
	if name in ("pale yellow plaster wall", "faded blue wall",
				"grey concrete wall", "red-brown brick wall"):
		base = {
			"pale yellow plaster wall": "plaster",
			"faded blue wall": "blue_wall",
			"grey concrete wall": "gray_wall",
			"red-brown brick wall": "brick",
		}[name]
		draw_wall_pattern(draw, base)
	elif name in ("flat rooftop edge left", "flat rooftop edge right"):
		draw_flat_rooftop_edge(draw, "right" in name)
	elif name in ("corrugated metal roof", "blue corrugated metal roof"):
		draw_roof(draw, blue=name == "blue corrugated metal roof")
	elif name in ("corrugated roof edge", "blue roof edge"):
		draw_roof(draw, blue=name == "blue roof edge", edge=True)
	elif name in (
		"tube-house lower facade A",
		"tube-house lower facade B",
		"tube-house upper facade A",
		"tube-house upper facade B",
		"shuttered upper window",
		"window with shade",
		"narrow balcony",
		"facade vent block",
		"bakery shopfront window",
		"yellow tube-house facade variation",
		"blue tube-house facade variation",
		"brick tube-house facade variation",
		"projecting window sill",
	):
		draw_facade(draw, name)
	else:
		draw_prop(draw, name)
	return image


def draw_market_tile(name: str) -> Image.Image:
	image = Image.new("RGBA", (TILE_SIZE, TILE_SIZE), (0, 0, 0, 0))
	draw = ImageDraw.Draw(image)
	draw_market_prop(draw, name)
	return image


def create_atlas(rows: tuple[tuple[str, ...], ...], object_atlas: bool) -> Image.Image:
	atlas = Image.new(
		"RGBA",
		(TILE_SIZE * ATLAS_COLUMNS, TILE_SIZE * ATLAS_ROWS),
		(0, 0, 0, 0),
	)
	for row, names in enumerate(rows):
		for column, name in enumerate(names):
			tile = draw_object_tile(name) if object_atlas else draw_ground_tile(name)
			atlas.alpha_composite(tile, (column * TILE_SIZE, row * TILE_SIZE))
	return atlas


def create_market_atlas() -> Image.Image:
	atlas = Image.new(
		"RGBA",
		(TILE_SIZE * ATLAS_COLUMNS, TILE_SIZE * len(MARKET_ROWS)),
		(0, 0, 0, 0),
	)
	for row, names in enumerate(MARKET_ROWS):
		for column, name in enumerate(names):
			atlas.alpha_composite(
				draw_market_tile(name),
				(column * TILE_SIZE, row * TILE_SIZE),
			)
	return atlas


def validate_atlas(
	image: Image.Image,
	name: str,
	rows: int = ATLAS_ROWS,
) -> None:
	expected_size = (TILE_SIZE * ATLAS_COLUMNS, TILE_SIZE * rows)
	if image.size != expected_size:
		raise ValueError(f"{name}: expected {expected_size}, got {image.size}")
	if image.mode != "RGBA":
		raise ValueError(f"{name}: expected RGBA, got {image.mode}")
	alpha_values = set(image.getchannel("A").get_flattened_data())
	if not alpha_values.issubset({0, 255}):
		raise ValueError(f"{name}: semi-transparent pixels found")
	allowed_colors = {tuple(int(value[i:i + 2], 16) for i in (1, 3, 5))
					  for value in PALETTE.values()}
	used_colors = {
		pixel[:3]
		for pixel in image.get_flattened_data()
		if pixel[3] == 255
	}
	if not used_colors.issubset(allowed_colors):
		raise ValueError(f"{name}: colors found outside the named palette")


def validate_seamless_ground_tiles() -> None:
	for row, names in enumerate(GROUND_ROWS):
		for column, name in enumerate(names):
			tile = draw_ground_tile(name)
			for offset in range(TILE_SIZE):
				if tile.getpixel((0, offset)) != tile.getpixel((31, offset)):
					raise ValueError(
						f"Ground atlas cell ({column}, {row}) {name}: "
						"left/right edges are not seamless"
					)
				if tile.getpixel((offset, 0)) != tile.getpixel((offset, 31)):
					raise ValueError(
						f"Ground atlas cell ({column}, {row}) {name}: "
						"top/bottom edges are not seamless"
					)


def validate_distinct_tiles(
	rows: tuple[tuple[str, ...], ...],
	draw_tile: Callable[[str], Image.Image],
	atlas_name: str,
) -> None:
	seen: dict[str, tuple[int, int, str]] = {}
	for row, names in enumerate(rows):
		for column, name in enumerate(names):
			digest = hashlib.sha256(draw_tile(name).tobytes()).hexdigest()
			if digest in seen:
				other_column, other_row, other_name = seen[digest]
				raise ValueError(
					f"{atlas_name} has duplicate tiles "
					f"({other_column}, {other_row}) {other_name} and "
					f"({column}, {row}) {name}"
				)
			seen[digest] = (column, row, name)


def write_palette_document(path: Path) -> None:
	lines = [
		"# Vietnam Neighborhood Tileset Palette",
		"",
		f"Shared, deterministic {len(PALETTE)}-color palette for the original 32x32 prototype tiles.",
		"Palette colors are opaque; object and market atlases use transparency for empty pixels.",
		"",
		"| Name | Hex | Primary use |",
		"| --- | --- | --- |",
	]
	uses = {
		"outline": "dark blue-green outlines",
		"shadow": "deep structural shade",
		"highlight": "warm highlight",
		"cream": "shop tile and trim",
		"grass": "grass ground",
		"grass_light": "grass detail",
		"grass_dark": "grass shadow",
		"leaf": "ground leaf detail",
		"grass_mid": "grass and foliage midtone",
		"grass_moss": "low-contrast grass and leaf clusters",
		"flower_warm": "small grass flowers and shade-tree flowers",
		"dirt": "compact earth",
		"dirt_dark": "earth shade",
		"stone": "small ground stones",
		"stone_light": "stone highlights",
		"concrete": "pavement",
		"concrete_light": "pavement highlight",
		"concrete_dark": "pavement shadow",
		"paving_seam": "sidewalk and curb joints",
		"asphalt": "road base",
		"asphalt_light": "road texture",
		"asphalt_dark": "road shadow",
		"asphalt_patch": "repaired asphalt",
		"white_paint": "road markings",
		"yellow_paint": "road and shop accents",
		"plaster": "warm house walls",
		"plaster_light": "sunlit plaster",
		"blue_wall": "faded blue facades",
		"blue_light": "blue facade highlight",
		"gray_wall": "concrete walls and fixtures",
		"brick": "red-brown masonry",
		"brick_dark": "brick joints",
		"roof": "corrugated roof",
		"roof_light": "metal roof ribs",
		"teal": "glass, chairs and fixtures",
		"teal_light": "teal highlights",
		"red": "stools, awnings and crates",
		"red_dark": "red object shade",
		"wood": "carts and natural wood",
		"silver": "steel and metal fixtures",
		"green": "tree foliage",
		"pot": "plant pots",
		"produce_red": "market tomatoes and red produce",
		"produce_yellow": "market fruit and yellow produce",
		"fish": "fish skin and market seafood",
		"fish_light": "fish highlights and fresh seafood",
		"meat": "fresh meat displays",
		"plastic_blue": "market tubs and cooler boxes",
		"ice": "ice, fish trays, and cooler interiors",
	}
	for shade, value in PALETTE.items():
		lines.append(f"| `{shade}` | `{value}` | {uses[shade]} |")
	path.write_text("\n".join(lines) + "\n", encoding="utf-8")


def write_atlas_map(path: Path) -> None:
	lines = [
		"# Vietnam Neighborhood Atlas Map",
		"",
		"Tile coordinates are `(column, row)`; each cell is 32x32 pixels.",
		"Ground and Objects are 8 columns by 8 rows; Market is 8 columns by 4 rows.",
		"Cells are listed row-major. The Market atlas uses TileSet source ID 2.",
		"",
		"## Ground atlas",
		"",
	]
	for row, names in enumerate(GROUND_ROWS):
		for column, name in enumerate(names):
			lines.append(f"- Ground atlas cell ({column}, {row}): {name}. No collision.")
	lines.extend(("", "## Objects atlas", ""))
	for row, names in enumerate(OBJECT_ROWS):
		for column, name in enumerate(names):
			collision = "collision: solid prop" if name in SOLID_OBJECTS else "no collision"
			lines.append(f"- Objects atlas cell ({column}, {row}): {name}; {collision}.")
	lines.extend(("", "## Market atlas", ""))
	for row, names in enumerate(MARKET_ROWS):
		for column, name in enumerate(names):
			collision = (
				"collision: solid prop"
				if name in SOLID_MARKET_OBJECTS
				else "no collision"
			)
			lines.append(
				f"- Market atlas cell ({column}, {row}): {name}; {collision}."
			)
	lines.extend(
		(
			"",
			"## Street details atlas (source 3)",
			"",
			"- Columns 0–8, rows 0–5: six 3x3 buildings in two rows, with solid footprints.",
			"- Cell (0, 6): animated laundry. (0, 7): animated canvas valance.",
			"- Cell (0, 8): animated bougainvillea. (0, 9): animated wall fan.",
			"- Cells (4, 10) through (7, 10): lamp, drink crate, planter, and drain.",
			"- Row 11: three color variants of the 3-tile market canopy.",
			"- The lamp has a compact post footprint. Crates, planters, and drains in this atlas are decorative.",
			"",
			"## Shade trees (source 4)",
			"",
			"- Cells (0, 0) and (0, 1): broad and flowering shade trees with four wind frames each.",
			"- Each 64x64 sprite occupies a single 32x32 map cell. Collision and Y sorting are anchored at the trunk.",
			"",
			"## Block Details (source 5)",
			"",
			*(
				f"- Cell ({index % 8}, {index // 8}): {name}"
				f" ({'solid footprint' if solid else 'decorative'})."
				for index, (name, solid) in enumerate(BLOCK_TILES)
			),
			"",
			"## Connected Streets (source 6)",
			"",
			"- Rows 0 and 1: curb tiles. Atlas index is a bitmask of road neighbors "
			"to the north (1), east (2), south (4), and west (8).",
			*(f"- Cell ({index % 8}, {index // 8}): {name}."
			  for index, name in enumerate(NETWORK_TILES, start=16)),
			"- The navigation_surface custom data marks road, walk, and crossing tiles for the minimap.",
			"",
			"## Town Expansion (source 7)",
			"",
			"- Cell (0, 0) is the four-frame river surface. Cell (4, 0) is the stone riverbank. Both have full-cell collision on Ground.",
			"- Cells (5, 0) through (7, 0): wooden landing, ripe rice, and young rice.",
			"- Columns 0–3, rows 1–3: the school facade and roof.",
			"- Columns 4–7, rows 1–2: the bus shelter. Columns 0–2, row 4: the parked bus.",
			"- Columns 3–5, row 4: park fountain, flower bed, and field hut.",
			"- Columns 0–5, rows 5–8: the painted school court.",
			"- Cell (0, 9): 3x3 banyan with collision at the trunk. Rows 9–10 also contain reed banks, a vertical bridge, wildflowers and grass tufts.",
			"",
			"## Townscape (source 8)",
			"- Row 2, columns 4–5 form the two halves of a dining table. Columns 6–11 form the kitchen counter. Both have collision.",
			"",
			"- Row 0 groups of three: cobble, brick, market paving, and earth.",
			"- Row 1 groups of three: grass, concrete, and wet slate.",
			"- Row 2, columns 0–3: road-to-walk joins facing north, east, south, and west.",
			"- Row 3: three three-part awnings for market stalls. Place on Foreground.",
			"- Rows 4–5: courtyard props, market stock, food stands, and plants with y-sort origin 14.",
			"- Rows 6–8: three 3x3 townhouses. Full-cell walls use the existing building footprints.",
			"- Cell (9, 6): tall utility pole. Cells (10, 6) and (11, 6): hedge and flowering hedge. Only their bases collide.",
			"",
			"### Collision guidance",
			"",
			"Ordinary ground, road paint, gutters, manholes, foliage canopy, low plants, "
			"and tree shadow/base tiles do not receive collision. Solid wall and "
			"facade tiles, door frames, counters, table, cart, motorbikes, AC unit, "
			"utility pole, lamp, crates, bin, and tree trunks use compact collision "
			"shapes near their footprint. For tree tiles, do not make the canopy "
			"solid; use a trunk-sized rectangle. Market stalls, scales, cooler boxes, "
			"vegetable crates, handcarts, and stacked baskets use compact blocking "
			"shapes. Baskets, trays, basins, and awnings remain non-solid. The blank "
			"market signboard contains no lettering; place a Godot Label over it and "
			"use a font with Vietnamese diacritic glyph coverage. Collision "
			"configuration is stored in the shared TileSet, not embedded in PNGs.",
			"",
		)
	)
	path.write_text("\n".join(lines), encoding="utf-8")


def market_collision_polygon(name: str) -> tuple[tuple[int, int], ...]:
	if name in (
		"vegetable market stall",
		"fish market stall",
		"meat market stall",
		"empty market counter",
	):
		return ((-13, -2), (13, -2), (13, 13), (-13, 13))
	if name == "market weighing scale":
		return ((-8, 6), (8, 6), (8, 12), (-8, 12))
	if name in ("blue foam cooler", "red foam cooler", "ice cooler box"):
		return ((-12, -4), (12, -4), (12, 12), (-12, 12))
	if name in ("handcart", "loaded handcart"):
		return ((-14, -3), (14, -3), (14, 14), (-14, 14))
	if name == "vegetable crate":
		return ((-12, -3), (12, -3), (12, 12), (-12, 12))
	if name == "stacked baskets":
		return ((-10, -9), (10, -9), (10, 11), (-10, 11))
	if name == "meat hook rack":
		return ((-12, -9), (12, -9), (12, 4), (-12, 4))
	return ((-16, -16), (16, -16), (16, 16), (-16, 16))


def write_market_preview(atlas: Image.Image, path: Path) -> None:
	scale = 4
	tile_pixels = TILE_SIZE * scale
	padding = 12
	title_height = 30
	cell_width = tile_pixels + 8
	cell_height = tile_pixels + 25
	preview = Image.new(
		"RGBA",
		(
			padding * 2 + ATLAS_COLUMNS * cell_width,
			title_height + padding + len(MARKET_ROWS) * cell_height + padding,
		),
		color("outline") + (255,),
	)
	draw = ImageDraw.Draw(preview)
	font = ImageFont.load_default()
	draw.text(
		(padding, 8),
		"Market atlas preview | source 2 | coordinate labels (column,row)",
		font=font,
		fill=color("highlight") + (255,),
	)

	for row, names in enumerate(MARKET_ROWS):
		for column, _name in enumerate(names):
			x = padding + column * cell_width
			y = title_height + padding + row * cell_height
			for checker_y in range(TILE_SIZE):
				for checker_x in range(TILE_SIZE):
					checker = (
						(130, 142, 133, 255)
						if (checker_x // 8 + checker_y // 8) % 2 == 0
						else (163, 171, 158, 255)
					)
					left = x + checker_x * scale
					top = y + checker_y * scale
					preview.paste(
						checker,
						(left, top, left + scale, top + scale),
					)
			tile = atlas.crop(
				(
					column * TILE_SIZE,
					row * TILE_SIZE,
					(column + 1) * TILE_SIZE,
					(row + 1) * TILE_SIZE,
				)
			).resize(
				(tile_pixels, tile_pixels),
				resample=Image.Resampling.NEAREST,
			)
			preview.alpha_composite(tile, (x, y))
			draw.rectangle(
				(x, y, x + tile_pixels - 1, y + tile_pixels - 1),
				outline=color("highlight") + (255,),
			)
			draw.text(
				(x + 4, y + tile_pixels + 4),
				f"{column},{row}",
				font=font,
				fill=color("highlight") + (255,),
			)

	preview.convert("RGB").save(path, format="PNG", optimize=False)


def collision_polygon(name: str) -> tuple[tuple[int, int], ...]:
	if name in ("street tree", "young street tree"):
		return ((-3, 0), (3, 0), (3, 16), (-3, 16))
	if name == "narrow balcony":
		return ((-13, 3), (13, 3), (13, 12), (-13, 12))
	if name in ("door frame left", "door frame right"):
		center_x = -9 if name.endswith("left") else 9
		return (
			(center_x - 3, -16),
			(center_x + 3, -16),
			(center_x + 3, 16),
			(center_x - 3, 16),
		)
	if name in ("small stainless-steel table", "steel table variation"):
		return ((-12, -5), (12, -5), (12, 12), (-12, 12))
	if name in ("parked motorbike side-facing", "motorbike side variation"):
		return ((-14, 6), (14, 6), (14, 15), (-14, 15))
	if name in ("parked motorbike front-facing", "motorbike front variation"):
		return ((-8, 7), (8, 7), (8, 15), (-8, 15))
	if name == "utility pole":
		return ((-3, -15), (3, -15), (3, 15), (-3, 15))
	if name == "street lamp":
		return ((5, -12), (11, -12), (11, 15), (5, 15))
	if name == "outdoor air-conditioning unit":
		return ((-11, -9), (11, -9), (11, 9), (-11, 9))
	if name in ("red plastic crate", "bottled-drink crate"):
		return ((-11, -4), (11, -4), (11, 14), (-11, 14))
	if name == "trash bin":
		return ((-8, -8), (8, -8), (8, 14), (-8, 14))
	if name in ("bread display cart", "shop counter", "compact shop counter"):
		return ((-13, -5), (13, -5), (13, 14), (-13, 14))
	if name == "projecting window sill":
		return ((-14, 5), (14, 5), (14, 11), (-14, 11))
	return ((-16, -16), (16, -16), (16, 16), (-16, 16))


def points_literal(points: tuple[tuple[int, int], ...]) -> str:
	flat_values = ", ".join(str(value) for point in points for value in point)
	return f"PackedVector2Array({flat_values})"


def write_tree_atlas(path: Path) -> None:
	atlas = Image.new("RGBA", (256, 128))
	for style in range(2):
		for frame, bend in enumerate((0, 1, 2, 1)):
			tree = Image.new("RGBA", (64, 64))
			draw = ImageDraw.Draw(tree)
			draw.ellipse((14, 38, 55, 50), fill=(39, 57, 46, 78))
			draw.polygon([(23, 44), (28, 40), (28, 29), (20, 22),
						  (24, 20), (31, 25), (36, 16), (40, 18), (34, 31),
						  (34, 40), (40, 44)], fill=color("wood"), outline=color("outline"))
			line(draw, [(29, 42), (31, 38), (31, 30)], "stone_light")
			line(draw, [(34, 31), (38, 27), (43, 25)], "dirt_dark", 2)
			if style == 0:
				groups = ((12, 25, 8, 5, "green"), (48, 23, 11, 7, "green"),
						  (32, 26, 15, 7, "green"), (18, 18, 11, 6, "grass_moss"),
						  (43, 17, 12, 7, "grass_moss"), (31, 12, 13, 6, "grass_mid"),
						  (19, 14, 6, 4, "grass_mid"))
			else:
				groups = ((15, 25, 9, 6, "green"), (47, 27, 9, 6, "leaf"),
						  (32, 28, 15, 7, "grass_moss"), (42, 18, 11, 9, "grass_moss"),
						  (26, 17, 10, 9, "grass_mid"), (31, 9, 7, 6, "grass_light"))
			leaf_crown(draw, tuple((x + bend, y, rx, ry, shade)
								   for x, y, rx, ry, shade in groups), f"shade-tree-{style}")
			if style == 1:
				for x, y in ((19, 23), (28, 14), (39, 15), (46, 23), (30, 26)):
					draw.polygon([(x + bend - 2, y), (x + bend, y - 2), (x + bend + 2, y),
								  (x + bend, y + 2)], fill=color("flower_warm"))
					draw.point((x + bend - 1, y - 1), fill=color("plaster_light"))
			atlas.paste(tree, (frame * 64, style * 64))
	atlas.save(path)


def tree_tileset_lines() -> list[str]:
	lines = [
		'[sub_resource type="TileSetAtlasSource" id="TreeAtlas"]',
		'texture = ExtResource("5_trees")',
		"texture_region_size = Vector2i(64, 64)",
	]
	for row in range(2):
		lines += [
			f"0:{row}/animation_columns = 4",
			f"0:{row}/animation_speed = 1.2",
			f"0:{row}/animation_mode = 1",
			f"0:{row}/animation_frame_count = 4",
			*(f"0:{row}/animation_frame_{frame}/duration = 1.0" for frame in range(4)),
			f"0:{row}/0 = 0",
			f"0:{row}/0/y_sort_origin = 11",
			f"0:{row}/0/physics_layer_0/polygon_0/points = "
			"PackedVector2Array(-5, 7, 4, 7, 4, 13, -5, 13)",
		]
	return lines


def write_tileset_resource(path: Path) -> None:
	lines = [
		'[gd_resource type="TileSet" load_steps=19 format=3]',
		"",
		'[ext_resource type="Texture2D" path="res://assets/tilesets/vietnam_neighborhood_ground.png" id="1_ground"]',
		'[ext_resource type="Texture2D" path="res://assets/tilesets/vietnam_neighborhood_objects.png" id="2_objects"]',
		'[ext_resource type="Texture2D" path="res://assets/tilesets/vietnam_neighborhood_market.png" id="3_market"]',
		f'[ext_resource type="Texture2D" path="res://assets/tilesets/{ATLAS_NAME}" id="4_street"]',
		'[ext_resource type="Texture2D" path="res://assets/tilesets/vietnam_shade_trees.png" id="5_trees"]',
		f'[ext_resource type="Texture2D" path="res://assets/tilesets/{BLOCK_ATLAS_NAME}" id="6_blocks"]',
		f'[ext_resource type="Texture2D" path="res://assets/tilesets/{NETWORK_ATLAS_NAME}" id="7_network"]',
		f'[ext_resource type="Texture2D" path="res://assets/tilesets/{EXPANSION_ATLAS_NAME}" id="8_expansion"]',
		f'[ext_resource type="Texture2D" path="res://assets/tilesets/{TOWNSCAPE_ATLAS_NAME}" id="9_townscape"]',
		"",
		'[sub_resource type="TileSetAtlasSource" id="GroundAtlas"]',
		'texture = ExtResource("1_ground")',
		"texture_region_size = Vector2i(32, 32)",
	]
	for row, names in enumerate(GROUND_ROWS):
		for column, name in enumerate(names):
			lines.append(f"{column}:{row}/0 = 0")
			if any(word in name for word in ("sidewalk", "curb", "shop", "walk")):
				lines.append(f'{column}:{row}/0/custom_data_0 = "walk"')
			elif any(word in name for word in ("grass", "leaf")):
				lines.append(f'{column}:{row}/0/custom_data_0 = "green"')

	lines.extend(("", '[sub_resource type="TileSetAtlasSource" id="ObjectsAtlas"]'))
	lines.extend(
		(
			'texture = ExtResource("2_objects")',
			"texture_region_size = Vector2i(32, 32)",
		)
	)
	for row, names in enumerate(OBJECT_ROWS):
		for column, name in enumerate(names):
			lines.append(f"{column}:{row}/0 = 0")
			lines.append(f"{column}:{row}/0/y_sort_origin = 28")
			if name in SOLID_OBJECTS:
				points = points_literal(collision_polygon(name))
				lines.append(
					f"{column}:{row}/0/physics_layer_0/polygon_0/points = {points}"
				)

	lines.extend(("", '[sub_resource type="TileSetAtlasSource" id="MarketAtlas"]'))
	lines.extend(
		(
			'texture = ExtResource("3_market")',
			"texture_region_size = Vector2i(32, 32)",
		)
	)
	for row, names in enumerate(MARKET_ROWS):
		for column, name in enumerate(names):
			lines.append(f"{column}:{row}/0 = 0")
			lines.append(f"{column}:{row}/0/y_sort_origin = 28")
			if name in SOLID_MARKET_OBJECTS:
				points = points_literal(market_collision_polygon(name))
				lines.append(
					f"{column}:{row}/0/physics_layer_0/polygon_0/points = {points}"
				)

	lines.extend(("", *street_tileset_lines()))
	lines.extend(("", *tree_tileset_lines()))
	lines.extend(("", *block_tileset_lines()))
	lines.extend(("", *network_tileset_lines()))
	lines.extend(("", *expansion_tileset_lines()))
	lines.extend(("", *townscape_tileset_lines()))
	lines.extend(
		(
			"",
			"[resource]",
			"tile_size = Vector2i(32, 32)",
			"uv_clipping = true",
			"physics_layer_0/collision_layer = 1",
			"physics_layer_0/collision_mask = 1",
			'custom_data_layer_0/name = "navigation_surface"',
			"custom_data_layer_0/type = 4",
			'sources/0 = SubResource("GroundAtlas")',
			'sources/1 = SubResource("ObjectsAtlas")',
			'sources/2 = SubResource("MarketAtlas")',
			'sources/3 = SubResource("StreetAtlas")',
			'sources/4 = SubResource("TreeAtlas")',
			'sources/5 = SubResource("BlockAtlas")',
			'sources/6 = SubResource("NetworkAtlas")',
			'sources/7 = SubResource("ExpansionAtlas")',
			'sources/8 = SubResource("TownscapeAtlas")',
			"",
		)
	)
	path.write_text("\n".join(lines), encoding="utf-8")


def main() -> None:
	output_dir = ROOT / "assets" / "tilesets"
	output_dir.mkdir(parents=True, exist_ok=True)
	ground_path = output_dir / "vietnam_neighborhood_ground.png"
	objects_path = output_dir / "vietnam_neighborhood_objects.png"
	market_path = output_dir / "vietnam_neighborhood_market.png"
	street_path = output_dir / ATLAS_NAME
	tree_path = output_dir / "vietnam_shade_trees.png"
	block_path = output_dir / BLOCK_ATLAS_NAME
	network_path = output_dir / NETWORK_ATLAS_NAME
	expansion_path = output_dir / EXPANSION_ATLAS_NAME
	townscape_path = output_dir / TOWNSCAPE_ATLAS_NAME
	market_preview_path = output_dir / "vietnam_neighborhood_market_preview.png"
	palette_path = ROOT / "docs" / "graphics" / "vietnam_neighborhood_palette.md"
	map_path = ROOT / "docs" / "graphics" / "vietnam_neighborhood_atlas_map.md"
	tileset_path = output_dir / "vietnam_neighborhood_tileset.tres"

	for atlas_name, atlas_rows in (
		("ground", GROUND_ROWS),
		("objects", OBJECT_ROWS),
		("market", MARKET_ROWS),
	):
		names = [tile_name for row in atlas_rows for tile_name in row]
		expected_tiles = ATLAS_COLUMNS * len(atlas_rows)
		if any(len(row) != ATLAS_COLUMNS for row in atlas_rows):
			raise ValueError(f"{atlas_name} atlas rows must have 8 cells")
		if len(names) != expected_tiles or len(set(names)) != len(names):
			raise ValueError(
				f"{atlas_name} atlas must contain {expected_tiles} unique tile names"
			)
		if atlas_name == "objects" and not SOLID_OBJECTS.issubset(set(names)):
			raise ValueError("Solid tile names do not match the objects atlas")
		if atlas_name == "market" and not SOLID_MARKET_OBJECTS.issubset(set(names)):
			raise ValueError("Solid market tile names do not match the market atlas")
	ground = create_atlas(GROUND_ROWS, object_atlas=False)
	objects = create_atlas(OBJECT_ROWS, object_atlas=True)
	market = create_market_atlas()
	validate_atlas(ground, "ground atlas")
	validate_atlas(objects, "objects atlas")
	validate_atlas(market, "market atlas", rows=len(MARKET_ROWS))
	validate_seamless_ground_tiles()
	validate_distinct_tiles(GROUND_ROWS, draw_ground_tile, "ground atlas")
	validate_distinct_tiles(OBJECT_ROWS, draw_object_tile, "objects atlas")
	validate_distinct_tiles(MARKET_ROWS, draw_market_tile, "market atlas")
	write_tileset_resource(tileset_path)
	ground.save(ground_path, format="PNG", optimize=False)
	objects.save(objects_path, format="PNG", optimize=False)
	market.save(market_path, format="PNG", optimize=False)
	write_street_atlas(street_path)
	write_tree_atlas(tree_path)
	write_block_atlas(block_path)
	write_street_network_atlas(network_path)
	write_expansion_atlas(expansion_path)
	write_townscape_atlas(townscape_path)
	write_market_preview(market, market_preview_path)
	write_palette_document(palette_path)
	write_atlas_map(map_path)

	print("Generated Vietnam neighborhood tileset files:")
	for path in (
		ground_path,
		objects_path,
		market_path,
		street_path,
		tree_path,
		block_path,
		network_path,
		expansion_path,
		townscape_path,
		market_preview_path,
		palette_path,
		map_path,
		tileset_path,
	):
		print(path.relative_to(ROOT))
	print(
		f"Validated ground and objects at 256x256 RGBA and market at "
		f"256x{TILE_SIZE * len(MARKET_ROWS)} RGBA; "
		f"{len(PALETTE)} named opaque colors; no semi-transparent pixels."
	)


if __name__ == "__main__":
	main()
