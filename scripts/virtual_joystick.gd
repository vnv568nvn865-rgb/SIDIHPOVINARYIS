extends Control
class_name VirtualJoystick

signal value_changed(value: Vector2)

@export_range(0.0, 0.4, 0.01) var deadzone := 0.12

var output := Vector2.ZERO
var _touch_index := -1
var _mouse_active := false

func _ready() -> void:
	custom_minimum_size = Vector2(180.0, 180.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1 and not _mouse_active:
			_touch_index = event.index
			_update_from_position(event.position)
			accept_event()
		elif not event.pressed and event.index == _touch_index:
			_touch_index = -1
			_set_output(Vector2.ZERO)
			accept_event()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		_update_from_position(event.position)
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and _touch_index == -1:
			_mouse_active = true
			_update_from_position(event.position)
		elif not event.pressed and _mouse_active:
			_mouse_active = false
			_set_output(Vector2.ZERO)
		accept_event()
	elif event is InputEventMouseMotion and _mouse_active:
		_update_from_position(event.position)
		accept_event()

func _update_from_position(position: Vector2) -> void:
	var radius := minf(size.x, size.y) * 0.38
	var offset := position - size * 0.5
	var raw := offset / maxf(radius, 1.0)
	if raw.length() > 1.0:
		raw = raw.normalized()
	if raw.length() < deadzone:
		raw = Vector2.ZERO
	_set_output(raw)

func _set_output(value: Vector2) -> void:
	output = value
	value_changed.emit(output)
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.38
	draw_circle(center, radius + 5.0, Color(0.04, 0.06, 0.09, 0.28))
	draw_circle(center, radius, Color(0.18, 0.22, 0.28, 0.48))
	draw_arc(center, radius, 0.0, TAU, 64, Color(0.72, 0.8, 0.9, 0.55), 2.0, true)
	var knob_center := center + output * radius
	draw_circle(knob_center, radius * 0.38, Color(0.55, 0.72, 0.9, 0.8))
	draw_arc(knob_center, radius * 0.38, 0.0, TAU, 48, Color(0.9, 0.96, 1.0, 0.9), 2.0, true)
