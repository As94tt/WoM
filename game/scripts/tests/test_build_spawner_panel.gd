extends TestSuite
## Weltenbauer W3a (#107): Spawner-Panel und Auswahl. Spawnkreise im
## Bau-Modus, Radius-Griff ziehen, Panel mit Feldern aus dem Schema von
## spawngruppen.csv, ungültige Eingaben rot und nicht übernommen, Prüffehler
## am Feld, Rückgängig füllt das Panel neu. Arbeitet auf Kopien unter
## user://; die echten Dateien werden nur gelesen (Prüfsumme vorher/nachher).

const SOURCE := "res://scenes/world/zones/training.tscn"
const SPAWN := "res://data/tables/spawngruppen.csv"
const ZONE_DIR := "res://scenes/world/zones"
const TABLE_DIR := "res://data/tables"
const DIR := "user://test_bau_spawner_panel"
const TABLE := "spawngruppen"
const EPS := 0.001

var _real_hashes: Dictionary = {}
var _zone: WorldZone = null
var _mode: BuildMode = null
var _table_copy := ""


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


func _setup(sub: String) -> void:
	_teardown()
	var dir := DIR.path_join(sub)
	_remove_dir(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	var scene_copy := dir.path_join("training.tscn")
	_table_copy = dir.path_join("spawngruppen.csv")
	for pair: Array in [[SOURCE, scene_copy], [SPAWN, _table_copy]]:
		var f := FileAccess.open(pair[1], FileAccess.WRITE)
		f.store_buffer(FileAccess.get_file_as_bytes(pair[0]))
		f.close()
	var scene := ResourceLoader.load(scene_copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	_zone = scene.instantiate() as WorldZone
	_zone.scene_file_path = scene_copy
	tree.root.add_child(_zone)
	_mode = BuildMode.new()
	_mode.editor_check = func() -> bool: return true
	_mode.online_check = func() -> bool: return false
	_mode.saver.backup_dir = dir.path_join("sicherung")
	_mode.saver.check_dir = dir.path_join("pruefung")
	_mode.saver.editor_layout_path = dir.path_join("editor_layout.cfg")
	_mode.saver.refresh_cache = false
	var copy := _table_copy
	_mode.table_saver.path_resolver = func(_file: String) -> String: return copy
	_mode.table_saver.backup_dir = dir.path_join("sicherung")
	_mode.table_saver.check_dir = dir.path_join("pruefung")
	_mode.table_saver.reload_after_save = false
	tree.root.add_child(_mode)
	_mode.register_tool(BuildSelectTool.new())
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


func _area(name: String) -> EnemySpawnArea:
	return _zone.get_node(NodePath("Enemies/" + name)) as EnemySpawnArea


func _panel() -> BuildSpawnerPanel:
	return _mode.get_spawner_editor().get_panel()


func test_spawnkreise_im_bau_modus() -> void:
	_setup("kreise")
	var overlay := _mode.get_overlay()
	var areas := 0
	for node in _mode.get_selectable_nodes():
		if node is EnemySpawnArea:
			areas += 1
	check(areas >= 6, "Spawnbereiche des Trainingsgeländes auswählbar (%d)" % areas)
	check_equal(overlay.get_spawn_ring_count(), areas, "ein Kreis bzw. Punkte-Ring je Spawnbereich")
	check(not overlay.get_rings_for(_area("Woelfe")).is_empty(), "Woelfe hat einen Kreis")
	check(not overlay.is_radius_handle_visible(), "ohne Auswahl kein Griff")
	_mode.select_node(_area("Woelfe"))
	overlay._update_rings()
	check(overlay.is_radius_handle_visible(), "Woelfe ausgewählt: Griff sichtbar")
	var handle := overlay.get_radius_handle_position()
	var edge := BuildSelection.radius_handle_position(_area("Woelfe"))
	check(Vector2(handle.x, handle.z).distance_to(Vector2(edge.x, edge.z)) < EPS and handle.y >= edge.y,
			"Griff am Rand (+X, Radius 6): %s / %s" % [handle, edge])
	_mode.select_node(_area("Hauptmann"))
	overlay._update_rings()
	check(not overlay.is_radius_handle_visible(), "feste Punkte (Hauptmann): kein Griff")
	_mode.stop()
	check_equal(overlay.get_spawn_ring_count(), 0, "Bau-Modus aus: Kreise weg")
	_teardown()


func test_radius_griff_ziehen() -> void:
	_setup("griff")
	var woelfe := _area("Woelfe")
	var tool := _mode.get_active_tool() as BuildSelectTool
	var camera := _mode.get_camera()
	var center := woelfe.global_position
	camera.set_pose(center + Vector3(0, 25, 20), 0.0, deg_to_rad(-50.0))
	_mode.select_node(woelfe)
	var at_handle := camera.unproject_position(BuildSelection.radius_handle_position(woelfe))
	var target := camera.unproject_position(center + Vector3(9.2, 0, 0))
	tool.press(at_handle)
	check(tool.is_dragging_radius(), "Druck auf den Griff zieht den Radius")
	tool.drag_to(target)
	tool.release(target)
	check(not tool.is_dragging_radius(), "losgelassen")
	check_near(woelfe.radius, 9.0, EPS, "Radius auf 0,5 m gerastet (9,2 → 9)")
	check_equal(_mode.get_selected(), woelfe, "Auswahl bleibt")
	check_equal(_panel().get_radius_field().get_text(), "9", "Panel zeigt den neuen Radius")
	check(_mode.changes.has_dirty(), "ungespeichert")
	check(_mode.undo(), "Rückgängig")
	check_near(woelfe.radius, 6.0, EPS, "Radius zurück")
	check_equal(_panel().get_radius_field().get_text(), "6", "Panel zurück")
	# Esc während des Ziehens setzt zurück, ohne Schritt.
	var steps := _mode.history.undo_count()
	tool.press(at_handle)
	tool.drag_to(target)
	check(tool.handle_cancel(), "Esc bricht ab")
	check_near(woelfe.radius, 6.0, EPS, "abgebrochen: Radius wie vorher")
	check_equal(_mode.history.undo_count(), steps, "kein Schritt")
	_teardown()


func test_panel_zeigt_felder_aus_dem_schema() -> void:
	_setup("felder")
	var panel := _panel()
	check(not panel.visible, "ohne Auswahl kein Panel")
	_mode.select_node(_area("Woelfe"))
	check(panel.visible, "Spawnbereich ausgewählt: Panel sichtbar")
	var schema := _mode.table_saver.load_schema(TABLE)
	var expected := PackedStringArray()
	for column in schema.columns:
		if not schema.key_columns.has(column.name):
			expected.append(column.name)
	check_equal(panel.get_field_names(), expected, "ein Feld je Spalte (ohne Schlüssel), in Schema-Reihenfolge")
	check(panel.get_field("gegner") is TablePairsField, "gegner: Werte-Paare")
	check_equal((panel.get_field("gegner") as TablePairsField).get_pair_count(), 1, "ein Gegnertyp")
	check(panel.get_field("beutetabelle") is TableChoiceField, "beutetabelle: Auswahlliste")
	check(panel.get_field("gemeinsamer_angriff") is TableBoolField, "gemeinsamer Angriff: Haken")
	check_equal(panel.get_field("stufe_max").get_text(), "3", "Wert aus der Tabelle")
	check_equal(panel.get_radius_field().get_text(), "6", "Radius 6 (Standard, keine Zeile in der Szene)")
	check(panel.get_group_text().contains("training_woelfe"), "Gruppe genannt: %s" % panel.get_group_text())
	check_equal(panel.get_check_text(), BuildSpawnerPanel.CHECK_OK, "Prüfung in Ordnung")
	# Hauptmann: feste Punkte, kein Radius-Feld.
	_mode.select_node(_area("Hauptmann"))
	check(not panel.get_radius_field().visible, "feste Punkte: kein Radius-Feld")
	_mode.select_node(null)
	check(not panel.visible, "Auswahl weg: Panel weg")
	_teardown()


func test_eingaben_werden_schritte() -> void:
	_setup("eingaben")
	var panel := _panel()
	var woelfe := _area("Woelfe")
	_mode.select_node(woelfe)
	var steps := _mode.history.undo_count()
	check((panel.get_field("respawn_s") as TableTextField).enter_text("90"), "Respawn 90 gültig")
	check_equal(_mode.history.undo_count(), steps + 1, "ein Schritt")
	check_equal(_mode.changes.get_row(TABLE, "training_woelfe").get("respawn_s"), "90", "Zeile geändert")
	var gegner := panel.get_field("gegner") as TablePairsField
	check(gegner.add_pair(), "zweiter Gegnertyp")
	check_equal(gegner.get_pair_count(), 2, "zwei Paare")
	check(str(_mode.changes.get_row(TABLE, "training_woelfe").get("gegner")).split("|").size() == 2,
			"gegner mit zwei Paaren: %s" % _mode.changes.get_row(TABLE, "training_woelfe").get("gegner"))
	check((panel.get_field("gemeinsamer_angriff") as TableBoolField) != null, "Haken vorhanden")
	check((panel.get_radius_field()).enter_text("7,5"), "Radius 7,5")
	check_near(woelfe.radius, 7.5, EPS, "Radius in der Szene")
	check(_mode.info_text().contains("Ungespeichert"), "Infofeld: ungespeichert")
	# Rückgängig füllt das Panel neu.
	_mode.undo()
	_mode.undo()
	check_equal(gegner.get_pair_count(), 1, "Rückgängig: wieder ein Paar")
	_mode.undo()
	check_equal(panel.get_field("respawn_s").get_text(), "180", "Rückgängig: Respawn 180")
	check(not _mode.changes.has_dirty(), "alles zurück: nichts ungespeichert")
	_teardown()


func test_ungueltig_rot_und_nicht_uebernommen() -> void:
	_setup("ungueltig")
	var panel := _panel()
	_mode.select_node(_area("Woelfe"))
	var steps := _mode.history.undo_count()
	var stufe := panel.get_field("stufe_min") as TableTextField
	check(not stufe.enter_text("abc"), "Text statt Zahl ungültig")
	check(stufe.is_marked_invalid(), "rot markiert")
	check_equal(stufe.get_line_edit().theme_type_variation, TableField.INVALID_VARIATION, "Theme-Variante InvalidLineEdit")
	check(stufe.get_error_text() != "", "Grund unter dem Feld")
	check_equal(stufe.get_text(), "1", "nicht übernommen")
	check_equal(_mode.history.undo_count(), steps, "kein Schritt")
	check_equal(_mode.get_input_errors(), 1, "Bau-Modus kennt die ungültige Eingabe")
	check(_mode.get_save_button().disabled, "Speichern gesperrt")
	check(_mode.info_text().contains(BuildMode.INPUT_ERRORS_LINE), "Hinweis im Infofeld")
	var radius := panel.get_radius_field()
	check(not radius.enter_text("0"), "Radius 0 unter dem Minimum")
	check_equal(_mode.get_input_errors(), 2, "zwei ungültige Eingaben")
	check(stufe.enter_text("2"), "behoben")
	check(radius.enter_text("4"), "Radius behoben")
	check(not stufe.is_marked_invalid(), "nicht mehr rot")
	check_equal(_mode.get_input_errors(), 0, "keine ungültige Eingabe")
	check(not _mode.get_save_button().disabled, "Speichern wieder möglich")
	# Einzeln gültig, zusammen ungültig: die Prüfung markiert die Spalte.
	check((panel.get_field("stufe_min") as TableTextField).enter_text("5"), "Stufe min 5 für sich gültig")
	check(panel.get_field("stufe_min").is_marked_invalid(), "Prüffehler: stufe_min rot")
	check(panel.get_check_text().contains("stufe_min"), "Prüfzeile nennt die Spalte: %s" % panel.get_check_text())
	check(_mode.get_save_button().disabled, "Prüffehler: Speichern gesperrt")
	check((panel.get_field("stufe_max") as TableTextField).enter_text("6"), "Stufe max 6")
	check(not panel.get_field("stufe_min").is_marked_invalid(), "behoben: nicht mehr rot")
	check_equal(panel.get_check_text(), BuildSpawnerPanel.CHECK_OK, "Prüfung in Ordnung")
	# Abwählen verwirft ungültige Eingaben.
	check(not stufe.enter_text("x"), "wieder ungültig")
	_mode.select_node(null)
	check_equal(_mode.get_input_errors(), 0, "Panel zu: Eingabe verworfen")
	_teardown()


func test_speichern_aus_dem_panel() -> void:
	_setup("speichern")
	var panel := _panel()
	_mode.select_node(_area("Banditen"))
	var key := String(_area("Banditen").spawn_group)
	var old := FileAccess.get_file_as_string(_table_copy)
	var anzahl := panel.get_field("anzahl") as TableTextField
	var next := str(int(anzahl.get_text()) + 1)
	check(anzahl.enter_text(next), "Anzahl +1")
	var report := _mode.save()
	check(report["ok"], "gespeichert: %s" % report.get("lines"))
	var now := FileAccess.get_file_as_string(_table_copy)
	check(now != old, "Kopie geändert")
	var changed := 0
	var a := old.split("\n")
	var b := now.split("\n")
	check_equal(a.size(), b.size(), "gleich viele Zeilen")
	for i in mini(a.size(), b.size()):
		if a[i] != b[i]:
			changed += 1
			check(b[i].begins_with(key + ";"), "nur die Zeile der Gruppe: %s" % b[i])
	check_equal(changed, 1, "genau eine Zeile geändert")
	check(not _mode.changes.has_dirty(), "nichts mehr ungespeichert")
	check_equal(anzahl.get_text(), next, "Panel behält den gespeicherten Wert")
	_teardown()
