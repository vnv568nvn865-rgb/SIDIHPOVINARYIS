extends SceneTree

const StageContentDirector = preload("res://scripts/stage_content_director.gd")
const StageLayoutDirector = preload("res://scripts/stage_layout_director.gd")

func _initialize() -> void:
	var packed := ResourceLoader.load("res://scenes/combat_test.tscn") as PackedScene
	if packed == null:
		push_error("Could not load shared stage prototype.")
		quit(1)
		return
	var errors: Array[String] = []
	for level_number in range(1, 16):
		var root := packed.instantiate()
		if root == null:
			errors.append("Could not instantiate stage for level %d" % level_number)
			continue
		StageContentDirector.configure(root, level_number)
		StageLayoutDirector.configure(root, level_number)
		for node_name in ["JumpStep", "CrouchBeam", "UpJumpPad", "HazardCrossJumpPad", "CherryBreakableWall"]:
			if root.get_node_or_null(node_name) == null:
				errors.append("Level %d missing layout node %s" % [level_number, node_name])
		root.free()
	if not errors.is_empty():
		for message in errors:
			push_error(message)
		quit(1)
		return
	print("[STAGE_LAYOUT] All 15 level layouts configured against the shared mechanics prototype.")
	quit(0)
