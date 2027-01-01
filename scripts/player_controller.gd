extends CharacterBody3D
class_name PlayerController

@export var walk_speed := 2.5
@export var run_speed := 5.0
@export var ground_acceleration := 18.0
@export var ground_deceleration := 22.0
# Slightly lower sensitivity for smoother, more measured camera turns.
@export var look_sensitivity := 0.0045
@export var jump_height := 1.0
@export var double_jump_height := 2.0
@export var double_tap_window := 0.30
# Stronger gravity shortens airtime while the launch velocity preserves jump height.
@export var gravity_scale := 2.0
# Air steering is deliberately weaker than ground steering.
@export var air_acceleration := 4.5
# Low air drag preserves horizontal momentum after the player releases movement.
@export var air_deceleration := 1.0

@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/Camera3D
@onready var collision_shape: CollisionShape3D = $CollisionShape3D

var move_input := Vector2.ZERO
var crouched := false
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
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	camera.current = true
	_jump_start_y = global_position.y

func set_move_input(value: Vector2) -> void:
	move_input = value.limit_length(1.0)

func request_jump() -> void:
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

	var speed := walk_speed if strength <= 0.55 else run_speed
	if crouched:
		speed = walk_speed * 0.5
	var target := direction * speed * strength

	if is_on_floor():
		var rate := ground_acceleration if direction != Vector3.ZERO else ground_deceleration
		velocity.x = move_toward(velocity.x, target.x, rate * delta)
		velocity.z = move_toward(velocity.z, target.z, rate * delta)
	else:
		# In the air, steer gently. Releasing the joystick applies only light drag,
		# so the player continues along the jump's existing horizontal trajectory.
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
