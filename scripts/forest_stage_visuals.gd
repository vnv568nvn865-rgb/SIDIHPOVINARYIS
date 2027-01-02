extends Node3D
## First forest-biome art pass. Geometry is shared through MultiMesh to keep draw calls low.

const COURSE_START_Z := 43.0
const COURSE_END_Z := -309.0
const TREE_SIDES := [-1.0, 1.0]

func _ready() -> void:
	_setup_environment()
	_style_existing_course()
	_add_tree_belts()
	_add_understory()
	_add_canopy_clouds()
	_add_ground_details()


func _setup_environment() -> void:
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
	environment.ambient_light_energy = 0.72
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.42
	environment.glow_strength = 0.72
	environment.glow_bloom = 0.08
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.63, 0.76, 0.65)
	environment.fog_density = 0.006
	world.environment = environment
	add_child(world)

	# A real ceiling closes the play space; its sky-like finish and cloud layer
	# preserve the illusion of an open forest canopy.
	var ceiling := MeshInstance3D.new()
	var ceiling_mesh := BoxMesh.new()
	ceiling_mesh.size = Vector3(28.0, 0.5, 370.0)
	ceiling.mesh = ceiling_mesh
	ceiling.position = Vector3(0.0, 10.5, -132.0)
	var ceiling_material := StandardMaterial3D.new()
	ceiling_material.albedo_color = Color(0.48, 0.69, 0.76)
	ceiling_material.roughness = 1.0
	ceiling.material_override = ceiling_material
	add_child(ceiling)


func _style_existing_course() -> void:
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_color = Color(0.19, 0.27, 0.15)
	floor_material.roughness = 1.0
	floor_material.uv1_scale = Vector3(2.0, 2.0, 2.0)
	var stage_root := get_parent() as Node3D
	for node_name in ["FloorFront/Mesh", "FloorBack/Mesh", "FloorEnd/Mesh"]:
		var mesh_instance := stage_root.get_node_or_null(node_name) as MeshInstance3D
		if mesh_instance != null:
			mesh_instance.material_override = floor_material

	var wall_material := StandardMaterial3D.new()
	wall_material.albedo_color = Color(0.12, 0.22, 0.13)
	wall_material.roughness = 0.96
	for node_name in ["WestWall/Mesh", "EastWall/Mesh"]:
		var wall_mesh := stage_root.get_node_or_null(node_name) as MeshInstance3D
		if wall_mesh != null:
			wall_mesh.material_override = wall_material

	var light := stage_root.get_node_or_null("WorldLight") as DirectionalLight3D
	if light != null:
		light.light_color = Color(1.0, 0.91, 0.73)
		light.light_energy = 1.35
		light.shadow_enabled = true
		light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS


func _add_tree_belts() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 17012027
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.22
	trunk_mesh.bottom_radius = 0.38
	trunk_mesh.height = 5.4
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 1.9
	crown_mesh.height = 3.8
	var trunk_material := StandardMaterial3D.new()
	trunk_material.albedo_color = Color(0.24, 0.13, 0.065)
	trunk_material.roughness = 1.0
	var crown_materials: Array[Material] = []
	for color in [Color(0.10, 0.31, 0.12), Color(0.15, 0.39, 0.14), Color(0.22, 0.45, 0.17)]:
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.94
		crown_materials.append(material)

	var trunks := _make_multimesh(trunk_mesh, trunk_material, 72)
	var crowns_a := _make_multimesh(crown_mesh, crown_materials[0], 72)
	var crowns_b := _make_multimesh(crown_mesh, crown_materials[1], 72)
	for i in range(72):
		var z := lerpf(COURSE_START_Z, COURSE_END_Z, float(i) / 71.0) + rng.randf_range(-2.0, 2.0)
		var side := TREE_SIDES[i % 2]
		var x := side * rng.randf_range(2.55, 3.15)
		var height_scale := rng.randf_range(0.82, 1.24)
		var tree_pos := Vector3(x, 2.7 * height_scale, z)
		trunks.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1.0, height_scale, 1.0)), tree_pos))
		crowns_a.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1.0, height_scale, 1.0)), tree_pos + Vector3(0.0, 3.0 * height_scale, 0.0)))
		crowns_b.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(0.72, 0.76, 0.72)), tree_pos + Vector3(side * 0.85, 2.25 * height_scale, -0.45)))
	add_child(trunks)
	add_child(crowns_a)
	add_child(crowns_b)


func _add_understory() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 481516
	var bush_mesh := SphereMesh.new()
	bush_mesh.radius = 0.8
	bush_mesh.height = 1.2
	var bush_material := StandardMaterial3D.new()
	bush_material.albedo_color = Color(0.17, 0.34, 0.12)
	bush_material.roughness = 1.0
	var bushes := _make_multimesh(bush_mesh, bush_material, 150)
	for i in range(150):
		var z := rng.randf_range(COURSE_END_Z, COURSE_START_Z)
		var side := TREE_SIDES[i % 2]
		var x := side * rng.randf_range(2.75, 3.45)
		var scale := Vector3(rng.randf_range(0.7, 1.5), rng.randf_range(0.65, 1.15), rng.randf_range(0.7, 1.4))
		bushes.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(scale), Vector3(x, 0.35, z)))
	add_child(bushes)


func _add_canopy_clouds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20270102
	var cloud_mesh := SphereMesh.new()
	cloud_mesh.radius = 1.0
	cloud_mesh.height = 1.0
	var cloud_material := StandardMaterial3D.new()
	cloud_material.albedo_color = Color(0.82, 0.91, 0.92, 0.78)
	cloud_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cloud_material.roughness = 1.0
	var clouds := _make_multimesh(cloud_mesh, cloud_material, 48)
	for i in range(48):
		var z := rng.randf_range(COURSE_END_Z, COURSE_START_Z)
		var x := rng.randf_range(-3.2, 3.2)
		var scale := Vector3(rng.randf_range(1.5, 3.0), rng.randf_range(0.28, 0.62), rng.randf_range(1.2, 2.4))
		clouds.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(scale), Vector3(x, 8.2, z)))
	add_child(clouds)


func _add_ground_details() -> void:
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
		var side := TREE_SIDES[i % 2]
		var x := side * rng.randf_range(3.0, 3.55)
		var z := rng.randf_range(COURSE_END_Z, COURSE_START_Z)
		var scale := Vector3(rng.randf_range(0.5, 1.6), rng.randf_range(0.35, 0.8), rng.randf_range(0.5, 1.4))
		stones.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(scale), Vector3(x, 0.12, z)))
	add_child(stones)


func _make_multimesh(mesh: Mesh, material: Material, count: int) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = count
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multi
	instance.material_override = material
	# Keep generated forest geometry inside a reliable visibility bound.
	instance.custom_aabb = AABB(Vector3(-15.0, -1.0, -315.0), Vector3(30.0, 20.0, 365.0))
	return instance
