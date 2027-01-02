extends CanvasLayer
class_name LifecycleUI

const StageCatalog = preload("res://scripts/stage_catalog.gd")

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
var _time15_button: Button
var _time60_button: Button
var _health_bar: ProgressBar
var _time_label: Label
var _stage_name_label: Label
var _health_label: Label
var _damage_flash: ColorRect
var _protection_frame: Panel
var _protection_tween: Tween
var _damage_protection_active := false
var _shield_active := false
var _flash_tween: Tween
var _preparation_overlay: ColorRect
var _preparation_title: Label
var _preparation_detail: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	_build_ui()
	_build_preparation_overlay()
	GameManager.state_changed.connect(_on_state_changed)
	GameManager.time_updated.connect(_on_time_updated)
	var player := get_parent().get_node_or_null("Player") as PlayerController
	if player != null:
		player.health_changed.connect(_on_health_changed)
		player.damage_received.connect(_on_damage_received)
		player.protection_changed.connect(_on_protection_changed)
		player.shield_changed.connect(_on_shield_changed)
		_on_health_changed(player.current_health, player.maximum_health)
	_on_time_updated(GameManager.remaining_time)
	_refresh()

func _build_preparation_overlay() -> void:
	_preparation_overlay = ColorRect.new()
	_preparation_overlay.name = "StagePreparationOverlay"
	_preparation_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_preparation_overlay.color = Color(0.018, 0.035, 0.025, 0.97)
	_preparation_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_preparation_overlay.visible = false
	add_child(_preparation_overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_preparation_overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(520, 190)
	center.add_child(panel)
	var layout := VBoxContainer.new()
	layout.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.add_theme_constant_override("separation", 16)
	panel.add_child(layout)
	_preparation_title = Label.new()
	_preparation_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preparation_title.add_theme_font_size_override("font_size", 30)
	layout.add_child(_preparation_title)
	_preparation_detail = Label.new()
	_preparation_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preparation_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preparation_detail.add_theme_font_size_override("font_size", 20)
	layout.add_child(_preparation_detail)

func show_preparation(title: String, detail: String) -> void:
	_preparation_title.text = title
	_preparation_detail.text = detail
	_preparation_overlay.visible = true

func finish_preparation() -> void:
	_preparation_overlay.visible = false

func show_preparation_error(detail: String) -> void:
	_preparation_title.text = "تعذر تجهيز المرحلة"
	_preparation_detail.text = detail
	_preparation_overlay.visible = true

func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.layout_direction = Control.LAYOUT_DIRECTION_LTR
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_protection_frame = Panel.new()
	_protection_frame.anchor_left = 0.0
	_protection_frame.anchor_right = 0.0
	_protection_frame.offset_left = 14.0
	_protection_frame.offset_top = 66.0
	_protection_frame.offset_right = 286.0
	_protection_frame.offset_bottom = 112.0
	_protection_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	frame_style.border_color = Color(0.12, 0.55, 1.0, 1.0)
	frame_style.set_border_width_all(3)
	frame_style.set_corner_radius_all(5)
	_protection_frame.add_theme_stylebox_override("panel", frame_style)
	_protection_frame.visible = false
	root.add_child(_protection_frame)

	_time_label = Label.new()
	_time_label.anchor_left = 0.5
	_time_label.anchor_right = 0.5
	_time_label.offset_left = -110.0
	_time_label.offset_top = 12.0
	_time_label.offset_right = 110.0
	_time_label.offset_bottom = 50.0
	_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_time_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_time_label.add_theme_font_size_override("font_size", 30)
	_time_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55, 1.0))
	_time_label.text = "الوقت 04:10"
	root.add_child(_time_label)

	_stage_name_label = Label.new()
	_stage_name_label.anchor_left = 0.5
	_stage_name_label.anchor_right = 0.5
	_stage_name_label.offset_left = -190.0
	_stage_name_label.offset_top = 48.0
	_stage_name_label.offset_right = 190.0
	_stage_name_label.offset_bottom = 74.0
	_stage_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stage_name_label.add_theme_font_size_override("font_size", 18)
	_stage_name_label.add_theme_color_override("font_color", Color(0.88, 0.94, 0.82, 0.95))
	_stage_name_label.text = StageCatalog.get_stage_name(GameManager.current_level)
	root.add_child(_stage_name_label)

	_health_bar = ProgressBar.new()
	_health_bar.show_percentage = false
	_health_bar.custom_minimum_size = Vector2(260, 34)
	_health_bar.anchor_left = 0.0
	_health_bar.anchor_right = 0.0
	_health_bar.offset_left = 18.0
	_health_bar.offset_top = 72.0
	_health_bar.offset_right = 282.0
	_health_bar.offset_bottom = 106.0
	root.add_child(_health_bar)

	_health_label = Label.new()
	_health_label.anchor_left = 0.0
	_health_label.anchor_right = 0.0
	_health_label.offset_left = 18.0
	_health_label.offset_top = 110.0
	_health_label.offset_right = 282.0
	_health_label.offset_bottom = 140.0
	_health_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_health_label.add_theme_font_size_override("font_size", 22)
	_health_label.text = "الصحة 100 / 100"
	root.add_child(_health_label)

	_damage_flash = ColorRect.new()
	_damage_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_damage_flash.color = Color(0.85, 0.02, 0.02, 0.0)
	_damage_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_damage_flash)

	_pause_button = Button.new()
	_pause_button.text = "Ⅱ"
	_pause_button.custom_minimum_size = Vector2(58, 52)
	_pause_button.anchor_left = 1.0
	_pause_button.anchor_right = 1.0
	_pause_button.offset_left = -76.0
	_pause_button.offset_top = 12.0
	_pause_button.offset_right = -18.0
	_pause_button.offset_bottom = 64.0
	_pause_button.add_theme_font_size_override("font_size", 28)
	_pause_button.pressed.connect(func() -> void: pause_requested.emit())
	root.add_child(_pause_button)

	_panel = PanelContainer.new()
	_panel.anchor_left = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = -minf(330.0, get_viewport().get_visible_rect().size.x * 0.44)
	_panel.offset_top = -145.0
	_panel.offset_right = minf(330.0, get_viewport().get_visible_rect().size.x * 0.44)
	_panel.offset_bottom = 145.0
	_panel.visible = false
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 14)
	_panel.add_child(layout)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 32)
	layout.add_child(_title)
	_description = Label.new()
	_description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description.add_theme_font_size_override("font_size", 21)
	layout.add_child(_description)
	_primary_button = Button.new()
	_primary_button.custom_minimum_size.y = 58
	_primary_button.add_theme_font_size_override("font_size", 22)
	_primary_button.pressed.connect(_on_primary_pressed)
	layout.add_child(_primary_button)
	_secondary_button = Button.new()
	_secondary_button.custom_minimum_size.y = 54
	_secondary_button.add_theme_font_size_override("font_size", 22)
	_secondary_button.text = "إعادة المحاولة"
	_secondary_button.pressed.connect(func() -> void: retry_requested.emit())
	layout.add_child(_secondary_button)
	_time15_button = Button.new()
	_time15_button.text = "زيادة 15 ثانية - زمردة واحدة"
	_time15_button.custom_minimum_size.y = 48
	_time15_button.add_theme_font_size_override("font_size", 20)
	_time15_button.pressed.connect(func() -> void: GameManager.buy_time_extension(15))
	layout.add_child(_time15_button)
	_time60_button = Button.new()
	_time60_button.text = "زيادة 60 ثانية - 3 زمردات"
	_time60_button.custom_minimum_size.y = 48
	_time60_button.add_theme_font_size_override("font_size", 20)
	_time60_button.pressed.connect(func() -> void: GameManager.buy_time_extension(60))
	layout.add_child(_time60_button)

func _on_time_updated(remaining_seconds: float) -> void:
	_time_label.text = "الوقت  " + GameManager.format_time(remaining_seconds)
	_time_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.25, 1.0) if remaining_seconds <= 30.0 else Color(1.0, 0.92, 0.55, 1.0))

func _on_health_changed(current: float, maximum: float) -> void:
	_health_bar.max_value = maximum
	_health_bar.value = current
	_health_label.text = "الصحة %d / %d" % [roundi(current), roundi(maximum)]

func _on_protection_changed(active: bool, _remaining: float) -> void:
	_damage_protection_active = active
	_set_protection_frame(_damage_protection_active or _shield_active)

func _on_shield_changed(active: bool, _remaining: float) -> void:
	_shield_active = active
	_set_protection_frame(_damage_protection_active or _shield_active)

func _set_protection_frame(active: bool) -> void:
	if _protection_frame.visible == active:
		return
	if _protection_tween != null and _protection_tween.is_running():
		_protection_tween.kill()
	_protection_frame.visible = active
	if not active:
		return
	_protection_frame.modulate.a = 1.0
	_protection_tween = create_tween()
	_protection_tween.set_loops()
	_protection_tween.tween_property(_protection_frame, "modulate:a", 0.28, 0.42)
	_protection_tween.tween_property(_protection_frame, "modulate:a", 1.0, 0.42)

func _on_damage_received(_amount: float, _source: String) -> void:
	if _flash_tween != null and _flash_tween.is_running():
		_flash_tween.kill()
	_damage_flash.color.a = 0.28
	_flash_tween = create_tween()
	_flash_tween.tween_property(_damage_flash, "color:a", 0.0, 0.28)

func _on_state_changed(_previous: int, _next: int) -> void:
	_refresh()

func _refresh() -> void:
	var state: int = GameManager.state
	_pause_button.visible = state == GameManager.State.PLAYING
	_panel.visible = state != GameManager.State.PLAYING
	_time15_button.visible = state == GameManager.State.DYING and GameManager.death_reason == "time_up"
	_time60_button.visible = state == GameManager.State.DYING and GameManager.death_reason == "time_up"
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
			_description.text = _death_description(GameManager.death_reason)
			_primary_button.text = "إعادة المحاولة"
			_secondary_button.visible = false
		GameManager.State.COMPLETED:
			_primary_button.disabled = false
			_title.text = "أحسنت! اكتملت المرحلة"
			var stage_name := StageCatalog.get_stage_name(GameManager.current_level)
			_description.text = "%s\nزمن الإكمال: %s\nأفضل زمن: %s" % [stage_name, GameManager.format_time(GameManager.last_completion_time), GameManager.format_time(GameManager.best_completion_time)]
			if GameManager.is_level_unlocked(GameManager.current_level + 1):
				_primary_button.text = "المرحلة التالية"
			elif GameManager.current_level == GameManager.CAMPAIGN_LEVELS:
				_primary_button.text = "العودة إلى قائمة المراحل"
				_description.text += "\nاكتملت الحملة الرئيسية. يمكنك فتح المراحل الخاصة من القائمة."
			elif GameManager.current_level < GameManager.MAX_LEVELS:
				_primary_button.text = "العودة إلى قائمة المراحل"
				_description.text += "\nهذه مرحلة خاصة مقفلة حتى فتحها."
			else:
				_primary_button.text = "اكتملت جميع المراحل"
				_primary_button.disabled = true
			_secondary_button.visible = false

func _death_description(reason: String) -> String:
	match reason:
		"inescapable_fire":
			return "دخلت منطقة نار قاتلة لا يوجد لها مخرج."
		"carnivorous_plant":
			return "أمسك بك النبات المفترس."
		"abyss":
			return "سقطت في الهاوية."
		"fall":
			return "سقطت خارج حدود الطريق."
		"time_up":
			return "انتهى الوقت المحدد للمرحلة."
		"health_depleted":
			return "نفدت صحتك بسبب الأضرار التي تلقيتها."
		_:
			return "انتهت المحاولة بسبب خطر في المرحلة."

func _on_primary_pressed() -> void:
	match GameManager.state:
		GameManager.State.PAUSED:
			resume_requested.emit()
		GameManager.State.DYING:
			retry_requested.emit()
		GameManager.State.COMPLETED:
			if GameManager.is_level_unlocked(GameManager.current_level + 1):
				next_level_requested.emit()
			else:
				get_tree().paused = false
				get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
