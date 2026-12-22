"""Draw the gameplay cast on the same hard-edged pixel scale as street_life.png."""

from dataclasses import dataclass
from pathlib import Path

from PIL import Image, ImageDraw, ImageOps

ROOT = Path(__file__).resolve().parents[1] / "assets" / "characters" / "cast"
SIZE = 40
COLUMNS = 8
INK = "#29353b"
SKIN = "#dbab85"
SKIN_SHADE = "#a97058"
SKIN_LIGHT = "#f2c79d"
DIRECTIONS = ("down", "left", "right", "up")


@dataclass(frozen=True)
class Person:
    key: str
    hair: str
    top: str
    shade: str
    accent: str
    pants: str
    style: str
    task: str = ""


CAST = (
    Person("player", "#4d3c37", "#ebdbc0", "#bca98d", "#a7544c", "#3f5665", "bag"),
    Person("co_lan", "#513d35", "#dfb36e", "#af7a50", "#985447", "#554943", "bun", "bread"),
    Person("co_hoa", "#3c4140", "#78a697", "#4d7770", "#bd7956", "#50545d", "bob", "bottle"),
    Person("ba_sau", "#9e9993", "#987b9d", "#715972", "#d1b390", "#55536b", "elder", "broom"),
    Person("bac_tu", "#8e9691", "#bca983", "#8b7a60", "#755949", "#495c54", "elder_cap", "fan"),
    Person("customer", "#463c37", "#568980", "#3b665f", "#9bc1aa", "#555e67", "shirt", "watch"),
    Person("co_mai", "#483a36", "#98aa66", "#6c874e", "#d4b471", "#555846", "sunhat", "greens"),
    Person("chu_bay", "#394346", "#6994a6", "#466878", "#729c9a", "#4a5560", "cap", "fish"),
    Person("co_hanh", "#513637", "#c47a77", "#985351", "#d8b789", "#604e5d", "ponytail", "cloth"),
    Person("co_man", "#49373a", "#d09a63", "#9f6948", "#79a291", "#594c55", "ponytail", "bottle"),
)
COMPLEXIONS = {
    "co_lan": ("#d6a17f", "#a36c57", "#ecc199"),
    "ba_sau": ("#c58d72", "#946456", "#e9b899"),
    "bac_tu": ("#c5926f", "#986d54", "#e0b08b"),
    "co_mai": ("#d39d72", "#9e6c53", "#eabd86"),
    "chu_bay": ("#ba845f", "#906049", "#dba97c"),
    "co_hanh": ("#e0aa89", "#ac745f", "#f4c7a0"),
    "co_man": ("#d5a17d", "#a36f58", "#efc29a"),
}


def arm(draw, shoulder, hand, sleeve, complexion):
    elbow = ((shoulder[0] + hand[0]) // 2, (shoulder[1] + hand[1]) // 2)
    draw.line((shoulder, elbow, hand), fill=INK, width=5)
    draw.line((shoulder, elbow), fill=sleeve, width=3)
    draw.line((elbow, hand), fill=complexion[1], width=3)
    draw.point(hand, fill=complexion[2])


def draw_head(draw, spec, direction, y, blink, complexion):
    side = direction == "right"
    back = direction == "up"
    x = 1 if side else 0
    skin, skin_shade, skin_light = complexion
    hair_light = "#a9a69b" if spec.style.startswith("elder") else "#80614d"
    if spec.style in ("bun", "elder", "ponytail"):
        end = 17 if spec.style != "ponytail" else 23
        draw.ellipse((10 + x, y + 5, 17 + x, y + end - 6), fill=spec.hair, outline=INK)
    draw.ellipse((12 + x, y, 27 + x, y + 16), fill=spec.hair, outline=INK)
    draw.line((16 + x, y + 2, 21 + x, y + 1, 25 + x, y + 4), fill=hair_light)
    if spec.style == "bag":
        draw.polygon([(12 + x, y + 6), (12 + x, y + 1), (16 + x, y + 2),
                      (19 + x, y - 1), (23 + x, y + 1)], fill=spec.hair)
    if not back:
        left = 19 if side else 15
        draw.rounded_rectangle((left, y + 6, 27 + x, y + 16), radius=3,
                               fill=skin_shade, outline=INK)
        draw.polygon([(left + 1, y + 7), (25 + x, y + 6), (26 + x, y + 13),
                      (23 + x, y + 15), (left + 2, y + 13)], fill=skin)
        draw.line((left + 2, y + 8, left + 4, y + 7), fill=skin_light)
        draw.line((left, y + 6, 21 + x, y + 5, 24 + x, y + 7), fill=spec.hair, width=2)
        for eye in (25,) if side else (18, 24):
            if not blink:
                draw.line((eye, y + 9, eye, y + 10), fill=INK)
            draw.point((eye + 1, y + 9 if blink else y + 12), fill=skin_shade)
        draw.line((22 if not side else 25, y + 14, 24 if not side else 26, y + 14),
                  fill=skin_shade)
        if spec.style in ("bun", "bob", "ponytail"):
            draw.point((15 + x, y + 13), fill="#efc877")
        if spec.style == "elder_cap":
            draw.line((20 if not side else 24, y + 13, 26, y + 13), fill="#766f60")
            draw.point((left + 1, y + 10), fill=hair_light)
        elif spec.style == "elder":
            draw.line((left + 1, y + 11, left + 1, y + 12), fill=skin_shade)
        elif spec.style == "bob" and not side:
            draw.line((14, y + 8, 14, y + 15), fill=spec.hair, width=2)
            draw.line((27, y + 8, 27, y + 15), fill=spec.hair)
        elif spec.style == "ponytail":
            draw.point((13 + x, y + 9), fill=spec.accent)
    elif spec.style in ("bob", "ponytail", "elder"):
        draw.rounded_rectangle((13, y + 7, 26, y + 16), radius=2, fill=spec.hair, outline=INK)
        draw.line((16, y + 10, 16, y + 14), fill=hair_light)
    if spec.style in ("cap", "elder_cap", "sunhat"):
        hat = "#c4a474" if spec.style != "cap" else "#587c79"
        draw.polygon([(13 + x, y + 6), (15 + x, y + 1), (23 + x, y),
                      (27 + x, y + 3), (28 + x, y + 7)], fill=hat, outline=INK)
        draw.line((16 + x, y + 2, 21 + x, y + 1), fill=spec.accent)
        end = 31 if side else 29
        draw.line((10 if spec.style == "sunhat" else 13, y + 6, end, y + 6), fill=INK, width=2)
        draw.line((14 + x, y + 5, end - 1, y + 5), fill=hat)


def draw_tool(draw, task, x, y, frame):
    if task in ("bread", "greens", "fish"):
        draw.ellipse((11, 24, 27, 30), fill="#795b48", outline=INK)
        draw.line((13, 27, 25, 27), fill="#e4c390")
        for slot in (14, 19, 23):
            draw.ellipse((slot, 23, slot + 4, 26),
                         fill={"bread": "#d79a59", "greens": "#779c58", "fish": "#8db2b4"}[task],
                         outline=INK)
    if task == "bread":
        draw.ellipse((x - 3, y - 3, x + 5, y + 1), fill="#dd9e5e", outline=INK)
        draw.line((x, y - 2, x + 2, y - 2), fill="#f9d393")
    elif task == "bottle":
        draw.rectangle((x - 1, y - 6, x + 3, y + 1), fill="#739e95", outline=INK)
        draw.line((x, y - 3, x + 2, y - 3), fill="#f4dc9d")
        draw.line((x, y - 7, x + 2, y - 7), fill="#a8624d")
    elif task == "broom":
        tip = 31 + (-5, -2, 1, 3, 5, 3, 0, -3)[frame]
        draw.line((x - 1, y - 6, tip, 32), fill="#694d3b", width=2)
        draw.polygon([(tip - 1, 30), (tip + 2, 30), (tip + 4, 36), (tip - 4, 36)],
                     fill="#c59c60", outline=INK)
        draw.line((tip - 3, 35, tip + 3, 35), fill="#e1b578")
    elif task == "fan":
        draw.line((x, y, x + 3, y - 6), fill="#8e654a", width=2)
        draw.polygon([(x - 1, y - 5), (x, y - 11), (x + 5, y - 12),
                      (x + 9, y - 8), (x + 5, y - 4)], fill="#c8a773", outline=INK)
        draw.line((x + 3, y - 5, x + 3, y - 10), fill="#edcc94")
    elif task == "greens":
        for dx, dy in ((-2, 0), (1, -3), (4, -1)):
            draw.ellipse((x + dx - 2, y + dy - 3, x + dx + 2, y + dy + 1),
                         fill="#84a95e", outline="#3d674d")
        draw.point((x + 2, y - 4), fill="#c5cd7d")
    elif task == "fish":
        draw.ellipse((x - 3, y - 3, x + 4, y), fill="#aacac8", outline=INK)
        draw.polygon([(x + 3, y - 2), (x + 6, y - 4), (x + 6, y + 1)], fill="#5e8b94")
        draw.point((x - 1, y - 2), fill=INK)
    elif task == "cloth":
        draw.polygon([(x - 3, y - 1), (x + 4, y - 2), (x + 6, y + 3),
                      (x - 1, y + 4)], fill="#d9c596", outline=INK)
        draw.line((x, y + 2, x + 3, y + 1), fill="#a99175")
    elif task == "watch":
        draw.rectangle((x - 2, y - 2, x + 1, y), fill=INK)
        draw.point((x, y - 1), fill="#b6c6bd")


def draw_person(spec, direction, frame, walking=False, working=False, work_action=""):
    if direction == "left":
        return ImageOps.mirror(draw_person(spec, "right", frame, walking, working, work_action))
    image = Image.new("RGBA", (SIZE, SIZE))
    draw = ImageDraw.Draw(image)
    back = direction == "up"
    side = direction == "right"
    sitting = working and spec.task == "fan"
    complexion = COMPLEXIONS.get(spec.key, (SKIN, SKIN_SHADE, SKIN_LIGHT))
    bob = (0, -1, 0, 0, -1, 0)[frame] if walking else 0
    lean = (0, 0, 1, 1, 0, 0, 1, 0)[frame] if working else 0
    y = 4 + bob + lean + (4 if sitting else 0)
    draw.ellipse((9, 31, 31, 36), fill=(35, 43, 40, 76))
    stride = (0, 2, 3, 0, -2, -3)[frame] if walking else 0
    if sitting:
        draw.rectangle((12, 29, 26, 32), fill="#995447", outline=INK)
        draw.line((13, 32, 12, 35), fill=INK, width=2)
        draw.line((24, 32, 25, 35), fill=INK, width=2)
    for index, x in enumerate((16, 24 if not side else 21)):
        swing = stride * (-1 if index else 1)
        toe = x + (swing if side else 0)
        foot = 33 + (swing if not side else 0)
        draw.line((x, 27, toe, foot), fill=INK, width=6)
        draw.line((x, 28, toe, foot - 1), fill=spec.pants, width=4)
        draw.line((toe - 2, foot, toe + (3 if side else 2), foot), fill=INK, width=2)
        draw.point((toe - 1, foot - 1), fill="#8d8172")
    if working:
        poses = ((26, 25), (24, 23), (22, 21), (25, 22), (29, 24), (30, 26), (28, 26), (26, 25))
        hand = poses[frame]
        if sitting:
            hand = (25 + frame % 3, 25 + frame % 2)
        arm(draw, (15, y + 15), (17, 25), spec.shade, complexion)
    elif side:
        arm(draw, (18, y + 15), (17 - stride, y + 24), spec.shade, complexion)
    else:
        arm(draw, (14, y + 15), (12, y + 24 - stride // 2), spec.shade, complexion)
    width = 6 if side else 7
    draw.polygon([(20 - width + 1, y + 13), (25, y + 13), (20 + width, y + 19),
                  (25, y + 24), (15, y + 24), (20 - width, y + 20)],
                 fill=spec.top, outline=INK)
    draw.line((15, y + 22, 25, y + 22), fill=spec.shade, width=2)
    draw.line((16, y + 16, 18, y + 15), fill=spec.accent)
    if spec.task in ("bread", "bottle", "greens", "fish", "cloth") and not back:
        draw.polygon([(18, y + 17), (24, y + 17), (26, y + 23), (17, y + 24)],
                     fill=spec.accent, outline=spec.shade)
        draw.line((19, y + 21, 23, y + 21), fill="#d6b383")
    elif spec.style == "bag":
        draw.line((16, y + 14, 25, y + 23), fill=spec.accent, width=2)
        draw.rounded_rectangle((21, y + 19, 28, y + 26), radius=2,
                               fill=spec.accent, outline=INK)
        draw.line((23, y + 22, 26, y + 22), fill="#e4b984")
    elif spec.style in ("shirt", "elder", "elder_cap"):
        draw.line((21, y + 16, 21, y + 22), fill=spec.shade)
        draw.point((22, y + 19), fill=spec.accent)
        draw.line((23, y + 18, 25, y + 18), fill=spec.accent)
    draw_head(draw, spec, direction, y, not walking and not working and frame == 1, complexion)
    if working:
        arm(draw, (24, y + 15), hand, spec.shade, complexion)
        draw_tool(draw, work_action or spec.task, *hand, frame)
    elif side:
        arm(draw, (22, y + 15), (22 + stride, y + 24), spec.shade, complexion)
    else:
        arm(draw, (26, y + 15), (28, y + 24 + stride // 2), spec.shade, complexion)
    return image


def write_frames(spec, cast_row):
    animations = []
    regions = {}

    def animation(name, row, columns, speed, durations, loop=True):
        frames = []
        for column, duration in zip(columns, durations, strict=True):
            key = f"{row}_{column}"
            regions[key] = (column * SIZE, (cast_row * 5 + row) * SIZE)
            frames.append(f'{{"duration": {duration}, "texture": SubResource("{key}")}}')
        animations.append(
            f'{{"frames": [{", ".join(frames)}], "loop": {str(loop).lower()}, '
            f'"name": &"{name}", "speed": {speed}}}'
        )

    for row, direction in enumerate(DIRECTIONS):
        animation(f"idle_{direction}", row, (0, 1), "1.0", (2.5, 0.16))
        if not spec.task:
            animation(f"walk_{direction}", row, range(2, 8), "10.0", (1,) * 6)
    if spec.task:
        animation("work", 4, range(8), "5.5", (1.7, 1, 1, 1, 1, 1, 1, 1.6), loop=False)
    if spec.key == "co_hoa":
        animation("work_alt", 0, range(2, 8), "6.0", (1.2, 1, 1, 1, 1, 1.4), loop=False)
    lines = [
        f'[gd_resource type="SpriteFrames" load_steps={len(regions) + 2} format=3]',
        "",
        '[ext_resource type="Texture2D" path="res://assets/characters/cast/neighborhood_cast.png" id="1_atlas"]',
    ]
    for key, (x, y) in regions.items():
        lines += ["", f'[sub_resource type="AtlasTexture" id="{key}"]',
                  'atlas = ExtResource("1_atlas")',
                  f"region = Rect2({x}, {y}, {SIZE}, {SIZE})", "filter_clip = true"]
    lines += ["", "[resource]", "animations = [", ",\n".join(animations), "]", ""]
    (ROOT / f"{spec.key}_frames.tres").write_text("\n".join(lines), encoding="utf-8")


def main():
    ROOT.mkdir(parents=True, exist_ok=True)
    atlas = Image.new("RGBA", (COLUMNS * SIZE, len(CAST) * 5 * SIZE))
    for cast_row, spec in enumerate(CAST):
        for row, direction in enumerate(DIRECTIONS):
            frames = 2 if spec.task else COLUMNS
            for column in range(frames):
                frame = draw_person(spec, direction, column if column < 2 else column - 2,
                                    walking=column >= 2)
                atlas.paste(frame, (column * SIZE, (cast_row * 5 + row) * SIZE))
        if spec.task:
            for column in range(COLUMNS):
                atlas.paste(draw_person(spec, "down", column, working=True),
                            (column * SIZE, (cast_row * 5 + 4) * SIZE))
        if spec.key == "co_hoa":
            for column in range(2, 8):
                atlas.paste(draw_person(spec, "down", column - 2, working=True, work_action="cloth"),
                            (column * SIZE, cast_row * 5 * SIZE))
        write_frames(spec, cast_row)
    atlas.save(ROOT / "neighborhood_cast.png")


if __name__ == "__main__":
    main()
