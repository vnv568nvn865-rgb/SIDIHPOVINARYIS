extends Node

signal state_changed(previous_state: int, new_state: int)
signal level_started(level_number: int)
signal level_completed(level_number: int)
signal unlocked_level_changed(highest_unlocked_level: int)
signal time_updated(remaining_seconds: float)

enum State { PLAYING, PAUSED, DYING, COMPLETED }

const SAVE_PATH := "user://player_progress.cfg"
const SAVE_SECTION := "progress"
const SAVE_KEY := "highest_unlocked_level"
const MAX_LEVELS := 15
const LEVEL_TIME_LIMIT := 250.0

var state: State = State.PLAYING
var current_level: int = 1
var highest_unlocked_level: int = 1
var death_reason := "fall"
var remaining_time := LEVEL_TIME_LIMIT
var elapsed_time := 0.0
var last_completion_time := 0.0
var best_completion_time := 0.0
var _last_displayed_second := -1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_progress()

func _process(delta: float) -> void:
	if state != State.PLAYING:
		return
	remaining_time = maxf(0.0, remaining_time - delta)
	elapsed_time += delta
	var displayed_second := ceili(remaining_time)
	if displayed_second != _last_displayed_second:
		_last_displayed_second = displayed_second
		time_updated.emit(remaining_time)
	if remaining_time <= 0.0:
		time_updated.emit(0.0)
		mark_player_died("time_up")

func start_level(level_number: int = 0) -> void:
	if level_number > 0:
		current_level = clampi(level_number, 1, MAX_LEVELS)
	death_reason = "fall"
	remaining_time = LEVEL_TIME_LIMIT
	elapsed_time = 0.0
	last_completion_time = 0.0
	_last_displayed_second = -1
	best_completion_time = _load_best_time(current_level)
	time_updated.emit(remaining_time)
	_set_state(State.PLAYING)
	get_tree().paused = false
	level_started.emit(current_level)

func pause_game() -> bool:
	if state != State.PLAYING:
		return false
	_set_state(State.PAUSED)
	get_tree().paused = true
	return true

func resume_game() -> bool:
	if state != State.PAUSED:
		return false
	get_tree().paused = false
	_set_state(State.PLAYING)
	return true

func mark_player_died(reason: String = "fall") -> bool:
	if state != State.PLAYING:
		return false
	death_reason = reason
	_set_state(State.DYING)
	return true

func retry_level() -> bool:
	if state != State.DYING and state != State.PAUSED:
		return false
	get_tree().paused = false
	_set_state(State.PLAYING)
	return get_tree().reload_current_scene() == OK

func complete_level() -> bool:
	if state != State.PLAYING:
		return false
	last_completion_time = elapsed_time
	if best_completion_time <= 0.0 or last_completion_time < best_completion_time:
		best_completion_time = last_completion_time
		_save_best_time(current_level, best_completion_time)
	_set_state(State.COMPLETED)
	if current_level < MAX_LEVELS and highest_unlocked_level <= current_level:
		highest_unlocked_level = current_level + 1
		_save_progress()
		unlocked_level_changed.emit(highest_unlocked_level)
	level_completed.emit(current_level)
	return true

func advance_to_next_level() -> bool:
	if state != State.COMPLETED or current_level >= MAX_LEVELS:
		return false
	current_level += 1
	_set_state(State.PLAYING)
	get_tree().paused = false
	return get_tree().reload_current_scene() == OK

func format_time(seconds: float) -> String:
	var total_seconds := maxi(0, ceili(seconds))
	var minutes := int(total_seconds / 60)
	var remainder := total_seconds % 60
	return "%02d:%02d" % [minutes, remainder]

func _set_state(next_state: State) -> void:
	if state == next_state:
		return
	var previous_state := state
	state = next_state
	state_changed.emit(previous_state, state)

func _load_progress() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	highest_unlocked_level = clampi(int(config.get_value(SAVE_SECTION, SAVE_KEY, 1)), 1, MAX_LEVELS)

func _save_progress() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value(SAVE_SECTION, SAVE_KEY, highest_unlocked_level)
	var error := config.save(SAVE_PATH)
	if error != OK:
		push_warning("Could not save player progress. Error code: %s" % error)

func _load_best_time(level_number: int) -> float:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return 0.0
	return float(config.get_value(SAVE_SECTION, "best_time_level_%d" % level_number, 0.0))

func _save_best_time(level_number: int, seconds: float) -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value(SAVE_SECTION, "best_time_level_%d" % level_number, seconds)
	var error := config.save(SAVE_PATH)
	if error != OK:
		push_warning("Could not save level time record. Error code: %s" % error)
