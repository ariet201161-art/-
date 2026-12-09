extends Area3D
## Planted sapling that grows into a full tree after 1 full day (day + night = 300s).

var _world: Node
var _planted_world_time: float = 0.0
var _grow_duration: float = 300.0

@onready var _visual: Node3D = $Visual


func setup(p_world: Node, p_planted_time: float, p_grow_duration: float) -> void:
	_world = p_world
	_planted_world_time = p_planted_time
	_grow_duration = p_grow_duration


func _ready() -> void:
	add_to_group("planted_sapling")
	_update_growth_visual(0.0)


func _process(_delta: float) -> void:
	if _world == null:
		return
	var elapsed: float = float(_world.total_world_time) - _planted_world_time
	var progress := clampf(elapsed / _grow_duration, 0.0, 1.0)
	_update_growth_visual(progress)

	if elapsed >= _grow_duration:
		if _world.has_method("grow_sapling_into_tree"):
			_world.grow_sapling_into_tree(global_position)
		queue_free()


func _update_growth_visual(progress: float) -> void:
	if _visual != null:
		var s := lerpf(0.55, 1.25, progress)
		_visual.scale = Vector3.ONE * s


func get_remaining_seconds() -> int:
	if _world == null:
		return int(_grow_duration)
	var rem := maxf(0.0, _grow_duration - (float(_world.total_world_time) - _planted_world_time))
	return int(ceilf(rem))
