"""Draw lane markings and curb pieces, with matching minimap surface metadata."""

import random

from PIL import Image, ImageColor, ImageDraw

ATLAS_NAME = "vietnam_connected_streets.png"
ASPHALT = "#48545d"
ASPHALT_LIGHT = "#505b62"
ASPHALT_DARK = "#434e55"
STONE = "#bdac92"
STONE_LINE = "#9f907c"
CURB = "#e0ceb0"
CURB_DARK = "#736b60"
PAINT = "#ded6bc"
CENTER_PAINT = "#c2a370"

# Sidewalk mask bits correspond to an adjoining road to the N, E, S, and W.
NORTH, EAST, SOUTH, WEST = (1, 2, 4, 8)
VARIANTS = (
    "Unmarked asphalt", "Asphalt with small patches", "East-west dashed line",
    "North-south dashed line", "Zebra crossing across an east-west road",
    "Zebra crossing across a north-south road", "Manhole asphalt",
    "Plain junction", "Market aisle", "Market aisle with a drain",
    "Paved entry plaza", "Paved alley",
    "Rounded curb at southeast road corner", "Rounded curb at northeast road corner",
    "Dropped curb facing east", "Dropped curb facing west",
    "Walking path meeting asphalt to the south", "Left half of asphalt taper into concrete",
    "Parking stall left rule", "Parking stall right rule", "Parking stall with wheel guide",
    "Eastbound stop line", "Concrete drainage channel", "Edge of a paved apron",
    "Right half of asphalt taper into concrete",
    "Dropped curb facing south", "Dropped curb facing north",
    "Loading bay stop and edge markings",
)


def sidewalk(mask):
    tile = Image.new("RGB", (32, 32), STONE)
    draw = ImageDraw.Draw(tile)
    for y in (7, 15, 23, 31):
        draw.line((0, y, 31, y), fill=STONE_LINE)
        if y < 31:
            draw.line((2, y - 1, 29, y - 1), fill="#cabc9f")
        for x in (7, 17, 25) if (y // 8) % 2 == 0 else (4, 12, 21, 29):
            draw.line((x, y - 6, x, y), fill=STONE_LINE)
        for x in (11, 24) if (y // 8) % 2 == 0 else (7, 16):
            draw.line((x, y - 4, x + 2, y - 4), fill="#b5a389")
    edge = Image.new("RGBA", (32, 32))
    curb = ImageDraw.Draw(edge)
    curb.rectangle((0, 0, 31, 2), fill=CURB_DARK)
    curb.line((0, 2, 31, 2), fill=CURB, width=2)
    for x in (7, 15, 23, 31):
        curb.line((x, 1, x, 3), fill="#a2917d")
    for bit, rotation in ((NORTH, 0), (EAST, 270), (SOUTH, 180), (WEST, 90)):
        if mask & bit:
            segment = edge.rotate(rotation)
            tile.paste(segment, mask=segment.getchannel("A"))
    return tile


def road(index):
    tile = Image.new("RGB", (32, 32), ASPHALT)
    draw = ImageDraw.Draw(tile)
    rng = random.Random(index + 142)
    for _ in range(10):
        x, y = rng.randrange(2, 29), rng.randrange(2, 29)
        draw.line((x, y, x + rng.randrange(2), y),
                  fill=ASPHALT_DARK if rng.randrange(2) else ASPHALT_LIGHT)
    if index == 17:
        draw.line((7, 19, 11, 19, 14, 21, 20, 20, 23, 21), fill="#465159")
        draw.point((18, 22), fill=ASPHALT_LIGHT)
    elif index in (18, 19):
        draw.rectangle((5, 30, 26, 31), fill=CENTER_PAINT)
        draw.point((17, 30), fill=ASPHALT_LIGHT)
        if index == 19:
            tile = tile.transpose(Image.Transpose.ROTATE_90)
    elif index in (20, 21):
        for y in range(2, 32, 8):
            draw.rectangle((3, y, 28, y + 3), fill=PAINT)
            draw.point((5 + y % 6, y + 1), fill=ASPHALT_LIGHT)
        if index == 21:
            tile = tile.transpose(Image.Transpose.ROTATE_90)
    elif index == 22:
        draw.ellipse((7, 10, 24, 22), fill="#323e44")
        draw.ellipse((8, 10, 23, 20), fill="#808884", outline="#a2a29a")
        for y in (13, 16, 18):
            draw.line((12, y, 19, y), fill=ASPHALT_DARK)
    elif index == 23:
        draw.line((7, 24, 23, 24), fill=ASPHALT_LIGHT)
    return tile


def market_paving(index):
    base, joint, highlight = (
        ("#9aab9e", "#828f86", "#b2bdb0") if index < 26
        else ("#b4a689", "#988b76", "#cabea0") if index == 26
        else ("#a7a193", "#8e8879", "#bcb29e")
    )
    tile = Image.new("RGB", (32, 32), base)
    draw = ImageDraw.Draw(tile)
    for y in (7, 15, 23, 31):
        draw.line((0, y, 31, y), fill=joint)
        draw.line((2, y - 1, 29, y - 1), fill=highlight)
        for x in (8, 19, 27) if y % 16 == 7 else (3, 13, 23):
            draw.line((x, y - 6, x, y), fill=joint)
    if index == 25:
        draw.rectangle((7, 11, 25, 19), fill="#65726a", outline="#4e5d55")
        for x in range(10, 24, 3):
            draw.line((x, 13, x, 17), fill="#b3b6a4")
    return tile


def junction_detail(index):
    if index in (28, 29):
        tile = sidewalk(EAST | SOUTH)
        pixels = tile.load()
        edge = ImageColor.getrgb(CURB)
        shadow = ImageColor.getrgb(CURB_DARK)
        asphalt = road(23)
        surface_pixels = asphalt.load()
        for y in range(20, 32):
            for x in range(20, 32):
                distance = (x - 20) ** 2 + (y - 20) ** 2
                if distance >= 144:
                    pixels[x, y] = surface_pixels[x, y]
                elif distance >= 121:
                    pixels[x, y] = shadow
                elif distance >= 90:
                    pixels[x, y] = edge
        return tile if index == 28 else tile.transpose(Image.Transpose.FLIP_TOP_BOTTOM)
    if index in (30, 31, 41, 42):
        tile = sidewalk(EAST)
        draw = ImageDraw.Draw(tile)
        draw.polygon([(20, 3), (31, 7), (31, 25), (20, 29)], fill="#a89b87")
        draw.rectangle((21, 7, 26, 24), fill="#d7ba8a")
        for y in range(8, 24, 4):
            for x in (22, 25):
                draw.point((x, y), fill="#947e63")
        draw.line((30, 7, 30, 25), fill="#b9ac97")
        if index == 30:
            return tile
        rotation = {
            31: Image.Transpose.FLIP_LEFT_RIGHT,
            41: Image.Transpose.ROTATE_270,
            42: Image.Transpose.ROTATE_90,
        }
        return tile.transpose(rotation[index])
    if index == 32:
        tile = road(23)
        paving = market_paving(26)
        draw = ImageDraw.Draw(tile)
        for x in range(32):
            join = 9 + x // 4 % 3
            tile.paste(paving.crop((x, 0, x + 1, join)), (x, 0))
            draw.point((x, join), fill="#877d70")
        return tile
    if index in (33, 40):
        tile = market_paving(26)
        pixels = tile.load()
        asphalt = road(23)
        road_pixels = asphalt.load()
        curb_shadow = ImageColor.getrgb(CURB_DARK)
        apron_joint = ImageColor.getrgb("#877d70")
        for y in range(25):
            outer_edge = max(0, y - 2) ** 2 // 47
            for x in range(outer_edge, 32):
                cutoff = 15 + x // 3 + ((x * 11 + y * 5) % 3)
                if y + 2 < cutoff:
                    pixels[x, y] = curb_shadow if x == outer_edge and y > 3 else road_pixels[x, y]
                elif y < cutoff:
                    pixels[x, y] = apron_joint
        return tile if index == 33 else tile.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    if index == 37:
        tile = road(16)
        draw = ImageDraw.Draw(tile)
        draw.rectangle((23, 3, 25, 28), fill=PAINT)
        draw.point((24, 12), fill=ASPHALT_LIGHT)
        return tile
    if index == 43:
        tile = road(16)
        draw = ImageDraw.Draw(tile)
        draw.line((6, 8, 25, 8), fill="#d7b570", width=2)
        for x in (5, 26):
            for y in (8, 17, 27):
                draw.line((x, y, x, y + 3), fill="#d7b570")
        return tile
    tile = market_paving(27)
    draw = ImageDraw.Draw(tile)
    if index in (34, 35, 36):
        for x in ((3,) if index == 34 else (28,) if index == 35 else (3, 28)):
            draw.rectangle((x, 1, x + 1, 30), fill=PAINT)
        if index == 36:
            draw.line((8, 26, 24, 26), fill="#756e63", width=2)
            draw.line((10, 25, 22, 25), fill="#cec0a2")
    elif index == 38:
        draw.rectangle((0, 23, 31, 27), fill="#6d736f")
        draw.line((0, 23, 31, 23), fill="#b1b2a4")
        for x in range(2, 31, 4):
            draw.line((x, 24, x, 26), fill="#434d4b")
    elif index == 39:
        draw.rectangle((0, 27, 31, 30), fill=CURB_DARK)
        draw.line((0, 27, 31, 27), fill=CURB)
    return tile


def coords(index):
    return index % 8, index // 8


def surface(index):
    if index in (20, 21):
        return "crossing"
    return "road" if 16 <= index < 24 or index in (37, 43) else "walk"


def write_street_network_atlas(path):
    count = 16 + len(VARIANTS)
    atlas = Image.new("RGB", (256, 32 * ((count + 7) // 8)))
    for index in range(count):
        if index < 16:
            tile = sidewalk(index)
        elif index < 24:
            tile = road(index)
        elif index < 28:
            tile = market_paving(index)
        else:
            tile = junction_detail(index)
        x, y = coords(index)
        atlas.paste(tile, (x * 32, y * 32))
    atlas.save(path, format="PNG")


def network_tileset_lines():
    lines = [
        '[sub_resource type="TileSetAtlasSource" id="NetworkAtlas"]',
        'texture = ExtResource("7_network")',
        "texture_region_size = Vector2i(32, 32)",
    ]
    for index in range(16 + len(VARIANTS)):
        x, y = coords(index)
        lines.append(f"{x}:{y}/0 = 0")
        lines.append(f'{x}:{y}/0/custom_data_0 = "{surface(index)}"')
    return lines
