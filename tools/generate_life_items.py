"""Draw 24 px food icons for the inventory and shop."""

from pathlib import Path

from PIL import Image, ImageDraw


DIRECTORY = Path(__file__).resolve().parents[1] / "assets" / "items"


def bread(wrapped):
	image = Image.new("RGBA", (24, 24))
	draw = ImageDraw.Draw(image)
	draw.ellipse((2, 17, 22, 21), fill="#26393265")
	draw.polygon([(2, 16), (3, 12), (6, 9), (16, 4), (20, 5), (22, 8),
	              (22, 11), (19, 15), (8, 20), (4, 19)], fill="#c48442", outline="#634536")
	draw.polygon([(3, 14), (7, 10), (16, 5), (19, 5), (21, 7),
	              (18, 11), (8, 17), (4, 17)], fill="#eab366")
	draw.line((5, 13, 9, 10, 16, 6), fill="#f9d28e")
	for x, y in ((8, 11), (12, 9), (16, 7)):
		draw.line((x, y, x + 3, y + 2), fill="#925735", width=2)
		draw.line((x, y, x + 2, y + 1), fill="#f8d299")
	draw.line((7, 18, 16, 14, 20, 11), fill="#aa643c")
	if wrapped:
		draw.polygon([(3, 14), (10, 10), (15, 16), (8, 21), (4, 19)],
		             fill="#dec29c", outline="#86634d")
		draw.line((4, 15, 10, 12, 13, 16), fill="#f7dcaf")
		draw.line((6, 13, 10, 19), fill="#a85347", width=2)
		draw.line((8, 12, 7, 11, 6, 12, 8, 14, 10, 13, 10, 11, 8, 12), fill="#a85347")
	return image


def fish_sauce():
	image = Image.new("RGBA", (24, 24))
	draw = ImageDraw.Draw(image)
	draw.ellipse((5, 19, 18, 22), fill="#26393270")
	draw.polygon([(9, 4), (14, 4), (14, 8), (17, 12), (17, 19), (15, 21),
	              (8, 21), (6, 19), (6, 12), (9, 8)], fill="#9c562f", outline="#4b3938")
	draw.polygon([(8, 11), (10, 8), (13, 8), (16, 12), (15, 19),
	              (8, 19)], fill="#ce8b44")
	draw.line((9, 10, 8, 12, 8, 19), fill="#f0bb6e")
	draw.line((15, 13, 15, 18, 13, 20, 9, 20), fill="#713e33")
	draw.rectangle((8, 2, 15, 6), fill="#a54e43", outline="#563a3e")
	draw.line((9, 3, 14, 3), fill="#e49c73")
	draw.rectangle((7, 12, 16, 17), fill="#f1d886")
	draw.line((8, 12, 15, 12), fill="#c25f46")
	draw.polygon([(9, 15), (11, 14), (13, 15), (14, 14), (14, 16),
	              (13, 15), (11, 16)], fill="#56716c")
	draw.point((10, 15), fill="#fff0ae")
	return image


def drink(cane):
	image = Image.new("RGBA", (24, 24))
	draw = ImageDraw.Draw(image)
	draw.ellipse((4, 19, 19, 22), fill="#26393265")
	dark, liquid, bright = ("#829352", "#cdd485", "#f0e9aa") if cane else ("#915940", "#cf914c", "#ddad6f")
	draw.line((14, 13, 15, 4, 19, 2), fill="#b0c78c" if cane else "#d18c60", width=2)
	draw.polygon([(5, 7), (18, 7), (17, 18), (15, 21), (8, 21), (6, 18)],
	             fill=liquid, outline="#455951")
	draw.polygon([(7, 13), (17, 12), (16, 18), (14, 20), (9, 20)], fill=dark)
	draw.line((7, 9, 8, 17), fill=bright)
	draw.line((16, 9, 15, 18), fill="#e6ccc0")
	for x, y in ((8, 10), (12, 9), (11, 13)):
		draw.polygon([(x, y), (x + 3, y), (x + 4, y + 2), (x + 1, y + 2)],
		             fill="#e9e5c7", outline="#b3b8a2")
	draw.arc((5, 5, 18, 10), 0, 355, fill="#cddacf")
	return image


def bao():
	image = Image.new("RGBA", (24, 24))
	draw = ImageDraw.Draw(image)
	draw.ellipse((2, 18, 21, 22), fill="#233b3b75")
	draw.polygon([(3, 17), (3, 13), (6, 8), (11, 5), (14, 5), (18, 8),
	              (21, 13), (21, 17), (18, 20), (6, 20)], fill="#eecea6", outline="#735c52")
	draw.arc((5, 7, 19, 19), 192, 346, fill="#fff3cf", width=2)
	draw.line((8, 9, 10, 10, 12, 8, 15, 10, 17, 9), fill="#c9a180")
	draw.line((5, 17, 8, 19, 17, 19, 19, 17), fill="#dbb086")
	draw.line((8, 2, 9, 4), fill="#eee6ca")
	return image


def mooncake():
	image = Image.new("RGBA", (24, 24))
	draw = ImageDraw.Draw(image)
	draw.ellipse((2, 18, 21, 22), fill="#233b3b75")
	draw.rounded_rectangle((3, 6, 21, 20), radius=4, fill="#9e5e40", outline="#65463c")
	draw.rounded_rectangle((3, 4, 21, 16), radius=4, fill="#d79453", outline="#754a37")
	for x in (6, 9, 12, 15, 18):
		draw.line((x, 16, x, 19), fill="#bd7a48")
	draw.rounded_rectangle((6, 6, 18, 14), radius=3, outline="#edb978")
	draw.polygon([(12, 7), (14, 9), (16, 10), (13, 11), (12, 13), (11, 11),
	              (8, 10), (10, 9)], fill="#a15c3c")
	draw.point((12, 10), fill="#ffe0a1")
	return image


if __name__ == "__main__":
	bread(False).save(DIRECTORY / "banh_mi.png")
	bread(True).save(DIRECTORY / "goi_banh_mi.png")
	fish_sauce().save(DIRECTORY / "nuoc_mam.png")
	drink(False).save(DIRECTORY / "tra_da.png")
	drink(True).save(DIRECTORY / "nuoc_mia.png")
	bao().save(DIRECTORY / "banh_bao.png")
	mooncake().save(DIRECTORY / "banh_trung_thu.png")
