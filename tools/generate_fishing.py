"""Original 24 px sprites for the bamboo rod, creel, local fish and banquet."""
from pathlib import Path
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / 'assets' / 'items'
INK = '#302034'


def sprite():
    image = Image.new('RGBA', (24, 24))
    return image, ImageDraw.Draw(image)


def rod():
    image, d = sprite()
    d.line([(20, 4), (13, 6), (10, 10), (10, 16)], '#513840')
    d.line([(19, 4), (14, 6), (11, 10), (11, 16)], '#fff2cc')
    d.ellipse((8, 14, 13, 21), INK)
    d.rectangle((9, 15, 12, 18), '#f35034')
    d.rectangle((9, 18, 12, 19), '#fff5d9')
    d.point((10, 15), 'white')
    d.line((3, 20, 13, 8), INK, 6)
    d.line((12, 9, 20, 2), INK, 4)
    d.line((3, 20, 13, 8), '#c87638', 4)
    d.line((3, 19, 13, 7, 20, 2), '#ffe274', 2)
    for x, y in [(4, 19), (8, 14), (13, 8), (18, 4)]:
        d.line((x-1, y-1, x+1, y+1), '#64412b', 2)
    image.save(OUT / 'can_tre.png')


def fish(name, back, belly, fin, height):
    image, d = sprite()
    d.polygon([(15, 12), (22, 7), (21, 13), (22, 18), (15, 15)], fin, INK)
    d.polygon([(6, 11), (9, 7-height), (16, 7-height), (15, 12)], fin, INK)
    d.ellipse((1, 10-height, 18, 16+height), back, INK)
    d.arc((2, 10-height, 17, 15+height), 5, 170, belly, width=2)
    d.arc((4, 11-height, 16, 16+height), 210, 300, '#fff2ca')
    for x in range(8, 16, 3):
        d.line((x, 11, x+1, 12), belly)
        d.point((x+2, 13), INK)
    d.ellipse((3, 10, 6, 13), INK)
    d.point((4, 11), 'white')
    d.polygon([(7, 14), (12, 14), (10, 18+height)], fin, INK)
    image.save(OUT / (name + '.png'))


def creel():
    image, d = sprite()
    d.arc((4, 1, 19, 21), 180, 360, INK, 3)
    d.arc((5, 2, 18, 21), 180, 360, '#e59946')
    d.rounded_rectangle((2, 8, 21, 22), 5, '#9e5028', INK)
    for i in range(4):
        for j in range(4):
            x, y = 4 + j*4 + i%2, 11 + i*3
            d.rectangle((x, y, x+2, y+1), '#f6c765' if j < 3 else '#cd7839')
    d.ellipse((3, 6, 20, 11), INK)
    d.ellipse((4, 7, 19, 10), '#633529', '#ffdb88')
    image.save(OUT / 'gio_ca.png')


def meal():
    image, d = sprite()
    d.ellipse((0, 6, 23, 19), '#90b5bf', INK)
    d.ellipse((1, 6, 22, 17), '#fff3cc')
    for x in (5, 9, 14, 17):
        d.ellipse((x, 7, x+3, 15), '#729341')
    d.polygon([(13, 12), (20, 8), (19, 12), (20, 15)], '#da7a21', '#643424')
    d.ellipse((3, 9, 16, 15), '#ee9328', '#863320')
    for x in (7, 10, 13):
        d.line((x, 10, x+1, 13), '#ffdd69')
    d.point((5, 11), INK)
    image.save(OUT / 'ca_chien.png')
    image, d = sprite()
    d.ellipse((4, 17, 20, 22), INK)
    d.rounded_rectangle((3, 6, 21, 20), 5, '#b7452e', INK)
    d.rectangle((8, 13, 16, 19), INK)
    d.rectangle((9, 16, 15, 18), '#ff6427')
    d.line((11, 16, 14, 16), '#ffdc57', 2)
    d.ellipse((1, 2, 23, 11), '#697578', INK, 2)
    d.ellipse((5, 4, 17, 8), '#fca82b', '#c65a21')
    d.line((9, 5, 12, 6), '#ffed9f')
    image.save(OUT / 'bep_than.png')


if __name__ == '__main__':
    rod()
    creel()
    meal()
    fish('ca_ro', '#689a87', '#ccdc95', '#dba746', 2)
    fish('ca_loc', '#46546a', '#a7c1b5', '#688293', 0)
    fish('ca_chep', '#ef8843', '#ffdf81', '#dd4c31', 3)
