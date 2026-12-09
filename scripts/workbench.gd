extends StaticBody3D
## Upgradeable workbench for crafting tools and upgrading itself.

const MAX_LEVEL: int = 3

var level: int = 1

@onready var _lv2_visual: Node3D = $Lv2Visual
@onready var _lv3_visual: Node3D = $Lv3Visual


func _ready() -> void:
	add_to_group("workbench")
	_update_visuals()


func can_upgrade() -> bool:
	return level < MAX_LEVEL


func get_upgrade_cost() -> Dictionary:
	return ItemDB.WORKBENCH_UPGRADES.get(level, {})


func upgrade_level() -> bool:
	if not can_upgrade():
		return false
	level += 1
	_update_visuals()
	return true


func _update_visuals() -> void:
	if _lv2_visual != null:
		_lv2_visual.visible = level >= 2
	if _lv3_visual != null:
		_lv3_visual.visible = level >= 3
