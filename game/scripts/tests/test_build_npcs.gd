extends TestSuite
## Weltenbauer W6a-1 (#164): NPCs setzen, löschen und kopieren auf einer
## Kopie von dorf.tscn unter user://. Szenen-Patcher mit npc_id (StringName),
## Werkzeug „NPCs“ mit Panel und Vorschau, Setzen (Knoten, Name, npc_id),
## Verlauf, Löschen und Kopieren (gleiche ID), Mehrfachauswahl,
## Namensbeschriftung, Speichern und erneutes Laden. Die echten Gebiets-
## Szenen und Tabellen werden nur gelesen (Prüfsumme vorher/nachher); die
## NPC-Tabellen bleiben unverändert.

const DORF := "res://scenes/world/zones/dorf.tscn"
const ZONE_DIR := "res://scenes/world/zones"
const TABLE_DIR := "res://data/tables"
const DIR := "user://test_bau_npcs"
const SCRIPT := "res://scripts/world/npc_spawn_point.gd"
const NPC_TABLES: Array[String] = ["res://data/tables/npcs.csv", "res://data/tables/npc_rollen.csv",
		"res://data/tables/npc_gespraeche.csv"]

var _real_hashes: Dictionary = {}
var _zone: WorldZone = null
var _mode: BuildMode = null
var _scene_copy := ""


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


## Kopie von dorf.tscn unter DIR/sub im Baum, Bau-Modus mit den Werkzeugen
## „Auswahl“ und „NPCs“, der in die Kopie schreibt.
func _setup(sub: String) -> void:
	_teardown()
	var dir := DIR.path_join(sub)
	_remove_dir(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	_scene_copy = dir.path_join("dorf.tscn")
	var f := FileAccess.open(_scene_copy, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(DORF))
	f.close()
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


func _point(node_name: String) -> NpcSpawnPoint:
	return _zone.get_node_or_null(NodePath("Npcs/" + node_name)) as NpcSpawnPoint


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


func _table_hashes() -> Dictionary:
	var result := {}
	for path in NPC_TABLES:
		result[path] = FileAccess.get_md5(path)
	return result


# --- Szenen-Patcher -------------------------------------------------------------------

func test_patcher_schreibt_npc_punkt() -> void:
	var text := FileAccess.get_file_as_string(DORF)
	var entry := BuildMode.npc_entry("Haendlerin2", &"haendlerin", Transform3D(Basis.IDENTITY, Vector3(5, 0, 3)))
	entry["node_path"] = "Npcs/Haendlerin2"
	var result := SceneTextPatcher.patch(text, [], [entry])
	check_equal(result.get("error", ""), "", "kein Fehler")
	var new_text: String = result["text"]
	check(new_text.contains("[node name=\"Haendlerin2\" type=\"Marker3D\" parent=\"Npcs\"]\n"
			+ "transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 5, 0, 3)\n"
			+ "script = ExtResource(\"11_npc_spawn_point\")\nnpc_id = &\"haendlerin\"\n"),
			"Block mit vorhandener Skript-Id und npc_id als StringName")
	check_equal(new_text.count("npc_spawn_point.gd"), 1, "keine zweite ext_resource-Zeile")
	check_equal(result["added_scripts"]["Npcs/Haendlerin2"], SCRIPT, "Skript geprüft")
	var expected: Variant = result["expected_properties"]["Npcs/Haendlerin2"]["npc_id"]
	check(expected is StringName and expected == &"haendlerin", "Soll-Wert ist StringName")
	check_equal(result["node_delta"], 1, "ein Knoten mehr")
	# Ohne vorhandenes Skript: neue ext_resource-Zeile.
	var bare := text.replace("[ext_resource type=\"Script\" path=\"res://scripts/world/npc_spawn_point.gd\" id=\"11_npc_spawn_point\"]\n", "")
	var cut := bare.find("[node name=\"Dorfbewohnerin\"")
	var cut_end := bare.find("[node name=\"Npc3\"")
	bare = bare.substr(0, cut) + bare.substr(cut_end)
	var second := SceneTextPatcher.patch(bare, [], [entry])
	check_equal(second.get("error", ""), "", "ohne Skript: kein Fehler")
	check((second["text"] as String).contains("path=\"res://scripts/world/npc_spawn_point.gd\""),
			"ext_resource für das Skript angelegt")


# --- Werkzeug „NPCs“ ------------------------------------------------------------------

func test_werkzeug_npcs_und_panel() -> void:
	_setup("werkzeug")
	check(_mode.get_tool(&"npcs") != null and _mode.get_tool(&"npcs").title == "NPCs", "Werkzeug „NPCs“ angemeldet")
	var tool := _npc_tool()
	var panel := tool.get_panel()
	check(panel != null and panel.visible, "NPC-Panel sichtbar")
	check_equal(tool.get_npc(), BuildNpcTool.first_npc(), "zu Beginn der erste NPC")
	check_equal(panel.get_npc_field().get_text(), tool.get_npc(), "Liste zeigt ihn")
	var ids := panel.get_npc_field().get_ids()
	for row: TableRow in Data.rows("npcs"):
		check(ids.has(row.id()), "Liste enthält %s" % row.id())
	check_equal(ids.size(), Data.rows("npcs").size(), "nur NPCs aus npcs.csv, kein „–“")
	var sorted := ids.duplicate()
	sorted.sort()
	check_equal(ids, sorted, "nach ID sortiert")
	check(panel.get_npc_field().get_option_button().get_item_text(ids.find("haendlerin")) == "Marta Kesselbach (haendlerin)",
			"Eintrag „Name (id)“")
	check(panel.get_controls_hint().begins_with("Klick setzt einen NPC · ")
			and panel.get_controls_hint().ends_with(" kopiert · Esc: Setzen beenden"), "Bedienzeile: %s" % panel.get_controls_hint())
	panel.get_npc_field().choose("haendlerin")
	check_equal(tool.get_npc(), "haendlerin", "Wahl in der Liste gilt fürs Werkzeug")
	var screen := _aim(Vector3(30, 0, 30))
	tool.update_mouse(screen)
	var overlay := _mode.get_overlay()
	check(overlay.is_npc_preview_visible(), "Markierung unter dem Mauszeiger")
	check_equal(overlay.get_npc_preview_text(), "Marta Kesselbach (haendlerin)", "Vorschau beschriftet")
	check(tool.get_info_text() == "Setzen: Marta Kesselbach (haendlerin) · Ziel: Startdorf", "Infozeile: %s" % tool.get_info_text())
	var point := tool.click(screen)
	check(point != null, "Klick setzt einen NPC")
	if point == null:
		_teardown()
		return
	check_equal(String(point.name), "Haendlerin2", "Name: ID in PascalCase, Nummer bei Doppelten")
	check(point.get_parent() == _zone.get_node(^"Npcs"), "unter Npcs")
	check_equal(point.npc_id, &"haendlerin", "npc_id")
	check(point.get_script() != null and (point.get_script() as Script).resource_path == SCRIPT, "Skript npc_spawn_point.gd")
	check(Vector2(point.global_position.x, point.global_position.z).distance_to(Vector2(30, 30)) < 0.2, "an der Stelle")
	check_near(BuildSelection.yaw_of(point.transform.basis), 0.0, 0.001, "Blickrichtung -Z")
	check_equal(_mode.history.undo_count(), 1, "ein Schritt im Verlauf")
	check(_mode.get_selected() == point, "neuer Punkt ausgewählt")
	check(_mode.info_text().contains(BuildSelection.RESTART_HINT), "Hinweis auf Neustart")
	check(_mode.info_text().contains("NPC: Marta Kesselbach (haendlerin)"), "Auswahlzeile nennt den NPC")
	# Esc: Setzen aus, Auswahl aufheben, dann Ende.
	check(tool.handle_cancel(), "Esc beendet das Setzen")
	check(not tool.is_armed() and not overlay.is_npc_preview_visible(), "Markierung weg")
	check(tool.handle_cancel(), "Esc hebt die Auswahl auf")
	check(_mode.get_selected() == null, "keine Auswahl")
	check(not tool.handle_cancel(), "danach beendet Esc den Bau-Modus")
	tool.click(_aim(Vector3(30, 0, 30)))
	check(_mode.get_selected() == point, "Setzen aus: Klick wählt den Punkt aus")
	check_equal(_mode.history.undo_count(), 1, "nichts Neues gesetzt")
	panel.get_npc_field().get_option_button().get_popup().index_pressed.emit(ids.find("haendlerin"))
	check(tool.is_armed(), "denselben NPC wählen schaltet das Setzen wieder ein")
	# Außerhalb aller Gebiete: grau, nichts gesetzt.
	var outside := _aim(Vector3(300, 0, 300))
	tool.update_mouse(outside)
	check(tool.get_target_zone() == null, "kein Gebiet")
	check(tool.get_info_text().contains("Außerhalb aller Gebiete"), "Grund im Infofeld")
	check(tool.click(outside) == null, "nichts gesetzt")
	check_equal(_mode.history.undo_count(), 1, "Verlauf unverändert")
	# Unbekannte ID: Hinweis, nichts gesetzt.
	check(_mode.place_npc("gibt_es_nicht", Vector2(10, 10)) == null, "unbekannter NPC: nichts gesetzt")
	check(_mode.info_text().contains(BuildMode.UNKNOWN_NPC % "gibt_es_nicht"), "Hinweis bei unbekannter ID")
	_mode.select_tool(&"auswahl")
	check(not panel.visible, "Panel nur mit dem Werkzeug „NPCs“")
	check(not overlay.is_npc_preview_visible(), "keine Vorschau im Werkzeug „Auswahl“")
	_teardown()


func test_mehrfach_setzen_verlauf() -> void:
	_setup("mehrfach")
	var tool := _npc_tool()
	tool.choose("haendlerin")
	var a := tool.click(_aim(Vector3(30, 0, 30)))
	var b := tool.click(_aim(Vector3(40, 0, 30)))
	check(a != null and b != null, "zweimal gesetzt")
	check_equal([String(a.name), String(b.name)], ["Haendlerin2", "Haendlerin3"], "eindeutige Knotennamen")
	check_equal(_mode.history.undo_count(), 2, "zwei Schritte")
	check(_mode.undo(), "Rückgängig")
	check(_point("Haendlerin3") == null, "zweiter Punkt weg")
	check(_mode.redo(), "Wiederholen")
	var again := _point("Haendlerin3")
	check(again != null and again.npc_id == &"haendlerin", "wieder da, gleiche npc_id")
	check(_mode.get_overlay().get_marker_for(again) != null, "Markierung wieder da")
	_mode.undo()
	_mode.undo()
	check(not _mode.changes.has_dirty(), "alles zurückgenommen: nichts ungespeichert")
	_teardown()


# --- Löschen und Kopieren -------------------------------------------------------------

func test_loeschen_und_kopieren() -> void:
	_setup("loeschen_kopieren")
	var hashes := _table_hashes()
	var schmied := _point("Schmied")
	_mode.select_node(schmied)
	check(BuildSelection.can_delete(schmied) and BuildSelection.can_duplicate(schmied), "NPC-Punkt löschbar und kopierbar")
	check(_mode.info_text().contains("löscht") and _mode.info_text().contains("kopiert"), "Tasten im Infofeld")
	check(not BuildSelection.can_scale(schmied), "nicht skalierbar")
	# Kopieren: gleiche ID, Drehung übernommen, versetzt.
	_mode._unhandled_input(_key(KEY_D, true))
	var copy := _point("Schmied2")
	check(copy != null, "Strg+D kopiert den Punkt")
	if copy == null:
		_teardown()
		return
	check_equal(copy.npc_id, &"schmied", "gleiche npc_id (Verweis)")
	check(_mode.get_selected() == copy, "Kopie ausgewählt")
	check_near(BuildSelection.yaw_of(copy.transform.basis), BuildSelection.yaw_of(schmied.transform.basis), 0.001,
			"Drehung übernommen")
	check(copy.global_position.distance_to(schmied.global_position) > 1.0, "versetzt")
	check_equal(_mode.history.get_undo_name(), "Schmied kopieren", "Name des Schritts")
	# Löschen: ein Schritt, Rückgängig/Wiederholen.
	_mode.select_node(schmied)
	_mode._unhandled_input(_key(KEY_DELETE))
	check(_point("Schmied") == null, "Entf löscht den Punkt")
	check_equal(_mode.history.get_undo_name(), "Schmied löschen", "Name des Schritts")
	_mode.undo()
	var back := _point("Schmied")
	check(back != null and back.npc_id == &"schmied", "Rückgängig: wieder da mit npc_id")
	check(back != null and back.global_position.distance_to(Vector3(0, 0, -20)) < 0.01, "an alter Stelle")
	_mode.redo()
	check(_point("Schmied") == null, "Wiederholen: wieder gelöscht")
	check(Data.npc(&"schmied") != null, "Eintrag in npcs.csv bleibt")
	check_equal(_table_hashes(), hashes, "NPC-Tabellen unverändert")
	check_equal(_mode.changes.dirty_row_count(), 0, "keine Tabellenänderung")
	_teardown()


func test_mehrfachauswahl() -> void:
	_setup("gruppe")
	var dorf := _point("Dorfbewohnerin")
	var haendlerin := _point("Haendlerin")
	var teleport := _zone.get_node(^"Points/Teleport") as Node3D
	_mode.select_nodes([dorf, haendlerin, teleport] as Array[Node3D], dorf)
	var copy := _mode.duplicate_selected()
	check(copy != null and String(copy.name) == "Dorfbewohnerin2", "Gruppe kopiert (Anker-Kopie)")
	check(_point("Haendlerin2") != null and _point("Haendlerin2").npc_id == &"haendlerin", "zweite Kopie mit gleicher ID")
	check(_mode.info_text().contains("1 von 3 nicht kopiert"), "Punkt nicht kopiert: %s" % _mode.info_text())
	_mode.undo()
	check(_point("Dorfbewohnerin2") == null and _point("Haendlerin2") == null, "Rückgängig nimmt beide Kopien zurück")
	_mode.select_nodes([dorf, haendlerin, teleport] as Array[Node3D], dorf)
	check(_mode.delete_selected(), "Entf löscht die Gruppe")
	check(_point("Dorfbewohnerin") == null and _point("Haendlerin") == null, "beide NPC-Punkte gelöscht")
	check(is_instance_valid(teleport) and teleport.is_inside_tree(), "Teleport bleibt")
	check_equal(_mode.history.get_undo_name(), "2 Objekte löschen", "ein Gruppenschritt")
	_mode.undo()
	check(_point("Dorfbewohnerin") != null and _point("Haendlerin") != null, "Rückgängig: beide wieder da")
	_teardown()


# --- Beschriftung -----------------------------------------------------------------------

func test_namensbeschriftung() -> void:
	_setup("beschriftung")
	var overlay := _mode.get_overlay()
	var haendlerin := _point("Haendlerin")
	check_equal(overlay.get_marker_text(haendlerin), "Marta Kesselbach (haendlerin)", "Markierung „Name (id)“")
	check_equal(overlay.get_marker_text(_zone.get_node(^"Points/Teleport") as Node3D), "Teleport",
			"andere Punkte: Knotenname")
	var point := _mode.place_npc("schmied", Vector2(25, 25))
	check_equal(overlay.get_marker_text(point), "Gerd Eisenhauer (schmied)", "neuer Punkt sofort beschriftet")
	_mode.select_node(point)
	var copy := _mode.duplicate_selected()
	check_equal(overlay.get_marker_text(copy), "Gerd Eisenhauer (schmied)", "Kopie beschriftet")
	# Unbekannte ID (z. B. Eintrag entfernt): „? id“ nach dem Auffrischen.
	haendlerin.npc_id = &"verschwunden"
	_mode.row_applied.emit("npcs", "verschwunden")
	check_equal(overlay.get_marker_text(haendlerin), "? verschwunden", "unbekannte ID: „? id“")
	check_equal(BuildSelection.npc_label(&"haendlerin"), "Marta Kesselbach (haendlerin)", "npc_label")
	_teardown()


# --- Ende-zu-Ende ----------------------------------------------------------------------

## Fertig-wenn (W6a-1): Marta Kesselbach zweimal setzen, eine kopieren, den
## Schmied löschen, speichern; die Szene neu laden: Punkte stehen, Schmied
## fehlt, die Tabellen sind unverändert.
func test_ende_zu_ende_speichern_und_laden() -> void:
	_setup("ende_zu_ende")
	var hashes := _table_hashes()
	var old_text := FileAccess.get_file_as_string(_scene_copy)
	var tool := _npc_tool()
	tool.choose("haendlerin")
	var first := tool.click(_aim(Vector3(30, 0, 30)))
	var second := tool.click(_aim(Vector3(-30, 0, 30)))
	check(first != null and second != null, "zweimal gesetzt")
	_mode.select_node(second)
	var copy := _mode.duplicate_selected()
	check(copy != null and copy.npc_id == &"haendlerin", "kopiert")
	_mode.select_node(_point("Schmied"))
	check(_mode.delete_selected(), "Schmied gelöscht")
	check(_mode.unsaved_text().contains("Startdorf"), "ungespeichert: %s" % _mode.unsaved_text())
	var expected := {}
	for node: NpcSpawnPoint in [first, second, copy]:
		expected[String(node.name)] = Vector2(node.position.x, node.position.z)
	var report := _mode.save()
	check(report["ok"], "gespeichert: %s" % [report["lines"]])
	check(not _mode.changes.has_dirty(), "danach sauber")
	var text := FileAccess.get_file_as_string(_scene_copy)
	check(not text.contains("[node name=\"Schmied\""), "Schmied-Block entfernt")
	check(text.contains("npc_id = &\"schmied\"") == false, "kein Punkt mit schmied mehr")
	check_equal(text.count("npc_spawn_point.gd"), 1, "Skript bleibt einmal eingebunden")
	check(old_text.split("\n").size() > 0 and text != old_text, "Datei geändert")
	check_equal(_table_hashes(), hashes, "npcs.csv, npc_rollen.csv, npc_gespraeche.csv unverändert")
	# Neu laden.
	var scene := ResourceLoader.load(_scene_copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var zone := scene.instantiate() as WorldZone
	var ids := {}
	for child in zone.get_node(^"Npcs").get_children():
		if child is NpcSpawnPoint:
			ids[String(child.name)] = (child as NpcSpawnPoint).npc_id
	check(not ids.has("Schmied"), "Schmied fehlt nach dem Laden")
	for node_name: String in expected:
		check_equal(ids.get(node_name, &""), &"haendlerin", "%s mit npc_id haendlerin" % node_name)
		var loaded := zone.get_node_or_null(NodePath("Npcs/" + node_name)) as Node3D
		if loaded != null:
			check(Vector2(loaded.position.x, loaded.position.z).distance_to(expected[node_name]) < 0.01,
					"%s an der gesetzten Stelle" % node_name)
	for kept: String in ["Dorfbewohnerin", "Haendlerin", "Magierlehrerin", "Kriegerlehrer"]:
		check(ids.has(kept), "%s bleibt" % kept)
	zone.free()
	_teardown()
