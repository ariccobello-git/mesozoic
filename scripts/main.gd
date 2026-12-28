extends Node3D
## Stato generale della prova: menu, gioco libero, misura delle prestazioni, risultati.

enum State { MENU, PLAY, MEASURE, RESULTS }

const REPORT_PATH := "user://report.json"
const DEADZONE := 0.2
const PLANTS := 1600
## Righe di resa 3D: il gioco sceglie da solo la piu' alta che resta fluida.
const LINES := [432, 480, 540, 600, 720, 900, 1080]
const SLOW_MS := 36.0
const FAST_MS := 24.0

var state := State.MENU
var world: World
var player: Dinosaur
var ui: Ui
var benchmark: Benchmark
var _camera: Camera3D
var _herd: Array[Dinosaur] = []
var _yaw := 0.0
var _pitch := -0.16
var _orbit := 0.0
var _last_input := ""
var _hud_clock := 0.0
var _plant_count := -1
var _level := 2
var _ceiling := LINES.size() - 1
var _frames := 0
var _window := 0.0


func _ready() -> void:
	_setup_input()
	world = World.new()
	add_child(world)
	player = Dinosaur.new()
	add_child(player)
	_camera = Camera3D.new()
	_camera.fov = 60.0
	_camera.far = 220.0
	add_child(_camera)
	benchmark = Benchmark.new()
	benchmark.apply_step = _apply_step
	benchmark.step_started.connect(func(i: int, n: int, key: String) -> void: ui.show_measuring(i, n, key))
	benchmark.finished.connect(_on_measured)
	add_child(benchmark)
	ui = Ui.new()
	ui.chosen.connect(_on_chosen)
	add_child(ui)
	_enter_menu()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_go_back()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_go_back()
	elif state == State.PLAY:
		if event.is_action_pressed("roar"):
			player.roar()
		if (event is InputEventJoypadButton or event is InputEventKey) and event.is_pressed():
			_last_input = event.as_text()


func _process(delta: float) -> void:
	match state:
		State.PLAY:
			_drive_player(delta)
			_follow_camera(delta)
			_adapt_lines(delta)
			_hud_clock -= delta
			if _hud_clock <= 0.0:
				_hud_clock = 0.25
				var pads := Benchmark.real_pads()
				ui.update_hud(roundi(Engine.get_frames_per_second()), LINES[_level], ", ".join(pads), _last_input)
		State.MEASURE:
			_orbit += delta * 0.35
			_orbit_camera(13.0, 5.5, Vector3.ZERO)
	for i in _herd.size():
		_wander(_herd[i], i, delta)
	world.sky.position = _camera.position


# --- Passaggi di stato ------------------------------------------------------

func _on_chosen(action: String) -> void:
	match action:
		"play": _enter_play()
		"measure": _enter_measure()
		"language":
			Text.toggle()
			ui.show_menu("language")
		"quit": get_tree().quit()
		"back": _enter_menu()


func _go_back() -> void:
	if state == State.MENU:
		get_tree().quit()
	else:
		benchmark.stop()
		_enter_menu()


func _enter_menu() -> void:
	state = State.MENU
	_apply_step({"lines": 720, "herd": 0, "plants": PLANTS})
	player.rotation.y = 0.0
	# Inquadratura fissa con l'animale nella parte destra, libera dal pannello.
	_camera.position = Vector3(-7.5, 2.4, -10.0)
	_camera.look_at(Vector3(3.4, 3.9, -2.0))
	ui.show_menu()


func _enter_play() -> void:
	state = State.PLAY
	_apply_step({"lines": LINES[_level], "herd": 5, "plants": PLANTS})
	_yaw = 0.0
	_pitch = -0.16
	_last_input = ""
	_hud_clock = 0.0
	_follow_camera(1.0)
	ui.show_hud()


func _enter_measure() -> void:
	state = State.MEASURE
	_orbit = 0.0
	benchmark.start()


func _on_measured(report: Dictionary) -> void:
	state = State.RESULTS
	var file := FileAccess.open(REPORT_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "\t"))
	print("MESOZOIC_REPORT ", JSON.stringify(report))
	ui.show_results(report)


func _apply_step(step: Dictionary) -> void:
	_set_lines(step["lines"])
	if step["plants"] != _plant_count:
		_plant_count = step["plants"]
		world.set_vegetation(_plant_count)
	player.position = Vector3.ZERO
	player.speed = 0.0
	player.set_ground(world)
	for animal in _herd:
		animal.free()
	_herd.clear()
	for i in int(step["herd"]):
		var animal := Dinosaur.new()
		add_child(animal)
		var angle := TAU * i / float(step["herd"])
		animal.position = Vector3(cos(angle), 0, sin(angle)) * (16.0 + 7.0 * (i % 3))
		animal.rotation.y = -angle
		animal.scale = Vector3.ONE * (0.55 + 0.15 * (i % 4))
		_herd.append(animal)


func _set_lines(lines: int) -> void:
	get_viewport().scaling_3d_scale = clampf(lines / maxf(DisplayServer.window_get_size().y, 1.0), 0.25, 1.0)


## Ogni 2 secondi alza o abbassa la risoluzione 3D. Un livello risultato lento non viene ritentato.
func _adapt_lines(delta: float) -> void:
	_frames += 1
	_window += delta
	if _window < 2.0:
		return
	var ms := 1000.0 * _window / _frames
	_window = 0.0
	_frames = 0
	if ms > SLOW_MS and _level > 0:
		_ceiling = _level - 1
		_level -= 1
	elif ms < FAST_MS and _level < _ceiling:
		_level += 1
	else:
		return
	_set_lines(LINES[_level])


# --- Movimento e telecamera -------------------------------------------------

func _drive_player(delta: float) -> void:
	var stick := Input.get_vector("move_left", "move_right", "move_forward", "move_back", DEADZONE)
	var look := Input.get_vector("look_left", "look_right", "look_up", "look_down", DEADZONE)
	_yaw -= look.x * 2.4 * delta
	_pitch = clampf(_pitch - look.y * 1.5 * delta, -0.7, 0.25)
	var target := 0.0
	if stick.length() > 0.0 and not player.is_roaring():
		var top := Dinosaur.RUN_SPEED if Input.is_action_pressed("run") else Dinosaur.WALK_SPEED
		target = top * stick.length()
		var heading := atan2(-stick.x, -stick.y) + _yaw
		player.rotation.y = rotate_toward(player.rotation.y, heading, 1.7 * delta)
	player.speed = move_toward(player.speed, target, 5.0 * delta)
	_advance(player, delta)
	# La visuale torna dietro all'animale quando la levetta destra e' ferma.
	if look == Vector2.ZERO and player.speed > 0.5:
		_yaw = lerp_angle(_yaw, player.rotation.y, 0.7 * delta)


func _wander(animal: Dinosaur, index: int, delta: float) -> void:
	animal.speed = Dinosaur.WALK_SPEED * animal.scale.x
	animal.rotation.y += sin(Time.get_ticks_msec() * 0.0004 + index * 2.1) * 0.3 * delta
	if Vector2(animal.position.x, animal.position.z).length() > 45.0:
		var home := atan2(animal.position.x, animal.position.z)
		animal.rotation.y = rotate_toward(animal.rotation.y, home, 0.9 * delta)
	_advance(animal, delta)


func _advance(animal: Dinosaur, delta: float) -> void:
	var step := -animal.basis.z.normalized() * animal.speed * delta
	var flat := (Vector2(animal.position.x, animal.position.z) + Vector2(step.x, step.z)).limit_length(World.LIMIT)
	animal.position = Vector3(flat.x, 0.0, flat.y)
	animal.set_ground(world)


func _follow_camera(delta: float) -> void:
	var focus := player.position + Vector3(0, 3.9, 0)
	var goal := focus + Basis.from_euler(Vector3(_pitch, _yaw, 0)) * Vector3(0, 0, 12.5)
	goal.y = maxf(goal.y, world.height(goal.x, goal.z) + 0.8)
	_camera.position = _camera.position.lerp(goal, 1.0 - exp(-8.0 * delta)) if delta < 1.0 else goal
	_camera.look_at(focus)


func _orbit_camera(radius: float, rise: float, center: Vector3) -> void:
	_camera.position = center + Vector3(sin(_orbit) * radius, rise, cos(_orbit) * radius)
	_camera.look_at(center + Vector3(0, 3.0, 0))


# --- Comandi ----------------------------------------------------------------

func _setup_input() -> void:
	_bind("move_left", [_axis(JOY_AXIS_LEFT_X, -1), _pad(JOY_BUTTON_DPAD_LEFT), _key(KEY_LEFT), _key(KEY_A)])
	_bind("move_right", [_axis(JOY_AXIS_LEFT_X, 1), _pad(JOY_BUTTON_DPAD_RIGHT), _key(KEY_RIGHT), _key(KEY_D)])
	_bind("move_forward", [_axis(JOY_AXIS_LEFT_Y, -1), _pad(JOY_BUTTON_DPAD_UP), _key(KEY_UP), _key(KEY_W)])
	_bind("move_back", [_axis(JOY_AXIS_LEFT_Y, 1), _pad(JOY_BUTTON_DPAD_DOWN), _key(KEY_DOWN), _key(KEY_S)])
	_bind("look_left", [_axis(JOY_AXIS_RIGHT_X, -1)])
	_bind("look_right", [_axis(JOY_AXIS_RIGHT_X, 1)])
	_bind("look_up", [_axis(JOY_AXIS_RIGHT_Y, -1)])
	_bind("look_down", [_axis(JOY_AXIS_RIGHT_Y, 1)])
	_bind("run", [_axis(JOY_AXIS_TRIGGER_RIGHT, 1), _pad(JOY_BUTTON_RIGHT_SHOULDER), _key(KEY_SHIFT)])
	_bind("roar", [_pad(JOY_BUTTON_A), _key(KEY_ENTER), _key(KEY_SPACE)])
	_bind("pause", [_pad(JOY_BUTTON_START), _key(KEY_ESCAPE)])
	_bind("ui_accept", [_pad(JOY_BUTTON_A)])


func _bind(action: String, events: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, DEADZONE)
	for event: InputEvent in events:
		event.device = -1
		if not InputMap.action_has_event(action, event):
			InputMap.action_add_event(action, event)


func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	return event


func _pad(button: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	return event


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	return event
