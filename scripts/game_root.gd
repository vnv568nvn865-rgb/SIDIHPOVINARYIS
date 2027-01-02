extends Node3D

@export var fall_death_height := -8.0
@onready var player: PlayerController = $Player
@onready var controls: TouchControls = $TouchControls
@onready var level_manager: LevelManager = $LevelManager
@onready var lifecycle_ui: LifecycleUI = $LifecycleUI
var _death_reported := false

func _ready() -> void:
	controls.movement_changed.connect(player.set_move_input)
	controls.jump_pressed.connect(player.request_jump)
	controls.crouch_toggled.connect(player.set_crouched)
	controls.cherry_pressed.connect(player.fire_cherry)
	lifecycle_ui.pause_requested.connect(_on_pause_requested)
	lifecycle_ui.resume_requested.connect(_on_resume_requested)
	lifecycle_ui.retry_requested.connect(_on_retry_requested)
	lifecycle_ui.next_level_requested.connect(_on_next_level_requested)
	if GameManager.checkpoint_active:
		player.global_position = GameManager.checkpoint_position + Vector3(0, 0.2, 0)

func _physics_process(_delta: float) -> void:
	if _death_reported or GameManager.state != GameManager.State.PLAYING: return
	if player.global_position.y < fall_death_height:
		_death_reported = true
		player.set_move_input(Vector2.ZERO)
		player.force_defeat("fall")

func _on_pause_requested() -> void: GameManager.pause_game()
func _on_resume_requested() -> void: GameManager.resume_game()
func _on_retry_requested() -> void: level_manager.retry_current_level()
func _on_next_level_requested() -> void: level_manager.go_to_next_level()
