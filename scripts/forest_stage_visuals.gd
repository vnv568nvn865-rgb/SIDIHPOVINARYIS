extends Node3D

signal preparation_finished(success: bool, details: String)

const TREE_IMPOSTOR_PATH := "res://assets/forest/impostor_tree.svg"
const GRASS_IMPOSTOR_PATH := "res://assets/forest/impostor_grass.svg"

var rng := RandomNumberGenerator.new()
var tree_impostor: Texture2D
var grass_impostor: Texture2D
const CHUNK_COUNT := 10
const CHUNK_START_Z := 47.0
const CHUNK_LENGTH := 35.4
var _tree_shadow_batches: Array[MultiMeshInstance3D] = []
var _shadow_update_elapsed := 0.0

func _ready() -> void:
	# Keep the first gameplay frame responsive: prepare the environment in
	# small steps instead of doing all imports and mesh generation at once.
	set_process(false)
	call_deferred("_prepare_forest")

func _prepare_forest() -> void:
	rng.seed = 731942
	var prep_started := Time.get_ticks_msec()
	print("[FOREST_PREP] begin; forest_detail_mode=prebaked_impostors; estimated_tree_grass_triangles_under_2000")
	await get_tree().process_frame
	await _load_models_incrementally()
	_log_prep_phase("asset_load", prep_started)
	await get_tree().process_frame
	if tree_impostor == null or grass_impostor == null:
		var reason := "Forest impostor textures did not load."
		push_error(reason)
		preparation_finished.emit(false, reason)
		return
	_build_tree_layers()
	_log_prep_phase("tree_batches", prep_started)
	await get_tree().process_frame
	_build_canopy()
	_log_prep_phase("canopy_batches", prep_started)
	await get_tree().process_frame
	_build_grass()
	_log_prep_phase("grass_batches", prep_started)
	await get_tree().process_frame
	_build_roots()
	await get_tree().process_frame
	_build_rocks()
	_log_prep_phase("roots_rocks", prep_started)
	await get_tree().process_frame
	await _build_ground_incrementally()
	_log_prep_phase("ground", prep_started)
	await get_tree().process_frame
	_set_lighting()
	_apply_mobile_view_distance()
	_update_near_tree_shadows()
	await get_tree().process_frame
	_hide_placeholder_art()
	set_process(true)
	_log_prep_phase("complete", prep_started)
	print("[FOREST_READY] Environment preparation completed. static_memory=%d video_memory=%d" % [Performance.get_monitor(Performance.MEMORY_STATIC), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)])
	preparation_finished.emit(true, "Forest environment is ready.")

func _process(delta: float) -> void:
	_shadow_update_elapsed += delta
	if _shadow_update_elapsed >= 0.75:
		_shadow_update_elapsed = 0.0
		_update_near_tree_shadows()

func _chunk_for_z(z: float) -> int:
	return clampi(int(floor((CHUNK_START_Z - z) / CHUNK_LENGTH)), 0, CHUNK_COUNT - 1)

func _log_prep_phase(label: String, started_ms: int) -> void:
	print("[FOREST_PREP] phase=%s elapsed_ms=%d static_memory=%d video_memory=%d objects=%d" % [
		label,
		Time.get_ticks_msec() - started_ms,
		Performance.get_monitor(Performance.MEMORY_STATIC),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),
		Performance.get_monitor(Performance.OBJECT_COUNT)
	])

func _apply_mobile_view_distance() -> void:
	var player := get_parent().get_node_or_null("Player")
	if player != null:
		var camera := player.get_node_or_null("CameraPivot/Camera3D") as Camera3D
		if camera != null:
			camera.far = 90.0

func _update_near_tree_shadows() -> void:
	if _tree_shadow_batches.is_empty():
		return
	var player := get_parent().get_node_or_null("Player") as Node3D
	if player == null:
		return
	for batch in _tree_shadow_batches:
		if not is_instance_valid(batch):
			continue
		var chunk := int(batch.get_meta("forest_chunk", 99))
		var chunk_center := CHUNK_START_Z - (float(chunk) + 0.5) * CHUNK_LENGTH
		var near_player := absf(player.global_position.z - chunk_center) <= 55.0
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if near_player else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _load_models_incrementally() -> void:
	tree_impostor = load(TREE_IMPOSTOR_PATH) as Texture2D
	grass_impostor = load(GRASS_IMPOSTOR_PATH) as Texture2D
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

func _batch(label: String, mesh: Mesh, transforms: Array, shadows: bool = true, material_override: Material = null) -> MultiMeshInstance3D:
	if mesh == null or transforms.is_empty():
		return null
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
	node.material_override = material_override
	node.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	add_child(node)
	return node

func _make_impostor_material(texture: Texture2D) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.alpha_scissor_threshold = 0.18
	material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return material

func _build_tree_layers() -> void:
	# Each complete tree is a pre-rendered image on one camera-facing quad:
	# two triangles instead of thousands of branch/leaf triangles.
	var quad := QuadMesh.new()
	quad.size = Vector2(5.4, 8.8)
	var material := _make_impostor_material(tree_impostor)
	var groups: Array = []
	for _chunk in range(CHUNK_COUNT):
		groups.append([])
	for row in range(43):
		var z0 := 37.0 - float(row) * 8.1
		for side_index in range(2):
			var side := -1.0 if side_index == 0 else 1.0
			for depth in range(3):
				var x: float = [4.65, 6.45, 8.55][depth]
				var pos := Vector3(side * x, 4.55, z0 + rng.randf_range(-2.8, 2.8) + float(depth) * 2.2)
				var scale_value := rng.randf_range(0.82, 1.18)
				var yaw := rng.randf_range(-0.12, 0.12)
				var basis := Basis(Vector3.UP, yaw).scaled(Vector3(scale_value, scale_value, scale_value))
				groups[_chunk_for_z(pos.z)].append(Transform3D(basis, pos))
	for chunk in range(CHUNK_COUNT):
		_batch("ForestTreeImpostors_C%02d" % chunk, quad, groups[chunk], false, material)

func _build_canopy() -> void:
	# Canopy is already part of each tree impostor texture; no duplicate meshes.

func _build_grass() -> void:
	# Sparse, small grass cards replace hundreds of full 3D grass meshes.
	var quad := QuadMesh.new()
	quad.size = Vector2(0.72, 0.95)
	var material := _make_impostor_material(grass_impostor)
	var groups: Array = []
	for _chunk in range(CHUNK_COUNT):
		groups.append([])
	for i in range(220):
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := rng.randf_range(2.25, 8.4)
		var pos := Vector3(side * x, 0.48, rng.randf_range(-306.0, 42.0))
		var scale_value := rng.randf_range(0.65, 1.05)
		var basis := Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3(scale_value, scale_value, scale_value))
		groups[_chunk_for_z(pos.z)].append(Transform3D(basis, pos))
	for chunk in range(CHUNK_COUNT):
		_batch("ForestGrassCards_C%02d" % chunk, quad, groups[chunk], false, material)

func _build_roots() -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.035
	mesh.bottom_radius = 0.15
	mesh.height = 1.0
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.22, 0.12, 0.065)
	mat.roughness = 1.0
	var groups: Array = []
	for _chunk in range(CHUNK_COUNT):
		groups.append([])
	for i in range(190):
		var side := -1.0 if i % 2 == 0 else 1.0
		var start := Vector3(side * rng.randf_range(4.15, 7.2), 0.24, rng.randf_range(-302.0, 38.0))
		var direction := Vector3(-side * rng.randf_range(0.35, 1.25), 0.0, rng.randf_range(-1.15, 1.15))
		var basis := Basis(Quaternion(Vector3.UP, direction.normalized())).scaled(Vector3(1.0, direction.length(), 1.0))
		groups[_chunk_for_z(start.z)].append(Transform3D(basis, start + direction * 0.5))
	for chunk in range(CHUNK_COUNT):
		_batch("NaturalExposedRoots_C%02d" % chunk, mesh, groups[chunk], false, mat)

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
	var groups: Array = []
	for _chunk in range(CHUNK_COUNT):
		groups.append([])
	for i in range(145):
		var side := -1.0 if i % 2 == 0 else 1.0
		var scale_value := rng.randf_range(0.38, 1.25)
		var pos := Vector3(side * rng.randf_range(3.8, 8.4), 0.26, rng.randf_range(-304.0, 40.0))
		var basis := Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3(scale_value * rng.randf_range(0.8, 1.35), scale_value, scale_value))
		groups[_chunk_for_z(pos.z)].append(Transform3D(basis, pos))
	for chunk in range(CHUNK_COUNT):
		_batch("IrregularForestStones_C%02d" % chunk, rock, groups[chunk], false, mat)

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
