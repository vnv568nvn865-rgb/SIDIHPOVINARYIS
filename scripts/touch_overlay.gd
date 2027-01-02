extends Control
class_name TouchOverlay

signal movement_changed(value: Vector2)
signal jump_pressed
signal crouch_toggled(enabled: bool)
signal cherry_pressed

var _joystick_touch := -1
var _joystick_target := Vector2.ZERO
var _joystick_value := Vector2.ZERO
var _crouched := false
var _jump_rect := Rect2()
var _crouch_rect := Rect2()
var _cherry_rect := Rect2()
var _joystick_center := Vector2.ZERO
var _joystick_radius := 1.0
var _margin := 0.0

# Smooths rapid thumb movement without making the controls feel sluggish.
@export_range(4.0, 30.0, 0.5) var joystick_response := 22.0
@export_range(0.05, 0.25, 0.01) var joystick_deadzone := 0.13
@export_range(0.0, 0.06, 0.005) var joystick_inward_offset := 0.025
@export_range(0.10, 0.35, 0.01) var joystick_axis_snap_threshold := 0.22
@export_range(1.0, 2.0, 0.05) var joystick_axis_dominance := 1.25

func _ready() -> void:
	# Keep the overlay out of GUI hit-testing so unhandled right-side
	# touches and drags can reach PlayerController for camera look.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	queue_redraw()

func _process(delta: float) -> void:
	var blend := 1.0 - exp(-joystick_response * delta)
	var next_value := _joystick_value.lerp(_joystick_target, blend)
	if next_value.distance_squared_to(_joystick_target) < 0.0004:
		next_value = _joystick_target
	if not next_value.is_equal_approx(_joystick_value):
		_joystick_value = next_value
		movement_changed.emit(_joystick_value)
		queue_redraw()

func _layout() -> void:
	var short_side := minf(size.x, size.y)
	_margin = maxf(18.0, short_side * 0.065)
	_joystick_radius = short_side * 0.16
	# Move the complete joystick slightly inward, keeping its original height.
	var inward := short_side * joystick_inward_offset
	_joystick_center = Vector2(_margin + _joystick_radius + inward, size.y - _margin - _joystick_radius)
	var bw := minf(short_side * 0.27, size.x * 0.17)
	var bh := short_side * 0.19
	var gap := short_side * 0.04
	var right := size.x - _margin
	var top := size.y - _margin - bh
	_crouch_rect = Rect2(Vector2(right - bw, top), Vector2(bw, bh))
	_jump_rect = Rect2(Vector2(right - bw * 2.0 - gap, top), Vector2(bw, bh))
	_cherry_rect = Rect2(Vector2(right - bw * 3.0 - gap * 2.0, top), Vector2(bw, bh))

func _input(event: InputEvent) -> void:
	_layout()
	if event is InputEventScreenTouch:
		var p := make_canvas_position_local(event.position)
		if event.pressed:
			if _joystick_touch == -1 and p.distance_to(_joystick_center) <= _joystick_radius * 1.8:
				_joystick_touch = event.index
				_update_joystick(p)
				get_viewport().set_input_as_handled()
			elif _jump_rect.has_point(p):
				jump_pressed.emit()
				get_viewport().set_input_as_handled()
			elif _cherry_rect.has_point(p):
				cherry_pressed.emit()
				get_viewport().set_input_as_handled()
			elif _crouch_rect.has_point(p):
				_crouched = not _crouched
				crouch_toggled.emit(_crouched)
				queue_redraw()
				get_viewport().set_input_as_handled()
		elif event.index == _joystick_touch:
			_joystick_touch = -1
			_set_joystick(Vector2.ZERO)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == _joystick_touch:
		_update_joystick(make_canvas_position_local(event.position))
		get_viewport().set_input_as_handled()

func _update_joystick(p: Vector2) -> void:
	_set_joystick(((p - _joystick_center) / maxf(_joystick_radius, 1.0)).limit_length(1.0))

func _set_joystick(v: Vector2) -> void:
	var filtered := v
	# Snap small unintended thumb drift to the dominant cardinal axis.
	# Strong deliberate diagonal input remains fully available.
	if absf(filtered.y) >= 0.30 and absf(filtered.x) < joystick_axis_snap_threshold and absf(filtered.y) >= absf(filtered.x) * joystick_axis_dominance:
		filtered.x = 0.0
	elif absf(filtered.x) >= 0.30 and absf(filtered.y) < joystick_axis_snap_threshold and absf(filtered.x) >= absf(filtered.y) * joystick_axis_dominance:
		filtered.y = 0.0
	_joystick_target = Vector2.ZERO if filtered.length() < joystick_deadzone else filtered
	queue_redraw()

func _draw() -> void:
	_layout()
	# Outer pad: subtle depth and a clear boundary.
	draw_circle(_joystick_center + Vector2(0.0, 3.0), _joystick_radius, Color(0.0, 0.0, 0.0, 0.20))
	draw_circle(_joystick_center, _joystick_radius, Color(0.04, 0.07, 0.11, 0.52))
	draw_arc(_joystick_center, _joystick_radius, 0.0, TAU, 64, Color(0.78, 0.86, 0.96, 0.82), 3.0, true)
	# Small center marker makes the neutral position easier to judge.
	draw_circle(_joystick_center, _joystick_radius * 0.055, Color(0.86, 0.92, 1.0, 0.45))
	var knob := _joystick_center + _joystick_value * _joystick_radius
	draw_circle(knob + Vector2(0.0, 2.0), _joystick_radius * 0.40, Color(0.0, 0.0, 0.0, 0.20))
	draw_circle(knob, _joystick_radius * 0.40, Color(0.35, 0.62, 0.88, 0.94))
	draw_arc(knob, _joystick_radius * 0.40, 0.0, TAU, 48, Color(0.94, 0.97, 1.0, 0.95), 3.0, true)
	_draw_button(_jump_rect, "قفز", false)
	_draw_button(_cherry_rect, "كرز", false)
	_draw_button(_crouch_rect, "انحناء", _crouched)

func _draw_button(r: Rect2, label: String, active: bool) -> void:
	var fill := Color(0.08, 0.15, 0.23, 0.78) if not active else Color(0.12, 0.38, 0.55, 0.88)
	draw_rect(r, fill, true)
	draw_rect(r, Color(0.82, 0.9, 1.0, 0.9), false, 3.0)
	var font := ThemeDB.fallback_font
	var fs := int(clampf(r.size.y * 0.30, 18.0, 32.0))
	var ts := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_string(font, r.position + Vector2((r.size.x-ts.x)*0.5, (r.size.y+ts.y)*0.32), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
