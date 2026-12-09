extends StaticBody3D
## Campfire that starts weak on Day 1 and can be strengthened by adding logs.

const MAX_LEVEL: int = 3

var fire_level: int = 1
var _time: float = 0.0
var _base_energy: float = 0.85
var _base_flame_scale: float = 0.45

@onready var _flame_group: Node3D = $Flame
@onready var _light: OmniLight3D = $FireLight


func _ready() -> void:
	add_to_group("campfire")
	_apply_level()


func _process(delta: float) -> void:
	_time += delta
	var flicker := 1.0 + sin(_time * 11.0) * 0.08 + cos(_time * 17.0) * 0.05
	if _flame_group != null:
		_flame_group.scale = Vector3(
			_base_flame_scale * (0.95 + 0.05 * flicker),
			_base_flame_scale * flicker,
			_base_flame_scale * (0.95 + 0.05 * flicker)
		)
		_flame_group.rotation.y += delta * 1.4
	if _light != null:
		_light.light_energy = _base_energy * flicker


func add_fuel() -> bool:
	if fire_level >= MAX_LEVEL:
		return false
	fire_level += 1
	_apply_level()
	return true


func get_level_label() -> String:
	match fire_level:
		1:
			return "Слабый"
		2:
			return "Средний"
		_:
			return "Сильный"


func _apply_level() -> void:
	match fire_level:
		1:
			_base_flame_scale = 0.45
			_base_energy = 0.85
			if _light != null:
				_light.omni_range = 6.0
		2:
			_base_flame_scale = 0.88
			_base_energy = 2.1
			if _light != null:
				_light.omni_range = 12.5
		_:
			_base_flame_scale = 1.32
			_base_energy = 3.8
			if _light != null:
				_light.omni_range = 20.0
