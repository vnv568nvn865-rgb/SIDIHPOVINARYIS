extends Node3D

const StageContentDirector = preload("res://scripts/stage_content_director.gd")
const StageLayoutDirector = preload("res://scripts/stage_layout_director.gd")

@export var fall_death_height := -8.0
@onready var player: PlayerController = $Player
@onready var controls: TouchControls = $TouchControls
@onready var level_manager: LevelManager = $LevelManager
@onready var lifecycle_ui: LifecycleUI = $LifecycleUI
var _death_reported := false
var _forest_ready := false

func _ready() -> void:
	StageContentDirector.configure(self, GameManager.current_level)
	StageLayoutDirector.configure(self, GameManager.current_level)
	var forest := get_node_or_null("ForestStageVisuals")
	if forest == null or not forest.has_signal("preparation_finished"):
		lifecycle_ui.show_preparation_error("تعذر بدء تجهيز الغابة. لم يتم تشغيل اللعب حفاظاً على سلامة المرحلة.")
		GameManager.pause_game()
		return
	forest.preparation_finished.connect(_on_forest_preparation_finished)
	GameManager.pause_game()
	lifecycle_ui.show_preparation("نجهّز الغابة", "تحميل الأشجار والعشب والأرض والإضاءة قبل بدء اللعب...")
	_watch_forest_timeout()
	controls.movement_changed.connect(player.set_move_input)
	controls.jump_pressed.connect(player.request_jump)
	controls.crouch_toggled.connect(player.set_crouched)
	controls.cherry_pressed.connect(player.fire_cherry)
	lifecycle_ui.pause_requested.connect(_on_pause_requested)
	lifecycle_ui.resume_requested.connect(_on_resume_requested)
	lifecycle_ui.retry_requested.connect(_on_retry_requested)
	lifecycle_ui.next_level_requested.connect(_on_next_level_requested)
	if GameManager.checkpoint_active:
		player.global_position = GameManager.checkpoint_position + Vector3(0, 0.2, 0)

func _on_forest_preparation_finished(success: bool, details: String) -> void:
	if _forest_ready:
		return
	_forest_ready = true
	if success:
		lifecycle_ui.finish_preparation()
		GameManager.resume_game()
	else:
		lifecycle_ui.show_preparation_error("لم يكتمل تجهيز الغابة. " + details)

func _watch_forest_timeout() -> void:
	await get_tree().create_timer(120.0).timeout
	if not _forest_ready:
		_forest_ready = true
		lifecycle_ui.show_preparation_error("استغرق تجهيز الغابة وقتاً أطول من المتوقع. لم نبدأ اللعب لتجنب دخول عالم ناقص.")

func _physics_process(_delta: float) -> void:
	if _death_reported or GameManager.state != GameManager.State.PLAYING: return
	if player.global_position.y < fall_death_height:
		_death_reported = true
		player.set_move_input(Vector2.ZERO)
		player.force_defeat("fall")

func _on_pause_requested() -> void: GameManager.pause_game()
func _on_resume_requested() -> void: GameManager.resume_game()
func _on_retry_requested() -> void: level_manager.retry_current_level()
func _on_next_level_requested() -> void: level_manager.go_to_next_level()
