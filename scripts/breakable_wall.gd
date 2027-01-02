extends StaticBody3D
class_name BreakableWall

@export_range(1, 20, 1) var hits_to_break := 3
var _remaining_hits := 3

func _ready() -> void:
	_remaining_hits = hits_to_break
	# Layer 1 blocks the player; layer 2 remains visible to cherry raycasts.
	collision_layer = 3
	collision_mask = 0
	add_to_group("breakable_walls")

func receive_cherry() -> void:
	_remaining_hits -= 1
	if _remaining_hits <= 0:
		queue_free()
		return
	var mesh := get_node_or_null("Mesh") as MeshInstance3D
	if mesh != null:
		mesh.scale = Vector3.ONE * (1.0 - 0.06 * float(hits_to_break - _remaining_hits))
