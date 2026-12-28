extends SceneTree
## Prova automatica: godot --headless --path . -s tests/run_tests.gd
## Con "-- --shots <cartella>" (e un display) salva anche le schermate.

var _failed := 0
var _passed := 0
var _shots := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 2 and args[0] == "--shots":
		_shots = args[1]
		# Senza GPU si disegnano solo i fotogrammi da salvare. Richiede --fixed-fps 60.
		RenderingServer.render_loop_enabled = false
	_run()


func _run() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	var bench: Script = load("res://scripts/benchmark.gd")

	# Statistiche: 99 fotogrammi da 10 ms e uno da 100 ms.
	var sample := PackedFloat32Array()
	sample.resize(99)
	sample.fill(10.0)
	sample.append(100.0)
	var stats: Dictionary = bench.summarize(sample)
	_check("FPS medi", absf(stats["avg"] - 91.743) < 0.01)
	_check("FPS 1% peggiore", absf(stats["low"] - 10.0) < 0.01)

	_check("avvio nel menu", main.state == main.State.MENU)
	_check("menu con focus su Gioca", _focused() == "play")
	await _shot("1_menu")
	_joy_button(JOY_BUTTON_DPAD_DOWN)
	await _frames(3)
	_check("D-pad sposta il focus", _focused() == "measure")
	_joy_button(JOY_BUTTON_DPAD_DOWN)
	await _frames(3)
	_joy_button(JOY_BUTTON_A)
	await _frames(3)
	_check("lingua in inglese", load("res://scripts/text.gd").lang == "en")
	await _shot("2_menu_en")
	_joy_button(JOY_BUTTON_A)
	await _frames(3)
	_check("lingua in italiano", load("res://scripts/text.gd").lang == "it")

	# Gioco: movimento con levetta, ruggito, limiti della mappa.
	main._on_chosen("play")
	await _frames(3)
	_check("stato di gioco", main.state == main.State.PLAY)
	_joy_axis(JOY_AXIS_LEFT_Y, -1.0)
	_joy_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _seconds(2.5)
	_check("levetta avanti muove verso -Z", main.player.position.z < -4.0)
	_check("grilletto fa correre", main.player.speed > 3.0)
	await _shot("3_play_run")
	main.player.position = Vector3(0, 0, -84.9)
	await _seconds(1.0)
	_check("resta nella mappa", Vector2(main.player.position.x, main.player.position.z).length() <= 85.01)
	_check("piedi sul terreno", absf(main.player.position.y - main.world.height(main.player.position.x, main.player.position.z)) < 0.01)
	_joy_axis(JOY_AXIS_LEFT_Y, 0.1)
	_joy_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await _seconds(2.0)
	_check("zona morta: l'animale si ferma", main.player.speed == 0.0)
	main.player.position = Vector3.ZERO
	main.player.rotation.y = 1.2
	main._yaw = 2.6
	await _seconds(1.0)
	_joy_button(JOY_BUTTON_A)
	await _seconds(0.8)
	_check("A fa ruggire", main.player.is_roaring())
	await _shot("4_roar")
	_joy_button(JOY_BUTTON_START)
	await _frames(3)
	_check("Menu torna al menu", main.state == main.State.MENU)

	# Risoluzione adattiva: scende se lento, non ritenta il livello bocciato, non esce dai limiti.
	main._level = 2
	main._ceiling = 6
	main._window = 0.0
	main._frames = 0
	for i in 20:
		main._adapt_lines(0.05)
	for i in 20:
		main._adapt_lines(0.05)
	_check("risoluzione scende se lento", main._level == 1)
	for i in 1200:
		main._adapt_lines(0.01)
	_check("livello lento non ritentato", main._level == 1)
	for i in 400:
		main._adapt_lines(0.05)
	_check("risoluzione minima rispettata", main._level == 0)
	main._level = 2
	main._ceiling = 6
	_check("lettura della RAM", bench.read_memory()[0] > 0)
	var include := FileAccess.get_file_as_string("res://shaders/light.gdshaderinc")
	var sun: Vector3 = main.world.TO_SUN
	_check("sole uguale in gioco e shader", include.contains("TO_SUN = vec3(%.3f, %.3f, %.3f)" % [sun.x, sun.y, sun.z]))

	# Misura interrotta e poi completa.
	main.benchmark.warmup = 0.3
	main.benchmark.duration = 1.2
	main._on_chosen("measure")
	await _frames(3)
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _seconds(0.6)
	_check("Indietro interrompe la misura", main.state == main.State.MENU and not main.benchmark.is_running())
	main._on_chosen("measure")
	await _seconds(0.5)
	await _shot("5_measure")
	var limit := Time.get_ticks_msec() + 60000
	while main.state != main.State.RESULTS and Time.get_ticks_msec() < limit:
		await process_frame
	_check("misura completata", main.state == main.State.RESULTS)
	var report: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://report.json"))
	_check("rapporto con cinque scene", report is Dictionary and report["results"].size() == 5)
	await _frames(3)
	await _shot("6_results")
	_check("focus su Torna al menu", _focused() == "back")

	print("%d superati, %d falliti" % [_passed, _failed])
	main.free()
	quit(1 if _failed > 0 else 0)


func _focused() -> String:
	var node := root.gui_get_focus_owner()
	return "" if node == null else String(node.name)


func _check(title: String, ok: bool) -> void:
	print("%s  %s" % ["ok    " if ok else "ERRORE", title])
	if ok:
		_passed += 1
	else:
		_failed += 1


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _seconds(time: float) -> void:
	await create_timer(time).timeout


func _joy_button(button: JoyButton) -> void:
	for pressed in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)


func _joy_axis(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)


func _shot(title: String) -> void:
	if _shots == "":
		return
	RenderingServer.render_loop_enabled = true
	await _frames(4)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_shots.path_join(title + ".png"))
	RenderingServer.render_loop_enabled = false
