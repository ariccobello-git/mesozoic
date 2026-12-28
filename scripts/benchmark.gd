class_name Benchmark
extends Node
## Esegue cinque scene fisse e registra i tempi reali di ogni fotogramma.

signal step_started(index: int, total: int, title_key: String)
signal finished(report: Dictionary)

## righe = altezza di resa 3D
const STEPS := [
	{"key": "t_1080", "lines": 1080, "herd": 6, "plants": 1600},
	{"key": "t_720", "lines": 720, "herd": 6, "plants": 1600},
	{"key": "t_540", "lines": 540, "herd": 6, "plants": 1600},
	{"key": "t_alone", "lines": 1080, "herd": 0, "plants": 1600},
	{"key": "t_bare", "lines": 1080, "herd": 6, "plants": 0},
]

var warmup := 3.0
var duration := 10.0
var apply_step: Callable
var _index := -1
var _elapsed := 0.0
var _last_usec := 0
var _cpu := 0.0
var _frames := PackedFloat32Array()
var _results: Array[Dictionary] = []


func start() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_results.clear()
	_next()


func stop() -> void:
	_index = -1
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), false)


func is_running() -> bool:
	return _index >= 0


func _next() -> void:
	_index += 1
	if _index >= STEPS.size():
		stop()
		finished.emit(_report())
		return
	apply_step.call(STEPS[_index])
	step_started.emit(_index + 1, STEPS.size(), STEPS[_index]["key"])
	_elapsed = 0.0
	_frames.clear()
	_cpu = 0.0
	_last_usec = Time.get_ticks_usec()


func _process(_delta: float) -> void:
	if _index < 0:
		return
	var now := Time.get_ticks_usec()
	var ms := (now - _last_usec) / 1000.0
	_last_usec = now
	_elapsed += ms / 1000.0
	if _elapsed > warmup:
		_frames.append(ms)
		_cpu += _cpu_ms()
	if _elapsed >= warmup + duration and not _frames.is_empty():
		var stats := summarize(_frames)
		stats["cpu"] = _cpu / _frames.size()
		stats["key"] = STEPS[_index]["key"]
		_results.append(stats)
		_next()


## Millisecondi di processore per fotogramma: script piu' preparazione del disegno.
func _cpu_ms() -> float:
	return Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0 + RenderingServer.get_frame_setup_time_cpu() \
		+ RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid())


## FPS medi e FPS calcolati sull'1% dei fotogrammi piu' lenti.
static func summarize(frames: PackedFloat32Array) -> Dictionary:
	var sorted := frames.duplicate()
	sorted.sort()
	var total := 0.0
	for ms in sorted:
		total += ms
	var count := maxi(1, ceili(sorted.size() * 0.01))
	var slow := 0.0
	for i in count:
		slow += sorted[sorted.size() - 1 - i]
	return {"avg": 1000.0 * sorted.size() / total, "low": 1000.0 * count / slow}


func _report() -> Dictionary:
	var window := DisplayServer.window_get_size()
	var storage := DirAccess.open("user://").get_space_left()
	return {
		"version": ProjectSettings.get_setting("application/config/version"),
		"results": _results.duplicate(true),
		"model": OS.get_model_name(),
		"system": "%s %s" % [OS.get_distribution_name(), OS.get_version()],
		"arch": Engine.get_architecture_name(),
		"cores": OS.get_processor_count(),
		"gpu": RenderingServer.get_video_adapter_name(),
		"gl": RenderingServer.get_video_adapter_api_version(),
		"storage_mb": storage / 1048576,
		"window": "%dx%d @ %d Hz" % [window.x, window.y, maxi(0, roundi(DisplayServer.screen_get_refresh_rate()))],
		"pads": ", ".join(real_pads()),
	}


## Controller veri: la Stick espone anche dispositivi virtuali come "virtual-search".
static func real_pads() -> PackedStringArray:
	var out := PackedStringArray()
	for id in Input.get_connected_joypads():
		var title := Input.get_joy_name(id)
		if not title.to_lower().begins_with("virtual"):
			out.append(title)
	return out
