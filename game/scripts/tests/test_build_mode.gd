extends TestSuite
## Bau-Modus W1a (#105): Verfügbarkeit (Editor-Start, offline), Sperre in
## einer Sitzung, Beenden bei Sitzungsbeginn, Pause an/aus, Rückkehr der
## Spielkamera, Esc, Werkzeug-Anmeldung und die Bewegung der Flugkamera.

const EPS := 0.001

var _online := false
var _editor := true


## Bau-Modus in der Wurzel mit ersetzten Prüfungen (_online, _editor).
func _make_mode() -> BuildMode:
	_online = false
	_editor = true
	var mode := BuildMode.new()
	mode.editor_check = func() -> bool: return _editor
	mode.online_check = func() -> bool: return _online
	tree.root.add_child(mode)
	return mode


## Kamera, die für die Spielerkamera steht, als aktive Kamera.
func _make_player_camera(pose: Transform3D) -> Camera3D:
	var camera := Camera3D.new()
	camera.name = "TestPlayerCamera"
	tree.root.add_child(camera)
	camera.global_transform = pose
	camera.make_current()
	return camera


func _cleanup(nodes: Array) -> void:
	for node: Node in nodes:
		if is_instance_valid(node):
			node.free()
	tree.paused = false


func _action(action: StringName) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func test_verfuegbarkeit() -> void:
	check(BuildMode.is_available(true, false), "Editor-Start und offline: verfügbar")
	check(not BuildMode.is_available(true, true), "Editor-Start in einer Sitzung: gesperrt")
	check(not BuildMode.is_available(false, false), "ohne Editor-Merkmal: gesperrt")
	check(not BuildMode.is_available(false, true), "ohne Editor und in Sitzung: gesperrt")
	check_equal(BuildMode.blocked_reason(true, false), "", "kein Grund, wenn verfügbar")
	check(BuildMode.blocked_reason(true, true).contains("Sitzung"), "Grund nennt die Sitzung")
	check(BuildMode.blocked_reason(false, false).contains("Editor"), "Grund nennt den Editor-Start")
	check(InputMap.has_action(BuildMode.TOGGLE_ACTION), "Eingabeaktion toggle_build_mode existiert")
	var f12 := false
	for event in InputMap.action_get_events(BuildMode.TOGGLE_ACTION):
		if event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_F12:
			f12 = true
	check(f12, "toggle_build_mode liegt auf F12")


func test_in_sitzung_gesperrt() -> void:
	var mode := _make_mode()
	var messages: Array[String] = []
	mode.message_shown.connect(func(message: String) -> void: messages.append(message))
	_online = true
	check(not mode.start(), "start() in einer Sitzung schlägt fehl")
	check(not mode.is_active(), "Bau-Modus bleibt aus")
	check(not tree.paused, "Welt läuft weiter")
	check(not mode.get_toolbar().visible, "Werkzeugleiste bleibt verborgen")
	check_equal(messages, [BuildMode.BLOCKED_MESSAGE] as Array[String], "Meldung „nur allein im Editor-Start“")
	check(mode.get_status_text().begins_with("Gesperrt"), "Entwickler-Panel zeigt „Gesperrt“")
	# F12 (Aktion) in der Sitzung: ebenfalls nur die Meldung.
	mode._unhandled_input(_action(BuildMode.TOGGLE_ACTION))
	check(not mode.is_active(), "F12 in der Sitzung schaltet nicht ein")
	check_equal(messages.size(), 2, "F12 zeigt die Meldung erneut")
	_cleanup([mode])


func test_ohne_editor_gesperrt() -> void:
	var mode := _make_mode()
	_editor = false
	check(not mode.start(), "ohne Editor-Merkmal gesperrt")
	check(not tree.paused, "Welt läuft weiter")
	check(mode.get_blocked_reason().contains("Editor"), "Grund: kein Editor-Start")
	_cleanup([mode])


func test_pause_an_aus() -> void:
	var mode := _make_mode()
	var changes: Array[bool] = []
	mode.active_changed.connect(func(active: bool) -> void: changes.append(active))
	check(mode.start(), "offline im Editor-Start verfügbar")
	check(mode.is_active(), "Bau-Modus läuft")
	check(tree.paused, "Welt pausiert")
	check(mode.get_toolbar().visible, "Werkzeugleiste sichtbar")
	check_equal(mode.process_mode, Node.PROCESS_MODE_ALWAYS, "BuildMode läuft bei Pause weiter")
	check(mode.get_camera().can_process(), "Flugkamera läuft bei Pause weiter")
	check(mode.get_toolbar().can_process(), "Werkzeugleiste läuft bei Pause weiter")
	check(mode.get_toolbar().is_in_group(&"blocks_game_input"), "Werkzeugleiste sperrt die Tastatur der Figur")
	mode._unhandled_input(_action(BuildMode.TOGGLE_ACTION))
	check(not mode.is_active(), "F12 schaltet wieder aus")
	check(not tree.paused, "Welt läuft wieder")
	check(not mode.get_toolbar().visible, "Werkzeugleiste verborgen")
	check_equal(changes, [true, false] as Array[bool], "active_changed ein, dann aus")
	# War die Welt schon pausiert, bleibt sie es nach dem Ende.
	tree.paused = true
	mode.start()
	mode.stop()
	check(tree.paused, "vorherige Pause bleibt erhalten")
	_cleanup([mode])


func test_esc_beendet() -> void:
	var mode := _make_mode()
	mode.start()
	mode._unhandled_input(_action(BuildMode.CANCEL_ACTION))
	check(not mode.is_active(), "Esc beendet den Bau-Modus")
	check(not tree.paused, "Welt läuft wieder")
	# Ohne Bau-Modus lässt BuildMode Esc in Ruhe (Spielmenü).
	mode._unhandled_input(_action(BuildMode.CANCEL_ACTION))
	check(not mode.is_active(), "Esc schaltet nicht ein")
	_cleanup([mode])


func test_rueckkehr_der_spielkamera() -> void:
	var pose := Transform3D(Basis.from_euler(Vector3(deg_to_rad(-20.0), deg_to_rad(35.0), 0.0)), Vector3(4, 6, -8))
	var player_camera := _make_player_camera(pose)
	var mode := _make_mode()
	mode.start()
	var camera := mode.get_camera()
	check(tree.root.get_camera_3d() == camera, "Flugkamera ist aktiv")
	check(camera.global_position.is_equal_approx(pose.origin), "Flugkamera startet an der Spielerkamera")
	check(camera.global_basis.is_equal_approx(pose.basis), "Flugkamera übernimmt den Blick der Spielerkamera")
	# Weg fliegen.
	camera.fly(2.0, Vector3(0, 1, -1), true, false)
	check(camera.global_position.distance_to(pose.origin) > 1.0, "Flugkamera hat sich bewegt")
	mode.stop()
	check(tree.root.get_camera_3d() == player_camera, "Spielerkamera wieder aktiv")
	check(player_camera.global_transform.is_equal_approx(pose), "Spielerkamera unverändert")
	check(not camera.flying, "Flugkamera angehalten")
	_cleanup([mode, player_camera])


func test_ende_bei_sitzungsbeginn() -> void:
	var mode := _make_mode()
	var messages: Array[String] = []
	mode.message_shown.connect(func(message: String) -> void: messages.append(message))
	mode.start()
	_online = true
	# Sitzung beginnt: Network meldet players_changed.
	Network.players_changed.emit()
	check(not mode.is_active(), "Bau-Modus endet bei Sitzungsbeginn")
	check(not tree.paused, "Welt läuft wieder")
	check_equal(messages, [BuildMode.ENDED_BY_SESSION_MESSAGE] as Array[String], "Meldung „Bau-Modus beendet“")
	# Sicherheitsnetz je Frame, auch ohne Signal.
	_online = false
	mode.start()
	_online = true
	mode._process(0.016)
	check(not mode.is_active(), "Prüfung je Frame beendet ebenfalls")
	check(not mode.start(), "danach gesperrt")
	_cleanup([mode])


func test_entfernen_hebt_pause_auf() -> void:
	var mode := _make_mode()
	mode.start()
	tree.root.remove_child(mode)
	check(not tree.paused, "Welt verlassen im Bau-Modus: Pause aufgehoben")
	mode.free()
	tree.paused = false


func test_werkzeug_anmelden() -> void:
	var mode := _make_mode()
	var toolbar := mode.get_toolbar()
	check(not toolbar.has_tools(), "ohne Werkzeuge leer")
	check((toolbar.get_node(^"%EmptyHint") as Label).visible, "Hinweis „Werkzeuge folgen“ sichtbar")
	var first := _TestTool.new()
	first.tool_id = &"erstes"
	first.title = "Erstes"
	var second := _TestTool.new()
	second.tool_id = &"zweites"
	second.title = "Zweites"
	mode.register_tool(first)
	mode.register_tool(second)
	check_equal(mode.get_tools().size(), 2, "zwei Werkzeuge angemeldet")
	check(mode.get_active_tool() == first, "erstes Werkzeug ist gewählt")
	check(toolbar.get_tool_button(&"erstes") != null and toolbar.get_tool_button(&"erstes").button_pressed,
			"Button des ersten Werkzeugs gedrückt")
	check_equal(toolbar.get_tool_button(&"zweites").theme_type_variation, &"ChoiceButton", "Werkzeug-Button ist ChoiceButton")
	check(not (toolbar.get_node(^"%EmptyHint") as Label).visible, "Hinweis verschwindet")
	mode.start()
	check_equal(first.calls, ["activate"] as Array[String], "Einschalten aktiviert das gewählte Werkzeug")
	mode.select_tool(&"zweites")
	check_equal(first.calls, ["activate", "deactivate"] as Array[String], "Wechsel deaktiviert das alte")
	check_equal(second.calls, ["activate"] as Array[String], "und aktiviert das neue")
	check(toolbar.get_tool_button(&"zweites").button_pressed and not toolbar.get_tool_button(&"erstes").button_pressed,
			"Werkzeugleiste zeigt das neue Werkzeug")
	# Das aktive Werkzeug bekommt Eingaben vor der Kamera.
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	var speed := mode.get_camera().speed
	second.consume = true
	mode._unhandled_input(wheel)
	check_equal(second.calls.back(), "input", "Werkzeug bekommt die Eingabe")
	check_near(mode.get_camera().speed, speed, EPS, "verbrauchte Eingabe erreicht die Kamera nicht")
	second.consume = false
	mode._unhandled_input(wheel)
	check(mode.get_camera().speed > speed, "nicht verbrauchte Eingabe erreicht die Kamera (Mausrad)")
	check(mode.info_text().contains("Werkzeug: Zweites · Testinfo"), "Infofeld nennt Werkzeug und Zeile: %s" % mode.info_text())
	var pressed := [0]
	toolbar.add_action_button("Befehl", func() -> void: pressed[0] += 1).pressed.emit()
	check_equal(pressed[0], 1, "Befehls-Button ruft den Callback")
	mode.stop()
	check_equal(second.calls.back(), "deactivate", "Ausschalten deaktiviert das Werkzeug")
	_cleanup([mode])


func test_flugkamera_bewegung() -> void:
	var camera := BuildCamera.new()
	tree.root.add_child(camera)
	var s := camera.settings
	check_near(camera.speed, s.base_speed, EPS, "Start mit Grundgeschwindigkeit")
	camera.set_pose(Vector3.ZERO, 0.0, 0.0)
	# W: Blickrichtung (-Z) mit Grundgeschwindigkeit.
	camera.fly(1.0, Vector3(0, 0, -1), false, false)
	check(camera.position.is_equal_approx(Vector3(0, 0, -s.base_speed)), "W fliegt nach vorn: %s" % camera.position)
	# D: rechts (+X), Q: runter, E: hoch (senkrecht).
	camera.set_pose(Vector3.ZERO, 0.0, 0.0)
	camera.fly(0.5, Vector3(1, 0, 0), false, false)
	check(camera.position.is_equal_approx(Vector3(s.base_speed * 0.5, 0, 0)), "D fliegt nach rechts")
	camera.set_pose(Vector3.ZERO, 0.0, deg_to_rad(-45.0))
	camera.fly(1.0, Vector3(0, 1, 0), false, false)
	check(camera.position.is_equal_approx(Vector3(0, s.base_speed, 0)), "E steigt senkrecht, auch bei geneigtem Blick")
	camera.set_pose(Vector3.ZERO, 0.0, 0.0)
	camera.fly(1.0, Vector3(0, -1, 0), false, false)
	check_near(camera.position.y, -s.base_speed, EPS, "Q sinkt")
	# Schnell und langsam.
	check_near(camera.velocity_for(Vector3(0, 0, -1), true, false).length(), s.base_speed * s.fast_factor, EPS,
			"Umschalt: schnell")
	check_near(camera.velocity_for(Vector3(0, 0, -1), false, true).length(), s.base_speed * s.slow_factor, EPS,
			"Strg: langsam")
	# Schräg nicht schneller als gerade.
	check_near(camera.velocity_for(Vector3(1, 1, -1), false, false).length(), s.base_speed, EPS,
			"schräg gleich schnell")
	# Gedreht: Blick nach links (yaw +90°) fliegt W nach -X.
	camera.set_pose(Vector3.ZERO, deg_to_rad(90.0), 0.0)
	var v := camera.velocity_for(Vector3(0, 0, -1), false, false)
	check(v.is_equal_approx(Vector3(-s.base_speed, 0, 0)), "W folgt dem Blick (yaw): %s" % v)
	# Geneigt: Blick nach unten fliegt W abwärts.
	camera.set_pose(Vector3.ZERO, 0.0, deg_to_rad(-30.0))
	v = camera.velocity_for(Vector3(0, 0, -1), false, false)
	check(v.y < -0.1 and v.z < -0.1, "W folgt dem Blick (geneigt): %s" % v)
	# Rechte Maustaste: Umsehen nur solange gehalten.
	camera.set_pose(Vector3.ZERO, 0.0, 0.0)
	camera.flying = true
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(100, 0)
	check(not camera.handle_input(motion), "ohne rechte Maustaste kein Umsehen")
	check_near(camera.yaw, 0.0, EPS, "Blick unverändert")
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.pressed = true
	check(camera.handle_input(right), "rechte Maustaste gedrückt")
	check(camera.is_looking(), "Umsehen aktiv")
	check(camera.handle_input(motion), "Mausbewegung dreht")
	check_near(camera.yaw, -deg_to_rad(s.mouse_sensitivity_deg * 100.0), EPS, "Maus nach rechts dreht nach rechts")
	motion.relative = Vector2(0, -100000)
	camera.handle_input(motion)
	check_near(camera.pitch, deg_to_rad(s.max_pitch_deg), EPS, "Blick nach oben begrenzt")
	right.pressed = false
	camera.handle_input(right)
	check(not camera.is_looking(), "Loslassen beendet das Umsehen")
	check_equal(Input.mouse_mode, Input.MOUSE_MODE_VISIBLE, "Zeiger wieder frei")
	# Mausrad: Grundgeschwindigkeit, begrenzt.
	camera.change_speed(1)
	check_near(camera.speed, s.base_speed * s.speed_step_factor, EPS, "Mausrad hoch: schneller")
	camera.change_speed(-100)
	check_near(camera.speed, s.min_speed, EPS, "untere Grenze")
	camera.change_speed(100)
	check_near(camera.speed, s.max_speed, EPS, "obere Grenze")
	# Angehalten: keine Eingaben.
	camera.stop()
	check(not camera.handle_input(right), "angehalten: keine Eingaben")
	camera.free()


## Werkzeug für die Tests: protokolliert Aufrufe.
class _TestTool:
	extends BuildTool

	var calls: Array[String] = []
	var consume := false

	func activate() -> void:
		calls.append("activate")

	func deactivate() -> void:
		calls.append("deactivate")

	func handle_input(_event: InputEvent) -> bool:
		calls.append("input")
		return consume

	func get_info_text() -> String:
		return "Testinfo"
