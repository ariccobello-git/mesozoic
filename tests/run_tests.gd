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
	SaveGame.erase()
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
	_joy_button(JOY_BUTTON_A)
	await _frames(3)
	_check("lingua in italiano", load("res://scripts/text.gd").lang == "it")

	_test_vitals()
	_test_save()
	await _test_play(main)
	await _test_hunt(main)
	await _test_death(main)

	_test_lines(main)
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
	await _shot("7_misura")
	var limit := Time.get_ticks_msec() + 60000
	while main.state != main.State.RESULTS and Time.get_ticks_msec() < limit:
		await process_frame
	_check("misura completata", main.state == main.State.RESULTS)
	var report: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://report.json"))
	_check("rapporto con cinque scene", report is Dictionary and report["results"].size() == 5)
	await _frames(3)
	await _shot("8_risultati")
	_check("focus su Torna al menu", _focused() == "back")

	SaveGame.erase()
	print("%d superati, %d falliti" % [_passed, _failed])
	main.free()
	quit(1 if _failed > 0 else 0)


func _test_lines(main: Node) -> void:
	main._level = 0
	main._slow_checks = 0
	main._restart_window(0.0)
	_run_frames(main, 4.0, 0.033)
	_check("risoluzione stabile se fluido", main._level == 0)
	for i in 10:
		main._adapt_lines(0.4)
		_run_frames(main, 6.0, 0.033)
	_check("gli scatti isolati non abbassano la risoluzione", main._level == 0)
	_run_frames(main, 2.1, 0.05)
	_run_frames(main, 4.2, 0.033)
	_check("un solo rallentamento breve non basta", main._level == 0)
	_run_frames(main, 40.0, 0.05)
	_check("risoluzione minima rispettata", main._level == main.LINES.size() - 1)
	_run_frames(main, 34.0, 0.033)
	_check("se resta fluido riprova a salire", main._level == main.LINES.size() - 2)
	# Dispositivo che regge soltanto il minimo: due tentativi, poi piu' nulla.
	var climbs := 0
	for i in 30000:
		var level: int = main._level
		main._adapt_lines(0.033 if level == main.LINES.size() - 1 else 0.045)
		climbs += int(main._level < level)
	_check("smette di riprovare", climbs == 1 and main._level == main.LINES.size() - 1)
	main._climb_wait = main.CLIMB_SECONDS
	main._climbing = false
	main._level = 0


func _run_frames(main: Node, seconds: float, frame: float) -> void:
	for i in ceili(seconds / frame):
		main._adapt_lines(frame)


func _test_vitals() -> void:
	var v := Vitals.new()
	for i in 14 * 10:
		v.update(0.1, true)
	_check("la corsa esaurisce l'energia", v.energy == 0.0 and not v.can_run())
	for i in 40:
		v.update(0.1, false)
	_check("serve recuperare prima di correre", not v.can_run())
	for i in 60:
		v.update(0.1, false)
	_check("dopo il riposo si corre", v.can_run())
	v.water = 0.0
	for i in 1000:
		v.update(0.1, false)
	_check("senza acqua si muore", v.is_dead())


func _test_save() -> void:
	var path := "user://prova.json"
	SaveGame.erase(path)
	_check("nessun salvataggio", SaveGame.read(path).is_empty())
	for broken in ["", "{", "[]", "{\"version\": 99}", "{\"version\": 1}"]:
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(broken)
		file.close()
		if not SaveGame.read(path).is_empty():
			_check("salvataggio rovinato ignorato: " + broken, false)
	_check("scrittura sopra un file rovinato", SaveGame.write({"player": {}, "vitals": {}, "herd": []}, path))
	_check("rilettura", SaveGame.read(path).size() == 4)
	SaveGame.erase(path)


func _test_play(main: Node) -> void:
	main._on_chosen("play")
	await _frames(3)
	_check("partita avviata con il branco", main.state == main.State.PLAY and main.herd.size() == 6)
	_check("salvataggio creato", SaveGame.exists())
	_joy_axis(JOY_AXIS_LEFT_Y, -1.0)
	_joy_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _seconds(2.0)
	_check("levetta e grilletto fanno correre", main.player.speed > 4.0 and main.player.position.z < -4.0)
	await _shot("2_corsa")
	main.player.position = Vector3(0, 0, -84.9)
	await _seconds(0.5)
	_check("resta nella mappa", Vector2(main.player.position.x, main.player.position.z).length() <= 85.01)
	_joy_axis(JOY_AXIS_LEFT_Y, 0.1)
	_joy_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await _seconds(2.0)
	_check("zona morta: l'animale si ferma", main.player.speed == 0.0)

	# Tronchi e acqua profonda.
	var body := [Vector2(0, 1.1)]
	var tree: Dictionary = main.world._trees.values()[0]
	var hit: Vector3 = main.world.move(Vector3(tree["at"].x + 0.1, 0, tree["at"].y), Vector3.ZERO, body)
	_check("i tronchi bloccano", Vector2(hit.x, hit.z).distance_to(tree["at"]) >= 1.1)
	await _test_trees(main)
	var p: Vector3 = main.world.lake_center() + Vector3(-40, 0, 0)
	for i in 400:
		p = main.world.move(p, Vector3(0.2, 0, 0), body)
	_check("l'acqua profonda blocca", p.distance_to(main.world.lake_center()) > 5.0 and main.world.height(p.x, p.z) > main.world._water_level - 1.0)

	# Bere: il T. rex entra dalla riva finche' la bocca arriva all'acqua.
	var player: Node3D = main.player
	player.position = main.world.lake_center() + Vector3(-34, 0, 0)
	player.rotation.y = -PI / 2
	main._yaw = -PI / 2
	for i in 200:
		if main.world.is_shore(player.mouth()):
			break
		player.position = main.world.move(player.position, Vector3(0.2, 0, 0), body)
	player.set_ground(main.world)
	main.vitals.water = 30.0
	main._yaw = -PI / 2
	_check("fiuto verso il lago", main.scent().slice(0, 2) == ["smell_water", "ahead"])
	_check("azione: bevi", main.context() == "drink")
	_joy_button(JOY_BUTTON_A)
	await _seconds(2.5)
	_check("bere disseta", main.vitals.water > 55.0)
	main._yaw = -PI / 2 + 1.25
	await _seconds(1.0)
	await _shot("3_lago")

	# Uscita con salvataggio e ripresa.
	var before: Vector3 = player.position
	_joy_button(JOY_BUTTON_START)
	await _frames(3)
	_check("Menu salva e torna al menu", main.state == main.State.MENU and _focused() == "continue")
	_joy_button(JOY_BUTTON_DPAD_DOWN)
	await _frames(3)
	_joy_button(JOY_BUTTON_A)
	await _frames(3)
	_check("nuova partita chiede conferma", main.ui.is_confirming() and _focused() == "back")
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(3)
	_check("Indietro annulla la conferma", main.state == main.State.MENU and not main.ui.is_confirming() and SaveGame.exists())
	main._on_chosen("continue")
	await _frames(3)
	_check("Continua riprende dal punto salvato", main.player.position.distance_to(before) < 0.5 and main.herd.size() == 6)
	_check("gli alberi abbattuti restano a terra", main.world.fallen_trees().size() == 1)


## Un albero grande ferma il T. rex, uno piccolo cade se travolto in corsa.
func _test_trees(main: Node) -> void:
	for big: bool in [true, false]:
		var tree := {}
		for item: Dictionary in main.world._trees.values():
			var clear: bool = item["at"].length() < 70.0 and item["at"].distance_to(World.LAKE) > 45.0
			for other: Dictionary in main.world._trees.values():
				var gap: Vector2 = other["at"] - item["at"]
				if other["id"] != item["id"] and absf(gap.x) < 4.0 and gap.y > -4.0 and gap.y < 20.0:
					clear = false
			if clear and (item["size"] >= World.FELL_SIZE) == big:
				tree = item
				break
		main.player.position = Vector3(tree["at"].x, 0, tree["at"].y + 14.0)
		main.player.rotation.y = 0.0
		main._yaw = 0.0
		main.vitals.energy = 100.0
		main.vitals.winded = false
		_joy_axis(JOY_AXIS_LEFT_Y, -1.0)
		_joy_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
		await _seconds(2.4 if not big else 3.5)
		_joy_axis(JOY_AXIS_LEFT_Y, 0.0)
		_joy_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
		if big:
			_check("l'albero grande resiste e non si attraversa", not main.world.has_fallen()
				and Vector2(main.player.position.x, main.player.position.z).distance_to(tree["at"]) > 1.0)
		else:
			_check("l'albero piccolo viene abbattuto", main.world.fallen_trees().size() == 1 and main.world.fallen_trees()[0][0] == tree["id"])
			await _seconds(0.9)
			await _shot("2b_albero")
			await _seconds(2.0)


func _test_hunt(main: Node) -> void:
	var player: Node3D = main.player
	for prey: Prey in main.herd:
		prey.position = Vector3(-60, 0, 30)
	var near: Prey = main.herd[0]
	player.position = Vector3(5, 0, 12)
	player.rotation.y = 0.0
	main._yaw = 0.0
	near.position = Vector3(5, 0, -8)
	near.mood = Prey.Mood.GRAZE
	near._clock = 99.0
	await _seconds(0.5)
	_check("predatore fermo a 20 m: non notato", near.mood == Prey.Mood.GRAZE)
	player.roar()
	await _frames(3)
	_check("il ruggito mette in fuga", near.mood == Prey.Mood.FLEE)
	await _seconds(2.0)
	_check("la preda si allontana", near.position.distance_to(player.position) > 24.0)
	await _seconds(0.6)
	near.rotation.y = PI / 2
	near.position = player.position + Vector3(0.5, 0, 0.5)
	main._separate()
	_check("gli animali sono solidi", main._overlap(player, near).length() < 0.35)
	near.position = player.position + player.forward() * 5.6
	near.speed = 0.0
	main._yaw = 0.9
	_check("azione: mordi", main.context() == "bite")
	await _shot("4_caccia")
	near.position = player.position + Vector3(0, 0, -5.2)
	var full := near.health
	_joy_button(JOY_BUTTON_X)
	await _frames(2)
	_check("il morso ferisce", near.health < full - 40.0)
	near.hurt(500.0)
	near.position = player.position + Vector3(0, 0, -5.2)
	main.vitals.food = 20.0
	await _seconds(1.5)
	_check("azione: mangia", near.is_dead() and main.context() == "eat")
	_joy_button(JOY_BUTTON_A)
	await _seconds(3.0)
	_check("mangiare sazia e consuma la carcassa", main.vitals.food > 35.0 and near.food < 80.0)
	await _shot("5_pasto")
	near.food = 0.0
	near.position = Vector3(50, 0, 50)
	await _frames(3)
	_check("carcassa finita rimossa", main.herd.size() == 5)
	main._respawn_clock = 0.05
	await _seconds(0.3)
	_check("arriva un nuovo animale", main.herd.size() == 6)
	for i in 1800:
		for prey: Prey in main.herd:
			prey.think(0.1, null, Vector3.ZERO, main.world)
	var inside := true
	for prey: Prey in main.herd:
		inside = inside and Vector2(prey.position.x, prey.position.z).length() <= 85.01 and prey.position.is_finite()
	_check("tre minuti di vita del branco senza anomalie", inside)


func _test_death(main: Node) -> void:
	main.vitals.water = 0.0
	main.vitals.health = 0.1
	await _seconds(0.5)
	_check("morte e salvataggio cancellato", main.state == main.State.DEAD and not SaveGame.exists())
	await _seconds(4.0)
	_check("schermata finale", _focused() == "play")
	await _shot("6_morte")
	_joy_button(JOY_BUTTON_A)
	await _frames(3)
	_check("nuova vita", main.state == main.State.PLAY and main.vitals.health > 99.0 and main.player.fallen == 0.0)
	_joy_button(JOY_BUTTON_START)
	await _frames(3)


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
