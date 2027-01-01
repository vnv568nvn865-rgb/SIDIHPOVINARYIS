extends CharacterBody3D
class_name PlayerController

@export var walk_speed := 2.5
@export var run_speed := 5.0
@export var ground_acceleration := 18.0
@export var ground_deceleration := 22.0
@export var look_sensitivity := 0.0035
@export var jump_height := 1.0
@export var double_jump_height := 2.0
@export var double_tap_window := 0.30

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
	if is_on_floor():
		_jump_start_y = global_position.y
		velocity.y = sqrt(2.0 * _gravity * jump_height)
		_last_jump_time = now
	elif now - _last_jump_time <= double_tap_window and velocity.y > 0.0:
		var current_height := maxf(0.0, global_position.y - _jump_start_y)
		var remaining_height := maxf(0.15, double_jump_height - current_height)
		velocity.y = sqrt(2.0 * _gravity * remaining_height)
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
	var input_vector := move_input
	var input_strength := minf(input_vector.length(), 1.0)
	var local_direction := Vector3(input_vector.x, 0.0, input_vector.y)
	var direction := camera_pivot.global_basis * local_direction
	direction.y = 0.0
	if direction.length_squared() > 0.0025:
		direction = direction.normalized()
	else:
		direction = Vector3.ZERO

	var speed := walk_speed if input_strength <= 0.55 else run_speed
	if crouched:
		speed = walk_speed * 0.5
	var target_velocity := direction * speed * input_strength
	var rate := ground_acceleration if direction != Vector3.ZERO else ground_deceleration
	velocity.x = move_toward(velocity.x, target_velocity.x, rate * delta)
	velocity.z = move_toward(velocity.z, target_velocity.z, rate * delta)

	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0
	move_and_slide()

func _unhandled_input(event: InputEvent) -> void:
	var screen_width := get_viewport().get_visible_rect().size.x
	if event is InputEventScreenTouch:
		if event.pressed and _camera_touch_index == -1 and event.position.x > screen_width * 0.38:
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
	camera_pivot.rotation.y -= relative.x * look_sensitivity
	camera.rotation.x = clampf(camera.rotation.x - relative.y * look_sensitivity, deg_to_rad(-85.0), deg_to_rad(85.0))
