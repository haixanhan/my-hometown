extends Node2D

const MAP_BUILDER = preload("res://scripts/area_map_builder.gd")
const ATLAS: Texture2D = preload("res://assets/tilesets/vietnam_world_dressing.png")
const TONE: Texture2D = preload("res://assets/tilesets/world_terrain_tone.png")
const TERRAIN: Texture2D = preload("res://assets/block/terrain.png")
const TERRAIN_INDEX: Texture2D = preload("res://assets/block/terrain_index.png")
const SURFACE_SHADER: Shader = preload("res://assets/tilesets/world_terrain_tone.gdshader")
const PLACEMENT_PATH := "res://data/world/outdoor_dressing.json"
const SIZE := Vector2(80, 56)
const MOTIFS := {
	"verge": 0, "dry-verge": 1, "fresh-verge": 2, "leaves": 3, "leaf-green": 4,
	"footstones": 5, "grass": 6, "oxalis": 7, "fern": 8, "ferns": 9,
	"flowers": 10, "rushes": 11, "stone-flat": 12, "rocks-two": 13,
	"stone-slope": 14, "stone-moss": 15, "tread": 16, "tread-earth": 17,
	"drain": 18, "tar": 19, "plaza-inlay": 20, "mosaic-slate": 21, "chalk": 22,
	"bay-1": 23, "bay-2": 24, "terracotta": 25, "stone-threshold": 26,
}
const MOTION := {"lilies": 27, "ripples": 30, "flags": 33}

var _animations: Dictionary[String, SpriteFrames] = {}


func configure(layout: RefCounted, ground: TileMapLayer, roads: TileMapLayer) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var surface := ShaderMaterial.new()
	surface.shader = SURFACE_SHADER
	surface.set_shader_parameter("terrain_tone", TONE)
	surface.set_shader_parameter("terrain_atlas", TERRAIN)
	surface.set_shader_parameter("terrain_index", TERRAIN_INDEX)
	surface.set_shader_parameter("origin_tile", Vector2(layout.cell_bounds.position))
	ground.material = surface
	roads.material = surface

	var data: Dictionary = MAP_BUILDER.load_area_data(PLACEMENT_PATH)
	for id: String in data:
		if not layout.has_region(id) or not data[id] is Array:
			continue
		var region := Node2D.new()
		region.name = id
		region.position = layout.pixel_origin(id)
		add_child(region)
		var placements: Array[Vector2i] = []
		var atlas_cells: PackedInt32Array = []
		for row: Variant in data[id]:
			if (
				not row is Array or row.size() != 3 or not row[0] is String
				or typeof(row[1]) not in [TYPE_INT, TYPE_FLOAT]
				or typeof(row[2]) not in [TYPE_INT, TYPE_FLOAT]
			):
				push_warning("Invalid outdoor dressing row in " + id)
				continue
			var point := Vector2i(int(row[1]), int(row[2]))
			if layout.region_at(region.position + Vector2(point)) != id:
				push_warning("Outdoor dressing outside its Region: " + id)
			elif MOTIFS.has(row[0]):
				placements.append(point)
				atlas_cells.append(MOTIFS[row[0]])
			elif MOTION.has(row[0]):
				_place_animation(region, row[0], point)
			else:
				push_warning("Unknown outdoor dressing motif: " + row[0])
		region.draw.connect(_draw_region.bind(region, placements, atlas_cells))


func _draw_region(region: Node2D, positions: Array[Vector2i], cells: PackedInt32Array) -> void:
	for i in positions.size():
		var anchor := Vector2(positions[i])
		region.draw_texture_rect_region(ATLAS, Rect2(anchor - SIZE * 0.5, SIZE), _atlas_rect(cells[i]))


func _place_animation(region: Node2D, id: String, point: Vector2i) -> void:
	if not _animations.has(id):
		var frames := SpriteFrames.new()
		frames.set_animation_speed(&"default", 3.4 if id == "flags" else 2.6)
		for index in 3:
			var texture := AtlasTexture.new()
			texture.atlas = ATLAS
			texture.region = _atlas_rect(MOTION[id] + index)
			texture.filter_clip = true
			frames.add_frame(&"default", texture)
		frames.add_frame(&"default", frames.get_frame_texture(&"default", 1))
		_animations[id] = frames
	var sprite := AnimatedSprite2D.new()
	sprite.position = point
	sprite.sprite_frames = _animations[id]
	var phase: int = posmod(point.x * 17 + point.y * 37, 13)
	region.add_child(sprite)
	sprite.play(&"default", 0.87 + 0.025 * phase)
	sprite.set_frame_and_progress(phase % 4, phase / 13.0)


func _atlas_rect(index: int) -> Rect2:
	@warning_ignore("integer_division")
	return Rect2(Vector2(index % 6, index / 6) * SIZE, SIZE)
