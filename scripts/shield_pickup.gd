extends Area3D
class_name ShieldPickup

@export_range(1.0, 60.0, 1.0) var duration := 10.0
@export var one_shot := true
var _collected := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if _collected or not body is PlayerController:
		return
	var player := body as PlayerController
	player.activate_shield(duration)
	_collected = true
	if one_shot:
		queue_free()
