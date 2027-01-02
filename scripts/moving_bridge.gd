extends AnimatableBody3D
## A slow shuttle bridge that waits briefly at both banks.
@export_range(2.0, 16.0, 0.5) var travel_distance := 7.0
@export_range(0.3, 5.0, 0.1) var travel_speed := 1.8
@export_range(0.0, 4.0, 0.1) var pause_at_ends := 0.8

var _near_bank_z := 0.0
var _far_bank_z := 0.0
var _target_z := 0.0
var _pause_remaining := 0.0

func _ready() -> void:
	sync_to_physics = true
	_near_bank_z = position.z
	_far_bank_z = _near_bank_z - travel_distance
	_target_z = _far_bank_z

func _physics_process(delta: float) -> void:
	if GameManager.state != GameManager.State.PLAYING:
		return
	if _pause_remaining > 0.0:
		_pause_remaining = maxf(0.0, _pause_remaining - delta)
		return
	position.z = move_toward(position.z, _target_z, travel_speed * delta)
	if absf(position.z - _target_z) <= 0.025:
		position.z = _target_z
		_target_z = _near_bank_z if is_equal_approx(_target_z, _far_bank_z) else _far_bank_z
		_pause_remaining = pause_at_ends
