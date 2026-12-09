extends TestSuite
## Weltenbauer W6a-3 (#179): NPC-Rollen im Bau-Modus auf Kopien von
## dorf.tscn, npcs.csv und npc_rollen.csv unter user://. Rollen hinzufügen
## (Parameter vorbelegt, höchstens eine Zeile je Rolle), Parameter und
## Ablehnungstext ändern (Fehler am Feld), Früher/Später (auch bei gleichen
## Werten), Entfernen (Sperre für questgeber, Hinweis bei einfach mit
## Gesprächsseiten), Lage des Panels unter der Werkzeugleiste, Speichern
## von npcs.csv, npc_rollen.csv und der Szene in einem Vorgang (bytegleiche
## übrige Zeilen) und der neue NPC im Spiel (Dialog, Handel). Die echten
## Gebiets-Szenen und Tabellen werden nur gelesen (Prüfsumme vorher/nachher).

const DORF := "res://scenes/world/zones/dorf.tscn"
const ZONE_DIR := "res://scenes/world/zones"
const TABLE_DIR := "res://data/tables"
const DIR := "user://test_bau_npc_rollen"
const COPIED_TABLES := ["npcs", "npc_rollen"]
const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const DIALOG_SCENE := preload("res://scenes/ui/hud/npc_dialog.tscn")


## Speichern der Szene scheitert nach dem Trockenlauf.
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


## Neuen NPC mit Begrüßung anlegen; seine ID. Seit #181 bringt die Vorlage
## „Normaler NPC“ die Rolle „einfach“ mit; sie wird hier wieder entfernt,
## damit die Tests wie in W6a-3 mit einem NPC ohne Rolle beginnen.
func _create(tool: BuildNpcTool, name_text: String) -> String:
	var id := tool.create(name_text)
	tool.remove_role("einfach")
	(tool.get_panel().get_field("begruessungen") as TableLinesField).enter_text("Willkommen, {name}!")
	return id


## Rollen des NPC als [[rolle, reihenfolge], …] in Anzeigereihenfolge.
func _roles(npc_id: String) -> Array:
	var result: Array = []
	for entry in _mode.npc_role_rows(npc_id):
		result.append([entry["role"], str(entry["cells"].get("reihenfolge", ""))])
	return result


# --- Hinzufügen ---------------------------------------------------------------------------

func test_rollen_hinzufuegen() -> void:
	_setup("hinzufuegen")
	var tool := _npc_tool()
	var panel := tool.get_panel()
	var id := _create(tool, "Test Händlerin")
	check(panel.get_role_ids().is_empty(), "neuer NPC ohne Rolle")
	check_equal(panel.get_role_hint(), BuildNpcPanel.NO_ROLE_HINT, "Hinweis ohne Rolle")
	check_equal(panel.get_add_roles(), PackedStringArray(["einfach", "questgeber", "haendler", "lehrer"]),
			"alle Rollen zur Auswahl")
	check(panel.select_add_role("haendler"), "Händler gewählt")
	var steps := _mode.history.undo_count()
	panel.get_add_button().pressed.emit()
	check_equal(_mode.history.undo_count(), steps + 1, "ein Schritt")
	check_equal(_mode.history.get_undo_name(), "%s: Rolle haendler hinzufügen" % id, "Name des Schritts")
	var merchants := _mode.npc_role_options("haendler")
	check_equal(merchants[0]["id"], "dorfhaendler", "kleinste Händler-ID")
	var cells := _mode.current_row_cells(BuildMode.ROLE_TABLE, BuildMode.role_key(id, "haendler"))
	check_equal(cells.get("parameter"), "dorfhaendler", "Händler-ID vorbelegt")
	check_equal(cells.get("reihenfolge"), "1", "reihenfolge 1")
	check(_mode.is_check_ok(), "ungespeicherter NPC mit Rolle: Prüfung ok (%s)" % [_mode.get_check_lines()])
	check(not _mode.info_text().contains("hat keine Rolle"), "Warnung „keine Rolle“ entfällt")
	check(tool.add_role("einfach"), "Gespräch hinzugefügt")
	check_equal(_roles(id), [["haendler", "1"], ["einfach", "2"]], "Reihenfolge 1 und 2")
	check_equal(panel.get_role_ids(), PackedStringArray(["haendler", "einfach"]), "zwei Blöcke")
	check_equal(panel.get_role_title("haendler"), "1. Händler (Hauptrolle)", "Hauptrolle markiert")
	check_equal(panel.get_role_title("einfach"), "2. Gespräch", "zweite Rolle")
	check_equal(panel.get_add_roles(), PackedStringArray(["questgeber", "lehrer"]), "vorhandene nicht mehr in der Liste")
	check(panel.get_role_hint() == "", "kein Hinweis mehr")
	check(panel.get_role_parameter("haendler") != null and panel.get_role_parameter("einfach") == null,
			"Parameter nur beim Händler")
	check_equal(panel.get_role_parameter("haendler").get_label_text(), "Händler-ID *", "Beschriftung")
	# Höchstens eine Zeile je Rolle.
	steps = _mode.history.undo_count()
	check(not tool.add_role("haendler"), "zweite Händler-Rolle abgelehnt")
	check_equal(panel.get_role_error(), BuildMode.ROLE_EXISTS % [id, "haendler"], "Grund im Panel")
	check_equal(_mode.history.undo_count(), steps, "kein Schritt")
	check(not _mode.add_npc_role(id, "gibt_es_nicht"), "unbekannte Rolle abgelehnt")
	# Rückgängig und Wiederholen.
	check(_mode.undo(), "Rückgängig")
	check_equal(_roles(id), [["haendler", "1"]], "Gespräch zurückgenommen")
	check_equal(panel.get_role_ids(), PackedStringArray(["haendler"]), "Panel frisch")
	check(_mode.redo(), "Wiederholen")
	check_equal(_roles(id), [["haendler", "1"], ["einfach", "2"]], "wieder da")
	_teardown()


func test_parameter_und_ablehnungstext() -> void:
	_setup("parameter")
	var tool := _npc_tool()
	var panel := tool.get_panel()
	var id := _create(tool, "Test Lehrer")
	tool.add_role("lehrer")
	var classes := GameData.get_classes()
	var key := BuildMode.role_key(id, "lehrer")
	check_equal(_mode.current_row_cells(BuildMode.ROLE_TABLE, key).get("parameter"), String(classes[0].id), "erste Klasse vorbelegt")
	var choice := panel.get_role_parameter("lehrer")
	var class_ids := PackedStringArray()
	for class_data in classes:
		class_ids.append(String(class_data.id))
	check_equal(choice.get_ids(), class_ids, "alle Klassen zur Auswahl")
	check_equal(choice.get_label_text(), "Klasse *", "Beschriftung")
	# Ablehnungstext optional: leer zeigt den Hinweis, kein Fehler.
	var text := panel.get_role_text("lehrer")
	check(text != null and text.get_label_text() == BuildNpcPanel.TEXT_LABEL, "Feld „Ablehnungstext“")
	check(panel.is_role_text_hint_visible("lehrer"), "Hinweis Standardtext")
	check(_mode.is_check_ok() and not text.is_marked_invalid(), "leer ist kein Fehler")
	# Klasse wechseln: ein Schritt.
	var other := String(classes[classes.size() - 1].id)
	var steps := _mode.history.undo_count()
	check(choice.choose(other), "Klasse gewählt")
	check_equal(_mode.history.undo_count(), steps + 1, "ein Schritt")
	check_equal(_mode.history.get_undo_name(), "npc_rollen: %s ändern" % key, "Name des Schritts")
	check_equal(_mode.current_row_cells(BuildMode.ROLE_TABLE, key).get("parameter"), other, "Klasse übernommen")
	# Ablehnungstext eintragen.
	check(text.enter_text("Nur für {klasse}, {name}."), "Text übernommen")
	check_equal(_mode.current_row_cells(BuildMode.ROLE_TABLE, key).get("text"), "Nur für {klasse}, {name}.", "Text in der Zeile")
	check(not panel.is_role_text_hint_visible("lehrer"), "Hinweis weg")
	check(_mode.undo(), "Rückgängig")
	check(panel.is_role_text_hint_visible("lehrer") and text.get_text() == "", "Text zurückgenommen")
	# Fehler der Prüfung am Feld: unbekannter Händler.
	tool.add_role("haendler")
	var merchant_key := BuildMode.role_key(id, "haendler")
	check_equal(panel.get_role_parameter("haendler").get_ids(), PackedStringArray(_mode.npc_role_options("haendler").map(
			func(o: Dictionary) -> String: return o["id"])), "Händler-IDs aus haendler.csv")
	_mode.commit_row(BuildMode.ROLE_TABLE, merchant_key, {"parameter": "gibt_es_nicht"})
	var field := panel.get_role_parameter("haendler")
	check(not _mode.is_check_ok(), "Prüfung meldet den Fehler")
	check(field.is_marked_invalid() and field.get_error_text().contains("gibt_es_nicht"), "Fehler am Feld: %s" % field.get_error_text())
	check(field.get_ids().has("gibt_es_nicht"), "fehlender Wert bleibt sichtbar")
	check(_mode.get_save_button().disabled, "Speichern gesperrt")
	check(field.choose("dorfhaendler"), "gültige ID gewählt")
	check(_mode.is_check_ok() and not field.is_marked_invalid(), "wieder gültig")
	_teardown()


# --- Früher/Später -------------------------------------------------------------------------

func test_frueher_spaeter() -> void:
	_setup("reihenfolge")
	var tool := _npc_tool()
	var panel := tool.get_panel()
	var id := _create(tool, "Test Zoë")
	for role in ["einfach", "haendler", "lehrer"]:
		tool.add_role(role)
	check_equal(_roles(id), [["einfach", "1"], ["haendler", "2"], ["lehrer", "3"]], "1, 2, 3")
	check(panel.get_role_button("einfach", "earlier").disabled, "erste Rolle: „Früher“ aus")
	check(panel.get_role_button("lehrer", "later").disabled, "letzte Rolle: „Später“ aus")
	check(not panel.get_role_button("haendler", "earlier").disabled and not panel.get_role_button("haendler", "later").disabled,
			"mittlere Rolle: beide an")
	var steps := _mode.history.undo_count()
	panel.get_role_button("lehrer", "earlier").pressed.emit()
	check_equal(_roles(id), [["einfach", "1"], ["lehrer", "2"], ["haendler", "3"]], "Lehrer früher: Werte getauscht")
	check_equal(_mode.history.undo_count(), steps + 1, "ein Schritt")
	check_equal(_mode.history.get_undo_name(), "%s: Rolle lehrer früher" % id, "Name des Schritts")
	check_equal(panel.get_role_ids(), PackedStringArray(["einfach", "lehrer", "haendler"]), "Panel in neuer Reihenfolge")
	check(tool.move_role("lehrer", -1), "Lehrer an die Spitze")
	check_equal(panel.get_role_title("lehrer"), "1. Lehrer (Hauptrolle)", "neue Hauptrolle")
	check(not tool.move_role("lehrer", -1), "erste Rolle: „Früher“ tut nichts")
	check(not tool.move_role("haendler", 1), "letzte Rolle: „Später“ tut nichts")
	_mode.undo()
	_mode.undo()
	check_equal(_roles(id), [["einfach", "1"], ["haendler", "2"], ["lehrer", "3"]], "Rückgängig: wie vorher")
	# Gleiche Werte: erst 1…n nummerieren, dann tauschen (ein Schritt).
	for role in ["haendler", "lehrer"]:
		_mode.commit_row(BuildMode.ROLE_TABLE, BuildMode.role_key(id, role), {"reihenfolge": "1"})
	check_equal(_roles(id), [["einfach", "1"], ["haendler", "1"], ["lehrer", "1"]], "alle gleich (Tabellenreihenfolge)")
	steps = _mode.history.undo_count()
	check(tool.move_role("haendler", 1), "Händler später")
	check_equal(_roles(id), [["einfach", "1"], ["lehrer", "2"], ["haendler", "3"]], "nummeriert und getauscht")
	check_equal(_mode.history.undo_count(), steps + 1, "ein Schritt")
	_mode.undo()
	check_equal(_roles(id), [["einfach", "1"], ["haendler", "1"], ["lehrer", "1"]], "Rückgängig: alle wieder 1")
	_mode.redo()
	# Entfernen lässt Lücken; neue Rolle = höchste + 1.
	check(tool.remove_role("lehrer"), "Lehrer entfernt")
	check_equal(_roles(id), [["einfach", "1"], ["haendler", "3"]], "Lücke bleibt")
	check(tool.add_role("questgeber"), "Questgeber hinzugefügt")
	check_equal(_roles(id), [["einfach", "1"], ["haendler", "3"], ["questgeber", "4"]], "höchste + 1")
	_teardown()


# --- Entfernen ----------------------------------------------------------------------------

func test_questgeber_bleibt() -> void:
	_setup("questgeber")
	var tool := _npc_tool()
	var panel := tool.get_panel()
	tool.choose("schmied")
	check_equal(panel.get_role_ids(), PackedStringArray(["questgeber"]), "Schmied: Questgeber")
	var steps := _mode.history.undo_count()
	panel.get_role_button("questgeber", "remove").pressed.emit()
	check_equal(_mode.history.undo_count(), steps, "kein Schritt")
	check(not _mode.changes.has_dirty(), "nichts geändert")
	var quests := _mode.quest_users_of_npc("schmied")
	check(quests.has("zaehne_fuers_dorf"), "Quest nennt den Schmied: %s" % [quests])
	check_equal(panel.get_role_error(), BuildMode.ROLE_QUEST_KEPT % ", ".join(quests), "Grund mit Quest-IDs im Panel")
	check(panel.get_role_error().contains("zaehne_fuers_dorf"), "Quest-ID genannt")
	tool.choose("dorfbewohnerin")
	check_equal(panel.get_role_error(), "", "anderer NPC: Meldung weg")
	check(not tool.remove_role("questgeber"), "Dorfbewohnerin: Questgeber bleibt")
	check(panel.get_role_error().contains("wolfsplage"), "Quest wolfsplage genannt: %s" % panel.get_role_error())
	# Ohne Quest entfernbar.
	var id := _create(tool, "Test Geber")
	tool.add_role("questgeber")
	check(tool.remove_role("questgeber"), "neuer NPC ohne Quest: entfernt")
	check(_mode.npc_role_rows(id).is_empty(), "keine Rolle mehr")
	_teardown()


func test_einfach_mit_gespraechsseiten() -> void:
	_setup("einfach")
	var pages_before := FileAccess.get_md5(TABLE_DIR.path_join("npc_gespraeche.csv"))
	var tool := _npc_tool()
	var panel := tool.get_panel()
	tool.choose("dorfbewohnerin")
	check_equal(panel.get_role_ids(), PackedStringArray(["einfach", "questgeber"]), "zwei Rollen")
	check(panel.get_role_hint() == "", "kein Hinweis")
	check(tool.remove_role("einfach"), "einfach entfernt")
	check_equal(panel.get_role_hint(), BuildNpcPanel.PAGES_WITHOUT_SIMPLE_HINT, "Hinweis zu den Gesprächsseiten")
	check_equal(panel.get_role_title("questgeber"), "1. Questgeber (Hauptrolle)", "Questgeber jetzt Hauptrolle")
	check(_mode.is_check_ok() and not _mode.get_save_button().disabled, "kein Fehler, Speichern möglich")
	check(not _mode.changes.is_table_dirty("npc_gespraeche"), "Gesprächsseiten unverändert")
	check(_mode.undo(), "Rückgängig")
	check_equal(panel.get_role_ids(), PackedStringArray(["einfach", "questgeber"]), "wieder da")
	check(not _mode.changes.has_dirty(), "nichts ungespeichert")
	check_equal(FileAccess.get_md5(TABLE_DIR.path_join("npc_gespraeche.csv")), pages_before, "npc_gespraeche.csv unberührt")
	_teardown()


# --- Lage des Panels --------------------------------------------------------------------------

func test_panel_unter_der_werkzeugleiste() -> void:
	_setup("lage")
	var tool := _npc_tool()
	var panel := tool.get_panel()
	var toolbar := _mode.get_toolbar()
	var id := _create(tool, "Test Zoë")
	for role in ["einfach", "haendler", "lehrer", "questgeber"]:
		tool.add_role(role)
	panel._update_layout()
	panel._fit_scroll()
	check_equal(panel.offset_top, toolbar.get_panel_rect().end.y + BuildNpcPanel.TOOLBAR_GAP, "beginnt unter der Leiste")
	var available := panel.get_viewport_rect().size.y - BuildNpcPanel.BOTTOM_MARGIN - panel.offset_top
	var fixed := panel.get_combined_minimum_size().y - panel.get_scroll().get_combined_minimum_size().y
	check(panel.get_scroll().custom_minimum_size.y <= maxf(available - fixed, BuildNpcPanel.MIN_SCROLL_HEIGHT) + 0.5,
			"Scrollbereich höchstens bis zum Rand: %s" % panel.get_scroll().custom_minimum_size.y)
	check(panel.get_scroll().visible, "Scrollbereich sichtbar")
	check(panel.get_scroll().horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED, "nur senkrecht")
	check(panel.get_role_block("questgeber").get_parent().get_parent().get_parent() == panel.get_scroll(),
			"Rollen im Scrollbereich")
	check(_mode.npc_role_rows(id).size() == 4, "vier Rollen")
	_teardown()


# --- Speichern und im Spiel ----------------------------------------------------------------

## Fertig-wenn (W6a-3): neuer NPC mit Händler- und Gesprächsrolle, zweimal
## gesetzt, umbenannt, gespeichert (beide Tabellen und Szene in einem
## Vorgang); danach im Spiel ansprechbar, der Handel funktioniert.
func test_speichern_und_im_spiel() -> void:
	_setup("speichern")
	var old_npcs := FileAccess.get_file_as_string(_copies["npcs.csv"]).split("\n")
	var old_roles := FileAccess.get_file_as_string(_copies["npc_rollen.csv"]).split("\n")
	var tool := _npc_tool()
	var panel := tool.get_panel()
	var id := _create(tool, "Test Händlerin")
	tool.add_role("haendler")
	tool.add_role("einfach")
	var a := tool.click(_aim(Vector3(30, 0, 30)))
	var b := tool.click(_aim(Vector3(-30, 0, 30)))
	check(a != null and b != null, "zweimal gesetzt")
	tool.choose(id)
	(panel.get_field("name") as TableTextField).enter_text("Test Haendlerin")
	check(_mode.unsaved_text().contains("npc_rollen.csv"), "ungespeichert: %s" % _mode.unsaved_text())
	var report := _mode.save()
	check(report["ok"], "gespeichert: %s" % [report["lines"]])
	check_equal(int(report["saved"]), 3, "zwei Tabellen und die Szene")
	check(not _mode.changes.has_dirty(), "danach sauber")
	check_equal(_roles(id), [["haendler", "1"], ["einfach", "2"]], "Rollen bleiben sichtbar")
	# Neue Zeilen, übrige bytegleich.
	var roles_lines := FileAccess.get_file_as_string(_copies["npc_rollen.csv"]).split("\n")
	var new_roles := PackedStringArray()
	var other_roles := PackedStringArray()
	for line in roles_lines:
		(new_roles if line.begins_with(id + ";") else other_roles).append(line)
	check_equal(new_roles, PackedStringArray(["%s;haendler;dorfhaendler;;1;" % id, "%s;einfach;;;2;" % id]), "neue Rollenzeilen")
	check_equal(other_roles, old_roles, "übrige Zeilen von npc_rollen.csv bytegleich")
	var other_npcs := PackedStringArray()
	for line in FileAccess.get_file_as_string(_copies["npcs.csv"]).split("\n"):
		if not line.begins_with(id + ";"):
			other_npcs.append(line)
	check_equal(other_npcs, old_npcs, "übrige Zeilen von npcs.csv bytegleich")
	# Datenprüfung mit dem gespeicherten Stand.
	var data := DataSet.load_all(Data.SCHEMA_DIR, Data.TABLE_DIR,
			{"npcs": _copies["npcs.csv"], "npc_rollen": _copies["npc_rollen.csv"]})
	check(data.is_valid(), "Daten gültig: %s" % [data.errors.map(func(e: DataError) -> String: return e.to_text())])
	check(not data.warnings.any(func(w: DataError) -> bool: return w.message.contains(id)), "keine Warnung zum NPC")
	var scene := ResourceLoader.load(_scene_copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var zone := scene.instantiate() as WorldZone
	_play_check(data, zone, id)
	zone.free()
	_teardown()


## Beide Punkte als NPCs mit dem gespeicherten Stand erzeugen: Name, Rollen,
## Dialog mit „Zeigt mir Eure Waren.“, Händlerfenster und ein Kauf.
func _play_check(data: DataSet, zone: WorldZone, id: String) -> void:
	var real: DataSet = Data._data
	Data._data = data
	var root := Node3D.new()
	root.name = "NpcRolesTest"
	tree.root.add_child(root)
	var units := Node3D.new()
	units.name = "Units"
	root.add_child(units)
	var manager := NpcSpawnManager.new()
	units.add_child(manager)
	manager.setup(units)
	var npcs: Array[Npc] = []
	for child in zone.get_node(^"Npcs").get_children():
		if child is NpcSpawnPoint and (child as NpcSpawnPoint).npc_id == StringName(id):
			npcs.append(manager.spawn(StringName(id), Transform3D(Basis.IDENTITY, Vector3(npcs.size() * 10.0, 0, 0))))
	check_equal(npcs.size(), 2, "zwei NPCs erzeugt")
	var player: PlayerCharacter = PLAYER_SCENE.instantiate()
	player.name = "1"
	player.display_name = "Testname"
	player.race_id = &"human"
	player.class_id = &"warrior"
	var c := CharacterData.new()
	c.character_name = player.display_name
	c.race_id = &"human"
	c.class_id = &"warrior"
	c.level = 3
	player.setup_from_info(NetPlayerInfo.from_character(1, c))
	root.add_child(player)
	var inventory := Inventory.new()
	inventory.money = 100
	player.get_merchant().attach_inventory(inventory)
	for npc in npcs:
		if npc == null:
			continue
		check_equal(npc.get_unit_name(), "Test Haendlerin", "neuer Name gilt für beide")
		var roles := npc.get_roles().map(func(r: NpcRole) -> StringName: return r.role_id)
		check_equal(roles, [&"haendler", &"einfach"], "Rollen in Reihenfolge")
		check_equal(npc.get_cursor(), &"merchant", "Hauptrolle Händler: Mauszeiger")
		player.global_position = npc.global_position + Vector3(2, 0, 0)
		var dialog: NpcDialog = DIALOG_SCENE.instantiate()
		root.add_child(dialog)
		check(not dialog.show_npc(npc, player), "Dialog öffnet sich")
		check_equal(dialog.get_text(), "Willkommen, Testname!", "Begrüßung")
		check(dialog.get_button_texts().has("Zeigt mir Eure Waren."), "Handel im Dialog: %s" % [dialog.get_button_texts()])
		player.get_interaction().request_interact(npc)
		dialog.choose_text("Zeigt mir Eure Waren.")
		var merchant := player.get_merchant()
		check(merchant.is_open(), "Händlerfenster offen")
		check(npc.get_stock() != null, "Vorrat des NPC")
		check_equal(merchant.request_buy(&"brot_hart"), "", "Kauf gesendet")
		dialog.free()
	check_equal(inventory.count_item(&"brot_hart"), 2, "je NPC ein Brot gekauft")
	root.free()
	Data._data = real


func test_szene_scheitert_beide_tabellen_zurueck() -> void:
	_setup("zurueckspielen")
	var old_scene := FileAccess.get_file_as_string(_scene_copy)
	var old_npcs := FileAccess.get_file_as_string(_copies["npcs.csv"])
	var old_roles := FileAccess.get_file_as_string(_copies["npc_rollen.csv"])
	var tool := _npc_tool()
	_create(tool, "Test Händlerin")
	tool.add_role("haendler")
	tool.click(_aim(Vector3(30, 0, 30)))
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
	check_equal(report["restored"].size(), 2, "beide Tabellen zurückgespielt")
	check_equal(FileAccess.get_file_as_string(_copies["npcs.csv"]), old_npcs, "npcs.csv wie vorher")
	check_equal(FileAccess.get_file_as_string(_copies["npc_rollen.csv"]), old_roles, "npc_rollen.csv wie vorher")
	check_equal(FileAccess.get_file_as_string(_scene_copy), old_scene, "Szene unverändert")
	check(_mode.changes.is_table_dirty("npc_rollen"), "bleibt ungespeichert")
	_mode.saver = working
	check(_mode.save()["ok"], "danach gespeichert")
	_teardown()
