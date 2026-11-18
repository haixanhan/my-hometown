from __future__ import annotations

import hashlib
import random
import zlib
from collections.abc import Callable
from pathlib import Path

from PIL import Image, ImageDraw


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
	"dirt": "#A77D5A",
	"dirt_dark": "#805D48",
	"stone": "#958E80",
	"stone_light": "#B6AA91",
	"concrete": "#A8A497",
	"concrete_light": "#C5BDAA",
	"concrete_dark": "#777C78",
	"asphalt": "#555F60",
	"asphalt_light": "#687273",
	"asphalt_dark": "#414B4E",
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

	if "grass" in name:
		draw_ground_texture(draw, name, "grass", ("grass_light", "grass_dark", "leaf"), 13)
		for x, y in ((7, 9), (24, 21), (15, 27)):
			fill_rect(draw, (x, y, x, y + 2), "grass_light")
	elif "dirt" in name:
		draw_ground_texture(draw, name, "dirt", ("dirt_dark", "stone", "stone_light"), 14)
	elif "asphalt" in name or "road" in name:
		base = "asphalt"
		if name.startswith("light"):
			base = "asphalt_light"
		elif name.startswith("dark"):
			base = "asphalt_dark"
		draw_ground_texture(draw, name, base, ("asphalt_light", "asphalt_dark"), 9)
	elif "concrete" in name or "sidewalk" in name or "curb" in name:
		draw_ground_texture(draw, name, "concrete", ("concrete_light", "concrete_dark"), 8)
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
		draw_ground_texture(draw, name, "asphalt", ("asphalt_dark",), 5)
		draw.ellipse((6, 6, 25, 25), fill=color("shadow"), outline=color("outline"))
		draw.ellipse((9, 9, 22, 22), outline=color("silver"))
		for y in (12, 16, 20):
			line(draw, [(11, y), (20, y)], "concrete_dark")
	elif "crossing" in name or "marking" in name:
		draw_ground_texture(draw, name, "asphalt", ("asphalt_dark",), 4)
		if "yellow" in name:
			fill_rect(draw, (0, 14, 31, 17), "yellow_paint")
		elif "white" in name or "crossing" in name:
			fill_rect(draw, (0, 13, 31, 18), "white_paint")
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


def draw_stool(draw: ImageDraw.ImageDraw, variation: bool = False) -> None:
	fill_rect(draw, (7, 15, 24, 20), "outline")
	fill_rect(draw, (9, 16, 22, 18), "red_dark" if variation else "red")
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
		draw.ellipse((2, 21, 11, 30), fill=color("outline"))
		draw.ellipse((21, 21, 30, 30), fill=color("outline"))
		draw.ellipse((4, 23, 9, 28), fill=color("silver"))
		draw.ellipse((23, 23, 28, 28), fill=color("silver"))
		line(draw, [(6, 24), (11, 16), (18, 16), (25, 24)], "teal", 3)
		line(draw, [(11, 16), (15, 11), (22, 12)], "teal" if variation else "red", 3)
		fill_rect(draw, (12, 13, 19, 17), "red" if variation else "teal_light")
		line(draw, [(15, 12), (11, 8)], "outline", 2)
		line(draw, [(18, 11), (23, 8)], "outline", 2)
		fill_rect(draw, (21, 15, 26, 17), "yellow_paint")
		if variation:
			fill_rect(draw, (13, 18, 18, 20), "silver")


def draw_tree(
	draw: ImageDraw.ImageDraw,
	young: bool = False,
	canopy_only: bool = False,
) -> None:
	if not canopy_only:
		fill_rect(draw, (13, 17, 18, 31), "wood")
		fill_rect(draw, (14, 18, 17, 29), "dirt_dark")
	if young:
		for box in ((8, 7, 16, 15), (15, 4, 23, 13), (11, 11, 21, 18)):
			draw.ellipse(box, fill=color("green"), outline=color("outline"))
		if not canopy_only:
			fill_rect(draw, (9, 17, 22, 19), "grass_dark")
	else:
		for box in ((4, 8, 16, 19), (11, 3, 24, 18), (17, 8, 29, 20),
					(8, 12, 24, 23)):
			draw.ellipse(box, fill=color("green"), outline=color("outline"))
		for point in ((10, 9), (18, 7), (23, 13), (13, 17)):
			fill_rect(draw, (point[0], point[1], point[0] + 2, point[1] + 2), "grass_light")


def draw_potted_plant(draw: ImageDraw.ImageDraw, variation: bool = False) -> None:
	fill_rect(draw, (7, 22, 24, 28), "pot")
	fill_rect(draw, (9, 20, 22, 23), "red_dark")
	line(draw, [(15, 21), (13, 11)], "green", 2)
	line(draw, [(16, 20), (20, 12)], "green", 2)
	leaf_positions = ((10, 11), (18, 9), (21, 15), (7, 15)) if variation else (
		(10, 11), (18, 9), (21, 15),
	)
	for x, y in leaf_positions:
		fill_rect(draw, (x, y, x + 4, y + 2), "grass_light")
	if variation:
		fill_rect(draw, (16, 13, 18, 15), "yellow_paint")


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
	fill_rect(draw, (3, 12, 28, 25), "outline")
	fill_rect(draw, (5, 14, 26, 22), "wood")
	fill_rect(draw, (7, 8, 24, 14), "silver")
	for x in (9, 15, 21):
		draw.ellipse((x - 2, 8, x + 2, 11), fill=color("cream"))
	draw.ellipse((5, 24, 11, 30), fill=color("outline"))
	draw.ellipse((21, 24, 27, 30), fill=color("outline"))
	draw.ellipse((7, 26, 9, 28), fill=color("silver"))
	draw.ellipse((23, 26, 25, 28), fill=color("silver"))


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
		fill_rect(draw, (13, 1, 18, 31), "outline")
		fill_rect(draw, (14, 1, 16, 30), "concrete_dark")
		for y in (8, 17, 25):
			line(draw, [(8, y), (23, y)], "silver", 2)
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


def validate_atlas(image: Image.Image, name: str) -> None:
	if image.size != (256, 256):
		raise ValueError(f"{name}: expected 256x256, got {image.size}")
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
		"Shared, deterministic 37-color palette for the original 32x32 prototype tiles.",
		"All colors are opaque; transparency is used only for empty object pixels.",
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
		"dirt": "compact earth",
		"dirt_dark": "earth shade",
		"stone": "small ground stones",
		"stone_light": "stone highlights",
		"concrete": "pavement",
		"concrete_light": "pavement highlight",
		"concrete_dark": "pavement shadow",
		"asphalt": "road base",
		"asphalt_light": "road texture",
		"asphalt_dark": "road shadow",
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
	}
	for shade, value in PALETTE.items():
		lines.append(f"| `{shade}` | `{value}` | {uses[shade]} |")
	path.write_text("\n".join(lines) + "\n", encoding="utf-8")


def write_atlas_map(path: Path) -> None:
	lines = [
		"# Vietnam Neighborhood Atlas Map",
		"",
		"Tile coordinates are `(column, row)`; each cell is 32x32 pixels.",
		"Both atlases are 8 columns by 8 rows. Cells are listed row-major.",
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
	lines.extend(
		(
			"",
			"### Collision guidance",
			"",
			"Ground, road paint, gutters, manholes, foliage canopy, low plants, "
			"and tree shadow/base tiles do not receive collision. Solid wall and "
			"facade tiles, door frames, counters, table, cart, motorbikes, AC unit, "
			"utility pole, lamp, crates, bin, and tree trunks use compact collision "
			"shapes near their footprint. For tree tiles, do not make the canopy "
			"solid; use a trunk-sized rectangle. Collision configuration is applied "
			"in a new TileSet through the Godot Editor, not embedded in the PNG.",
			"",
		)
	)
	path.write_text("\n".join(lines), encoding="utf-8")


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


def write_tileset_resource(path: Path) -> None:
	lines = [
		'[gd_resource type="TileSet" load_steps=5 format=3]',
		"",
		'[ext_resource type="Texture2D" path="res://assets/tilesets/vietnam_neighborhood_ground.png" id="1_ground"]',
		'[ext_resource type="Texture2D" path="res://assets/tilesets/vietnam_neighborhood_objects.png" id="2_objects"]',
		"",
		'[sub_resource type="TileSetAtlasSource" id="GroundAtlas"]',
		'texture = ExtResource("1_ground")',
		"texture_region_size = Vector2i(32, 32)",
	]
	for row in range(ATLAS_ROWS):
		for column in range(ATLAS_COLUMNS):
			lines.append(f"{column}:{row}/0 = 0")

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

	lines.extend(
		(
			"",
			"[resource]",
			"tile_size = Vector2i(32, 32)",
			"uv_clipping = true",
			"physics_layer_0/collision_layer = 1",
			"physics_layer_0/collision_mask = 1",
			'sources/0 = SubResource("GroundAtlas")',
			'sources/1 = SubResource("ObjectsAtlas")',
			"",
		)
	)
	path.write_text("\n".join(lines), encoding="utf-8")


def main() -> None:
	output_dir = ROOT / "assets" / "tilesets"
	output_dir.mkdir(parents=True, exist_ok=True)
	ground_path = output_dir / "vietnam_neighborhood_ground.png"
	objects_path = output_dir / "vietnam_neighborhood_objects.png"
	palette_path = output_dir / "vietnam_neighborhood_palette.md"
	map_path = output_dir / "vietnam_neighborhood_atlas_map.md"
	tileset_path = output_dir / "vietnam_neighborhood_tileset.tres"

	for atlas_name, atlas_rows in (
		("ground", GROUND_ROWS),
		("objects", OBJECT_ROWS),
	):
		names = [tile_name for row in atlas_rows for tile_name in row]
		if len(names) != ATLAS_COLUMNS * ATLAS_ROWS or len(set(names)) != len(names):
			raise ValueError(f"{atlas_name} atlas must contain 64 unique tile names")
		if atlas_name == "objects" and not SOLID_OBJECTS.issubset(set(names)):
			raise ValueError("Solid tile names do not match the objects atlas")
	ground = create_atlas(GROUND_ROWS, object_atlas=False)
	objects = create_atlas(OBJECT_ROWS, object_atlas=True)
	validate_atlas(ground, "ground atlas")
	validate_atlas(objects, "objects atlas")
	validate_seamless_ground_tiles()
	validate_distinct_tiles(GROUND_ROWS, draw_ground_tile, "ground atlas")
	validate_distinct_tiles(OBJECT_ROWS, draw_object_tile, "objects atlas")
	write_tileset_resource(tileset_path)
	ground.save(ground_path, format="PNG", optimize=False)
	objects.save(objects_path, format="PNG", optimize=False)
	write_palette_document(palette_path)
	write_atlas_map(map_path)

	print("Generated Vietnam neighborhood tileset files:")
	for path in (ground_path, objects_path, palette_path, map_path, tileset_path):
		print(path.relative_to(ROOT))
	print(
		f"Validated both atlases: 256x256 RGBA; "
		f"{len(PALETTE)} named opaque colors; no semi-transparent pixels."
	)


if __name__ == "__main__":
	main()
