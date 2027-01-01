extends Area3D
class_name FireHazard

enum HazardType { FIRE_POOL, SPARK_EMITTER }

@export var hazard_type: HazardType = HazardType.SPARK_EMITTER
@export_range(0.1, 10.0, 0.1) var damage_interval := 1.0
@export_range(1.0, 100.0, 1.0) var damage_per_hit := 20.0
@export var has_escape_route := true
@export_range(0.2, 10.0, 0.1) var spark_interval := 1.5
@export var spark_direction := Vector3.FORWARD
@export_range(1.0, 12.0, 0.5) var spark_visual_distance := 4.0

var _elapsed := 0.0
var _player_inside: PlayerController


func _ready() -> void:
	if hazard_type == HazardType.FIRE_POOL:
		body_entered.connect(_on_body_entered)
		body_exited.connect(_on_body_exited)
	else:
		# The emitter itself is not a damage zone; only launched sparks collide.
		monitoring = false
		monitorable = false


func _physics_process(delta: float) -> void:
	if GameManager.state != GameManager.State.PLAYING:
		return
	_elapsed += delta
	if hazard_type == HazardType.SPARK_EMITTER:
		if _elapsed >= spark_interval:
			_elapsed = 0.0
			_emit_spark()
		return
	if _player_inside == null or not is_instance_valid(_player_inside):
		return
	if _elapsed < damage_interval:
		return
	_elapsed = 0.0
	if not has_escape_route:
		_player_inside.force_defeat("inescapable_fire")
		return
	_player_inside.apply_damage(_player_inside.maximum_health * damage_per_hit / 100.0, "fire", true)


func _emit_spark() -> void:
	var spark := SparkProjectile.new()
	spark.configure(spark_direction, damage_per_hit, spark_visual_distance / 0.45, 0.45)
	get_tree().current_scene.add_child(spark)
	spark.global_position = global_position


func _on_body_entered(body: Node3D) -> void:
	if body is PlayerController:
		_player_inside = body as PlayerController
		_elapsed = 0.0
		if not has_escape_route:
			_player_inside.force_defeat("inescapable_fire")


func _on_body_exited(body: Node3D) -> void:
	if body == _player_inside:
		_player_inside = null
		_elapsed = 0.0
