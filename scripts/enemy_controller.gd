extends Area3D
class_name EnemyController

enum EnemyType { FLYING_WASP, PATROL_CRAB, WATER_FISH, CARNIVOROUS_PLANT }

const SHIELD_PICKUP_SCENE := preload("res://scenes/pickups/shield_pickup.tscn")

@export var enemy_type: EnemyType = EnemyType.FLYING_WASP
@export_range(0.0, 100.0, 1.0) var contact_damage := 20.0
@export_range(0.1, 12.0, 0.1) var movement_speed := 2.0
@export var path_points: PackedVector3Array = PackedVector3Array()
@export var start_hidden := false
@export var one_way_path := true
@export var lethal_plant := false
@export var drops_shield_on_death := false
@export_range(1.0, 60.0, 1.0) var dropped_shield_duration := 10.0

var _path_index := 1
var _path_direction := 1
var _dead := false
var _player_inside: PlayerController
var _last_contact_hit: Dictionary = {}


func _ready() -> void:
	add_to_group("enemies")
	monitoring = true
	monitorable = true
	visible = not start_hidden
	monitoring = not start_hidden
	monitorable = not start_hidden
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if enemy_type == EnemyType.CARNIVOROUS_PLANT:
		lethal_plant = true
		movement_speed = 0.0
	if path_points.size() > 0:
		global_position = path_points[0]


func _physics_process(delta: float) -> void:
	if _dead or not monitoring or GameManager.state != GameManager.State.PLAYING:
		return
	for body in get_overlapping_bodies():
		if body is PlayerController:
			_handle_player_contact(body as PlayerController)
	if enemy_type == EnemyType.FLYING_WASP or enemy_type == EnemyType.PATROL_CRAB or enemy_type == EnemyType.WATER_FISH:
		_move_on_path(delta)


func _handle_player_contact(player: PlayerController) -> void:
	if _can_be_stomped() and player.velocity.y < -0.1 and player.global_position.y > global_position.y + 0.05:
		kill()
		return
	if lethal_plant:
		if not player.is_shield_active():
			player.force_defeat("carnivorous_plant")
		return

	var body_id := player.get_instance_id()
	var now := Time.get_ticks_msec() / 1000.0
	var previous_hit := float(_last_contact_hit.get(body_id, -1000.0))
	if now - previous_hit < 1.0:
		return
	if player.apply_damage(player.maximum_health * contact_damage / 100.0, _enemy_source_name(), true):
		_last_contact_hit[body_id] = now


func _move_on_path(delta: float) -> void:
	if path_points.size() < 2:
		return
	var target_index := clampi(_path_index, 0, path_points.size() - 1)
	var target := path_points[target_index]
	global_position = global_position.move_toward(target, movement_speed * delta)
	if global_position.distance_to(target) <= 0.04:
		if enemy_type == EnemyType.FLYING_WASP and one_way_path:
			if target_index >= path_points.size() - 1:
				queue_free()
				return
			_path_index += 1
		else:
			if target_index >= path_points.size() - 1:
				_path_direction = -1
			elif target_index <= 0:
				_path_direction = 1
			_path_index = target_index + _path_direction


func activate_at_saved_point(point_index: int) -> void:
	if point_index < 0 or point_index >= path_points.size():
		return
	global_position = path_points[point_index]
	_path_index = mini(point_index + 1, path_points.size() - 1)
	_dead = false
	visible = true
	set_deferred("monitoring", true)
	set_deferred("monitorable", true)


func _can_be_stomped() -> bool:
	return enemy_type == EnemyType.FLYING_WASP or enemy_type == EnemyType.PATROL_CRAB


func kill() -> void:
	if _dead:
		return
	_dead = true
	monitoring = false
	monitorable = false
	if drops_shield_on_death:
		var pickup := SHIELD_PICKUP_SCENE.instantiate() as ShieldPickup
		if pickup != null:
			pickup.duration = dropped_shield_duration
			pickup.global_position = global_position + Vector3.UP * 0.65
			get_tree().current_scene.add_child(pickup)
	if enemy_type == EnemyType.FLYING_WASP or enemy_type == EnemyType.WATER_FISH:
		var fall_tween := create_tween()
		fall_tween.tween_property(self, "position:y", position.y - 8.0, 0.65)
		fall_tween.tween_callback(queue_free)
	else:
		queue_free()


func _on_body_entered(body: Node3D) -> void:
	if _dead or not body is PlayerController:
		return
	_player_inside = body as PlayerController
	_handle_player_contact(_player_inside)


func _on_body_exited(body: Node3D) -> void:
	if body == _player_inside:
		_last_contact_hit.erase(body.get_instance_id())
		_player_inside = null


func _enemy_source_name() -> String:
	match enemy_type:
		EnemyType.FLYING_WASP: return "wasp"
		EnemyType.PATROL_CRAB: return "crab"
		EnemyType.WATER_FISH: return "fish"
		EnemyType.CARNIVOROUS_PLANT: return "plant"
	return "enemy"
