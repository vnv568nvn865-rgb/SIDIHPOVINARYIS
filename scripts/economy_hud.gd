extends CanvasLayer
class_name EconomyHUD
var _root: Control
var _wallet: Label
var _inventory: Label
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
		if _notice_timer <= 0.0: _notice.visible = false
func _build() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var left := VBoxContainer.new()
	left.position = Vector2(16, 145)
	left.add_theme_constant_override("separation", 3)
	_root.add_child(left)
	_wallet = Label.new()
	_wallet.add_theme_font_size_override("font_size", 17)
	left.add_child(_wallet)
	_inventory = Label.new()
	_inventory.add_theme_font_size_override("font_size", 15)
	left.add_child(_inventory)
	var right := VBoxContainer.new()
	right.anchor_left = 1.0
	right.anchor_right = 1.0
	right.offset_left = -190
	right.offset_right = -12
	right.offset_top = 145
	right.add_theme_constant_override("separation", 4)
	_root.add_child(right)
	var title := Label.new()
	title.text = "الموارد"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(title)
	for resource in ["cherry", "shield", "flower"]:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_END
		right.add_child(row)
		var button := Button.new()
		button.text = "استخدم" if resource == "shield" else "+"
		button.custom_minimum_size = Vector2(58, 34)
		button.pressed.connect(_quick_action.bind(resource))
		row.add_child(button)
		var label := Label.new()
		label.name = resource
		label.custom_minimum_size.x = 112
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(label)
	_notice = Label.new()
	_notice.anchor_left = 0.5
	_notice.anchor_right = 0.5
	_notice.offset_left = -170
	_notice.offset_right = 170
	_notice.offset_top = 180
	_notice.offset_bottom = 225
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.add_theme_font_size_override("font_size", 22)
	_notice.add_theme_color_override("font_color", Color(1.0, 0.88, 0.3))
	_notice.visible = false
	_root.add_child(_notice)
func _refresh() -> void:
	if not is_instance_valid(_wallet): return
	_wallet.text = "ذهب %d   زمرد %d   تقدم الزمرد %d/25" % [GameManager.gold, GameManager.emeralds, GameManager.emerald_progress]
	_inventory.text = "زهور %d   دروع %d   كرز %d" % [GameManager.flowers, GameManager.shields, GameManager.cherries]
	for resource in ["cherry", "shield", "flower"]:
		var label := _root.find_child(resource, true, false) as Label
		if label == null: continue
		match resource:
			"cherry": label.text = "الكرز: %d (5 / 30 ذهب)" % GameManager.cherries
			"shield": label.text = "الدرع: %d" % GameManager.shields
			"flower": label.text = "الزهور: %d (50 ذهب)" % GameManager.flowers
func _quick_action(resource: String) -> void:
	if GameManager.state != GameManager.State.PLAYING: return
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
