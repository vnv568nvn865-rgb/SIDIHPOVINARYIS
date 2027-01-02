extends Node3D
## Reusable, audio-free effects library for the Mobile renderer.
## Effects are event-driven; no expensive full-screen shader runs every frame.

@export var enable_demo_ambience := true

var player: PlayerController
var camera: Camera3D
var world_environment: WorldEnvironment
var environment: Environment
var _base_fov := 82.0
var _base_ambient := 0.85
var _base_glow := 0.5
var _base_exposure := 1.0
var _shake_time := 0.0
var _shake_strength := 0.0
var _effect_time := 0.0
var _state_time := 0.0
var _state_name := ""
var _screen_layer: CanvasLayer
var _screen_overlay: ColorRect
var _ground_overlay: MeshInstance3D
var _ground_shader: ShaderMaterial
var _weather_particles: GPUParticles3D
var _current_weather := "calm"

const LIGHT_EFFECTS := ["Bloom", "Strobe", "Volumetric", "Reflection", "Darkness", "Contrast", "Laser", "Glow", "Dusk", "Shadow", "Blind", "Neon", "Candle", "Dim", "Flash", "Pierce", "Mirage", "Halo", "Flare", "Eclipse"]
const TEXTURE_EFFECTS := ["Wet", "Rusty", "Rough", "Smooth", "Dust", "Sparks", "Snow", "Mud", "Glass", "Metal", "Rock", "Flesh", "Ice", "Ash", "Sponge", "Cloth", "Marble", "Sludge", "Oil", "Viscous"]
const MOVEMENT_EFFECTS := ["Heavy", "Stagger", "Dash", "Launch", "Bounce", "Shake", "KungFu", "Crawl", "Fall", "Spin", "Slide", "Brake", "Twitch", "Grapple", "Escape", "Sprint", "Trip", "Pull", "Push", "Stop"]
const CAMERA_EFFECTS := ["ZoomIn", "ZoomOut", "Dutch", "Freeze", "Warp", "Shake", "Follow", "Glitch", "FOV", "Drift"]
const WEATHER_EFFECTS := ["Storm", "Frost", "Fog", "Lava", "Gravity", "Void", "Invert", "Chaos", "Collapse", "Calm"]
const STATE_EFFECTS := ["Madness", "Fatigue", "Fear", "Rush", "Shock", "Confusion", "Resist", "Flee", "Fade", "Absurd"]

func _ready() -> void:
	player = get_parent().get_node_or_null("Player") as PlayerController
	if player == null:
		push_warning("GameEffects: Player node not found.")
		return
	camera = player.get_node_or_null("CameraPivot/Camera3D") as Camera3D
	world_environment = get_parent().get_node_or_null("ForestStageEnvironment/WorldEnvironment") as WorldEnvironment
	if world_environment != null and world_environment.environment != null:
		environment = world_environment.environment.duplicate() as Environment
		world_environment.environment = environment
		_base_ambient = environment.ambient_light_energy
		_base_glow = environment.glow_intensity
	if camera != null:
		_base_fov = camera.fov
	_create_screen_overlay()
	_create_ground_surface_layer()
	_create_weather_particles()
	player.damage_received.connect(_on_damage_received)
	player.shield_changed.connect(_on_shield_changed)
	player.health_changed.connect(_on_health_changed)

func _process(delta: float) -> void:
	if _shake_time > 0.0 and camera != null:
		_shake_time = maxf(0.0, _shake_time - delta)
		var fade := _shake_time / 0.35
		camera.h_offset = randf_range(-1.0, 1.0) * _shake_strength * fade
		camera.v_offset = randf_range(-1.0, 1.0) * _shake_strength * fade
		if _shake_time <= 0.0:
			camera.h_offset = 0.0
			camera.v_offset = 0.0
	if _effect_time > 0.0:
		_effect_time = maxf(0.0, _effect_time - delta)
		if _effect_time <= 0.0:
			_restore_light_baseline()
	if _state_time > 0.0:
		_state_time = maxf(0.0, _state_time - delta)
		if _state_time <= 0.0:
			clear_state_effect()
	if enable_demo_ambience and player != null:
		set_texture_effect("Wet" if player.in_water else "Rough", 0.82)

func apply_light_effect(effect_name: String, strength: float = 1.0, duration: float = 2.0) -> void:
	var key := effect_name.to_lower()
	var power := clampf(strength, 0.0, 2.0)
	if environment == null:
		return
	_effect_time = maxf(0.0, duration)
	match key:
		"bloom", "glow", "halo", "flare":
			environment.glow_enabled = true
			environment.glow_intensity = 0.8 + power * 0.55
			environment.glow_bloom = 0.18 + power * 0.12
		"strobe", "flash", "blind":
			_flash_screen(Color(1.0, 0.96, 0.82, 0.72 * power), 0.12)
			environment.ambient_light_energy = 1.4
		"darkness", "dim", "eclipse":
			environment.ambient_light_energy = maxf(0.08, _base_ambient * (0.35 if key != "eclipse" else 0.12))
			environment.tonemap_exposure = 0.72
		"contrast", "neon", "laser", "pierce":
			environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
			environment.tonemap_exposure = 1.12
			environment.glow_enabled = true
			environment.glow_intensity = 0.95
		"dusk", "candle", "mirage":
			environment.ambient_light_color = Color(0.68, 0.43, 0.30) if key == "dusk" else Color(0.95, 0.62, 0.34)
			environment.ambient_light_energy = 0.7
		"volumetric", "shadow", "reflection":
			environment.fog_enabled = true
			environment.fog_density = 0.006 if key == "volumetric" else 0.002
			environment.glow_enabled = true
			environment.glow_intensity = 0.62
		_:
			environment.glow_enabled = true
			environment.glow_intensity = 0.65

func set_texture_effect(effect_name: String, strength: float = 1.0) -> void:
	if _ground_shader == null:
		return
	var key := effect_name.to_lower()
	var mode := 0
	match key:
		"wet", "oil", "viscous", "sludge": mode = 1
		"rusty", "metal": mode = 2
		"rough", "rock", "ash": mode = 3
		"smooth", "glass", "ice", "marble": mode = 4
		"dust", "snow", "mud", "sparks", "flesh", "sponge", "cloth": mode = 5
	_ground_shader.set_shader_parameter("surface_mode", mode)
	_ground_shader.set_shader_parameter("surface_strength", clampf(strength, 0.0, 2.0))

func trigger_movement_effect(effect_name: String, direction: Vector3 = Vector3.ZERO, strength: float = 1.0) -> void:
	if player == null or GameManager.state != GameManager.State.PLAYING:
		return
	var key := effect_name.to_lower()
	var forward := -camera.global_basis.z if camera != null else -player.global_basis.z
	var move_dir := direction.normalized() if direction.length_squared() > 0.001 else forward.normalized()
	var power := clampf(strength, 0.0, 2.0)
	match key:
		"dash", "sprint", "escape", "kungfu":
			player.apply_effect_motion(move_dir, 7.0 * power, 0.0)
		"launch", "bounce":
			player.apply_effect_motion(move_dir, 3.0 * power, 5.0 * power)
		"push":
			player.apply_effect_motion(move_dir, 5.0 * power, 1.0 * power)
		"pull":
			player.apply_effect_motion(-move_dir, 4.0 * power, 0.0)
		"stagger", "trip", "fall", "twitch":
			player.apply_effect_motion(-move_dir, 2.2 * power, -1.5 * power)
			trigger_camera_effect("Shake", 0.65, 0.28)
		"slide":
			player.apply_effect_motion(move_dir, 4.0 * power, 0.0)
		"brake", "stop":
			player.velocity.x = 0.0
			player.velocity.z = 0.0
		"heavy", "crawl":
			player.walk_speed = 1.8
			player.run_speed = 3.2
		"shake", "spin", "grapple":
			trigger_camera_effect("Shake", 0.45 * power, 0.35)

func trigger_camera_effect(effect_name: String, strength: float = 1.0, duration: float = 0.5) -> void:
	if camera == null:
		return
	match effect_name.to_lower():
		"zoomin":
			camera.fov = clampf(_base_fov - 13.0 * strength, 48.0, _base_fov)
		"zoomout", "fov":
			camera.fov = clampf(_base_fov + 12.0 * strength, _base_fov, 105.0)
		"dutch":
			camera.rotation.z = deg_to_rad(7.0 * strength)
		"warp", "glitch":
			camera.fov = clampf(_base_fov + 5.0 * strength, 55.0, 105.0)
			_flash_screen(Color(0.22, 0.65, 1.0, 0.18), 0.08)
		"shake":
			_shake_time = maxf(duration, 0.05)
			_shake_strength = 0.035 * strength
		"freeze":
			_shake_time = 0.0
			camera.h_offset = 0.0
			camera.v_offset = 0.0
		"drift":
			camera.fov = _base_fov + 3.0 * strength
		"follow":
			camera.fov = _base_fov
	if effect_name.to_lower() != "shake" and effect_name.to_lower() != "freeze":
		var tween := create_tween()
		tween.tween_property(camera, "fov", _base_fov, maxf(0.1, duration))
		tween.parallel().tween_property(camera, "rotation:z", 0.0, maxf(0.1, duration))

func apply_weather_effect(effect_name: String, strength: float = 1.0) -> void:
	var key := effect_name.to_lower()
	_current_weather = key
	var power := clampf(strength, 0.0, 2.0)
	if environment != null:
		environment.fog_enabled = key in ["storm", "frost", "fog", "void", "chaos"]
		environment.fog_density = 0.002 + 0.004 * power if environment.fog_enabled else 0.0
		environment.fog_light_color = Color(0.58, 0.68, 0.78) if key in ["frost", "storm"] else Color(0.40, 0.48, 0.52)
		environment.ambient_light_energy = 0.55 if key in ["void", "eclipse"] else _base_ambient
		environment.glow_enabled = key in ["lava", "chaos", "storm"] or _base_glow > 0.0
	if _weather_particles != null:
		_weather_particles.emitting = key in ["storm", "frost", "lava", "chaos"]
		var process_material := _weather_particles.process_material as ParticleProcessMaterial
		if process_material != null:
			process_material.direction = Vector3(0.0, -1.0, 0.0) if key == "frost" else Vector3(0.0, 0.1, -1.0)
			process_material.initial_velocity_min = 1.0 + power
			process_material.initial_velocity_max = 2.5 + power * 2.0
			process_material.gravity = Vector3(0, -1.8, 0) if key == "frost" else Vector3(0, -0.3, 0)
	set_texture_effect("Snow" if key == "frost" else ("Ash" if key == "lava" else ("Wet" if key == "storm" else "Rough")), power)

func apply_state_effect(effect_name: String, duration: float = 4.0, strength: float = 1.0) -> void:
	var key := effect_name.to_lower()
	_state_name = key
	_state_time = maxf(0.1, duration)
	var power := clampf(strength, 0.0, 2.0)
	match key:
		"madness", "confusion", "absurd":
			trigger_camera_effect("Drift", power, duration)
			apply_light_effect("Mirage", power, duration)
		"fatigue":
			player.walk_speed = 2.0
			player.run_speed = 3.5
			trigger_camera_effect("ZoomIn", 0.35, duration)
		"fear", "shock":
			trigger_camera_effect("Shake", power, 0.5)
			_flash_screen(Color(0.65, 0.04, 0.025, 0.24), 0.15)
		"rush", "flee":
			trigger_camera_effect("ZoomOut", 0.5 * power, duration)
		"resist":
			apply_light_effect("Halo", power, duration)
		"fade":
			apply_light_effect("Dim", power, duration)

func clear_state_effect() -> void:
	_state_time = 0.0
	_state_name = ""
	if player != null:
		player.walk_speed = 3.5
		player.run_speed = 7.0
	if camera != null:
		camera.fov = _base_fov
		camera.rotation.z = 0.0
	_restore_light_baseline()

func _on_damage_received(_amount: float, _source: String) -> void:
	trigger_movement_effect("Stagger", Vector3.ZERO, 0.7)
	apply_state_effect("Shock", 0.45, 0.8)

func _on_shield_changed(active: bool, _remaining: float) -> void:
	if active:
		apply_light_effect("Halo", 0.9, 1.2)
		apply_state_effect("Resist", 1.0, 0.7)

func _on_health_changed(current: float, maximum: float) -> void:
	if current <= maximum * 0.25 and current > 0.0:
		apply_state_effect("Fear", 0.25, 0.45)

func _restore_light_baseline() -> void:
	if environment == null:
		return
	environment.ambient_light_energy = _base_ambient
	environment.glow_intensity = _base_glow
	environment.tonemap_exposure = _base_exposure
	environment.fog_enabled = _current_weather in ["storm", "frost", "fog", "void", "chaos"]
	if camera != null:
		camera.fov = _base_fov
		camera.rotation.z = 0.0

func _create_screen_overlay() -> void:
	_screen_layer = CanvasLayer.new()
	_screen_layer.layer = 8
	add_child(_screen_layer)
	_screen_overlay = ColorRect.new()
	_screen_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_overlay.color = Color(1, 1, 1, 0)
	_screen_layer.add_child(_screen_overlay)

func _flash_screen(color: Color, fade_time: float) -> void:
	if _screen_overlay == null:
		return
	_screen_overlay.color = color
	var tween := create_tween()
	tween.tween_property(_screen_overlay, "color:a", 0.0, maxf(0.05, fade_time))

func _create_ground_surface_layer() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;
uniform int surface_mode = 0;
uniform float surface_strength : hint_range(0.0, 2.0) = 0.32;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 p = UV * vec2(85.0, 3600.0);
	float grain = hash(floor(p * 24.0));
	float broad = hash(floor(p * 2.0));
	float detail = smoothstep(0.18, 0.92, grain * 0.7 + broad * 0.3);
	vec3 tint = vec3(0.20, 0.27, 0.16);
	float alpha = 0.18 * surface_strength;
	if (surface_mode == 1) { tint = vec3(0.12, 0.22, 0.25); alpha = 0.24 * surface_strength; }
	else if (surface_mode == 2) { tint = vec3(0.32, 0.16, 0.08); alpha = 0.20 * surface_strength; }
	else if (surface_mode == 3) { tint = vec3(0.25, 0.24, 0.19); alpha = 0.22 * surface_strength; }
	else if (surface_mode == 4) { tint = vec3(0.40, 0.55, 0.58); alpha = 0.18 * surface_strength; }
	else if (surface_mode == 5) { tint = vec3(0.36, 0.32, 0.23); alpha = 0.20 * surface_strength; }
	ALBEDO = tint * mix(0.72, 1.25, detail);
	ROUGHNESS = surface_mode == 1 || surface_mode == 4 ? 0.16 : 0.92;
	ALPHA = clamp(alpha * (0.65 + detail * 0.5), 0.0, 0.38);
}
"""
	_ground_shader = ShaderMaterial.new()
	_ground_shader.shader = shader
	var plane := PlaneMesh.new()
	plane.size = Vector2(7.82, 354.0)
	_ground_overlay = MeshInstance3D.new()
	_ground_overlay.name = "GroundSurfaceEffects"
	_ground_overlay.mesh = plane
	_ground_overlay.position = Vector3(0.0, 0.207, -130.0)
	_ground_overlay.material_override = _ground_shader
	_ground_overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ground_overlay)

func _create_weather_particles() -> void:
	_weather_particles = GPUParticles3D.new()
	_weather_particles.name = "WeatherParticles"
	_weather_particles.position = Vector3(0.0, 5.5, -130.0)
	_weather_particles.amount = 220
	_weather_particles.lifetime = 7.0
	_weather_particles.visibility_aabb = AABB(Vector3(-5, -7, -180), Vector3(10, 14, 355))
	var process_material := ParticleProcessMaterial.new()
	process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process_material.emission_box_extents = Vector3(4.0, 2.5, 170.0)
	process_material.direction = Vector3(0.08, -1.0, -0.04)
	process_material.spread = 42.0
	process_material.initial_velocity_min = 0.12
	process_material.initial_velocity_max = 0.48
	process_material.gravity = Vector3(0, -0.12, 0)
	process_material.scale_min = 0.055
	process_material.scale_max = 0.11
	process_material.color = Color(0.88, 0.94, 0.68, 0.68)
	_weather_particles.process_material = process_material
	var quad := QuadMesh.new()
	quad.size = Vector2(0.065, 0.065)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.88, 0.94, 0.68, 0.68)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	quad.material = material
	_weather_particles.draw_pass_1 = quad
	_weather_particles.emitting = true
	add_child(_weather_particles)
