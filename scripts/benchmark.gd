class_name Benchmark
extends Node
## Esegue cinque scene fisse e registra i tempi reali di ogni fotogramma.

signal step_started(index: int, total: int, title_key: String)
signal finished(report: Dictionary)

## righe = altezza di resa 3D
const STEPS := [
	{"key": "t_540", "lines": 540, "herd": 5, "plants": 1600},
	{"key": "t_720", "lines": 720, "herd": 5, "plants": 1600},
	{"key": "t_1080", "lines": 1080, "herd": 5, "plants": 1600},
	{"key": "t_alone", "lines": 720, "herd": 0, "plants": 1600},
	{"key": "t_bare", "lines": 720, "herd": 5, "plants": 0},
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
		"ram_mb": read_memory(),
		"storage_mb": storage / 1048576,
		"window": "%dx%d @ %d Hz" % [window.x, window.y, maxi(0, roundi(DisplayServer.screen_get_refresh_rate()))],
		"pads": ", ".join(real_pads()),
	}


## RAM totale e disponibile in MB. Su Android OS.get_memory_info() non restituisce valori.
static func read_memory() -> Array[int]:
	var out: Array[int] = [0, 0]
	var file := FileAccess.open("/proc/meminfo", FileAccess.READ)
	if file == null:
		return out
	for i in 5:
		var parts := file.get_line().split(" ", false)
		if parts.size() >= 2:
			if parts[0] == "MemTotal:":
				out[0] = parts[1].to_int() / 1024
			elif parts[0] == "MemAvailable:":
				out[1] = parts[1].to_int() / 1024
	return out


## Controller veri: la Stick espone anche dispositivi virtuali come "virtual-search".
static func real_pads() -> PackedStringArray:
	var out := PackedStringArray()
	for id in Input.get_connected_joypads():
		var title := Input.get_joy_name(id)
		if not title.to_lower().begins_with("virtual"):
			out.append(title)
	return out
