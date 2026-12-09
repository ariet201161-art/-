@tool
extends Node3D
## Procedurally generates rolling terrain, central camp, trees, rocks,
## stone border walls, and drives the 3m day / 2m night cycle.

const WORLD_SIZE: float = 180.0
const HALF_SIZE: float = WORLD_SIZE * 0.5
const TERRAIN_SUBDIVISIONS: int = 90
const TREE_COUNT: int = 44
const ROCK_COUNT: int = 32
const SPAWN_CLEAR_RADIUS: float = 8.5
const BORDER_MARGIN: float = 8.5

const DAY_DURATION: float = 180.0
const NIGHT_DURATION: float = 120.0
const FULL_DAY_DURATION: float = DAY_DURATION + NIGHT_DURATION

const TREE_SCENE: PackedScene = preload("res://scenes/tree.tscn")
const ROCK_SCENE: PackedScene = preload("res://scenes/rock.tscn")
const SAPLING_SCENE: PackedScene = preload("res://scenes/sapling.tscn")
const DROPPED_ITEM_SCENE: PackedScene = preload("res://scenes/dropped_item.tscn")
const CAMPFIRE_SCENE: PackedScene = preload("res://scenes/campfire.tscn")
const WORKBENCH_SCENE: PackedScene = preload("res://scenes/workbench.tscn")

var total_world_time: float = 0.0

var _noise: FastNoiseLite
var _drop_rng := RandomNumberGenerator.new()
var _trees_root: Node3D
var _drops_root: Node3D
var _saplings_root: Node3D

@onready var _sun: DirectionalLight3D = $Sun
@onready var _world_env: WorldEnvironment = $WorldEnvironment


func _ready() -> void:
	_drop_rng.seed = 777
	_setup_noise()
	_build_world()
	_update_day_night_visuals()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	total_world_time += delta
	_update_day_night_visuals()


func _setup_noise() -> void:
	_noise = FastNoiseLite.new()
	_noise.seed = 42
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_noise.frequency = 0.016
	_noise.fractal_octaves = 3
	_noise.fractal_gain = 0.45


func get_terrain_height(x: float, z: float) -> float:
	var raw_hill := _noise.get_noise_2d(x, z) * 4.4
	var wave := sin(x * 0.042) * cos(z * 0.042) * 1.15
	var radial_dist := Vector2(x, z).length()
	var center_flatten := smoothstep(5.0, 16.0, radial_dist)

	var edge_dist := maxf(absf(x), absf(z))
	var rim_rise := smoothstep(70.0, HALF_SIZE, edge_dist) * 2.4

	return (raw_hill + wave) * center_flatten + rim_rise


func get_time_info() -> Dictionary:
	var day := int(floor(total_world_time / FULL_DAY_DURATION)) + 1
	var cycle_t := fmod(total_world_time, FULL_DAY_DURATION)
	var is_night := cycle_t >= DAY_DURATION
	var rem := (FULL_DAY_DURATION - cycle_t) if is_night else (DAY_DURATION - cycle_t)
	return {
		"day": day,
		"is_night": is_night,
		"remaining_sec": int(ceilf(rem)),
		"phase_label": "Ночь" if is_night else "День",
	}


func spawn_dropped_item(item_id: String, world_pos: Vector3, count: int = 1) -> void:
	if _drops_root == null:
		return
	var drop := DROPPED_ITEM_SCENE.instantiate()
	var angle := _drop_rng.randf_range(0.0, TAU)
	var speed := _drop_rng.randf_range(1.4, 2.8)
	var vel := Vector3(cos(angle) * speed, _drop_rng.randf_range(3.2, 4.6), sin(angle) * speed)
	drop.setup(item_id, count, self, vel)
	drop.position = world_pos
	_drops_root.add_child(drop)


func plant_sapling(world_pos: Vector3) -> void:
	if _saplings_root == null:
		return
	var sapling := SAPLING_SCENE.instantiate()
	var y := get_terrain_height(world_pos.x, world_pos.z)
	sapling.position = Vector3(world_pos.x, y, world_pos.z)
	sapling.setup(self, total_world_time, FULL_DAY_DURATION)
	_saplings_root.add_child(sapling)


func grow_sapling_into_tree(world_pos: Vector3) -> void:
	if _trees_root == null:
		return
	var tree := TREE_SCENE.instantiate() as Node3D
	var y := get_terrain_height(world_pos.x, world_pos.z) - 0.15
	tree.position = Vector3(world_pos.x, y, world_pos.z)
	tree.rotation.y = _drop_rng.randf_range(0.0, TAU)
	tree.scale = Vector3.ONE * _drop_rng.randf_range(0.92, 1.25)
	_trees_root.add_child(tree)


func _update_day_night_visuals() -> void:
	if _sun == null or _world_env == null or _world_env.environment == null:
		return

	var env := _world_env.environment
	var sky_mat := env.sky.sky_material as ProceduralSkyMaterial
	var cycle_t := fmod(total_world_time, FULL_DAY_DURATION)
	var is_night := cycle_t >= DAY_DURATION

	# Sun elevation goes smoothly from 12° (morning) -> 76° (noon) -> 8° (sunset) during day,
	# then dips below horizon at night while subtle moonlight remains.
	var day_factor := 1.0
	var sunset_factor := 0.0
	var sun_pitch := deg_to_rad(-42.0)

	if not is_night:
		var p := cycle_t / DAY_DURATION
		var elev := sin(p * PI) * 68.0 + 10.0
		sun_pitch = -deg_to_rad(elev)
		day_factor = clampf(sin(p * PI) * 1.45, 0.25, 1.0)
		if p < 0.14:
			sunset_factor = 1.0 - (p / 0.14)
		elif p > 0.84:
			sunset_factor = (p - 0.84) / 0.16
	else:
		var np := (cycle_t - DAY_DURATION) / NIGHT_DURATION
		var moon_elev := sin(np * PI) * 45.0 + 15.0
		sun_pitch = -deg_to_rad(moon_elev)
		day_factor = 0.0
		if np < 0.12:
			sunset_factor = (1.0 - np / 0.12) * 0.55
		elif np > 0.88:
			sunset_factor = ((np - 0.88) / 0.12) * 0.55

	_sun.rotation = Vector3(sun_pitch, deg_to_rad(-32.0), 0.0)

	var day_sun_col := Color(1.0, 0.96, 0.88)
	var dusk_sun_col := Color(1.0, 0.58, 0.30)
	var night_moon_col := Color(0.42, 0.54, 0.78)
	var sun_col := night_moon_col.lerp(day_sun_col, day_factor).lerp(dusk_sun_col, sunset_factor)
	_sun.light_color = sun_col
	_sun.light_energy = lerpf(0.18, 1.25, day_factor)

	env.ambient_light_energy = lerpf(0.22, 0.95, day_factor)

	var day_fog := Color(0.68, 0.80, 0.90)
	var night_fog := Color(0.05, 0.08, 0.15)
	var dusk_fog := Color(0.55, 0.42, 0.45)
	env.fog_light_color = night_fog.lerp(day_fog, day_factor).lerp(dusk_fog, sunset_factor * 0.65)

	if sky_mat != null:
		var day_top := Color(0.28, 0.56, 0.88)
		var night_top := Color(0.02, 0.04, 0.10)
		var day_hor := Color(0.68, 0.82, 0.94)
		var night_hor := Color(0.06, 0.10, 0.20)
		var dusk_hor := Color(0.88, 0.48, 0.28)
		sky_mat.sky_top_color = night_top.lerp(day_top, day_factor)
		sky_mat.sky_horizon_color = night_hor.lerp(day_hor, day_factor).lerp(dusk_hor, sunset_factor * 0.75)
		sky_mat.ground_horizon_color = sky_mat.sky_horizon_color * 0.75


func _build_world() -> void:
	var existing := get_node_or_null("Generated")
	if existing != null:
		existing.free()

	var container := Node3D.new()
	container.name = "Generated"
	add_child(container)

	_drops_root = Node3D.new()
	_drops_root.name = "DroppedItems"
	container.add_child(_drops_root)

	_saplings_root = Node3D.new()
	_saplings_root.name = "PlantedSaplings"
	container.add_child(_saplings_root)

	_build_terrain(container)
	_build_camp(container)
	_build_border_walls(container)
	_populate_trees_and_rocks(container)


func _build_camp(parent: Node3D) -> void:
	var camp := Node3D.new()
	camp.name = "CentralCamp"
	parent.add_child(camp)

	var campfire := CAMPFIRE_SCENE.instantiate() as Node3D
	campfire.name = "Campfire"
	campfire.position = Vector3(0.0, get_terrain_height(0.0, 0.0), 0.0)
	camp.add_child(campfire)

	var workbench := WORKBENCH_SCENE.instantiate() as Node3D
	workbench.name = "Workbench"
	workbench.position = Vector3(3.2, get_terrain_height(3.2, -0.8), -0.8)
	workbench.rotation.y = deg_to_rad(-28.0)
	camp.add_child(workbench)

	# Decorative sitting logs around the campfire.
	var bench_mat := StandardMaterial3D.new()
	bench_mat.albedo_color = Color(0.38, 0.23, 0.12)
	bench_mat.roughness = 0.92

	var bench_positions := [
		[Vector3(-2.1, 0.0, -0.4), deg_to_rad(14.0)],
		[Vector3(0.2, 0.0, -2.3), deg_to_rad(86.0)],
	]
	for idx in range(bench_positions.size()):
		var b_pos: Vector3 = bench_positions[idx][0]
		var b_rot: float = bench_positions[idx][1]
		var bench_body := StaticBody3D.new()
		bench_body.name = "CampLog%d" % (idx + 1)
		bench_body.position = Vector3(b_pos.x, get_terrain_height(b_pos.x, b_pos.z) + 0.18, b_pos.z)
		bench_body.rotation.y = b_rot

		var cyl := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.18
		cm.bottom_radius = 0.2
		cm.height = 1.7
		cm.radial_segments = 8
		cm.material = bench_mat
		cyl.mesh = cm
		cyl.rotation.x = deg_to_rad(90.0)
		bench_body.add_child(cyl)

		var col := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = 0.2
		cs.height = 1.7
		col.shape = cs
		col.rotation.x = deg_to_rad(90.0)
		bench_body.add_child(col)

		camp.add_child(bench_body)


func _build_terrain(parent: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var step := WORLD_SIZE / float(TERRAIN_SUBDIVISIONS)
	var verts_per_row := TERRAIN_SUBDIVISIONS + 1

	for gz in range(verts_per_row):
		var z := -HALF_SIZE + float(gz) * step
		for gx in range(verts_per_row):
			var x := -HALF_SIZE + float(gx) * step
			var y := get_terrain_height(x, z)

			var height_t := clampf((y + 3.5) / 8.0, 0.0, 1.0)
			var col := Color(0.86, 0.92, 0.84).lerp(Color(1.0, 0.98, 0.88), height_t)
			st.set_color(col)
			st.set_uv(Vector2(x * 0.08, z * 0.08))
			st.add_vertex(Vector3(x, y, z))

	for gz in range(TERRAIN_SUBDIVISIONS):
		for gx in range(TERRAIN_SUBDIVISIONS):
			var i0 := gz * verts_per_row + gx
			var i1 := i0 + 1
			var i2 := i0 + verts_per_row
			var i3 := i2 + 1

			st.add_index(i0)
			st.add_index(i1)
			st.add_index(i2)

			st.add_index(i1)
			st.add_index(i3)
			st.add_index(i2)

	st.generate_normals()
	var terrain_mesh := st.commit()

	var material := _create_grass_material()
	terrain_mesh.surface_set_material(0, material)

	var body := StaticBody3D.new()
	body.name = "Terrain"
	body.add_to_group("terrain")

	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = "TerrainMesh"
	mesh_inst.mesh = terrain_mesh
	body.add_child(mesh_inst)

	var col_shape := CollisionShape3D.new()
	col_shape.name = "TerrainCollision"
	col_shape.shape = terrain_mesh.create_trimesh_shape()
	body.add_child(col_shape)

	parent.add_child(body)


func _create_grass_material() -> StandardMaterial3D:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	grad.colors = PackedColorArray([
		Color(0.23, 0.43, 0.18),
		Color(0.31, 0.52, 0.22),
		Color(0.37, 0.56, 0.25),
	])

	var tex_noise := FastNoiseLite.new()
	tex_noise.seed = 7
	tex_noise.frequency = 0.06
	tex_noise.fractal_octaves = 3

	var noise_tex := NoiseTexture2D.new()
	noise_tex.width = 512
	noise_tex.height = 512
	noise_tex.seamless = true
	noise_tex.color_ramp = grad
	noise_tex.noise = tex_noise

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = noise_tex
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	return mat


func _populate_trees_and_rocks(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026

	_trees_root = Node3D.new()
	_trees_root.name = "Trees"
	parent.add_child(_trees_root)

	var rocks_root := Node3D.new()
	rocks_root.name = "Rocks"
	parent.add_child(rocks_root)

	var placed: Array[Vector3] = []
	var max_coord := HALF_SIZE - BORDER_MARGIN

	for i in range(TREE_COUNT):
		var pos := _find_clear_position(rng, max_coord, 3.2, placed)
		if pos == Vector2.INF:
			continue
		placed.append(Vector3(pos.x, pos.y, 2.8))

		var tree := TREE_SCENE.instantiate() as Node3D
		tree.name = "Tree%02d" % (i + 1)
		var y := get_terrain_height(pos.x, pos.y) - 0.2
		var s := rng.randf_range(0.85, 1.38)
		tree.position = Vector3(pos.x, y, pos.y)
		tree.rotation.y = rng.randf_range(0.0, TAU)
		tree.scale = Vector3.ONE * s
		_trees_root.add_child(tree)

	for i in range(ROCK_COUNT):
		var pos := _find_clear_position(rng, max_coord, 2.4, placed)
		if pos == Vector2.INF:
			continue
		placed.append(Vector3(pos.x, pos.y, 2.2))

		var rock := ROCK_SCENE.instantiate() as Node3D
		rock.name = "Rock%02d" % (i + 1)
		var y := get_terrain_height(pos.x, pos.y) - 0.15
		var s := rng.randf_range(0.75, 1.55)
		rock.position = Vector3(pos.x, y, pos.y)
		rock.rotation.y = rng.randf_range(0.0, TAU)
		rock.scale = Vector3.ONE * s
		rocks_root.add_child(rock)


func _find_clear_position(
	rng: RandomNumberGenerator,
	max_coord: float,
	min_spacing: float,
	placed: Array[Vector3]
) -> Vector2:
	for _attempt in range(40):
		var x := rng.randf_range(-max_coord, max_coord)
		var z := rng.randf_range(-max_coord, max_coord)
		if Vector2(x, z).length() < SPAWN_CLEAR_RADIUS:
			continue

		var ok := true
		for item in placed:
			var dist := Vector2(x - item.x, z - item.y).length()
			if dist < maxf(min_spacing, item.z):
				ok = false
				break
		if ok:
			return Vector2(x, z)

	return Vector2.INF


func _build_border_walls(parent: Node3D) -> void:
	var wall_root := StaticBody3D.new()
	wall_root.name = "StoneBorderWalls"
	parent.add_child(wall_root)

	var rock_meshes := [
		_create_cliff_pillar_mesh(11, Color(0.42, 0.43, 0.45)),
		_create_cliff_pillar_mesh(23, Color(0.36, 0.37, 0.40)),
		_create_cliff_pillar_mesh(37, Color(0.48, 0.47, 0.46)),
	]

	var rng := RandomNumberGenerator.new()
	rng.seed = 9001

	var wall_line := HALF_SIZE - 1.5
	var spacing := 6.2
	var steps := int(floor((wall_line * 2.0) / spacing))

	for side in range(4):
		for i in range(steps + 1):
			var t := -wall_line + float(i) * spacing + rng.randf_range(-0.9, 0.9)
			var jitter := rng.randf_range(-1.4, 1.4)
			var pos_xz := Vector2.ZERO
			match side:
				0:
					pos_xz = Vector2(t, -wall_line + jitter)
				1:
					pos_xz = Vector2(t, wall_line + jitter)
				2:
					pos_xz = Vector2(-wall_line + jitter, t)
				3:
					pos_xz = Vector2(wall_line + jitter, t)

			_add_wall_pillar(wall_root, rock_meshes, rng, pos_xz)

	var inner_line := HALF_SIZE - 4.8
	var inner_steps := int(floor((inner_line * 2.0) / 11.0))
	for side in range(4):
		for i in range(inner_steps + 1):
			var t := -inner_line + float(i) * 11.0 + rng.randf_range(-1.5, 1.5)
			var pos_xz := Vector2.ZERO
			match side:
				0:
					pos_xz = Vector2(t, -inner_line)
				1:
					pos_xz = Vector2(t, inner_line)
				2:
					pos_xz = Vector2(-inner_line, t)
				3:
					pos_xz = Vector2(inner_line, t)

			_add_wall_pillar(wall_root, rock_meshes, rng, pos_xz, 0.48)

	var collider_offset := HALF_SIZE - 4.2
	var wall_span := WORLD_SIZE
	var wall_height := 26.0
	var wall_thickness := 4.5

	var side_defs := [
		[Vector3(0.0, 9.0, -collider_offset), Vector3(wall_span, wall_height, wall_thickness)],
		[Vector3(0.0, 9.0, collider_offset), Vector3(wall_span, wall_height, wall_thickness)],
		[Vector3(-collider_offset, 9.0, 0.0), Vector3(wall_thickness, wall_height, wall_span)],
		[Vector3(collider_offset, 9.0, 0.0), Vector3(wall_thickness, wall_height, wall_span)],
	]

	for idx in range(side_defs.size()):
		var col := CollisionShape3D.new()
		col.name = "BoundaryWall%d" % (idx + 1)
		var box := BoxShape3D.new()
		box.size = side_defs[idx][1]
		col.shape = box
		col.position = side_defs[idx][0]
		wall_root.add_child(col)


func _add_wall_pillar(
	wall_root: Node3D,
	meshes: Array,
	rng: RandomNumberGenerator,
	pos_xz: Vector2,
	height_mult: float = 1.0
) -> void:
	var pillar := MeshInstance3D.new()
	pillar.mesh = meshes[rng.randi_range(0, meshes.size() - 1)]

	var base_y := get_terrain_height(pos_xz.x, pos_xz.y) - 1.5
	var width := rng.randf_range(4.2, 7.0)
	var depth := rng.randf_range(4.2, 7.0)
	var height := rng.randf_range(12.0, 19.5) * height_mult

	pillar.position = Vector3(pos_xz.x, base_y, pos_xz.y)
	pillar.rotation = Vector3(
		rng.randf_range(-0.08, 0.08),
		rng.randf_range(0.0, TAU),
		rng.randf_range(-0.08, 0.08)
	)
	pillar.scale = Vector3(width, height, depth)
	wall_root.add_child(pillar)


func _create_cliff_pillar_mesh(seed_val: int, color: Color) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)

	var sides := 7
	var rings := 4
	var ring_vertices: Array[Array] = []

	for r in range(rings):
		var t := float(r) / float(rings - 1)
		var y := t
		var base_radius := lerpf(0.78, 0.36, t * t)
		var ring: Array[Vector3] = []

		for s in range(sides):
			var angle := (float(s) / float(sides)) * TAU
			var rad_jitter := rng.randf_range(0.76, 1.24)
			var rad := base_radius * rad_jitter
			ring.append(Vector3(cos(angle) * rad, y, sin(angle) * rad))

		ring_vertices.append(ring)

	for r in range(rings - 1):
		var low := ring_vertices[r]
		var high := ring_vertices[r + 1]
		for s in range(sides):
			var next_s := (s + 1) % sides
			st.add_vertex(low[s])
			st.add_vertex(high[next_s])
			st.add_vertex(high[s])

			st.add_vertex(low[s])
			st.add_vertex(low[next_s])
			st.add_vertex(high[next_s])

	var top_ring := ring_vertices[rings - 1]
	var top_center := Vector3(0.0, 1.05, 0.0)
	for s in range(sides):
		var next_s := (s + 1) % sides
		st.add_vertex(top_center)
		st.add_vertex(top_ring[s])
		st.add_vertex(top_ring[next_s])

	st.generate_normals()
	var mesh := st.commit()

	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.94
	mesh.surface_set_material(0, mat)
	return mesh
