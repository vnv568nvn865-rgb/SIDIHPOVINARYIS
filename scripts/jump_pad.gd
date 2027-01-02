extends Area3D
class_name JumpPad

enum PadMode { UP_ONLY, CROSS_TO_SAFE_SIDE }

@export var mode: PadMode = PadMode.UP_ONLY
@export_range(1.0, 8.0, 0.1) var jump_height := 2.4
@export_range(2.0, 14.0, 0.1) var crossing_distance := 7.0
@export var launch_direction := Vector3(0, 0, -1)
var _cooldown_until := 0.0

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if not body is PlayerController or GameManager.state != GameManager.State.PLAYING:
		return
	var player := body as PlayerController
	if player.in_water or Time.get_ticks_msec() / 1000.0 < _cooldown_until:
		return
	if not player.is_on_floor() and player.velocity.y > 0.0:
		return
	_cooldown_until = Time.get_ticks_msec() / 1000.0 + 0.8
	var direction := launch_direction
	if mode == PadMode.UP_ONLY:
		direction = Vector3.ZERO
	player.launch_from_pad(direction, jump_height, crossing_distance)
