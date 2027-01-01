extends CanvasLayer
class_name LifecycleUI

signal pause_requested
signal resume_requested
signal retry_requested
signal next_level_requested

var _pause_button: Button
var _panel: PanelContainer
var _title: Label
var _description: Label
var _primary_button: Button
var _secondary_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	_build_ui()
	GameManager.state_changed.connect(_on_state_changed)
	_refresh()


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_pause_button = Button.new()
	_pause_button.text = "Ⅱ"
	_pause_button.custom_minimum_size = Vector2(64, 58)
	_pause_button.anchor_left = 1.0
	_pause_button.anchor_right = 1.0
	_pause_button.offset_left = -82.0
	_pause_button.offset_top = 18.0
	_pause_button.offset_right = -18.0
	_pause_button.offset_bottom = 76.0
	_pause_button.pressed.connect(func() -> void: pause_requested.emit())
	root.add_child(_pause_button)

	_panel = PanelContainer.new()
	_panel.anchor_left = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = -210.0
	_panel.offset_top = -145.0
	_panel.offset_right = 210.0
	_panel.offset_bottom = 145.0
	_panel.visible = false
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 14)
	_panel.add_child(layout)

	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 30)
	layout.add_child(_title)

	_description = Label.new()
	_description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(_description)

	_primary_button = Button.new()
	_primary_button.custom_minimum_size.y = 54
	_primary_button.pressed.connect(_on_primary_pressed)
	layout.add_child(_primary_button)

	_secondary_button = Button.new()
	_secondary_button.custom_minimum_size.y = 48
	_secondary_button.text = "إعادة المحاولة"
	_secondary_button.pressed.connect(func() -> void: retry_requested.emit())
	layout.add_child(_secondary_button)


func _on_state_changed(_previous: int, _next: int) -> void:
	_refresh()


func _refresh() -> void:
	var state: int = GameManager.state
	_pause_button.visible = state == GameManager.State.PLAYING
	_panel.visible = state != GameManager.State.PLAYING
	match state:
		GameManager.State.PLAYING:
			_primary_button.disabled = false
			return
		GameManager.State.PAUSED:
			_primary_button.disabled = false
			_title.text = "اللعبة متوقفة"
			_description.text = "يمكنك متابعة المرحلة عندما تكون مستعداً."
			_primary_button.text = "متابعة"
			_secondary_button.visible = true
		GameManager.State.DYING:
			_primary_button.disabled = false
			_title.text = "انتهت المحاولة"
			_description.text = "سقطت خارج حدود المرحلة. أعد المحاولة للبدء من جديد."
			_primary_button.text = "إعادة المحاولة"
			_secondary_button.visible = false
		GameManager.State.COMPLETED:
			_primary_button.disabled = false
			_title.text = "أحسنت! اكتملت المرحلة"
			_description.text = "المرحلة %d من %d" % [GameManager.current_level, GameManager.MAX_LEVELS]
			if GameManager.current_level < GameManager.MAX_LEVELS:
				_primary_button.text = "المرحلة التالية"
			else:
				_primary_button.text = "اكتملت جميع المراحل"
				_primary_button.disabled = true
			_secondary_button.visible = false


func _on_primary_pressed() -> void:
	match GameManager.state:
		GameManager.State.PAUSED:
			resume_requested.emit()
		GameManager.State.DYING:
			retry_requested.emit()
		GameManager.State.COMPLETED:
			if GameManager.current_level < GameManager.MAX_LEVELS:
				next_level_requested.emit()
