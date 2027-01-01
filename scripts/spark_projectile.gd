extends Area3D
class_name SparkProjectile

var direction := Vector3.FORWARD
var damage_percent := 20.0
var travel_speed := 9.0
var lifetime := 0.75
var _age := 0.0

func configure(flight_direction: Vector3, damage: float, speed: float, duration: float) -> void:
	direction = flight_direction.normalized()
	if direction == Vector3.ZERO:
		direction = Vector3.FORWARD
	damage_percent = damage
	travel_speed = speed
	lifetime = duration

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.18
	collision.shape = shape
	add_child(collision)
	var visual := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.11
	mesh.height = 0.22
	visual.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.35, 0.04)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.12, 0.01) * 2.0
	visual.material_override = material
	add_child(visual)

func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:
		queue_free()
		return
	global_position += direction * travel_speed * delta

func _on_body_entered(body: Node3D) -> void:
	if body is PlayerController:
		var player := body as PlayerController
		player.apply_damage(player.maximum_health * damage_percent / 100.0, "spark")
		queue_free()
