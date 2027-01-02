extends Node3D
## First forest presentation pass. All generated visuals are attached to the stage root.

const COURSE_START_Z := 43.0
const COURSE_END_Z := -309.0
const TREE_SIDES: Array[float] = [-1.0, 1.0]

func _ready() -> void:
	# The parent is still finalizing its children during this callback.
	# Defer all additions until the scene tree is ready.
	_build_stage.call_deferred()


func _build_stage() -> void:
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
	environment.fog_enabled = false
	environment.fog_light_color = Color(0.63, 0.76, 0.65)
	environment.fog_density = 0.004
	world.environment = environment
	stage_root.add_child(world)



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
	# Use ordinary MeshInstance3D nodes for the first visible tree pass.
	# This avoids MultiMesh culling/instance visibility ambiguity on mobile.
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.18
	trunk_mesh.bottom_radius = 0.30
	trunk_mesh.height = 5.8
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 1.45
	crown_mesh.height = 3.2
	var trunk_material := StandardMaterial3D.new()
	trunk_material.albedo_color = Color(0.25, 0.12, 0.055)
	trunk_material.roughness = 1.0
	var crown_material := StandardMaterial3D.new()
	crown_material.albedo_color = Color(0.10, 0.34, 0.09)
	crown_material.roughness = 0.94

	for i in range(28):
		var side: float = TREE_SIDES[i % 2]
		var row: int = int(i / 2)
		var z := 32.0 - float(row) * 23.0
		var x := side * 3.15
		var tree := Node3D.new()
		tree.name = "ForestTree_%02d" % i
		tree.position = Vector3(x, 0.0, z)
		stage_root.add_child(tree)

		var trunk := MeshInstance3D.new()
		trunk.mesh = trunk_mesh
		trunk.material_override = trunk_material
		trunk.position = Vector3(0.0, 2.9, 0.0)
		tree.add_child(trunk)

		var crown := MeshInstance3D.new()
		crown.mesh = crown_mesh
		crown.material_override = crown_material
		crown.position = Vector3(0.0, 5.6, 0.0)
		crown.scale = Vector3(1.0, 1.0, 1.0)
		tree.add_child(crown)

		var crown_side := MeshInstance3D.new()
		crown_side.mesh = crown_mesh
		crown_side.material_override = crown_material
		crown_side.position = Vector3(side * 0.72, 4.9, -0.45)
		crown_side.scale = Vector3(0.72, 0.78, 0.72)
		tree.add_child(crown_side)


func _add_understory(stage_root: Node3D) -> void:
	var bush_mesh := SphereMesh.new()
	bush_mesh.radius = 0.68
	bush_mesh.height = 1.0
	var bush_material := StandardMaterial3D.new()
	bush_material.albedo_color = Color(0.13, 0.34, 0.09)
	bush_material.roughness = 1.0
	for i in range(48):
		var side: float = TREE_SIDES[i % 2]
		var row: int = int(i / 2)
		var z := 28.0 - float(row) * 14.0
		var bush := MeshInstance3D.new()
		bush.name = "ForestBush_%02d" % i
		bush.mesh = bush_mesh
		bush.material_override = bush_material
		bush.position = Vector3(side * 3.55, 0.42, z)
		bush.scale = Vector3(1.0, 0.8, 1.15)
		stage_root.add_child(bush)


func _add_canopy_clouds(stage_root: Node3D) -> void:
	var cloud_mesh := SphereMesh.new()
	cloud_mesh.radius = 1.0
	cloud_mesh.height = 1.0
	var cloud_material := StandardMaterial3D.new()
	cloud_material.albedo_color = Color(0.92, 0.97, 1.0)
	cloud_material.roughness = 1.0
	cloud_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	for i in range(18):
		var cluster := Node3D.new()
		cluster.name = "VisibleCloud_%02d" % i
		var side: float = TREE_SIDES[i % 2]
		var z := 30.0 - float(int(i / 2)) * 38.0
		cluster.position = Vector3(side * 1.9, 7.2, z)
		stage_root.add_child(cluster)
		for part in range(3):
			var puff := MeshInstance3D.new()
			puff.mesh = cloud_mesh
			puff.material_override = cloud_material
			puff.position = Vector3(float(part - 1) * 1.0, float(part % 2) * 0.18, 0.0)
			puff.scale = Vector3(1.65, 0.42, 1.0)
			cluster.add_child(puff)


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
