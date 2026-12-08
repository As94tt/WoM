extends TestSuite
## Weltenbauer W2b-3 (#156): Mehrfachauswahl, Gruppe verschieben und
## löschen. Hilfen (clamp_delta, names_text, step_name), Auswahlmenge und
## Anker, Umschalt+Klick, Aufziehrahmen, Klick auf ein Gruppenobjekt,
## Werkzeugwechsel, Infofeld, Zahlenfeld und Spawner-Panel aus, Umrisse je
## Objekt, Gruppe ziehen (mit Raster und Gebietsgrenze), Pfeiltasten (ein
## Schritt), Löschen mit „n von m nicht gelöscht“ (Spawner bleiben), Rückgängig
## und Wiederholen wählen die Gruppe, Speichern und neu Laden. Alles auf
## Kopien der Vorlage vorlagen/wolfswiese.tscn und von spawngruppen.csv unter
## user://; die echten Dateien werden nur gelesen (Prüfsumme vorher/nachher).

const SOURCE := "res://scripts/tests/vorlagen/wolfswiese.tscn"
const SPAWN := "res://data/tables/spawngruppen.csv"
const ZONE_DIR := "res://scenes/world/zones"
const TABLE_DIR := "res://data/tables"
const DIR := "user://test_bau_mehrfachauswahl"
const ZAUN := "res://assets/welt/zaeune/zaun.tscn"
const BAUM := "res://assets/welt/baeume/baum_klein.tscn"
const EPS := 0.001

var _real_hashes: Dictionary = {}
var _zone: WorldZone = null
var _mode: BuildMode = null
var _copy := ""


func before_all() -> void:
	for dir: String in [ZONE_DIR, TABLE_DIR]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".tscn") or f.ends_with(".csv"):
				_real_hashes[dir.path_join(f)] = FileAccess.get_md5(dir.path_join(f))
	_remove_dir(DIR)


func after_all() -> void:
	_teardown()
	_remove_dir(DIR)
	for path: String in _real_hashes:
		check_equal(FileAccess.get_md5(path), _real_hashes[path], "echte Datei %s unverändert" % path)


func _remove_dir(path: String) -> void:
	if not path.begins_with("user://test_") or not DirAccess.dir_exists_absolute(path):
		return
	for sub in DirAccess.get_directories_at(path):
		_remove_dir(path.path_join(sub))
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)


func _copy_file(source: String, target: String) -> void:
	var f := FileAccess.open(target, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(source))
	f.close()


## Kopien unter DIR/sub, Gebiet im Baum, Bau-Modus mit „Auswahl“ und
## „Objekte“, der in die Kopien schreibt und die echten Daten nicht neu lädt.
func _setup(sub: String) -> void:
	_teardown()
	var dir := DIR.path_join(sub)
	_remove_dir(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	_copy = dir.path_join("wolfswiese.tscn")
	var table_copy := dir.path_join("spawngruppen.csv")
	_copy_file(SOURCE, _copy)
	_copy_file(SPAWN, table_copy)
	var scene := ResourceLoader.load(_copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	_zone = scene.instantiate() as WorldZone
	_zone.scene_file_path = _copy
	tree.root.add_child(_zone)
	_mode = BuildMode.new()
	_mode.editor_check = func() -> bool: return true
	_mode.online_check = func() -> bool: return false
	_mode.saver.backup_dir = dir.path_join("sicherung")
	_mode.saver.check_dir = dir.path_join("pruefung")
	_mode.saver.editor_layout_path = dir.path_join("editor_layout.cfg")
	_mode.saver.refresh_cache = false
	_mode.table_saver.path_resolver = func(_file: String) -> String: return table_copy
	_mode.table_saver.backup_dir = dir.path_join("sicherung")
	_mode.table_saver.check_dir = dir.path_join("pruefung")
	_mode.table_saver.reload_after_save = false
	tree.root.add_child(_mode)
	_mode.register_tool(BuildSelectTool.new())
	_mode.register_tool(BuildPlaceTool.new())
	_mode.start()


func _teardown() -> void:
	if is_instance_valid(_mode):
		_mode.stop()
		_mode.free()
	if is_instance_valid(_zone):
		_zone.free()
	_mode = null
	_zone = null
	tree.paused = false


## Drei Objekte nebeneinander (Zaun, Zaun2, Baum), keine Auswahl.
func _three() -> Array[Node3D]:
	var nodes: Array[Node3D] = [
		_mode.place_scene(ZAUN, Vector2(-40, 10), 0.0),
		_mode.place_scene(ZAUN, Vector2(-34, 10), 0.0),
		_mode.place_scene(BAUM, Vector2(-37, 16), 0.0),
	]
	_mode.select_node(null)
	return nodes


func _xz(node: Node3D) -> Vector2:
	return Vector2(node.global_position.x, node.global_position.z)


func _camera_above(world: Vector3, height := 40.0) -> Camera3D:
	var camera := _mode.get_camera()
	camera.set_pose(world + Vector3(0, height, 0.01), 0.0, -PI / 2.0 + 0.01)
	return camera


func _mouse(position: Vector2, pressed: bool, shift := false) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = position
	event.shift_pressed = shift
	return event


func _motion(position: Vector2) -> InputEventMouseMotion:
	var event := InputEventMouseMotion.new()
	event.position = position
	return event


func _action(action: StringName) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


## Bildschirmpunkt auf der Hüllbox von node (Kamera von oben).
func _screen_of(node: Node3D) -> Vector2:
	return _mode.get_camera().unproject_position(node.global_position + Vector3(0, 0.5, 0))


# --- Hilfen -----------------------------------------------------------------------

func test_hilfen() -> void:
	var rects: Array[Rect2] = [Rect2(0, 0, 10, 10), Rect2(0, 0, 10, 10)]
	var points: Array[Vector2] = [Vector2(2, 5), Vector2(8, 5)]
	check_equal(BuildMultiSelection.clamp_delta(points, rects, Vector2(5, 0)), Vector2(2, 0),
			"Versatz an der Grenze des äußersten Objekts begrenzt")
	check_equal(BuildMultiSelection.clamp_delta(points, rects, Vector2(-5, 3)), Vector2(-2, 3), "nach links begrenzt")
	var outside: Array[Vector2] = [Vector2(12, 5)]
	var one: Array[Rect2] = [Rect2(0, 0, 10, 10)]
	check_equal(BuildMultiSelection.clamp_delta(outside, one, Vector2(1, 0)), Vector2(0, 0),
			"Objekt außerhalb: darf stehen bleiben, nicht weiter hinaus")
	check_equal(BuildMultiSelection.names_text(PackedStringArray(["A", "B", "C"])), "A, B, C", "drei Namen")
	check_equal(BuildMultiSelection.names_text(PackedStringArray(["A", "B", "C", "D"])), "A, B, C und 1 weiteres",
			"vier Namen")
	check_equal(BuildMultiSelection.names_text(PackedStringArray(["A", "B", "C", "D", "E"])), "A, B, C und 2 weitere",
			"fünf Namen")
	check_equal(BuildMultiSelection.step_name(3, "bewegen", "Zaun"), "3 Objekte bewegen", "Name Gruppe")
	check_equal(BuildMultiSelection.step_name(1, "löschen", "Zaun"), "Zaun löschen", "Name ein Objekt")


# --- Auswahlmenge -------------------------------------------------------------------

func test_auswahlmenge_anker_und_anzeige() -> void:
	_setup("menge")
	var nodes := _three()
	var changed := []
	_mode.selection_changed.connect(func(node: Node3D) -> void: changed.append(node))
	_mode.select_nodes(nodes)
	check_equal(_mode.get_selection(), nodes, "Auswahlmenge in Reihenfolge")
	check(_mode.get_selected() == nodes[2], "Anker = zuletzt gewähltes")
	check(_mode.is_multi_selected(), "mehrere gewählt")
	check_equal(changed.size(), 1, "selection_changed einmal")
	check_equal(_mode.get_overlay().get_highlight_count(), 3, "drei Umrisse")
	var info := _mode.info_text()
	check(info.contains("Auswahl: 3 Objekte · Zaun, Zaun2, BaumKlein · Wolfswiese"), "Auswahlzeile: %s" % info)
	check(not info.contains("X "), "keine Wertzeile")
	check(info.contains("Entf löscht") and not info.contains("kopiert") and not info.contains("Größe"),
			"Tastenzeile nur Gruppenbefehle")
	check(not _mode.get_toolbar().get_info().contains("Drehung"), "Zahlenfeld aus: %s" % _mode.get_toolbar().get_info())
	# Toggle: herausnehmen und wieder aufnehmen.
	_mode.toggle_selected(nodes[0])
	check_equal(_mode.get_selection(), [nodes[1], nodes[2]] as Array[Node3D], "Umschalt+Klick nimmt heraus")
	_mode.toggle_selected(nodes[0])
	check(_mode.get_selected() == nodes[0], "aufgenommenes Objekt wird Anker")
	_mode.toggle_selected(nodes[0])
	_mode.toggle_selected(nodes[2])
	check_equal(_mode.get_selection(), [nodes[1]] as Array[Node3D], "eines übrig")
	check(not _mode.is_multi_selected() and _mode.get_selected() == nodes[1], "einzeln, Anker = verbleibendes")
	check_equal(_mode.get_overlay().get_highlight_count(), 1, "ein Umriss")
	check(_mode.get_toolbar().get_info().contains("Drehung"), "Zahlenfeld wieder da")
	# Werkzeugwechsel: nur der Anker bleibt.
	_mode.select_nodes(nodes, nodes[1])
	_mode.select_tool(&"objekte")
	check_equal(_mode.get_selection(), [nodes[1]] as Array[Node3D], "anderes Werkzeug: nur der Anker")
	_mode.select_nodes(nodes)
	check(not _mode.is_multi_selected(), "im Werkzeug „Objekte“ keine Mehrfachauswahl")
	_mode.select_tool(&"auswahl")
	# Drehen, Größe, Kopieren bei Gruppen (W2b-4): nur Hinweis.
	_mode.select_nodes(nodes)
	var steps := _mode.history.undo_count()
	check(not _mode.rotate_selected(1), "R dreht keine Gruppe")
	check(not _mode.scale_selected(1), "+ skaliert keine Gruppe")
	check(_mode.duplicate_selected() == null, "Strg+D kopiert keine Gruppe")
	check_equal(_mode.history.undo_count(), steps, "kein Verlaufsschritt")
	check(_mode.info_text().contains(BuildMultiSelection.GROUP_SINGLE_ONLY), "Hinweis im Infofeld")
	check_equal(_mode.set_field_value(&"x", "3"), "", "Zahlenfeld wirkt bei Gruppen nicht")
	# Esc hebt die ganze Auswahl auf.
	_mode._unhandled_input(_action(BuildMode.CANCEL_ACTION))
	check(_mode.get_selection().is_empty() and _mode.is_active(), "Esc hebt die Gruppe auf, Bau-Modus bleibt")
	_teardown()


func test_umschalt_klick_rahmen_und_klick_in_gruppe() -> void:
	_setup("maus")
	var nodes := _three()
	var tool := _mode.get_active_tool() as BuildSelectTool
	_camera_above(Vector3(-37, 0, 13))
	var a := _screen_of(nodes[0])
	var b := _screen_of(nodes[1])
	var c := _screen_of(nodes[2])
	# Klick + Umschalt+Klick.
	_mode._unhandled_input(_mouse(a, true))
	_mode._unhandled_input(_mouse(a, false))
	_mode._unhandled_input(_mouse(b, true, true))
	_mode._unhandled_input(_mouse(b, false, true))
	check_equal(_mode.get_selection(), [nodes[0], nodes[1]] as Array[Node3D], "Umschalt+Klick nimmt auf")
	check(_mode.get_selected() == nodes[1], "Anker = zuletzt angeklickt")
	_mode._unhandled_input(_mouse(a, true, true))
	_mode._unhandled_input(_mouse(a, false, true))
	check_equal(_mode.get_selection(), [nodes[1]] as Array[Node3D], "Umschalt+Klick auf gewähltes nimmt heraus")
	# Rahmen um alle drei.
	var lo := Vector2(minf(a.x, minf(b.x, c.x)), minf(a.y, minf(b.y, c.y))) - Vector2(150, 150)
	var hi := Vector2(maxf(a.x, maxf(b.x, c.x)), maxf(a.y, maxf(b.y, c.y))) + Vector2(150, 150)
	check(_mode.pick_at(lo) == null, "Rahmen beginnt im Leeren")
	_mode._unhandled_input(_mouse(lo, true))
	check(_mode.get_selection().is_empty(), "Drücken im Leeren ohne Umschalt hebt die Auswahl auf")
	_mode._unhandled_input(_motion((lo + hi) * 0.5))
	check(tool.is_framing(), "Rahmen wird aufgezogen")
	var frame := tool.get_frame()
	check(frame != null and frame.visible, "Rahmen sichtbar")
	if frame != null:
		check_equal(frame.theme_type_variation, &"BuildSelectionFrame", "Theme-Variation")
		check_near(frame.self_modulate.a, _mode.settings.selection_frame_alpha, EPS, "Deckkraft aus build_edit.tres")
		check_equal(frame.mouse_filter, Control.MOUSE_FILTER_IGNORE, "fängt keine Maus")
	_mode._unhandled_input(_motion(hi))
	_mode._unhandled_input(_mouse(hi, false))
	check(frame != null and not frame.visible, "Rahmen nach dem Loslassen weg")
	for node in nodes:
		check(_mode.get_selection().has(node), "Rahmen wählt %s" % node.name)
	# Rahmen mit Umschalt: zusätzlich, nur um den Baum herum.
	_mode.select_node(nodes[0])
	_mode._unhandled_input(_mouse(c + Vector2(-120, -60), true, true))
	check(_mode.get_selected() == nodes[0], "Umschalt im Leeren behält die Auswahl")
	_mode._unhandled_input(_motion(c + Vector2(120, 120)))
	_mode._unhandled_input(_mouse(c + Vector2(120, 120), false, true))
	check_equal(_mode.get_selection(), [nodes[0], nodes[2]] as Array[Node3D], "Umschalt+Rahmen ergänzt")
	# Esc bricht einen Rahmen ab.
	_mode._unhandled_input(_mouse(lo, true))
	_mode._unhandled_input(_motion(hi))
	_mode._unhandled_input(_action(BuildMode.CANCEL_ACTION))
	check(not tool.is_framing() and not frame.visible, "Esc bricht den Rahmen ab")
	_mode._unhandled_input(_mouse(hi, false))
	check(_mode.get_selection().is_empty(), "abgebrochener Rahmen wählt nichts")
	# Klick (ohne Ziehen) auf ein Objekt der Gruppe: nur noch dieses.
	_mode.select_nodes(nodes)
	_mode._unhandled_input(_mouse(b, true))
	check(_mode.is_multi_selected() and _mode.get_selected() == nodes[1], "Drücken behält die Gruppe, Anker wechselt")
	_mode._unhandled_input(_mouse(b, false))
	check_equal(_mode.get_selection(), [nodes[1]] as Array[Node3D], "Klick ohne Ziehen reduziert")
	_teardown()


func test_gruppe_ziehen_mit_raster_und_grenze() -> void:
	_setup("ziehen")
	var nodes := _three()
	var tool := _mode.get_active_tool() as BuildSelectTool
	var start: Array[Vector2] = []
	for node in nodes:
		start.append(_xz(node))
	_mode.select_nodes(nodes)
	var camera := _mode.get_camera()
	camera.set_pose(nodes[1].global_position + Vector3(0, 14, 14), 0.0, deg_to_rad(-45.0))
	var at := camera.unproject_position(nodes[1].global_position + Vector3(0, 0.5, 0))
	var target := camera.unproject_position(_mode.ray_hit_box(at, nodes[1]) + Vector3(3.3, 0, -2.2))
	var steps := _mode.history.undo_count()
	_mode._unhandled_input(_mouse(at, true))
	_mode._unhandled_input(_motion(target))
	check(tool.is_dragging(), "Gruppe wird gezogen")
	var delta := _xz(nodes[1]) - start[1]
	check(delta.length() > 1.0, "Anker bewegt: %s" % delta)
	for i in 3:
		check((_xz(nodes[i]) - start[i]).distance_to(delta) < EPS, "%s mit demselben Versatz" % nodes[i].name)
	_mode._unhandled_input(_mouse(target, false))
	check_equal(_mode.history.undo_count(), steps + 1, "ein Schritt im Verlauf")
	check_equal(_mode.history.get_undo_name(), "3 Objekte bewegen", "Name des Schritts")
	check(_mode.is_multi_selected() and _mode.get_selected() == nodes[1], "Gruppe bleibt gewählt, Anker = gezogenes")
	var moved: Array[Vector2] = []
	for node in nodes:
		moved.append(_xz(node))
	# Rückgängig/Wiederholen wählen die Gruppe.
	_mode.select_node(null)
	_mode.undo()
	for i in 3:
		check(_xz(nodes[i]).distance_to(start[i]) < EPS, "Rückgängig: %s zurück" % nodes[i].name)
	check_equal(_mode.get_selection().size(), 3, "Rückgängig wählt die Gruppe")
	check(_mode.get_selected() == nodes[1], "mit demselben Anker")
	_mode.select_node(null)
	_mode.redo()
	for i in 3:
		check(_xz(nodes[i]).distance_to(moved[i]) < EPS, "Wiederholen: %s wieder versetzt" % nodes[i].name)
	check_equal(_mode.get_selection().size(), 3, "Wiederholen wählt die Gruppe")
	# Raster: der Anker rastet, die anderen behalten ihre Abstände.
	_mode.set_grid(true)
	start.clear()
	for node in nodes:
		start.append(_xz(node))
	at = camera.unproject_position(nodes[0].global_position + Vector3(0, 0.5, 0))
	target = camera.unproject_position(_mode.ray_hit_box(at, nodes[0]) + Vector3(1.4, 0, 0.3))
	_mode._unhandled_input(_mouse(at, true))
	_mode._unhandled_input(_motion(target))
	_mode._unhandled_input(_mouse(target, false))
	var anchor := _xz(nodes[0])
	check(absf(anchor.x - roundf(anchor.x)) < EPS and absf(anchor.y - roundf(anchor.y)) < EPS,
			"Anker auf dem Raster: %s" % anchor)
	delta = anchor - start[0]
	for i in 3:
		check((_xz(nodes[i]) - start[i]).distance_to(delta) < EPS, "%s mit dem Versatz des Ankers" % nodes[i].name)
	_mode.set_grid(false)
	# Gebietsgrenze: ziehen weit hinaus, die Gruppe bleibt starr im Gebiet.
	var rect := _zone.get_rect()
	start.clear()
	for node in nodes:
		start.append(_xz(node))
	var multi := _mode.get_multi_selection()
	var capture := multi.capture()
	var applied := multi.preview_move(capture, nodes[1], Vector2(rect.position.x - 50.0, start[1].y))
	for i in 3:
		check(rect.grow(EPS).has_point(_xz(nodes[i])), "%s bleibt im Gebiet" % nodes[i].name)
		check((_xz(nodes[i]) - start[i]).distance_to(applied) < EPS, "%s starr mitverschoben" % nodes[i].name)
	check_near(minf(minf(_xz(nodes[0]).x, _xz(nodes[1]).x), _xz(nodes[2]).x), rect.position.x, EPS,
			"äußerstes Objekt steht an der Grenze")
	multi.restore(capture)
	check(_xz(nodes[1]).distance_to(start[1]) < EPS, "Abbruch stellt zurück")
	_teardown()


func test_gruppe_pfeiltasten() -> void:
	_setup("pfeile")
	var nodes := _three()
	_camera_above(nodes[1].global_position)
	check_equal(_mode.camera_forward_axis(), Vector2(0, -1), "Blick nach −Z")
	_mode.select_nodes(nodes, nodes[1])
	var start: Array[Vector2] = []
	for node in nodes:
		start.append(_xz(node))
	var steps := _mode.history.undo_count()
	check(_mode.nudge_selected(Vector2(0, 1)), "Pfeil hoch")
	check(_mode.nudge_selected(Vector2(1, 0)), "Pfeil rechts")
	for i in 3:
		check((_xz(nodes[i]) - start[i]).distance_to(Vector2(0.5, -0.5)) < EPS, "%s um (0,5 / −0,5)" % nodes[i].name)
	check_equal(_mode.history.undo_count(), steps + 1, "Tastenfolge = ein Schritt (merge_key)")
	check_equal(_mode.history.get_undo_name(), "3 Objekte bewegen", "Name des Schritts")
	_mode.undo()
	for i in 3:
		check(_xz(nodes[i]).distance_to(start[i]) < EPS, "Rückgängig: %s zurück" % nodes[i].name)
	# An der Grenze: ein Schritt, der ein Objekt hinausschiebt, wird ignoriert.
	var rect := _zone.get_rect()
	var edge := _mode.place_scene(ZAUN, Vector2(rect.position.x + 0.2, 10), 0.0)
	_mode.select_nodes([nodes[0], edge] as Array[Node3D], nodes[0])
	var before := _xz(nodes[0])
	_camera_above(nodes[0].global_position)
	check(not _mode.nudge_selected(Vector2(-1, 0)), "Pfeil links über die Grenze: nichts")
	check(_xz(nodes[0]).distance_to(before) < EPS, "Anker unverändert")
	_teardown()


func test_gruppe_loeschen() -> void:
	_setup("loeschen")
	var nodes := _three()
	var teleport := _zone.get_node(^"Points/Teleport") as Node3D
	var spawner := _mode.place_spawner("wolf_jung", Vector2(-30, 20))
	check(spawner != null, "Spawner gesetzt")
	var group: Array[Node3D] = [nodes[0], nodes[1], nodes[2], teleport, spawner]
	_mode.select_nodes(group, nodes[0])
	check(_mode.get_spawner_editor().get_panel() == null or not _mode.get_spawner_editor().get_panel().visible,
			"Spawner-Panel bei Gruppen aus")
	var steps := _mode.history.undo_count()
	check(_mode.delete_selected(), "Entf löscht die Gruppe")
	check_equal(_mode.history.undo_count(), steps + 1, "ein Schritt")
	check_equal(_mode.history.get_undo_name(), "3 Objekte löschen", "Name des Schritts")
	check(_zone.get_node_or_null(^"Props/Zaun") == null and _zone.get_node_or_null(^"Props/BaumKlein") == null,
			"Objekte unter Props gelöscht")
	check(is_instance_valid(teleport) and teleport.is_inside_tree(), "Punkt bleibt")
	check(is_instance_valid(spawner) and spawner.is_inside_tree(), "Spawner bleibt")
	check_equal(_mode.get_selection(), [teleport, spawner] as Array[Node3D], "der Rest bleibt gewählt")
	var info := _mode.info_text()
	check(info.contains("2 von 5 nicht gelöscht: nur Objekte unter Buildings und Props; Spawner einzeln löschen."),
			"Meldung: %s" % info)
	# Rückgängig: die wiederhergestellten sind die Auswahl.
	_mode.undo()
	var restored := [_zone.get_node_or_null(^"Props/Zaun"), _zone.get_node_or_null(^"Props/Zaun2"),
			_zone.get_node_or_null(^"Props/BaumKlein")]
	check(not restored.has(null), "Rückgängig stellt alle drei wieder her")
	check_equal(_mode.get_selection().size(), 3, "Auswahl = wiederhergestellte Objekte")
	for node: Variant in restored:
		check(node != null and _mode.get_selection().has(node), "%s gewählt" % (node.name if node != null else "?"))
	_mode.redo()
	check(_zone.get_node_or_null(^"Props/Zaun") == null, "Wiederholen löscht wieder")
	check_equal(_mode.get_selection(), [teleport, spawner] as Array[Node3D], "Wiederholen: Rest gewählt")
	# Nur Nicht-Löschbares: nichts passiert.
	steps = _mode.history.undo_count()
	check(not _mode.delete_selected(), "nichts löschbar")
	check_equal(_mode.history.undo_count(), steps, "kein Schritt")
	check(_mode.info_text().contains("Nichts gelöscht"), "Hinweis „Nichts gelöscht“")
	_teardown()


func test_speichern_und_neu_laden() -> void:
	_setup("speichern")
	var nodes := _three()
	check(_mode.save()["ok"], "drei Objekte gespeichert")
	_mode.select_nodes([nodes[0], nodes[2]] as Array[Node3D])
	_camera_above(nodes[0].global_position)
	_mode.nudge_selected(Vector2(1, 0))
	var expected := {"Props/Zaun": _xz(nodes[0]), "Props/BaumKlein": _xz(nodes[2]), "Props/Zaun2": _xz(nodes[1])}
	_mode.select_nodes([nodes[1]] as Array[Node3D])
	_mode.select_nodes([nodes[1], nodes[2]] as Array[Node3D])
	_mode.delete_selected()
	expected.erase("Props/Zaun2")
	expected.erase("Props/BaumKlein")
	var report := _mode.save()
	check(report["ok"], "Gruppenschritte gespeichert: %s" % [report["lines"]])
	var scene := ResourceLoader.load(_copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var reloaded := scene.instantiate() as Node3D
	check(reloaded.get_node_or_null(^"Props/Zaun2") == null and reloaded.get_node_or_null(^"Props/BaumKlein") == null,
			"gelöschte Gruppe fehlt nach dem Laden")
	var zaun := reloaded.get_node_or_null(^"Props/Zaun") as Node3D
	check(zaun != null, "Zaun nach dem Laden da")
	if zaun != null:
		# Gebiet steht im Ursprung: lokale = Welt-Koordinaten.
		check(Vector2(zaun.position.x, zaun.position.z).distance_to(expected["Props/Zaun"]) < EPS,
				"verschobener Zaun gespeichert")
	reloaded.free()
	_teardown()
