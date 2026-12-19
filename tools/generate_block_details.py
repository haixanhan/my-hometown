"""Draw the modular frontage, garden, and market props on the 32 px grid."""

from PIL import Image, ImageDraw

INK = "#29353b"
STEEL = "#a9b7ad"
GLINT = "#e8e4c6"
WOOD = "#9c7656"
DARK_WOOD = "#6f5142"
TEAL = "#638d83"
LEAF = "#517952"
PALE_LEAF = "#91aa69"
SHADOW = (37, 47, 45, 85)

ATLAS_NAME = "vietnam_block_details.png"
TILES = (
    ("Bakery delivery crate", False),
    ("Stack of drink cases", True),
    ("Stone bench", True),
    ("Street tea set", False),
    ("Wall with a drainpipe", True),
    ("Short mossy wall", True),
    ("Porch plant cluster", False),
    ("Wall-side electrical meter", False),
    ("Market washing basins", False),
    ("Fish ice and foam boxes", True),
    ("Side-facing produce stall", True),
    ("Long dry-goods counter", True),
    ("Folded shop umbrellas", True),
    ("Produce sacks", True),
    ("Diagonal stacked baskets", False),
    ("Outside hand-wash stand", True),
    ("Market gate left pier", True),
    ("Market gate beam", False),
    ("Market gate right pier", True),
    ("Zebra crossing segment", False),
    ("Wet slate paving", False),
    ("Moss at the base of a wall", False),
    ("Square cobbles with worn edges", False),
    ("Pedestrian direction board", False),
)


def object_tile(index):
    image = Image.new("RGBA", (32, 32))
    d = ImageDraw.Draw(image)
    r = d.rectangle
    e = d.ellipse
    l = d.line
    p = d.polygon

    def shadow(x=4, y=25, w=25):
        e((x, y, x + w, y + 5), fill=SHADOW)

    def crate(x, y, tone):
        p([(x, y + 2), (x + 3, y), (x + 17, y), (x + 19, y + 3),
           (x + 18, y + 9), (x + 1, y + 9)], fill=tone, outline=INK)
        l((x + 3, y + 2, x + 16, y + 2), fill=WOOD)
        for dx in (4, 8, 12, 16):
            l((x + dx, y + 4, x + dx, y + 6), fill=INK)

    def basket(x, y, produce):
        e((x, y, x + 12, y + 8), fill=WOOD, outline=INK)
        e((x + 1, y - 1, x + 11, y + 4), fill=DARK_WOOD, outline=INK)
        for dx, dy in ((4, 0), (7, 1), (8, -1)):
            e((x + dx - 1, y + dy - 1, x + dx + 1, y + dy + 1), fill=produce)
            d.point((x + dx, y + dy - 1), fill=GLINT)
        l((x + 3, y + 6, x + 9, y + 6), fill="#c0986f")

    if index == 0:
        shadow(4, 24, 23)
        crate(5, 17, "#956952")
        for x, y in ((10, 16), (16, 14), (20, 17)):
            e((x - 3, y - 1, x + 3, y + 2), fill="#ce9257", outline=DARK_WOOD)
            l((x, y, x + 2, y), fill="#f4cf8f")
    elif index == 1:
        shadow()
        crate(6, 18, "#a46250")
        crate(4, 11, "#777c52")
        for x, y in ((8, 7), (13, 8), (18, 6)):
            r((x, y, x + 2, 13), fill=TEAL, outline=INK)
            l((x + 1, y, x + 1, y + 2), fill=GLINT)
    elif index == 2:
        shadow(1, 24, 30)
        p([(3, 18), (8, 15), (28, 15), (30, 19), (28, 22), (4, 22)],
          fill="#a5a99b", outline=INK)
        l((5, 19, 28, 19), fill=GLINT)
        for x in (7, 23):
            r((x, 22, x + 3, 27), fill="#858980", outline=INK)
        for x in (11, 18):
            d.point((x, 17), fill="#767d74")
    elif index == 3:
        shadow()
        e((6, 17, 25, 23), fill="#a15b4b", outline=INK)
        for x in (9, 21):
            l((x, 22, x, 27), fill=INK, width=2)
        r((12, 13, 15, 19), fill=TEAL, outline=INK)
        r((18, 16, 20, 19), fill=GLINT)
        d.arc((13, 14, 18, 19), 270, 90, fill=STEEL)
    elif index in (4, 5):
        shadow(1, 25, 29)
        p([(1, 13), (5, 10), (28, 10), (30, 13), (30, 25), (1, 25)],
          fill="#a99a7f", outline=INK)
        l((4, 12, 28, 12), fill=GLINT)
        for y in (16, 21):
            l((2, y, 28, y), fill="#887966")
            for x in (8, 18, 26):
                l((x + (y % 2) * 2, y, x + (y % 2) * 2, y + 3), fill="#887966")
        l((3, 24, 12, 24, 16, 22, 26, 24, 29, 24), fill=LEAF, width=2)
        if index == 4:
            l((24, 10, 24, 21, 20, 25), fill=INK, width=4)
            l((24, 10, 24, 21, 20, 25), fill=STEEL, width=2)
            d.point((25, 14), fill=GLINT)
    elif index == 6:
        shadow()
        for x, y in ((11, 23), (22, 21)):
            p([(x - 5, y), (x + 5, y), (x + 3, y + 5), (x - 3, y + 5)],
              fill="#ad6853", outline=INK)
            for dx, dy in ((-3, -4), (2, -5), (0, -9)):
                e((x + dx - 3, y + dy - 2, x + dx + 3, y + dy + 2),
                  fill=LEAF, outline="#3b5b46")
                l((x + dx - 2, y + dy, x + dx, y + dy - 1), fill=PALE_LEAF)
    elif index == 7:
        l((12, 2, 16, 6, 16, 23, 23, 29), fill=INK, width=2)
        r((9, 8, 23, 20), fill="#a2aaa0", outline=INK)
        r((12, 10, 19, 15), fill="#5a7d77", outline=INK)
        d.point((15, 12), fill=GLINT)
        l((13, 18, 19, 18), fill="#747d73")
    elif index == 8:
        shadow()
        for x, y in ((3, 17), (15, 20)):
            e((x, y, x + 14, y + 9), fill="#527f88", outline=INK)
            e((x + 1, y, x + 13, y + 5), fill="#83a6a8", outline=STEEL)
            l((x + 4, y + 2, x + 8, y + 2), fill=GLINT)
    elif index == 9:
        shadow()
        for x, y in ((4, 17), (15, 13)):
            r((x, y, x + 12, y + 10), fill="#9cafad", outline=INK)
            r((x + 1, y, x + 11, y + 3), fill="#dce4d1", outline=STEEL)
            l((x + 3, y + 5, x + 5, y + 5), fill="#6f8f92")
            d.point((x + 9, y + 8), fill=GLINT)
    elif index == 10:
        shadow(6, 24, 22)
        p([(7, 9), (22, 5), (24, 22), (9, 27)], fill=DARK_WOOD, outline=INK)
        l((9, 25, 10, 29), fill=INK, width=2)
        l((22, 22, 22, 27), fill=INK, width=2)
        for x, y, tone in ((9, 8, "#d69361"), (11, 16, "#94a95c"), (17, 12, "#bf6953")):
            basket(x, y, tone)
    elif index == 11:
        shadow(1, 25, 30)
        r((2, 13, 29, 25), fill=DARK_WOOD, outline=INK)
        r((2, 13, 29, 16), fill=WOOD, outline=INK)
        for x, y, tone in ((5, 7, "#b38b60"), (11, 5, "#c3ae74"),
                           (17, 7, "#7e9a79"), (22, 8, "#bc7458")):
            r((x, y, x + 4, 13), fill=tone, outline=INK)
            l((x + 1, y + 2, x + 3, y + 2), fill=GLINT)
        for x in (7, 26):
            l((x, 23, x, 28), fill=INK, width=2)
    elif index == 12:
        shadow(6, 25, 24)
        for x, tone in ((10, "#a66457"), (16, "#d0ab69"), (22, "#658a86")):
            l((x, 3, x, 27), fill=INK, width=2)
            p([(x, 4), (x + 2, 8), (x + 3, 20), (x - 2, 22), (x - 2, 11)],
              fill=tone, outline=INK)
            l((x, 10, x + 1, 18), fill=GLINT)
    elif index == 13:
        shadow()
        for x, y, tone in ((6, 17, "#aa8b63"), (16, 14, "#c0ac82")):
            e((x, y, x + 11, y + 13), fill=tone, outline=INK)
            r((x + 4, y - 1, x + 7, y + 1), fill=WOOD, outline=INK)
            l((x + 2, y + 4, x + 3, y + 9), fill=GLINT)
    elif index == 14:
        shadow()
        basket(5, 20, "#c38055")
        basket(14, 16, PALE_LEAF)
    elif index == 15:
        shadow()
        r((8, 13, 22, 18), fill=STEEL, outline=INK)
        r((10, 13, 20, 15), fill="#779b9f", outline=INK)
        l((10, 18, 8, 27), fill=INK, width=2)
        l((20, 18, 22, 27), fill=INK, width=2)
        l((17, 12, 17, 8, 13, 8, 13, 10), fill=STEEL, width=2)
        d.point((13, 12), fill=GLINT)
    elif index in (16, 17, 18):
        if index != 17:
            x = 22 if index == 16 else 8
            shadow(x - 6, 24, 12)
            r((x - 4, 8, x + 4, 27), fill="#bea37b", outline=INK)
            l((x - 2, 10, x - 2, 25), fill=GLINT)
            r((x - 5, 25, x + 5, 28), fill="#827363", outline=INK)
        left, right = {16: (14, 31), 17: (0, 31), 18: (0, 16)}[index]
        r((left, 4, right, 11), fill="#8e5744")
        l((left, 4, right, 4), fill=INK)
        l((left, 6, right, 6), fill="#d39b75")
        l((left, 11, right, 11), fill=INK)
    elif index == 19:
        r((0, 0, 31, 31), fill="#515b63")
        for x in (4, 14, 24):
            p([(x, 0), (x + 4, 0), (x + 4, 31), (x, 31)], fill="#e1d5b7")
            d.point((x + 1, 9), fill="#89918b")
            d.point((x + 3, 21), fill="#89918b")
    elif index == 20:
        r((0, 0, 31, 31), fill="#818d87")
        for y in (7, 15, 23, 30):
            l((0, y, 31, y), fill="#707c78")
            l((2, y - 1, 28, y - 1), fill="#94a29a")
        for x, y in ((3, 8), (12, 16), (22, 24), (26, 0)):
            l((x, y, x, y + 6), fill="#707c78")
        l((12, 23, 21, 23), fill="#95aaa4")
    elif index == 21:
        for x, y, w in ((5, 24, 8), (20, 27, 6), (12, 28, 6), (26, 23, 4)):
            e((x - 2, y - 2, x + w, y + 1), fill="#64805d")
            l((x, y - 1, x + w - 1, y - 1), fill=PALE_LEAF)
    elif index == 22:
        r((0, 0, 31, 31), fill="#a49e90")
        for row, y in enumerate(range(0, 32, 8)):
            shift = 4 if row % 2 else 0
            for column, x in enumerate(range(shift - 8, 32, 8)):
                tile = ("#b8ad97", "#b1a790", "#b9ae9a", "#b4aa95")[(row + column * 3) % 4]
                p([(x + 1, y), (x + 6, y), (x + 7, y + 1), (x + 7, y + 5),
                   (x + 6, y + 7), (x + 1, y + 7), (x, y + 5), (x, y + 1)], fill=tile)
                l((x + 2, y + 1, x + 5, y + 1), fill="#c5b9a1")
                l((x + 2, y + 7, x + 6, y + 7), fill="#978e7d")
                if (row + column) % 3 == 0:
                    d.point((x + 2, y + 4), fill="#a29985")
    elif index == 23:
        shadow(7, 24, 18)
        r((14, 12, 17, 28), fill=WOOD, outline=INK)
        p([(5, 8), (22, 8), (27, 13), (22, 18), (5, 18)],
          fill="#54776e", outline=INK)
        l((8, 10, 21, 10), fill=GLINT)
        l((11, 14, 21, 14), fill="#eac383")
    return image


def write_block_atlas(path):
    atlas = Image.new("RGBA", (8 * 32, 3 * 32))
    for index, _ in enumerate(TILES):
        atlas.paste(object_tile(index), (index % 8 * 32, index // 8 * 32))
    atlas.save(path)


def block_tileset_lines():
    lines = [
        '[sub_resource type="TileSetAtlasSource" id="BlockAtlas"]',
        'texture = ExtResource("6_blocks")',
        "texture_region_size = Vector2i(32, 32)",
    ]
    for index, (_, solid) in enumerate(TILES):
        tile = f"{index % 8}:{index // 8}/0"
        lines.append(f"{tile} = 0")
        lines.append(f"{tile}/y_sort_origin = 11")
        if solid:
            half_width = 7 if index in (9, 12, 15, 16, 18) else 11
            offset = 6 if index == 16 else -8 if index == 18 else 0
            left, right = offset - half_width, offset + half_width
            lines.append(
                f"{tile}/physics_layer_0/polygon_0/points = "
                f"PackedVector2Array({left}, 5, {right}, 5, {right}, 13, {left}, 13)"
            )
    return lines
