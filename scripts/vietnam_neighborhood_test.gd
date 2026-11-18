extends Node2D

const SOURCE_GROUND: int = 0
const SOURCE_OBJECTS: int = 1

@onready var ground: TileMapLayer = $Ground
@onready var roads: TileMapLayer = $Roads
@onready var buildings: TileMapLayer = $Buildings
@onready var props: TileMapLayer = $WorldSort/Props
@onready var foreground: TileMapLayer = $Foreground
@onready var test_player: CharacterBody2D = $WorldSort/TestPlayer
@onready var co_lan_placeholder: AnimatedSprite2D = \
	$WorldSort/CoLanPlaceholder
@onready var customer_placeholder: AnimatedSprite2D = \
	$WorldSort/CustomerPlaceholder
@onready var player_spawn: Marker2D = $PlayerSpawn
@onready var co_lan_spawn: Marker2D = $CoLanSpawn
@onready var customer_spawn: Marker2D = $CustomerSpawn


func _ready() -> void:
	_build_neighborhood()
	test_player.global_position = player_spawn.global_position
	co_lan_placeholder.global_position = co_lan_spawn.global_position
	customer_placeholder.global_position = customer_spawn.global_position


func _build_neighborhood() -> void:
	ground.clear()
	roads.clear()
	buildings.clear()
	props.clear()
	foreground.clear()

	for y in range(11):
		for x in range(20):
			_place(ground, x, y, SOURCE_GROUND, Vector2i(0, 0))

	for y in range(1, 6):
		for x in range(15, 20):
			_place(ground, x, y, SOURCE_GROUND, Vector2i(1, 0))

	for y in range(4, 6):
		for x in range(1, 11):
			_place(ground, x, y, SOURCE_GROUND, Vector2i(4, 0))
	for y in range(4, 6):
		for x in range(6, 9):
			_place(ground, x, y, SOURCE_GROUND, Vector2i(6, 0))

	for x in range(20):
		_place(roads, x, 6, SOURCE_GROUND, Vector2i(5, 1))
		_place(roads, x, 7, SOURCE_GROUND, Vector2i(2, 1))
		_place(roads, x, 8, SOURCE_GROUND, Vector2i(0, 1))
		_place(roads, x, 9, SOURCE_GROUND, Vector2i(5, 1))
		_place(roads, x, 7, SOURCE_GROUND, Vector2i(2, 2))
	for x in [2, 6, 10, 14, 18]:
		_place(roads, x, 8, SOURCE_GROUND, Vector2i(1, 2))

	_build_buildings()
	_build_props()


func _build_buildings() -> void:
	for x in range(2, 5):
		_place(buildings, x, 2, SOURCE_OBJECTS, Vector2i(4, 0))
		_place(buildings, x, 3, SOURCE_OBJECTS, Vector2i(0, 0))
	_place(buildings, 2, 4, SOURCE_OBJECTS, Vector2i(2, 2))
	_place(buildings, 3, 4, SOURCE_OBJECTS, Vector2i(1, 2))
	_place(buildings, 4, 4, SOURCE_OBJECTS, Vector2i(7, 2))

	_place(buildings, 11, 2, SOURCE_OBJECTS, Vector2i(5, 0))
	_place(buildings, 11, 3, SOURCE_OBJECTS, Vector2i(2, 1))
	_place(buildings, 11, 4, SOURCE_OBJECTS, Vector2i(0, 1))
	_place(buildings, 12, 3, SOURCE_OBJECTS, Vector2i(4, 1))
	_place(buildings, 13, 2, SOURCE_OBJECTS, Vector2i(4, 0))
	_place(buildings, 13, 3, SOURCE_OBJECTS, Vector2i(3, 1))
	_place(buildings, 13, 4, SOURCE_OBJECTS, Vector2i(1, 1))
	_place(buildings, 14, 3, SOURCE_OBJECTS, Vector2i(5, 1))

	for x in range(2, 5):
		_place(foreground, x, 3, SOURCE_OBJECTS, Vector2i(5, 2))
	for x in range(6, 9):
		_place(foreground, x, 3, SOURCE_OBJECTS, Vector2i(6, 2))


func _build_props() -> void:
	_place(props, 1, 4, SOURCE_OBJECTS, Vector2i(1, 4))
	_place(props, 1, 3, SOURCE_OBJECTS, Vector2i(2, 4))
	_place(props, 0, 3, SOURCE_OBJECTS, Vector2i(2, 4))
	_place(props, 6, 5, SOURCE_OBJECTS, Vector2i(0, 3))
	_place(props, 7, 4, SOURCE_OBJECTS, Vector2i(3, 3))
	_place(props, 7, 5, SOURCE_OBJECTS, Vector2i(7, 5))
	_place(props, 8, 5, SOURCE_OBJECTS, Vector2i(2, 3))
	_place(props, 9, 5, SOURCE_OBJECTS, Vector2i(1, 3))
	_place(props, 4, 5, SOURCE_OBJECTS, Vector2i(4, 3))
	_place(props, 10, 5, SOURCE_OBJECTS, Vector2i(5, 3))
	_place(props, 15, 2, SOURCE_OBJECTS, Vector2i(2, 5))
	_place(props, 16, 3, SOURCE_OBJECTS, Vector2i(1, 5))
	_place(props, 18, 3, SOURCE_OBJECTS, Vector2i(1, 5))
	_place(props, 17, 4, SOURCE_OBJECTS, Vector2i(4, 5))
	_place(props, 15, 5, SOURCE_OBJECTS, Vector2i(0, 5))
	_place(props, 19, 5, SOURCE_OBJECTS, Vector2i(6, 5))
	_place(props, 19, 4, SOURCE_OBJECTS, Vector2i(3, 4))
	_place(foreground, 17, 1, SOURCE_OBJECTS, Vector2i(2, 4))
	_place(foreground, 18, 1, SOURCE_OBJECTS, Vector2i(2, 4))


func _place(
	layer: TileMapLayer,
	x: int,
	y: int,
	source_id: int,
	atlas_coords: Vector2i
) -> void:
	layer.set_cell(Vector2i(x, y), source_id, atlas_coords)
