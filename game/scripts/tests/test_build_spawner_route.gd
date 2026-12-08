extends TestSuite
## Weltenbauer und Patrouille (#145): Spawnbereiche mit Route (Node3D
## „Route“ mit Wegpunkten, route_modus) im Szenen-Patcher und im Bau-Modus,
## auf Kopien von training.tscn und spawngruppen.csv unter user://.
## - Patcher: Einfügen mit Route (Zeilen, Knotenzahl, Rundlauf-Wert), Löschen
##   samt Route
## - Bau-Modus: Radiusgriff und Kreis aus, Kopieren gesperrt, Verschieben
##   bewegt die Wegpunkte mit, Löschen, Speichern, Rückgängig und erneut
##   Speichern stellt die Route vollständig wieder her
## Die echten Dateien werden nur gelesen (Prüfsumme vorher/nachher).

const TRAINING := "res://scenes/world/zones/training.tscn"
const SPAWN := "res://data/tables/spawngruppen.csv"
const ZONE_DIR := "res://scenes/world/zones"
const TABLE_DIR := "res://data/tables"
const DIR := "user://test_bau_spawner_route"
const SCRIPT := "res://scripts/world/enemy_spawn_area.gd"
const PATROL := "Enemies/Streife"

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


## added-Eintrag: Spawnbereich mit Route aus zwei Wegpunkten.
func _patrol_entry(mode: int) -> Dictionary:
	return {"node_path": PATROL, "type": "Marker3D", "script": SCRIPT,
			"properties": {"spawn_group": &"training_banditen", "radius": 4.0, "route_modus": mode},
			"defaults": {"radius": 6.0, "route_modus": 0},
			"transform": Transform3D(Basis.IDENTITY, Vector3(10, 0, 20)),
			"route": {"name": "Route", "transform": Transform3D.IDENTITY, "points": [
				{"name": "Sued", "transform": Transform3D(Basis.IDENTITY, Vector3(0, 0, 12))},
				{"name": "Nord", "transform": Transform3D(Basis.IDENTITY, Vector3(0, 0, -12))}]}}


func _check_lines(old_text: String, result: Dictionary, what: String) -> void:
	check_equal(SceneTextPatcher.verify_lines(old_text, result["text"], result["changed_lines"],
			result["inserted_lines"], result["removed_lines"]), "", "Zeilenprüfung: %s" % what)


## Kopien unter DIR/sub (Trainingsgelände mit der Streife), Gebiet im Baum,
## Bau-Modus, der in die Kopien schreibt.
func _setup(sub: String) -> void:
	_teardown()
	var dir := DIR.path_join(sub)
	_remove_dir(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	_scene_copy = dir.path_join("training.tscn")
	_table_copy = dir.path_join("spawngruppen.csv")
	var patched := SceneTextPatcher.patch(FileAccess.get_file_as_string(TRAINING), [], [_patrol_entry(1)])
	var f := FileAccess.open(_scene_copy, FileAccess.WRITE)
	f.store_string(patched["text"])
	f.close()
	var t := FileAccess.open(_table_copy, FileAccess.WRITE)
	t.store_buffer(FileAccess.get_file_as_bytes(SPAWN))
	t.close()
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


func _patrol() -> EnemySpawnArea:
	return _zone.get_node_or_null(NodePath(PATROL)) as EnemySpawnArea


# --- Patcher -----------------------------------------------------------------

func test_patcher_einfuegen_mit_route() -> void:
	var text := FileAccess.get_file_as_string(TRAINING)
	var result := SceneTextPatcher.patch(text, [], [_patrol_entry(1)])
	check(result["ok"], "eingefügt: %s" % result["error"])
	var out := String(result["text"])
	check(out.contains("[node name=\"Streife\" type=\"Marker3D\" parent=\"Enemies\"]"), "Bereich")
	check(out.contains("radius = 4.0\nroute_modus = 1\n"), "Rundlauf als Eigenschaft")
	check(out.contains("[node name=\"Route\" type=\"Node3D\" parent=\"Enemies/Streife\"]\n\n"),
			"Route ohne transform-Zeile (Einheitsmatrix)")
	check(out.contains("[node name=\"Sued\" type=\"Marker3D\" parent=\"Enemies/Streife/Route\"]\n"
			+ "transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 12)"), "Wegpunkt Süd")
	check(out.contains("[node name=\"Nord\" type=\"Marker3D\" parent=\"Enemies/Streife/Route\"]"), "Wegpunkt Nord")
	check_equal(result["node_delta"], 4, "Bereich, Route, zwei Wegpunkte")
	check_equal((result["expected_properties"] as Dictionary).get(PATROL, {}).get("route_modus"), 1,
			"Soll-Wert route_modus")
	_check_lines(text, result, "Einfügen")
	# Hin und zurück (Standard): keine route_modus-Zeile.
	var standard := SceneTextPatcher.patch(text, [], [_patrol_entry(0)])
	check(not String(standard["text"]).contains("route_modus"), "Standardwert ohne Zeile")
	# Löschen samt Route und Wegpunkten.
	var removed := SceneTextPatcher.patch(out, [], [], [{"node_path": PATROL}])
	check(removed["ok"], "gelöscht: %s" % removed["error"])
	check_equal(removed["node_delta"], -4, "Bereich samt Route und Wegpunkten")
	check(not String(removed["text"]).contains("Streife"), "nichts bleibt übrig")
	check_equal(String(removed["text"]).replace("\n\n", "\n"), text.replace("\n\n", "\n"),
			"wieder wie vorher (bis auf Leerzeilen)")


func test_patcher_speichern_und_laden() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var copy := DIR.path_join("training_speichern.tscn")
	var f := FileAccess.open(copy, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(TRAINING))
	f.close()
	var saver := BuildSaver.new()
	saver.backup_dir = DIR.path_join("sicherung")
	saver.check_dir = DIR.path_join("pruefung")
	saver.editor_layout_path = ""
	saver.refresh_cache = false
	var result := saver.save_zone(copy, [], [_patrol_entry(1)])
	check(result["ok"], "gespeichert (Prüfungen bestanden): %s" % result["error"])
	var zone := (ResourceLoader.load(copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate()
	var area := zone.get_node_or_null(NodePath(PATROL)) as EnemySpawnArea
	check(area != null and area.has_route(), "neu geladen: Bereich mit Route")
	if area != null:
		check_equal(area.route_modus, EnemySpawnArea.RouteMode.RUNDLAUF, "Rundlauf")
		check_equal(area.get_route_points().size(), 2, "zwei Wegpunkte")
		check_near(area.get_route_points()[1].position.z, -12.0, 0.001, "Wegpunkt Nord")
	zone.free()


# --- Bau-Modus ---------------------------------------------------------------

func test_bau_modus_anzeige_und_kopieren() -> void:
	_setup("anzeige")
	var area := _patrol()
	check(area != null and area.has_route(), "Streife mit Route im Baum")
	if area == null:
		_teardown()
		return
	check(not BuildSelection.has_radius_handle(area), "kein Radiusgriff")
	check(not BuildSelection.can_duplicate(area), "nicht kopierbar")
	check(BuildSelection.can_delete(area), "löschbar")
	_mode.select_node(area)
	check(not _mode.get_overlay().is_radius_handle_visible(), "Griff unsichtbar")
	check_equal(_mode.get_overlay().get_rings_for(area).size(), 2, "ein kleiner Kreis je Wegpunkt")
	check_equal(_mode.get_overlay().get_route_lines_for(area).size(), 2, "Rundlauf: zwei Strecken")
	check(_mode.duplicate_selected() == null, "Strg+D kopiert nicht")
	check(_mode.info_text().contains("Kopieren nur für Bereiche mit Radius, ohne Route."), "Hinweis im Infofeld")
	check(_mode.info_text().contains("Route (2 Wegpunkte, Rundlauf)"), "Form im Infofeld: %s" % _mode.info_text())
	# Verschieben: die Wegpunkte bewegen sich mit, nur die Zeile des Bereichs ändert sich.
	var before := BuildSelection.get_value(area)
	var south := area.get_route_points()[0].global_position
	_mode.commit_value(area, before, BuildChanges.make_value(float(before["x"]) + 5.0, float(before["z"]), before["yaw"]))
	check_near(area.get_route_points()[0].global_position.x, south.x + 5.0, 0.001, "Wegpunkt mitverschoben")
	var old_text := FileAccess.get_file_as_string(_scene_copy)
	var report := _mode.save()
	check(report["ok"], "gespeichert: %s" % [report["lines"]])
	var new_text := FileAccess.get_file_as_string(_scene_copy)
	var diff := 0
	var a := old_text.split("\n")
	var b := new_text.split("\n")
	check_equal(a.size(), b.size(), "gleich viele Zeilen")
	for i in mini(a.size(), b.size()):
		if a[i] != b[i]:
			diff += 1
	check_equal(diff, 1, "nur die transform-Zeile des Bereichs geändert")
	_teardown()


func test_bau_modus_loeschen_speichern_rueckgaengig() -> void:
	_setup("loeschen")
	var area := _patrol()
	_mode.select_node(area)
	check(_mode.delete_selected(), "gelöscht")
	check(_patrol() == null, "Bereich weg")
	var report := _mode.save()
	check(report["ok"], "gespeichert: %s" % [report["lines"]])
	var deleted := FileAccess.get_file_as_string(_scene_copy)
	check(not deleted.contains("Streife") and not deleted.contains("Sued"), "Szene: Bereich samt Route weg")
	# Rückgängig nach dem Speichern: neuer Knoten mit Route und Laufweise.
	_mode.undo()
	var back := _patrol()
	check(back != null and back.has_route(), "zurück mit Route")
	if back != null:
		check_equal(back.route_modus, EnemySpawnArea.RouteMode.RUNDLAUF, "Laufweise zurück")
		check_equal(String(back.get_route_points()[0].name), "Sued", "Wegpunkte in Reihenfolge")
	var added := _mode.changes.get_added(_scene_copy)
	check(added.size() == 1 and not (added[0].get("route", {}) as Dictionary).is_empty(), "get_added reicht die Route durch")
	var again := _mode.save()
	check(again["ok"], "erneut gespeichert: %s" % [again["lines"]])
	var zone := (ResourceLoader.load(_scene_copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate()
	var loaded := zone.get_node_or_null(NodePath(PATROL)) as EnemySpawnArea
	check(loaded != null and loaded.has_route(), "neu geladen: Route vollständig")
	if loaded != null:
		check_equal(loaded.route_modus, EnemySpawnArea.RouteMode.RUNDLAUF, "neu geladen: Rundlauf")
		check_equal(loaded.get_route_points().size(), 2, "neu geladen: zwei Wegpunkte")
		check_near(loaded.get_route_points()[0].position.z, 12.0, 0.001, "neu geladen: Wegpunkt Süd")
		check_near(loaded.position.x, 10.0, 0.001, "neu geladen: Stelle")
	zone.free()
	_teardown()
