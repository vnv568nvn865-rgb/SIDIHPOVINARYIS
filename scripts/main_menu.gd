extends Control

var _status: Label
var _shop: VBoxContainer
var _menu: VBoxContainer

func _ready() -> void:
	_build()
	_refresh()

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

	_shop = VBoxContainer.new()
	_shop.add_theme_constant_override("separation", 8)
	_shop.visible = false
	layout.add_child(_shop)
	_add_button(_shop, "تحويل 25 ذهباً إلى زمردة", _exchange)
	_add_button(_shop, "شراء 5 كرزات - 30 ذهباً", _buy_cherries)
	_add_button(_shop, "شراء درع - 30 ذهباً", _buy_shield)
	_add_button(_shop, "شراء زهرة - 50 ذهباً", _buy_flower)
	_add_button(_shop, "حزمة المغامر: 3 دروع + 3 زهور + 25 كرز - 15 زمردة", _buy_bundle)
	_add_button(_shop, "زيادة الوقت عند الخسارة: 15 ثانية / زمردة", _time_info)
	_add_button(_shop, "عودة", _close_shop)

	var footer := Label.new()
	footer.text = "الإعدادات الأساسية متاحة من واجهة التحكم أثناء المرحلة."
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer.add_theme_font_size_override("font_size", 18)
	layout.add_child(footer)

func _add_button(parent: VBoxContainer, caption: String, action: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 58.0
	button.add_theme_font_size_override("font_size", 22)
	button.pressed.connect(action)
	parent.add_child(button)

func _refresh() -> void:
	_status.text = "ذهب %d   |   زمرد %d   |   زهور %d   |   دروع %d   |   كرز %d" % [GameManager.gold, GameManager.emeralds, GameManager.flowers, GameManager.shields, GameManager.cherries]

func _start_game() -> void:
	GameManager.current_level = 1
	get_tree().change_scene_to_file("res://scenes/combat_test.tscn")

func _select_level() -> void:
	_status.text = "المتاح حالياً: المرحلة التجريبية الأولى. المراحل الأخرى ستضاف لاحقاً."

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
