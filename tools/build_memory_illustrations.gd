extends SceneTree
## Pack the project's existing, HUD-free reference crops for legacy journeys.
const CROPS := [
	["assets/ui/menu_neighborhood.png", 0, 0, 640],
	["docs/screenshots/mid_autumn/before.png", 128, 75, 384],
	["docs/images/graphics-overhaul/cast-after-cat.png", 90, 78, 286],
	["docs/screenshots/quest_exploration/cho.png", 201, 83, 256],
	["docs/screenshots/fishing/pier.png", 256, 65, 376],
	["docs/screenshots/quest_exploration/NPC_ChiLua.png", 228, 77, 316],
	["docs/screenshots/quest_exploration/ben_xe.png", 134, 82, 256],
	["docs/screenshots/mid_autumn/rep_19_banquet.png", 55, 42, 528],
	["docs/screenshots/mid_autumn/f5_lantern_parade.png", 47, 42, 538],
	["docs/screenshots/mid_autumn/f5_group_photo.png", 40, 34, 560],
	["docs/screenshots/fishing/banquet.png", 55, 42, 528],
]


func _initialize() -> void:
	var sheet := Image.create_empty(320, 160 * CROPS.size(), false, Image.FORMAT_RGB8)
	for i in CROPS.size():
		var crop: Array = CROPS[i]
		var source := Image.new()
		if source.load_png_from_buffer(FileAccess.get_file_as_bytes("res://" + crop[0])) != OK:
			quit(1)
			return
		var tile := source.get_region(Rect2i(crop[1], crop[2], crop[3], int(crop[3] / 2)))
		tile.resize(320, 160, Image.INTERPOLATE_NEAREST)
		tile.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(tile, Rect2i(0, 0, 320, 160), Vector2i(0, i * 160))
	var texture := PortableCompressedTexture2D.new()
	texture.keep_compressed_buffer = true
	texture.create_from_image(sheet, PortableCompressedTexture2D.COMPRESSION_MODE_LOSSLESS)
	quit(ResourceSaver.save(texture, "res://assets/ui/memory_illustrations.res"))
