extends Area3D
class_name WaterZone

var _players_inside: Dictionary = {}

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _physics_process(_delta: float) -> void:
	# Keep the state synchronized even if a body-enter/exit signal is missed
	# during a physics transition.
	var currently_inside: Dictionary = {}
	for body in get_overlapping_bodies():
		if body is PlayerController:
			var player := body as PlayerController
			var player_id := player.get_instance_id()
			currently_inside[player_id] = player
			if not _players_inside.has(player_id):
				player.set_in_water(true)
	_players_inside = currently_inside

func _on_body_entered(body: Node3D) -> void:
	if body is PlayerController:
		var player := body as PlayerController
		_players_inside[player.get_instance_id()] = player
		player.set_in_water(true)

func _on_body_exited(body: Node3D) -> void:
	if body is PlayerController:
		var player := body as PlayerController
		_players_inside.erase(player.get_instance_id())
		player.set_in_water(false)
