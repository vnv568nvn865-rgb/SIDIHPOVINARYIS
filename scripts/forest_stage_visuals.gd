extends Node3D

signal preparation_finished(success: bool, details: String)

const TREE_PATHS := [
	"res://assets/forest/quaternius/CommonTree_1.gltf",
	"res://assets/forest/quaternius/CommonTree_2.gltf",
	"res://assets/forest/quaternius/CommonTree_3.gltf",
	"res://assets/forest/quaternius/CommonTree_4.gltf",
	"res://assets/forest/quaternius/CommonTree_5.gltf"
]
const GRASS_PATHS := [
	"res://assets/forest/quaternius/Grass_Common_Tall.gltf",
	"res://assets/forest/quaternius/Grass_Common_Short.gltf",
	"res://assets/forest/quaternius/Grass_Wispy_Short.gltf",
	"res://assets/forest/quaternius/Grass_Wispy_Tall.gltf"
]

var rng := RandomNumberGenerator.new()
var trees: Array[Mesh] = []
var leaves: Array[Mesh] = []
var grasses: Array[Mesh] = []

func _ready() -> void:
	# Keep the first gameplay frame responsive: prepare the environment in
	# small steps instead of doing all imports and mesh generation at once.
	set_process(false)
	call_deferred("_prepare_forest")

func _prepare_forest() -> void:
	rng.seed = 731942
	print("[FOREST_PREP] begin")
	await get_tree().process_frame
	await _load_models_incrementally()
	await get_tree().process_frame
	if trees.is_empty() or grasses.is_empty():
		var reason := "Forest assets did not load (trees=%d, grass=%d)." % [trees.size(), grasses.size()]
		push_error(reason)
		preparation_finished.emit(false, reason)
		return
	_build_tree_layers()
	await get_tree().process_frame
	_build_canopy()
	await get_tree().process_frame
	_build_grass()
	await get_tree().process_frame
	_build_roots()
	await get_tree().process_frame
	_build_rocks()
	await get_tree().process_frame
	await _build_ground_incrementally()
	await get_tree().process_frame
	_set_lighting()
	await get_tree().process_frame
	_hide_placeholder_art()
	print("[FOREST_READY] Environment preparation completed. static_memory=%d" % Performance.get_monitor(Performance.MEMORY_STATIC))
	preparation_finished.emit(true, "Forest environment is ready.")

func _load_models_incrementally() -> void:
	for path in TREE_PATHS:
		var mesh := _load_mesh(path)
		if mesh != null:
			trees.append(mesh)
			leaves.append(_leaf_only(mesh))
		await get_tree().process_frame
	for path in GRASS_PATHS:
		var mesh := _load_mesh(path)
		if mesh != null:
			grasses.append(mesh)
		await get_tree().process_frame

func _hide_placeholder_art() -> void:
	var parent := get_parent()
	for path in ["WestWall/Mesh", "EastWall/Mesh", "FloorFront/Mesh", "FloorBack/Mesh", "FloorEnd/Mesh"]:
		var node := parent.get_node_or_null(path) as MeshInstance3D
		if node != null:
			node.visible = false
	var env := parent.get_node_or_null("ForestStageEnvironment")
	if env != null:
		for name in ["ForestTrees", "ForestBushes", "CanopyClouds"]:
			var group := env.get_node_or_null(name)
			if group != null:
				group.visible = false

func _load_models() -> void:
	for path in TREE_PATHS:
		var mesh := _load_mesh(path)
		if mesh != null:
			trees.append(mesh)
			leaves.append(_leaf_only(mesh))
	for path in GRASS_PATHS:
		var mesh := _load_mesh(path)
		if mesh != null:
			grasses.append(mesh)

func _load_mesh(path: String) -> Mesh:
	var packed := load(path) as PackedScene
	if packed == null:
		push_error("Cannot load forest asset: " + path)
		return null
	var instance := packed.instantiate()
	var node := _find_mesh(instance)
	var result: Mesh = node.mesh if node != null else null
	instance.free()
	return result

func _find_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		return node as MeshInstance3D
	for child in node.get_children():
		var found := _find_mesh(child)
		if found != null:
			return found
	return null

func _leaf_only(source: Mesh) -> Mesh:
	if not source is ArrayMesh or source.get_surface_count() < 2:
		return source
	var output := ArrayMesh.new()
	output.add_surface_from_arrays(source.surface_get_primitive_type(1), source.surface_get_arrays(1))
	var mat := source.surface_get_material(1)
	if mat != null:
		output.surface_set_material(0, mat)
	return output

func _place(list: Array, mesh: Mesh, pos: Vector3, scale_value: float, yaw: float, base_y: float = 0.205) -> void:
	var bounds := mesh.get_aabb()
	var basis := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale_value)
	pos.y = base_y - bounds.position.y * scale_value
	list.append(Transform3D(basis, pos))

func _batch(label: String, mesh: Mesh, transforms: Array, shadows: bool = true) -> void:
	if mesh == null or transforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	mm.visible_instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
	var node := MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	add_child(node)

func _build_tree_layers() -> void:
	var groups: Array = []
	for i in range(trees.size()):
		groups.append([])
	for row in range(43):
		var z0 := 37.0 - float(row) * 8.1
		for side_index in range(2):
			var side := -1.0 if side_index == 0 else 1.0
			for depth in range(3):
				var variant := (row * 3 + side_index * 2 + depth) % trees.size()
				var x: float = [4.65, 6.45, 8.55][depth]
				var pos := Vector3(side * x, 0.205, z0 + rng.randf_range(-2.8, 2.8) + float(depth) * 2.2)
				_place(groups[variant], trees[variant], pos, rng.randf_range(0.88, 1.24), rng.randf_range(-PI, PI))
	for i in range(groups.size()):
		_batch("QuaterniusTreeLayer_%02d" % i, trees[i], groups[i])

func _build_canopy() -> void:
	var groups: Array = []
	for i in range(leaves.size()):
		groups.append([])
	for row in range(40):
		var z := 39.0 - float(row) * 8.75 + rng.randf_range(-1.8, 1.8)
		for side_index in range(2):
			var side := -1.0 if side_index == 0 else 1.0
			var variant := (row + side_index * 2) % leaves.size()
			var pos := Vector3(side * rng.randf_range(1.45, 2.25), 6.5, z)
			_place(groups[variant], leaves[variant], pos, rng.randf_range(0.82, 1.02), rng.randf_range(-PI, PI), 6.5)
	for i in range(groups.size()):
		_batch("NaturalCanopy_%02d" % i, leaves[i], groups[i], false)

func _build_grass() -> void:
	var groups: Array = []
	for i in range(grasses.size()):
		groups.append([])
	for i in range(760):
		var side := -1.0 if i % 2 == 0 else 1.0
		var variant := i % grasses.size()
		var x := rng.randf_range(2.15, 8.8)
		var pos := Vector3(side * x, 0.205, rng.randf_range(-306.0, 42.0))
		_place(groups[variant], grasses[variant], pos, rng.randf_range(0.72, 1.38), rng.randf_range(-PI, PI))
	for i in range(groups.size()):
		_batch("QuaterniusGrass_%02d" % i, grasses[i], groups[i], false)

func _build_roots() -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.035
	mesh.bottom_radius = 0.15
	mesh.height = 1.0
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.22, 0.12, 0.065)
	mat.roughness = 1.0
	var transforms: Array[Transform3D] = []
	for i in range(190):
		var side := -1.0 if i % 2 == 0 else 1.0
		var start := Vector3(side * rng.randf_range(4.15, 7.2), 0.24, rng.randf_range(-302.0, 38.0))
		var direction := Vector3(-side * rng.randf_range(0.35, 1.25), 0.0, rng.randf_range(-1.15, 1.15))
		var basis := Basis(Quaternion(Vector3.UP, direction.normalized())).scaled(Vector3(1.0, direction.length(), 1.0))
		transforms.append(Transform3D(basis, start + direction * 0.5))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	mm.visible_instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
	var roots := MultiMeshInstance3D.new()
	roots.name = "NaturalExposedRoots"
	roots.multimesh = mm
	roots.material_override = mat
	roots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(roots)

func _make_rock_mesh() -> Mesh:
	var source := SphereMesh.new()
	source.radial_segments = 12
	source.rings = 7
	var arrays := source.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in range(vertices.size()):
		var v := vertices[i]
		var wobble := 0.84 + 0.12 * sin(v.x * 13.0 + v.z * 7.0) + 0.06 * cos(v.y * 17.0)
		vertices[i] = Vector3(v.x * wobble, v.y * wobble * 0.72, v.z * wobble * 1.12)
		normals[i] = vertices[i].normalized()
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _build_rocks() -> void:
	var rock := _make_rock_mesh()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.29, 0.30, 0.25)
	mat.roughness = 0.96
	var transforms: Array[Transform3D] = []
	for i in range(145):
		var side := -1.0 if i % 2 == 0 else 1.0
		var scale_value := rng.randf_range(0.38, 1.25)
		var pos := Vector3(side * rng.randf_range(3.8, 8.4), 0.26, rng.randf_range(-304.0, 40.0))
		var basis := Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3(scale_value * rng.randf_range(0.8, 1.35), scale_value, scale_value))
		transforms.append(Transform3D(basis, pos))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = rock
	mm.instance_count = transforms.size()
	mm.visible_instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
	var rocks := MultiMeshInstance3D.new()
	rocks.name = "IrregularForestStones"
	rocks.multimesh = mm
	rocks.material_override = mat
	rocks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rocks.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	add_child(rocks)

func _build_ground_chunk(z_start: float, z_end: float, chunk_index: int) -> void:
	var xs := 44
	var zs := 71
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for zi in range(zs + 1):
		var t := float(zi) / float(zs)
		var z := lerpf(z_start, z_end, t)
		for xi in range(xs + 1):
			var s := float(xi) / float(xs)
			var x := -9.5 + s * 19.0
			var edge := smoothstep(1.0, 9.5, absf(x))
			var h := (sin(z * 0.19 + x * 1.7) * 0.11 + sin(z * 0.071 - x * 2.1) * 0.16) * edge
			vertices.append(Vector3(x, 0.205 + h, z))
			normals.append(Vector3.UP)
			uvs.append(Vector2(s * 7.0, (47.0 - z) / 354.0 * 100.0))
	for zi in range(zs):
		for xi in range(xs):
			var a := zi * (xs + 1) + xi
			var b := a + 1
			var c := a + xs + 1
			var d := c + 1
			indices.append_array(PackedInt32Array([a, b, c, b, d, c]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var ground := MeshInstance3D.new()
	ground.name = "ContinuousNaturalForestFloor_%02d" % chunk_index
	ground.mesh = mesh
	var ground_material := ShaderMaterial.new()
	ground_material.shader = load("res://assets/forest/forest_ground.gdshader") as Shader
	ground.material_override = ground_material
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	add_child(ground)

func _build_ground_incrementally() -> void:
	const CHUNKS := 10
	for chunk in range(CHUNKS):
		var z_start := 47.0 - float(chunk) * 35.4
		var z_end := z_start - 35.4
		_build_ground_chunk(z_start, z_end, chunk)
		await get_tree().process_frame

func _set_lighting() -> void:
	var world := get_parent().get_node_or_null("ForestStageEnvironment/WorldEnvironment") as WorldEnvironment
	if world != null and world.environment != null:
		var env := world.environment
		env.fog_enabled = true
		env.fog_light_color = Color(0.48, 0.57, 0.43)
		env.fog_density = 0.00065
		env.fog_sky_affect = 0.035
		env.glow_enabled = true
		env.glow_intensity = 0.38
		env.glow_strength = 0.62
		env.glow_bloom = 0.055
		env.ambient_light_energy = 1.0
	var sun := get_parent().get_node_or_null("WorldLight") as DirectionalLight3D
	if sun != null:
		sun.light_color = Color(1.0, 0.91, 0.78)
		sun.light_energy = 1.38
		sun.shadow_enabled = true
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance = 58.0
		sun.directional_shadow_fade_start = 0.82
	for i in range(6):
		var light := OmniLight3D.new()
		light.name = "ForestBounce_%02d" % i
		light.position = Vector3(-3.2 if i % 2 == 0 else 3.2, 3.2, 18.0 - float(i) * 62.0)
		light.light_color = Color(0.66, 0.84, 0.48) if i % 2 == 0 else Color(1.0, 0.76, 0.52)
		light.light_energy = 0.16
		light.omni_range = 8.0
		light.shadow_enabled = false
		add_child(light)
