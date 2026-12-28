extends Node3D
## Stato generale: menu, partita, morte, misura delle prestazioni.

enum State { MENU, PLAY, DEAD, MEASURE, RESULTS }

const REPORT_PATH := "user://report.json"
const DEADZONE := 0.2
const PLANTS := 1600
## Righe di resa 3D: si parte dal massimo e si scende solo se il gioco rallenta.
const LINES := [1080, 900, 720, 540]
const SLOW_MS := 37.0
## Secondi di gioco fluido prima di riprovare una risoluzione piu' alta.
const CLIMB_SECONDS := 30.0
const HERD_SIZES := [1.0, 0.95, 1.05, 0.55, 0.9, 0.6]
const HERD_START := Vector3(-24, 0, -26)
const RESPAWN_SECONDS := 90.0
const SAVE_SECONDS := 20.0
const BITE_DAMAGE := 42.0
const BITE_REACH := 2.6
const EAT_PER_SECOND := 7.0
const DRINK_PER_SECOND := 13.0
const DOUBLE_TAP_MS := 350
const FELL_SPEED := 4.5

var state := State.MENU
var world: World
var player: Dinosaur
var vitals := Vitals.new()
var herd: Array[Prey] = []
var ui: Ui
var benchmark: Benchmark
## "", "eat" oppure "drink"
var activity := ""
var _camera: Camera3D
var _yaw := 0.0
var _pitch := -0.16
var _orbit := 0.0
var _hud_clock := 0.0
var _help_clock := 0.0
var _save_clock := 0.0
var _respawn_clock := RESPAWN_SECONDS
var _death_clock := 0.0
var _tap_time := -10000
var _sprint := false
var _plant_count := -1
var _level := 0
var _frames := PackedFloat32Array()
var _window := 0.0
var _slow_checks := 0
var _smooth_time := 0.0
var _climb_wait := CLIMB_SECONDS
var _climbing := false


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
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_go_back()
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST:
			_save()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_go_back()
	elif state == State.PLAY:
		if event.is_action_pressed("act"):
			_act(context())
		elif event.is_action_pressed("bite"):
			_act("bite")
		elif event.is_action_pressed("roar"):
			_act("roar")
		elif event.is_action_pressed("move_forward") and not event is InputEventJoypadMotion:
			# Con il telecomando si corre premendo due volte avanti.
			var now := Time.get_ticks_msec()
			_sprint = now - _tap_time < DOUBLE_TAP_MS
			_tap_time = now


func _process(delta: float) -> void:
	match state:
		State.PLAY:
			_play(delta)
		State.DEAD:
			player.fallen = move_toward(player.fallen, 1.0, delta * 0.8)
			_death_clock -= delta
			if _death_clock <= 0.0 and _death_clock + delta > 0.0:
				ui.show_death(_death_cause(), vitals.seconds)
		State.MEASURE:
			_orbit += delta * 0.35
			_camera.position = Vector3(sin(_orbit) * 13.0, 5.5, cos(_orbit) * 13.0)
			_camera.look_at(Vector3(0, 3.0, 0))
	_live_herd(delta)
	world.sky.position = _camera.position
	world.set_focus(player.position + Vector3(0, 3.0, 0))


# --- Passaggi di stato ------------------------------------------------------

func _on_chosen(action: String) -> void:
	match action:
		"continue": _continue_game()
		"play": _new_game()
		"new":
			ui.show_confirm()
		"measure": _enter_measure()
		"language":
			Text.toggle()
			ui.show_menu(SaveGame.exists(), "language")
		"quit": get_tree().quit()
		"back": _enter_menu()


func _go_back() -> void:
	match state:
		State.MENU:
			if ui.is_confirming():
				ui.show_menu(SaveGame.exists(), "new")
			else:
				get_tree().quit()
		_:
			_save()
			benchmark.stop()
			_enter_menu()


func _enter_menu() -> void:
	state = State.MENU
	Engine.max_fps = 30
	_apply_step({"lines": LINES[_level], "herd": 0, "plants": PLANTS})
	# Inquadratura fissa con l'animale nella parte destra, libera dal pannello.
	_camera.position = Vector3(-7.5, 2.4, -10.0)
	_camera.look_at(Vector3(3.4, 3.9, -2.0))
	ui.show_menu(SaveGame.exists())


func _new_game() -> void:
	vitals = Vitals.new()
	_apply_step({"lines": LINES[_level], "herd": HERD_SIZES.size(), "plants": PLANTS})
	_respawn_clock = RESPAWN_SECONDS
	_enter_play()
	_save()


func _continue_game() -> void:
	var data := SaveGame.read()
	if data.is_empty():
		_new_game()
		return
	_apply_step({"lines": LINES[_level], "herd": 0, "plants": PLANTS})
	vitals = Vitals.from_save(data["vitals"])
	var saved: Dictionary = data["player"]
	player.position = world.move(Vector3(float(saved["x"]), 0, float(saved["z"])), Vector3.ZERO, player.body(), player.forward())
	player.rotation.y = float(saved["turn"])
	player.set_ground(world)
	for item: Dictionary in data["herd"]:
		_add_prey(Prey.from_save(item))
	for item: Array in data.get("trees", []):
		world.fell(int(item[0]), Vector2(float(item[1]), float(item[2])), true)
	if world.has_fallen():
		world.refresh_shade()
	_respawn_clock = float(data.get("respawn", RESPAWN_SECONDS))
	_enter_play()


func _enter_play() -> void:
	state = State.PLAY
	Engine.max_fps = 30
	activity = ""
	_sprint = false
	_yaw = player.rotation.y
	_pitch = -0.16
	_hud_clock = 0.0
	_help_clock = 14.0
	_save_clock = SAVE_SECONDS
	# I primi secondi, con i caricamenti, non contano per la risoluzione.
	_slow_checks = 0
	_smooth_time = 0.0
	_restart_window(-5.0)
	_follow_camera(1.0)
	ui.show_hud()


func _enter_measure() -> void:
	state = State.MEASURE
	Engine.max_fps = 0
	_orbit = 0.0
	benchmark.start()


func _on_measured(report: Dictionary) -> void:
	state = State.RESULTS
	var file := FileAccess.open(REPORT_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "\t"))
	print("MESOZOIC_REPORT ", JSON.stringify(report))
	ui.show_results(report)


func _die() -> void:
	state = State.DEAD
	_death_clock = 3.5
	player.speed = 0.0
	player.reach_goal = 0.0
	SaveGame.erase()
	ui.clear()


func _death_cause() -> String:
	return "died_water" if vitals.water == 0.0 else "died_food"


func _save() -> void:
	if state != State.PLAY:
		return
	var animals := []
	for prey in herd:
		animals.append(prey.to_save())
	SaveGame.write({
		"player": {"x": player.position.x, "z": player.position.z, "turn": player.rotation.y},
		"vitals": vitals.to_save(), "herd": animals, "trees": world.fallen_trees(), "respawn": _respawn_clock})


## Prepara la scena: risoluzione, piante, T. rex al centro e branco.
func _apply_step(step: Dictionary) -> void:
	_set_lines(step["lines"])
	if step["plants"] != _plant_count or world.has_fallen():
		_plant_count = step["plants"]
		world.set_vegetation(_plant_count)
	player.position = Vector3.ZERO
	player.rotation.y = 0.0
	player.speed = 0.0
	player.fallen = 0.0
	player.reach_goal = 0.0
	player.set_ground(world)
	for prey in herd:
		prey.free()
	herd.clear()
	var start := Vector3(0, 0, -20) if state == State.MEASURE else HERD_START
	for i in int(step["herd"]):
		var prey := Prey.new(HERD_SIZES[i])
		prey.position = start + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * (3.5 + 2.2 * i)
		prey.rotation.y = i * 1.7
		_add_prey(prey)


func _add_prey(prey: Prey) -> void:
	add_child(prey)
	prey.position = world.move(prey.position, Vector3.ZERO, prey.body(), prey.forward())
	prey.set_ground(world)
	herd.append(prey)


func _set_lines(lines: int) -> void:
	get_viewport().scaling_3d_scale = clampf(lines / maxf(DisplayServer.window_get_size().y, 1.0), 0.25, 1.0)


## Ogni 2 secondi controlla la fluidita'. Scende dopo due controlli lenti di fila e,
## se il gioco resta fluido, riprova a salire; dopo due risalite fallite smette.
func _adapt_lines(delta: float) -> void:
	_window += delta
	if _window <= 0.0:
		return
	_frames.append(delta * 1000.0)
	if _window < 2.0:
		return
	var slow := _typical_ms() > SLOW_MS
	_smooth_time = 0.0 if slow else _smooth_time + _window
	_slow_checks = _slow_checks + 1 if slow else 0
	_restart_window(0.0)
	if _slow_checks >= 2 and _level < LINES.size() - 1:
		if _climbing:
			_climb_wait = CLIMB_SECONDS * 4.0 if _climb_wait == CLIMB_SECONDS else INF
		_change_level(1)
	elif _level > 0 and _smooth_time >= _climb_wait:
		_change_level(-1)
	elif _smooth_time >= CLIMB_SECONDS:
		_climbing = false


## Durata media dei fotogrammi senza il 10% piu' lento: gli scatti isolati non contano.
func _typical_ms() -> float:
	_frames.sort()
	var count := maxi(1, floori(_frames.size() * 0.9))
	var total := 0.0
	for i in count:
		total += _frames[i]
	return total / count


func _restart_window(start: float) -> void:
	_window = start
	_frames.clear()


func _change_level(step: int) -> void:
	_level += step
	_climbing = step < 0
	_slow_checks = 0
	_smooth_time = 0.0
	# Il cambio di risoluzione puo' dare uno scatto: non va contato.
	_restart_window(-0.5)
	_set_lines(LINES[_level])


# --- Partita ----------------------------------------------------------------

func _play(delta: float) -> void:
	_drive_player(delta)
	_follow_camera(delta)
	_adapt_lines(delta)
	_consume(delta)
	vitals.update(delta, player.speed > Rex.WALK_SPEED * 1.3)
	if vitals.is_dead():
		_die()
		return
	_save_clock -= delta
	if _save_clock <= 0.0:
		_save_clock = SAVE_SECONDS
		_save()
	_hud_clock -= delta
	if _hud_clock <= 0.0:
		_hud_clock = 0.25
		_help_clock -= 0.25
		ui.update_hud(vitals, "" if activity != "" else context(), scent(), roundi(Engine.get_frames_per_second()), LINES[_level], _help_clock > 0.0)


## Azione possibile in questo momento con A oppure OK.
func context() -> String:
	if _carcass() != null and vitals.food < 98.0:
		return "eat"
	if _target() != null:
		return "bite"
	if world.is_shore(player.mouth()) and vitals.water < 98.0:
		return "drink"
	return "roar"


## Il T. rex aveva un olfatto molto sviluppato: indica dove cercare cio' che manca di piu'.
func scent() -> Array:
	if minf(vitals.food, vitals.water) > 60.0:
		return []
	var goal := Vector3.INF
	var key := "smell_water"
	if vitals.water <= vitals.food:
		goal = world.lake_center()
	else:
		key = "smell_food"
		for prey in herd:
			if prey.is_dead() and prey.food <= 0.0:
				continue
			if goal == Vector3.INF or prey.position.distance_squared_to(player.position) < goal.distance_squared_to(player.position):
				goal = prey.position
	if goal == Vector3.INF:
		return []
	var offset := goal - player.position
	offset.y = 0.0
	var turn := wrapf(atan2(-offset.x, -offset.z) - _yaw, -PI, PI)
	var side := "ahead"
	if absf(turn) > PI * 0.75:
		side = "behind"
	elif absf(turn) > PI * 0.15:
		side = "left" if turn > 0.0 else "right"
	return [key, side, maxi(roundi(offset.length() - (World.LAKE_RADIUS if key == "smell_water" else 0.0)), 0)]


func _act(action: String) -> void:
	activity = ""
	match action:
		"eat", "drink":
			activity = action
		"roar":
			player.roar()
		"bite":
			if player.bite():
				vitals.energy = maxf(vitals.energy - 5.0, 0.0)
				var target := _target()
				if target != null:
					target.hurt(BITE_DAMAGE)


func _consume(delta: float) -> void:
	if activity == "eat":
		var carcass := _carcass()
		if carcass == null or vitals.food >= 100.0:
			activity = ""
		else:
			var amount := minf(EAT_PER_SECOND * delta, carcass.food)
			carcass.food -= amount
			vitals.food = minf(vitals.food + amount, 100.0)
	elif activity == "drink":
		vitals.water = minf(vitals.water + DRINK_PER_SECOND * delta, 100.0)
		if vitals.water >= 100.0:
			activity = ""
	player.reach_goal = 1.0 if activity != "" else 0.0


func _carcass() -> Prey:
	for prey in herd:
		if prey.is_dead() and prey.food > 0.0 and _bite_gap(prey) < BITE_REACH + 1.0:
			return prey
	return null


func _target() -> Prey:
	var best: Prey = null
	for prey in herd:
		if not prey.is_dead() and _bite_gap(prey) < BITE_REACH and (best == null or _bite_gap(prey) < _bite_gap(best)):
			best = prey
	return best


## Distanza tra la bocca e il corpo della preda, trattato come un segmento.
func _bite_gap(prey: Prey) -> float:
	var along := prey.forward() * 3.0 * prey.scale.x
	var mouth := player.mouth()
	mouth.y = prey.position.y
	var nearest := Geometry3D.get_closest_point_to_segment(mouth, prey.position - along, prey.position + along)
	return maxf(nearest.distance_to(mouth) - prey.radius(), 0.0)


func _live_herd(delta: float) -> void:
	if herd.is_empty() or state == State.RESULTS:
		return
	var center := Vector3.ZERO
	var alive := 0
	for prey in herd:
		if not prey.is_dead():
			center += prey.position
			alive += 1
	center /= maxi(alive, 1)
	var threat: Dinosaur = player if state == State.PLAY else null
	for prey in herd:
		var before := prey.mood
		prey.think(delta, threat, center, world)
		if prey.mood == Prey.Mood.FLEE and before != Prey.Mood.FLEE:
			for other in herd:
				if other.position.distance_to(prey.position) < 26.0:
					other.alarm()
	_separate()
	if state == State.PLAY:
		_renew_herd(delta, alive, center)


## Gli animali sono solidi. Le carcasse non si spostano; il T. rex, piu' pesante, cede meno.
func _separate() -> void:
	var bodies: Array[Dinosaur] = [player]
	bodies.append_array(herd)
	for i in bodies.size():
		for j in range(i + 1, bodies.size()):
			var a := bodies[i]
			var b := bodies[j]
			if a.position.distance_squared_to(b.position) > 100.0:
				continue
			var push := _overlap(a, b)
			if push == Vector3.ZERO:
				continue
			var a_fixed := a is Prey and (a as Prey).is_dead()
			var b_fixed := (b as Prey).is_dead()
			if a_fixed and b_fixed:
				continue
			var share := 1.0 if b_fixed else (0.0 if a_fixed else (0.3 if a == player else 0.5))
			a.position = world.move(a.position, -push * share, a.body(), a.forward())
			b.position = world.move(b.position, push * (1.0 - share), b.body(), b.forward())


## Spostamento orizzontale che separa b da a; zero se non si toccano.
static func _overlap(a: Dinosaur, b: Dinosaur) -> Vector3:
	var worst := Vector3.ZERO
	for ca: Vector2 in a.body(true):
		var pa := a.position + a.forward() * ca.x
		for cb: Vector2 in b.body(true):
			var offset := b.position + b.forward() * cb.x - pa
			offset.y = 0.0
			var depth := ca.y + cb.y - offset.length()
			if depth > worst.length():
				worst = (offset.normalized() if offset != Vector3.ZERO else Vector3.RIGHT) * depth
	return worst


## Toglie le carcasse finite e fa arrivare nuovi animali dal bordo della mappa.
func _renew_herd(delta: float, alive: int, center: Vector3) -> void:
	for prey: Prey in herd.duplicate():
		if prey.is_dead() and prey.food <= 0.0 and prey.position.distance_to(player.position) > 22.0:
			herd.erase(prey)
			prey.queue_free()
	if alive >= HERD_SIZES.size() or herd.size() > HERD_SIZES.size():
		return
	_respawn_clock -= delta
	if _respawn_clock > 0.0:
		return
	_respawn_clock = RESPAWN_SECONDS
	var away := center - player.position if alive > 0 else -player.position
	away.y = 0.0
	if away.length() < 1.0:
		away = Vector3.FORWARD
	var prey := Prey.new(randf_range(0.6, 1.05))
	prey.position = away.normalized() * (World.LIMIT - 4.0)
	_add_prey(prey)


# --- Movimento e telecamera -------------------------------------------------

func _drive_player(delta: float) -> void:
	var stick := Input.get_vector("move_left", "move_right", "move_forward", "move_back", DEADZONE)
	var look := Input.get_vector("look_left", "look_right", "look_up", "look_down", DEADZONE)
	_yaw -= look.x * 2.4 * delta
	_pitch = clampf(_pitch - look.y * 1.5 * delta, -0.7, 0.25)
	var target := 0.0
	if stick == Vector2.ZERO:
		_sprint = false
	else:
		activity = ""
		if not player.is_roaring():
			var running := (Input.is_action_pressed("run") or _sprint) and vitals.can_run()
			target = (Rex.RUN_SPEED if running else Rex.WALK_SPEED) * stick.length()
			var heading := atan2(-stick.x, -stick.y) + _yaw
			player.rotation.y = rotate_toward(player.rotation.y, heading, 1.7 * delta)
	player.speed = move_toward(player.speed, target, 5.0 * delta)
	if player.speed > 0.0:
		_knock_tree()
		player.position = world.move(player.position, player.forward() * player.speed * delta, player.body(), player.forward())
	player.set_ground(world)
	# La visuale torna dietro all'animale quando la levetta destra e' ferma.
	if look == Vector2.ZERO and player.speed > 0.5:
		_yaw = lerp_angle(_yaw, player.rotation.y, 0.7 * delta)


## In corsa travolge gli alberi piccoli, perdendo slancio ed energia.
func _knock_tree() -> void:
	if player.speed < FELL_SPEED:
		return
	var ahead := Vector2(player.forward().x, player.forward().z)
	for circle: Vector2 in player.body():
		var tree := world.weak_tree(Vector2(player.position.x, player.position.z) + ahead * circle.x, circle.y)
		if not tree.is_empty():
			world.fell(tree["id"], ahead)
			player.speed *= 0.55
			vitals.energy = maxf(vitals.energy - 8.0, 0.0)
			return


func _follow_camera(delta: float) -> void:
	var focus := player.position + Vector3(0, 3.9, 0)
	var goal := focus + Basis.from_euler(Vector3(_pitch, _yaw, 0)) * Vector3(0, 0, 12.5)
	goal.y = maxf(goal.y, world.surface(goal.x, goal.z) + 0.8)
	_camera.position = _camera.position.lerp(goal, 1.0 - exp(-8.0 * delta)) if delta < 1.0 else goal
	_camera.look_at(focus)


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
	_bind("act", [_pad(JOY_BUTTON_A), _key(KEY_ENTER), _key(KEY_SPACE)])
	_bind("bite", [_pad(JOY_BUTTON_X), _key(KEY_F)])
	_bind("roar", [_pad(JOY_BUTTON_Y), _key(KEY_R)])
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
