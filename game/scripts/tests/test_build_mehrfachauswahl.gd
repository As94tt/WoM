extends TestSuite
## Weltenbauer W2b-3 (#156): Mehrfachauswahl, Gruppe verschieben und
## löschen. Hilfen (clamp_delta, names_text, step_name), Auswahlmenge und
## Anker, Umschalt+Klick, Aufziehrahmen, Klick auf ein Gruppenobjekt,
## Werkzeugwechsel, Infofeld, Zahlenfeld und Spawner-Panel aus, Umrisse je
## Objekt, Gruppe ziehen (mit Raster und Gebietsgrenze), Pfeiltasten (ein
## Schritt), Löschen mit „n von m nicht gelöscht“ (Spawner bleiben), Rückgängig
## und Wiederholen wählen die Gruppe, Speichern und neu Laden. Seit #159
## (W2b-4) auch Gruppe drehen, skalieren und kopieren (Mittelpunkt, abgelehnte
## Schritte, nicht skalierbare Objekte, Spawner bleiben, Kopien gewählt,
## eigene merge_key-Präfixe). Alles auf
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


func test_hilfen_gruppe_transform() -> void:
	var points: Array[Vector2] = [Vector2(0, 0), Vector2(4, 0), Vector2(2, 6)]
	check_equal(BuildGroupTransform.center(points), Vector2(2, 2), "Mittelpunkt = Mittelwert")
	check_equal(BuildGroupTransform.center([] as Array[Vector2]), Vector2.ZERO, "leer: Ursprung")
	var pair: Array[Vector2] = [Vector2(1, 0), Vector2(-1, 0)]
	var turned := BuildGroupTransform.rotate_points(pair, Vector2.ZERO, PI / 2.0)
	check(turned[0].distance_to(Vector2(0, -1)) < EPS and turned[1].distance_to(Vector2(0, 1)) < EPS,
			"90° wie Basis(UP, 90°): +X wird −Z: %s" % [turned])
	var by_basis := Basis(Vector3.UP, 0.3) * Vector3(3, 0, 1)
	var by_helper := BuildGroupTransform.rotate_points([Vector2(3, 1)] as Array[Vector2], Vector2.ZERO, 0.3)[0]
	check(by_helper.distance_to(Vector2(by_basis.x, by_basis.z)) < EPS, "gleiche Drehrichtung wie yaw")
	var stretched := BuildGroupTransform.scale_points(points, Vector2(2, 2), 2.0)
	check_equal(stretched[0], Vector2(-2, -2), "vom Mittelpunkt aus gestreckt")
	check_near(BuildGroupTransform.scale_factor(1, 0.1), 1.1, EPS, "+ = 1 + Schritt")
	check_near(BuildGroupTransform.scale_factor(-1, 0.1), 1.0 / 1.1, EPS, "− = Kehrwert")
	check_near(BuildGroupTransform.scaled(BuildGroupTransform.scaled(1.0, 1.1), 1.0 / 1.1), 1.0, EPS,
			"+ dann − ergibt wieder 1")
	check(BuildGroupTransform.scales_in_range([1.0, 3.6] as Array[float], 1.1, 0.25, 4.0), "3,96 erlaubt")
	check(not BuildGroupTransform.scales_in_range([1.0, 3.7] as Array[float], 1.1, 0.25, 4.0), "4,07 zu groß")
	check(not BuildGroupTransform.scales_in_range([0.26] as Array[float], 1.0 / 1.1, 0.25, 4.0), "0,236 zu klein")
	var rects: Array[Rect2] = [Rect2(0, 0, 10, 10), Rect2()]
	check(BuildGroupTransform.all_inside([Vector2(10, 0), Vector2(99, 99)] as Array[Vector2], rects),
			"Rand inklusive; ohne Gebiet keine Grenze")
	check(not BuildGroupTransform.all_inside([Vector2(10.1, 0), Vector2(0, 0)] as Array[Vector2], rects), "draußen")
	check_equal(BuildMultiSelection.keep_size_text(1), "1 Objekt behält seine Größe.", "Hinweis ein Objekt")
	check_equal(BuildMultiSelection.keep_size_text(2), "2 Objekte behalten ihre Größe.", "Hinweis mehrere")
	var keys := BuildMultiSelection.keys_text(false, false, false)
	check(keys.contains("drehen um die Mitte") and not keys.contains("Größe") and not keys.contains("kopiert")
			and not keys.contains("löscht"), "nur, was für die Auswahl gilt: %s" % keys)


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
	check(info.contains(BuildMultiSelection.keys_text(true, true, true)),
			"Tastenzeile mit Gruppenbefehlen (#159): %s" % info)
	check(info.contains("drehen um die Mitte") and info.contains("Größe") and info.contains("kopiert")
			and info.contains("Entf löscht"), "R, +/−, Strg+D und Entf genannt")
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
	# Zahlenfeld bei Gruppen aus (Drehen, Größe, Kopieren: test_gruppe_*, #159).
	_mode.select_nodes(nodes)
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
	check(info.contains("2 von 5 nicht gelöscht: nur Objekte unter Buildings und Props und NPC-Punkte; Spawner einzeln löschen."),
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


# --- Gruppe drehen, skalieren, kopieren (#159) ----------------------------------------

func _positions(nodes: Array[Node3D]) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for node in nodes:
		result.append(_xz(node))
	return result


func test_gruppe_drehen() -> void:
	_setup("drehen")
	var nodes := _three()
	_camera_above(nodes[1].global_position)
	_mode.select_nodes(nodes, nodes[1])
	var start := _positions(nodes)
	var yaws: Array[float] = []
	for node in nodes:
		yaws.append(BuildSelection.yaw_of(node.transform.basis))
	var center := BuildGroupTransform.center(start)
	var steps := _mode.history.undo_count()
	var angle := -deg_to_rad(_mode.settings.rotate_step_deg)
	check(_mode.rotate_selected(1), "R dreht die Gruppe")
	var expected := BuildGroupTransform.rotate_points(start, center, angle)
	for i in 3:
		check(_xz(nodes[i]).distance_to(expected[i]) < EPS, "%s um den Mittelpunkt gedreht" % nodes[i].name)
		check_near(angle_difference(yaws[i], BuildSelection.yaw_of(nodes[i].transform.basis)), angle, EPS,
				"%s um denselben Winkel gedreht" % nodes[i].name)
	check(BuildGroupTransform.center(_positions(nodes)).distance_to(center) < EPS, "Mittelpunkt bleibt")
	check_equal(_mode.history.undo_count(), steps + 1, "ein Schritt")
	check_equal(_mode.history.get_undo_name(), "3 Objekte drehen", "Name des Schritts")
	check(_mode.is_multi_selected() and _mode.get_selected() == nodes[1], "Gruppe bleibt gewählt")
	# Kein Nachrasten bei Raster.
	_mode.set_grid(true)
	check(_mode.rotate_selected(1), "zweites R (Raster an)")
	expected = BuildGroupTransform.rotate_points(start, center, angle * 2.0)
	for i in 3:
		check(_xz(nodes[i]).distance_to(expected[i]) < EPS, "%s nicht aufs Raster gerastet" % nodes[i].name)
	_mode.set_grid(false)
	check_equal(_mode.history.undo_count(), steps + 1, "R-Folge = ein Schritt (merge_key)")
	# Pfeiltaste danach: eigener Schritt (anderer Präfix).
	check(_mode.nudge_selected(Vector2(1, 0)), "Pfeil rechts")
	check_equal(_mode.history.undo_count(), steps + 2, "Bewegen verschmilzt nicht mit Drehen")
	_mode.undo()
	_mode.select_node(null)
	_mode.undo()
	for i in 3:
		check(_xz(nodes[i]).distance_to(start[i]) < EPS, "Rückgängig: %s zurück" % nodes[i].name)
		check_near(BuildSelection.yaw_of(nodes[i].transform.basis), yaws[i], EPS, "Drehung zurück")
	check_equal(_mode.get_selection().size(), 3, "Rückgängig wählt die Gruppe")
	_mode.redo()
	check(_xz(nodes[0]).distance_to(expected[0]) < EPS, "Wiederholen dreht wieder")
	# Würde ein Objekt das Gebiet verlassen: ganzer Schritt abgelehnt.
	var rect := _zone.get_rect()
	var a := _mode.place_scene(ZAUN, Vector2(rect.position.x + 0.2, 10), 0.0)
	var b := _mode.place_scene(ZAUN, Vector2(rect.position.x + 0.2, 20), 0.0)
	_mode.select_nodes([a, b] as Array[Node3D])
	var edge := _positions([a, b] as Array[Node3D])
	steps = _mode.history.undo_count()
	check(not _mode.rotate_selected(1), "über die Grenze: abgelehnt")
	check(_xz(a).distance_to(edge[0]) < EPS and _xz(b).distance_to(edge[1]) < EPS, "nichts verändert")
	check_equal(_mode.history.undo_count(), steps, "kein Schritt")
	check(_mode.info_text().contains(BuildMultiSelection.LEAVES_ZONE), "Meldung im Infofeld")
	_teardown()


func test_gruppe_skalieren() -> void:
	_setup("skalieren")
	var nodes := _three()
	var teleport := _zone.get_node(^"Points/Teleport") as Node3D
	var group: Array[Node3D] = [nodes[0], nodes[1], nodes[2], teleport]
	_mode.select_nodes(group, nodes[0])
	var start := _positions(group)
	var center := BuildGroupTransform.center(start)
	var factor := 1.0 + _mode.settings.scale_step
	var steps := _mode.history.undo_count()
	check(_mode.scale_selected(1), "+ skaliert die Gruppe")
	var expected := BuildGroupTransform.scale_points(start, center, factor)
	for i in 4:
		check(_xz(group[i]).distance_to(expected[i]) < EPS, "%s vom Mittelpunkt aus gestreckt" % group[i].name)
	for i in 3:
		check_near(BuildSelection.scale_of(nodes[i].transform.basis), factor, EPS, "%s größer" % nodes[i].name)
	check_near(BuildSelection.scale_of(teleport.transform.basis), 1.0, EPS, "Punkt behält seine Größe")
	check_equal(_mode.history.get_undo_name(), "4 Objekte skalieren", "Name des Schritts")
	check(_mode.info_text().contains("1 Objekt behält seine Größe."), "Hinweis: %s" % _mode.info_text())
	check(_mode.scale_selected(-1), "− skaliert zurück")
	for i in 4:
		check(_xz(group[i]).distance_to(start[i]) < EPS, "%s wieder am Ausgang" % group[i].name)
	check_near(BuildSelection.scale_of(nodes[0].transform.basis), 1.0, EPS, "+ dann − = Ausgangsgröße")
	check_equal(_mode.history.undo_count(), steps + 1, "Tastenfolge = ein Schritt (merge_key)")
	_mode.scale_selected(1)
	_mode.select_node(null)
	_mode.undo()
	check(_xz(teleport).distance_to(start[3]) < EPS, "Rückgängig: Punkt zurück")
	check_equal(_mode.get_selection().size(), 4, "Rückgängig wählt die Gruppe")
	# Grenze scale_max: ein Objekt bei 3,9 → ganzer Schritt abgelehnt.
	var near_max := BuildSelection.get_value(nodes[0])
	near_max["scale"] = 3.9
	_mode.commit_value(nodes[0], BuildSelection.get_value(nodes[0]), near_max)
	_mode.select_nodes(group, nodes[0])
	start = _positions(group)
	steps = _mode.history.undo_count()
	check(not _mode.scale_selected(1), "über scale_max: abgelehnt")
	check_near(BuildSelection.scale_of(nodes[1].transform.basis), 1.0, EPS, "auch die anderen unverändert")
	check(_xz(nodes[1]).distance_to(start[1]) < EPS, "Positionen unverändert")
	check_equal(_mode.history.undo_count(), steps, "kein Schritt")
	check(_mode.info_text().contains(_mode.scale_limit_text()), "Grenzen-Hinweis")
	# Nur nicht skalierbare: nur Hinweis, Tastenzeile ohne +/−.
	var spawner := _mode.place_spawner("wolf_jung", Vector2(-30, 20))
	_mode.select_nodes([teleport, spawner] as Array[Node3D])
	check(not _mode.scale_selected(1), "nichts skalierbar")
	check(_mode.info_text().contains(BuildMode.NOT_SCALABLE), "Hinweis NOT_SCALABLE")
	check(_mode.info_text().contains(BuildMultiSelection.keys_text(false, false, false)), "Tastenzeile ohne +/−")
	# Gebietsgrenze: Strecken würde ein Objekt hinausschieben.
	var rect := _zone.get_rect()
	var a := _mode.place_scene(ZAUN, Vector2(rect.position.x + 0.2, 10), 0.0)
	var b := _mode.place_scene(ZAUN, Vector2(rect.position.x + 10.2, 10), 0.0)
	_mode.select_nodes([a, b] as Array[Node3D])
	check(not _mode.scale_selected(1), "Gruppe würde das Gebiet verlassen")
	check(_mode.info_text().contains(BuildMultiSelection.LEAVES_ZONE), "Meldung")
	check(_mode.scale_selected(-1), "zusammenziehen geht")
	_teardown()


func test_gruppe_kopieren() -> void:
	_setup("kopieren")
	var nodes := _three()
	var teleport := _zone.get_node(^"Points/Teleport") as Node3D
	var spawner := _mode.place_spawner("wolf_jung", Vector2(-30, 20))
	var enemies := _zone.get_node(^"Enemies").get_child_count()
	_camera_above(nodes[1].global_position)
	check(_mode.copy_direction().distance_to(Vector2(1, 0)) < EPS, "Kamera-rechts = +X")
	var group: Array[Node3D] = [nodes[0], nodes[1], nodes[2], teleport, spawner]
	_mode.select_nodes(group, nodes[1])
	var start := _positions(group)
	var steps := _mode.history.undo_count()
	var copy := _mode.duplicate_selected()
	check(copy != null, "Strg+D kopiert die Gruppe")
	check_equal(_mode.history.undo_count(), steps + 1, "ein Schritt")
	check_equal(_mode.history.get_undo_name(), "3 Objekte kopieren", "Name des Schritts")
	var copies: Array[Node3D] = [_zone.get_node_or_null(^"Props/Zaun3"), _zone.get_node_or_null(^"Props/Zaun4"),
			_zone.get_node_or_null(^"Props/BaumKlein2")]
	check(not copies.has(null), "Kopien mit eindeutigen Namen: Zaun3, Zaun4, BaumKlein2")
	if copies.has(null):
		_teardown()
		return
	check(copy == copies[1], "Rückgabe = Kopie des Ankers")
	var offset := Vector2(_mode.settings.copy_offset, 0)
	for i in 3:
		check((_xz(copies[i]) - start[i]).distance_to(offset) < EPS, "%s starr um copy_offset versetzt" % copies[i].name)
		check_near(BuildSelection.yaw_of(copies[i].transform.basis), BuildSelection.yaw_of(nodes[i].transform.basis),
				EPS, "Drehung übernommen")
		check(_xz(nodes[i]).distance_to(start[i]) < EPS, "Original %s bleibt" % nodes[i].name)
	check_equal(_mode.get_selection(), copies, "nur die Kopien gewählt")
	check(_mode.get_selected() == copies[1], "Anker = Kopie des Ankers")
	check_equal(_zone.get_node(^"Enemies").get_child_count(), enemies, "Spawner nicht kopiert")
	var info := _mode.info_text()
	check(info.contains("2 von 5 nicht kopiert: nur Objekte unter Buildings und Props und NPC-Punkte; Spawner einzeln kopieren."),
			"Meldung: %s" % info)
	# Rückgängig: Kopien weg, Originale gewählt; Wiederholen: Kopien gewählt.
	_mode.undo()
	check(_zone.get_node_or_null(^"Props/Zaun3") == null and _zone.get_node_or_null(^"Props/BaumKlein2") == null,
			"Rückgängig entfernt die Kopien")
	check_equal(_mode.get_selection(), group, "Rückgängig wählt die Originale")
	check(_mode.get_selected() == nodes[1], "mit dem alten Anker")
	_mode.redo()
	check_equal(_mode.get_selection().size(), 3, "Wiederholen wählt die Kopien")
	check(_mode.get_selected() != null and _mode.get_selected().name == &"Zaun4", "Anker = Kopie des Ankers")
	# Speichern und neu laden.
	var report := _mode.save()
	check(report["ok"], "Kopien gespeichert: %s" % [report["lines"]])
	var scene := ResourceLoader.load(_copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var reloaded := scene.instantiate() as Node3D
	for path: NodePath in [^"Props/Zaun3", ^"Props/Zaun4", ^"Props/BaumKlein2"]:
		check(reloaded.get_node_or_null(path) != null, "%s nach dem Laden da" % path)
	reloaded.free()
	# Nur Nicht-Kopierbares: nichts.
	_mode.select_nodes([teleport, spawner] as Array[Node3D])
	steps = _mode.history.undo_count()
	check(_mode.duplicate_selected() == null, "nichts kopierbar")
	check_equal(_mode.history.undo_count(), steps, "kein Schritt")
	check(_mode.info_text().contains("Nichts kopiert"), "Hinweis „Nichts kopiert“")
	# Kein Platz: ein Objekt steht am rechten Rand.
	var rect := _zone.get_rect()
	var a := _mode.place_scene(ZAUN, Vector2(rect.end.x, 10), 0.0)
	var b := _mode.place_scene(ZAUN, Vector2(rect.end.x - 3.0, 10), 0.0)
	_mode.select_nodes([a, b] as Array[Node3D])
	_camera_above(b.global_position)
	steps = _mode.history.undo_count()
	check(_mode.duplicate_selected() == null, "ohne Platz keine Kopie")
	check_equal(_mode.history.undo_count(), steps, "kein Schritt")
	check(_mode.info_text().contains(BuildMultiSelection.NO_ROOM), "Hinweis „Kein Platz“")
	# Teilweise Platz: Versatz begrenzt, Gruppe bleibt starr.
	var c := _mode.place_scene(ZAUN, Vector2(rect.end.x - 1.0, 30), 0.0)
	var d := _mode.place_scene(ZAUN, Vector2(rect.end.x - 4.0, 30), 0.0)
	_mode.select_nodes([c, d] as Array[Node3D], c)
	var copy_c := _mode.duplicate_selected()
	check(copy_c != null and absf(_xz(copy_c).x - rect.end.x) < EPS, "Versatz an der Grenze begrenzt")
	var copied := _mode.get_selection()
	check(copied.size() == 2 and absf((_xz(copied[1]) - _xz(copied[0])).x - (_xz(d) - _xz(c)).x) < EPS,
			"Abstände bleiben")
	_teardown()
