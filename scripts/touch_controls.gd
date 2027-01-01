extends CanvasLayer
class_name TouchControls

signal movement_changed(value: Vector2)
signal jump_pressed
signal crouch_toggled(enabled: bool)

@onready var joystick: VirtualJoystick = $UI/Joystick
@onready var jump_button: Button = $UI/JumpButton
@onready var crouch_button: Button = $UI/CrouchButton

func _ready() -> void:
	joystick.value_changed.connect(_on_joystick_changed)
	jump_button.pressed.connect(func() -> void: jump_pressed.emit())
	crouch_button.toggled.connect(func(enabled: bool) -> void: crouch_toggled.emit(enabled))

func _on_joystick_changed(value: Vector2) -> void:
	movement_changed.emit(value)
