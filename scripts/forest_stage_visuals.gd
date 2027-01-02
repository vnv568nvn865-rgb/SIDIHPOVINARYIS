extends Node3D
## Applies materials and lighting settings to existing gameplay geometry only.
## Static forest meshes and sky are stored in forest_stage_environment.tscn.

func _ready() -> void:
	_style_existing_course()


func _style_existing_course() -> void:
	var stage_root := get_parent() as Node3D
	if stage_root == null:
		push_error("ForestStageVisuals requires a Node3D stage root.")
		return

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
