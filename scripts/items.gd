class_name ItemDB
extends RefCounted
## Central item metadata, crafting recipes, workbench upgrades, and simple 3D item meshes.

const ITEMS := {
	"log": {
		"name": "Бревно",
		"short": "БР",
		"max_stack": 64,
		"color": Color(0.56, 0.34, 0.17),
		"type": "resource",
	},
	"sapling": {
		"name": "Саженец",
		"short": "СЖ",
		"max_stack": 64,
		"color": Color(0.24, 0.72, 0.28),
		"type": "plantable",
	},
	"stone": {
		"name": "Камень",
		"short": "КМ",
		"max_stack": 64,
		"color": Color(0.58, 0.60, 0.65),
		"type": "resource",
	},
	"axe": {
		"name": "Топор",
		"short": "ТП",
		"max_stack": 1,
		"color": Color(0.75, 0.56, 0.34),
		"type": "tool",
		"tree_damage": 3,
		"rock_damage": 1,
		"attack_damage": 2,
	},
	"pickaxe": {
		"name": "Кирка",
		"short": "КР",
		"max_stack": 1,
		"color": Color(0.58, 0.68, 0.80),
		"type": "tool",
		"tree_damage": 1,
		"rock_damage": 3,
		"attack_damage": 2,
	},
	"sword": {
		"name": "Меч",
		"short": "МЧ",
		"max_stack": 1,
		"color": Color(0.82, 0.84, 0.90),
		"type": "weapon",
		"tree_damage": 1,
		"rock_damage": 1,
		"attack_damage": 5,
	},
	"axe_2": {
		"name": "Улучш. топор",
		"short": "ТП2",
		"max_stack": 1,
		"color": Color(0.88, 0.66, 0.25),
		"type": "tool",
		"tree_damage": 5,
		"rock_damage": 1,
		"attack_damage": 3,
	},
	"pickaxe_2": {
		"name": "Улучш. кирка",
		"short": "КР2",
		"max_stack": 1,
		"color": Color(0.45, 0.78, 0.92),
		"type": "tool",
		"tree_damage": 1,
		"rock_damage": 5,
		"bonus_stone": 1,
		"attack_damage": 3,
	},
	"sword_2": {
		"name": "Улучш. меч",
		"short": "МЧ2",
		"max_stack": 1,
		"color": Color(0.88, 0.92, 0.98),
		"type": "weapon",
		"tree_damage": 1,
		"rock_damage": 1,
		"attack_damage": 8,
	},
	"axe_3": {
		"name": "Мастер-топор",
		"short": "ТП3",
		"max_stack": 1,
		"color": Color(0.98, 0.80, 0.24),
		"type": "tool",
		"tree_damage": 8,
		"rock_damage": 2,
		"attack_damage": 4,
	},
	"pickaxe_3": {
		"name": "Мастер-кирка",
		"short": "КР3",
		"max_stack": 1,
		"color": Color(0.35, 0.92, 0.95),
		"type": "tool",
		"tree_damage": 2,
		"rock_damage": 8,
		"bonus_stone": 2,
		"attack_damage": 4,
	},
	"sword_3": {
		"name": "Мастер-меч",
		"short": "МЧ3",
		"max_stack": 1,
		"color": Color(0.98, 0.86, 0.42),
		"type": "weapon",
		"tree_damage": 2,
		"rock_damage": 1,
		"attack_damage": 12,
	},
}

const RECIPES := [
	{
		"result": "axe",
		"count": 1,
		"min_level": 1,
		"costs": {"log": 2, "stone": 1},
		"desc": "Рубит деревья в 3 раза быстрее",
	},
	{
		"result": "pickaxe",
		"count": 1,
		"min_level": 1,
		"costs": {"log": 2, "stone": 2},
		"desc": "Добывает камни в 3 раза быстрее",
	},
	{
		"result": "sword",
		"count": 1,
		"min_level": 1,
		"costs": {"log": 1, "stone": 2},
		"desc": "Оружие ближнего боя",
	},
	{
		"result": "axe_2",
		"count": 1,
		"min_level": 2,
		"costs": {"log": 3, "stone": 3},
		"desc": "Срубает дерево с 1 удара",
	},
	{
		"result": "pickaxe_2",
		"count": 1,
		"min_level": 2,
		"costs": {"log": 3, "stone": 4},
		"desc": "Добывает +1 доп. камень",
	},
	{
		"result": "sword_2",
		"count": 1,
		"min_level": 2,
		"costs": {"log": 2, "stone": 4},
		"desc": "Усиленный клинок",
	},
	{
		"result": "axe_3",
		"count": 1,
		"min_level": 3,
		"costs": {"log": 4, "stone": 5},
		"desc": "Лучший топор для лесозаготовки",
	},
	{
		"result": "pickaxe_3",
		"count": 1,
		"min_level": 3,
		"costs": {"log": 4, "stone": 6},
		"desc": "Добывает +2 доп. камня",
	},
	{
		"result": "sword_3",
		"count": 1,
		"min_level": 3,
		"costs": {"log": 3, "stone": 6},
		"desc": "Мастерское оружие",
	},
]

const WORKBENCH_UPGRADES := {
	1: {"log": 4, "stone": 3},
	2: {"log": 6, "stone": 6},
}


static func get_item_data(item_id: String) -> Dictionary:
	return ITEMS.get(item_id, {})


static func get_item_name(item_id: String) -> String:
	return get_item_data(item_id).get("name", item_id)


static func get_short_label(item_id: String) -> String:
	return get_item_data(item_id).get("short", "?")


static func get_item_color(item_id: String) -> Color:
	return get_item_data(item_id).get("color", Color.WHITE)


static func get_max_stack(item_id: String) -> int:
	return int(get_item_data(item_id).get("max_stack", 64))


static func get_tree_damage(item_id: String) -> int:
	if item_id.is_empty():
		return 1
	return int(get_item_data(item_id).get("tree_damage", 1))


static func get_rock_damage(item_id: String) -> int:
	if item_id.is_empty():
		return 1
	return int(get_item_data(item_id).get("rock_damage", 1))


static func get_bonus_stone(item_id: String) -> int:
	if item_id.is_empty():
		return 0
	return int(get_item_data(item_id).get("bonus_stone", 0))


static func format_costs(costs: Dictionary) -> String:
	var parts: PackedStringArray = []
	for item_id in costs:
		parts.append("%s ×%d" % [get_item_name(item_id), int(costs[item_id])])
	return ", ".join(parts)


static func create_item_visual(item_id: String) -> Node3D:
	var root := Node3D.new()
	var mat_wood := StandardMaterial3D.new()
	mat_wood.albedo_color = Color(0.45, 0.28, 0.14)
	mat_wood.roughness = 0.9

	var mat_head := StandardMaterial3D.new()
	mat_head.albedo_color = get_item_color(item_id)
	mat_head.roughness = 0.55
	mat_head.metallic = 0.35 if item_id.begins_with("axe") or item_id.begins_with("pickaxe") or item_id.begins_with("sword") else 0.0

	match item_id:
		"log":
			var cyl := MeshInstance3D.new()
			var mesh := CylinderMesh.new()
			mesh.top_radius = 0.13
			mesh.bottom_radius = 0.14
			mesh.height = 0.52
			mesh.radial_segments = 8
			mesh.material = mat_wood
			cyl.mesh = mesh
			cyl.rotation.z = deg_to_rad(90.0)
			root.add_child(cyl)
		"sapling":
			var stem := MeshInstance3D.new()
			var stem_mesh := CylinderMesh.new()
			stem_mesh.top_radius = 0.025
			stem_mesh.bottom_radius = 0.04
			stem_mesh.height = 0.25
			stem_mesh.radial_segments = 6
			stem_mesh.material = mat_wood
			stem.mesh = stem_mesh
			stem.position.y = 0.05
			root.add_child(stem)

			var leaf := MeshInstance3D.new()
			var leaf_mesh := CylinderMesh.new()
			leaf_mesh.top_radius = 0.01
			leaf_mesh.bottom_radius = 0.17
			leaf_mesh.height = 0.28
			leaf_mesh.radial_segments = 7
			var mat_leaf := StandardMaterial3D.new()
			mat_leaf.albedo_color = Color(0.20, 0.58, 0.22)
			mat_leaf.roughness = 0.85
			leaf_mesh.material = mat_leaf
			leaf.mesh = leaf_mesh
			leaf.position.y = 0.22
			root.add_child(leaf)
		"stone":
			var rock := MeshInstance3D.new()
			var rock_mesh := SphereMesh.new()
			rock_mesh.radius = 0.18
			rock_mesh.height = 0.26
			rock_mesh.radial_segments = 6
			rock_mesh.rings = 2
			rock_mesh.material = mat_head
			rock.mesh = rock_mesh
			root.add_child(rock)
		"axe", "axe_2", "axe_3":
			var handle := _make_box(Vector3(0.055, 0.55, 0.055), mat_wood)
			root.add_child(handle)
			var blade := _make_box(Vector3(0.22, 0.16, 0.07), mat_head)
			blade.position = Vector3(0.09, 0.19, 0.0)
			root.add_child(blade)
		"pickaxe", "pickaxe_2", "pickaxe_3":
			var handle := _make_box(Vector3(0.055, 0.55, 0.055), mat_wood)
			root.add_child(handle)
			var head := _make_box(Vector3(0.42, 0.08, 0.07), mat_head)
			head.position = Vector3(0.0, 0.22, 0.0)
			root.add_child(head)
		"sword", "sword_2", "sword_3":
			var grip := _make_box(Vector3(0.05, 0.18, 0.05), mat_wood)
			grip.position.y = -0.15
			root.add_child(grip)
			var guard := _make_box(Vector3(0.22, 0.05, 0.07), mat_wood)
			guard.position.y = -0.05
			root.add_child(guard)
			var blade := _make_box(Vector3(0.08, 0.50, 0.03), mat_head)
			blade.position.y = 0.22
			root.add_child(blade)
		_:
			var fallback := _make_box(Vector3(0.22, 0.22, 0.22), mat_head)
			root.add_child(fallback)

	return root


static func _make_box(size: Vector3, mat: Material) -> MeshInstance3D:
	var inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	box.material = mat
	inst.mesh = box
	return inst
