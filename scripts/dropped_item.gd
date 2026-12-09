extends Area3D
## Collectible 3D item drop with pop-out physics, bobbing animation, and pickup.

@export var item_id: String = "log"
@export var amount: int = 1

var _velocity: Vector3 = Vector3.ZERO
var _grounded: bool = false
var _age: float = 0.0
var _base_y: float = 0.0
var _visual: Node3D
var _world: Node

const PICKUP_DELAY: float = 0.45
const GRAVITY: float = 16.0


func setup(p_item_id: String, p_amount: int, p_world: Node, initial_velocity: Vector3 = Vector3.ZERO) -> void:
	item_id = p_item_id
	amount = p_amount
	_world = p_world
	_velocity = initial_velocity


func _ready() -> void:
	add_to_group("dropped_item")
	_visual = ItemDB.create_item_visual(item_id)
	add_child(_visual)
	_base_y = global_position.y


func _process(delta: float) -> void:
	_age += delta

	if not _grounded:
		_velocity.y -= GRAVITY * delta
		global_position += _velocity * delta
		var floor_y := _get_ground_y(global_position.x, global_position.z) + 0.25
		if global_position.y <= floor_y:
			global_position.y = floor_y
			_base_y = floor_y
			_grounded = true
			_velocity = Vector3.ZERO
	else:
		if _visual != null:
			_visual.rotation.y += delta * 1.8
			_visual.position.y = sin(_age * 3.0) * 0.08


func can_pickup() -> bool:
	return _age >= PICKUP_DELAY


func try_collect(inventory: Inventory) -> bool:
	if not can_pickup():
		return false
	var leftover := inventory.add_item(item_id, amount)
	if leftover == 0:
		queue_free()
		return true
	elif leftover < amount:
		amount = leftover
		return true
	return false


func _get_ground_y(x: float, z: float) -> float:
	if _world != null and _world.has_method("get_terrain_height"):
		return float(_world.get_terrain_height(x, z))
	return 0.0
