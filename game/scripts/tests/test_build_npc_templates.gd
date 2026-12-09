extends TestSuite
## Weltenbauer W6a-4 (#181): Vorlagen beim Anlegen eines NPC auf Kopien von
## dorf.tscn, npcs.csv und npc_rollen.csv unter user://. Auswahl „Vorlage“
## (fünf Einträge, „Normaler NPC“ bei jedem Öffnen vorgewählt), Rollen je
## Vorlage (reihenfolge 1…n, Parameter vorbelegt) in einem Schritt mit der
## NPC-Zeile, Fokus nach dem Anlegen (Warenverkäufer: Händler-Auswahl, sonst
## Begrüßungen), Begrüßung bleibt Pflicht, Speichern beider Tabellen. Die
## echten Gebiets-Szenen und Tabellen werden nur gelesen (Prüfsumme
## vorher/nachher).

const DORF := "res://scenes/world/zones/dorf.tscn"
const ZONE_DIR := "res://scenes/world/zones"
const TABLE_DIR := "res://data/tables"
const DIR := "user://test_bau_npc_vorlagen"
const COPIED_TABLES := ["npcs", "npc_rollen"]
## Erwartete Rollen je Vorlage (Tabelle im Ticket).
const EXPECTED := {
	"normal": ["einfach"],
	"questgeber": ["questgeber"],
	"haendler": ["haendler"],
	"warenverkaeufer": ["haendler"],
	"lehrer": ["lehrer"],
}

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


## Rollen des NPC als [[rolle, reihenfolge, parameter, text], …].
func _roles(npc_id: String) -> Array:
	var result: Array = []
	for entry in _mode.npc_role_rows(npc_id):
		var cells: Dictionary = entry["cells"]
		result.append([entry["role"], str(cells.get("reihenfolge", "")), str(cells.get("parameter", "")),
				str(cells.get("text", ""))])
	return result


# --- Auswahl „Vorlage“ -------------------------------------------------------------------

func test_auswahl_vorlage() -> void:
	_setup("auswahl")
	var tool := _npc_tool()
	var panel := tool.get_panel()
	panel.get_new_button().pressed.emit()
	check(panel.is_create_open(), "„Neu …“ öffnet den Anlegebereich")
	check(panel.get_template_option().is_visible_in_tree(), "Auswahl „Vorlage“ sichtbar")
	check_equal(panel.get_template_labels(),
			PackedStringArray(["Normaler NPC", "Questgeber", "Händler", "Warenverkäufer", "Lehrer"]), "fünf Vorlagen")
	check_equal(panel.get_template(), "normal", "„Normaler NPC“ vorgewählt")
	check(not panel.get_delete_button().visible, "„Eintrag löschen“ im Anlegebereich verborgen")
	# Abbrechen und erneut öffnen: wieder „Normaler NPC“.
	check(panel.select_template("lehrer"), "Lehrer gewählt")
	panel.get_cancel_button().pressed.emit()
	check(panel.get_delete_button().visible, "„Eintrag löschen“ wieder da")
	panel.get_new_button().pressed.emit()
	check_equal(panel.get_template(), "normal", "nach Abbrechen: wieder „Normaler NPC“")
	# Anlegen mit „Questgeber“ über das Panel, danach wieder „Normaler NPC“.
	panel.get_name_edit().text = "Test Geberin"
	check(panel.select_template("questgeber"), "Questgeber gewählt")
	panel.get_create_button().pressed.emit()
	check_equal(tool.get_npc(), "test_geberin", "angelegt und gewählt")
	check_equal(_roles("test_geberin"), [["questgeber", "1", "", ""]], "Rolle der gewählten Vorlage")
	check_equal(panel.get_role_ids(), PackedStringArray(["questgeber"]), "Rolle sofort im Panel")
	panel.get_new_button().pressed.emit()
	check_equal(panel.get_template(), "normal", "nach dem Anlegen: wieder „Normaler NPC“")
	# Enter im Namensfeld nimmt die gewählte Vorlage.
	panel.get_name_edit().text = "Test Lehrerin"
	panel.select_template("lehrer")
	panel.get_name_edit().text_submitted.emit("Test Lehrerin")
	check_equal(_mode.npc_role_rows("test_lehrerin").map(func(e: Dictionary) -> String: return e["role"]), ["lehrer"],
			"Enter: Vorlage Lehrer")
	_teardown()


# --- Rollen je Vorlage --------------------------------------------------------------------

func test_rollen_je_vorlage() -> void:
	_setup("rollen")
	var tool := _npc_tool()
	var first_class := String(GameData.get_classes()[0].id)
	var merchant := str(_mode.npc_role_options("haendler")[0]["id"])
	check_equal(merchant, "dorfhaendler", "kleinste Händler-ID")
	for template: Dictionary in BuildMode.NPC_TEMPLATES:
		var template_id: String = template["id"]
		var steps := _mode.history.undo_count()
		var touched := _mode.changes.touched_keys(BuildMode.ROLE_TABLE).size()
		var id := tool.create("Test %s" % template["label"], template_id)
		check(id != "", "%s: angelegt" % template_id)
		check_equal(_mode.history.undo_count(), steps + 1, "%s: ein Schritt" % template_id)
		check_equal(_mode.history.get_undo_name(), "NPC %s anlegen" % id, "%s: Name des Schritts" % template_id)
		var expected: Array = []
		var order := 0
		for role: String in EXPECTED[template_id]:
			order += 1
			var parameter := merchant if role == "haendler" else (first_class if role == "lehrer" else "")
			expected.append([role, str(order), parameter, ""])
		check_equal(_roles(id), expected, "%s: Rollen, reihenfolge, Parameter" % template_id)
		check_equal(Array(tool.get_panel().get_role_ids()), EXPECTED[template_id], "%s: Rollen im Panel" % template_id)
		check(_mode.changes.is_row_added(BuildMode.NPC_TABLE, id), "%s: NPC-Zeile neu" % template_id)
		# Gesprächsseiten und Begrüßungen bleiben unberührt.
		check_equal(_mode.npc_cells(id).get("begruessungen"), "", "%s: Begrüßung leer (Pflicht)" % template_id)
		check(not _mode.changes.is_table_dirty("npc_gespraeche"), "%s: Gesprächsseiten unberührt" % template_id)
		# Ein Rückgängig nimmt NPC-Zeile und Rollen zurück, Wiederholen stellt
		# beides her.
		check(_mode.undo(), "%s: Rückgängig" % template_id)
		check(not _mode.npc_ids().has(id), "%s: NPC weg" % template_id)
		check(_mode.npc_role_rows(id).is_empty(), "%s: Rollen weg" % template_id)
		check(not _mode.changes.is_row_added(BuildMode.NPC_TABLE, id), "%s: NPC-Zeile restlos weg" % template_id)
		check_equal(_mode.changes.touched_keys(BuildMode.ROLE_TABLE).size(), touched,
				"%s: Rollenzeilen restlos weg" % template_id)
		check(_mode.redo(), "%s: Wiederholen" % template_id)
		check_equal(_roles(id), expected, "%s: Rollen wieder da" % template_id)
		check_equal(tool.get_npc(), id, "%s: wieder gewählt" % template_id)
	# Unbekannte Vorlage: Hinweis, nichts angelegt.
	var before := _mode.history.undo_count()
	check_equal(_mode.create_npc("Test Wache", "wache"), "", "unbekannte Vorlage: nichts")
	check(_mode.info_text().contains(BuildMode.NPC_TEMPLATE_UNKNOWN % "wache"), "Hinweis im Infofeld")
	check_equal(tool.create("Test Wache", "wache"), "", "Werkzeug: nichts")
	check_equal(tool.get_panel().get_create_error(), BuildMode.NPC_TEMPLATE_UNKNOWN % "wache", "Grund im Panel")
	check_equal(_mode.history.undo_count(), before, "kein Schritt")
	check(BuildMode.npc_template("wache").is_empty(), "keine Vorlage „Wache“ (kommt mit #118)")
	_teardown()


# --- Fokus nach dem Anlegen ---------------------------------------------------------------

func test_fokus_nach_dem_anlegen() -> void:
	_setup("fokus")
	var tool := _npc_tool()
	var panel := tool.get_panel()
	tool.create("Test Warenhändlerin", "warenverkaeufer")
	var choice := panel.get_role_parameter("haendler")
	check(choice != null, "Händler-Auswahl im Panel")
	check(choice.get_option_button().has_focus(), "Warenverkäufer: Händler-Auswahl fokussiert")
	check_equal(choice.get_text(), "dorfhaendler", "dorfhaendler vorbelegt")
	check(panel.get_scroll().is_ancestor_of(choice), "Händler-Auswahl im Scrollbereich (wird sichtbar gescrollt)")
	var greetings := panel.get_field("begruessungen") as TableLinesField
	check(not greetings.get_text_edit().has_focus(), "Begrüßungen ohne Fokus")
	check(greetings.is_marked_invalid(), "Begrüßung bleibt Pflicht: Fehler am Feld")
	for template_id: String in ["normal", "questgeber", "haendler", "lehrer"]:
		tool.create("Test Fokus %s" % template_id, template_id)
		var field := panel.get_field("begruessungen") as TableLinesField
		check(field.get_text_edit().has_focus(), "%s: Fokus in „Begrüßungen“" % template_id)
	_teardown()


# --- Speichern ------------------------------------------------------------------------------

## Vorlage „Warenverkäufer“: Begrüßung Pflicht (Setzen und Speichern
## gesperrt), danach speichern npcs.csv und npc_rollen.csv gemeinsam; die
## Daten sind gültig, die übrigen Zeilen bytegleich.
func test_speichern_beider_tabellen() -> void:
	_setup("speichern")
	var old_npcs := FileAccess.get_file_as_string(_copies["npcs.csv"]).split("\n")
	var old_roles := FileAccess.get_file_as_string(_copies["npc_rollen.csv"]).split("\n")
	var tool := _npc_tool()
	var panel := tool.get_panel()
	var id := tool.create("Test Warenhändlerin", "warenverkaeufer")
	check(not _mode.is_check_ok(), "ohne Begrüßung: Prüfung meldet den Fehler")
	check(_mode.get_save_button().disabled, "Speichern gesperrt")
	(panel.get_field("begruessungen") as TableLinesField).enter_text("Willkommen, {name}!")
	check(_mode.is_check_ok(), "mit Begrüßung gültig: %s" % [_mode.get_check_lines()])
	var report := _mode.save()
	check(report["ok"], "gespeichert: %s" % [report["lines"]])
	check_equal(int(report["saved"]), 2, "beide Tabellen")
	var text := "\n".join(report["lines"])
	check(text.contains("npcs.csv") and text.contains("npc_rollen.csv"), "Meldung nennt beide Tabellen: %s" % text)
	check(not _mode.changes.has_dirty(), "danach sauber")
	var new_roles := PackedStringArray()
	var other_roles := PackedStringArray()
	for line in FileAccess.get_file_as_string(_copies["npc_rollen.csv"]).split("\n"):
		(new_roles if line.begins_with(id + ";") else other_roles).append(line)
	check_equal(new_roles, PackedStringArray(["%s;haendler;dorfhaendler;;1;" % id]), "neue Rollenzeile")
	check_equal(other_roles, old_roles, "übrige Zeilen von npc_rollen.csv bytegleich")
	var other_npcs := PackedStringArray()
	for line in FileAccess.get_file_as_string(_copies["npcs.csv"]).split("\n"):
		if not line.begins_with(id + ";"):
			other_npcs.append(line)
	check_equal(other_npcs, old_npcs, "übrige Zeilen von npcs.csv bytegleich")
	var data := DataSet.load_all(Data.SCHEMA_DIR, Data.TABLE_DIR,
			{"npcs": _copies["npcs.csv"], "npc_rollen": _copies["npc_rollen.csv"]})
	check(data.is_valid(), "Daten gültig: %s" % [data.errors.map(func(e: DataError) -> String: return e.to_text())])
	check(not data.warnings.any(func(w: DataError) -> bool: return w.message.contains(id)), "keine Warnung zum NPC")
	_teardown()
