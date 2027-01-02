extends Node3D
## Static forest art is sourced from an imported CC0 GLB bundle.
## Runtime work is limited to building a small number of MultiMesh batches once.

const FOREST_ASSETS: PackedScene = preload("res://assets/forest/kaykit_forest.glb")
const GROUND_TEXTURE_PATH := "res://assets/forest/ground_detail.svg"
const CANOPY_TEXTURE_PATH := "res://assets/forest/canopy_detail.svg"

var _rng := RandomNumberGenerator.new()
var _source_meshes: Dictionary = {}

func _ready() -> void:
	_rng.seed = 731942
	_hide_placeholder_dressing()
	_collect_asset_meshes()
	_build_static_forest_batches()
	_apply_ground_texture()
	_build_textured_canopy()
	_configure_static_lighting()


func _hide_placeholder_dressing() -> void:
	var parent := get_parent()
	for wall_name in ["WestWall/Mesh", "EastWall/Mesh"]:
		var wall_mesh := parent.get_node_or_null(wall_name) as MeshInstance3D
		if wall_mesh != null:
			wall_mesh.visible = false
	var environment := parent.get_node_or_null("ForestStageEnvironment")
	if environment != null:
		for group_name in ["ForestTrees", "ForestBushes", "CanopyClouds"]:
			var group := environment.get_node_or_null(group_name)
			if group != null:
				group.visible = false


func _collect_asset_meshes() -> void:
	var imported_scene := FOREST_ASSETS.instantiate()
	_collect_meshes_recursive(imported_scene)
	imported_scene.free()


func _collect_meshes_recursive(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh != null:
			_source_meshes[mesh_instance.name] = mesh_instance.mesh
	for child in node.get_children():
		_collect_meshes_recursive(child)


func _build_static_forest_batches() -> void:
	var placements: Dictionary = {}
	for mesh_name in _source_meshes.keys():
		placements[mesh_name] = []

	var tree_names := [
		"Tree_1_A_Color1", "Tree_1_C_Color1", "Tree_3_A_Color1",
		"Tree_3_C_Color1", "Tree_4_A_Color1", "Tree_4_C_Color1"
	]
	for row in range(32):
		for side_index in range(2):
			var side := -1.0 if side_index == 0 else 1.0
			var tree_name: String = tree_names[(row * 2 + side_index * 3) % tree_names.size()]
			var tree_position := Vector3(side * _rng.randf_range(3.35, 3.82), 0.2, 34.0 - float(row) * 11.8 + _rng.randf_range(-2.0, 2.0))
			_add_placement(placements, tree_name, tree_position, _rng.randf_range(0.88, 1.12), _rng.randf_range(-0.3, 0.3))

	var bush_names := ["Bush_1_E_Color1", "Bush_3_B_Color1"]
	for bush_index in range(44):
		var bush_side := -1.0 if bush_index % 2 == 0 else 1.0
		var bush_name: String = bush_names[bush_index % bush_names.size()]
		var bush_position := Vector3(bush_side * _rng.randf_range(3.25, 3.82), 0.2, _rng.randf_range(-302.0, 34.0))
		_add_placement(placements, bush_name, bush_position, _rng.randf_range(0.78, 1.18), _rng.randf_range(-PI, PI))

	for grass_index in range(110):
		var grass_side := -1.0 if grass_index % 2 == 0 else 1.0
		var grass_position := Vector3(grass_side * _rng.randf_range(2.75, 3.65), 0.2, _rng.randf_range(-302.0, 36.0))
		_add_placement(placements, "Grass_2_D_Color1", grass_position, _rng.randf_range(0.72, 1.18), _rng.randf_range(-PI, PI))

	var rock_names := [
		"Rock_1_D_Color1", "Rock_1_J_Color1", "Rock_2_C_Color1",
		"Rock_2_G_Color1", "Rock_3_E_Color1", "Rock_3_L_Color1", "Rock_3_Q_Color1"
	]
	for rock_index in range(42):
		var rock_side := -1.0 if rock_index % 2 == 0 else 1.0
		var rock_name: String = rock_names[rock_index % rock_names.size()]
		var rock_position := Vector3(rock_side * _rng.randf_range(3.45, 3.88), 0.2, _rng.randf_range(-302.0, 34.0))
		_add_placement(placements, rock_name, rock_position, _rng.randf_range(0.32, 0.5), _rng.randf_range(-PI, PI))

	for mesh_name in placements.keys():
		var transforms: Array = placements[mesh_name]
		if transforms.is_empty() or not _source_meshes.has(mesh_name):
			continue
		_create_multimesh_batch(String(mesh_name), _source_meshes[mesh_name] as Mesh, transforms)


func _add_placement(placements: Dictionary, mesh_name: String, position: Vector3, scale_value: float, yaw: float) -> void:
	if not placements.has(mesh_name):
		return
	var basis := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale_value)
	var source_mesh := _source_meshes[mesh_name] as Mesh
	var bounds := source_mesh.get_aabb()
	var grounded_position := position
	grounded_position.y = 0.2 - bounds.position.y * scale_value
	var transform := Transform3D(basis, grounded_position)
	(placements[mesh_name] as Array).append(transform)


func _create_multimesh_batch(batch_name: String, source_mesh: Mesh, transforms: Array) -> void:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = source_mesh
	multimesh.instance_count = transforms.size()
	multimesh.visible_instance_count = transforms.size()
	for index in range(transforms.size()):
		multimesh.set_instance_transform(index, transforms[index])

	var batch := MultiMeshInstance3D.new()
	batch.name = "StaticBatch_" + batch_name
	batch.multimesh = multimesh
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	batch.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	add_child(batch)


func _apply_ground_texture() -> void:
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_texture = load(GROUND_TEXTURE_PATH) as Texture2D
	ground_material.roughness = 0.98
	ground_material.uv1_scale = Vector3(1.8, 22.0, 1.0)
	ground_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	for node_name in ["FloorFront/Mesh", "FloorBack/Mesh", "FloorEnd/Mesh"]:
		var floor_mesh := get_parent().get_node_or_null(node_name) as MeshInstance3D
		if floor_mesh != null:
			floor_mesh.material_override = ground_material
			floor_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_textured_canopy() -> void:
	var ceiling := MeshInstance3D.new()
	ceiling.name = "ForestCanopyCeiling"
	var plane := PlaneMesh.new()
	plane.size = Vector2(9.8, 355.0)
	ceiling.mesh = plane
	ceiling.position = Vector3(0.0, 12.0, -130.0)
	var material := StandardMaterial3D.new()
	material.albedo_texture = load(CANOPY_TEXTURE_PATH) as Texture2D
	material.albedo_color = Color(0.78, 0.9, 0.72)
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.uv1_scale = Vector3(2.0, 36.0, 1.0)
	material.emission_enabled = true
	material.emission = Color(0.08, 0.14, 0.065)
	material.emission_energy_multiplier = 0.22
	ceiling.material_override = material
	ceiling.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ceiling)


func _configure_static_lighting() -> void:
	var environment_node := get_parent().get_node_or_null("ForestStageEnvironment/WorldEnvironment") as WorldEnvironment
	if environment_node != null and environment_node.environment != null:
		var environment := environment_node.environment
		environment.fog_enabled = true
		environment.fog_light_color = Color(0.48, 0.59, 0.43)
		environment.fog_density = 0.004
		environment.glow_enabled = true
		environment.glow_intensity = 0.48
		environment.glow_strength = 0.72
	var world_light := get_parent().get_node_or_null("WorldLight") as DirectionalLight3D
	if world_light != null:
		world_light.light_color = Color(1.0, 0.94, 0.82)
		world_light.light_energy = 1.15
		world_light.shadow_enabled = true
		world_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		world_light.directional_shadow_max_distance = 48.0
		world_light.directional_shadow_fade_start = 0.82
