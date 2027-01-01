extends Area3D
class_name FireHazard

enum HazardType { FIRE_POOL, SPARK_EMITTER }

@export var hazard_type: HazardType = HazardType.SPARK_EMITTER
@export_range(0.1, 10.0, 0.1) var damage_interval := 1.0
@export_range(1.0, 100.0, 1.0) var damage_per_hit := 20.0
@export var has_escape_route := true
@export_range(0.2, 10.0, 0.1) var spark_interval := 1.5

var _elapsed := 0.0
var _player_inside: PlayerController


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _physics_process(delta: float) -> void:
	if GameManager.state != GameManager.State.PLAYING:
		return
	_elapsed += delta
	var interval := spark_interval if hazard_type == HazardType.SPARK_EMITTER else damage_interval
	if _elapsed < interval:
		return
	_elapsed = 0.0
	if _player_inside == null or not is_instance_valid(_player_inside):
		return
	if hazard_type == HazardType.FIRE_POOL and not has_escape_route:
		if not _player_inside.is_shield_active():
			_player_inside.force_defeat("inescapable_fire")
		return
	_player_inside.apply_damage(damage_per_hit, "fire" if hazard_type == HazardType.FIRE_POOL else "spark", hazard_type == HazardType.FIRE_POOL)


func _on_body_entered(body: Node3D) -> void:
	if body is PlayerController:
		_player_inside = body as PlayerController
		if hazard_type == HazardType.FIRE_POOL and not has_escape_route and not _player_inside.is_shield_active():
			_player_inside.force_defeat("inescapable_fire")


func _on_body_exited(body: Node3D) -> void:
	if body == _player_inside:
		_player_inside = null
		_elapsed = 0.0
