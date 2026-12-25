"""Author the seven Phase 9 areas and emit playable Region JSON."""

import json
from collections import defaultdict
from pathlib import Path
from random import Random


AREA_DIR = Path(__file__).resolve().parents[1] / "data" / "areas"
# Shelter anchors, with short walks defined in daily_routines.json.
GUIDES = {
	"truong_hoc": ("NPC_CoDiep", "Cô Điệp", [752, 600],
		"Ngày trước cô dạy lớp Một ở đây. Mấy vạch phấn trong ảnh là trò ô ăn quan, ngay dưới mái ngói sân chờ.",
		"Tìm chòi Bàu Sen thì theo đường phía tây trường, qua cổng bắc rồi rẽ phải."),
	"trung_tam": ("NPC_AnhKhoa", "Anh Khoa", [1296, 456],
		"Anh nhận sửa dây đèn cho sân chung. Bà giữ ảnh hay ngồi ở góc cà phê phía tây Bưu điện.",
		"Về phố cứ đi lên Hẻm Hoa Giấy, nhìn dãy chậu cây là nhận ra."),
	"ben_xe": ("NPC_ChiVan", "Chị Vân", [1032, 368],
		"Chị trực quầy gửi hàng. Phong thư nằm dưới cuốn sổ chuyến cuối, người nhận thường bán lá ở cầu gỗ.",
		"Qua lối phía bắc bến là chợ. Đi tiếp qua cổng trái cây sẽ ra bờ sông."),
	"canh_dong": ("NPC_BacNam", "Bác Năm", [632, 576],
		"Chòi bác chỉ có mái thấp. Hồi hội làng, bác chở nếp từ đây xuống trường, sân ấy mới có dãy mái dài.",
		"Đi về phía đông qua Xóm Vườn là tới bờ kè."),
	"ngoai_o": ("NPC_ChiLua", "Chị Lụa", [888, 632],
		"Chị bó lá chuối giao cho quầy xôi. Tấm ảnh bà gửi chị kẹp dưới tấm bảng ở quầy lá, cạnh đầu Xóm Vườn.",
		"Qua cầu về phía tây là đồng Bàu Sen. Từ chòi nhìn về nam sẽ thấy đường xuống trường."),
	"bo_song": ("NPC_ChuLoc", "Chú Lộc", [880, 512],
		"Chú vẫn vá lưới ở đây. Ván cầu có khe, khác hẳn nền gạch trong tấm ảnh.",
		"Người bán lá qua đây mỗi sáng. Hết buổi cô ấy về đầu Xóm Vườn phía tây."),
}
PAVING = (6, 2, 3)
ALLEY = (6, 3, 3)
COBBLES = (5, 6, 2)
TOWN_COBBLE = (8, 0, 0)
TOWN_BRICK = (8, 3, 0)
TOWN_EARTH = (8, 9, 0)
TOWN_GRASS = (8, 0, 1)
TOWN_CONCRETE = (8, 3, 1)


def rectangle(x, y, width, height):
	return ((col, row) for row in range(y, y + height) for col in range(x, x + width))


def center(x, y):
	return [32 * x + 16, 32 * y + 16]


class Region:
	def __init__(self, name, width, height, landmark):
		self.name = name
		self.width = width
		self.height = height
		self.landmark = landmark
		self.cells = {name: {} for name in ("Ground", "Roads", "Buildings", "Foreground", "Props")}
		self.decorations = defaultdict(list)
		self.driving = {}
		self.markers = {}
		rng = Random(name)
		for x, y in rectangle(0, 0, width, height):
			if rng.randrange(13) < 3:
				self.cells["Ground"][x, y] = rng.choice(((0, 1, 0), (0, 1, 6), (0, 0, 3)))

	def place(self, layer, tile, *cells):
		for x, y in cells:
			if not (0 <= x < self.width and 0 <= y < self.height):
				raise ValueError(f"{self.name}: bad tile position {(x, y)}")
			self.cells[layer][x, y] = tile

	def ground(self, x, y, w, h, tile):
		self.place("Ground", tile, *rectangle(x, y, w, h))

	def garden(self, x, y, width, height):
		rng = Random((x * 137 + y) * width)
		for col, row in rectangle(x, y, width, height):
			x_ratio = 2 * (col - x + 0.5) / width - 1
			y_ratio = 2 * (row - y + 0.5) / height - 1
			if x_ratio ** 2 + y_ratio ** 2 < rng.uniform(0.78, 1.25):
				self.place("Ground", rng.choice(((0, 0, 6), (0, 0, 3), (0, 1, 3))), (col, row))

	def path(self, x, y, w, h, tile=PAVING):
		self.place("Roads", tile, *rectangle(x, y, w, h))

	def street(self, x, y, length, vertical=False):
		if vertical:
			self.path(x, y, 4, length)
			lanes = rectangle(x + 1, y, 2, length)
		else:
			self.path(x, y, length, 4)
			lanes = rectangle(x, y + 1, length, 2)
		for cell in lanes:
			self.driving[cell] = "vertical" if vertical else "horizontal"

	def crossing(self, x, y, vertical=False):
		for cell in ([(x, y), (x + 1, y)] if vertical else [(x, y), (x, y + 1)]):
			self.driving[cell] = "cross_v" if vertical else "cross_h"

	def structure(self, x, y, source, first_col, first_row, w, h, layer="Buildings"):
		for dx, dy in rectangle(0, 0, w, h):
			self.place(layer, (source, first_col + dx, first_row + dy), (x + dx, y + dy))

	def street_houses(self, *houses):
		for x, y, facade in houses:
			self.structure(x, y, 3, (facade % 3) * 3, (facade // 3) * 3, 3, 3)

	def townhouse(self, x, y, facade):
		self.structure(x, y, 8, facade * 3, 6, 3, 3)

	def trees(self, *cells):
		for index, (x, y) in enumerate(cells):
			self.place("Props", (4, 0, int(index % 4 == 2)), (x, y))
			self.decorations["leaves"].append([x * 32 + 16, y * 32 + 4])
			if index % 3 == 0:
				self.decorations["perches"].append([x * 32 + 8, y * 32 - 3])

	def lamps(self, *cells):
		self.place("Props", (3, 4, 10), *cells)
		self.decorations["lights"].extend([x * 32 + 16, y * 32 + 5] for x, y in cells)

	def sign(self, text, x, y):
		self.decorations["signs"].append({"text": text, "position": center(x, y)})

	def puddles(self, *cells):
		self.decorations["puddles"].extend(center(x, y) for x, y in cells)

	def pet(self, kind, *cells):
		self.decorations["pets"].append({"kind": kind, "route": [center(x, y) for x, y in cells]})

	def save(self):
		for (x, y), style in self.driving.items():
			if style.startswith("cross_"):
				tile = (6, 5 if style == "cross_v" else 4, 2)
			elif (x if style == "horizontal" else y) % 4 == 0:
				tile = (6, 2 if style == "horizontal" else 3, 2)
			else:
				tile = (6, (x * 3 + y) % 2, 2)
			self.cells["Roads"][x, y] = tile
		for x, y in tuple(self.cells["Roads"]):
			if (x, y) in self.driving or self.cells["Roads"][x, y] != PAVING:
				continue
			neighbors = ((x, y - 1), (x + 1, y), (x, y + 1), (x - 1, y))
			mask = sum(1 << index for index, neighbor in enumerate(neighbors) if neighbor in self.driving)
			if mask:
				self.cells["Roads"][x, y] = (6, mask % 8, mask // 8)

		layers = {name: [] for name in self.cells}
		layers["Ground"].append({
			"type": "rect", "position": [0, 0], "size": [self.width, self.height],
			"source_id": 0, "atlas_coords": [0, 0],
		})
		for layer, cells in self.cells.items():
			groups = defaultdict(list)
			for (x, y), tile in sorted(cells.items(), key=lambda entry: (entry[0][1], entry[0][0])):
				groups[tile].append([x, y])
			for (source, col, row), positions in groups.items():
				layers[layer].append({
					"type": "cells", "source_id": source, "atlas_coords": [col, row], "cells": positions,
				})
		npcs = []
		if self.name == "cong_vien":
			self.markers["BacTuSpawn"] = [752, 232]
			npcs.append({"id": "NPC_BacTu", "marker": "BacTuSpawn"})
		if self.name in GUIDES:
			actor, name, point, *lines = GUIDES[self.name]
			npcs.append({"id": actor, "scene_path": "res://scenes/interactables/market_vendor.tscn",
				"position": point, "display_name": name, "dialogue_lines": lines})
		document = {
			"id": self.name, "map_size": {"width": self.width, "height": self.height},
			"layers": layers, "markers": self.markers, "default_entrance": "landmark",
			"entrances": {"landmark": {"position": center(*self.landmark), "direction": "down"}},
			"boundaries": {"thickness": 32, "top": True, "bottom": True, "left": True, "right": True},
			"npcs": npcs, "decorations": dict(self.decorations),
		}
		# Keep each placement on one line to match the existing Region files.
		parts = ['{', f'  "id": "{self.name}",', f'  "map_size": {json.dumps(document["map_size"])},', '  "layers": {']
		for index, (layer, placements) in enumerate(layers.items()):
			parts.append(f'    "{layer}": [')
			parts.append(",\n".join("      " + json.dumps(item) for item in placements))
			parts.append("    ]" + ("," if index < len(layers) - 1 else ""))
		parts.append("  },")
		remaining = {k: v for k, v in document.items() if k not in ("id", "map_size", "layers")}
		parts.append(json.dumps(remaining, indent=2, ensure_ascii=False)[2:])
		(AREA_DIR / f"{self.name}.json").write_text("\n".join(parts) + "\n", encoding="utf-8")


def school():
	area = Region("truong_hoc", 34, 32, (27, 19))
	area.garden(0, 12, 9, 10)
	area.garden(3, 24, 14, 8)
	area.garden(23, 24, 10, 7)
	area.street(3, 6, 31)
	area.street(9, 0, 8, vertical=True)
	area.street(19, 8, 24, vertical=True)
	area.crossing(19, 7)
	area.path(22, 18, 10, 2)
	area.path(24, 19, 8, 10, COBBLES)
	area.structure(25, 22, 7, 0, 5, 6, 4, "Roads")
	area.path(6, 10, 2, 4, ALLEY)
	area.path(6, 14, 9, 2, ALLEY)
	area.path(13, 15, 2, 8, ALLEY)
	area.path(12, 24, 7, 2, ALLEY)
	area.structure(25, 14, 7, 0, 1, 4, 3)
	area.structure(29, 15, 3, 0, 0, 3, 3)
	area.place("Props", (5, 0, 2), (24, 17))
	area.place("Props", (5, 2, 2), (30, 17))
	area.place("Props", (7, 4, 4), (28, 18), (31, 18), (25, 28), (30, 28))
	area.place("Props", (5, 2, 0), (25, 20), (30, 20))
	area.street_houses((4, 11, 2), (7, 16, 0), (11, 21, 4), (8, 24, 1))
	area.trees((2, 4), (13, 4), (26, 5), (3, 14), (4, 17), (6, 21), (2, 27), (5, 26), (15, 27), (23, 24), (32, 21), (32, 29))
	area.lamps((15, 5), (28, 10), (18, 18), (24, 28))
	area.sign("TRƯỜNG TIỂU HỌC HOA SEN", 27, 17)
	area.sign("SÂN THỂ DỤC", 27, 23)
	area.townhouse(4, 11, 0)
	area.path(22, 18, 10, 2, TOWN_BRICK)
	area.place("Props", (8, 4, 4), (23, 20))
	area.place("Props", (8, 11, 5), (26, 19), (27, 19))
	area.place("Props", (8, 8, 5), (22, 17), (24, 19))
	area.sign("SÂN CHỜ PHỤ HUYNH", 23, 19)
	area.puddles((17, 9), (23, 18), (29, 28))
	return area


def park():
	area = Region("cong_vien", 34, 24, (15, 12))
	area.markers["LostCatSpawn"] = [208, 400]
	cat_route = [(332, 400), (418, 426), (546, 438), (646, 475), (688, 544),
	             (644, 600), (487, 613), (336, 612), (208, 600), (208, 518)]
	for index, point in enumerate(cat_route, 1):
		area.markers[f"LostCatPath{index:02d}"] = list(point)
	area.garden(2, 3, 14, 9)
	area.garden(1, 16, 12, 8)
	area.garden(22, 1, 12, 10)
	area.garden(24, 14, 10, 10)
	area.path(19, 0, 4, 12)
	area.street(21, 10, 13)
	area.path(5, 10, 18, 3, COBBLES)
	area.path(5, 10, 2, 9, COBBLES)
	area.path(6, 18, 7, 2, COBBLES)
	area.path(12, 18, 9, 2, COBBLES)
	area.path(20, 11, 2, 8, COBBLES)
	area.path(11, 8, 8, 8, COBBLES)
	area.path(14, 6, 6, 3, COBBLES)
	area.path(16, 4, 4, 3, COBBLES)
	area.path(21, 16, 7, 2, COBBLES)
	area.path(26, 15, 2, 6, COBBLES)
	area.path(26, 20, 5, 2, COBBLES)
	area.place("Props", (7, 5, 4), (30, 19))
	area.place("Props", (7, 3, 4), (15, 11))
	area.place("Props", (7, 4, 4), (11, 9), (18, 9), (10, 15), (18, 15), (14, 17), (22, 15), (13, 6), (17, 3), (24, 17), (29, 21))
	area.place("Props", (5, 2, 0), (7, 11), (7, 17), (16, 8), (12, 16), (22, 18))
	area.trees((3, 3), (5, 5), (11, 4), (9, 7), (25, 3), (27, 5), (30, 6), (29, 8), (3, 14), (8, 14), (4, 22), (17, 21), (25, 19), (32, 22))
	area.lamps((18, 4), (24, 9), (25, 14), (4, 18))
	area.sign("CÔNG VIÊN HOA SỨ", 21, 5)
	area.sign("ĐÀI PHUN NƯỚC", 14, 10)
	area.path(19, 0, 4, 5, TOWN_COBBLE)
	area.path(11, 9, 8, 3, TOWN_COBBLE)
	area.ground(22, 4, 4, 4, TOWN_GRASS)
	area.place("Props", (8, 8, 5), (14, 10), (17, 10), (21, 4))
	area.place("Props", (8, 5, 4), (13, 10))
	area.pet("dog", (6, 16), (6, 19), (13, 19), (18, 19))
	area.puddles((6, 12), (13, 11), (20, 18))
	return area


def center_district():
	area = Region("trung_tam", 48, 26, (28, 17))
	area.garden(1, 15, 11, 10)
	area.garden(25, 0, 15, 5)
	area.garden(37, 20, 11, 6)
	area.street(5, 0, 12, vertical=True)
	area.street(0, 10, 32)
	area.street(29, 11, 5, vertical=True)
	area.street(30, 13, 16)
	area.street(43, 12, 4, vertical=True)
	area.street(44, 11, 4)
	area.crossing(18, 11)
	area.crossing(34, 14)
	area.path(18, 14, 18, 7, COBBLES)
	area.path(29, 5, 3, 5, ALLEY)
	area.path(9, 8, 13, 2, ALLEY)
	area.path(33, 8, 14, 2, ALLEY)
	area.path(36, 15, 11, 2, ALLEY)
	area.path(8, 16, 3, 6, ALLEY)
	area.path(8, 21, 10, 1, ALLEY)
	area.street_houses((1, 5, 4), (9, 5, 2), (13, 4, 5), (19, 3, 1), (23, 4, 3), (32, 5, 4), (38, 6, 0), (42, 6, 2), (10, 18, 0), (14, 20, 2), (37, 18, 3), (41, 19, 1))
	area.structure(25, 20, 7, 4, 1, 4, 2)
	area.place("Props", (7, 3, 4), (28, 16))
	area.place("Props", (1, 2, 3), (20, 19), (22, 19), (32, 19), (34, 19))
	area.place("Props", (1, 0, 3), (20, 18), (21, 19), (32, 18), (35, 19))
	area.place("Props", (1, 5, 3), (10, 16), (11, 17), (38, 17), (40, 17))
	area.place("Props", (7, 4, 4), (24, 16), (30, 16), (21, 8), (33, 17))
	area.trees((2, 15), (6, 18), (12, 2), (17, 7), (30, 3), (37, 4), (45, 4), (20, 22), (30, 22), (46, 23))
	area.lamps((3, 9), (14, 9), (27, 8), (41, 10), (46, 15), (18, 18))
	area.sign("QUẢNG TRƯỜNG BƯU ĐIỆN", 27, 16)
	area.sign("CÀ PHÊ VỈA HÈ", 23, 18)
	area.sign("BẾN XE →", 47, 15)
	area.townhouse(38, 6, 2)
	area.townhouse(36, 10, 2)
	area.townhouse(39, 10, 1)
	area.path(34, 13, 9, 1, TOWN_BRICK)
	area.place("Foreground", (8, 6, 3), (36, 12))
	area.place("Foreground", (8, 7, 3), (37, 12))
	area.place("Foreground", (8, 8, 3), (38, 12))
	area.sign("HIỆU SÁCH", 37, 12)
	area.sign("SỬA ĐIỆN", 40, 12)
	area.place("Props", (8, 9, 6), (42, 13), (28, 10))
	area.place("Props", (8, 10, 6), (35, 12), (42, 11))
	area.place("Props", (8, 11, 6), (33, 12), (35, 10))
	area.path(23, 15, 9, 5, TOWN_BRICK)
	area.path(34, 0, 2, 4, TOWN_COBBLE)
	area.path(34, 3, 4, 2, TOWN_COBBLE)
	area.path(36, 5, 2, 4, TOWN_COBBLE)
	area.sign("HẺM HOA GIẤY ↑", 36, 3)
	area.place("Props", (8, 0, 4), (23, 18), (31, 18))
	area.place("Props", (8, 1, 4), (23, 19), (31, 19))
	area.place("Props", (8, 3, 4), (23, 16), (31, 16))
	area.puddles((17, 13), (26, 16), (37, 14))
	area.decorations["lanes"].append([
		[-400, 400], [950, 400], [976, 425], [976, 477], [1002, 496],
		[1401, 496], [1424, 475], [1424, 448], [1445, 430], [2690, 430],
	])
	return area


def bus_station():
	area = Region("ben_xe", 48, 33, (28, 17))
	area.garden(2, 4, 17, 10)
	area.garden(17, 2, 18, 8)
	area.garden(1, 24, 16, 9)
	area.garden(29, 28, 18, 5)
	area.street(0, 18, 37)
	area.path(36, 0, 4, 7)
	area.path(32, 5, 8, 2, TOWN_CONCRETE)
	area.path(32, 6, 4, 6, TOWN_COBBLE)
	area.path(15, 11, 24, 7, COBBLES)
	area.path(15, 22, 24, 6, PAVING)
	area.path(39, 15, 5, 12, (0, 4, 1))
	area.path(24, 7, 13, 4, (0, 4, 1))
	area.path(25, 7, 10, 1, (0, 4, 5))
	area.path(20, 23, 10, 1, (0, 4, 5))
	area.path(39, 20, 7, 2, PAVING)
	area.path(7, 14, 8, 2, ALLEY)
	area.path(8, 16, 2, 2, ALLEY)
	area.street_houses((5, 11, 1), (10, 11, 4), (7, 24, 2), (41, 7, 3))
	for x, y in ((18, 12), (26, 12), (33, 23)):
		area.structure(x, y, 7, 4, 1, 4, 2)
	for x, y in ((25, 8), (28, 9), (23, 24), (41, 20)):
		area.structure(x, y, 7, 0, 4, 3, 1, "Props")
	area.place("Props", (5, 2, 0), (17, 14), (24, 14), (31, 14), (30, 24), (36, 16))
	area.place("Props", (5, 1, 0), (21, 28), (22, 27), (40, 24))
	area.trees((3, 5), (6, 6), (12, 8), (19, 6), (22, 3), (29, 4), (32, 5), (41, 5), (44, 13), (4, 27), (8, 29), (15, 28), (29, 29), (41, 29), (44, 31))
	area.lamps((7, 17), (14, 17), (23, 10), (31, 18), (39, 23))
	area.sign("BẾN XE KHU PHỐ", 28, 11)
	area.sign("ĐIỂM ĐÓN KHÁCH", 21, 15)
	area.sign("LỐI ĐI CHỢ →", 34, 5)
	area.path(36, 0, 4, 6, TOWN_CONCRETE)
	area.path(32, 6, 4, 5, TOWN_COBBLE)
	area.path(32, 10, 7, 2, TOWN_COBBLE)
	area.townhouse(36, 7, 1)
	area.sign("TẠP HÓA BẾN XE", 37, 9)
	area.place("Props", (8, 3, 5), (37, 11), (38, 11))
	area.place("Props", (8, 9, 6), (40, 5), (31, 9))
	area.place("Props", (8, 10, 6), (35, 8), (39, 10))
	area.place("Props", (8, 11, 6), (35, 10), (40, 8))
	area.place("Props", (8, 5, 4), (24, 13))
	area.sign("GỬI HÀNG", 34, 9)
	area.puddles((15, 17), (28, 16), (39, 25))
	return area


def suburban_river(area):
	channel = set()
	for start, stop, top, bottom in (
		(2, 7, 0, 4), (7, 12, 2, 6), (12, 17, 3, 7), (17, 21, 4, 8),
		(21, 26, 6, 10), (26, 31, 4, 8), (31, 36, 3, 7),
		(36, 41, 2, 6), (41, 46, 0, 4),
	):
		channel.update(rectangle(start, top, stop - start, bottom - top))
	for x, y in channel:
		if y > 0 and (x, y - 1) not in channel:
			bank = (7, 3, 9)
		elif (x, y + 1) not in channel:
			bank = (7, 4, 9)
		elif (x - 1, y) not in channel:
			bank = (7, 4, 0)
		elif (x + 1, y) not in channel:
			bank = (7, 4, 10)
		else:
			bank = (7, 0, 0)
		area.place("Ground", bank, (x, y))
		area.cells["Roads"].pop((x, y), None)
	bridge = tuple(rectangle(22, 6, 2, 4))
	area.place("Ground", (7, 5, 9), *bridge)
	area.place("Roads", (7, 5, 9), *bridge)
	area.path(22, 3, 2, 3, TOWN_EARTH)
	area.path(22, 10, 2, 4, TOWN_EARTH)
	area.path(17, 10, 5, 2, TOWN_EARTH)
	area.sign("CẦU GỖ XÓM VƯỜN", 20, 11)


def suburban_fields(area):
	for x, y, w, h, ripe in ((2, 19, 6, 3, True), (2, 24, 7, 3, True), (10, 24, 6, 3, False),
							(23, 10, 3, 3, False), (6, 9, 4, 2, True)):
		area.ground(x - 1, y - 1, w + 2, h + 2, TOWN_EARTH)
		area.ground(x, y, w, h, (7, 6 if ripe else 7, 0))
	area.path(2, 22, 14, 2, TOWN_EARTH)
	area.path(8, 18, 2, 6, TOWN_EARTH)
	area.path(15, 21, 2, 3, TOWN_EARTH)
	area.ground(7, 12, 10, 3, TOWN_GRASS)
	area.sign("BỜ RUỘNG XÓM VƯỜN", 6, 23)
	area.pet("buffalo", (5, 22), (9, 22), (12, 23))
	area.pet("cow", (8, 12), (11, 12), (15, 12))
	area.pet("cow", (15, 14), (13, 14), (10, 13))
	area.pet("buffalo", (18, 12), (20, 12), (23, 12))


def suburbs():
	area = Region("ngoai_o", 48, 28, (30, 17))
	area.garden(0, 1, 17, 10)
	area.garden(25, 0, 21, 6)
	area.garden(22, 18, 13, 10)
	area.street(0, 15, 26)
	area.street(21, 13, 27)
	area.street(19, 15, 13, vertical=True)
	area.path(4, 10, 13, 2, ALLEY)
	area.path(15, 10, 2, 5, ALLEY)
	area.path(28, 17, 3, 7, ALLEY)
	area.path(30, 21, 12, 2, ALLEY)
	area.path(40, 16, 2, 5, ALLEY)
	area.path(25, 9, 12, 2, ALLEY)
	area.path(34, 10, 2, 3, ALLEY)
	area.street_houses((4, 6, 0), (11, 7, 1), (26, 9, 2), (32, 7, 0), (38, 7, 5), (10, 19, 4), (15, 18, 3), (32, 18, 3), (37, 21, 2), (43, 19, 1))
	area.place("Props", (7, 5, 4), (7, 20), (43, 23))
	area.place("Props", (1, 5, 5), (5, 12), (27, 19), (26, 21), (42, 22))
	area.place("Props", (3, 0, 6), (6, 8), (34, 20), (43, 21))
	area.trees((2, 7), (7, 8), (16, 8), (28, 8), (36, 9), (43, 6), (25, 22), (33, 24), (46, 25))
	area.lamps((9, 14), (17, 19), (26, 12), (38, 12), (24, 26))
	area.sign("XÓM VƯỜN", 29, 17)
	area.sign("ĐƯỜNG RA CÁNH ĐỒNG ←", 5, 13)
	area.townhouse(32, 18, 0)
	area.path(28, 17, 3, 6, TOWN_EARTH)
	area.ground(26, 23, 5, 4, TOWN_GRASS)
	area.place("Props", (8, 7, 5), (31, 19), (28, 23))
	area.place("Props", (8, 10, 5), (28, 20))
	area.place("Props", (8, 5, 4), (27, 17))
	area.pet("cat", (29, 20), (29, 22), (34, 22), (36, 22))
	suburban_fields(area)
	suburban_river(area)
	ancient_trees = ((19, 10), (5, 18), (17, 25), (41, 10))
	area.place("Props", (7, 0, 9), *ancient_trees)
	for x, y in ancient_trees:
		area.decorations["leaves"].append([32 * x + 16, 32 * y - 35])
		area.decorations["perches"].append([32 * x + 20, 32 * y - 42])
	rng = Random("ngoai_o wildflowers")
	meadow = set(rectangle(3, 9, 17, 6)) | set(rectangle(17, 8, 11, 6)) | set(rectangle(1, 17, 18, 11)) | set(rectangle(36, 8, 11, 5))
	for cell in sorted(meadow):
		if any(cell in area.cells[layer] for layer in ("Props", "Buildings", "Roads")):
			continue
		tile = area.cells["Ground"].get(cell)
		if tile is not None and tile[0] == 7:
			continue
		if rng.random() < 0.49:
			area.place("Props", rng.choice(((7, 6, 9), (7, 7, 9), (7, 7, 9), (7, 3, 10))), cell)
	area.puddles((16, 14), (25, 17), (33, 21))
	return area


def fields():
	area = Region("canh_dong", 34, 26, (22, 17))
	area.path(9, 13, 25, 4, ALLEY)
	area.path(9, 16, 4, 10, ALLEY)
	area.path(4, 9, 24, 2, (0, 2, 6))
	area.path(10, 10, 2, 5, (0, 2, 6))
	area.path(20, 16, 2, 8, (0, 2, 6))
	for x, y, w, h, ripe in ((2, 2, 9, 6, True), (13, 2, 12, 6, False), (27, 4, 5, 8, True), (2, 17, 6, 7, False), (14, 19, 5, 5, True), (23, 19, 9, 5, True)):
		area.ground(x - 1, y - 1, w + 2, h + 2, (0, 3, 6))
		area.ground(x, y, w, h, (7, 6 if ripe else 7, 0))
	area.place("Props", (7, 5, 4), (21, 17), (26, 10))
	area.place("Props", (2, 5, 1), (22, 18), (25, 11))
	area.place("Props", (2, 4, 1), (8, 12), (20, 18))
	area.trees((1, 10), (7, 11), (18, 11), (33, 11), (2, 25), (15, 25), (32, 25))
	area.lamps((12, 21), (22, 15), (31, 12))
	area.sign("CÁNH ĐỒNG BÀU SEN", 22, 16)
	area.sign("LỐI RA TRƯỜNG HỌC ↓", 11, 22)
	area.path(9, 18, 4, 8, TOWN_EARTH)
	area.path(28, 13, 6, 4, TOWN_EARTH)
	area.path(20, 16, 5, 3, TOWN_EARTH)
	area.place("Props", (8, 10, 5), (20, 17), (24, 17))
	area.place("Props", (8, 0, 5), (23, 18))
	area.sign("CHÒI NÔNG CỤ", 21, 16)
	area.puddles((11, 18), (23, 15))
	return area


def riverside():
	area = Region("bo_song", 48, 25, (28, 15))
	area.garden(0, 1, 17, 10)
	area.garden(18, 2, 10, 12)
	area.garden(1, 17, 8, 8)
	area.street(0, 13, 20)
	area.path(8, 15, 4, 10)
	area.path(18, 13, 15, 4, COBBLES)
	area.path(23, 7, 3, 8, COBBLES)
	area.path(26, 16, 3, 5, COBBLES)
	area.path(13, 21, 15, 2, COBBLES)
	area.path(11, 20, 4, 2, COBBLES)
	area.path(5, 9, 16, 2, ALLEY)
	area.path(18, 10, 3, 3, ALLEY)
	for start, end, coast in ((0, 4, 28), (4, 8, 31), (8, 11, 34), (11, 18, 38), (18, 21, 35), (21, 25, 32)):
		area.ground(coast, start, 48 - coast, end - start, (7, 0, 0))
		area.ground(coast, start, 1, end - start, (7, 4, 0))
	area.path(28, 15, 15, 2, (7, 5, 0))
	area.ground(38, 15, 5, 2, (7, 5, 0))
	area.path(27, 14, 2, 3, COBBLES)
	area.street_houses((4, 5, 1), (9, 7, 0), (16, 6, 4))
	area.place("Props", (7, 5, 4), (25, 10), (22, 19))
	area.place("Props", (5, 2, 0), (26, 12), (31, 14), (24, 20), (34, 17), (36, 17))
	area.place("Props", (7, 4, 4), (21, 12), (22, 17), (24, 12), (29, 19))
	area.trees((3, 10), (10, 10), (14, 4), (21, 6), (26, 3), (29, 9), (5, 20), (17, 20), (26, 23), (30, 23))
	area.lamps((4, 12), (19, 12), (25, 13), (27, 18), (33, 14), (41, 16))
	area.sign("BỜ KÈ SÔNG NHỎ", 27, 14)
	area.sign("CẦU GỖ NGẮM SÔNG", 34, 14)
	area.path(8, 20, 4, 5, TOWN_COBBLE)
	area.path(25, 14, 3, 3, TOWN_BRICK)
	area.place("Props", (8, 9, 5), (24, 13), (31, 17), (33, 17))
	area.place("Props", (8, 2, 4), (25, 16))
	area.pet("dog", (15, 21), (18, 21), (22, 21), (25, 21))
	area.puddles((12, 17), (18, 21), (27, 19))
	return area


if __name__ == "__main__":
	for build in (school, park, center_district, bus_station, suburbs, fields, riverside):
		build().save()
