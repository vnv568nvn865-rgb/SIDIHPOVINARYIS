extends RefCounted
class_name StageLayoutDirector

# Each row is a deterministic placement set for the shared prototype mechanics.
# Coordinates stay on the existing safe floor sections; the two fixed abyss gaps
# and the bridge crossing are deliberately left untouched.
const LAYOUTS := {
	2: {"step": Vector3(2.0, 0.35, 18.5), "beam": Vector3(-0.7, 1.48, 30.0), "jump": Vector3(-1.7, 0.12, 14.0), "cross": Vector3(0.8, 0.12, -18.0), "wall": Vector3(0.8, 1.1, -88.0)},
	3: {"step": Vector3(-2.0, 0.35, 19.5), "beam": Vector3(0.7, 1.48, 26.0), "jump": Vector3(1.6, 0.12, 15.0), "cross": Vector3(-0.8, 0.12, -19.0), "wall": Vector3(-0.8, 1.1, -91.0)},
	4: {"step": Vector3(1.8, 0.35, 20.0), "beam": Vector3(-0.8, 1.48, 32.0), "jump": Vector3(-1.4, 0.12, 16.0), "cross": Vector3(0.9, 0.12, -20.0), "wall": Vector3(0.0, 1.1, -86.0)},
	5: {"step": Vector3(-1.8, 0.35, 18.0), "beam": Vector3(0.8, 1.48, 29.0), "jump": Vector3(1.4, 0.12, 13.0), "cross": Vector3(-0.9, 0.12, -18.5), "wall": Vector3(0.0, 1.1, -90.0)},
	6: {"step": Vector3(2.0, 0.35, 22.0), "beam": Vector3(-0.6, 1.48, 31.0), "jump": Vector3(-1.7, 0.12, 17.0), "cross": Vector3(0.7, 0.12, -19.0), "wall": Vector3(0.7, 1.1, -87.0)},
	7: {"step": Vector3(-2.0, 0.35, 21.0), "beam": Vector3(0.6, 1.48, 27.0), "jump": Vector3(1.7, 0.12, 12.0), "cross": Vector3(-0.7, 0.12, -20.0), "wall": Vector3(-0.7, 1.1, -89.0)},
	8: {"step": Vector3(1.8, 0.35, 17.5), "beam": Vector3(-0.8, 1.48, 33.0), "jump": Vector3(-1.5, 0.12, 14.5), "cross": Vector3(0.8, 0.12, -18.0), "wall": Vector3(0.0, 1.1, -92.0)},
	9: {"step": Vector3(-1.8, 0.35, 22.5), "beam": Vector3(0.8, 1.48, 25.5), "jump": Vector3(1.5, 0.12, 16.5), "cross": Vector3(-0.8, 0.12, -19.0), "wall": Vector3(0.0, 1.1, -85.0)},
	10: {"step": Vector3(2.0, 0.35, 19.0), "beam": Vector3(-0.7, 1.48, 30.5), "jump": Vector3(-1.6, 0.12, 13.5), "cross": Vector3(0.7, 0.12, -18.5), "wall": Vector3(0.0, 1.1, -93.0)},
	11: {"step": Vector3(-2.0, 0.35, 20.5), "beam": Vector3(0.7, 1.48, 28.0), "jump": Vector3(1.6, 0.12, 15.5), "cross": Vector3(-0.7, 0.12, -19.5), "wall": Vector3(0.0, 1.1, -88.0)},
	12: {"step": Vector3(1.9, 0.35, 18.5), "beam": Vector3(-0.7, 1.48, 32.0), "jump": Vector3(-1.5, 0.12, 14.0), "cross": Vector3(0.7, 0.12, -18.0), "wall": Vector3(0.0, 1.1, -94.0)},
	13: {"step": Vector3(-1.9, 0.35, 21.5), "beam": Vector3(0.7, 1.48, 26.5), "jump": Vector3(1.5, 0.12, 16.0), "cross": Vector3(-0.7, 0.12, -19.0), "wall": Vector3(0.0, 1.1, -87.0)},
	14: {"step": Vector3(1.8, 0.35, 19.5), "beam": Vector3(-0.8, 1.48, 31.5), "jump": Vector3(-1.4, 0.12, 13.0), "cross": Vector3(0.8, 0.12, -18.5), "wall": Vector3(0.0, 1.1, -91.0)},
	15: {"step": Vector3(-1.8, 0.35, 22.0), "beam": Vector3(0.8, 1.48, 27.0), "jump": Vector3(1.4, 0.12, 15.0), "cross": Vector3(-0.8, 0.12, -19.5), "wall": Vector3(0.0, 1.1, -95.0)}
}

static func configure(root: Node, level_number: int) -> void:
	if level_number == 1:
		return
	var layout: Dictionary = LAYOUTS.get(level_number, {})
	if layout.is_empty():
		push_warning("No stage layout found for level %d; keeping prototype defaults." % level_number)
		return
	_move_node(root, "JumpStep", layout.get("step", Vector3.ZERO))
	_move_node(root, "CrouchBeam", layout.get("beam", Vector3.ZERO))
	_move_node(root, "UpJumpPad", layout.get("jump", Vector3.ZERO))
	_move_node(root, "HazardCrossJumpPad", layout.get("cross", Vector3.ZERO))
	_move_node(root, "CherryBreakableWall", layout.get("wall", Vector3.ZERO))

static func _move_node(root: Node, node_name: String, target: Vector3) -> void:
	var node := root.get_node_or_null(node_name) as Node3D
	if node == null:
		push_warning("Stage layout node missing: " + node_name)
		return
	node.position = target
