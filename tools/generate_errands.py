"""Local pixel assets and outdoor candidate points for daily errands."""
import base64
import json
from pathlib import Path

from PIL import Image, ImageDraw
from generate_street_life import scooter, scooter_vertical

ROOT = Path(__file__).resolve().parents[1]
INK = "#273439"
PAPER = "#ffe6a6"
RED = "#ac453d"
GOLD = "#ffc05a"
TEAL = "#197972"


def icons():
    for item in ("phieu_giao_hang", "trai_cay"):
        im = Image.new("RGBA", (24, 24))
        d = ImageDraw.Draw(im)
        if item == "phieu_giao_hang":
            d.rectangle((1, 4, 22, 20), "#b97544", INK)
            d.rectangle((2, 5, 21, 18), PAPER)
            d.rectangle((3, 6, 20, 17), outline=RED)
            d.line((5, 8, 12, 8), RED)
            for x in (6, 12):
                d.ellipse((x-1, 12, x+1, 14), INK)
            d.line((5, 11, 10, 12, 11, 10, 13, 10), TEAL)
            d.ellipse((15, 10, 19, 14), RED)
            d.point((17, 12), PAPER)
        else:
            d.ellipse((3, 6, 17, 21), "#bc5c30", INK)
            d.ellipse((4, 7, 15, 18), GOLD)
            d.line((6, 11, 8, 9), "#fff4bc", 2)
            d.polygon([(10, 7), (12, 2), (20, 2), (17, 6)], "#6aaa58", INK)
            d.line((10, 8, 15, 4), "#42654b")
            d.ellipse((12, 12, 21, 21), "#78a445", INK)
            d.ellipse((13, 13, 19, 18), "#c8d961")
            d.point((16, 20), INK)
        im.save(ROOT / "assets/items" / (item + ".png"))


def box(d, x, y):
    d.rectangle((x, y, x+13, y+11), TEAL, INK)
    d.line((x+1, y+1, x+12, y+1), "#8bdeac")
    d.line((x+1, y+3, x+12, y+3), INK)
    d.line((x+1, y+9, x+12, y+9), GOLD)
    d.rectangle((x+4, y+6, x+9, y+7), PAPER)
    d.point((x+6, y+5), PAPER)


def courier():
    sheet = Image.new("RGBA", (6*48, 4*32))
    for direction in range(4):
        for frame in range(6):
            im = Image.new("RGBA", (48, 32))
            d = ImageDraw.Draw(im)
            if direction in (1, 2):
                scooter(d, frame)
                d.polygon([(18, 16), (19, 10), (24, 10), (25, 15), (22, 17)], TEAL)
                d.line((19, 13, 24, 13), GOLD)
                box(d, 3, 6)
                d.line((22, 6, 30, 6), GOLD)
                if direction == 1:
                    im = im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            else:
                scooter_vertical(d, frame, direction == 0)
                d.rectangle((18, 12, 29, 15), TEAL)
                d.line((20, 6, 27, 6), GOLD)
                if direction == 3:
                    box(d, 17, 11)
                else:
                    d.line((19, 14, 28, 14), GOLD)
                    for x in (12, 31):
                        d.rectangle((x, 12, x+4, 19), TEAL, INK)
                        d.line((x+1, 14, x+3, 14), GOLD)
            sheet.paste(im, (frame*48, direction*32))
    sheet.save(ROOT / "assets/characters/shipper.png")


def sites():
    folder = ROOT / "data/world/chunks"
    data = json.loads((folder / "index.json").read_text(encoding="utf-8"))
    terrain = base64.b64decode(data["minimap"])
    bounds = data["bounds"]
    ox, oy = map(int, bounds["origin"])
    width = int(bounds["size"][0])
    props, trees = set(), []
    for entry in data["chunks"]:
        chunk = json.loads((folder / entry["file"]).read_text(encoding="utf-8"))
        x0, y0 = map(int, chunk["origin_tile"])
        for x, y, src, *_ in chunk["layers"].get("Props", []):
            props.add((x+x0, y+y0))
            if src == 4:
                trees.append([32*(x+x0)+16, 32*(y+y0)+16])

    def surface(x, y):
        return terrain[(y-oy)*width+x-ox]

    benches = {"neighborhood": [[420, 584]]}
    for name, region in data["regions"].items():
        if name == "neighborhood":
            continue
        x0, y0 = map(int, region["origin"])
        w, h = map(int, region["size"])
        options = []
        for y in range(y0+2, y0+h-2):
            for x in range(x0+2, x0+w-2):
                if surface(x, y) not in (1, 2) or surface(x, y+1) not in (1, 2):
                    continue
                if any((x+i, y+j) in props or surface(x+i, y+j) in (0, 5, 6)
                       for i in range(-1, 2) for j in range(-1, 2)):
                    continue
                road = 2 if name == "canh_dong" else 3
                if not any(surface(x+i, y+j) == road for i, j in ((2, 0), (-2, 0), (0, 2), (0, -2))):
                    continue
                px, py = x*32+16, y*32+16
                if any((px-a)**2+(py-b)**2 < 180**2 for a, b in options):
                    continue
                if any((px-n["anchor"][0])**2+(py-n["anchor"][1])**2 < 96**2 for n in data["entities"]["npcs"]):
                    continue
                options.append([px, py])
        assert options, name
        benches[name] = options
    print({name: len(v) for name, v in benches.items()}, len(trees))
    (folder.parent / "rest_sites.json").write_text(json.dumps(
        {"benches": benches, "trees": sorted(trees)}, separators=(",", ":")) + "\n", encoding="utf-8")


if __name__ == "__main__":
    icons()
    courier()
    sites()
