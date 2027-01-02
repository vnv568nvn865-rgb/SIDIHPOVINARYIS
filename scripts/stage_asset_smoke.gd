extends SceneTree

const StageCatalog = preload("res://scripts/stage_catalog.gd")
const StageVisualCatalog = preload("res://scripts/stage_visual_catalog.gd")

func _initialize() -> void:
	var errors: Array[String] = []
	for level_number in range(1, 16):
		var stage := StageCatalog.get_stage(level_number)
		if stage.is_empty():
			errors.append("Missing stage catalog entry: %d" % level_number)
			continue
		var visual := StageVisualCatalog.get_visual(level_number)
		var prop_paths: Array = visual.get("prop_paths", [])
		if prop_paths.is_empty():
			errors.append("No prop textures for stage %d" % level_number)
		for path in prop_paths:
			var prop_resource := ResourceLoader.load(str(path))
			if not prop_resource is Texture2D:
				errors.append("Stage %d prop texture failed: %s" % [level_number, str(path)])
		for key in ["ground_texture", "roof_texture"]:
			var texture_path := str(visual.get(key, ""))
			if texture_path.is_empty():
				continue
			var texture_resource := ResourceLoader.load(texture_path)
			if not texture_resource is Texture2D:
				errors.append("Stage %d %s failed: %s" % [level_number, key, texture_path])
		if bool(visual.get("use_grass", false)):
			var grass_path := str(visual.get("grass_texture", ""))
			if grass_path.is_empty() or not ResourceLoader.load(grass_path) is Texture2D:
				errors.append("Stage %d grass texture failed: %s" % [level_number, grass_path])
	if not errors.is_empty():
		for message in errors:
			push_error(message)
		quit(1)
		return
	print("[STAGE_CATALOG] All 15 stage entries and biome textures loaded.")
	quit(0)
