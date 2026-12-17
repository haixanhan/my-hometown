from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path

from PIL import Image, ImageDraw


ROOT = Path(__file__).resolve().parents[1]
FRAME_SIZE = 32
SHEET_COLUMNS = 4
SHEET_ROWS = 4


@dataclass(frozen=True)
class CharacterSpec:
	name: str
	output: str
	palette: dict[str, str]
	accessory: str


CHARACTERS: tuple[CharacterSpec, ...] = (
	CharacterSpec(
		"Player",
		"assets/characters/player/player.png",
		{
			"outline": "#263245",
			"skin": "#D99C78",
			"skin_shadow": "#A96E58",
			"hair": "#49382F",
			"hair_highlight": "#73523E",
			"cloth": "#FFF1D6",
			"cloth_shadow": "#D7C9A7",
			"accent": "#A95049",
			"accent_shadow": "#7C3A39",
			"pants": "#33435B",
			"pants_shadow": "#233044",
			"shoes": "#342F3A",
		},
		"bag",
	),
	CharacterSpec(
		"Co Lan",
		"assets/characters/co_lan/co_lan.png",
		{
			"outline": "#46332F",
			"skin": "#D5A17E",
			"skin_shadow": "#A8725C",
			"hair": "#3C2E2B",
			"hair_highlight": "#6B4A3C",
			"cloth": "#E7BE62",
			"cloth_shadow": "#B88D47",
			"accent": "#A44F43",
			"accent_shadow": "#773B38",
			"pants": "#684A3E",
			"pants_shadow": "#493732",
			"shoes": "#392F31",
		},
		"apron",
	),
	CharacterSpec(
		"Khach Hang",
		"assets/characters/khach_hang/khach_hang.png",
		{
			"outline": "#263844",
			"skin": "#D7A587",
			"skin_shadow": "#A97660",
			"hair": "#3A302E",
			"hair_highlight": "#5D4A3F",
			"cloth": "#357F82",
			"cloth_shadow": "#235D65",
			"accent": "#67A2A0",
			"accent_shadow": "#3C7777",
			"pants": "#46515C",
			"pants_shadow": "#303B45",
			"shoes": "#30363A",
		},
		"none",
	),
	CharacterSpec(
		"Co Hoa",
		"assets/characters/co_hoa/co_hoa_placeholder.png",
		{
			"outline": "#46332F",
			"skin": "#D5A17E",
			"skin_shadow": "#A8725C",
			"hair": "#3C2E2B",
			"hair_highlight": "#6B4A3C",
			"cloth": "#4F8580",
			"cloth_shadow": "#37645F",
			"accent": "#B96C4A",
			"accent_shadow": "#794536",
			"pants": "#46515C",
			"pants_shadow": "#303B45",
			"shoes": "#30363A",
		},
		"apron",
	),
)

DIRECTIONS: tuple[str, ...] = ("down", "left", "right", "up")


def rgb(spec: CharacterSpec, color_name: str) -> tuple[int, int, int]:
	color = spec.palette[color_name].lstrip("#")
	return tuple(int(color[index:index + 2], 16) for index in (0, 2, 4))


def rect(
	draw: ImageDraw.ImageDraw,
	spec: CharacterSpec,
	bounds: tuple[int, int, int, int],
	color_name: str,
) -> None:
	draw.rectangle(bounds, fill=rgb(spec, color_name))


def draw_head(
	draw: ImageDraw.ImageDraw,
	spec: CharacterSpec,
	direction: str,
) -> None:
	ink = "outline"
	if direction == "down":
		rect(draw, spec, (11, 3, 20, 11), ink)
		rect(draw, spec, (12, 4, 19, 11), "skin")
		rect(draw, spec, (11, 3, 20, 5), "hair")
		rect(draw, spec, (10, 5, 12, 9), "hair")
		rect(draw, spec, (19, 5, 21, 9), "hair")
		rect(draw, spec, (13, 4, 18, 4), "hair_highlight")
		rect(draw, spec, (13, 8, 13, 8), ink)
		rect(draw, spec, (18, 8, 18, 8), ink)
		rect(draw, spec, (15, 10, 16, 10), "skin_shadow")
	elif direction == "up":
		rect(draw, spec, (11, 3, 20, 11), ink)
		rect(draw, spec, (12, 4, 19, 10), "hair")
		rect(draw, spec, (11, 3, 20, 6), "hair")
		rect(draw, spec, (13, 4, 17, 4), "hair_highlight")
		if spec.accessory == "apron":
			rect(draw, spec, (20, 6, 22, 8), "hair")
			rect(draw, spec, (21, 5, 22, 6), "hair_highlight")
	elif direction in ("left", "right"):
		rect(draw, spec, (10, 3, 20, 11), ink)
		rect(draw, spec, (11, 4, 18, 10), "skin")
		rect(draw, spec, (10, 3, 20, 5), "hair")
		rect(draw, spec, (16, 5, 20, 9), "hair")
		rect(draw, spec, (11, 5, 13, 8), "hair")
		rect(draw, spec, (10, 7, 11, 8), "skin_shadow")
		rect(draw, spec, (12, 7, 12, 7), ink)
		rect(draw, spec, (13, 4, 17, 4), "hair_highlight")
	else:
		raise ValueError("draw_head expects down, left, or up direction")


def draw_legs(
	draw: ImageDraw.ImageDraw,
	spec: CharacterSpec,
	step: int,
) -> None:
	if step == 2:
		offsets = ((0, -1), (0, 1))
	elif step < 0:
		offsets = ((-1, 1), (1, -1))
	else:
		offsets = ((1, -1), (-1, 1))
	if step == 0:
		offsets = ((0, 0), (0, 0))

	for leg_index, base_x in enumerate((11, 17)):
		x_offset, y_offset = offsets[leg_index]
		x = base_x + x_offset
		y = 20 + y_offset
		rect(draw, spec, (x - 1, y - 1, x + 4, 25), "outline")
		rect(draw, spec, (x, y, x + 3, 24), "pants")
		rect(draw, spec, (x, min(y + 3, 23), x, 23), "pants_shadow")
		rect(draw, spec, (x - 1, 25, x + 4, 28), "outline")
		rect(draw, spec, (x, 26, x + 3, 27), "shoes")


def draw_arms(
	draw: ImageDraw.ImageDraw,
	spec: CharacterSpec,
	step: int,
) -> None:
	swing = 1 if step < 0 else -1 if step > 0 else 0
	for side, x in (("left", 8), ("right", 21)):
		y_offset = swing if side == "left" else -swing
		rect(draw, spec, (x, 13 + y_offset, x + 3, 19 + y_offset), "outline")
		rect(draw, spec, (x + 1, 14 + y_offset, x + 2, 17 + y_offset), "cloth")
		rect(draw, spec, (x + 1, 18 + y_offset, x + 2, 19 + y_offset), "skin")


def draw_torso(
	draw: ImageDraw.ImageDraw,
	spec: CharacterSpec,
	direction: str,
) -> None:
	if direction in ("down", "up"):
		rect(draw, spec, (10, 12, 21, 21), "outline")
		rect(draw, spec, (11, 12, 20, 20), "cloth")
		rect(draw, spec, (11, 18, 12, 20), "cloth_shadow")
		rect(draw, spec, (15, 11, 16, 12), "skin")
		if spec.accessory == "apron":
			rect(draw, spec, (12, 14, 19, 22), "accent_shadow")
			rect(draw, spec, (13, 14, 18, 21), "accent")
			rect(draw, spec, (14, 15, 14, 20), "cloth_shadow")
		elif spec.accessory == "bag":
			rect(draw, spec, (18, 12, 20, 19), "accent_shadow")
			rect(draw, spec, (19, 13, 21, 18), "accent")
			rect(draw, spec, (18, 12, 18, 17), "cloth_shadow")
	else:
		rect(draw, spec, (12, 12, 20, 21), "outline")
		rect(draw, spec, (13, 12, 19, 20), "cloth")
		rect(draw, spec, (13, 18, 14, 20), "cloth_shadow")
		rect(draw, spec, (15, 11, 17, 12), "skin")
		if spec.accessory == "apron":
			rect(draw, spec, (14, 14, 19, 22), "accent_shadow")
			rect(draw, spec, (15, 14, 18, 21), "accent")
		elif spec.accessory == "bag":
			rect(draw, spec, (9, 13, 12, 19), "accent_shadow")
			rect(draw, spec, (10, 14, 12, 18), "accent")

	if spec.accessory == "apron" and direction == "up":
		rect(draw, spec, (12, 14, 19, 17), "accent_shadow")
		rect(draw, spec, (13, 14, 18, 16), "accent")


def draw_accessory(
	draw: ImageDraw.ImageDraw,
	spec: CharacterSpec,
	direction: str,
) -> None:
	if spec.accessory != "bag":
		return
	if direction == "down":
		rect(draw, spec, (18, 12, 19, 17), "accent_shadow")
		rect(draw, spec, (17, 15, 18, 19), "accent")
	elif direction == "up":
		rect(draw, spec, (10, 13, 21, 20), "accent_shadow")
		rect(draw, spec, (11, 14, 20, 19), "accent")
		rect(draw, spec, (12, 14, 18, 14), "cloth_shadow")
	else:
		rect(draw, spec, (8, 13, 11, 19), "accent_shadow")
		rect(draw, spec, (9, 14, 11, 18), "accent")


def draw_character(
	spec: CharacterSpec,
	direction: str,
	column: int,
) -> Image.Image:
	frame = Image.new("RGBA", (FRAME_SIZE, FRAME_SIZE), (0, 0, 0, 0))
	step = -1 if column == 1 else 2 if column == 2 else 1 if column == 3 else 0
	draw = ImageDraw.Draw(frame)

	draw_legs(draw, spec, step)
	draw_arms(draw, spec, step)
	draw_torso(draw, spec, direction)
	draw_accessory(draw, spec, direction)
	draw_head(draw, spec, direction)

	if direction == "right":
		frame = frame.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
	return frame


def create_spritesheet(spec: CharacterSpec) -> Path:
	sheet = Image.new(
		"RGBA",
		(FRAME_SIZE * SHEET_COLUMNS, FRAME_SIZE * SHEET_ROWS),
		(0, 0, 0, 0),
	)
	for row, direction in enumerate(DIRECTIONS):
		for column in range(SHEET_COLUMNS):
			frame = draw_character(spec, direction, column)
			sheet.alpha_composite(
				frame,
				(column * FRAME_SIZE, row * FRAME_SIZE),
			)

	output_path = ROOT / spec.output
	output_path.parent.mkdir(parents=True, exist_ok=True)
	sheet.save(output_path, format="PNG", optimize=False)
	return output_path


def create_sprite_frames_resource(spec: CharacterSpec) -> Path:
	output_path = ROOT / spec.output
	resource_path = output_path.with_name(f"{output_path.stem}_frames.tres")
	res_path = output_path.relative_to(ROOT).as_posix()
	lines = [
		"[gd_resource type=\"SpriteFrames\" load_steps=18 format=3]",
		"",
		f'[ext_resource type="Texture2D" path="res://{res_path}" id="1_sheet"]',
		"",
	]

	for row in range(SHEET_ROWS):
		for column in range(SHEET_COLUMNS):
			lines.extend(
				(
					f'[sub_resource type="AtlasTexture" id="AtlasTexture_{row}_{column}"]',
					'atlas = ExtResource("1_sheet")',
					f"region = Rect2({column * FRAME_SIZE}, {row * FRAME_SIZE}, {FRAME_SIZE}, {FRAME_SIZE})",
					"",
				)
			)

	lines.extend(("[resource]", "animations = ["))
	animations: list[str] = []
	for row, direction in enumerate(DIRECTIONS):
		for animation_name, columns, speed in (
			(f"idle_{direction}", (0,), 1.0),
			(f"walk_{direction}", tuple(range(SHEET_COLUMNS)), 7.0),
		):
			frames = ", ".join(
				"{\n\"duration\": 1.0,\n"
				f"\"texture\": SubResource(\"AtlasTexture_{row}_{column}\")\n"
				"}"
				for column in columns
			)
			animations.append(
				"{\n"
				f"\"frames\": [{frames}],\n"
				"\"loop\": true,\n"
				f"\"name\": &\"{animation_name}\",\n"
				f"\"speed\": {speed:.1f}\n"
				"}"
			)

	lines.append(",\n".join(animations))
	lines.append("]")
	resource_path.parent.mkdir(parents=True, exist_ok=True)
	resource_path.write_text("\n".join(lines) + "\n", encoding="utf-8")
	return resource_path


def validate_spritesheet(path: Path) -> int:
	with Image.open(path) as image:
		if image.size != (128, 128):
			raise ValueError(f"{path}: expected 128x128, got {image.size}")
		if image.mode != "RGBA":
			raise ValueError(f"{path}: expected RGBA, got {image.mode}")

		alpha_values = set(image.getchannel("A").get_flattened_data())
		if not alpha_values.issubset({0, 255}):
			raise ValueError(f"{path}: found semi-transparent pixels")
		for row in range(SHEET_ROWS):
			for column in range(SHEET_COLUMNS):
				frame = image.crop((
					column * FRAME_SIZE,
					row * FRAME_SIZE,
					(column + 1) * FRAME_SIZE,
					(row + 1) * FRAME_SIZE,
				))
				bounds = frame.getchannel("A").getbbox()
				if bounds is None:
					raise ValueError(f"{path}: empty frame at row {row}, column {column}")
				height = bounds[3] - bounds[1]
				if not 24 <= height <= 28 or bounds[3] - 1 != 28:
					raise ValueError(
						f"{path}: frame row {row}, column {column} has "
						f"height {height} and bottom {bounds[3] - 1}"
					)
		colors = {
			pixel[:3]
			for pixel in image.get_flattened_data()
			if pixel[3] != 0
		}
		if len(colors) > 16:
			raise ValueError(f"{path}: {len(colors)} opaque colors exceeds 16")
		return len(colors)


def main() -> None:
	generated: list[tuple[Path, int, Path]] = []
	for spec in CHARACTERS:
		path = create_spritesheet(spec)
		opaque_colors = validate_spritesheet(path)
		frames_resource = create_sprite_frames_resource(spec)
		generated.append((path, opaque_colors, frames_resource))

	print("Generated character spritesheets and animation resources:")
	for path, opaque_colors, frames_resource in generated:
		print(f"- {path.relative_to(ROOT)}: 128x128 RGBA, 16 frames, {opaque_colors} colors")
		print(f"  {frames_resource.relative_to(ROOT)}: 8 animations")


if __name__ == "__main__":
	main()
