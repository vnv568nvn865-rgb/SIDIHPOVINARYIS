extends Area3D
class_name EnemySpawnTrigger

@export var enemy: EnemyController
@export_range(0, 64, 1) var saved_point_index := 0
@export var one_shot := true
var _triggered := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if _triggered or not body is PlayerController or enemy == null:
		return
	enemy.activate_at_saved_point(saved_point_index)
	_triggered = true
	if one_shot:
		set_deferred("monitoring", false)
