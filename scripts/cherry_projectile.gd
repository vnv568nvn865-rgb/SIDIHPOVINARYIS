extends Area3D
class_name CherryProjectile

@export var speed := 18.0
@export var maximum_lifetime := 2.5
var _target: EnemyController
var _age := 0.0


func _ready() -> void:
	add_to_group("cherry_projectiles")
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func set_target(target: EnemyController) -> void:
	_target = target


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= maximum_lifetime or _target == null or not is_instance_valid(_target):
		queue_free()
		return
	var direction := global_position.direction_to(_target.global_position)
	global_position += direction * speed * delta
	if global_position.distance_to(_target.global_position) < 0.45:
		_hit_target()


func _on_body_entered(body: Node3D) -> void:
	if body == _target:
		_hit_target()


func _on_area_entered(area: Area3D) -> void:
	if area == _target:
		_hit_target()


func _hit_target() -> void:
	if _target != null and is_instance_valid(_target):
		_target.kill()
	queue_free()
