extends CanvasLayer
class_name TouchControls

signal movement_changed(value: Vector2)
signal jump_pressed
signal crouch_toggled(enabled: bool)
signal cherry_pressed

@onready var overlay: TouchOverlay = $UI

func _ready() -> void:
	overlay.movement_changed.connect(func(v: Vector2) -> void: movement_changed.emit(v))
	overlay.jump_pressed.connect(func() -> void: jump_pressed.emit())
	overlay.crouch_toggled.connect(func(v: bool) -> void: crouch_toggled.emit(v))
	overlay.cherry_pressed.connect(func() -> void: cherry_pressed.emit())
