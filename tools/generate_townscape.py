"""Draw the Phase 2 materials and modular townscape in the native pixel grid."""

from pathlib import Path
from random import Random

from PIL import Image, ImageDraw

from generate_street_network import market_paving, road

ATLAS_NAME = "vietnam_townscape.png"
INK = "#414840"
SHADOW = (44, 47, 48, 92)
WOOD = "#a57252"
GOLD = "#e6bf81"
STONE = "#c2b091"
LEAF = "#638459"
FOOTPRINT = "PackedVector2Array(-12, -6, 12, -6, 12, 13, -12, 13)"
WALL = "PackedVector2Array(-16, -16, 16, -16, 16, 16, -16, 16)"

# Each material has a quiet base and two sparse variants with the same tile edges.
MATERIALS = (
    ("cobble", "#b5a68f", "#948778", "#d1c1a2", "walk"),
    ("brick", "#b48570", "#956b5c", "#cea48b", "walk"),
    ("market", "#9fae9e", "#829184", "#bac5aa", "walk"),
    ("earth", "#b79b72", "#a99168", "#c7ae80", "walk"),
    ("grass", "#819063", "#687e58", "#9da575", "green"),
    ("concrete", "#b9b3a2", "#a19d91", "#d0c8b2", "walk"),
    ("slate", "#879c9b", "#6f8587", "#a4b4ac", "walk"),
)
PROPS = (
    "tea", "stools", "seat", "bougainvillea", "bicycles", "water", "mail", "lantern",
    "greens", "fruit", "fish", "scale", "sacks", "jars", "handcart", "crates",
    "cook", "table", "bowls", "banana", "flowers", "reed", "tools", "chalk",
)
SOLID_PROPS = {"tea", "seat", "bicycles", "handcart", "crates", "cook", "table"}
HOMES = (
    ("#dbaf90", "#9e584b", "#658078", "laundry"),
    ("#b5c2a1", "#597577", "#b87056", "tailor"),
    ("#dec38f", "#597770", "#b16850", "grocery"),
)


def material_tile(family, variant):
    name, base, dark, light, _ = MATERIALS[family]
    tile = Image.new("RGBA", (32, 32), base)
    draw = ImageDraw.Draw(tile)
    if name in ("cobble", "brick", "market", "slate"):
        step = 16 if name in ("market", "slate") else 8
        for y in range(step - 1, 32, step):
            draw.line((0, y, 31, y), fill=dark)
            if y < 31:
                draw.line((1, y + 1, 30, y + 1), fill=light)
            for x in range(7 + (y // step % 2) * 4, 32, 12 if step == 8 else 16):
                draw.line((x, y - step + 2, x, y), fill=dark)
        if name == "slate":
            draw.line((3, 9, 13, 9), fill="#9cadaa")
            draw.line((19, 23, 28, 23), fill="#788e8f")
    elif name == "concrete":
        draw.line((31, 0, 31, 31, 0, 31), fill=dark)
        draw.line((1, 1, 29, 1), fill=light)
    rng = Random(31 * family + variant)
    for _ in range(7 if name != "grass" else 12):
        x, y = rng.randrange(4, 27), rng.randrange(4, 29)
        draw.point((x, y), fill=light if _ % 2 else dark)
    if variant == 1:
        if name == "slate":
            draw.ellipse((10, 18, 25, 23), fill="#71888a", outline="#819496")
            draw.line((12, 20, 17, 19, 22, 20), fill="#b0beb4")
        elif name == "grass":
            for x, y in ((10, 14), (16, 22), (21, 12)):
                draw.line((x - 2, y - 1, x, y + 2, x + 1, y - 2), fill=dark)
                draw.point((x + 2, y + 1), fill=light)
        elif name == "earth":
            draw.line((8, 9, 10, 15, 10, 22), fill=dark)
            draw.line((20, 8, 21, 14, 21, 20), fill=dark)
        else:
            draw.line((10, 12, 13, 13, 12, 17, 17, 20), fill=dark)
            draw.point((17, 19), fill=light)
    elif variant == 2:
        for x, y in ((14, 15), (17, 17), (22, 20)):
            draw.line((x, y, x + 2, y + 1), fill=("#947a54" if name == "grass" else "#8f885f"))
            draw.point((x + 1, y), fill="#ae9b64")
    return tile


def road_join(edge):
    tile = road(16).convert("RGBA")
    paving = market_paving(26).convert("RGBA")
    draw = ImageDraw.Draw(tile)
    for x in range(32):
        lip = 12 + (x // 5 + x // 11) % 4
        tile.paste(paving.crop((x, 0, x + 1, lip)), (x, 0))
        draw.point((x, lip), fill="#a69882")
    for x in range(4, 29, 7):
        draw.rectangle((x, 4, x + 3, 6), fill="#d2bd8c")
    return tile.rotate(-90 * edge)


def canopy(color, trim):
    image = Image.new("RGBA", (96, 32))
    draw = ImageDraw.Draw(image)
    draw.rectangle((4, 24, 93, 29), fill=SHADOW)
    draw.polygon([(2, 21), (13, 7), (82, 7), (93, 21), (91, 26), (4, 26)], fill=INK)
    for i in range(9):
        x = 13 + 8 * i
        outer = 3 + i * 10
        tone = color if i % 2 == 0 else trim
        draw.polygon([(x, 8), (min(x + 7, 82), 8), (outer + 9, 21),
                      (outer + 8, 25), (outer, 25), (outer, 20)], fill=tone)
    draw.line((13, 8, 81, 8), fill="#efd7a6")
    draw.line((10, 27, 86, 27), fill="#594d43")
    return image


def house(wall, roof, trim, detail):
    image = Image.new("RGBA", (96, 96))
    draw = ImageDraw.Draw(image)
    draw.ellipse((2, 81, 94, 95), fill=SHADOW)
    draw.rectangle((6, 24, 89, 89), fill=wall, outline=INK)
    draw.rectangle((8, 60, 87, 89), fill="#c4a48a")
    draw.rectangle((9, 61, 86, 63), fill="#e9cdae")
    draw.polygon([(1, 27), (12, 8), (80, 8), (94, 24), (92, 31), (3, 31)],
                 fill=roof, outline=INK)
    for y in range(13, 25, 4):
        inset = (25 - y) // 2
        draw.line((4 + inset, y, 91 - inset, y), fill="#6b6656")
        for x in range(14 + y % 5, 85 - inset, 9):
            draw.line((x, y, x + 1, y + 3), fill="#9a836c")
    draw.line((12, 9, 78, 9), fill="#d0a47f")
    draw.rectangle((2, 28, 92, 32), fill="#625448")
    draw.line((5, 30, 90, 30), fill=GOLD)
    draw.rectangle((65, 3, 82, 10), fill="#837e6e", outline=INK)
    draw.line((67, 4, 79, 4), fill="#d0c9ad")
    for x in (16, 51):
        draw.rectangle((x, 36, x + 24, 54), fill="#405b55", outline=INK)
        draw.rectangle((x + 2, 38, x + 21, 49), fill="#6d9590")
        draw.line((x + 2, 47, x + 14, 39), fill="#97b0a0")
        draw.line((x + 12, 37, x + 12, 50), fill="#384c45")
        draw.rectangle((x - 2, 53, x + 26, 54), fill="#f0d4a7")
    draw.rectangle((7, 55, 88, 57), fill=INK)
    draw.line((9, 49, 87, 49), fill="#4b655b")
    for x in range(10, 88, 6):
        draw.line((x, 50, x, 55), fill="#566956")
    draw.rectangle((32, 66, 65, 87), fill=trim, outline=INK)
    for y in range(68, 85, 3):
        draw.line((35, y, 62, y), fill="#584f47")
    draw.rectangle((33, 64, 64, 66), fill=GOLD)
    draw.line((11, 88, 84, 88), fill="#f2d3a7")
    draw.rectangle((25, 90, 71, 92), fill="#8b8475")
    draw.line((27, 90, 69, 90), fill=STONE)
    if detail == "laundry":
        draw.line((17, 46, 49, 49, 78, 46), fill="#464b41")
        for x, color in ((25, "#e2bc93"), (34, "#91afa4"), (46, "#bc7e70")):
            draw.polygon([(x, 46), (x + 7, 47), (x + 8, 53), (x - 1, 52)], fill=color)
    else:
        draw.rectangle((11, 67, 25, 83), fill="#405c57", outline=INK)
        draw.line((13, 70, 23, 70), fill="#b8c3a0")
        draw.rectangle((71, 66, 84, 75), fill=trim, outline=INK)
        for y in (68, 70, 72):
            draw.line((73, y, 82, y), fill="#dec699")
    if detail == "tailor":
        draw.polygon([(6, 24), (12, 11), (80, 11), (92, 25), (88, 31), (5, 31)], fill=roof)
        for x in range(12, 84, 5):
            draw.line((x, 13, x + (x - 45) // 10, 27), fill="#adc0ad")
        draw.line((8, 30, 88, 30), fill="#49584e", width=2)
        draw.rectangle((33, 63, 64, 69), fill="#c7a58b", outline="#62584b")
        draw.line((37, 65, 59, 65), fill="#e3bd96")
        for x, cloth in ((38, "#b78878"), (48, "#77978c"), (57, "#d8ba8a")):
            draw.polygon([(x-2, 71), (x+1, 69), (x+5, 72), (x+3, 79), (x-1, 78)], fill=cloth)
    elif detail == "grocery":
        draw.rectangle((4, 11, 90, 27), fill=wall, outline="#746e55")
        draw.line((5, 12, 89, 12), fill="#ead6a7", width=2)
        for x in (18, 31, 49, 68, 79):
            draw.rectangle((x, 18, x + 4, 21), fill="#7e8868")
        draw.line((4, 27, 90, 27), fill="#7b7154", width=3)
        for x in range(30, 69, 6):
            draw.polygon([(x, 66), (x+6, 66), (x+8, 72), (x-2, 72)],
                         fill=trim if x % 12 == 0 else "#ecce96")
        draw.line((28, 73, 71, 73), fill="#534f47")
    for x, y in ((11, 72), (78, 42), (82, 62), (12, 43), (29, 82)):
        draw.line((x, y, x + 2, y + 1, x + 1, y + 4), fill="#a08e6e")
    for x in (12, 77):
        draw.rectangle((x, 85, x + 7, 91), fill="#9c664d", outline=INK)
        draw.ellipse((x - 2, 79, x + 9, 86), fill=LEAF, outline="#475945")
        draw.line((x + 1, 82, x + 6, 81), fill="#a4ab70")
    return image


def crate(draw, x, y, fill):
    draw.rectangle((x, y, x + 14, y + 8), fill=WOOD, outline=INK)
    draw.line((x + 2, y + 6, x + 12, y + 6), fill=GOLD)
    for i, tone in enumerate(fill):
        left = x + 2 + i % 3 * 4
        top = y - 2 + i // 3 * 3
        draw.ellipse((left, top, left + 4, top + 3), fill=tone, outline="#657457")


def prop(kind):
    image = Image.new("RGBA", (32, 32))
    d = ImageDraw.Draw(image)
    if kind != "chalk":
        d.ellipse((2, 24, 30, 30), fill=SHADOW)
    if kind in ("greens", "fruit", "fish"):
        colors = {
            "greens": ["#8fa466", "#628859", "#adc079", "#779957", "#6f955e", "#d7ba71"],
            "fruit": ["#dfb868", "#dc8457", "#a5a05e", "#d39560", "#e9be74", "#b56355"],
            "fish": ["#a5babb", "#d6d3bf", "#86a7a0", "#809494", "#b9c4b6", "#99aeab"],
        }
        crate(d, 1, 19, colors[kind])
        crate(d, 16, 14, colors[kind][::-1])
        if kind == "fish":
            d.line((16, 20, 29, 20), fill="#dbd7bf")
    elif kind in ("tea", "table", "cook"):
        paint = "#65837b" if kind == "tea" else "#9d6857"
        for x in (5, 24):
            d.rectangle((x, 16, x + 2, 27), fill=INK)
            d.line((x + 1, 17, x + 1, 24), fill=WOOD)
        d.rectangle((2, 13, 29, 19), fill=paint, outline=INK)
        d.line((4, 14, 27, 14), fill=GOLD)
        if kind == "cook":
            d.rounded_rectangle((7, 5, 23, 15), radius=3, fill="#a3aaa0", outline=INK)
            d.ellipse((6, 4, 24, 10), fill="#bcc1ac", outline=INK)
            d.line((13, 4, 18, 4), fill="#f0d7a5")
        else:
            d.rectangle((8, 5, 12, 14), fill="#d2a364", outline=INK)
            d.ellipse((16, 9, 24, 14), fill="#e0c9a0", outline=INK)
            d.point((20, 11), fill="#708367")
    elif kind in ("stools", "seat", "bowls"):
        for x, y, color in ((3, 18, "#b77060"), (18, 14, "#63877c")):
            d.rectangle((x + 1, y + 4, x + 2, y + 9), fill=INK)
            d.rectangle((x + 8, y + 4, x + 9, y + 9), fill=INK)
            d.rounded_rectangle((x, y, x + 11, y + 5), radius=2, fill=color, outline=INK)
            d.line((x + 2, y + 1, x + 8, y + 1), fill=GOLD)
            if kind == "bowls":
                d.ellipse((x + 2, y - 3, x + 9, y + 2), fill="#d9c9a4", outline=INK)
        if kind == "seat":
            d.rectangle((5, 14, 26, 18), fill=WOOD, outline=INK)
            d.line((6, 15, 24, 15), fill=GOLD)
    elif kind in ("bougainvillea", "banana", "flowers", "reed"):
        d.polygon([(8, 18), (24, 18), (21, 28), (12, 28)], fill="#a97459", outline=INK)
        d.line((8, 19, 23, 19), fill="#d4a880")
        rng = Random(kind)
        for i in range(9):
            x, y = rng.randint(5, 26), rng.randint(3 if kind == "banana" else 7, 17)
            d.line((16, 19, x, y), fill="#64724d")
            d.ellipse((x - 4, y - 2, x + 3, y + 2), fill=LEAF, outline="#53694a")
            if kind in ("bougainvillea", "flowers"):
                d.point((x, y), fill=("#e89b91" if i % 2 else "#d58182"))
                d.point((x + 1, y - 1), fill=GOLD)
    elif kind in ("sacks", "jars", "crates", "handcart", "tools"):
        if kind in ("crates", "handcart"):
            crate(d, 2, 16, [])
            crate(d, 16, 20, [])
            d.line((9, 13, 9, 23), fill=GOLD)
            if kind == "handcart":
                d.line((27, 22, 30, 12), fill=INK, width=2)
                d.ellipse((19, 23, 25, 29), fill="#657970", outline=INK)
        else:
            for x, y, color in ((3, 15, "#bb9d73"), (12, 9, "#d9bd87"), (21, 15, "#a97d5d")):
                d.rounded_rectangle((x, y, x + 8, y + 12), radius=3, fill=color, outline=INK)
                d.line((x + 2, y + 3, x + 6, y + 3), fill=GOLD)
                if kind == "jars":
                    d.rectangle((x + 1, y, x + 7, y + 3), fill="#855c52", outline=INK)
            if kind == "tools":
                d.line((26, 4, 18, 23), fill=INK, width=2)
                d.line((26, 4, 21, 6), fill=GOLD, width=2)
    elif kind == "bicycles":
        for x in (7, 25):
            d.ellipse((x - 4, 19, x + 4, 27), outline=INK, width=2)
            d.point((x, 23), fill=GOLD)
        d.line((7, 23, 12, 16, 22, 17, 16, 23, 7, 23), fill="#bc715d", width=2)
        d.line((25, 23, 21, 12, 25, 12), fill=INK)
        d.line((10, 15, 14, 15), fill=INK)
    elif kind == "chalk":
        for x, y in ((8, 8), (12, 13), (16, 18), (20, 13), (24, 8)):
            d.rectangle((x - 2, y, x + 2, y + 3), outline="#dfc3a0")
    else:
        color = {"water": "#668c85", "mail": "#799275", "scale": "#82a59a", "lantern": "#ae6658"}[kind]
        d.line((15, 12, 15, 27), fill=INK, width=2)
        d.rounded_rectangle((8, 9, 23, 21), radius=2, fill=color, outline=INK)
        d.line((10, 11, 21, 11), fill=GOLD)
        d.line((12, 16, 19, 16), fill="#f0d5ab")
        if kind == "lantern":
            d.line((13, 4, 18, 4, 19, 7, 12, 7), fill=INK)
            d.point((15, 21), fill=GOLD)
    return image


def street_edge(kind):
    image = Image.new("RGBA", (32, 64 if kind == "pole" else 32))
    draw = ImageDraw.Draw(image)
    if kind == "pole":
        draw.ellipse((8, 52, 23, 59), fill=SHADOW)
        draw.polygon([(13, 8), (17, 7), (20, 56), (13, 57)], fill="#a4a396", outline=INK)
        draw.line((14, 11, 15, 52), fill="#d5c9af")
        draw.line((18, 18, 19, 52), fill="#777e78")
        for y in (11, 18):
            draw.line((4, y, 27, y - 2), fill=INK, width=2)
            for x in (7, 23):
                draw.line((x, y - 4, x, y), fill="#b9cec5", width=2)
        draw.line((0, 13, 6, 9, 24, 7, 31, 9), fill="#57534c")
        draw.rectangle((11, 31, 19, 40), fill="#797c70", outline=INK)
        draw.line((13, 33, 17, 33), fill="#cec4aa")
        draw.polygon([(15, 42), (19, 42), (20, 47), (15, 47)], fill="#dfbc79", outline=INK)
        draw.line((12, 51, 18, 51), fill="#c7b69a")
        return image

    draw.ellipse((2, 22, 30, 30), fill=SHADOW)
    for x, y, width, height in ((1, 15, 13, 13), (8, 9, 17, 18), (19, 13, 12, 15)):
        draw.rounded_rectangle((x, y, x + width, y + height), radius=5,
                               fill="#455949", outline=INK)
        draw.rounded_rectangle((x + 1, y + 1, x + width - 2, y + height - 4),
                               radius=4, fill="#718c5a")
    rng = Random(kind)
    for _ in range(36):
        x, y = rng.randrange(3, 29), rng.randrange(11, 25)
        if image.getpixel((x, y))[3] != 0:
            draw.line((x, y, x + 1, y), fill=rng.choice(("#81a16a", "#9bad73", "#587552")))
    if kind == "flower_hedge":
        for x, y in ((6, 19), (10, 14), (13, 19), (18, 12), (22, 19), (26, 17)):
            draw.line((x, y, x + 2, y), fill="#d68b83")
            draw.point((x + 1, y - 1), fill="#f3ba98")
    return image


def pho_furniture():
    # Two tiles per table and six for the counter. Keep collision in the atlas
    # so that streamed terrain, Continue and the courier share the same route.
    im = Image.new("RGBA", (256, 32))
    d = ImageDraw.Draw(im)
    edge = "#493835"
    d.ellipse((0, 19, 63, 31), SHADOW)
    for x, color in [(10, "#dc4935"), (32, "#25848d"), (54, "#dc4935")]:
        for k in (-5, 5):
            d.line((x+k, 9, x+k*1.4, 19), edge, 3)
            d.line((x+k, 9, x+k*1.4, 19), color)
        d.rounded_rectangle((x-8, 3, x+8, 11), 2, color, edge)
        d.line((x-6, 5, x+6, 5), "#ffd3a4")
        d.line((x-2, 7, x+2, 7), edge)
    for x in (5, 58):
        d.rectangle((x-1, 19, x+2, 30), "#698284", edge)
        d.line((x, 22, x, 28), "#f3e5bf")
    d.rectangle((0, 12, 63, 24), "#687980", edge)
    d.rectangle((1, 11, 62, 21), "#c1ceca", edge)
    d.line((3, 12, 60, 12), "#fff9dc")
    d.line((3, 22, 60, 22), "#a4aca3")
    for x in (4, 17, 20, 38, 42, 54):
        d.line((x, 19, x+5, 14), "#e0e4d5")
    # Side bin, chilli sauce, garlic vinegar, napkins and chopsticks.
    d.rectangle((12, 25, 19, 30), "#9e412f", edge)
    d.line((13, 26, 18, 26), "#ef8851")
    d.rectangle((18, 10, 23, 15), "#8f5133", edge)
    for x in (19, 21, 23):
        d.line((x, 11, x-1, 5+x%3), edge)
        d.point((x, 10), "#ffcb7b")
    d.rectangle((40, 9, 43, 15), "#dd432b", edge)
    d.rectangle((41, 7, 42, 9), "#ffc859")
    d.rectangle((44, 11, 48, 15), "#f3d696", edge)
    d.line((45, 11, 47, 11), "#e75938")
    d.rectangle((26, 19, 33, 22), "#518d83", edge)
    d.line((28, 19, 30, 17, 32, 19), "#fffae4")
    d.rectangle((64, 0, 255, 31), "#62352c", edge)
    for x in range(67, 255, 8):
        d.rectangle((x, 1, x+4, 29), "#905036")
        d.line((x, 3, x, 26), "#bd7345")
    for y in (2, 26):
        d.rectangle((64, y, 255, y+3), "#64342d", edge)
        d.line((65, y, 254, y), "#f1bb74")
    return im


def write_townscape_atlas(path):
    atlas = Image.new("RGBA", (384, 288))
    for family in range(len(MATERIALS)):
        for variant in range(3):
            atlas.paste(material_tile(family, variant), ((family * 3 + variant) % 12 * 32,
                                                        (family * 3 + variant) // 12 * 32))
    for edge in range(4):
        atlas.paste(road_join(edge), (edge * 32, 64))
    atlas.paste(pho_furniture(), (128, 64))
    for index, colors in enumerate((("#6c9170", "#d3be88"), ("#c97757", "#eed3a0"), ("#5f8b90", "#d5c7ac"))):
        atlas.paste(canopy(*colors), (index * 96, 96))
    for index, kind in enumerate(PROPS):
        atlas.paste(prop(kind), (index % 12 * 32, (4 + index // 12) * 32))
    for index, colors in enumerate(HOMES):
        atlas.paste(house(*colors), (96 * index, 192))
    for column, kind in ((9, "pole"), (10, "hedge"), (11, "flower_hedge")):
        atlas.paste(street_edge(kind), (column * 32, 192))
    atlas.save(path, format="PNG")


def townscape_tileset_lines():
    lines = [
        '[sub_resource type="TileSetAtlasSource" id="TownscapeAtlas"]',
        'texture = ExtResource("9_townscape")',
        'texture_region_size = Vector2i(32, 32)',
    ]
    for index in range(len(MATERIALS) * 3):
        x, y = index % 12, index // 12
        lines.extend((f"{x}:{y}/0 = 0", f'{x}:{y}/0/custom_data_0 = "{MATERIALS[index // 3][4]}"'))
    for x in range(4):
        lines.extend((f"{x}:2/0 = 0", f'{x}:2/0/custom_data_0 = "road"'))
    for x in range(4, 12):
        footprint = "PackedVector2Array(-16, -11, 16, -11, 16, 10, -16, 10)" if x < 6 else WALL
        lines.extend((f"{x}:2/0 = 0", f"{x}:2/0/y_sort_origin = 10",
                      f"{x}:2/0/physics_layer_0/polygon_0/points = {footprint}"))
    for x in range(9):
        lines.append(f"{x}:3/0 = 0")
    for index, kind in enumerate(PROPS):
        tile = f"{index % 12}:{4 + index // 12}/0"
        lines.extend((f"{tile} = 0", f"{tile}/y_sort_origin = 14"))
        if kind in SOLID_PROPS:
            lines.append(f"{tile}/physics_layer_0/polygon_0/points = {FOOTPRINT}")
    for y in range(6, 9):
        for x in range(9):
            lines.extend((f"{x}:{y}/0 = 0", f"{x}:{y}/0/physics_layer_0/polygon_0/points = {WALL}"))
    lines.extend((
        "9:6/size_in_atlas = Vector2i(1, 2)", "9:6/0 = 0",
        "9:6/0/texture_origin = Vector2i(0, 16)", "9:6/0/y_sort_origin = 10",
        "9:6/0/physics_layer_0/polygon_0/points = PackedVector2Array(-4, 6, 5, 6, 5, 13, -4, 13)",
    ))
    for x in (10, 11):
        lines.extend((f"{x}:6/0 = 0", f"{x}:6/0/y_sort_origin = 13",
                      f"{x}:6/0/physics_layer_0/polygon_0/points = {FOOTPRINT}"))
    return lines


if __name__ == "__main__":
    write_townscape_atlas(Path(__file__).resolve().parents[1] / "assets" / "tilesets" / ATLAS_NAME)
