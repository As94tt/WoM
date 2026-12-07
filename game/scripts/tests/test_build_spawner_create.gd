extends TestSuite
## Weltenbauer W3b (#139): Spawner anlegen, kopieren und löschen auf Kopien
## von wolfswiese.tscn, training.tscn und spawngruppen.csv unter user://.
## Neue und gelöschte Zeilen in BuildChanges, gemeinsames Speichern von
## Knoten und Zeile, Werkzeug „Spawner“, IDs, Löschen mit und ohne weitere
## Nutzer, Kopieren, Rückgängig. Ende-zu-Ende: in der Südost-Ecke der
## Wolfswiese 4 junge Wölfe Stufe 2–4 mit 60 s Respawn anlegen, speichern,
## neu laden. Die echten Dateien werden nur gelesen (Prüfsumme vorher/nachher).

const WIESE := "res://scenes/world/zones/wolfswiese.tscn"
const TRAINING := "res://scenes/world/zones/training.tscn"
const SPAWN := "res://data/tables/spawngruppen.csv"
const ZONE_DIR := "res://scenes/world/zones"
const TABLE_DIR := "res://data/tables"
const DIR := "user://test_bau_spawner_anlegen"
const TABLE := "spawngruppen"
const SCRIPT := "res://scripts/world/enemy_spawn_area.gd"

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


func _copy_file(source: String, target: String) -> void:
	var f := FileAccess.open(target, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(source))
	f.close()


## Kopien unter DIR/sub, Gebiet (Kopie von source) im Baum, Bau-Modus, der
## in die Kopien schreibt und die echten Daten nicht neu lädt.
func _setup(sub: String, source := WIESE) -> void:
	_teardown()
	var dir := DIR.path_join(sub)
	_remove_dir(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	_scene_copy = dir.path_join(source.get_file())
	_table_copy = dir.path_join("spawngruppen.csv")
	_copy_file(source, _scene_copy)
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


func _row(key: String, gebiet := "wolfswiese") -> Dictionary:
	return {"id": key, "gebiet": gebiet, "gegner": "wolf_jung:1", "stufe_min": "1", "stufe_max": "3", "anzahl": "1",
			"respawn_s": "180", "gemeinsamer_angriff": "nein", "selten_gegner": "", "selten_stufe": "0",
			"selten_chance": "0", "selten_zeit_min_s": "0", "selten_zeit_max_s": "0", "beutetabelle": ""}


# --- BuildChanges: neue und gelöschte Zeilen -----------------------------------------

func test_changes_neue_zeile() -> void:
	var changes := BuildChanges.new()
	changes.add_row(TABLE, "neu", _row("neu"))
	check(changes.is_row_added(TABLE, "neu"), "neu")
	check(changes.is_table_dirty(TABLE), "Tabelle ungespeichert")
	check_equal(changes.get_table_added(TABLE).size(), 1, "eine neue Zeile")
	check_equal(changes.get_table_changes(TABLE).size(), 0, "keine Zellenänderung")
	check_equal(changes.dirty_row_count(), 1, "zählt als Zeile")
	changes.set_row(TABLE, "neu", {"anzahl": "4"})
	check_equal(changes.get_table_added(TABLE)[0]["cells"]["anzahl"], "4", "Werte der neuen Zeile änderbar")
	check_equal(changes.get_table_changes(TABLE).size(), 0, "bleibt eine neue Zeile")
	# Löschen vor dem Speichern: restlos weg.
	changes.remove_row(TABLE, "neu", {})
	check(not changes.has_dirty(), "neue, wieder gelöschte Zeile: nichts ungespeichert")
	check_equal(changes.touched_keys(TABLE).size(), 0, "kein Eintrag mehr")
	# Speichern: danach steht sie in der Datei.
	changes.add_row(TABLE, "neu", _row("neu"))
	changes.mark_table_saved(TABLE)
	check(not changes.has_dirty() and not changes.is_row_added(TABLE, "neu"), "gespeichert: sauber")
	changes.remove_row(TABLE, "neu", {})
	check(changes.is_row_removed(TABLE, "neu"), "nach dem Speichern gelöscht: steht noch in der Datei")
	check_equal(changes.get_table_removed(TABLE)[0]["base"]["id"], "neu", "Basis = gespeicherter Stand")


func test_changes_geloeschte_zeile() -> void:
	var changes := BuildChanges.new()
	var base := _row("alt")
	changes.remove_row(TABLE, "alt", base)
	check(changes.is_row_removed(TABLE, "alt") and changes.is_table_dirty(TABLE), "gelöscht")
	check_equal(changes.get_row(TABLE, "alt"), {}, "keine Zellen")
	check_equal(changes.get_table_removed(TABLE), [{"key": "alt", "base": base}] as Array[Dictionary], "für den Saver")
	# Wiederherstellen (Rückgängig): sauber.
	changes.add_row(TABLE, "alt", base)
	check(not changes.has_dirty(), "wiederhergestellt: sauber")
	changes.remove_row(TABLE, "alt", base)
	changes.mark_table_saved(TABLE)
	check(not changes.has_dirty() and changes.touched_keys(TABLE).is_empty(), "gespeichert: vergessen")
	# Rückgängig nach dem Speichern: jetzt eine neue Zeile.
	changes.add_row(TABLE, "alt", base)
	check(changes.is_row_added(TABLE, "alt"), "nach dem Speichern wiederhergestellt: neu")


func test_changes_neuer_knoten_mit_skript_und_radius() -> void:
	var changes := BuildChanges.new()
	var zone := "res://zone.tscn"
	var entry := {"parent": "Enemies", "name": "WolfJung", "type": "Marker3D", "script": SCRIPT,
			"properties": {"spawn_group": &"wolfswiese_wolf_jung", "radius": 6.0}, "defaults": {"radius": 6.0},
			"transform": Transform3D.IDENTITY}
	changes.note_added(zone, "Enemies/WolfJung", entry)
	entry["properties"]["radius"] = 99.0
	changes.note_property_base(zone, "Enemies/WolfJung", "radius", 6.0, 6.0)
	changes.set_property(zone, "Enemies/WolfJung", "radius", 8.5)
	var added := changes.get_added(zone)
	check_equal(added.size(), 1, "ein neuer Knoten")
	check_equal(added[0]["script"], SCRIPT, "Skript")
	check_near(float(added[0]["properties"]["radius"]), 8.5, 0.001, "Radius eingerechnet (nicht 99: Eintrag kopiert)")
	check(changes.get_property_changes(zone).is_empty(), "kein eigener Eigenschaftsschritt")
	check_equal(changes.dirty_node_count(), 1, "ein Objekt")
	changes.note_removed(zone, "Enemies/WolfJung", {})
	check(not changes.has_dirty(), "wieder entfernt: sauber")


# --- Speichern von Hand angelegter Knoten und Zeilen -----------------------------------

func test_speichern_neue_zeile_und_knoten() -> void:
	_setup("speichern_hand")
	var entry := {"parent": "Enemies", "name": "WolfJung", "type": "Marker3D", "script": SCRIPT,
			"properties": {"spawn_group": &"wolfswiese_wolf_jung", "radius": 6.0}, "defaults": {"radius": 6.0},
			"transform": Transform3D(Basis.IDENTITY, Vector3(180, 0, 70))}
	_mode.changes.add_row(TABLE, "wolfswiese_wolf_jung", _row("wolfswiese_wolf_jung"))
	_mode.changes.note_added(_scene_copy, "Enemies/WolfJung", entry)
	_mode.run_table_check(TABLE)
	check(_mode.is_check_ok(), "Prüfung ohne Fehler: %s" % [_mode.get_check_lines()])
	check(_mode.unsaved_text().contains("1 Objekt, 1 Zeile"), "Infofeld: %s" % _mode.unsaved_text())
	var report := _mode.save()
	check(report["ok"], "gespeichert: %s" % [report["lines"]])
	check(not _mode.changes.has_dirty(), "danach sauber")
	check(FileAccess.get_file_as_string(_table_copy).contains("\nwolfswiese_wolf_jung;wolfswiese;wolf_jung:1;1;3;1;180;nein;;0;0;0;0;;\n"),
			"Zeile in der CSV")
	check(FileAccess.get_file_as_string(_scene_copy).contains("spawn_group = &\"wolfswiese_wolf_jung\""), "Knoten in der Szene")
	# Ungültige neue Zeile sperrt Speichern.
	var bad := _row("wolfswiese_einhorn")
	bad["gegner"] = "einhorn:1"
	_mode.changes.add_row(TABLE, "wolfswiese_einhorn", bad)
	_mode.run_table_check(TABLE)
	check(not _mode.is_check_ok(), "unbekannter Gegner: Prüfung meldet Fehler")
	check(_mode.get_save_button().disabled, "Speichern gesperrt")
	_teardown()
