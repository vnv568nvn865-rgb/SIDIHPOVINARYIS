extends Area3D
class_name CherryProjectile

@export var speed := 18.0
@export var maximum_lifetime := 2.5
@export_range(0.1, 1.5, 0.05) var interception_radius := 0.6

var _direction := Vector3.FORWARD
var _age := 0.0
var _player_rid: RID

func _ready() -> void:
	add_to_group("cherry_projectiles")
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is CollisionObject3D:
		_player_rid = (players[0] as CollisionObject3D).get_rid()

func set_direction(value: Vector3) -> void:
	_direction = value.normalized()
	if _direction == Vector3.ZERO:
		_direction = Vector3.FORWARD

func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= maximum_lifetime:
		queue_free()
		return
	var previous_position := global_position
	var next_position := previous_position + _direction * speed * delta
	var intercepted := _first_enemy_on_segment(previous_position, next_position)
	if intercepted != null:
		_hit_enemy(intercepted)
		return
	var wall_hit := _first_breakable_wall_on_segment(previous_position, next_position)
	if wall_hit != null:
		wall_hit.receive_cherry()
		queue_free()
		return
	global_position = next_position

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

func _hit_enemy(enemy: EnemyController) -> void:
	if enemy != null and is_instance_valid(enemy):
		enemy.kill()
	queue_free()

func _first_breakable_wall_on_segment(start: Vector3, finish: Vector3) -> BreakableWall:
	var query := PhysicsRayQueryParameters3D.create(start, finish)
	query.collision_mask = 2
	query.exclude = [_player_rid]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return null
	var collider: Object = hit.get("collider")
	return collider as BreakableWall
