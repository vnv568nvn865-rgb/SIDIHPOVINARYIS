extends Area3D

@export var one_shot := true
var _activated := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if _activated or not body is PlayerController:
		return
	if GameManager.state != GameManager.State.PLAYING:
		return
	_activated = true
	var manager := get_parent().get_node_or_null("LevelManager") as LevelManager
	if manager != null:
		manager.complete_current_level()
