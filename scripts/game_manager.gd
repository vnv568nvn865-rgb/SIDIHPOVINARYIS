extends Node

signal state_changed(previous_state: int, new_state: int)
signal level_started(level_number: int)
signal level_completed(level_number: int)
signal unlocked_level_changed(highest_unlocked_level: int)
signal time_updated(remaining_seconds: float)
signal wallet_changed

enum State { PLAYING, PAUSED, DYING, COMPLETED }

const SAVE_PATH := "user://player_progress.cfg"
const SAVE_SECTION := "progress"
const MAX_LEVELS := 15
const CAMPAIGN_LEVELS := 12
const SPECIAL_UNLOCK_COST := 30
const SPEEDRUN_UNLOCK_WINDOW := 48 * 60 * 60
const LEVEL_TIME_LIMIT := 250.0
const GOLD_PER_EMERALD := 25
const RUN_GOLD_LIMIT := 50
const CHERRY_PRICE := 30
const SHIELD_PRICE := 30
const FLOWER_PRICE := 50

var state: State = State.PLAYING
# Persistent reference keeps the prepared stage resource graph alive across retries.
var cached_stage: PackedScene
var current_level := 1
var highest_unlocked_level := 1
var special_levels_unlocked := false
var completed_levels: Array[int] = []
var campaign_started_unix := 0
var death_reason := "fall"
var remaining_time := LEVEL_TIME_LIMIT
var elapsed_time := 0.0
var last_completion_time := 0.0
var best_completion_time := 0.0
var gold := 0
var emeralds := 5
var flowers := 2
var shields := 2
var cherries := 5
var emerald_progress := 0
var run_gold_collected := 0
var checkpoint_active := false
var checkpoint_position := Vector3.ZERO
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

func is_level_unlocked(level_number: int) -> bool:
	if level_number < 1 or level_number > MAX_LEVELS:
		return false
	if level_number <= CAMPAIGN_LEVELS:
		return level_number <= highest_unlocked_level
	return special_levels_unlocked and level_number <= highest_unlocked_level

func start_level(level_number: int = 0) -> void:
	if level_number > 0:
		if is_level_unlocked(level_number):
			current_level = level_number
		else:
			push_warning("Attempted to start a locked level: %d" % level_number)
			current_level = clampi(highest_unlocked_level, 1, CAMPAIGN_LEVELS)
	if current_level == 1 and campaign_started_unix <= 0:
		campaign_started_unix = int(Time.get_unix_time_from_system())
		_save_progress()
	if not checkpoint_active:
		checkpoint_position = Vector3.ZERO
	death_reason = "fall"
	remaining_time = LEVEL_TIME_LIMIT
	elapsed_time = 0.0
	last_completion_time = 0.0
	run_gold_collected = 0
	_last_displayed_second = -1
	best_completion_time = _load_best_time(current_level)
	time_updated.emit(remaining_time)
	_set_state(State.PLAYING)
	get_tree().paused = false
	level_started.emit(current_level)

func pause_game() -> bool:
	if state != State.PLAYING: return false
	_set_state(State.PAUSED)
	get_tree().paused = true
	return true

func resume_game() -> bool:
	if state != State.PAUSED: return false
	get_tree().paused = false
	_set_state(State.PLAYING)
	return true

func mark_player_died(reason: String = "fall") -> bool:
	if state != State.PLAYING: return false
	death_reason = reason
	if cherries < 5:
		cherries = 5
	_save_progress()
	wallet_changed.emit()
	_set_state(State.DYING)
	return true

func retry_level() -> bool:
	if state != State.DYING and state != State.PAUSED: return false
	get_tree().paused = false
	_set_state(State.PLAYING)
	if cached_stage != null:
		return get_tree().change_scene_to_packed(cached_stage) == OK
	return get_tree().reload_current_scene() == OK

func complete_level() -> bool:
	if state != State.PLAYING: return false
	last_completion_time = elapsed_time
	if best_completion_time <= 0.0 or last_completion_time < best_completion_time:
		best_completion_time = last_completion_time
		_save_best_time(current_level, best_completion_time)
	if not completed_levels.has(current_level):
		completed_levels.append(current_level)
	checkpoint_active = false
	checkpoint_position = Vector3.ZERO
	var previous_unlocked := highest_unlocked_level
	if current_level < CAMPAIGN_LEVELS and highest_unlocked_level <= current_level:
		highest_unlocked_level = current_level + 1
	if current_level == CAMPAIGN_LEVELS and _completed_main_campaign():
		var now := int(Time.get_unix_time_from_system())
		if campaign_started_unix > 0 and now - campaign_started_unix <= SPEEDRUN_UNLOCK_WINDOW:
			special_levels_unlocked = true
			highest_unlocked_level = MAX_LEVELS
	if current_level > CAMPAIGN_LEVELS and special_levels_unlocked and current_level < MAX_LEVELS:
		highest_unlocked_level = maxi(highest_unlocked_level, current_level + 1)
	_save_progress()
	_set_state(State.COMPLETED)
	if highest_unlocked_level != previous_unlocked:
		unlocked_level_changed.emit(highest_unlocked_level)
	level_completed.emit(current_level)
	return true

func _completed_main_campaign() -> bool:
	for level_number in range(1, CAMPAIGN_LEVELS + 1):
		if not completed_levels.has(level_number):
			return false
	return true

func unlock_special_levels_with_emeralds() -> bool:
	if special_levels_unlocked or emeralds < SPECIAL_UNLOCK_COST:
		return false
	emeralds -= SPECIAL_UNLOCK_COST
	special_levels_unlocked = true
	highest_unlocked_level = MAX_LEVELS
	_save_progress()
	wallet_changed.emit()
	unlocked_level_changed.emit(highest_unlocked_level)
	return true

func advance_to_next_level() -> bool:
	if state != State.COMPLETED or current_level >= MAX_LEVELS: return false
	if not is_level_unlocked(current_level + 1): return false
	current_level += 1
	_set_state(State.PLAYING)
	get_tree().paused = false
	if cached_stage != null:
		return get_tree().change_scene_to_packed(cached_stage) == OK
	return get_tree().reload_current_scene() == OK

func collect_gold(amount: int) -> int:
	if amount <= 0 or run_gold_collected >= RUN_GOLD_LIMIT: return 0
	var accepted := mini(amount, RUN_GOLD_LIMIT - run_gold_collected)
	run_gold_collected += accepted
	gold += accepted
	emerald_progress += accepted
	while emerald_progress >= GOLD_PER_EMERALD:
		emerald_progress -= GOLD_PER_EMERALD
		emeralds += 1
	_save_progress()
	wallet_changed.emit()
	return accepted

func collect_emerald(amount: int = 1) -> void:
	if amount <= 0: return
	emeralds += amount
	_save_progress()
	wallet_changed.emit()

func collect_cherries(amount: int) -> void:
	if amount <= 0: return
	cherries += amount
	_save_progress()
	wallet_changed.emit()

func collect_shield() -> void:
	shields += 1
	_save_progress()
	wallet_changed.emit()

func activate_flower_checkpoint(position: Vector3) -> bool:
	if flowers <= 0: return false
	flowers -= 1
	checkpoint_active = true
	checkpoint_position = position
	_save_progress()
	wallet_changed.emit()
	return true

func buy_resource(resource: String, quantity: int = 1) -> bool:
	var cost := 0
	match resource:
		"cherry":
			quantity = maxi(5, quantity)
			cost = int(quantity / 5) * CHERRY_PRICE
		"shield":
			cost = quantity * SHIELD_PRICE
		"flower":
			cost = quantity * FLOWER_PRICE
		_: return false
	if quantity <= 0 or gold < cost: return false
	gold -= cost
	match resource:
		"cherry": cherries += quantity
		"shield": shields += quantity
		"flower": flowers += quantity
	_save_progress()
	wallet_changed.emit()
	return true

func buy_adventurer_bundle() -> bool:
	if emeralds < 15: return false
	emeralds -= 15
	shields += 3
	flowers += 3
	cherries += 25
	_save_progress()
	wallet_changed.emit()
	return true

func exchange_gold_for_emerald() -> bool:
	if gold < GOLD_PER_EMERALD: return false
	gold -= GOLD_PER_EMERALD
	emeralds += 1
	_save_progress()
	wallet_changed.emit()
	return true

func buy_time_extension(seconds: int) -> bool:
	var cost := 1 if seconds == 15 else (3 if seconds == 60 else -1)
	if state != State.DYING or death_reason != "time_up" or cost < 0 or emeralds < cost:
		return false
	emeralds -= cost
	remaining_time = float(seconds)
	_set_state(State.PLAYING)
	_save_progress()
	wallet_changed.emit()
	time_updated.emit(remaining_time)
	return true

func format_time(seconds: float) -> String:
	var total_seconds := maxi(0, ceili(seconds))
	return "%02d:%02d" % [int(total_seconds / 60), total_seconds % 60]

func _set_state(next_state: State) -> void:
	if state == next_state: return
	var previous_state := state
	state = next_state
	state_changed.emit(previous_state, state)

func _load_progress() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		_save_progress()
		return
	highest_unlocked_level = clampi(int(config.get_value(SAVE_SECTION, "highest_unlocked_level", 1)), 1, MAX_LEVELS)
	special_levels_unlocked = bool(config.get_value(SAVE_SECTION, "special_levels_unlocked", highest_unlocked_level > CAMPAIGN_LEVELS))
	if not special_levels_unlocked:
		highest_unlocked_level = mini(highest_unlocked_level, CAMPAIGN_LEVELS)
	completed_levels.clear()
	for value in config.get_value(SAVE_SECTION, "completed_levels", []):
		var completed_number := int(value)
		if completed_number >= 1 and completed_number <= MAX_LEVELS and not completed_levels.has(completed_number):
			completed_levels.append(completed_number)
	campaign_started_unix = maxi(0, int(config.get_value(SAVE_SECTION, "campaign_started_unix", 0)))
	gold = maxi(0, int(config.get_value(SAVE_SECTION, "gold", 0)))
	emeralds = maxi(0, int(config.get_value(SAVE_SECTION, "emeralds", 5)))
	flowers = maxi(0, int(config.get_value(SAVE_SECTION, "flowers", 2)))
	shields = maxi(0, int(config.get_value(SAVE_SECTION, "shields", 2)))
	cherries = maxi(0, int(config.get_value(SAVE_SECTION, "cherries", 5)))
	emerald_progress = clampi(int(config.get_value(SAVE_SECTION, "emerald_progress", 0)), 0, GOLD_PER_EMERALD - 1)

func _save_progress() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value(SAVE_SECTION, "highest_unlocked_level", highest_unlocked_level)
	config.set_value(SAVE_SECTION, "special_levels_unlocked", special_levels_unlocked)
	config.set_value(SAVE_SECTION, "completed_levels", completed_levels)
	config.set_value(SAVE_SECTION, "campaign_started_unix", campaign_started_unix)
	config.set_value(SAVE_SECTION, "gold", gold)
	config.set_value(SAVE_SECTION, "emeralds", emeralds)
	config.set_value(SAVE_SECTION, "flowers", flowers)
	config.set_value(SAVE_SECTION, "shields", shields)
	config.set_value(SAVE_SECTION, "cherries", cherries)
	config.set_value(SAVE_SECTION, "emerald_progress", emerald_progress)
	var error := config.save(SAVE_PATH)
	if error != OK: push_warning("Could not save player progress. Error code: %s" % error)

func _load_best_time(level_number: int) -> float:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK: return 0.0
	return float(config.get_value(SAVE_SECTION, "best_time_level_%d" % level_number, 0.0))

func _save_best_time(level_number: int, seconds: float) -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value(SAVE_SECTION, "best_time_level_%d" % level_number, seconds)
	var error := config.save(SAVE_PATH)
	if error != OK: push_warning("Could not save level time record. Error code: %s" % error)
