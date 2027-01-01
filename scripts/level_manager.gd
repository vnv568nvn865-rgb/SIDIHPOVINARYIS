extends Node
class_name LevelManager

@export_range(0, 15, 1) var fixed_level_number := 0
## Zero uses the level number already held by GameManager.


func _ready() -> void:
	GameManager.start_level(fixed_level_number)


func notify_player_died() -> bool:
	return GameManager.mark_player_died()


func complete_current_level() -> bool:
	return GameManager.complete_level()


func retry_current_level() -> bool:
	return GameManager.retry_level()


func go_to_next_level() -> bool:
	return GameManager.advance_to_next_level()
