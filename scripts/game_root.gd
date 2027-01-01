extends Node3D

@onready var player: PlayerController = $Player
@onready var controls: TouchControls = $TouchControls

func _ready() -> void:
	controls.movement_changed.connect(player.set_move_input)
	controls.jump_pressed.connect(player.request_jump)
	controls.crouch_toggled.connect(player.set_crouched)
