extends Area3D
class_name FlowerCheckpoint
var _used := false
var _elapsed := 0.0
var _base_y := 0.0
func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.65
	collision.shape = shape
	add_child(collision)
	var visual := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.35
	sphere.height = 0.7
	visual.mesh = sphere
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.25, 0.65)
	material.emission_enabled = true
	material.emission = Color(0.8, 0.05, 0.25)
	visual.material_override = material
	add_child(visual)
	_base_y = position.y
	if GameManager.checkpoint_active and global_position.distance_to(GameManager.checkpoint_position) < 1.0:
		_used = true
	body_entered.connect(_on_body_entered)
func _process(delta: float) -> void:
	_elapsed += delta
	position.y = _base_y + sin(_elapsed * 2.0) * 0.06
func _on_body_entered(body: Node3D) -> void:
	if _used or not body is PlayerController: return
	if GameManager.activate_flower_checkpoint(global_position):
		_used = true
