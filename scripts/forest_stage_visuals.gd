extends Node3D
## First forest presentation pass. All generated visuals are attached to the stage root.

const COURSE_START_Z := 43.0
const COURSE_END_Z := -309.0
const TREE_SIDES := [-1.0, 1.0]

func _ready() -> void:
	var stage_root := get_parent() as Node3D
	if stage_root == null:
		push_error("ForestStageVisuals requires a Node3D stage root.")
		return
	_setup_environment(stage_root)
	_style_existing_course(stage_root)
	_add_tree_belts(stage_root)
	_add_understory(stage_root)
	_add_canopy_clouds(stage_root)
	_add_ground_details(stage_root)


func _setup_environment(stage_root: Node3D) -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.18, 0.43, 0.68)
	sky_material.sky_horizon_color = Color(0.72, 0.84, 0.88)
	sky_material.ground_bottom_color = Color(0.16, 0.25, 0.16)
	sky_material.ground_horizon_color = Color(0.48, 0.59, 0.42)
	sky.sky_material = sky_material
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.85
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.5
	environment.glow_strength = 0.8
	environment.glow_bloom = 0.1
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.63, 0.76, 0.65)
	environment.fog_density = 0.004
	world.environment = environment
	stage_root.add_child(world)

	# The closed roof is deliberately finished like a blue sky, not left as a flat ceiling.
	var ceiling := MeshInstance3D.new()
	var ceiling_mesh := BoxMesh.new()
	ceiling_mesh.size = Vector3(28.0, 0.5, 370.0)
	ceiling.mesh = ceiling_mesh
	ceiling.position = Vector3(0.0, 10.5, -132.0)
	var ceiling_material := StandardMaterial3D.new()
	ceiling_material.albedo_color = Color(0.36, 0.67, 0.82)
	ceiling_material.emission_enabled = true
	ceiling_material.emission = Color(0.12, 0.24, 0.31)
	ceiling_material.emission_energy_multiplier = 0.35
	ceiling_material.roughness = 1.0
	ceiling.material_override = ceiling_material
	stage_root.add_child(ceiling)


func _style_existing_course(stage_root: Node3D) -> void:
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_color = Color(0.16, 0.29, 0.12)
	floor_material.roughness = 1.0
	floor_material.uv1_scale = Vector3(2.0, 2.0, 2.0)
	for node_name in ["FloorFront/Mesh", "FloorBack/Mesh", "FloorEnd/Mesh"]:
		var mesh_instance := stage_root.get_node_or_null(node_name) as MeshInstance3D
		if mesh_instance != null:
			mesh_instance.material_override = floor_material

	var wall_material := StandardMaterial3D.new()
	wall_material.albedo_color = Color(0.10, 0.25, 0.12)
	wall_material.roughness = 0.96
	for node_name in ["WestWall/Mesh", "EastWall/Mesh"]:
		var wall_mesh := stage_root.get_node_or_null(node_name) as MeshInstance3D
		if wall_mesh != null:
			wall_mesh.material_override = wall_material

	var light := stage_root.get_node_or_null("WorldLight") as DirectionalLight3D
	if light != null:
		light.light_color = Color(1.0, 0.91, 0.73)
		light.light_energy = 1.5
		light.shadow_enabled = true
		light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS


func _add_tree_belts(stage_root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 17012027
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.20
	trunk_mesh.bottom_radius = 0.34
	trunk_mesh.height = 7.2
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 1.65
	crown_mesh.height = 3.8
	var trunk_material := StandardMaterial3D.new()
	trunk_material.albedo_color = Color(0.25, 0.12, 0.055)
	trunk_material.roughness = 1.0
	var crown_materials: Array[Material] = []
	for color in [Color(0.07, 0.27, 0.08), Color(0.12, 0.38, 0.10), Color(0.22, 0.46, 0.14)]:
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.94
		crown_materials.append(material)

	var trunks := _make_multimesh(trunk_mesh, trunk_material, 56)
	var crowns_a := _make_multimesh(crown_mesh, crown_materials[0], 56)
	var crowns_b := _make_multimesh(crown_mesh, crown_materials[1], 56)
	for i in range(56):
		var z := lerpf(COURSE_START_Z, COURSE_END_Z, float(i) / 55.0) + rng.randf_range(-1.8, 1.8)
		var side: float = TREE_SIDES[i % 2]
		var x := side * rng.randf_range(2.65, 3.15)
		var height_scale := rng.randf_range(0.9, 1.18)
		var tree_pos := Vector3(x, 3.6 * height_scale, z)
		trunks.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1.0, height_scale, 1.0)), tree_pos))
		crowns_a.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1.0, height_scale, 1.0)), tree_pos + Vector3(0.0, 3.6 * height_scale, 0.0)))
		crowns_b.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(0.72, 0.78, 0.72)), tree_pos + Vector3(side * 0.72, 2.8 * height_scale, -0.55)))
	stage_root.add_child(trunks)
	stage_root.add_child(crowns_a)
	stage_root.add_child(crowns_b)


func _add_understory(stage_root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 481516
	var bush_mesh := SphereMesh.new()
	bush_mesh.radius = 0.72
	bush_mesh.height = 1.1
	var bush_material := StandardMaterial3D.new()
	bush_material.albedo_color = Color(0.13, 0.34, 0.09)
	bush_material.roughness = 1.0
	var bushes := _make_multimesh(bush_mesh, bush_material, 120)
	for i in range(120):
		var z := rng.randf_range(COURSE_END_Z, COURSE_START_Z)
		var side: float = TREE_SIDES[i % 2]
		var x := side * rng.randf_range(2.85, 3.5)
		var scale := Vector3(rng.randf_range(0.8, 1.45), rng.randf_range(0.7, 1.15), rng.randf_range(0.8, 1.4))
		bushes.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(scale), Vector3(x, 0.42, z)))
	stage_root.add_child(bushes)


func _add_canopy_clouds(stage_root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20270102
	var cloud_mesh := SphereMesh.new()
	cloud_mesh.radius = 1.0
	cloud_mesh.height = 1.0
	var cloud_material := StandardMaterial3D.new()
	cloud_material.albedo_color = Color(0.88, 0.95, 0.97)
	cloud_material.roughness = 1.0
	cloud_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var clouds := _make_multimesh(cloud_mesh, cloud_material, 54)
	for i in range(54):
		var z := rng.randf_range(COURSE_END_Z, COURSE_START_Z)
		var x := rng.randf_range(-3.0, 3.0)
		var scale := Vector3(rng.randf_range(1.6, 2.8), rng.randf_range(0.25, 0.48), rng.randf_range(1.0, 2.0))
		clouds.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(scale), Vector3(x, 8.1, z)))
	stage_root.add_child(clouds)


func _add_ground_details(stage_root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	var stone_mesh := SphereMesh.new()
	stone_mesh.radius = 0.28
	stone_mesh.height = 0.35
	var stone_material := StandardMaterial3D.new()
	stone_material.albedo_color = Color(0.31, 0.34, 0.25)
	stone_material.roughness = 1.0
	var stones := _make_multimesh(stone_mesh, stone_material, 90)
	for i in range(90):
		var side: float = TREE_SIDES[i % 2]
		var x := side * rng.randf_range(3.0, 3.55)
		var z := rng.randf_range(COURSE_END_Z, COURSE_START_Z)
		var scale := Vector3(rng.randf_range(0.5, 1.6), rng.randf_range(0.35, 0.8), rng.randf_range(0.5, 1.4))
		stones.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(scale), Vector3(x, 0.12, z)))
	stage_root.add_child(stones)


func _make_multimesh(mesh: Mesh, material: Material, count: int) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = count
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multi
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	instance.custom_aabb = AABB(Vector3(-15.0, -1.0, -315.0), Vector3(30.0, 20.0, 365.0))
	return instance
