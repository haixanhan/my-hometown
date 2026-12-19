"""Draw the story cast and keepsakes on the existing pixel grid."""

from pathlib import Path

from PIL import Image, ImageDraw

from generate_neighborhood_cast import Person, draw_person

ASSETS = Path(__file__).resolve().parents[1] / "assets"


def tuan():
    spec = Person("tuan", "#47393c", "#b97551", "#845044", "#e6bb76", "#465b67", "shirt")
    image = Image.new("RGBA", (80, 40))
    for frame in range(2):
        pose = draw_person(spec, "down", frame)
        draw = ImageDraw.Draw(pose)
        draw.line((17, 20, 23, 26), fill="#f0c182", width=2)
        draw.polygon([(22, 23), (28, 22), (30, 28), (24, 29)], fill="#648b82", outline="#29353b")
        draw.line((24, 24, 28, 24), fill="#b6c7a3")
        image.paste(pose, (40 * frame, 0))
    return image


def photo():
    image = Image.new("RGBA", (120, 72))
    draw = ImageDraw.Draw(image)
    draw.polygon([(3, 8), (111, 4), (118, 59), (10, 67)], fill="#5b4b43")
    draw.polygon([(2, 5), (112, 3), (116, 59), (7, 66)], fill="#d4bc8d", outline="#75664d")
    draw.rectangle((12, 11, 105, 51), fill="#7f926d", outline="#6c6853")
    draw.rectangle((13, 12, 104, 29), fill="#b8b28a")
    draw.polygon([(22, 24), (30, 14), (78, 14), (87, 24)], fill="#966450", outline="#684f42")
    for y in (17, 20, 23):
        draw.line((30, y, 80, y), fill="#ae7a58")
    draw.rectangle((24, 25, 84, 39), fill="#b69369", outline="#796952")
    for x in (30, 45, 62, 75):
        draw.rectangle((x, 27, x + 6, 34), fill="#627a69", outline="#6a6552")
    draw.polygon([(51, 39), (66, 39), (70, 51), (43, 51)], fill="#a49b72")
    draw.line((47, 47, 62, 47), fill="#e8d5a2")
    draw.line((45, 50, 64, 50), fill="#ead7a2")
    for x, y, tone in ((34, 43, "#c78f68"), (72, 43, "#82947a"), (84, 46, "#ab7658")):
        draw.ellipse((x, y - 5, x + 4, y - 1), fill="#d4a477", outline="#6f604e")
        draw.polygon([(x - 1, y), (x + 5, y), (x + 6, y + 5), (x - 2, y + 5)], fill=tone)
    draw.line((14, 56, 53, 55), fill="#9c7e5e")
    draw.line((15, 59, 42, 58), fill="#ad8a5c")
    return image


def letter():
    image = Image.new("RGBA", (120, 72))
    draw = ImageDraw.Draw(image)
    draw.polygon([(7, 15), (106, 9), (114, 60), (16, 66)], fill="#6e5845")
    draw.polygon([(3, 12), (105, 5), (111, 58), (12, 63)], fill="#c6a676", outline="#826344")
    draw.polygon([(8, 10), (97, 5), (102, 51), (19, 56)], fill="#e8d0a2", outline="#9e7954")
    draw.line((12, 15, 96, 10), fill="#f4dfb2")
    for x, y, width in ((21, 24, 32), (28, 32, 55), (24, 39, 62), (34, 47, 39)):
        draw.line((x, y, x + width, y - 3), fill="#b09670")
        for offset in range(2, width, 7):
            draw.line((x + offset, y - offset // 18 - 1, x + offset + 2, y - offset // 18 - 3),
                      fill="#817659")
    draw.ellipse((89, 40, 104, 55), fill="#9f674f", outline="#7f523f")
    draw.arc((91, 42, 101, 52), 40, 310, fill="#c99167")
    return image


if __name__ == "__main__":
    tuan().save(ASSETS / "characters" / "cast" / "tuan_story.png")
    output = ASSETS / "items"
    photo().save(output / "story_photo.png")
    letter().save(output / "story_letter.png")
