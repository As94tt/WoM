extends TestSuite
## Weltenbauer W3a (#107): gemeinsamer Verlauf und gemeinsames Speichern
## von Szene (Stelle, Radius) und Tabelle (spawngruppen.csv) auf Kopien von
## training.tscn und spawngruppen.csv unter user://: Spawner verschieben,
## Radius und Werte ändern, speichern, neu laden – Werte gelten, Diffs sind
## minimal; Rückgängig bis zum Ausgangsstand ist sauber; die Prüfung sperrt
## Speichern; schlägt die Szene fehl, wird die CSV zurückgespielt. Die echten
## Dateien werden nur gelesen (Prüfsumme vorher/nachher).

const SOURCE := "res://scenes/world/zones/training.tscn"
const SPAWN := "res://data/tables/spawngruppen.csv"
const ZONE_DIR := "res://scenes/world/zones"
const TABLE_DIR := "res://data/tables"
const DIR := "user://test_bau_spawner"
const TABLE := "spawngruppen"

## Saver, dessen Trockenlauf gelingt, dessen Schreiben aber scheitert.
class FailingSaver:
	extends BuildSaver

	func save_zone(zone_path: String, changes: Array, added: Array = [], removed: Array = [],
			properties: Array = [], dry_run := false, routes: Array = []) -> Dictionary:
		var result := super(zone_path, changes, added, removed, properties, true, routes)
		if not dry_run:
			result["ok"] = false
			result["error"] = "Schreiben gescheitert (Test)"
		return result


var _real_hashes: Dictionary = {}
var _zone: WorldZone = null
var _mode: BuildMode = null
var _scene_copy := ""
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
	_check_real_files_unchanged()


func _check_real_files_unchanged() -> void:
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


## Kopien unter DIR/sub, Trainingsgelände (Kopie) im Baum, Bau-Modus, der in
## die Kopien schreibt und die echten Daten nicht neu lädt.
func _setup(sub: String) -> void:
	_teardown()
	var dir := DIR.path_join(sub)
	_remove_dir(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	_scene_copy = dir.path_join("training.tscn")
	_table_copy = dir.path_join("spawngruppen.csv")
	_copy_file(SOURCE, _scene_copy)
	_copy_file(SPAWN, _table_copy)
	var scene := ResourceLoader.load(_scene_copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	_zone = scene.instantiate() as WorldZone
	_zone.scene_file_path = _scene_copy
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


func _diff_lines(a: String, b: String) -> PackedInt32Array:
	var la := a.split("\n")
	var lb := b.split("\n")
	var result := PackedInt32Array()
	for i in mini(la.size(), lb.size()):
		if la[i] != lb[i]:
			result.append(i)
	return result


## Spawner verschieben, Radius ändern, Werte der Gruppe ändern.
func _edit_woelfe() -> void:
	var woelfe := _area("Woelfe")
	_mode.select_node(woelfe)
	var before := BuildSelection.get_value(woelfe)
	_mode.commit_value(woelfe, before, BuildChanges.make_value(50, -12, before["yaw"]))
	_mode.commit_property(woelfe, "radius", woelfe.radius, 9.5)
	_mode.commit_row(TABLE, "training_woelfe", {"gegner": "wolf_jung:3|grauschnauze:1", "stufe_min": "2",
			"stufe_max": "4", "respawn_s": "60"})


func test_enemies_ist_auswaehlbar() -> void:
	_setup("auswahl")
	check(BuildSelection.COLLECTIONS.has(&"Enemies"), "Enemies ist ein Sammelknoten")
	var woelfe := _area("Woelfe")
	check(BuildSelection.is_selectable(woelfe), "Spawnbereich auswählbar")
	check(not BuildSelection.is_selectable(_zone.get_node(^"Enemies/Hauptmann/Thron")), "fester Punkt nicht")
	check(_mode.get_selectable_nodes().has(woelfe), "beim Einschalten gesammelt")
	check(BuildSelection.can_delete(woelfe), "Spawner löschbar (seit W3b)")
	check_equal(BuildMode.property_default(woelfe, "radius"), 6.0, "Standardradius aus dem Skript")
	check_equal(_mode.spawn_areas_of("training_woelfe"), [woelfe] as Array[EnemySpawnArea], "Bereiche der Gruppe")
	var cells := _mode.current_row_cells(TABLE, "training_woelfe")
	check_equal(cells.get("gegner", ""), "wolf_jung:1", "Zellen aus den Daten")
	check_equal(cells.get("beutetabelle", "?"), "", "leere Zelle bleibt leer")
	check_equal(cells.get("respawn_s", ""), "180", "Kommazahl ohne ,0")


func test_gemeinsam_speichern_neu_laden_minimaler_diff() -> void:
	_setup("speichern")
	var old_scene := FileAccess.get_file_as_string(_scene_copy)
	var old_table := FileAccess.get_file_as_string(_table_copy)
	_edit_woelfe()
	check_equal(_mode.history.undo_count(), 3, "drei Schritte im selben Verlauf")
	check(_mode.changes.is_zone_dirty(_scene_copy), "Gebiet ungespeichert")
	check_equal(_mode.changes.get_dirty_tables(), PackedStringArray([TABLE]), "Tabelle ungespeichert")
	check(_mode.is_check_ok(), "Prüfung ohne Fehler")
	check(not _mode.get_save_button().disabled, "Speichern aktiv")
	check(_mode.unsaved_text().contains("spawngruppen.csv") and _mode.unsaved_text().contains("1 Objekt, 1 Zeile"),
			"Infofeld: %s" % _mode.unsaved_text())
	var report := _mode.save()
	check(report["ok"], "gespeichert: %s" % [report["lines"]])
	check_equal(report["saved"], 2, "Tabelle und Gebiet")
	check(not _mode.changes.has_dirty(), "danach sauber")
	check(String(report["lines"][0]).begins_with("Gespeichert: ") and String(report["lines"][0]).contains("spawngruppen.csv"),
			"zuerst die Tabelle: %s" % report["lines"][0])
	# Diff der Tabelle: genau eine Zeile, nur die geänderten Zellen.
	var new_table := FileAccess.get_file_as_string(_table_copy)
	var table_diff := _diff_lines(old_table, new_table)
	check_equal(table_diff.size(), 1, "Tabelle: eine Zeile geändert")
	check_equal(new_table.split("\n")[table_diff[0]],
			"training_woelfe;trainingsgelaende;wolf_jung:3|grauschnauze:1;2;4;4;60;ja;grauschnauze;6;15;0;0;;Rudel, 15 % Chance je Erscheinen auf Grauschnauze",
			"nur gegner, stufe_min, stufe_max, respawn_s")
	check_equal(new_table.split("\n").size(), old_table.split("\n").size(), "gleiche Zeilenzahl")
	# Diff der Szene: transform-Zeile geändert, Radius-Zeile eingefügt.
	var new_scene := FileAccess.get_file_as_string(_scene_copy)
	var old_lines := old_scene.split("\n")
	var new_lines := new_scene.split("\n")
	check_equal(new_lines.size(), old_lines.size() + 1, "Szene: eine Zeile mehr (radius)")
	var header := old_lines.find("[node name=\"Woelfe\" type=\"Marker3D\" parent=\"Enemies\"]")
	check_equal(new_lines[header + 1], "transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 50, 0, -12)", "verschoben")
	check_equal(new_lines[header + 4], "radius = 9.5", "Radius eingefügt")
	for i in old_lines.size():
		if i == header + 1:
			continue
		var j := i if i <= header + 3 else i + 1
		if old_lines[i] != new_lines[j]:
			check(false, "Szene: unerwartete Änderung in Zeile %d" % (i + 1))
			break
	# Neu laden: Stelle, Radius und Werte gelten.
	var scene := ResourceLoader.load(_scene_copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var zone := scene.instantiate()
	var area := zone.get_node(^"Enemies/Woelfe") as EnemySpawnArea
	check_near(area.position.x, 50.0, 0.001, "neu geladen: X")
	check_near(area.position.z, -12.0, 0.001, "neu geladen: Z")
	check_near(area.radius, 9.5, 0.001, "neu geladen: Radius")
	zone.free()
	var data := DataSet.load_all(Data.SCHEMA_DIR, Data.TABLE_DIR, {TABLE: _table_copy})
	check(data.is_valid(), "Kopie besteht die Datenprüfung")
	var row := data.get_row(TABLE, "training_woelfe")
	check_equal(row.get_value("gegner"), {"wolf_jung": 3, "grauschnauze": 1}, "neu geladen: Gegner mit Gewicht")
	check_equal(row.get_value("stufe_min"), 2, "neu geladen: Stufe min")
	check_equal(row.get_value("stufe_max"), 4, "neu geladen: Stufe max")
	check_near(float(row.get_value("respawn_s")), 60.0, 0.001, "neu geladen: Respawn")
	# Rückgängig nach dem Speichern: wieder ungespeichert.
	_mode.undo()
	check(_mode.changes.is_table_dirty(TABLE), "Rückgängig nach dem Speichern: Tabelle wieder ungespeichert")
	_teardown()


func test_rueckgaengig_bis_zum_anfang_ist_sauber() -> void:
	_setup("rueckgaengig")
	var woelfe := _area("Woelfe")
	_edit_woelfe()
	check_near(woelfe.radius, 9.5, 0.001, "Radius gesetzt")
	_mode.undo()
	check(not _mode.changes.has_dirty() or not _mode.changes.is_table_dirty(TABLE), "Zeile zurückgenommen")
	check_equal(_mode.current_row_cells(TABLE, "training_woelfe").get("stufe_max", ""), "3", "Wert zurück")
	_mode.undo()
	check_near(woelfe.radius, 6.0, 0.001, "Radius zurück")
	_mode.undo()
	check(not _mode.changes.has_dirty(), "alles zurückgenommen: sauber")
	check(_mode.get_save_button().disabled, "Speichern ausgegraut")
	_mode.redo()
	_mode.redo()
	_mode.redo()
	check(_mode.changes.is_table_dirty(TABLE) and _mode.changes.is_zone_dirty(_scene_copy), "Wiederholen")
	check(_mode.get_selected() == woelfe, "Wiederholen wählt den Spawner aus")
	_teardown()


func test_pruefung_sperrt_speichern() -> void:
	_setup("pruefung")
	var old_table := FileAccess.get_file_as_string(_table_copy)
	_mode.select_node(_area("Woelfe"))
	# Einzeln gültig, zusammen ungültig: Stufe min größer als max.
	_mode.commit_row(TABLE, "training_woelfe", {"stufe_min": "5"})
	check(not _mode.is_check_ok(), "Prüfung meldet Fehler")
	check(_mode.get_save_button().disabled, "Speichern gesperrt")
	check(_mode.info_text().contains("Prüfung spawngruppen.csv") and _mode.info_text().contains("stufe_min"),
			"Fehler im Infofeld")
	check_equal(_mode.get_check_errors()[0].column, "stufe_min", "Fehler mit Spalte (fürs rote Feld)")
	var report := _mode.save()
	check(not report["ok"] and String(report["lines"][0]).begins_with("Nicht gespeichert"), "nicht gespeichert")
	check_equal(FileAccess.get_file_as_string(_table_copy), old_table, "Datei unverändert")
	_mode.commit_row(TABLE, "training_woelfe", {"stufe_max": "6"})
	check(_mode.is_check_ok(), "behoben: Prüfung ohne Fehler")
	check(not _mode.get_save_button().disabled, "Speichern wieder aktiv")
	# Ungültige Eingabe im Panel sperrt ebenfalls.
	_mode.set_input_errors(1)
	check(_mode.get_save_button().disabled, "ungültige Eingabe: gesperrt")
	check(not _mode.save()["ok"], "ungültige Eingabe: nicht gespeichert")
	_mode.set_input_errors(0)
	check(not _mode.get_save_button().disabled, "Eingabe behoben: aktiv")
	_teardown()


func test_szene_scheitert_csv_wird_zurueckgespielt() -> void:
	_setup("zurueckspielen")
	var old_scene := FileAccess.get_file_as_string(_scene_copy)
	var old_table := FileAccess.get_file_as_string(_table_copy)
	_edit_woelfe()
	# Das Schreiben der Szene scheitert erst nach dem Trockenlauf (z. B. Datei
	# gesperrt), die CSV ist da schon geschrieben.
	var working := _mode.saver
	var failing := FailingSaver.new()
	failing.path_resolver = working.path_resolver
	failing.backup_dir = working.backup_dir
	failing.check_dir = working.check_dir
	failing.editor_layout_path = working.editor_layout_path
	failing.refresh_cache = false
	_mode.saver = failing
	var report := _mode.save()
	check(not report["ok"], "nicht gespeichert")
	check_equal((report["restored"] as Array).size(), 1, "eine Datei zurückgespielt")
	check(Array(report["lines"]).has(BuildMode.RESTORED_LINE % BuildSaver.display_path(_table_copy)),
			"Meldung „Zurückgespielt“: %s" % [report["lines"]])
	check_equal(FileAccess.get_file_as_string(_table_copy), old_table, "CSV wieder wie vorher")
	check_equal(FileAccess.get_file_as_string(_scene_copy), old_scene, "Szene unverändert")
	check(_mode.changes.is_table_dirty(TABLE) and _mode.changes.is_zone_dirty(_scene_copy), "bleibt ungespeichert")
	check(String(report["lines"][0]).contains("Schreiben gescheitert"), "Grund der Szene zuerst")
	# Trockenlauf scheitert (Szene veraltet): nichts wird geschrieben.
	_mode.saver = working
	var g := FileAccess.open(_scene_copy, FileAccess.WRITE)
	g.store_string(old_scene.replace("0, 0, 1, 56, 0, -16)", "0, 0, 1, 30, 0, -16)"))
	g.close()
	var stale := _mode.save()
	check(not stale["ok"], "veraltet: nicht gespeichert")
	check(Array(stale["lines"]).has(BuildMode.NOTHING_WRITTEN), "nichts geschrieben")
	check_equal(FileAccess.get_file_as_string(_table_copy), old_table, "CSV unverändert")
	_teardown()
