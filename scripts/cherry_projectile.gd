extends Area3D
class_name CherryProjectile

@export var speed := 18.0
@export var maximum_lifetime := 2.5
@export_range(0.1, 1.5, 0.05) var interception_radius := 0.65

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

	var previous_position := global_position
	var direction := global_position.direction_to(_target.global_position)
	var next_position := global_position + direction * speed * delta
	var intercepted := _first_enemy_on_segment(previous_position, next_position)
	if intercepted != null:
		_hit_enemy(intercepted)
		return

	global_position = next_position
	if global_position.distance_to(_target.global_position) < 0.45:
		_hit_enemy(_target)


func _first_enemy_on_segment(start: Vector3, finish: Vector3) -> EnemyController:
	var first_enemy: EnemyController
	var first_distance := INF
	for node in get_tree().get_nodes_in_group("enemies"):
		if not node is EnemyController or not is_instance_valid(node):
			continue
		var enemy := node as EnemyController
		if not enemy.visible or not enemy.monitoring:
			continue
		var closest_point := Geometry3D.get_closest_point_to_segment(enemy.global_position, start, finish)
		if enemy.global_position.distance_to(closest_point) > interception_radius:
			continue
		var along_path := start.distance_to(closest_point)
		if along_path < first_distance:
			first_distance = along_path
			first_enemy = enemy
	return first_enemy


func _on_body_entered(body: Node3D) -> void:
	if body == _target:
		_hit_enemy(_target)


func _on_area_entered(area: Area3D) -> void:
	if area is EnemyController and area.visible and area.monitoring:
		_hit_enemy(area as EnemyController)


func _hit_enemy(enemy: EnemyController) -> void:
	if enemy != null and is_instance_valid(enemy):
		enemy.kill()
	queue_free()
