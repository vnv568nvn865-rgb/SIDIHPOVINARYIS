extends CanvasLayer
class_name EconomyHUD

var _root: Control
var _wallet: Label
var _notice: Label
var _notice_timer := 0.0

func _ready() -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	GameManager.wallet_changed.connect(_refresh)
	GameManager.state_changed.connect(_on_state_changed)
	_refresh()

func _process(delta: float) -> void:
	if _notice_timer > 0.0:
		_notice_timer -= delta
		if _notice_timer <= 0.0:
			_notice.visible = false

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# Compact resource panel on the upper-right; health stays separate on the upper-left.
	var panel := VBoxContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -420.0
	panel.offset_right = -12.0
	panel.offset_top = 70.0
	panel.offset_bottom = 148.0
	panel.add_theme_constant_override("separation", 7)
	_root.add_child(panel)

	_wallet = Label.new()
	_wallet.add_theme_font_size_override("font_size", 22)
	_wallet.add_theme_color_override("font_color", Color(1.0, 0.9, 0.42))
	panel.add_child(_wallet)

	var inventory_row := HBoxContainer.new()
	inventory_row.add_theme_constant_override("separation", 5)
	panel.add_child(inventory_row)

	_add_resource(inventory_row, "cherry", "كرز", "+", 92)
	_add_resource(inventory_row, "shield", "درع", "استخدم", 92)
	_add_resource(inventory_row, "flower", "زهور", "+", 92)

	_notice = Label.new()
	_notice.anchor_left = 0.5
	_notice.anchor_right = 0.5
	_notice.offset_left = -190.0
	_notice.offset_right = 190.0
	_notice.offset_top = 165.0
	_notice.offset_bottom = 210.0
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.add_theme_font_size_override("font_size", 22)
	_notice.add_theme_color_override("font_color", Color(1.0, 0.88, 0.3))
	_notice.visible = false
	_root.add_child(_notice)

func _add_resource(parent: HBoxContainer, resource: String, caption: String, action_text: String, width: float) -> void:
	var group := HBoxContainer.new()
	group.add_theme_constant_override("separation", 3)
	parent.add_child(group)
	var label := Label.new()
	label.name = resource
	label.text = caption + ": 0"
	label.custom_minimum_size.x = 58.0 if resource != "shield" else 54.0
	label.add_theme_font_size_override("font_size", 17)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	group.add_child(label)
	var button := Button.new()
	button.text = action_text
	button.custom_minimum_size = Vector2(52 if resource == "shield" else 32, 34)
	button.add_theme_font_size_override("font_size", 14)
	button.pressed.connect(_quick_action.bind(resource))
	group.add_child(button)

func _refresh() -> void:
	if not is_instance_valid(_wallet):
		return
	_wallet.text = "ذهب %d     زمرد %d" % [GameManager.gold, GameManager.emeralds]
	for resource in ["cherry", "shield", "flower"]:
		var label := _root.find_child(resource, true, false) as Label
		if label == null:
			continue
		match resource:
			"cherry":
				label.text = "كرز: %d" % GameManager.cherries
			"shield":
				label.text = "درع: %d" % GameManager.shields
			"flower":
				label.text = "زهور: %d" % GameManager.flowers

func _quick_action(resource: String) -> void:
	if GameManager.state != GameManager.State.PLAYING:
		return
	if resource == "shield":
		if GameManager.shields <= 0:
			_show_notice("لا يوجد درع في المخزون")
			return
		var player := get_tree().current_scene.get_node_or_null("Player") as PlayerController
		if player != null:
			GameManager.shields -= 1
			GameManager._save_progress()
			GameManager.wallet_changed.emit()
			player.activate_shield(10.0)
			_show_notice("حماية لمدة 10 ثوانٍ")
		return
	var success := GameManager.buy_resource(resource, 5)
	_show_notice("تم الشراء" if success else "ذهب غير كافٍ")

func _show_notice(message: String) -> void:
	_notice.text = message
	_notice.visible = true
	_notice_timer = 1.8

func _on_state_changed(_previous: int, next_state: int) -> void:
	_root.visible = next_state == GameManager.State.PLAYING
