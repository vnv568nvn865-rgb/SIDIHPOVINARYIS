extends RefCounted
class_name StageContentDirector

const OPTIONAL_HAZARDS := [
	"Crab",
	"Wasp",
	"WaspSpawnTrigger",
	"PlantCherryTest",
	"PlantShieldTest",
	"WaterZone",
	"Fish",
	"SparkEmitter",
	"ShieldBeforeSparks",
	"FirePoolEscape",
	"FirePoolLethalSide",
	"MovingBridge",
	"BridgeAbyssZone",
	"BridgeAbyssBottom"
]

static func configure(root: Node, level_number: int) -> void:
	var enabled: Array[String] = []
	match level_number:
		1, 2, 3:
			enabled = OPTIONAL_HAZARDS.duplicate()
		4:
			enabled = ["Crab", "PlantCherryTest", "PlantShieldTest"]
		5:
			enabled = ["SparkEmitter", "ShieldBeforeSparks", "FirePoolEscape", "FirePoolLethalSide", "MovingBridge", "BridgeAbyssZone", "BridgeAbyssBottom"]
		6:
			enabled = ["Crab", "WaterZone", "Fish"]
		7:
			enabled = ["WaterZone", "Fish", "MovingBridge", "BridgeAbyssZone", "BridgeAbyssBottom"]
		8:
			enabled = ["Crab", "Wasp", "WaspSpawnTrigger", "MovingBridge", "BridgeAbyssZone", "BridgeAbyssBottom"]
		9:
			enabled = ["Crab", "Wasp", "WaspSpawnTrigger", "PlantCherryTest", "PlantShieldTest"]
		10:
			enabled = ["PlantCherryTest", "PlantShieldTest", "SparkEmitter", "ShieldBeforeSparks", "MovingBridge", "BridgeAbyssZone", "BridgeAbyssBottom"]
		11, 12:
			enabled = ["SparkEmitter", "ShieldBeforeSparks", "MovingBridge", "BridgeAbyssZone", "BridgeAbyssBottom"]
		13:
			enabled = OPTIONAL_HAZARDS.duplicate()
		14:
			enabled = ["Crab", "Wasp", "WaspSpawnTrigger", "WaterZone", "Fish", "MovingBridge", "BridgeAbyssZone", "BridgeAbyssBottom"]
		15:
			enabled = OPTIONAL_HAZARDS.duplicate()
		_:
			enabled = OPTIONAL_HAZARDS.duplicate()
	for path in OPTIONAL_HAZARDS:
		var node := root.get_node_or_null(path)
		if node != null:
			_set_node_enabled(node, enabled.has(path))

static func _set_node_enabled(node: Node, enabled: bool) -> void:
	node.process_mode = Node.PROCESS_MODE_INHERIT if enabled else Node.PROCESS_MODE_DISABLED
	if node is Node3D:
		(node as Node3D).visible = enabled
	if node is Area3D:
		(node as Area3D).monitoring = enabled
		(node as Area3D).monitorable = enabled
	if node is CollisionShape3D:
		(node as CollisionShape3D).set_deferred("disabled", not enabled)
	for child in node.get_children():
		if child is CollisionShape3D:
			(child as CollisionShape3D).set_deferred("disabled", not enabled)
