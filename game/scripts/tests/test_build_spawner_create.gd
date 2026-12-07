extends TestSuite
## Weltenbauer W3b (#139): Spawner anlegen, kopieren und löschen auf Kopien
## der Vorlage vorlagen/wolfswiese.tscn (Wolfswiese vor #140, mit Pfosten),
## training.tscn und spawngruppen.csv unter user://.
## Neue und gelöschte Zeilen in BuildChanges, gemeinsames Speichern von
## Knoten und Zeile, Werkzeug „Spawner“, IDs, Löschen mit und ohne weitere
## Nutzer, Kopieren, Rückgängig. Ende-zu-Ende: in der Südost-Ecke der
## Wolfswiese 4 junge Wölfe Stufe 2–4 mit 60 s Respawn anlegen, speichern,
## neu laden. Die echten Dateien werden nur gelesen (Prüfsumme vorher/nachher).

const WIESE := "res://scripts/tests/vorlagen/wolfswiese.tscn"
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


# --- Werkzeug „Spawner“ und Ende-zu-Ende -----------------------------------------------

func _area(name: String) -> EnemySpawnArea:
	return _zone.get_node_or_null(NodePath("Enemies/" + name)) as EnemySpawnArea


func _panel() -> BuildSpawnerPanel:
	return _mode.get_spawner_editor().get_panel()


func _spawn_tool() -> BuildSpawnTool:
	if _mode.get_tool(&"spawner") == null:
		_mode.register_tool(BuildSpawnTool.new())
	_mode.select_tool(&"spawner")
	return _mode.get_active_tool() as BuildSpawnTool


## Kamera senkrecht über local (Gebietskoordinaten); Bildschirmpunkt dazu.
func _aim(local: Vector3) -> Vector2:
	var target := _zone.global_transform * local
	var camera := _mode.get_camera()
	camera.set_pose(target + Vector3(0, 40, 0.01), 0.0, -PI / 2.0 + 0.01)
	return camera.unproject_position(target)


func _key(label: int, ctrl := false) -> InputEventKey:
	var event := InputEventKey.new()
	event.pressed = true
	event.ctrl_pressed = ctrl
	event.keycode = label
	event.physical_keycode = label
	event.key_label = label
	return event


func test_werkzeug_spawner_und_panel() -> void:
	_setup("werkzeug")
	var tool := _spawn_tool()
	check(tool != null, "Werkzeug „Spawner“ gewählt")
	check(_panel().visible and _panel().is_create_mode(), "Panel mit Gegner-Auswahl")
	check(not _panel().is_spawner_visible(), "ohne Auswahl keine Werte")
	check_equal(tool.get_enemy(), BuildSpawnTool.first_enemy(), "zu Beginn der erste Gegner")
	check_equal(_panel().get_enemy_field().get_text(), tool.get_enemy(), "Liste zeigt ihn")
	check(_panel().get_enemy_field().get_ids().has("wolf_jung"), "alle Gegner aus gegner.csv")
	check(_panel().get_create_hint().contains("Klick in die Welt setzt einen Spawner"), "Bedienzeile")
	_panel().get_enemy_field().choose("wolf_jung")
	check_equal(tool.get_enemy(), "wolf_jung", "Wahl in der Liste gilt fürs Werkzeug")
	var screen := _aim(Vector3(180, 0, 70))
	tool.update_mouse(screen)
	check(_mode.get_overlay().is_spawn_preview_visible(), "Kreis unter dem Mauszeiger")
	check(tool.get_info_text().contains("Setzen: ") and tool.get_info_text().contains("Ziel: Wolfswiese"),
			"Infozeile: %s" % tool.get_info_text())
	var area := tool.click(screen)
	check(area != null, "Klick setzt einen Spawner")
	check_equal(_mode.history.undo_count(), 1, "ein Schritt im Verlauf")
	check(_mode.get_selected() == area, "neuer Spawner ausgewählt")
	check(_panel().is_spawner_visible(), "Panel zeigt seine Werte")
	check_equal(_panel().get_field("stufe_max").get_text(), "3", "Stufen vom Gebiet (1–3)")
	check_equal(tool.get_enemy(), "wolf_jung", "Gegner bleibt gewählt")
	# Esc: Setzen aus, Auswahl aufheben, dann Ende.
	check(tool.handle_cancel(), "Esc beendet das Setzen")
	check(not tool.is_armed() and not _mode.get_overlay().is_spawn_preview_visible(), "Kreis weg")
	check(tool.handle_cancel(), "Esc hebt die Auswahl auf")
	check(_mode.get_selected() == null, "keine Auswahl")
	check(not tool.handle_cancel(), "danach beendet Esc den Bau-Modus")
	tool.click(screen)
	check(_mode.get_selected() == area, "Setzen aus: Klick wählt den Spawner aus")
	check_equal(_mode.history.undo_count(), 1, "nichts Neues gesetzt")
	_panel().get_enemy_field().get_option_button().get_popup().index_pressed.emit(
			_panel().get_enemy_field().get_ids().find("wolf_jung"))
	check(tool.is_armed(), "denselben Gegner wählen schaltet das Setzen wieder ein")
	# Außerhalb aller Gebiete: grau, nichts gesetzt.
	var outside := _aim(Vector3(400, 0, 300))
	tool.update_mouse(outside)
	check(tool.get_target_zone() == null, "kein Gebiet")
	check(tool.get_info_text().contains("Außerhalb aller Gebiete"), "Grund im Infofeld")
	check(tool.click(outside) == null, "nichts gesetzt")
	_mode.select_tool(&"auswahl")
	check(not _panel().is_create_mode(), "Gegner-Auswahl nur beim Werkzeug „Spawner“")
	check(_panel().visible, "mit ausgewähltem Spawner bleibt das Panel")
	_mode.clear_selection()
	check(not _panel().visible, "ohne Auswahl und Werkzeug kein Panel")
	_teardown()


func test_ende_zu_ende_woelfe_in_der_wolfswiese() -> void:
	_setup("woelfe")
	var old_scene := FileAccess.get_file_as_string(_scene_copy)
	var old_table := FileAccess.get_file_as_string(_table_copy)
	var tool := _spawn_tool()
	tool.choose("wolf_jung")
	var area := tool.click(_aim(Vector3(180, 0, 70)))
	check(area != null, "Spawner gesetzt")
	if area == null:
		_teardown()
		return
	check_equal(String(area.name), "WolfJung", "Knotenname aus dem Gegner")
	check_equal(BuildSelection.node_path_of(area), "Enemies/WolfJung", "unter Enemies (zur Laufzeit angelegt)")
	check_equal(area.spawn_group, &"wolfswiese_wolf_jung", "ID <gebiet>_<gegner>")
	check_near(area.radius, 6.0, 0.001, "Radius 6")
	check(Vector2(area.global_position.x, area.global_position.z).distance_to(Vector2(180, 70)) < 0.5,
			"an der Stelle unter dem Mauszeiger")
	check(_mode.get_overlay().get_rings_for(area).size() == 1, "Spawnkreis angezeigt")
	var key := "wolfswiese_wolf_jung"
	var cells := _mode.current_row_cells(TABLE, key)
	check_equal([cells["gebiet"], cells["gegner"], cells["stufe_min"], cells["stufe_max"], cells["anzahl"],
			cells["respawn_s"]], ["wolfswiese", "wolf_jung:1", "1", "3", "1", "180"], "Standardwerte der neuen Zeile")
	check(_mode.info_text().contains(BuildSelection.RESTART_HINT), "Hinweis: erst nach Speichern und Neustart")
	# Werte im Panel: 4 Wölfe, Stufe 2–4, Respawn 60.
	var panel := _panel()
	check(panel.get_field("stufe_min").submit("2"), "Stufe min")
	check(panel.get_field("stufe_max").submit("4"), "Stufe max")
	check(panel.get_field("anzahl").submit("4"), "Anzahl")
	check(panel.get_field("respawn_s").submit("60"), "Respawn")
	check_equal(_mode.history.undo_count(), 5, "Setzen plus vier Werte im selben Verlauf")
	check(_mode.is_check_ok(), "Prüfung ohne Fehler: %s" % [_mode.get_check_lines()])
	check(_mode.unsaved_text().contains("Wolfswiese, spawngruppen.csv (1 Objekt, 1 Zeile)"),
			"Infofeld: %s" % _mode.unsaved_text())
	var report := _mode.save()
	check(report["ok"], "gespeichert: %s" % [report["lines"]])
	check(not _mode.changes.has_dirty(), "danach sauber")
	# Diff der Tabelle: genau eine Zeile am Ende dazu.
	var new_table := FileAccess.get_file_as_string(_table_copy)
	check_equal(new_table, old_table + "wolfswiese_wolf_jung;wolfswiese;wolf_jung:1;2;4;4;60;nein;;0;0;0;0;;\n",
			"CSV: nur die neue Zeile hinter der letzten")
	# Diff der Szene: Skript-ext_resource, Enemies und ein Knoten.
	var new_scene := FileAccess.get_file_as_string(_scene_copy)
	var new_lines := new_scene.split("\n")
	var old_lines := old_scene.split("\n")
	var ext := "[ext_resource type=\"Script\" path=\"res://scripts/world/enemy_spawn_area.gd\" id=\"9_enemy_spawn_area\"]"
	check_equal(new_lines[10], ext, "Skript-ext_resource hinter der letzten")
	var transform_line := new_lines[new_lines.size() - 4]
	var parsed := SceneTextPatcher.parse_property_line(transform_line, "transform")
	check(parsed["ok"] and Vector2(parsed["value"]["x"], parsed["value"]["z"]).distance_to(Vector2(180, 70)) < 0.5,
			"Stelle: %s" % transform_line)
	var expected := Array(old_lines.slice(0, 10)) + [ext] + Array(old_lines.slice(10, old_lines.size() - 1)) + [
			"", "[node name=\"Enemies\" type=\"Node3D\" parent=\".\"]", "",
			"[node name=\"WolfJung\" type=\"Marker3D\" parent=\"Enemies\"]", transform_line,
			"script = ExtResource(\"9_enemy_spawn_area\")", "spawn_group = &\"wolfswiese_wolf_jung\"", ""]
	check_equal(Array(new_lines), expected, "Szene: sonst keine Änderung")
	# Neu laden: Zeile und Knoten sind da, die Datenprüfung ist grün.
	var data := DataSet.load_all(Data.SCHEMA_DIR, Data.TABLE_DIR, {TABLE: _table_copy})
	check(data.is_valid(), "Kopie besteht die Datenprüfung")
	var scene := ResourceLoader.load(_scene_copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var zone := scene.instantiate()
	var loaded := zone.get_node_or_null(^"Enemies/WolfJung") as EnemySpawnArea
	check(loaded != null, "neu geladen: Spawnbereich da")
	if loaded != null and data.is_valid():
		check_equal(loaded.spawn_group, &"wolfswiese_wolf_jung", "neu geladen: Gruppe")
		check_near(loaded.radius, 6.0, 0.001, "neu geladen: Radius")
		# Der Spawn-Manager würde dort 4 junge Wölfe der Stufe 2–4 erzeugen,
		# nach dem Tod nach 60 s neu (Daten der Kopie).
		var real: DataSet = Data._data
		Data._data = data
		var manager := EnemySpawnManager.new()
		check_equal(loaded.get_slot_count(), 4, "4 Plätze")
		var slot := EnemySpawnManager.Slot.new()
		slot.area = loaded
		var levels: Dictionary = {}
		var ids: Dictionary = {}
		for i in 200:
			var pick := manager.choose(slot)
			ids[pick[0]] = true
			levels[pick[1]] = true
		check_equal(ids.keys(), [&"wolf_jung"], "nur junge Wölfe")
		var level_list := levels.keys()
		level_list.sort()
		check_equal(level_list, [2, 3, 4], "Stufe 2–4")
		check_near(manager.respawn_delay(slot), 60.0, 0.001, "Respawn 60 s")
		Data._data = real
		manager.free()
	zone.free()
	_teardown()


func test_ids_und_namen_belegt() -> void:
	_setup("ids")
	var first := _mode.place_spawner("wolf_jung", Vector2(150, 70))
	var second := _mode.place_spawner("wolf_jung", Vector2(170, 70))
	check_equal([String(first.name), String(second.name)], ["WolfJung", "WolfJung2"], "Namen mit Zahl")
	check_equal([first.spawn_group, second.spawn_group], [&"wolfswiese_wolf_jung", &"wolfswiese_wolf_jung_2"],
			"IDs mit _2")
	_mode.undo()
	check(_area("WolfJung2") == null, "Rückgängig entfernt den Knoten")
	check(not _mode.changes.touched_keys(TABLE).has("wolfswiese_wolf_jung_2"), "und die neue Zeile restlos")
	var again := _mode.place_spawner("wolf_jung", Vector2(170, 70))
	check_equal(again.spawn_group, &"wolfswiese_wolf_jung_2", "freie ID wieder vergeben")
	# Belegt sind auch IDs aus der Tabelle (wolfswiese_rudel gibt es schon).
	check_equal(_mode.new_spawn_id("wolfswiese_rudel"), "wolfswiese_rudel_2", "ID aus der Tabelle belegt")
	check(_mode.place_spawner("einhorn", Vector2(150, 50)) == null, "unbekannter Gegner: nichts gesetzt")
	check(_mode.place_spawner("wolf_jung", Vector2(400, 300)) == null, "außerhalb aller Gebiete: nichts gesetzt")
	_teardown()


func test_kopieren() -> void:
	_setup("kopieren", TRAINING)
	var old_table := FileAccess.get_file_as_string(_table_copy)
	var woelfe := _area("Woelfe")
	_mode.select_node(woelfe)
	_mode.commit_property(woelfe, "radius", 6.0, 7.5)
	_mode._unhandled_input(_key(KEY_D, true))
	var copy := _area("Woelfe2")
	check(copy != null, "Strg+D kopiert den Spawner")
	if copy == null:
		_teardown()
		return
	check(_mode.get_selected() == copy, "Kopie ausgewählt")
	check_equal(copy.spawn_group, &"training_woelfe_2", "eigene Zeile training_woelfe_2")
	check_near(copy.radius, 7.5, 0.001, "gleicher Radius")
	check(copy.global_position.distance_to(woelfe.global_position) > 1.0, "versetzt")
	var cells := _mode.current_row_cells(TABLE, "training_woelfe_2")
	var source := _mode.current_row_cells(TABLE, "training_woelfe")
	for column: String in source:
		if column != "id":
			check_equal(cells.get(column, "?"), source[column], "Wert %s kopiert" % column)
	# Kopie einer Kopie zählt weiter.
	_mode._unhandled_input(_key(KEY_D, true))
	check(_area("Woelfe3") != null and _area("Woelfe3").spawn_group == &"training_woelfe_3", "Kopie der Kopie: _3")
	_mode.undo()
	check(_area("Woelfe3") == null, "Rückgängig nimmt die zweite Kopie zurück")
	# Feste Punkte (Boss): nicht kopierbar.
	_mode.select_node(_area("Hauptmann"))
	check(_mode.duplicate_selected() == null, "Boss nicht kopiert")
	check(_mode.info_text().contains(BuildMode.NO_COPY_FIXED_POINTS), "Hinweis im Infofeld")
	check(_mode.info_text().contains("löscht"), "Boss ist löschbar")
	var report := _mode.save()
	check(report["ok"], "gespeichert: %s" % [report["lines"]])
	check_equal(FileAccess.get_file_as_string(_table_copy), old_table
			+ "training_woelfe_2;trainingsgelaende;wolf_jung:1;1;3;4;180;ja;grauschnauze;6;15;0;0;;\n",
			"Kopie: eigene Zeile, notiz leer")
	var scene := FileAccess.get_file_as_string(_scene_copy)
	check(scene.contains("[node name=\"Woelfe2\" type=\"Marker3D\" parent=\"Enemies\"]"), "Knoten in der Szene")
	check(scene.contains("spawn_group = &\"training_woelfe_2\"\nradius = 7.5\n"), "mit Radius")
	_teardown()


func test_loeschen_mit_und_ohne_weitere_nutzer() -> void:
	_setup("loeschen", TRAINING)
	var old_scene := FileAccess.get_file_as_string(_scene_copy)
	var old_table := FileAccess.get_file_as_string(_table_copy)
	# Zweiter Bereich derselben Gruppe (wie zwei Rudel einer Gruppe).
	_area("Schuetzen").spawn_group = &"training_banditen"
	_mode.select_node(_area("Banditen"))
	_mode._unhandled_input(_key(KEY_DELETE))
	check(_area("Banditen") == null, "Entf löscht den Spawner")
	check(not _mode.changes.is_row_removed(TABLE, "training_banditen"), "Zeile bleibt (noch ein Bereich)")
	check(_mode.info_text().contains("Gruppe training_banditen bleibt (noch 1 Bereich)."), "Hinweis: %s" % _mode.info_text())
	_mode.undo()
	check(_area("Banditen") != null, "Rückgängig stellt den Knoten her")
	check(not _mode.changes.has_dirty(), "sauber")
	_area("Schuetzen").spawn_group = &"training_schuetzen"
	# Einziger Nutzer: Zeile fällt mit.
	_mode.select_node(_area("Banditen"))
	check(_mode.delete_selected(), "gelöscht")
	check(_mode.changes.is_row_removed(TABLE, "training_banditen"), "Zeile wird gelöscht")
	check_equal(_mode.history.undo_count(), 1, "ein Schritt für Knoten und Zeile")
	_mode.undo()
	check(_area("Banditen") != null and not _mode.changes.has_dirty(), "Rückgängig: Knoten und Zeile zurück, sauber")
	_mode.redo()
	check(_area("Banditen") == null and _mode.changes.is_row_removed(TABLE, "training_banditen"), "Wiederholen")
	# Boss mit festem Punkt: löschbar, Rückgängig stellt den Punkt wieder her.
	_mode.select_node(_area("Hauptmann"))
	check(_mode.delete_selected(), "Boss gelöscht")
	_mode.undo()
	var boss := _area("Hauptmann")
	check(boss != null and boss.get_fixed_points().size() == 1, "Boss mit festem Punkt zurück")
	_mode.redo()
	var report := _mode.save()
	check(report["ok"], "gespeichert: %s" % [report["lines"]])
	var new_table := FileAccess.get_file_as_string(_table_copy)
	check_equal(new_table, old_table.replace("training_banditen;trainingsgelaende;bandit:1;3;5;2;180;ja;;0;0;0;0;;\n", "")
			.replace("training_hauptmann;trainingsgelaende;banditenhauptmann:1;10;10;1;1800;nein;;0;0;0;0;;Boss an festem Punkt, 30 min Respawn\n", ""),
			"CSV: nur die zwei Zeilen fehlen")
	var new_scene := FileAccess.get_file_as_string(_scene_copy)
	check(not new_scene.contains("Banditen\"") and not new_scene.contains("Thron"), "Szene: Knoten samt Punkt weg")
	check(new_scene.contains("8_enemy_spawn"), "Skript-Zeile bleibt (noch benutzt)")
	# Rückgängig nach dem Speichern: der Boss kommt als neuer Knoten samt Punkt
	# und Zeile zurück.
	_mode.undo()
	check(_mode.changes.is_row_added(TABLE, "training_hauptmann"), "Zeile jetzt neu")
	var again := _mode.save()
	check(again["ok"], "erneut gespeichert: %s" % [again["lines"]])
	var scene := ResourceLoader.load(_scene_copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var zone := scene.instantiate()
	var loaded := zone.get_node_or_null(^"Enemies/Hauptmann") as EnemySpawnArea
	check(loaded != null and loaded.get_fixed_points().size() == 1, "neu geladen: Boss mit festem Punkt")
	zone.free()
	check(FileAccess.get_file_as_string(_table_copy).contains("\ntraining_hauptmann;trainingsgelaende;banditenhauptmann:1;10;10;1;1800;nein;;0;0;0;0;;"),
			"Zeile wieder da (am Ende, notiz bleibt leer)")
	check(old_scene != "", "Ausgangsszene gelesen")
	_teardown()


func test_pfosten_halten_die_zeile() -> void:
	_setup("pfosten")
	var area := _mode.place_spawner("wolf_jung", Vector2(180, 70))
	check_equal(_mode.spawn_group_users("wolfswiese_junge_woelfe"), 5, "fünf Pfosten nutzen ihre Gruppe")
	var post := _zone.get_node(^"Placeholders/Spawn") as PlaceholderPost
	post.spawn_group_id = &"wolfswiese_wolf_jung"
	_mode.select_node(area)
	check(_mode.delete_selected(), "gelöscht")
	check(_mode.changes.is_row_added(TABLE, "wolfswiese_wolf_jung"), "Zeile bleibt (Pfosten verweist)")
	check(BuildSelection.can_delete(_area("WolfJung")) == false and _area("WolfJung") == null, "Knoten weg")
	_mode.select_node(post)
	check(not BuildSelection.can_delete(post), "Pfosten bleiben vom Löschen ausgenommen")
	_teardown()
