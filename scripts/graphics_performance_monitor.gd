extends Node

## Low-frequency diagnostics for real-device comparison; no per-frame text output.
const REPORT_INTERVAL := 10.0
var _elapsed := 0.0
var _frames := 0
var _minimum_fps := 1000
var _draw_calls_total := 0.0
var _objects_total := 0.0
var _primitives_total := 0.0
var _peak_static_memory := 0.0
var _peak_video_memory := 0.0

func _process(delta: float) -> void:
	_elapsed += delta
	_frames += 1
	var fps := Engine.get_frames_per_second()
	if fps > 0:
		_minimum_fps = mini(_minimum_fps, fps)
	_draw_calls_total += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	_objects_total += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
	_primitives_total += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	_peak_static_memory = maxf(_peak_static_memory, Performance.get_monitor(Performance.MEMORY_STATIC))
	_peak_video_memory = maxf(_peak_video_memory, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))
	if _elapsed < REPORT_INTERVAL:
		return
	var divisor := maxf(1.0, float(_frames))
	print("[FOREST_PERF] avg_fps=%.1f min_fps=%d avg_draw_calls=%.1f avg_objects=%.1f avg_primitives=%.0f peak_static_memory=%d peak_video_memory=%d" % [
		float(_frames) / _elapsed,
		_minimum_fps,
		_draw_calls_total / divisor,
		_objects_total / divisor,
		_primitives_total / divisor,
		int(_peak_static_memory),
		int(_peak_video_memory)
	])
	_elapsed = 0.0
	_frames = 0
	_minimum_fps = 1000
	_draw_calls_total = 0.0
	_objects_total = 0.0
	_primitives_total = 0.0
	_peak_static_memory = 0.0
	_peak_video_memory = 0.0
