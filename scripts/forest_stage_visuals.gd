extends Node3D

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
	rng.seed = 731942
	_hide_placeholder_art()
	_load_models()
	_build_tree_layers()
	_build_canopy()
	_build_grass()
	_build_roots()
	_build_ground()
	_set_lighting()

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

func _place(list: Array, mesh: Mesh, pos: Vector3, scale_value: float, yaw: float) -> void:
	var bounds := mesh.get_aabb()
	var basis := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale_value)
	pos.y = 0.205 - bounds.position.y * scale_value
	list.append(Transform3D(basis, pos))

func _batch(label: String, mesh: Mesh, transforms: Array) -> void:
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
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	node.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	add_child(node)

func _build_tree_layers() -> void:
	if trees.is_empty():
		return
	var groups: Array = []
	for i in range(trees.size()):
		groups.append([])
	for row in range(43):
		var z0 := 37.0 - float(row) * 8.1
		for side_index in range(2):
			var side := -1.0 if side_index == 0 else 1.0
			for depth in range(2):
				var variant := (row * 3 + side_index * 2 + depth) % trees.size()
				var x := 4.75 if depth == 0 else 7.45
				var pos := Vector3(side * x, 0.205, z0 + rng.randf_range(-2.0, 2.0) + float(depth) * 3.4)
				_place(groups[variant], trees[variant], pos, rng.randf_range(0.88, 1.22), rng.randf_range(-PI, PI))
	for i in range(groups.size()):
		_batch("QuaterniusTreeLayer_%02d" % i, trees[i], groups[i])

func _build_canopy() -> void:
	if leaves.is_empty():
		return
	var groups: Array = []
	for i in range(leaves.size()):
		groups.append([])
	for row in range(38):
		var z := 34.0 - float(row) * 9.25 + rng.randf_range(-1.5, 1.5)
		for side_index in range(2):
			var side := -1.0 if side_index == 0 else 1.0
			var variant := (row + side_index * 2) % leaves.size()
			var pos := Vector3(side * rng.randf_range(1.25, 1.8), rng.randf_range(-0.1, 0.3), z)
			_place(groups[variant], leaves[variant], pos, rng.randf_range(0.98, 1.2), rng.randf_range(-PI, PI))
	for i in range(groups.size()):
		_batch("NaturalCanopy_%02d" % i, leaves[i], groups[i])

func _build_grass() -> void:
	if grasses.is_empty():
		return
	var groups: Array = []
	for i in range(grasses.size()):
		groups.append([])
	for i in range(520):
		var side := -1.0 if i % 2 == 0 else 1.0
		var variant := i % grasses.size()
		var pos := Vector3(side * rng.randf_range(2.25, 7.6), 0.205, rng.randf_range(-305.0, 42.0))
		_place(groups[variant], grasses[variant], pos, rng.randf_range(0.7, 1.45), rng.randf_range(-PI, PI))
	for i in range(groups.size()):
		_batch("QuaterniusGrass_%02d" % i, grasses[i], groups[i])

func _build_roots() -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.035
	mesh.bottom_radius = 0.15
	mesh.height = 1.0
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.22, 0.12, 0.065)
	mat.roughness = 1.0
	var transforms: Array[Transform3D] = []
	for i in range(150):
		var side := -1.0 if i % 2 == 0 else 1.0
		var start := Vector3(side * rng.randf_range(4.2, 5.5), 0.24, rng.randf_range(-302.0, 38.0))
		var direction := Vector3(-side * rng.randf_range(0.35, 1.25), 0.0, rng.randf_range(-0.9, 0.9))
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
	roots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(roots)

func _build_ground() -> void:
	var xs := 24
	var zs := 710
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for zi in range(zs + 1):
		var t := float(zi) / float(zs)
		var z := 47.0 - t * 354.0
		for xi in range(xs + 1):
			var s := float(xi) / float(xs)
			var x := -4.0 + s * 8.0
			var edge := smoothstep(1.2, 4.0, absf(x))
			var h := (sin(z * 0.19 + x * 1.7) * 0.025 + sin(z * 0.071 - x * 2.1) * 0.032) * edge
			vertices.append(Vector3(x, 0.205 + h, z))
			normals.append(Vector3.UP)
			uvs.append(Vector2(s * 3.0, t * 90.0))
	for zi in range(zs):
		for xi in range(xs):
			var a := zi * (xs + 1) + xi
			var b := a + 1
			var c := a + xs + 1
			var d := c + 1
			indices.append_array(PackedInt32Array([a, c, b, b, c, d]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var ground := MeshInstance3D.new()
	ground.name = "ContinuousNaturalForestFloor"
	ground.mesh = mesh
	ground.material_override = load("res://assets/forest/forest_ground.gdshader")
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	add_child(ground)

func _set_lighting() -> void:
	var world := get_parent().get_node_or_null("ForestStageEnvironment/WorldEnvironment") as WorldEnvironment
	if world != null and world.environment != null:
		var env := world.environment
		env.fog_enabled = true
		env.fog_light_color = Color(0.57, 0.67, 0.50)
		env.fog_density = 0.0015
		env.fog_sky_affect = 0.08
		env.glow_enabled = true
		env.glow_intensity = 0.28
		env.glow_strength = 0.55
		env.glow_bloom = 0.04
		env.ambient_light_energy = 0.92
	var sun := get_parent().get_node_or_null("WorldLight") as DirectionalLight3D
	if sun != null:
		sun.light_color = Color(1.0, 0.88, 0.70)
		sun.light_energy = 1.22
		sun.shadow_enabled = true
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.directional_shadow_max_distance = 82.0
		sun.directional_shadow_fade_start = 0.84
	for i in range(4):
		var light := OmniLight3D.new()
		light.name = "ForestBounce_%02d" % i
		light.position = Vector3(-2.8 if i % 2 == 0 else 2.8, 4.4, 12.0 - float(i) * 82.0)
		light.light_color = Color(0.60, 0.82, 0.42) if i % 2 == 0 else Color(1.0, 0.72, 0.43)
		light.light_energy = 0.22
		light.omni_range = 7.0
		light.shadow_enabled = false
		add_child(light)
