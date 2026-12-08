extends TestSuite
## Weltenbauer W2b-2 (#155): Raster und Zufall beim Setzen. Raster-Hilfen
## (snap_to_grid, grid_next), Taste G und Anzeige „Raster 1 m“, Raster beim
## Ziehen, bei den Pfeiltasten und beim Setzen; nicht im Zahlenfeld und beim
## Kopier-Versatz. Zufällige Drehung und Größe: Schalter im Katalog, Würfeln
## beim Wählen und nach dem Setzen, Vorschau mit Größe, R dreht bei
## Zufallsdrehung nicht, Rückgängig/Wiederholen ergeben dasselbe Objekt,
## Strg+D bleibt exakt, Speichern und neu Laden. Alles auf einer Kopie der
## Vorlage vorlagen/wolfswiese.tscn unter user://, um (0,4 / 0,3) aus dem
## Ursprung verschoben, damit das Raster sichtbar in Welt-X/Z rastet. Die
## echten Gebiets-Szenen werden nur gelesen (Prüfsumme vorher/nachher).

const SOURCE := "res://scripts/tests/vorlagen/wolfswiese.tscn"
const ZONE_DIR := "res://scenes/world/zones"
const DIR := "user://test_bau_raster_zufall"
const ZAUN := "res://assets/welt/zaeune/zaun.tscn"
const BAUM := "res://assets/welt/baeume/baum_klein.tscn"
const ZONE_SHIFT := Vector3(0.4, 0.0, 0.3)
const EPS := 0.001

var _real_hashes: Dictionary = {}
var _zone: WorldZone = null
var _mode: BuildMode = null
var _copy := ""


func before_all() -> void:
	for f in DirAccess.get_files_at(ZONE_DIR):
		if f.ends_with(".tscn"):
			_real_hashes[f] = FileAccess.get_md5(ZONE_DIR.path_join(f))
	_remove_dir(DIR)


func after_all() -> void:
	_remove_dir(DIR)
	_check_real_files_unchanged()


func _remove_dir(path: String) -> void:
	if not path.begins_with("user://test_") or not DirAccess.dir_exists_absolute(path):
		return
	for sub in DirAccess.get_directories_at(path):
		_remove_dir(path.path_join(sub))
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)


func _check_real_files_unchanged() -> void:
	for f: String in _real_hashes:
		check_equal(FileAccess.get_md5(ZONE_DIR.path_join(f)), _real_hashes[f], "echte Datei %s unverändert" % f)


## Kopie der Wolfswiese unter DIR/sub, verschoben als Gebiet im Baum, und
## ein Bau-Modus mit den Werkzeugen „Auswahl“ und „Objekte“, der in die
## Kopie speichert.
func _setup(sub: String) -> void:
	var dir := DIR.path_join(sub)
	_remove_dir(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	_copy = dir.path_join("wolfswiese.tscn")
	var f := FileAccess.open(_copy, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(SOURCE))
	f.close()
	var scene := ResourceLoader.load(_copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	_zone = scene.instantiate() as WorldZone
	_zone.scene_file_path = _copy
	_zone.position = ZONE_SHIFT
	tree.root.add_child(_zone)
	_mode = BuildMode.new()
	_mode.editor_check = func() -> bool: return true
	_mode.online_check = func() -> bool: return false
	_mode.saver.backup_dir = dir.path_join("sicherung")
	_mode.saver.check_dir = dir.path_join("pruefung")
	_mode.saver.editor_layout_path = dir.path_join("editor_layout.cfg")
	_mode.saver.refresh_cache = false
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


func _action(action: StringName, pressed := true) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	return event


func _xz(node: Node3D) -> Vector2:
	return Vector2(node.global_position.x, node.global_position.z)


func _on_grid(value: float) -> bool:
	return absf(value - roundf(value)) < EPS


## Kamera senkrecht über world (leicht nach −Z geneigt: „Pfeil hoch“ = −Z).
func _camera_above(world: Vector3) -> Camera3D:
	var camera := _mode.get_camera()
	camera.set_pose(world + Vector3(0, 40, 0.01), 0.0, -PI / 2.0 + 0.01)
	return camera


# --- Raster ----------------------------------------------------------------------

func test_raster_hilfen() -> void:
	check_equal(BuildSelection.snap_to_grid(Vector2(0.4, -0.6), 1.0), Vector2(0, -1), "nächster Rasterpunkt")
	check_equal(BuildSelection.snap_to_grid(Vector2(2.3, 2.6), 0.5), Vector2(2.5, 2.5), "Schritt 0,5")
	check_equal(BuildSelection.snap_to_grid(Vector2(0.4, 0.6), 0.0), Vector2(0.4, 0.6), "Schritt 0: unverändert")
	check_near(BuildSelection.grid_next(0.3, 1.0, 1.0), 1.0, EPS, "von 0,3 vorwärts auf 1")
	check_near(BuildSelection.grid_next(1.0, 1.0, 1.0), 2.0, EPS, "von 1 vorwärts auf 2 (strikt voraus)")
	check_near(BuildSelection.grid_next(0.3, -1.0, 1.0), 0.0, EPS, "von 0,3 rückwärts auf 0")
	check_near(BuildSelection.grid_next(1.0, -1.0, 1.0), 0.0, EPS, "von 1 rückwärts auf 0")
	check_near(BuildSelection.grid_next(-0.3, -1.0, 1.0), -1.0, EPS, "von −0,3 rückwärts auf −1")
	check_near(BuildSelection.grid_next(0.3, 0.0, 1.0), 0.3, EPS, "ohne Richtung unverändert")


func test_raster_taste_und_anzeige() -> void:
	_setup("taste")
	check(not _mode.is_grid_on(), "Standard aus")
	check(not _mode.info_text().contains("Raster 1 m"), "aus: keine Anzeige")
	check(InputMap.has_action(BuildMode.GRID_ACTION), "Aktion build_grid_toggle angelegt")
	var on := []
	_mode.grid_changed.connect(func(value: bool) -> void: on.append(value))
	_mode._unhandled_input(_action(BuildMode.GRID_ACTION))
	check(_mode.is_grid_on(), "G schaltet ein")
	check_equal(on, [true], "Signal grid_changed")
	check(_mode.info_text().split("\n")[0].ends_with("· Raster 1 m"), "Kamerazeile nennt „Raster 1 m“: %s" % _mode.info_text())
	check(_mode.info_text().contains("G: Raster"), "Hinweis auf G im Werkzeug „Auswahl“")
	check(_mode.info_text().contains("Pfeiltasten 1 m"), "Pfeiltasten springen 1 m")
	_mode.select_tool(&"objekte")
	check(_mode.is_grid_on(), "bleibt beim Werkzeugwechsel")
	var tool := _mode.get_active_tool() as BuildPlaceTool
	check(tool.controls_text().contains("G: Raster"), "Hinweis auf G in der Katalog-Leiste")
	_mode.stop()
	_mode.start()
	check(_mode.is_grid_on(), "bleibt beim Aus- und Einschalten")
	_mode._unhandled_input(_action(BuildMode.GRID_ACTION))
	check(not _mode.is_grid_on(), "G schaltet wieder aus")
	check(not _mode.info_text().contains("Raster 1 m"), "Anzeige weg")
	_teardown()


func test_raster_pfeiltasten_zahlenfeld_kopie() -> void:
	_setup("pfeile")
	var zaun := _mode.place_scene(ZAUN, Vector2(-40.3, 10.2), 0.0)
	check(zaun != null, "Zaun gesetzt (ohne Raster frei)")
	check(_xz(zaun).distance_to(Vector2(-40.3, 10.2)) < EPS, "ohne Raster nicht gerastet")
	_camera_above(zaun.global_position)
	check_equal(_mode.camera_forward_axis(), Vector2(0, -1), "Blick nach −Z")
	_mode.set_grid(true)
	var steps := _mode.history.undo_count()
	check(_mode.nudge_selected(Vector2(0, 1)), "Pfeil hoch")
	check_near(zaun.global_position.z, 10.0, EPS, "von 10,2 nach −Z auf 10 (nächster Rasterpunkt)")
	check_near(zaun.global_position.x, -40.3, EPS, "andere Achse bleibt")
	_mode.nudge_selected(Vector2(0, 1))
	check_near(zaun.global_position.z, 9.0, EPS, "von 10 auf 9 (strikt voraus)")
	_mode.nudge_selected(Vector2(1, 0))
	check_near(zaun.global_position.x, -40.0, EPS, "Pfeil rechts: von −40,3 auf −40")
	check_equal(_mode.history.undo_count(), steps + 1, "Tastenfolge bleibt ein Schritt (merge)")
	# Zahlenfeld rastet nicht (Werte im Gebiet, das um 0,4 / 0,3 verschoben ist).
	check_equal(_mode.set_field_value(&"x", "-40,85"), "", "Zahlenfeld übernimmt")
	check_near(zaun.position.x, -40.85, EPS, "Zahlenfeld exakt, nicht gerastet")
	# Kopier-Versatz rastet nicht: 2 m nach Kamera-rechts (+X).
	var copy := _mode.duplicate_selected()
	check(copy != null, "Kopie")
	if copy != null:
		check_near(copy.global_position.x, zaun.global_position.x + 2.0, EPS, "Kopie genau 2 m daneben")
		check(not _on_grid(copy.global_position.x), "Kopie nicht gerastet")
	# Raster aus: wieder 0,5-m-Schritte.
	_mode.set_grid(false)
	_mode.select_node(zaun)
	var x := zaun.global_position.x
	_mode.nudge_selected(Vector2(1, 0))
	check_near(zaun.global_position.x, x + 0.5, EPS, "ohne Raster 0,5 m")
	_teardown()


func test_raster_beim_ziehen() -> void:
	_setup("ziehen")
	var zaun := _mode.place_scene(ZAUN, Vector2(-40.3, 10.2), 0.0)
	_mode.select_node(null)
	_mode.set_grid(true)
	var tool := _mode.get_active_tool() as BuildSelectTool
	check(tool != null, "Werkzeug „Auswahl“")
	var camera := _mode.get_camera()
	camera.set_pose(zaun.global_position + Vector3(0, 12, 12), 0.0, deg_to_rad(-45.0))
	var at_node := camera.unproject_position(zaun.global_position + Vector3(0, 0.5, 0))
	var at_target := camera.unproject_position(_mode.ray_hit_box(at_node, zaun) + Vector3(4.2, 0, 0))
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = at_node
	_mode._unhandled_input(press)
	check(_mode.get_selected() == zaun, "Drücken wählt aus")
	var motion := InputEventMouseMotion.new()
	motion.position = at_target
	_mode._unhandled_input(motion)
	check(tool.is_dragging(), "wird gezogen")
	check(_on_grid(zaun.global_position.x) and _on_grid(zaun.global_position.z),
			"Vorschau rastet in Welt-X/Z: %s" % zaun.global_position)
	check_near(zaun.global_position.x, -36.0, EPS, "−40,3 + 4,2 → −36")
	check_near(zaun.global_position.z, 10.0, EPS, "Z 10,2 → 10")
	check(not _on_grid(zaun.position.x), "lokal im verschobenen Gebiet nicht ganzzahlig (absolutes Raster)")
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = at_target
	_mode._unhandled_input(release)
	check_near(zaun.global_position.x, -36.0, EPS, "Loslassen bleibt gerastet")
	_mode.undo()
	check(_xz(zaun).distance_to(Vector2(-40.3, 10.2)) < EPS, "Rückgängig zurück an den alten Punkt")
	_teardown()


func test_raster_beim_setzen() -> void:
	_setup("setzen")
	_mode.select_tool(&"objekte")
	var tool := _mode.get_active_tool() as BuildPlaceTool
	tool.choose(ZAUN)
	var target := Vector3(-60.4, 0, 20.3)
	var camera := _camera_above(target)
	var center := camera.unproject_position(target)
	tool.update_mouse(center)
	check(tool.get_target() != null, "Ziel unter dem Mauszeiger")
	var free_target: Vector3 = tool.get_target()
	check(not _on_grid(free_target.x), "ohne Raster frei")
	_mode._unhandled_input(_action(BuildMode.GRID_ACTION))
	var snapped_target: Vector3 = tool.get_target()
	check_near(snapped_target.x, -60.0, EPS, "G rastet die Vorschau sofort (X)")
	check_near(snapped_target.z, 20.0, EPS, "G rastet die Vorschau sofort (Z)")
	check_near(snapped_target.y, _mode.ground_height(-60.0, 20.0), EPS, "Höhe vom Gelände")
	var origin := _mode.get_overlay().get_placement_transform().origin
	check(_on_grid(snapped_target.x) and absf(origin.x - snapped_target.x) < 2.0, "Hüllbox an der gerasteten Stelle")
	var node := tool.click(center)
	check(node != null, "Klick setzt")
	if node != null:
		check(_xz(node).distance_to(Vector2(-60, 20)) < EPS, "gesetzt auf dem Rasterpunkt: %s" % _xz(node))
	_teardown()


# --- Zufall ----------------------------------------------------------------------

func test_schalter_im_katalog() -> void:
	_setup("schalter")
	_mode.select_tool(&"objekte")
	var tool := _mode.get_active_tool() as BuildPlaceTool
	var panel := tool.get_panel()
	var yaw_check := panel.get_random_yaw_check()
	var scale_check := panel.get_random_scale_check()
	check(yaw_check is CheckButton and scale_check is CheckButton, "zwei CheckButtons")
	check_equal(yaw_check.text, "Zufällige Drehung", "Beschriftung Drehung")
	check_equal(scale_check.text, "Zufällige Größe", "Beschriftung Größe")
	check(not yaw_check.button_pressed and not scale_check.button_pressed, "Standard aus")
	check(yaw_check.focus_mode == Control.FOCUS_NONE and scale_check.focus_mode == Control.FOCUS_NONE, "ohne Fokus")
	check(not tool.is_random_yaw() and not tool.is_random_scale(), "Werkzeug: aus")
	yaw_check.button_pressed = true
	check(tool.is_random_yaw(), "Schalter meldet ans Werkzeug (Drehung)")
	scale_check.button_pressed = true
	check(tool.is_random_scale(), "Schalter meldet ans Werkzeug (Größe)")
	tool.choose(BAUM)
	check(tool.get_info_text().contains("Größe "), "Infotext nennt die Größe: %s" % tool.get_info_text())
	scale_check.button_pressed = false
	check_near(tool.get_scale(), 1.0, EPS, "Größe aus: wieder 1")
	check(not tool.get_info_text().contains("Größe "), "ohne Zufallsgröße keine Größe im Infotext")
	_mode.select_tool(&"auswahl")
	_mode.select_tool(&"objekte")
	check(tool.is_random_yaw() and yaw_check.button_pressed, "bleibt beim Werkzeugwechsel")
	_teardown()


func test_zufall_beim_setzen() -> void:
	_setup("zufall")
	var old_text := FileAccess.get_file_as_string(_copy)
	_mode.select_tool(&"objekte")
	var tool := _mode.get_active_tool() as BuildPlaceTool
	tool.rng.seed = 155
	var settings := _mode.settings
	# Aus + aus: wie bisher.
	tool.choose(BAUM)
	check_near(tool.get_yaw(), 0.0, EPS, "ohne Zufall Drehung 0")
	check_near(tool.get_scale(), 1.0, EPS, "ohne Zufall Größe 1")
	tool.set_random_yaw(true)
	tool.set_random_scale(true)
	# Vorschau mit Größe: Hüllbox × Faktor (+ Rand).
	var target := Vector3(-40, 0, 30)
	var camera := _camera_above(target)
	tool.update_mouse(camera.unproject_position(target))
	var box := tool.get_preview_box()
	var shown := _mode.get_overlay().get_placement_transform().basis.get_scale()
	check_near(shown.y, box.size.y * tool.get_scale() + settings.highlight_margin * 2.0, 0.01,
			"Vorschau zeigt die Größe des nächsten Objekts")
	# R dreht bei zufälliger Drehung nicht.
	var yaw := tool.get_yaw()
	tool.rotate_preview(1)
	check_near(tool.get_yaw(), yaw, EPS, "R dreht die Vorschau nicht")
	# Drei Bäume: jeder mit den vorher gezeigten Werten, danach neu gewürfelt.
	var trees: Array[Node3D] = []
	var expected: Array[Dictionary] = []
	for i in 3:
		var spot := Vector3(-40 + i * 6, 0, 30)
		tool.update_mouse(camera.unproject_position(spot))
		var want := {"yaw": tool.get_yaw(), "scale": tool.get_scale()}
		check(want["scale"] >= settings.random_scale_min - EPS and want["scale"] <= settings.random_scale_max + EPS,
				"Größe in 0,8 … 1,25: %s" % want["scale"])
		check(_on_grid(rad_to_deg(want["yaw"])), "Drehung in ganzen Grad")
		var node := tool.click(camera.unproject_position(spot))
		check(node != null, "Baum %d gesetzt" % (i + 1))
		if node == null:
			continue
		check_near(angle_difference(BuildSelection.yaw_of(node.transform.basis), want["yaw"]), 0.0, EPS,
				"Baum %d mit der gezeigten Drehung" % (i + 1))
		check_near(BuildSelection.scale_of(node.transform.basis), want["scale"], EPS,
				"Baum %d mit der gezeigten Größe" % (i + 1))
		check(BuildSelection.is_uniform_scale(node.transform.basis), "gleichmäßig skaliert")
		trees.append(node)
		expected.append(want)
	check_equal(trees.size(), 3, "drei Bäume")
	if trees.size() < 3:
		_teardown()
		return
	check(not is_equal_approx(float(expected[0]["scale"]), float(expected[1]["scale"]))
			or not is_equal_approx(float(expected[1]["scale"]), float(expected[2]["scale"])), "Größen unterschiedlich")
	check(not is_equal_approx(float(expected[0]["yaw"]), float(expected[1]["yaw"]))
			or not is_equal_approx(float(expected[1]["yaw"]), float(expected[2]["yaw"])), "Drehungen unterschiedlich")
	var bases: Array[Basis] = []
	for node in trees:
		bases.append(node.transform.basis)
	# Rückgängig/Wiederholen ergeben dasselbe Objekt.
	for i in 3:
		_mode.undo()
	check(_zone.get_node_or_null(^"Props/BaumKlein") == null, "alle zurückgenommen")
	for i in 3:
		_mode.redo()
	var names := ["Props/BaumKlein", "Props/BaumKlein2", "Props/BaumKlein3"]
	for i in 3:
		var node := _zone.get_node_or_null(NodePath(names[i])) as Node3D
		check(node != null and node.transform.basis.is_equal_approx(bases[i]), "%s nach Wiederholen gleich" % names[i])
	# Strg+D bleibt eine exakte Kopie.
	var third := _zone.get_node(NodePath(names[2])) as Node3D
	_mode.select_node(third)
	var copy := _mode.duplicate_selected()
	check(copy != null and copy.transform.basis.is_equal_approx(third.transform.basis), "Kopie mit gleicher Drehung und Größe")
	_mode.undo()
	# Speichern und neu Laden: Größe und Drehung stehen in der Datei.
	var report := _mode.save()
	check(report["ok"], "gespeichert: %s" % [report["lines"]])
	var new_text := FileAccess.get_file_as_string(_copy)
	check(new_text != old_text and new_text.contains("[node name=\"BaumKlein3\" parent=\"Props\""), "Bäume in der Datei")
	var scene := ResourceLoader.load(_copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var reloaded := scene.instantiate()
	for i in 3:
		var node := reloaded.get_node_or_null(NodePath(names[i])) as Node3D
		check(node != null, "%s nach dem Laden da" % names[i])
		if node != null:
			check_near(BuildSelection.scale_of(node.transform.basis), float(expected[i]["scale"]), EPS,
					"%s: Größe gespeichert" % names[i])
			check_near(angle_difference(BuildSelection.yaw_of(node.transform.basis), float(expected[i]["yaw"])), 0.0,
					EPS, "%s: Drehung gespeichert" % names[i])
	reloaded.free()
	# Schalter aus: R dreht wieder, Größe 1.
	tool.set_random_yaw(false)
	tool.set_random_scale(false)
	yaw = tool.get_yaw()
	tool.rotate_preview(1)
	check_near(angle_difference(tool.get_yaw(), yaw - deg_to_rad(settings.rotate_step_deg)), 0.0, EPS, "R dreht wieder")
	check_near(tool.get_scale(), 1.0, EPS, "Größe wieder 1")
	_teardown()
	_check_real_files_unchanged()


func test_wuerfeln_beim_wechsel_des_eintrags() -> void:
	_setup("wechsel")
	_mode.select_tool(&"objekte")
	var tool := _mode.get_active_tool() as BuildPlaceTool
	tool.rng.seed = 7
	tool.set_random_scale(true)
	var seen := {}
	for i in 6:
		tool.choose(ZAUN if i % 2 == 0 else BAUM)
		seen[snappedf(tool.get_scale(), 0.01)] = true
	check(seen.size() > 1, "Wählen eines Eintrags würfelt neu: %s" % [seen.keys()])
	var scale := tool.get_scale()
	tool.update_mouse(Vector2(10, 10))
	tool.update_mouse(Vector2(200, 200))
	check_near(tool.get_scale(), scale, EPS, "Mausbewegung würfelt nicht")
	_teardown()
