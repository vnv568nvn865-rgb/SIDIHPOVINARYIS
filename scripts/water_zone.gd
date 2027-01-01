extends Area3D
class_name WaterZone


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node3D) -> void:
	if body is PlayerController:
		(body as PlayerController).set_in_water(true)


func _on_body_exited(body: Node3D) -> void:
	if body is PlayerController:
		(body as PlayerController).set_in_water(false)
