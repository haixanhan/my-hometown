"""Original, native-pixel wildlife for the paddies and meadow. No resampling."""
import argparse
from pathlib import Path

from PIL import Image, ImageColor

OUT = Path(__file__).resolve().parents[1] / "assets/characters/field_insects.png"
W, H = 16, 12
# Wing beats: open, half, folded, half. The body stays on the same axis.
BUTTERFLY = [
    [
        "##.......##",
        "#*o.#.#.o*#",
        "#*+o.#.o+*#",
        ".#++o#o++#.",
        "..o+o#o+o..",
        ".#*+o#o+*#.",
        "..oo.#.oo..",
    ], [
        "..#.....#..",
        "..#*#.#*#..",
        "..#+o#o+#..",
        "...#+#o#...",
        "...oo#oo...",
        "...#+#+#...",
        "....o#o....",
    ], [
        "....#.#....",
        "....#*#....",
        "....o+#....",
        "....o+#....",
        "....o##....",
        "....#+#....",
        ".....#.....",
    ],
]

# Two pairs of translucent wings, a long abdomen and a contrasting eye.
DRAGONFLY = [
    [
        ".....**..**...",
        "......wwww....",
        ".......w*..#..",
        ".o+o+o+o++#*#.",
        "..#####o###o#.",
        "......wwww.#..",
        ".....*w..w*...",
        "....**....**..",
    ], [
        "..............",
        "..............",
        "....*www**.#..",
        ".o+o+o+o++#*#.",
        "..#####o###o#.",
        "....**wwww.#..",
        "..............",
        "..............",
    ], [
        "......*..*....",
        "......w..w....",
        ".......ww..#..",
        ".o+o+o+o++#*#.",
        "..#####o###o#.",
        "......wwww.#..",
        ".....ww..ww...",
        "..............",
    ],
]

# Rest, compression, extended legs and landing. Ground contact at row 9.
FROG = [
    [
        "........##...",
        "....###*o##..",
        "...#*+++##+#.",
        "..#++o++++o#.",
        ".#*+oo+o***#.",
        ".#oo##oo#o#..",
        ".####..###...",
    ], [
        ".............",
        ".............",
        ".......#*o#..",
        "...###++##+#.",
        "..#*++o+++o#.",
        ".#++oo#o***#.",
        ".#####.###...",
    ], [
        ".........##..",
        "......##*o##.",
        "....##*++##+#",
        "...#++oo+++o#",
        "..#oo##o***#.",
        ".#o#...##.#o#",
        "#o#..........",
    ], [
        "........##...",
        "....###*o##..",
        "...#*+++##+#.",
        "..#++oo+++o#.",
        ".#oo##o***#..",
        "#o##...#o#...",
        ".##.....####.",
    ],
]


def bake():
    sheet = Image.new("RGBA", (4*W, 10*H))
    for row, (frames, light, mid, shade) in enumerate([
        (BUTTERFLY, "#fff7cd", "#ffb542", "#c1502e"),
        (BUTTERFLY, "#ffffef", "#fff6df", "#c6b6a2"),
        (DRAGONFLY, "#fff6d8", "#69e8db", "#227b91"),
        (DRAGONFLY, "#fff6d8", "#ff9860", "#b43835"),
        (FROG, "#fff6b0", "#bcd851", "#498348"),
        (BUTTERFLY, "#edfff9", "#78cbfd", "#4364a9"),
        (BUTTERFLY, "#ffda74", "#f47b32", "#562f35"),
        (BUTTERFLY, "#fff3fc", "#d4a5f1", "#8964ae"),
        (DRAGONFLY, "#fffbea", "#ffe455", "#b97129"),
        (DRAGONFLY, "#ffffff", "#8cb9f8", "#415995"),
    ]):
        palette = dict(zip("#*+ow", ("#352737", light, mid, shade, "#b7ece8c8")))
        for col in range(4):
            pixels = frames[col if col < len(frames) else 1]
            for y, line in enumerate(pixels):
                assert len(line) == len(pixels[0]) <= W
                for x, key in enumerate(line):
                    if row == 9 and y in (3,4) and x < 7 and y == 4:
                        continue
                    if key != ".":
                        sheet.putpixel((col*W+(W-len(line))//2+x, row*H+3+y),
                                       ImageColor.getcolor(palette[key], "RGBA"))
    return sheet


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    atlas = bake()
    if parser.parse_args().check:
        with Image.open(OUT) as saved:
            if saved.size != atlas.size or saved.tobytes() != atlas.tobytes():
                raise SystemExit("Rebuild field_insects.png")
    else:
        atlas.save(OUT)
    print(OUT.name, atlas.size)
