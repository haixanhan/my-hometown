extends Node2D

const ROOM_LIGHT: Shader = preload("res://assets/lighting/room_light.gdshader")
const HOUSE: Texture2D = preload("res://assets/lighting/house.png")
const SHOP: Texture2D = preload("res://assets/lighting/shop.png")

var _clock: Node
var _life: RefCounted
var _lighting: ShaderMaterial
var _last_light := Vector3(-1, -1, -1)

@export var floor_area: Rect2
@export var furniture: Array[Rect2] = []

@onready var backdrop: Sprite2D = $Backdrop
@onready var entrance: Marker2D = $Entrance
@onready var companion: Marker2D = $Companion
@onready var exit: Marker2D = $Exit
@onready var keeper: Marker2D = get_node_or_null("Keeper")


func _ready() -> void:
	set_process(false)
	var walls: Array[Rect2] = [
		Rect2(floor_area.position - Vector2(16, 16), Vector2(floor_area.size.x + 32, 16)),
		Rect2(Vector2(floor_area.position.x - 16, floor_area.position.y), Vector2(16, floor_area.size.y)),
		Rect2(Vector2(floor_area.end.x, floor_area.position.y), Vector2(16, floor_area.size.y)),
		Rect2(Vector2(floor_area.position.x - 16, floor_area.end.y), Vector2(floor_area.size.x + 32, 16)),
	]
	var solid := StaticBody2D.new()
	add_child(solid)
	for rect: Rect2 in walls + furniture:
		var collision := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		collision.shape = shape
		collision.position = rect.get_center()
		solid.add_child(collision)


func configure_lighting(clock: Node, life: RefCounted) -> void:
	_clock = clock
	_life = life
	_lighting = ShaderMaterial.new()
	_lighting.shader = ROOM_LIGHT
	_lighting.set_shader_parameter("illumination", SHOP if keeper != null else HOUSE)
	_lighting.set_shader_parameter("shop", keeper != null)
	backdrop.material = _lighting
	_update_lighting()
	set_process(true)


func _process(_delta: float) -> void:
	_update_lighting()


func _update_lighting() -> void:
	var minute: int = _clock.get_minutes()
	var cloud := snappedf(_clock.weather_cloud_cover, 0.01)
	var desk: bool = keeper == null and _life.house_upgraded
	var sample := Vector3(minute, cloud, int(desk))
	if sample == _last_light:
		return
	_last_light = sample
	var sunset := smoothstep(905, 1060, minute) * (1.0 - cloud)
	_lighting.set_shader_parameter("day", _clock.sunlight())
	_lighting.set_shader_parameter("sunset", sunset)
	_lighting.set_shader_parameter("cloud", cloud)
	_lighting.set_shader_parameter("desk", desk)


func camera_bounds() -> Rect2:
	return Rect2(global_position, backdrop.texture.get_size())


func is_walkable(actor: Node2D, local_position: Vector2) -> bool:
	if not local_position.is_finite():
		return false
	var collision: CollisionShape2D = actor.get_node("CollisionShape2D")
	var shape := collision.shape as RectangleShape2D
	var footprint := Rect2(local_position + collision.position - shape.size / 2.0, shape.size)
	if not floor_area.encloses(footprint):
		return false
	for obstacle: Rect2 in furniture:
		if obstacle.intersects(footprint):
			return false
	return true
