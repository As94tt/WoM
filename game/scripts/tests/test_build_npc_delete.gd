extends TestSuite
## Weltenbauer W6a-4 (#181): „Eintrag löschen“ im NPC-Panel auf Kopien von
## dorf.tscn, npcs.csv und npc_rollen.csv unter user://. Löschen ohne
## Rückfrage samt aller Rollenzeilen in einem Schritt (auch ungespeicherte),
## Rückgängig/Wiederholen, neuer NPC hinterlässt keine Änderung, Ablehnung
## mit einem Hinweis für alle Gründe (Punkte je Gebiet, Quests,
## Gesprächsseiten), eben gelöschter und ungespeicherter Punkt, Auswahl
## danach, leere Liste, Speichern mit bytegleichen übrigen Zeilen. Die
## echten Gebiets-Szenen und Tabellen werden nur gelesen (Prüfsumme
## vorher/nachher).

const DORF := "res://scenes/world/zones/dorf.tscn"
const ZONE_DIR := "res://scenes/world/zones"
const TABLE_DIR := "res://data/tables"
const DIR := "user://test_bau_npc_loeschen"
const COPIED_TABLES := ["npcs", "npc_rollen"]

var _real_hashes: Dictionary = {}
var _zone: WorldZone = null
var _mode: BuildMode = null
var _scene_copy := ""
var _copies: Dictionary = {}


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


## Kopien von dorf.tscn, npcs.csv und npc_rollen.csv unter DIR/sub,
## Bau-Modus mit den Werkzeugen „Auswahl“ und „NPCs“, der nur in die Kopien
## schreibt und die echten Daten nicht neu lädt.
func _setup(sub: String) -> void:
	_teardown()
	var dir := DIR.path_join(sub)
	_remove_dir(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	_scene_copy = dir.path_join("dorf.tscn")
	_copy_file(DORF, _scene_copy)
	_copies = {}
	for table: String in COPIED_TABLES:
		_copies[table + ".csv"] = dir.path_join(table + ".csv")
		_copy_file(TABLE_DIR.path_join(table + ".csv"), _copies[table + ".csv"])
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
	var copies := _copies
	_mode.table_saver.path_resolver = func(file: String) -> String:
		return copies.get(file.get_file(), DIR.path_join("nicht_erlaubt").path_join(file.get_file()))
	_mode.table_saver.backup_dir = dir.path_join("sicherung")
	_mode.table_saver.check_dir = dir.path_join("pruefung")
	_mode.table_saver.reload_after_save = false
	tree.root.add_child(_mode)
	_mode.register_tool(BuildSelectTool.new())
	_mode.register_tool(BuildNpcTool.new())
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


func _npc_tool() -> BuildNpcTool:
	_mode.select_tool(&"npcs")
	return _mode.get_active_tool() as BuildNpcTool


## Kamera senkrecht über local (Gebietskoordinaten); Bildschirmpunkt dazu.
func _aim(local: Vector3) -> Vector2:
	var target := _zone.global_transform * local
	var camera := _mode.get_camera()
	camera.set_pose(target + Vector3(0, 40, 0.01), 0.0, -PI / 2.0 + 0.01)
	return camera.unproject_position(target)


## Rollen des NPC als [[rolle, reihenfolge, parameter], …].
func _roles(npc_id: String) -> Array:
	var result: Array = []
	for entry in _mode.npc_role_rows(npc_id):
		var cells: Dictionary = entry["cells"]
		result.append([entry["role"], str(cells.get("reihenfolge", "")), str(cells.get("parameter", ""))])
	return result


## Punkt im Startdorf (Kopie) löschen wie mit Entf; ohne Bildwechsel bleibt
## der Knoten bis zum Bildende in der Gruppe (queue_free).
func _delete_point(node: Node3D) -> void:
	_mode.select_node(node)
	check(_mode.delete_selected(), "Punkt %s gelöscht" % node.name)


# --- Löschen ---------------------------------------------------------------------------------

## Neuer, ungespeicherter NPC mit zwei Rollen: Löschen ohne Rückfrage in
## einem Schritt, keine Spur in den Tabellen; Rückgängig stellt NPC und
## Rollen mit reihenfolge her, Wiederholen löscht wieder.
func test_neuer_npc_ohne_spur() -> void:
	_setup("neu")
	var tool := _npc_tool()
	var panel := tool.get_panel()
	var id := tool.create("Test Händlerin", "haendler")
	(panel.get_field("begruessungen") as TableLinesField).enter_text("Willkommen!")
	check(tool.add_role("einfach"), "zweite Rolle")
	var roles := [["haendler", "1", "dorfhaendler"], ["einfach", "2", ""]]
	check_equal(_roles(id), roles, "zwei Rollen")
	check(not panel.get_delete_button().disabled, "„Eintrag löschen“ an")
	check_equal(panel.get_delete_button().text, "Eintrag löschen", "Beschriftung")
	var steps := _mode.history.undo_count()
	panel.get_delete_button().pressed.emit()
	check_equal(_mode.history.undo_count(), steps + 1, "ein Schritt, ohne Rückfrage")
	check_equal(_mode.history.get_undo_name(), "NPC %s löschen" % id, "Name des Schritts")
	check(not _mode.npc_ids().has(id), "NPC weg")
	check(_mode.npc_role_rows(id).is_empty(), "Rollen weg")
	check(not _mode.changes.has_dirty(), "keine Änderung an den Tabellen")
	check(not _mode.changes.is_table_dirty("npcs") and not _mode.changes.is_table_dirty("npc_rollen"),
			"npcs.csv und npc_rollen.csv sauber")
	check_equal(tool.get_npc(), tool.first_npc(), "erster NPC gewählt")
	check(not panel.get_npc_field().get_ids().has(id), "nicht mehr in der Liste")
	check_equal(panel.get_delete_error(), "", "keine Ablehnung")
	# Rückgängig: alles wieder da, der NPC ist wieder gewählt.
	check(_mode.undo(), "Rückgängig")
	check_equal(_roles(id), roles, "Rollen mit reihenfolge wieder da")
	check_equal(_mode.npc_cells(id).get("begruessungen"), "Willkommen!", "Zeile mit Begrüßung wieder da")
	check_equal(tool.get_npc(), id, "wiederhergestellter NPC gewählt")
	check_equal(panel.get_role_ids(), PackedStringArray(["haendler", "einfach"]), "Rollen im Panel")
	check(_mode.redo(), "Wiederholen")
	check(not _mode.npc_ids().has(id) and not _mode.changes.has_dirty(), "wieder gelöscht, keine Spur")
	check(_mode.undo(), "noch einmal Rückgängig")
	# Danach einen anderen NPC wählen: Rückgängig springt nicht zurück.
	tool.choose("haendlerin")
	check(_mode.redo(), "Wiederholen")
	check(_mode.undo(), "Rückgängig")
	check_equal(tool.get_npc(), "haendlerin", "eigene Wahl bleibt")
	_teardown()


## Gespeicherter NPC (kriegerlehrer): Punkt löschen, sofort (ohne
## Bildwechsel) den NPC löschen; Rückgängig stellt die Zeilen mit den
## früheren Zellen her. Speichern schreibt beide Tabellen, alle anderen
## Zeilen bleiben bytegleich, die Daten bleiben gültig.
func test_punkt_loeschen_dann_npc() -> void:
	_setup("gespeichert")
	var old_npcs := FileAccess.get_file_as_string(_copies["npcs.csv"]).split("\n")
	var old_roles := FileAccess.get_file_as_string(_copies["npc_rollen.csv"]).split("\n")
	var tool := _npc_tool()
	var panel := tool.get_panel()
	var id := "kriegerlehrer"
	var npc_cells := _mode.npc_cells(id)
	var role_cells := _mode.current_row_cells(BuildMode.ROLE_TABLE, BuildMode.role_key(id, "lehrer"))
	tool.choose(id)
	check_equal(_mode.npc_point_users(id), {"Startdorf": 1}, "ein Punkt im Startdorf")
	check_equal(_mode.npc_delete_error(id), BuildMode.NPC_DELETE_KEPT % [id, BuildMode.NPC_DELETE_POINTS % "Startdorf (1)"],
			"mit Punkt abgelehnt")
	var point := _zone.get_node(^"Npcs/Kriegerlehrer") as Node3D
	_delete_point(point)
	check(is_instance_valid(point) and point.is_queued_for_deletion(), "Punkt wartet aufs Bildende (queue_free)")
	check(_mode.npc_point_users(id).is_empty(), "eben gelöschter Punkt zählt nicht")
	tool.choose(id)
	var steps := _mode.history.undo_count()
	check(tool.delete_entry(), "sofort danach gelöscht")
	check_equal(_mode.history.undo_count(), steps + 1, "ein Schritt")
	check(_mode.changes.is_row_removed(BuildMode.NPC_TABLE, id), "NPC-Zeile wird gelöscht")
	check(_mode.changes.is_row_removed(BuildMode.ROLE_TABLE, BuildMode.role_key(id, "lehrer")), "Rollenzeile wird gelöscht")
	check(tool.get_npc() != id and tool.get_npc() == tool.first_npc(), "erster NPC gewählt")
	# Rückgängig: Zeilen mit den früheren Zellen, Tabellen wieder sauber.
	check(_mode.undo(), "Rückgängig")
	check_equal(_mode.npc_cells(id), npc_cells, "NPC-Zeile wie vorher")
	check_equal(_mode.current_row_cells(BuildMode.ROLE_TABLE, BuildMode.role_key(id, "lehrer")), role_cells,
			"Rollenzeile wie vorher (mit reihenfolge und Text)")
	check(not _mode.changes.is_table_dirty("npcs") and not _mode.changes.is_table_dirty("npc_rollen"),
			"Tabellen wieder sauber")
	check_equal(tool.get_npc(), id, "wieder gewählt")
	check(_mode.redo(), "Wiederholen")
	# Speichern: Szene und beide Tabellen.
	var report := _mode.save()
	check(report["ok"], "gespeichert: %s" % [report["lines"]])
	check_equal(int(report["saved"]), 3, "Szene und zwei Tabellen")
	var npcs_lines := FileAccess.get_file_as_string(_copies["npcs.csv"]).split("\n")
	var expected_npcs := PackedStringArray()
	for line in old_npcs:
		if not line.begins_with(id + ";"):
			expected_npcs.append(line)
	check_equal(npcs_lines, expected_npcs, "npcs.csv: nur die Zeile weg, übrige bytegleich")
	var roles_lines := FileAccess.get_file_as_string(_copies["npc_rollen.csv"]).split("\n")
	var expected_roles := PackedStringArray()
	for line in old_roles:
		if not line.begins_with(id + ";"):
			expected_roles.append(line)
	check_equal(roles_lines, expected_roles, "npc_rollen.csv: nur die Zeile weg, übrige bytegleich")
	check(not FileAccess.get_file_as_string(_scene_copy).contains("npc_id = &\"%s\"" % id), "Punkt aus der Szene")
	var data := DataSet.load_all(Data.SCHEMA_DIR, Data.TABLE_DIR,
			{"npcs": _copies["npcs.csv"], "npc_rollen": _copies["npc_rollen.csv"]})
	check(data.is_valid(), "Daten gültig: %s" % [data.errors.map(func(e: DataError) -> String: return e.to_text())])
	check(data.get_row("npcs", id) == null, "NPC nicht mehr in den Daten")
	check(panel.get_delete_error() == "", "keine Ablehnung im Panel")
	_teardown()


# --- Ablehnung ------------------------------------------------------------------------------

## Ein Hinweis nennt alle Gründe; der Stand bleibt unverändert.
func test_ablehnung_mit_allen_gruenden() -> void:
	_setup("ablehnung")
	var tool := _npc_tool()
	var panel := tool.get_panel()
	# Schmied: Punkt und Quests.
	tool.choose("schmied")
	var quests := _mode.quest_users_of_npc("schmied")
	check(quests.has("zaehne_fuers_dorf") and quests.has("felle_fuer_den_schmied"), "Quests des Schmieds: %s" % [quests])
	var expected := BuildMode.NPC_DELETE_KEPT % ["schmied", ", ".join([BuildMode.NPC_DELETE_POINTS % "Startdorf (1)",
			BuildMode.NPC_DELETE_QUESTS % ", ".join(quests)])]
	panel.get_delete_button().pressed.emit()
	check_equal(panel.get_delete_error(), expected, "Hinweis im Panel")
	check(_mode.info_text().contains(expected), "Hinweis im Infofeld: %s" % _mode.info_text())
	check_equal(_mode.history.undo_count(), 0, "kein Schritt")
	check(not _mode.changes.has_dirty(), "nichts geändert")
	check_equal(tool.get_npc(), "schmied", "Schmied bleibt gewählt")
	# Dorfbewohnerin: Punkt, Quests und Gesprächsseiten.
	tool.choose("dorfbewohnerin")
	check_equal(panel.get_delete_error(), "", "anderer NPC: Hinweis weg")
	var village_quests := _mode.quest_users_of_npc("dorfbewohnerin")
	check(village_quests.has("wolfsplage"), "Quests der Dorfbewohnerin: %s" % [village_quests])
	check(not tool.delete_entry(), "abgelehnt")
	check_equal(panel.get_delete_error(), BuildMode.NPC_DELETE_KEPT % ["dorfbewohnerin", ", ".join([
			BuildMode.NPC_DELETE_POINTS % "Startdorf (1)", BuildMode.NPC_DELETE_QUESTS % ", ".join(village_quests),
			BuildMode.NPC_DELETE_PAGES])], "alle drei Gründe in einem Hinweis")
	check(panel.get_delete_error().contains("npc_gespraeche.csv"), "Gesprächsseiten genannt")
	check_equal(_mode.history.undo_count(), 0, "kein Schritt")
	check(not _mode.changes.has_dirty(), "nichts geändert")
	check_equal(_mode.npc_delete_error("gibt_es_nicht"), BuildMode.UNKNOWN_NPC % "gibt_es_nicht", "unbekannte ID")
	check(not _mode.delete_npc("gibt_es_nicht"), "unbekannte ID: nichts gelöscht")
	_teardown()


## Ungespeicherte Punkte zählen mit (je Gebiet mit Anzahl); erst ohne Punkt
## geht das Löschen.
func test_ungespeicherte_punkte() -> void:
	_setup("punkte")
	var tool := _npc_tool()
	var panel := tool.get_panel()
	var id := tool.create("Test Zoë")
	(panel.get_field("begruessungen") as TableLinesField).enter_text("Hallo!")
	var a := tool.click(_aim(Vector3(30, 0, 30)))
	var b := tool.click(_aim(Vector3(-30, 0, 30)))
	check(a != null and b != null, "zweimal gesetzt (ungespeichert)")
	check_equal(_mode.npc_point_users(id), {"Startdorf": 2}, "zwei Punkte im Startdorf")
	check(not tool.delete_entry(), "abgelehnt")
	check_equal(panel.get_delete_error(), BuildMode.NPC_DELETE_KEPT % [id, BuildMode.NPC_DELETE_POINTS % "Startdorf (2)"],
			"Hinweis mit Gebiet und Anzahl")
	var steps := _mode.history.undo_count()
	_delete_point(a)
	check_equal(_mode.npc_point_users(id), {"Startdorf": 1}, "noch ein Punkt")
	_delete_point(b)
	tool.choose(id)
	check(tool.delete_entry(), "ohne Punkt gelöscht")
	check_equal(_mode.history.undo_count(), steps + 3, "zwei Punkte und der NPC: drei Schritte")
	check_equal(panel.get_delete_error(), "", "Hinweis weg")
	_teardown()


# --- Leere Liste ----------------------------------------------------------------------------

## Ohne NPC (alle als gelöscht vermerkt): keine Felder, keine Rollen,
## „Eintrag löschen“ aus, ein Klick setzt nichts; kein Fehler im Log.
func test_leere_liste() -> void:
	_setup("leer")
	var tool := _npc_tool()
	var panel := tool.get_panel()
	# Alle Zeilen direkt als gelöscht vermerken (die vorhandenen NPCs haben
	# Punkte, Quests oder Gesprächsseiten und ließen sich nicht löschen).
	for id in _mode.npc_ids():
		_mode.changes.remove_row(BuildMode.NPC_TABLE, id, _mode.data_row_cells(BuildMode.NPC_TABLE, id))
	tool.refresh()
	check(_mode.npc_ids().is_empty(), "keine NPCs")
	check_equal(tool.get_npc(), "", "keiner gewählt")
	check(not panel.is_edit_visible() and not panel.get_scroll().visible, "keine Felder und keine Rollen")
	check(panel.get_role_ids().is_empty() or not panel.get_scroll().visible, "Rollen verborgen")
	check(panel.get_delete_button().disabled, "„Eintrag löschen“ aus")
	check(tool.click(_aim(Vector3(30, 0, 30))) == null, "Klick setzt nichts")
	check(_mode.info_text().contains(BuildMode.NO_NPC), "Hinweis „Kein NPC vorhanden“: %s" % _mode.info_text())
	check_equal(tool.get_info_text(), BuildMode.NO_NPC, "Infozeile des Werkzeugs")
	check(not tool.delete_entry(), "Löschen tut nichts")
	check(_mode.get_overlay().get_npc_preview_text() == "" or not tool.is_armed() or tool.get_target() == null,
			"keine Vorschau")
	_teardown()
