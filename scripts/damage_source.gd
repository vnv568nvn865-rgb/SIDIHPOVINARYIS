extends Area3D
class_name DamageSource

@export_range(0.0, 1000.0, 1.0) var damage_amount := 20.0
@export_range(0.0, 10.0, 0.05) var repeat_interval := 1.0
@export var source_id := "hazard"
@export var one_shot := false

var _last_hit_by_body: Dictionary = {}
var _already_hit: Dictionary = {}


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node3D) -> void:
	if not body is PlayerController:
		return
	_try_damage(body as PlayerController)


func _on_body_exited(body: Node3D) -> void:
	if body is PlayerController:
		_last_hit_by_body.erase(body.get_instance_id())


func _physics_process(_delta: float) -> void:
	if one_shot:
		return
	for body in get_overlapping_bodies():
		if body is PlayerController:
			_try_damage(body as PlayerController)


func _try_damage(player: PlayerController) -> void:
	if damage_amount <= 0.0 or GameManager.state != GameManager.State.PLAYING:
		return
	var body_id := player.get_instance_id()
	if one_shot and _already_hit.has(body_id):
		return
	var now := Time.get_ticks_msec() / 1000.0
	var previous_hit := float(_last_hit_by_body.get(body_id, -1000.0))
	if now - previous_hit < repeat_interval:
		return
	if player.apply_damage(damage_amount, source_id):
		_last_hit_by_body[body_id] = now
		if one_shot:
			_already_hit[body_id] = true
