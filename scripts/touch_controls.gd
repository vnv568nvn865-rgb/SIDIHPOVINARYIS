extends CanvasLayer
class_name TouchControls

signal movement_changed(value: Vector2)
signal jump_pressed
signal crouch_toggled(enabled: bool)

@onready var ui: Control = $UI
@onready var joystick: VirtualJoystick = $UI/Joystick
@onready var jump_button: Button = $UI/JumpButton
@onready var crouch_button: Button = $UI/CrouchButton

func _ready() -> void:
	joystick.value_changed.connect(_on_joystick_changed)
	jump_button.pressed.connect(func() -> void: jump_pressed.emit())
	crouch_button.toggled.connect(func(enabled: bool) -> void: crouch_toggled.emit(enabled))
	get_viewport().size_changed.connect(_layout_controls)
	_layout_controls()

func _layout_controls() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var short_side := minf(viewport_size.x, viewport_size.y)
	if short_side <= 0.0:
		return

	var margin := short_side * 0.055
	var joystick_diameter := short_side * 0.40
	var button_width := short_side * 0.27
	var button_height := short_side * 0.18
	var button_gap := short_side * 0.035

	for control in [joystick, jump_button, crouch_button]:
		control.set_anchors_preset(Control.PRESET_TOP_LEFT)

	joystick.position = Vector2(margin, viewport_size.y - margin - joystick_diameter)
	joystick.size = Vector2(joystick_diameter, joystick_diameter)

	crouch_button.size = Vector2(button_width, button_height)
	crouch_button.position = Vector2(
		viewport_size.x - margin - button_width,
		viewport_size.y - margin - button_height
	)
	jump_button.size = Vector2(button_width, button_height)
	jump_button.position = Vector2(
		viewport_size.x - margin - (button_width * 2.0) - button_gap,
		viewport_size.y - margin - button_height
	)

func _on_joystick_changed(value: Vector2) -> void:
	movement_changed.emit(value)
