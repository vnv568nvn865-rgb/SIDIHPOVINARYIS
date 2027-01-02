extends CharacterBody3D
class_name PlayerController

signal health_changed(current_health: float, maximum_health: float)
signal damage_received(amount: float, source: String)
signal player_defeated(reason: String)
signal protection_changed(active: bool, remaining: float)
signal shield_changed(active: bool, remaining: float)

@export var walk_speed := 3.5
@export var run_speed := 7.0
@export var ground_acceleration := 34.0
@export var ground_deceleration := 38.0
@export var ground_turn_rate := 48.0
@export var look_sensitivity := 0.0045
@export var jump_height := 1.0
@export var double_jump_height := 2.0
@export var double_tap_window := 0.30
@export var gravity_scale := 2.0
@export var air_acceleration := 4.5
@export var air_deceleration := 1.0
@export_group("Health and Damage")
@export var maximum_health := 100.0
@export var damage_invulnerability_time := 3.0
@export var shield_duration := 10.0
@export var cherry_target_range := 25.0

@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/Camera3D
@onready var collision_shape: CollisionShape3D = $CollisionShape3D

var current_health := 100.0
var _last_damage_time := -10.0
var _protection_remaining := 0.0
var _shield_remaining := 0.0
var move_input := Vector2.ZERO
var crouched := false
var in_water := false
var _camera_touch_index := -1
var _mouse_looking := false
var _last_jump_time := -10.0
var _jump_start_y := 0.0
var _gravity := float(ProjectSettings.get_setting("physics/3d/default_gravity"))
var _standing_camera_height := 1.62
var _crouching_camera_height := 0.98
var _standing_capsule_height := 1.8
var _crouching_capsule_height := 1.0

func _ready() -> void:
	current_health = maximum_health
	add_to_group("player")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	camera.current = true
	_jump_start_y = global_position.y

func apply_damage(amount: float, source: String = "unknown", bypass_post_hit_protection: bool = false) -> bool:
	if amount <= 0.0 or GameManager.state != GameManager.State.PLAYING or is_shield_active():
		return false
	var now := Time.get_ticks_msec() / 1000.0
	if not bypass_post_hit_protection and now - _last_damage_time < damage_invulnerability_time:
		return false
	if not bypass_post_hit_protection:
		_last_damage_time = now
	_protection_remaining = damage_invulnerability_time
	protection_changed.emit(true, _protection_remaining)
	var actual_damage := minf(amount, current_health)
	current_health = maxf(0.0, current_health - amount)
	damage_received.emit(actual_damage, source)
	health_changed.emit(current_health, maximum_health)
	if current_health <= 0.0:
		_defeat("health_depleted")
	return true

func activate_shield(duration: float = -1.0) -> void:
	_shield_remaining = shield_duration if duration <= 0.0 else duration
	shield_changed.emit(true, _shield_remaining)

func is_shield_active() -> bool:
	return _shield_remaining > 0.0

# Developer build: cherries are unlimited. A shot always travels straight
# along the camera's forward direction; the projectile itself finds the
# first enemy intersecting that path, regardless of whether it is moving.
func fire_cherry() -> bool:
	if GameManager.state != GameManager.State.PLAYING or GameManager.cherries <= 0:
		return false
	GameManager.cherries -= 1
	GameManager._save_progress()
	GameManager.wallet_changed.emit()
	var projectile := CherryProjectile.new()
	get_tree().current_scene.add_child(projectile)
	var forward := -camera.global_basis.z.normalized()
	projectile.global_position = camera.global_position + forward * 0.65
	projectile.set_direction(forward)
	var visual := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.13
	sphere.height = 0.26
	visual.mesh = sphere
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.9, 0.08, 0.12)
	material.emission_enabled = true
	material.emission = Color(0.35, 0.01, 0.02)
	visual.material_override = material
	projectile.add_child(visual)
	return true

func _process(delta: float) -> void:
	if _protection_remaining > 0.0:
		_protection_remaining = maxf(0.0, _protection_remaining - delta)
		if is_zero_approx(_protection_remaining):
			protection_changed.emit(false, 0.0)
	if _shield_remaining > 0.0:
		_shield_remaining = maxf(0.0, _shield_remaining - delta)
		if is_zero_approx(_shield_remaining):
			shield_changed.emit(false, 0.0)

func heal(amount: float) -> bool:
	if amount <= 0.0 or current_health <= 0.0 or GameManager.state != GameManager.State.PLAYING:
		return false
	var previous := current_health
	current_health = minf(maximum_health, current_health + amount)
	if is_equal_approx(previous, current_health):
		return false
	health_changed.emit(current_health, maximum_health)
	return true

func force_defeat(reason: String = "hazard") -> void:
	if GameManager.state == GameManager.State.PLAYING:
		_defeat(reason)

func _defeat(reason: String) -> void:
	move_input = Vector2.ZERO
	velocity = Vector3.ZERO
	player_defeated.emit(reason)
	GameManager.mark_player_died(reason)

func set_move_input(value: Vector2) -> void:
	move_input = value.limit_length(1.0)

func request_jump() -> void:
	if in_water:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var effective_gravity := _gravity * gravity_scale
	if is_on_floor():
		_jump_start_y = global_position.y
		velocity.y = sqrt(2.0 * effective_gravity * jump_height)
		_last_jump_time = now
	elif now - _last_jump_time <= double_tap_window and velocity.y > 0.0:
		var current_height := maxf(0.0, global_position.y - _jump_start_y)
		var remaining_height := maxf(0.15, double_jump_height - current_height)
		velocity.y = sqrt(2.0 * effective_gravity * remaining_height)
		_last_jump_time = -10.0

func launch_from_pad(direction: Vector3, height: float, distance: float) -> void:
	if in_water or GameManager.state != GameManager.State.PLAYING:
		return
	var effective_gravity := _gravity * gravity_scale
	var flight_time := 2.0 * sqrt(2.0 * effective_gravity * height) / effective_gravity
	velocity.y = sqrt(2.0 * effective_gravity * height)
	if direction.length_squared() > 0.001:
		var horizontal := direction.normalized()
		velocity.x = horizontal.x * distance / flight_time
		velocity.z = horizontal.z * distance / flight_time
	_last_jump_time = -10.0
	_jump_start_y = global_position.y

func set_in_water(enabled: bool) -> void:
	in_water = enabled
	if enabled:
		velocity.y = 0.0
		_last_jump_time = -10.0

func set_crouched(enabled: bool) -> void:
	if crouched == enabled:
		return
	if not enabled and not _has_room_to_stand():
		return
	crouched = enabled
	var capsule := collision_shape.shape as CapsuleShape3D
	if capsule != null:
		capsule.height = _crouching_capsule_height if crouched else _standing_capsule_height
		collision_shape.position.y = capsule.height * 0.5
	camera_pivot.position.y = _crouching_camera_height if crouched else _standing_camera_height

func _has_room_to_stand() -> bool:
	var capsule := collision_shape.shape as CapsuleShape3D
	if capsule == null:
		return true
	var old_height := capsule.height
	var old_position := collision_shape.position
	capsule.height = _standing_capsule_height
	collision_shape.position.y = _standing_capsule_height * 0.5
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.transform = collision_shape.global_transform
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	var blocked := not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()
	capsule.height = old_height
	collision_shape.position = old_position
	return not blocked


# Shared effects API: controlled impulses do not replace the player's movement system.
func apply_effect_motion(direction: Vector3, horizontal_force: float, vertical_force: float = 0.0) -> void:
	if GameManager.state != GameManager.State.PLAYING:
		return
	var impulse := direction
	impulse.y = 0.0
	if impulse.length_squared() > 0.001:
		impulse = impulse.normalized() * maxf(0.0, horizontal_force)
		velocity.x += impulse.x
		velocity.z += impulse.z
	if not in_water:
		velocity.y = maxf(velocity.y, vertical_force)

func _physics_process(delta: float) -> void:
	if GameManager.state != GameManager.State.PLAYING:
		move_input = Vector2.ZERO
		velocity = Vector3.ZERO
		return
	var strength := minf(move_input.length(), 1.0)
	var local_direction := Vector3(move_input.x, 0.0, move_input.y)
	var direction := camera_pivot.global_basis * local_direction
	direction.y = 0.0
	direction = direction.normalized() if direction.length_squared() > 0.0025 else Vector3.ZERO
	var speed := walk_speed if strength <= 0.42 else run_speed
	if crouched:
		speed = walk_speed * 0.5
	var target := direction * speed * strength
	if is_on_floor():
		var x_rate := ground_deceleration if is_zero_approx(target.x) else ground_acceleration
		var z_rate := ground_deceleration if is_zero_approx(target.z) else ground_acceleration
		if velocity.x * target.x < -0.01:
			x_rate = ground_turn_rate
		if velocity.z * target.z < -0.01:
			z_rate = ground_turn_rate
		velocity.x = move_toward(velocity.x, target.x, x_rate * delta)
		velocity.z = move_toward(velocity.z, target.z, z_rate * delta)
	else:
		var air_rate := air_acceleration if direction != Vector3.ZERO else air_deceleration
		velocity.x = move_toward(velocity.x, target.x, air_rate * delta)
		velocity.z = move_toward(velocity.z, target.z, air_rate * delta)
	if not is_on_floor():
		velocity.y -= _gravity * gravity_scale * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0
	move_and_slide()

func _unhandled_input(event: InputEvent) -> void:
	var width := get_viewport().get_visible_rect().size.x
	if event is InputEventScreenTouch:
		if event.pressed and _camera_touch_index == -1 and event.position.x > width * 0.42:
			_camera_touch_index = event.index
		elif not event.pressed and event.index == _camera_touch_index:
			_camera_touch_index = -1
	elif event is InputEventScreenDrag and event.index == _camera_touch_index:
		_rotate_camera(event.relative)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		_mouse_looking = event.pressed
	elif event is InputEventMouseMotion and _mouse_looking:
		_rotate_camera(event.relative)

func _rotate_camera(relative: Vector2) -> void:
	camera_pivot.rotation.y = wrapf(camera_pivot.rotation.y - relative.x * look_sensitivity, -PI, PI)
	camera.rotation.x = clampf(camera.rotation.x - relative.y * look_sensitivity, deg_to_rad(-75.0), deg_to_rad(75.0))
