extends Area3D
class_name ShieldPickup

@export_range(1.0, 60.0, 1.0) var duration := 10.0
@export var one_shot := true
@export_range(0.02, 0.5, 0.01) var bob_height := 0.14
@export_range(0.2, 5.0, 0.1) var bob_speed := 2.4

var _collected := false
var _elapsed := 0.0
var _base_position := Vector3.ZERO
var _visual: MeshInstance3D


func _ready() -> void:
	_base_position = global_position
	_visual = get_node_or_null("Visual") as MeshInstance3D
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if _collected:
		return
	_elapsed += delta
	global_position.y = _base_position.y + sin(_elapsed * bob_speed) * bob_height
	if _visual != null:
		_visual.rotation.y += delta * 0.8
		var pulse := 1.0 + sin(_elapsed * bob_speed * 1.4) * 0.045
		_visual.scale = Vector3.ONE * pulse


func _on_body_entered(body: Node3D) -> void:
	if _collected or not body is PlayerController:
		return
	var player := body as PlayerController
	player.activate_shield(duration)
	_collected = true
	if one_shot:
		queue_free()
