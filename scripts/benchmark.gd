class_name Benchmark
extends Node
## Esegue cinque scene fisse e registra i tempi reali di ogni fotogramma.

signal step_started(index: int, total: int, title_key: String)
signal finished(report: Dictionary)

## righe = altezza di resa 3D
const STEPS := [
	{"key": "t_base", "lines": 1080, "herd": 0, "plants": 300, "shadows": false},
	{"key": "t_forest", "lines": 1080, "herd": 11, "plants": 1600, "shadows": false},
	{"key": "t_shadow", "lines": 1080, "herd": 11, "plants": 1600, "shadows": true},
	{"key": "t_720", "lines": 720, "herd": 11, "plants": 1600, "shadows": true},
	{"key": "t_540", "lines": 540, "herd": 11, "plants": 1600, "shadows": false},
]

var warmup := 3.0
var duration := 10.0
var apply_step: Callable
var _index := -1
var _elapsed := 0.0
var _last_usec := 0
var _frames := PackedFloat32Array()
var _results: Array[Dictionary] = []


func start() -> void:
	_results.clear()
	_next()


func stop() -> void:
	_index = -1


func is_running() -> bool:
	return _index >= 0


func _next() -> void:
	_index += 1
	if _index >= STEPS.size():
		_index = -1
		finished.emit(_report())
		return
	apply_step.call(STEPS[_index])
	step_started.emit(_index + 1, STEPS.size(), STEPS[_index]["key"])
	_elapsed = 0.0
	_frames.clear()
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
	if _elapsed >= warmup + duration and not _frames.is_empty():
		var stats := summarize(_frames)
		stats["key"] = STEPS[_index]["key"]
		_results.append(stats)
		_next()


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
	var memory := OS.get_memory_info()
	var window := DisplayServer.window_get_size()
	var storage := DirAccess.open("user://").get_space_left()
	var pads := PackedStringArray()
	for id in Input.get_connected_joypads():
		pads.append(Input.get_joy_name(id))
	return {
		"version": ProjectSettings.get_setting("application/config/version"),
		"results": _results.duplicate(true),
		"model": OS.get_model_name(),
		"system": "%s %s" % [OS.get_distribution_name(), OS.get_version()],
		"arch": Engine.get_architecture_name(),
		"cpu": "%s x%d" % [OS.get_processor_name(), OS.get_processor_count()],
		"gpu": RenderingServer.get_video_adapter_name(),
		"gl": RenderingServer.get_video_adapter_api_version(),
		"ram_mb": [memory["physical"] / 1048576, memory["available"] / 1048576],
		"storage_mb": storage / 1048576,
		"window": "%dx%d @ %d Hz" % [window.x, window.y, maxi(0, roundi(DisplayServer.screen_get_refresh_rate()))],
		"pads": ", ".join(pads),
	}
