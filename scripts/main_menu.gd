extends Control

const StageCatalog = preload("res://scripts/stage_catalog.gd")

var _selected_level := 1
var _level_select: VBoxContainer
var _level_detail: Label
var _level_buttons: Array[Button] = []
var _special_unlock_button: Button
var _status: Label
var _shop: VBoxContainer
var _menu: VBoxContainer
var _loading_panel: PanelContainer
var _loading_label: Label
var _loading_detail: Label
var _loading_bar: ProgressBar
var _menu_loading_label: Label
var _menu_loading_bar: ProgressBar
var _stage_loading := false
var _prepared_stage: Node3D
const STAGE_SCENE_PATH := "res://scenes/combat_test.tscn"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_selected_level = GameManager.current_level if GameManager.is_level_unlocked(GameManager.current_level) else 1
	_build()
	_refresh()
	_preload_stage()

func _process(_delta: float) -> void:
	if _prepared_stage != null:
		return
	var progress: Array = []
	var status := ResourceLoader.load_threaded_get_status(STAGE_SCENE_PATH, progress)
	var amount := 0.0
	if not progress.is_empty():
		amount = clampf(float(progress[0]), 0.0, 1.0)

	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		_menu_loading_label.text = "جارٍ تجهيز المرحلة التجريبية... %d%%" % roundi(amount * 100.0)
		_menu_loading_bar.value = amount * 100.0
		if _stage_loading:
			_loading_detail.text = "جارٍ تحميل موارد المرحلة... %d%%" % roundi(amount * 100.0)
			_loading_bar.value = amount * 100.0
	elif status == ResourceLoader.THREAD_LOAD_LOADED:
		_menu_loading_label.text = "تم تحميل ملفات المرحلة"
		_menu_loading_bar.value = 70.0
		if _stage_loading:
			_enter_loaded_stage()
	elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		_menu_loading_label.text = "تعذر تجهيز المرحلة"
		_menu_loading_bar.value = 0.0
		if _stage_loading:
			_stage_loading = false
			_loading_label.text = "تعذر تحميل المرحلة"
			_loading_detail.text = "تحقق من ملفات المرحلة ثم حاول مجدداً."
			_loading_bar.value = 0.0

func _preload_stage() -> void:
	var status := ResourceLoader.load_threaded_get_status(STAGE_SCENE_PATH)
	if status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		var error := ResourceLoader.load_threaded_request(STAGE_SCENE_PATH, "PackedScene", false)
		if error != OK:
			push_warning("Could not start threaded stage preload: %s" % error)
			_menu_loading_label.text = "تعذر بدء تجهيز المرحلة"

func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = Color(0.025, 0.045, 0.075)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_left = 16.0
	center.offset_right = -16.0
	center.offset_top = 12.0
	center.offset_bottom = -12.0
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(minf(get_viewport_rect().size.x - 32.0, 760.0), minf(get_viewport_rect().size.y - 24.0, 360.0))
	center.add_child(panel)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)

	var layout := VBoxContainer.new()
	layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_theme_constant_override("separation", 12)
	scroll.add_child(layout)

	var heading := Label.new()
	heading.text = "SIDIHPOVINARYIS"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 36)
	layout.add_child(heading)

	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 21)
	layout.add_child(_status)

	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 9)
	layout.add_child(_menu)
	_add_button(_menu, "بدء اللعب", _start_game)
	_add_button(_menu, "اختيار المرحلة", _select_level)
	_add_button(_menu, "المتجر", _open_shop)
	_add_button(_menu, "الإعدادات", _settings)

	_menu_loading_label = Label.new()
	_menu_loading_label.text = "جارٍ بدء تجهيز المرحلة التجريبية..."
	_menu_loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu_loading_label.add_theme_font_size_override("font_size", 17)
	layout.add_child(_menu_loading_label)
	_menu_loading_bar = ProgressBar.new()
	_menu_loading_bar.custom_minimum_size = Vector2(0, 16)
	_menu_loading_bar.min_value = 0.0
	_menu_loading_bar.max_value = 100.0
	_menu_loading_bar.value = 0.0
	layout.add_child(_menu_loading_bar)

	_shop = VBoxContainer.new()
	_shop.add_theme_constant_override("separation", 8)
	_shop.visible = false
	layout.add_child(_shop)
	_add_button(_shop, "تحويل 25 ذهباً إلى زمردة", _exchange)
	_add_button(_shop, "شراء 5 كرزات - 30 ذهباً", _buy_cherries)
	_add_button(_shop, "شراء درع - 30 ذهب", _buy_shield)
	_add_button(_shop, "شراء زهرة - 50 ذهب", _buy_flower)
	_add_button(_shop, "حزمة المغامر: 3 دروع + 3 زهور + 25 كرز - 15 زمردة", _buy_bundle)
	_add_button(_shop, "زيادة الوقت عند الخسارة: 15 ثانية / زمردة", _time_info)
	_add_button(_shop, "عودة", _close_shop)

	_level_select = VBoxContainer.new()
	_level_select.add_theme_constant_override("separation", 8)
	_level_select.visible = false
	layout.add_child(_level_select)
	var level_heading := Label.new()
	level_heading.text = "اختيار المرحلة"
	level_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_heading.add_theme_font_size_override("font_size", 28)
	_level_select.add_child(level_heading)
	_level_detail = Label.new()
	_level_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_level_detail.add_theme_font_size_override("font_size", 18)
	_level_select.add_child(_level_detail)
	_level_buttons.clear()
	for level_number in range(1, GameManager.MAX_LEVELS + 1):
		var level_button := Button.new()
		level_button.custom_minimum_size.y = 54.0
		level_button.add_theme_font_size_override("font_size", 20)
		level_button.pressed.connect(_choose_level.bind(level_number))
		_level_select.add_child(level_button)
		_level_buttons.append(level_button)
	_special_unlock_button = Button.new()
	_special_unlock_button.text = "فتح المراحل الخاصة الثلاث - 30 زمردة"
	_special_unlock_button.custom_minimum_size.y = 54.0
	_special_unlock_button.add_theme_font_size_override("font_size", 19)
	_special_unlock_button.pressed.connect(_unlock_special_levels)
	_level_select.add_child(_special_unlock_button)
	_add_button(_level_select, "عودة للقائمة", _close_level_select)

	var footer := Label.new()
	footer.text = "الإعدادات الأساسية متاحة من واجهة التحكم أثناء المرحلة."
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer.add_theme_font_size_override("font_size", 18)
	layout.add_child(footer)

	_loading_panel = PanelContainer.new()
	_loading_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_loading_panel.offset_left = 24.0
	_loading_panel.offset_top = 24.0
	_loading_panel.offset_right = -24.0
	_loading_panel.offset_bottom = -24.0
	_loading_panel.visible = false
	_loading_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_loading_panel)
	var loading_layout := VBoxContainer.new()
	loading_layout.alignment = BoxContainer.ALIGNMENT_CENTER
	loading_layout.add_theme_constant_override("separation", 18)
	_loading_panel.add_child(loading_layout)
	_loading_label = Label.new()
	_loading_label.text = "نجهّز المرحلة التجريبية"
	_loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_label.add_theme_font_size_override("font_size", 32)
	loading_layout.add_child(_loading_label)
	_loading_detail = Label.new()
	_loading_detail.text = "تحميل المرحلة ومواردها المحفوظة..."
	_loading_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_detail.add_theme_font_size_override("font_size", 21)
	loading_layout.add_child(_loading_detail)
	_loading_bar = ProgressBar.new()
	_loading_bar.custom_minimum_size = Vector2(0, 28)
	_loading_bar.min_value = 0.0
	_loading_bar.max_value = 100.0
	_loading_bar.value = 0.0
	loading_layout.add_child(_loading_bar)

func _add_button(parent: VBoxContainer, caption: String, action: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 58.0
	button.add_theme_font_size_override("font_size", 22)
	button.pressed.connect(action)
	parent.add_child(button)

func _refresh() -> void:
	var stage_name := StageCatalog.get_stage_name(_selected_level)
	_status.text = "%s  |  ذهب %d   |   زمرد %d   |   زهور %d   |   دروع %d   |   كرز %d" % [stage_name, GameManager.gold, GameManager.emeralds, GameManager.flowers, GameManager.shields, GameManager.cherries]
	for index in range(_level_buttons.size()):
		var level_number := index + 1
		var stage: Dictionary = StageCatalog.get_stage(level_number)
		var unlocked := GameManager.is_level_unlocked(level_number)
		var marker := "✓" if GameManager.completed_levels.has(level_number) else ("▶" if unlocked else "🔒")
		_level_buttons[index].text = "%s  %02d - %s (%s)" % [marker, level_number, stage.get("name", "مرحلة"), stage.get("biome", "")]
		_level_buttons[index].disabled = not unlocked
		_level_buttons[index].modulate = Color(1, 1, 1, 1) if unlocked else Color(0.62, 0.62, 0.62, 1)
	if _level_detail != null:
		var selected_stage: Dictionary = StageCatalog.get_stage(_selected_level)
		_level_detail.text = "%s\n%s" % [selected_stage.get("biome", ""), selected_stage.get("description", "")]
	if _special_unlock_button != null:
		_special_unlock_button.visible = not GameManager.special_levels_unlocked
		_special_unlock_button.disabled = GameManager.emeralds < GameManager.SPECIAL_UNLOCK_COST
		_special_unlock_button.text = "فتح المراحل الخاصة الثلاث - 30 زمردة (لديك %d)" % GameManager.emeralds

func _start_game() -> void:
	GameManager.current_level = _selected_level
	_menu.visible = false
	_shop.visible = false
	var status := ResourceLoader.load_threaded_get_status(STAGE_SCENE_PATH)
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		_stage_loading = true
		_enter_loaded_stage()
		return
	_loading_panel.visible = true
	_loading_label.text = "نجهّز المرحلة التجريبية"
	_loading_detail.text = "تحميل المرحلة ومواردها المحفوظة..."
	_loading_bar.value = 0.0
	_stage_loading = true
	_preload_stage()

func _enter_loaded_stage() -> void:
	if not _stage_loading or _prepared_stage != null:
		return
	_stage_loading = false
	_loading_panel.visible = true
	_loading_label.text = "نجهّز الغابة قبل الدخول"
	_loading_detail.text = "تحميل ملفات المرحلة اكتمل. الآن نبني الأشجار والأرض والإضاءة..."
	_loading_bar.value = 70.0
	var packed_stage := ResourceLoader.load_threaded_get(STAGE_SCENE_PATH) as PackedScene
	if packed_stage == null:
		_show_stage_error("تعذر فتح ملفات المرحلة.")
		return
	GameManager.cached_stage = packed_stage
	var instance := packed_stage.instantiate() as Node3D
	if instance == null:
		_show_stage_error("تعذر إنشاء المرحلة.")
		return
	instance.visible = false
	get_tree().root.add_child(instance)
	_prepared_stage = instance
	var forest := instance.get_node_or_null("ForestStageVisuals")
	if forest == null or not forest.has_signal("preparation_finished"):
		_prepared_stage.queue_free()
		_prepared_stage = null
		_show_stage_error("لم يتم العثور على نظام تجهيز الغابة.")
		return
	for child in instance.get_children():
		if child is CanvasLayer:
			(child as CanvasLayer).visible = false
	forest.preparation_finished.connect(_on_stage_preparation_finished)

func _on_stage_preparation_finished(success: bool, details: String) -> void:
	if _prepared_stage == null:
		return
	if not success:
		_prepared_stage.queue_free()
		_prepared_stage = null
		_show_stage_error("لم يكتمل تجهيز الغابة: " + details)
		return
	_loading_bar.value = 100.0
	_loading_label.text = "اكتمل تجهيز الغابة"
	_loading_detail.text = "تم تجهيز البيئة بالكامل. جارٍ فتح المرحلة..."
	for child in _prepared_stage.get_children():
		if child is CanvasLayer:
			(child as CanvasLayer).visible = true
	_prepared_stage.visible = true
	get_tree().current_scene = _prepared_stage
	queue_free()

func _show_stage_error(details: String) -> void:
	_loading_panel.visible = true
	_loading_label.text = "تعذر تجهيز المرحلة"
	_loading_detail.text = details
	_loading_bar.value = 0.0
	_menu.visible = true
	_stage_loading = false

func _select_level() -> void:
	_menu.visible = false
	_shop.visible = false
	_level_select.visible = true
	_refresh()

func _choose_level(level_number: int) -> void:
	if not GameManager.is_level_unlocked(level_number):
		return
	_selected_level = level_number
	_level_select.visible = false
	_menu.visible = true
	_refresh()

func _close_level_select() -> void:
	_level_select.visible = false
	_menu.visible = true

func _unlock_special_levels() -> void:
	var unlocked := GameManager.unlock_special_levels_with_emeralds()
	_notify("تم فتح المراحل الخاصة الثلاث." if unlocked else "تحتاج إلى 30 زمردة لفتح المراحل الخاصة.")
	_refresh()

func _open_shop() -> void:
	_menu.visible = false
	_shop.visible = true
	_refresh()

func _close_shop() -> void:
	_shop.visible = false
	_menu.visible = true
	_refresh()

func _exchange() -> void:
	_notify("تم تحويل الذهب" if GameManager.exchange_gold_for_emerald() else "تحتاج إلى 25 ذهباً")
	_refresh()

func _buy_cherries() -> void:
	_notify("تم شراء الكرز" if GameManager.buy_resource("cherry", 5) else "ذهب غير كافٍ")
	_refresh()

func _buy_shield() -> void:
	_notify("تم شراء الدرع" if GameManager.buy_resource("shield", 1) else "ذهب غير كافٍ")
	_refresh()

func _buy_flower() -> void:
	_notify("تم شراء الزهرة" if GameManager.buy_resource("flower", 1) else "ذهب غير كافٍ")
	_refresh()

func _buy_bundle() -> void:
	_notify("تم شراء حزمة المغامر" if GameManager.buy_adventurer_bundle() else "تحتاج إلى 15 زمردة")
	_refresh()

func _time_info() -> void:
	_notify("زيادة الوقت متاحة بعد خسارة الوقت أثناء المرحلة.")

func _settings() -> void:
	_notify("إعدادات التحكم متاحة داخل المرحلة حالياً.")

func _notify(message: String) -> void:
	_status.text = message
