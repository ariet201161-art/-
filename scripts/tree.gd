extends StaticBody3D
## Breakable tree that drops 3 logs and 1 sapling when chopped down.

@export var max_hp: int = 5
var hp: int = 5

var _base_rot: Vector3
var _shake_tween: Tween


func _ready() -> void:
	add_to_group("breakable_tree")
	hp = max_hp
	_base_rot = rotation


func take_hit(damage: int, world: Node) -> bool:
	hp -= maxi(1, damage)
	_play_shake()

	if hp <= 0:
		if world != null and world.has_method("spawn_dropped_item"):
			for _i in range(3):
				world.spawn_dropped_item("log", global_position + Vector3(0.0, 0.9, 0.0), 1)
			world.spawn_dropped_item("sapling", global_position + Vector3(0.0, 1.1, 0.0), 1)
		queue_free()
		return true
	return false


func _play_shake() -> void:
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
	rotation = _base_rot
	_shake_tween = create_tween()
	_shake_tween.tween_property(self, "rotation:z", _base_rot.z + 0.06, 0.05)
	_shake_tween.tween_property(self, "rotation:z", _base_rot.z - 0.05, 0.06)
	_shake_tween.tween_property(self, "rotation:z", _base_rot.z, 0.06)
