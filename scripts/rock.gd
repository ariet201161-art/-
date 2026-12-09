extends StaticBody3D
## Mineable rock that drops stones when broken.

@export var max_hp: int = 5
var hp: int = 5

var _shake_tween: Tween
@onready var _main_rock: MeshInstance3D = $MainRock
@onready var _side_rock: MeshInstance3D = $SideRock


func _ready() -> void:
	add_to_group("breakable_rock")
	hp = max_hp


func take_hit(damage: int, world: Node, bonus_drop: int = 0) -> bool:
	hp -= maxi(1, damage)
	_play_shake()

	if hp <= 0:
		var total_stones := 2 + maxi(0, bonus_drop)
		if world != null and world.has_method("spawn_dropped_item"):
			for _i in range(total_stones):
				world.spawn_dropped_item("stone", global_position + Vector3(0.0, 0.7, 0.0), 1)
		queue_free()
		return true
	return false


func _play_shake() -> void:
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
	_main_rock.position = Vector3(0.0, 0.35, 0.0)
	_side_rock.position = Vector3(0.65, 0.2, 0.3)
	_shake_tween = create_tween()
	_shake_tween.tween_property(_main_rock, "position:y", 0.42, 0.05)
	_shake_tween.tween_property(_main_rock, "position:y", 0.35, 0.08)
