extends TestSuite
## Weltenbauer W1b (#131): welche Knoten auswählbar sind (owner-Regel,
## Sammelknoten inkl. Npcs, keine Laufzeitknoten), Anklicken per Strahl,
## Markierungen unsichtbarer Punkte, Verschieben mit Geländehöhe und Klemmen
## an der Gebietsgrenze, 15°-Drehung, Rückgängig/Wiederholen über BuildMode
## (auch Tasten und Buttons), BuildChanges in lokalen Gebietskoordinaten und
## die Esc-Reihenfolge (Ziehen abbrechen → Auswahl aufheben → beenden).

const EPS := 0.001
const ZONE_PATH := "res://scenes/world/zones/test_zone.tscn"
## Lage des Testgebiets in der Welt (wie Wolfswiese bei 90/0/35).
const ZONE_OFFSET := Vector3(90, 0, 35)
## Grenze: 40 × 30 m um die Gebietsmitte.
const ZONE_SIZE := Vector2(40, 30)

var _zone: WorldZone = null
var _terrain: WorldTerrain = null


func _action(action: StringName, pressed := true) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	return event


## Testgebiet wie eine Gebiets-Szene: Wurzel WorldZone, Grenze, Sammelknoten.
func _make_zone() -> WorldZone:
	var zone := WorldZone.new()
	zone.name = "Testgebiet"
	zone.scene_file_path = ZONE_PATH
	zone.position = ZONE_OFFSET
	var bounds := Area3D.new()
	bounds.name = "Bounds"
	_own(zone, zone, bounds)
	var shape := CollisionShape3D.new()
	shape.name = "Shape"
	var box := BoxShape3D.new()
	box.size = Vector3(ZONE_SIZE.x, 20, ZONE_SIZE.y)
	shape.shape = box
	_own(zone, bounds, shape)
	for collection in ["Buildings", "Placeholders", "Gather", "Points", "Npcs", "Hills", "Enemies"]:
		var node := Node3D.new()
		node.name = collection
		_own(zone, zone, node)
	return zone


func _own(zone: Node, parent: Node, child: Node) -> void:
	parent.add_child(child)
	child.owner = zone


## Objekt mit sichtbarem Würfel (2 m, Unterkante auf dem Ursprung). Der
## Würfel gehört wie bei einer Unterszene nicht der Gebiets-Szene.
func _add_box(collection: String, node_name: String, at: Vector3, node: Node3D = null) -> Node3D:
	if node == null:
		node = Node3D.new()
	node.name = node_name
	node.position = at
	_own(_zone, _zone.get_node(collection), node)
	var mesh := MeshInstance3D.new()
	mesh.name = "Mesh"
	var cube := BoxMesh.new()
	cube.size = Vector3(2, 2, 2)
	mesh.mesh = cube
	mesh.position = Vector3(0, 1, 0)
	node.add_child(mesh)
	return node


func _add_point(collection: String, node_name: String, at: Vector3) -> Marker3D:
	var marker := Marker3D.new()
	marker.name = node_name
	marker.position = at
	_own(_zone, _zone.get_node(collection), marker)
	return marker


func _setup_world(with_terrain := false) -> void:
	_zone = _make_zone()
	tree.root.add_child(_zone)
	if with_terrain:
		_terrain = _FakeTerrain.new()
		tree.root.add_child(_terrain)


func _make_mode() -> BuildMode:
	var mode := BuildMode.new()
	mode.editor_check = func() -> bool: return true
	mode.online_check = func() -> bool: return false
	tree.root.add_child(mode)
	return mode


func _cleanup(nodes: Array) -> void:
	for node: Node in nodes:
		if is_instance_valid(node):
			node.free()
	if is_instance_valid(_zone):
		_zone.free()
	if is_instance_valid(_terrain):
		_terrain.free()
	_zone = null
	_terrain = null
	tree.paused = false


func _value(node: Node3D) -> Dictionary:
	return BuildSelection.get_value(node)


func test_auswaehlbar_nur_knoten_der_gebietsszene() -> void:
	_setup_world()
	var house := _add_box("Buildings", "Haus", Vector3(5, 0, 0))
	var post := _add_box("Placeholders", "Spawn", Vector3(-5, 0, 2))
	var herb := _add_box("Gather", "Kraut", Vector3(0, 0, 8))
	var teleport := _add_point("Points", "Teleport", Vector3(0, 0, -8))
	var npc := _add_point("Npcs", "Schmied", Vector3(3, 0, -3))
	var hill := _add_point("Hills", "Hill", Vector3(10, 0, 10))
	var enemy := _add_box("Enemies", "Wolf", Vector3(-10, 0, 10))
	check(BuildSelection.is_selectable(house), "Buildings: auswählbar")
	check(BuildSelection.is_selectable(post), "Placeholders: auswählbar")
	check(BuildSelection.is_selectable(herb), "Gather: auswählbar")
	check(BuildSelection.is_selectable(teleport), "Points: auswählbar")
	check(BuildSelection.is_selectable(npc), "Npcs (NPC-Punkte): auswählbar")
	check(not BuildSelection.is_selectable(hill), "Hills: nicht auswählbar")
	# Seit #107: Spawnbereiche unter Enemies sind auswählbar.
	check(BuildSelection.is_selectable(enemy), "Enemies (Spawnbereiche, #107): auswählbar")
	check(not BuildSelection.is_selectable(_zone.get_node(^"Bounds")), "Bounds: nicht auswählbar")
	check(not BuildSelection.is_selectable(_zone.get_node(^"Buildings")), "Sammelknoten selbst: nicht auswählbar")
	check(not BuildSelection.is_selectable(house.get_node(^"Mesh")), "Teil einer Unterszene: nicht auswählbar")
	# Zur Laufzeit erzeugt (kein owner), z. B. Lehrer-Pfähle oder Spawn-Anzeigen.
	var runtime := Node3D.new()
	runtime.name = "Laufzeit"
	_zone.get_node(^"Placeholders").add_child(runtime)
	check(not BuildSelection.is_selectable(runtime), "Laufzeitknoten ohne owner: nicht auswählbar")
	# Reihe (ClassTrainers) als Ganzes ja, ihre Pfähle nicht.
	var row := _add_box("Placeholders", "ClassTrainers", Vector3(0, 0, 0))
	var teacher := Node3D.new()
	teacher.name = "Lehrer_mage"
	row.add_child(teacher)
	check(BuildSelection.is_selectable(row), "Reihe ClassTrainers: auswählbar")
	check(not BuildSelection.is_selectable(teacher), "Lehrer-Pfahl der Reihe: nicht auswählbar")
	# Auch mit owner = Gebiet: nur direkte Kinder der Sammelknoten.
	var nested := Node3D.new()
	nested.name = "Tief"
	_own(_zone, row, nested)
	check(not BuildSelection.is_selectable(nested), "tiefer liegender Knoten: nicht auswählbar")
	# Spielfiguren, Gegner, NPCs (Units) hängen außerhalb der Gebiete.
	var unit := Node3D.new()
	tree.root.add_child(unit)
	check(not BuildSelection.is_selectable(unit), "Knoten außerhalb eines Gebiets: nicht auswählbar")
	unit.free()
	var all := BuildSelection.collect(tree)
	check_equal(all.size(), 7, "collect findet die sieben auswählbaren Knoten")
	check(not all.has(runtime) and not all.has(hill) and all.has(enemy), "collect ohne Laufzeit- und Hügelknoten")
	check_equal(BuildSelection.zone_path_of(post), ZONE_PATH, "Schlüssel: Gebiets-Szene")
	check_equal(BuildSelection.node_path_of(post), "Placeholders/Spawn", "Schlüssel: Pfad relativ zur Gebietswurzel")
	# Im Entwickler-Panel ausgeblendete Platzhalter sind nicht anklickbar.
	post.visible = false
	check(BuildSelection.is_selectable(post) and not BuildSelection.is_pickable(post), "ausgeblendet: nicht anklickbar")
	_cleanup([])


func test_echte_gebietsszenen() -> void:
	var dorf: Node3D = (load("res://scenes/world/zones/dorf.tscn") as PackedScene).instantiate()
	var wiese: Node3D = (load("res://scenes/world/zones/wolfswiese.tscn") as PackedScene).instantiate()
	tree.root.add_child(dorf)
	tree.root.add_child(wiese)
	check(BuildSelection.is_selectable(dorf.get_node(^"Npcs/Schmied")), "Dorf: NPC-Punkt Schmied auswählbar")
	check(BuildSelection.is_selectable(dorf.get_node(^"Points/StartPoint")), "Dorf: Startpunkt auswählbar")
	check(BuildSelection.is_selectable(dorf.get_node(^"Buildings/Tower")), "Dorf: Turm auswählbar")
	var row := dorf.get_node(^"Placeholders/ClassTrainers")
	check(BuildSelection.is_selectable(row), "Dorf: Reihe ClassTrainers auswählbar")
	for child in row.get_children():
		check(not BuildSelection.is_selectable(child), "Dorf: %s der Reihe nicht auswählbar" % child.name)
	check(BuildSelection.is_selectable(wiese.get_node(^"Buildings/BigTree")), "Wiese: großer Baum auswählbar")
	check(not BuildSelection.is_selectable(wiese.get_node(^"Buildings/BigTree/Crown")), "Wiese: Krone (Unterszene) nicht")
	check(not BuildSelection.is_selectable(wiese.get_node(^"Hills/Hill")), "Wiese: Hügel nicht")
	check(BuildSelection.is_selectable(wiese.get_node(^"Gather/Wiesenkraut1")), "Wiese: Kraut auswählbar")
	check_equal(BuildSelection.zone_path_of(wiese.get_node(^"Gather/Wiesenkraut1")),
			"res://scenes/world/zones/wolfswiese.tscn", "Wiese: Schlüssel ist die Szenendatei")
	# Seit #140 stehen in der Wiese Spawner statt Pfosten (auswählbar, ohne Mesh).
	check(BuildSelection.is_selectable(wiese.get_node(^"Enemies/JungeWoelfe2")), "Wiese: Spawner auswählbar")
	# Spawn-Pfosten: Vorlage mit dem Stand vor #140.
	var vorlage: Node3D = (load("res://scripts/tests/vorlagen/wolfswiese.tscn") as PackedScene).instantiate()
	tree.root.add_child(vorlage)
	check(BuildSelection.has_visual(vorlage.get_node(^"Placeholders/Spawn2")), "Spawn-Pfahl hat ein sichtbares Mesh")
	var box := BuildSelection.local_visual_aabb(vorlage.get_node(^"Placeholders/Spawn2"))
	check(box.size.x < 1.0, "Hüllbox ohne Spawn-Fläche (Radius 12 m): %s" % box)
	check(not BuildSelection.has_visual(dorf.get_node(^"Npcs/Schmied")), "NPC-Punkt hat kein Mesh (bekommt eine Markierung)")
	dorf.free()
	wiese.free()
	vorlage.free()


func test_anklicken_und_markierungen() -> void:
	_setup_world()
	var house := _add_box("Buildings", "Haus", Vector3(0, 0, 0))
	var teleport := _add_point("Points", "Teleport", Vector3(8, 0, 0))
	var mode := _make_mode()
	mode.start()
	var overlay := mode.get_overlay()
	check_equal(overlay.get_marker_count(), 1, "eine Markierung für den unsichtbaren Punkt")
	check(overlay.get_marker_for(teleport) != null, "Markierung gehört zum Teleport")
	check(overlay.get_marker_for(house) == null, "sichtbares Objekt ohne Markierung")
	check(teleport.get_child_count() == 0, "Markierung hängt nicht am Szenenknoten")
	var camera := mode.get_camera()
	camera.set_pose(ZONE_OFFSET + Vector3(0, 6, 14), 0.0, deg_to_rad(-20.0))
	var at_house := camera.unproject_position(house.global_position + Vector3(0, 1, 0))
	check(mode.pick_at(at_house) == house, "Klick auf das Haus trifft das Haus")
	var at_teleport := camera.unproject_position(BuildSelection.marker_position(teleport) + Vector3(0, 0.3, 0))
	check(mode.pick_at(at_teleport) == teleport, "Klick auf die Markierung trifft den Teleport")
	var tool := BuildSelectTool.new()
	mode.register_tool(tool)
	tool.press(at_house)
	tool.release(at_house)
	check(mode.get_selected() == house, "Klick wählt aus")
	check(overlay.is_highlight_visible(), "Umriss sichtbar")
	check(mode.info_text().contains("Auswahl: Haus"), "Infofeld nennt die Auswahl: %s" % mode.info_text())
	check(mode.info_text().contains(BuildSelection.RESTART_HINT), "Gebäude: Hinweis auf Neustart")
	check(not history_has_steps(mode), "Klick ohne Ziehen legt keinen Schritt an")
	tool.press(Vector2(2, 2))
	tool.release(Vector2(2, 2))
	check(mode.get_selected() == null, "Klick ins Leere hebt die Auswahl auf")
	check(not overlay.is_highlight_visible(), "Umriss verschwindet")
	mode.stop()
	check_equal(overlay.get_marker_count(), 0, "Ausschalten entfernt die Markierungen")
	_cleanup([mode])


func history_has_steps(mode: BuildMode) -> bool:
	return mode.history.can_undo()


func test_verschieben_mit_gelaendehoehe_und_grenze() -> void:
	_setup_world(true)
	var snap := GroundSnap.new()
	var tree_node := _add_box("Buildings", "Baum", Vector3(0, 0, 0), snap)
	var point := _add_point("Points", "Teleport", Vector3(2, 0.5, 2))
	var mode := _make_mode()
	mode.start()
	mode.get_camera().set_pose(ZONE_OFFSET + Vector3(0, 10, 20), 0.0, deg_to_rad(-30.0))
	mode.select_node(tree_node)
	# Kamera blickt nach −Z: „Pfeil hoch“ = −Z, „rechts“ = +X.
	check_equal(mode.camera_forward_axis(), Vector2(0, -1), "Blickrichtung auf −Z gerastet")
	check(mode.nudge_selected(Vector2(0, 1)), "Pfeil hoch verschiebt")
	check(_value(tree_node)["z"] < -0.49 and _value(tree_node)["z"] > -0.51, "0,5 m weg von der Kamera: %s" % _value(tree_node))
	check(mode.nudge_selected(Vector2(1, 0)), "Pfeil rechts verschiebt")
	check_near(_value(tree_node)["x"], 0.5, EPS, "0,5 m nach rechts (+X)")
	var world := tree_node.global_position
	check_near(world.y, _FakeTerrain.height_at(world.x, world.z), EPS, "Höhe folgt dem Gelände (GroundSnap)")
	# Gedrehte Kamera (Blick nach +X): „Pfeil hoch“ = +X.
	mode.get_camera().set_pose(ZONE_OFFSET + Vector3(-20, 10, 0), deg_to_rad(-80.0), deg_to_rad(-30.0))
	check_equal(mode.camera_forward_axis(), Vector2(1, 0), "Blick fast nach +X: auf +X gerastet")
	mode.nudge_selected(Vector2(0, 1))
	check_near(_value(tree_node)["x"], 1.0, EPS, "Pfeil hoch folgt dem Blick")
	# Werte in lokalen Gebietskoordinaten, nicht in Weltkoordinaten.
	check_near(tree_node.global_position.x, ZONE_OFFSET.x + 1.0, EPS, "Welt-X = Gebiet + lokal")
	var changes := mode.changes.get_changes(ZONE_PATH)
	check_equal(changes.size(), 1, "eine ungespeicherte Änderung")
	check_equal(changes[0]["node_path"], "Buildings/Baum", "Knotenpfad im Gebiet")
	check(BuildChanges.values_equal(changes[0]["base"], BuildChanges.make_value(0, 0, 0)), "Basiswert lokal (0/0)")
	check_near(changes[0]["value"]["x"], 1.0, EPS, "Ist-Wert lokal (x = 1), nicht Welt (91)")
	check_near(changes[0]["value"]["z"], -0.5, EPS, "Ist-Wert lokal (z = −0,5)")
	check(not changes[0]["value"].has("y"), "keine Höhe im Wert")
	check(mode.info_text().contains("Ungespeichert: Testgebiet (1 Objekt)"), "Infofeld: ungespeichert: %s" % mode.info_text())
	# Klemmen an der Grenze: weit hinaus ziehen bleibt am Rand stehen.
	var far := BuildSelection.value_at_world(tree_node, Vector2(ZONE_OFFSET.x + 500, ZONE_OFFSET.z - 500))
	check_near(far["x"], ZONE_SIZE.x / 2.0, EPS, "X am Rand der Grenze geklemmt")
	check_near(far["z"], -ZONE_SIZE.y / 2.0, EPS, "Z am Rand der Grenze geklemmt")
	mode.preview_value(tree_node, far)
	# Pfeil über den Rand hinaus wird ignoriert, entlang des Rands geht es weiter.
	mode.get_camera().set_pose(ZONE_OFFSET + Vector3(0, 10, 20), 0.0, deg_to_rad(-30.0))
	var steps := mode.history.undo_count()
	check(not mode.nudge_selected(Vector2(1, 0)), "Schritt über den Rand (+X) ignoriert")
	check(not mode.nudge_selected(Vector2(0, 1)), "Schritt über den Rand (−Z) ignoriert")
	check_near(_value(tree_node)["x"], ZONE_SIZE.x / 2.0, EPS, "bleibt am Rand")
	check_equal(mode.history.undo_count(), steps, "ignorierter Schritt ohne Verlaufseintrag")
	check(mode.nudge_selected(Vector2(-1, 0)), "zurück ins Gebiet geht")
	# Punkte ohne Geländeanpassung behalten ihre Höhe.
	mode.select_node(point)
	mode.nudge_selected(Vector2(-1, 0))
	check_near(point.position.y, 0.5, EPS, "Punkt behält seine Dateihöhe")
	_cleanup([mode])


func test_drehen_15_grad() -> void:
	_setup_world()
	var house := _add_box("Buildings", "Haus", Vector3(4, 0, 4))
	# Vorhandene Drehung (wie im Dorf 71°) und Skalierung bleiben erhalten.
	house.transform.basis = Basis(Vector3.UP, deg_to_rad(71.0)).scaled(Vector3(2, 2, 2))
	var mode := _make_mode()
	mode.start()
	mode.select_node(house)
	check(mode.rotate_selected(1), "R dreht")
	check_near(rad_to_deg(_value(house)["yaw"]), 56.0, EPS, "R: 15° nach rechts (relativ, kein Einrasten)")
	mode.rotate_selected(-1)
	mode.rotate_selected(-1)
	check_near(rad_to_deg(_value(house)["yaw"]), 86.0, EPS, "Umschalt+R zweimal: 15° nach links")
	check(house.transform.basis.get_scale().is_equal_approx(Vector3(2, 2, 2)), "Skalierung bleibt")
	check_near(house.position.x, 4.0, EPS, "Drehen verschiebt nicht")
	# Über ±180° hinaus.
	house.transform.basis = Basis(Vector3.UP, deg_to_rad(175.0))
	mode.rotate_selected(-1)
	check_near(rad_to_deg(_value(house)["yaw"]), -170.0, EPS, "über 180° hinaus gewickelt")
	# Tasten R / Umschalt+R über das Werkzeug.
	var tool := BuildSelectTool.new()
	mode.register_tool(tool)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_R
	key.pressed = true
	var before := float(_value(house)["yaw"])
	mode._unhandled_input(key)
	check_near(angle_difference(before, _value(house)["yaw"]), -deg_to_rad(15.0), EPS, "Taste R: −15°")
	key.shift_pressed = true
	mode._unhandled_input(key)
	check_near(angle_difference(before, _value(house)["yaw"]), 0.0, EPS, "Umschalt+R: +15° zurück")
	_cleanup([mode])


func test_rueckgaengig_wiederholen() -> void:
	_setup_world()
	var house := _add_box("Buildings", "Haus", Vector3(0, 0, 0))
	var post := _add_box("Placeholders", "Spawn", Vector3(6, 0, 0))
	var mode := _make_mode()
	mode.start()
	mode.get_camera().set_pose(ZONE_OFFSET + Vector3(0, 10, 20), 0.0, deg_to_rad(-30.0))
	check(mode.get_undo_button().disabled and mode.get_redo_button().disabled, "Buttons ausgegraut, solange nichts zu tun ist")
	check(mode.get_undo_button().text.begins_with("Rückgängig"), "Button „Rückgängig“")
	mode.select_node(house)
	mode.nudge_selected(Vector2(1, 0))
	mode.nudge_selected(Vector2(1, 0))
	mode.rotate_selected(1)
	check_equal(mode.history.undo_count(), 1, "Tastenfolge auf dasselbe Objekt ist ein Schritt")
	check(not mode.get_undo_button().disabled, "Rückgängig wird aktiv")
	mode.history.break_merge()
	mode.select_node(post)
	mode.nudge_selected(Vector2(0, 1))
	check_equal(mode.history.undo_count(), 2, "anderes Objekt: zweiter Schritt")
	check(mode.changes.is_zone_dirty(ZONE_PATH), "Gebiet ungespeichert")
	# Strg+Z (Aktion): zurück, wählt das betroffene Objekt aus.
	mode.select_node(house)
	mode._unhandled_input(_action(BuildMode.UNDO_ACTION))
	check(BuildChanges.values_equal(_value(post), BuildChanges.make_value(6, 0, 0)), "Spawn zurück")
	check(mode.get_selected() == post, "Rückgängig wählt das betroffene Objekt aus")
	check(not mode.get_redo_button().disabled, "Wiederholen wird aktiv")
	mode.get_undo_button().pressed.emit()
	check(BuildChanges.values_equal(_value(house), BuildChanges.make_value(0, 0, 0)), "Button: Haus ganz zurück (Folge in einem Schritt)")
	check(not mode.changes.has_dirty(), "zurück zum Ausgangszustand: nichts mehr ungespeichert")
	check(mode.get_undo_button().disabled, "Rückgängig wieder ausgegraut")
	# Strg+Y (Aktion) und Button: wieder vor.
	mode._unhandled_input(_action(BuildMode.REDO_ACTION))
	check_near(_value(house)["x"], 1.0, EPS, "Wiederholen: Haus wieder verschoben")
	check_near(rad_to_deg(_value(house)["yaw"]), -15.0, EPS, "Wiederholen: Haus wieder gedreht")
	mode.get_redo_button().pressed.emit()
	check_near(_value(post)["z"], -0.5, EPS, "Button Wiederholen: Spawn wieder verschoben")
	check(mode.changes.is_zone_dirty(ZONE_PATH), "wieder ungespeichert")
	# Verlauf bleibt nach F12-Aus erhalten, Strg+Z wirkt nur im Bau-Modus.
	mode.stop()
	check(not mode.undo(), "Rückgängig außerhalb des Bau-Modus wirkt nicht")
	check_near(_value(post)["z"], -0.5, EPS, "Spawn bleibt verschoben")
	mode.start()
	check(mode.undo(), "nach erneutem Einschalten ist der Verlauf noch da")
	check_near(_value(post)["z"], 0.0, EPS, "Spawn zurück")
	_cleanup([mode])


func test_tastenkuerzel_bewegen_die_kamera_nicht() -> void:
	_setup_world()
	var house := _add_box("Buildings", "Haus", Vector3(0, 0, 0))
	var mode := _make_mode()
	mode.register_tool(BuildSelectTool.new())
	mode.start()
	mode.select_node(house)
	mode.nudge_selected(Vector2(1, 0))
	var camera := mode.get_camera()
	var pose := camera.global_transform
	# Strg+Z nach Tastenbeschriftung: Rückgängig, Kamera bleibt.
	var undo := InputEventKey.new()
	undo.key_label = KEY_Z
	undo.ctrl_pressed = true
	undo.pressed = true
	check(undo.is_action_pressed(BuildMode.UNDO_ACTION, false, true), "Strg+Z ist build_undo")
	mode._unhandled_input(undo)
	check_near(_value(house)["x"], 0.0, EPS, "Strg+Z macht rückgängig")
	var redo := InputEventKey.new()
	redo.key_label = KEY_Y
	redo.ctrl_pressed = true
	redo.pressed = true
	mode._unhandled_input(redo)
	check_near(_value(house)["x"], 0.5, EPS, "Strg+Y wiederholt")
	var redo2 := InputEventKey.new()
	redo2.key_label = KEY_Z
	redo2.ctrl_pressed = true
	redo2.shift_pressed = true
	redo2.pressed = true
	mode.undo()
	mode._unhandled_input(redo2)
	check_near(_value(house)["x"], 0.5, EPS, "Strg+Umschalt+Z wiederholt (nicht Rückgängig)")
	camera._process(0.5)
	check(camera.global_transform.is_equal_approx(pose), "Kürzel bewegen die Kamera nicht")
	# Kürzel auf einer Flugtaste (z. B. Strg+S in W1c): Flugaktion gesperrt bis zum Loslassen.
	Input.action_press(BuildCamera.ACTION_BACK)
	var ctrl_s := InputEventKey.new()
	ctrl_s.physical_keycode = KEY_S
	ctrl_s.ctrl_pressed = true
	ctrl_s.pressed = true
	camera.block_actions_for(ctrl_s)
	check(camera.is_action_blocked(BuildCamera.ACTION_BACK), "Strg+S sperrt „zurück“")
	check_near(camera.read_direction().z, 0.0, EPS, "gesperrte Flugtaste bewegt nicht")
	Input.action_release(BuildCamera.ACTION_BACK)
	camera._process(0.0)
	check(not camera.is_action_blocked(BuildCamera.ACTION_BACK), "Loslassen hebt die Sperre auf")
	Input.action_press(BuildCamera.ACTION_BACK)
	check_near(camera.read_direction().z, 1.0, EPS, "danach fliegt S wieder")
	Input.action_release(BuildCamera.ACTION_BACK)
	camera.block_actions_for(undo)
	check(not camera.is_action_blocked(BuildCamera.ACTION_DOWN) and not camera.is_action_blocked(BuildCamera.ACTION_FORWARD),
			"Strg+Z sperrt keine Flugtaste")
	_cleanup([mode])


func test_ziehen_und_esc_reihenfolge() -> void:
	_setup_world()
	var house := _add_box("Buildings", "Haus", Vector3(0, 0, 0))
	var mode := _make_mode()
	var tool := BuildSelectTool.new()
	mode.register_tool(tool)
	mode.start()
	var camera := mode.get_camera()
	camera.set_pose(ZONE_OFFSET + Vector3(0, 12, 12), 0.0, deg_to_rad(-45.0))
	var at_house := camera.unproject_position(house.global_position + Vector3(0, 1, 0))
	# Ziel: Griffpunkt (Treffer auf der Hüllbox) 4 m weiter in +X.
	var at_target := camera.unproject_position(mode.ray_hit_box(at_house, house) + Vector3(4, 0, 0))
	# Ziehen: Vorschau ohne Verlaufseintrag, Loslassen = ein Schritt.
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = at_house
	mode._unhandled_input(press)
	check(mode.get_selected() == house, "Drücken wählt aus")
	var small := InputEventMouseMotion.new()
	small.position = at_house + Vector2(2, 0)
	mode._unhandled_input(small)
	check(not tool.is_dragging(), "unter 4 Pixel kein Ziehen")
	var motion := InputEventMouseMotion.new()
	motion.position = at_target
	mode._unhandled_input(motion)
	check(tool.is_dragging(), "ab 4 Pixel wird gezogen")
	check_near(_value(house)["x"], 4.0, 0.05, "Vorschau folgt der Maus: %s" % _value(house))
	check(not mode.history.can_undo(), "Vorschau ohne Verlaufseintrag")
	# Esc 1: Ziehen abbrechen, Objekt springt zurück, Auswahl bleibt.
	mode._unhandled_input(_action(BuildMode.CANCEL_ACTION))
	check(mode.is_active(), "Esc beim Ziehen beendet den Bau-Modus nicht")
	check(not tool.is_dragging(), "Ziehen abgebrochen")
	check(BuildChanges.values_equal(_value(house), BuildChanges.make_value(0, 0, 0)), "Objekt springt zurück")
	check(mode.get_selected() == house, "Auswahl bleibt")
	check(not mode.history.can_undo(), "abgebrochenes Ziehen ohne Schritt")
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = at_target
	mode._unhandled_input(release)
	check(BuildChanges.values_equal(_value(house), BuildChanges.make_value(0, 0, 0)), "Loslassen nach Abbruch bewegt nicht")
	# Richtiges Ziehen: ein Schritt.
	mode._unhandled_input(press)
	mode._unhandled_input(motion)
	mode._unhandled_input(release)
	check_near(_value(house)["x"], 4.0, 0.05, "Ziehen verschiebt")
	check_equal(mode.history.undo_count(), 1, "ein Ziehen = ein Schritt")
	mode.undo()
	check(BuildChanges.values_equal(_value(house), BuildChanges.make_value(0, 0, 0)), "Rückgängig nach dem Ziehen")
	# Esc 2: Auswahl aufheben.
	mode._unhandled_input(_action(BuildMode.CANCEL_ACTION))
	check(mode.is_active(), "Esc mit Auswahl beendet den Bau-Modus nicht")
	check(mode.get_selected() == null, "Esc hebt die Auswahl auf")
	# Esc 3: Bau-Modus beenden.
	mode._unhandled_input(_action(BuildMode.CANCEL_ACTION))
	check(not mode.is_active(), "Esc ohne Auswahl beendet den Bau-Modus")
	# F12 beendet immer sofort, auch mit Auswahl.
	mode.start()
	mode.select_node(house)
	mode._unhandled_input(_action(BuildMode.TOGGLE_ACTION))
	check(not mode.is_active(), "F12 beendet sofort, auch mit Auswahl")
	_cleanup([mode])


func test_hinweis_ungespeichert_beim_ausschalten() -> void:
	_setup_world()
	var house := _add_box("Buildings", "Haus", Vector3(0, 0, 0))
	var mode := _make_mode()
	var messages: Array[String] = []
	mode.message_shown.connect(func(message: String) -> void: messages.append(message))
	mode.start()
	mode.select_node(house)
	mode.rotate_selected(1)
	mode.stop()
	check_equal(messages, ["Ungespeichert: 1 Gebiet"] as Array[String], "Hinweis beim Ausschalten")
	check(mode.get_selected() == null, "Ausschalten hebt die Auswahl auf")
	_cleanup([mode])


## Gelände für die Tests: schiefe Ebene, ohne Raster und Hügel.
class _FakeTerrain:
	extends WorldTerrain

	static func height_at(x: float, z: float) -> float:
		return 2.0 + x * 0.1 - z * 0.05

	func _ready() -> void:
		pass

	func get_surface_height(x: float, z: float) -> float:
		return height_at(x, z)
