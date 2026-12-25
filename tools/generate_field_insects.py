"""Generate small butterfly and dragonfly sprite atlas for field/outskirts regions."""
from PIL import Image

OUT = "assets/characters/field_insects.png"
W, H = 48, 16
img = Image.new("RGBA", (W, H), (0, 0, 0, 0))

# Butterfly: 2 frames per side, 8x6 px each
# Frame 0: wings open, Frame 1: wings closed
butterfly_open = [
    (2, 2, (230, 120, 180, 255)), (3, 2, (230, 120, 180, 255)),
    (2, 3, (230, 120, 180, 255)), (3, 3, (230, 120, 180, 255)),
    (5, 2, (230, 120, 180, 255)), (6, 2, (230, 120, 180, 255)),
    (5, 3, (230, 120, 180, 255)), (6, 3, (230, 120, 180, 255)),
    (4, 2, (80, 40, 60, 255)), (4, 3, (80, 40, 60, 255)),
]
butterfly_closed = [
    (3, 2, (230, 120, 180, 255)), (4, 2, (230, 120, 180, 255)),
    (3, 3, (230, 120, 180, 255)), (4, 3, (230, 120, 180, 255)),
    (5, 2, (230, 120, 180, 255)), (5, 3, (230, 120, 180, 255)),
]
# Draw butterfly frame 0 at (0,0) offset 0
for x, y, c in butterfly_open:
    img.putpixel((x, y), c)
# Draw butterfly frame 1 at (12,0)
for x, y, c in butterfly_closed:
    img.putpixel((x + 12, y), c)

# Dragonfly: 2 frames, green-blue
dragonfly_open = [
    (2, 1, (60, 160, 180, 255)), (3, 1, (60, 160, 180, 255)),
    (4, 1, (60, 160, 180, 255)), (5, 1, (60, 160, 180, 255)),
    (6, 1, (60, 160, 180, 255)),
    (4, 2, (40, 100, 120, 255)), (4, 3, (40, 100, 120, 255)),
    (1, 0, (180, 220, 240, 180)), (2, 0, (180, 220, 240, 180)),
    (6, 0, (180, 220, 240, 180)), (7, 0, (180, 220, 240, 180)),
]
dragonfly_closed = [
    (2, 1, (60, 160, 180, 255)), (3, 1, (60, 160, 180, 255)),
    (4, 1, (60, 160, 180, 255)), (5, 1, (60, 160, 180, 255)),
    (6, 1, (60, 160, 180, 255)),
    (4, 2, (40, 100, 120, 255)), (4, 3, (40, 100, 120, 255)),
    (2, 0, (180, 220, 240, 120)), (3, 0, (180, 220, 240, 120)),
    (5, 0, (180, 220, 240, 120)), (6, 0, (180, 220, 240, 120)),
]
for x, y, c in dragonfly_open:
    img.putpixel((x + 24, y), c)
for x, y, c in dragonfly_closed:
    img.putpixel((x + 36, y), c)

img.save(OUT)
print("Generated", OUT)
