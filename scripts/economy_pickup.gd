extends Area3D
class_name EconomyPickup
enum Reward { GOLD_COIN, GOLD_TILE, CHERRY_TILE, EMERALD_TILE }
@export var reward: Reward = Reward.GOLD_COIN
var _taken := false
func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var collision := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.55
	collision.shape = sphere
	add_child(collision)
	var visual := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.85, 0.16, 0.85) if reward != Reward.GOLD_COIN else Vector3(0.38, 0.38, 0.12)
	visual.mesh = box
	var material := StandardMaterial3D.new()
	match reward:
		Reward.GOLD_COIN, Reward.GOLD_TILE:
			material.albedo_color = Color(1.0, 0.72, 0.08)
			material.emission_enabled = true
			material.emission = Color(0.8, 0.42, 0.01)
		Reward.CHERRY_TILE:
			material.albedo_color = Color(0.08, 0.42, 1.0)
			material.emission_enabled = true
			material.emission = Color(0.01, 0.16, 0.8)
		Reward.EMERALD_TILE:
			material.albedo_color = Color(0.7, 0.08, 0.95)
			material.emission_enabled = true
			material.emission = Color(0.35, 0.01, 0.7)
	visual.material_override = material
	add_child(visual)
	body_entered.connect(_on_body_entered)
func _on_body_entered(body: Node3D) -> void:
	if _taken or not body is PlayerController or GameManager.state != GameManager.State.PLAYING: return
	match reward:
		Reward.GOLD_COIN:
			if GameManager.collect_gold(1) == 0: return
		Reward.GOLD_TILE:
			if GameManager.collect_gold(5) == 0: return
		Reward.CHERRY_TILE: GameManager.collect_cherries(5)
		Reward.EMERALD_TILE: GameManager.collect_emerald(1)
	_taken = true
	queue_free()
