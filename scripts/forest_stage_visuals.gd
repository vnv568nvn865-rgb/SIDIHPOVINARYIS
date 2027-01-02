extends Node3D
## Builds the fixed forest dressing once when the stage is loaded.
## Collision walls remain active; only their visible box meshes are hidden.

var _rng := RandomNumberGenerator.new()
var _bark: StandardMaterial3D
var _leaf_dark: StandardMaterial3D
var _leaf_mid: StandardMaterial3D
var _leaf_light: StandardMaterial3D
var _stone: StandardMaterial3D
var _root_material: StandardMaterial3D

func _ready() -> void:
	_rng.seed = 731942
	_prepare_materials()
	_hide_placeholder_dressing()
	_style_course_floor()
	_build_natural_boundaries()
	_build_canopy_ceiling()
	_tune_lighting()


func _prepare_materials() -> void:
	_bark = _mat(Color(0.19, 0.085, 0.038), 1.0)
	_root_material = _mat(Color(0.24, 0.12, 0.055), 1.0)
	_leaf_dark = _mat(Color(0.035, 0.16, 0.055), 0.96)
	_leaf_mid = _mat(Color(0.075, 0.27, 0.075), 0.94)
	_leaf_light = _mat(Color(0.16, 0.36, 0.095), 0.92)
	_stone = _mat(Color(0.22, 0.27, 0.19), 0.98)


func _mat(color: Color, roughness_value: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness_value
	return material


func _hide_placeholder_dressing() -> void:
	for wall_name in ["WestWall/Mesh", "EastWall/Mesh"]:
		var wall_mesh := get_parent().get_node_or_null(wall_name) as MeshInstance3D
		if wall_mesh != null:
			wall_mesh.visible = false
	var environment := get_parent().get_node_or_null("ForestStageEnvironment")
	if environment == null:
		return
	for group_name in ["ForestTrees", "ForestBushes", "CanopyClouds"]:
		var group := environment.get_node_or_null(group_name)
		if group != null:
			group.visible = false


func _style_course_floor() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 soil_dark : source_color = vec3(0.075, 0.105, 0.045);
uniform vec3 soil_mid : source_color = vec3(0.19, 0.22, 0.095);
uniform vec3 moss : source_color = vec3(0.20, 0.34, 0.105);
float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}
float value_noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash21(i);
    float b = hash21(i + vec2(1.0, 0.0));
    float c = hash21(i + vec2(0.0, 1.0));
    float d = hash21(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
void fragment() {
    vec2 p = UV * vec2(95.0, 520.0);
    float broad = value_noise(p * 0.11);
    float fine = value_noise(p * 0.72);
    float grain = value_noise(p * 2.8);
    float pattern = broad * 0.58 + fine * 0.29 + grain * 0.13;
    vec3 ground = mix(soil_dark, soil_mid, smoothstep(0.18, 0.82, pattern));
    float moss_mask = smoothstep(0.53, 0.79, value_noise(p * 0.31 + 17.0));
    ground = mix(ground, moss, moss_mask * 0.34);
    ALBEDO = ground;
    ROUGHNESS = 0.96;
}
"""
	var ground_material := ShaderMaterial.new()
	ground_material.shader = shader
	for node_name in ["FloorFront/Mesh", "FloorBack/Mesh", "FloorEnd/Mesh"]:
		var mesh_instance := get_parent().get_node_or_null(node_name) as MeshInstance3D
		if mesh_instance != null:
			mesh_instance.material_override = ground_material


func _build_natural_boundaries() -> void:
	var dressing := Node3D.new()
	dressing.name = "NaturalForestBoundary"
	get_parent().add_child.call_deferred(dressing)
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.20
	trunk_mesh.bottom_radius = 0.43
	trunk_mesh.height = 6.8
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 1.65
	crown_mesh.height = 3.2
	var shrub_mesh := SphereMesh.new()
	shrub_mesh.radius = 0.85
	shrub_mesh.height = 1.25
	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 0.62
	rock_mesh.height = 0.72
	var root_mesh := CylinderMesh.new()
	root_mesh.top_radius = 0.07
	root_mesh.bottom_radius = 0.19
	root_mesh.height = 1.65

	var row := 0
	for z in range(24, -310, -15):
		for side in [-1.0, 1.0]:
			var x: float = side * _rng.randf_range(4.0, 5.2)
			var trunk := _mesh_node("TreeTrunk_%02d_%d" % [row, int(side)], trunk_mesh, _bark)
			trunk.position = Vector3(x, 3.25, float(z) + _rng.randf_range(-2.0, 2.0))
			trunk.rotation.z = _rng.randf_range(-0.045, 0.045)
			trunk.scale = Vector3(_rng.randf_range(0.82, 1.22), _rng.randf_range(0.86, 1.16), _rng.randf_range(0.82, 1.22))
			dressing.add_child(trunk)

			for root_index in range(3):
				var root := _mesh_node("Root_%02d_%d_%d" % [row, int(side), root_index], root_mesh, _root_material)
				root.position = Vector3(x - side * 0.28, 0.28, float(z) + float(root_index - 1) * 0.42)
				root.rotation.z = side * _rng.randf_range(0.75, 1.15)
				root.rotation.y = _rng.randf_range(-0.5, 0.5)
				root.scale = Vector3(1.0, _rng.randf_range(0.75, 1.25), 1.0)
				dressing.add_child(root)

			var crown_center := Vector3(x, 6.25, float(z))
			_add_foliage_cluster(dressing, crown_mesh, crown_center, 1.0)
			_add_foliage_cluster(dressing, crown_mesh, crown_center + Vector3(-side * 1.0, -0.35, 0.75), 0.78)
			_add_foliage_cluster(dressing, crown_mesh, crown_center + Vector3(side * 0.75, 0.25, -0.8), 0.72)

			for shrub_index in range(2):
				var shrub := _mesh_node("Understory_%02d_%d_%d" % [row, int(side), shrub_index], shrub_mesh, _leaf_mid if shrub_index == 0 else _leaf_dark)
				shrub.position = Vector3(side * _rng.randf_range(3.65, 4.05), _rng.randf_range(0.42, 0.68), float(z) + _rng.randf_range(-5.0, 5.0))
				shrub.scale = Vector3(_rng.randf_range(0.85, 1.45), _rng.randf_range(0.65, 1.0), _rng.randf_range(0.9, 1.5))
				dressing.add_child(shrub)

			var rock := _mesh_node("ForestStone_%02d_%d" % [row, int(side)], rock_mesh, _stone)
			rock.position = Vector3(side * _rng.randf_range(3.7, 4.15), 0.24, float(z) + _rng.randf_range(-6.0, 6.0))
			rock.scale = Vector3(_rng.randf_range(0.65, 1.5), _rng.randf_range(0.45, 0.8), _rng.randf_range(0.7, 1.35))
			dressing.add_child(rock)
		row += 1


func _add_foliage_cluster(parent: Node3D, mesh: Mesh, position: Vector3, size: float) -> void:
	var colors: Array[StandardMaterial3D] = [_leaf_dark, _leaf_mid, _leaf_light]
	for i in range(3):
		var leaf := _mesh_node("CanopyLeaf", mesh, colors[i])
		leaf.position = position + Vector3(_rng.randf_range(-0.55, 0.55), _rng.randf_range(-0.35, 0.4), _rng.randf_range(-0.55, 0.55))
		leaf.scale = Vector3(size * _rng.randf_range(0.72, 1.15), size * _rng.randf_range(0.72, 1.12), size * _rng.randf_range(0.72, 1.15))
		parent.add_child(leaf)


func _mesh_node(node_name: String, mesh: Mesh, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	return instance


func _build_canopy_ceiling() -> void:
	var ceiling := MeshInstance3D.new()
	ceiling.name = "ClosedCanopyCeiling"
	var plane := PlaneMesh.new()
	plane.size = Vector2(9.6, 350.0)
	ceiling.mesh = plane
	ceiling.position = Vector3(0.0, 9.2, -130.0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.11, 0.22, 0.16)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 0.94
	material.emission_enabled = true
	material.emission = Color(0.025, 0.065, 0.045)
	material.emission_energy_multiplier = 0.32
	ceiling.material_override = material
	get_parent().add_child.call_deferred(ceiling)


func _tune_lighting() -> void:
	var light := get_parent().get_node_or_null("WorldLight") as DirectionalLight3D
	if light != null:
		light.light_color = Color(1.0, 0.91, 0.76)
		light.light_energy = 1.55
		light.shadow_enabled = true
		light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	var environment := get_parent().get_node_or_null("ForestStageEnvironment/WorldEnvironment") as WorldEnvironment
	if environment != null and environment.environment != null:
		environment.environment.fog_enabled = true
		environment.environment.fog_light_color = Color(0.47, 0.58, 0.43)
		environment.environment.fog_density = 0.006
		environment.environment.glow_enabled = true
		environment.environment.glow_intensity = 0.65
		environment.environment.glow_strength = 0.85
