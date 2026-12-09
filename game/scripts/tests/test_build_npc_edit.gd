extends TestSuite
## Weltenbauer W6a-2 (#176): NPC-Einträge anlegen und ändern auf Kopien von
## dorf.tscn und npcs.csv unter user://. ID aus dem Namen, „Neu …“ im Panel,
## Live-Liste und Beschriftung, Begrüßungen (mehrzeiliges Feld, Pflicht),
## Änderungen als Schritte im Verlauf, Rückgängig des Anlegens mit gesetzten
## Punkten, Speichern (Tabelle und Szene gemeinsam, bei Fehler
## zurückgespielt), unveränderte übrige Zeilen und der neue NPC im Dialog
## (ohne Rolle). Die echten Gebiets-Szenen und Tabellen werden nur gelesen
## (Prüfsumme vorher/nachher).

const DORF := "res://scenes/world/zones/dorf.tscn"
const NPCS := "res://data/tables/npcs.csv"
const ZONE_DIR := "res://scenes/world/zones"
const TABLE_DIR := "res://data/tables"
const DIR := "user://test_bau_npc_edit"
const TABLE := "npcs"
const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const DIALOG_SCENE := preload("res://scenes/ui/hud/npc_dialog.tscn")


## Speichern der Szene scheitert nach dem Trockenlauf (wie in
## test_build_spawner_save.gd).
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
var _roles_copy := ""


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


## Kopien von dorf.tscn und npcs.csv unter DIR/sub, Bau-Modus mit den
## Werkzeugen „Auswahl“ und „NPCs“, der nur in die Kopien schreibt und die
## echten Daten nicht neu lädt.
func _setup(sub: String) -> void:
	_teardown()
	var dir := DIR.path_join(sub)
	_remove_dir(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	_scene_copy = dir.path_join("dorf.tscn")
	_table_copy = dir.path_join("npcs.csv")
	# Seit #181 legt „Neu …“ mit der Vorlage „Normaler NPC“ auch eine Zeile in
	# npc_rollen.csv an: Kopie auch davon.
	_roles_copy = dir.path_join("npc_rollen.csv")
	_copy_file(DORF, _scene_copy)
	_copy_file(NPCS, _table_copy)
	_copy_file(TABLE_DIR.path_join("npc_rollen.csv"), _roles_copy)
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
	var copies := {"npcs.csv": _table_copy, "npc_rollen.csv": _roles_copy}
	_mode.table_saver.path_resolver = func(file: String) -> String:
		return copies.get(file.get_file(), "user://test_bau_npc_edit/nicht_erlaubt/" + file.get_file())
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


func _lines_field(panel: BuildNpcPanel) -> TableLinesField:
	return panel.get_field("begruessungen") as TableLinesField


## Neuen NPC mit Begrüßung anlegen; seine ID.
func _create_with_greeting(tool: BuildNpcTool, name_text: String, greeting: String) -> String:
	var id := tool.create(name_text)
	_lines_field(tool.get_panel()).enter_text(greeting)
	return id


# --- ID aus dem Namen -----------------------------------------------------------------

func test_id_aus_name() -> void:
	check_equal(BuildMode.npc_id_from_name("Ärztin Zoë"), "aerztin_zoe", "Umlaut und Akzent")
	check_equal(BuildMode.npc_id_from_name("Alma Birkhain"), "alma_birkhain", "Leerzeichen → _")
	check_equal(BuildMode.npc_id_from_name("  Groß--Müller!! "), "gross_mueller", "ß, mehrfache _ und Ränder")
	check_equal(BuildMode.npc_id_from_name("Wache 2"), "wache_2", "Ziffern bleiben")
	check_equal(BuildMode.npc_id_from_name("!!! ---"), "", "ohne Buchstabe und Ziffer: keine ID")
	check_equal(BuildMode.npc_id_from_name(""), "", "leer: keine ID")


# --- Anlegen ----------------------------------------------------------------------------

func test_anlegen_sofort_in_der_liste() -> void:
	_setup("anlegen")
	var tool := _npc_tool()
	var panel := tool.get_panel()
	check(panel.get_new_button().visible and not panel.is_create_open(), "Button „Neu …“, Namensfeld zu")
	panel.get_new_button().pressed.emit()
	check(panel.is_create_open() and not panel.get_new_button().visible, "„Neu …“ öffnet das Namensfeld im Panel")
	panel.get_name_edit().text = "Ärztin Zoë"
	panel.get_create_button().pressed.emit()
	check_equal(tool.get_npc(), "aerztin_zoe", "ID aus dem Namen, gewählt")
	check(not panel.is_create_open(), "Namensfeld wieder zu")
	check(tool.is_armed(), "Setzen an")
	var ids := panel.get_npc_field().get_ids()
	check(ids.has("aerztin_zoe"), "sofort in der Liste, ohne Speichern")
	check_equal(panel.get_npc_field().get_text(), "aerztin_zoe", "in der Liste gewählt")
	check_equal(panel.get_npc_field().get_option_button().get_item_text(ids.find("aerztin_zoe")),
			"Ärztin Zoë (aerztin_zoe)", "Eintrag „Name (id)“")
	var sorted := ids.duplicate()
	sorted.sort()
	check_equal(ids, sorted, "weiter nach ID sortiert")
	check_equal(_mode.history.undo_count(), 1, "ein Schritt im Verlauf")
	check_equal(_mode.history.get_undo_name(), "NPC aerztin_zoe anlegen", "Name des Schritts")
	# Neue Zeile: Standardwerte, Platzhalterfarbe, leere Begrüßung.
	var cells := _mode.npc_cells("aerztin_zoe")
	check_equal(cells.get("name"), "Ärztin Zoë", "name")
	check_equal(cells.get("gesinnung"), "freundlich", "gesinnung aus dem Schema")
	check_equal(cells.get("groesse"), "1", "groesse aus dem Schema")
	check_equal(cells.get("farbe"), BuildMode.NPC_DEFAULT_COLOR, "farbe #808080")
	check_equal(cells.get("begruessungen"), "", "begruessungen leer")
	check_equal(cells.get("modell", ""), "", "modell leer")
	check_equal(cells.get("reichweite", ""), "", "reichweite leer")
	# Felder im Panel.
	check(panel.is_edit_visible(), "Felder sichtbar")
	check_equal(panel.get_field_names(), PackedStringArray(BuildNpcPanel.EDIT_COLUMNS), "nur die bearbeitbaren Spalten")
	check_equal(panel.get_id_text(), "ID: aerztin_zoe (fest)", "ID nur als Text")
	check_equal(panel.get_field("name").get_text(), "Ärztin Zoë", "Feld name")
	check_equal(panel.get_field("farbe").get_text(), "#808080", "Feld farbe")
	check(_lines_field(panel) != null, "Begrüßungen als Zeilen-Feld")
	check(_lines_field(panel).is_marked_invalid(), "Begrüßung fehlt: Feld rot")
	check(_lines_field(panel).get_error_text().contains("Begrüßung"), "Meldung am Feld: %s" % _lines_field(panel).get_error_text())
	check(not _mode.is_check_ok(), "Prüfung meldet den Fehler")
	# Zweiter gleicher Name: _2.
	check_equal(tool.create("Ärztin Zoë"), "aerztin_zoe_2", "zweiter gleicher Name: aerztin_zoe_2")
	check_equal(_mode.npc_ids().count("aerztin_zoe_2"), 1, "beide in der Liste")
	check_equal(_mode.new_npc_id("Marta"), "marta", "freie ID bleibt")
	check_equal(_mode.new_npc_id("Haendlerin"), "haendlerin_2", "ID aus den Daten belegt")
	_teardown()


func test_name_ohne_id_abgelehnt() -> void:
	_setup("ohne_id")
	var tool := _npc_tool()
	var panel := tool.get_panel()
	panel.open_create()
	panel.get_name_edit().text = "!!! ---"
	panel.get_name_edit().text_submitted.emit("!!! ---")
	check_equal(panel.get_create_error(), BuildMode.NPC_NAME_NO_ID, "Meldung im Panel")
	check(panel.is_create_open(), "Namensfeld bleibt offen")
	check_equal(_mode.history.undo_count(), 0, "nichts angelegt")
	check(not _mode.changes.has_dirty(), "nichts ungespeichert")
	check_equal(_mode.create_npc("   "), "", "leerer Name: nichts")
	panel.get_cancel_button().pressed.emit()
	check(not panel.is_create_open() and panel.get_create_error() == "", "Abbrechen schließt und leert die Meldung")
	_teardown()


# --- Begrüßungen ------------------------------------------------------------------------

func test_begruessung_pflicht_und_zeilen() -> void:
	_setup("begruessung")
	var old_table := FileAccess.get_file_as_string(_table_copy)
	var tool := _npc_tool()
	var panel := tool.get_panel()
	var id := tool.create("Test Zoë")
	check_equal(id, "test_zoe", "angelegt")
	# Ohne Begrüßung: nicht setzen, nicht speichern.
	check(tool.click(_aim(Vector3(30, 0, 30))) == null, "ohne Begrüßung nichts gesetzt")
	check(_mode.info_text().contains(BuildMode.NPC_NEEDS_GREETING % id), "Hinweis im Infofeld")
	check_equal(_mode.history.undo_count(), 1, "kein Schritt dazu")
	check(_mode.get_save_button().disabled, "Speichern gesperrt")
	check(not _mode.save()["ok"], "nicht gespeichert")
	check_equal(FileAccess.get_file_as_string(_table_copy), old_table, "Tabelle unverändert")
	# „|“ in einer Zeile: abgelehnt, nicht übernommen.
	var field := _lines_field(panel)
	check(not field.enter_text("Hallo|Tschüss"), "„|“ abgelehnt")
	check_equal(field.get_input_error(), "‚|‘ ist in einer Begrüßung nicht erlaubt.", "Meldung am Feld")
	check_equal(_mode.get_input_errors(), 1, "Bau-Modus kennt die ungültige Eingabe")
	check(_mode.info_text().contains(BuildMode.NPC_INPUT_ERRORS_LINE), "Hinweis im Infofeld")
	check_equal(_mode.npc_cells(id).get("begruessungen"), "", "nicht übernommen")
	# Gültig: eine Begrüßung pro Zeile, leere Zeilen fallen weg.
	check(field.enter_text("Hallo, {name}!\n\n  Seid gegrüßt, {klasse}.  \n"), "gültige Zeilen")
	check_equal(_mode.npc_cells(id).get("begruessungen"), "Hallo, {name}!|Seid gegrüßt, {klasse}.", "Tabellen-Schreibweise")
	check_equal(field.get_text_edit().text, "Hallo, {name}!\nSeid gegrüßt, {klasse}.", "Feld zeigt eine pro Zeile")
	check_equal(_mode.get_input_errors(), 0, "keine ungültige Eingabe mehr")
	check(not field.is_marked_invalid(), "Feld nicht mehr rot")
	check(_mode.is_check_ok(), "Prüfung in Ordnung")
	check(not _mode.info_text().contains("hat keine Rolle"), "Vorlage „Normaler NPC“ (#181): keine Warnung „keine Rolle“: %s" % _mode.info_text())
	check(tool.click(_aim(Vector3(30, 0, 30))) != null, "mit Begrüßung gesetzt")
	# Unbekannter Platzhalter: Prüfung meldet ihn am Feld, der Wert bleibt.
	field.enter_text("Hallo, {spieler}!")
	check(field.is_marked_invalid() and field.get_error_text().contains("{spieler}"), "Platzhalter am Feld: %s" % field.get_error_text())
	check(not _mode.is_check_ok(), "Speichern gesperrt")
	_mode.undo()
	check(_mode.is_check_ok() and not field.is_marked_invalid(), "Rückgängig: wieder gültig")
	# Leeren ist beim Ändern nicht erlaubt (keine Startseite mit Text).
	field.enter_text("")
	check(not _mode.is_check_ok() and field.is_marked_invalid(), "leer: Fehler am Feld")
	_teardown()


# --- Ändern -----------------------------------------------------------------------------

func test_aendern_verlauf_und_beschriftung() -> void:
	_setup("aendern")
	var tool := _npc_tool()
	var panel := tool.get_panel()
	var id := _create_with_greeting(tool, "Test Zoë", "Hallo, {name}!")
	var a := tool.click(_aim(Vector3(30, 0, 30)))
	var b := tool.click(_aim(Vector3(-30, 0, 30)))
	check(a != null and b != null, "ungespeicherter NPC zweimal gesetzt")
	if a == null or b == null:
		_teardown()
		return
	check_equal([String(a.name), String(b.name)], ["TestZoe", "TestZoe2"], "Knotennamen aus der ID")
	check_equal(a.npc_id, StringName(id), "npc_id")
	var overlay := _mode.get_overlay()
	check_equal(overlay.get_marker_text(a), "Test Zoë (test_zoe)", "Beschriftung „Name (id)“")
	_mode.select_node(b)
	var copy := _mode.duplicate_selected()
	check(copy != null and (copy as NpcSpawnPoint).npc_id == StringName(id), "Strg+D: gleiche npc_id")
	_mode.select_node(a)
	tool.choose(id)
	var steps := _mode.history.undo_count()
	# Namensänderung: ein Schritt, alle Beschriftungen sofort.
	check((panel.get_field("name") as TableTextField).enter_text("Test Zoe"), "Name geändert")
	check_equal(_mode.history.undo_count(), steps + 1, "ein Schritt")
	check_equal(_mode.history.get_undo_name(), "npcs: test_zoe ändern", "Name des Schritts")
	for node: Node3D in [a, b, copy]:
		check_equal(overlay.get_marker_text(node), "Test Zoe (test_zoe)", "Beschriftung %s neu" % node.name)
	check(_mode.info_text().contains("NPC: Test Zoe (test_zoe)"), "Infofeld der Auswahl neu")
	tool.update_mouse(_aim(Vector3(10, 0, 10)))
	check_equal(overlay.get_npc_preview_text(), "Test Zoe (test_zoe)", "Vorschau neu")
	check(tool.get_info_text().contains("Test Zoe (test_zoe)"), "Infozeile des Werkzeugs neu")
	var ids := panel.get_npc_field().get_ids()
	check_equal(panel.get_npc_field().get_option_button().get_item_text(ids.find(id)), "Test Zoe (test_zoe)", "Liste neu")
	check(_mode.undo(), "Rückgängig")
	check_equal(overlay.get_marker_text(a), "Test Zoë (test_zoe)", "Rückgängig: alte Beschriftung")
	check_equal(panel.get_field("name").get_text(), "Test Zoë", "Rückgängig: Feld zeigt den alten Namen")
	check(_mode.redo(), "Wiederholen")
	check_equal(overlay.get_marker_text(b), "Test Zoe (test_zoe)", "Wiederholen: neue Beschriftung")
	# Titel, Farbe, Größe: je ein Schritt.
	for entry: Array in [["titel", "Ärztin"], ["farbe", "#336699"], ["groesse", "1,2"]]:
		var before := _mode.history.undo_count()
		check((panel.get_field(entry[0]) as TableTextField).enter_text(entry[1]), "%s geändert" % entry[0])
		check_equal(_mode.history.undo_count(), before + 1, "%s: ein Schritt" % entry[0])
	check_equal(_mode.npc_cells(id).get("titel"), "Ärztin", "titel")
	check_equal(_mode.npc_cells(id).get("farbe"), "#336699", "farbe")
	check_equal(_mode.npc_cells(id).get("groesse"), "1,2", "groesse")
	# Ungültig: nicht übernommen, Grund am Feld.
	var before_bad := _mode.history.undo_count()
	check(not (panel.get_field("groesse") as TableTextField).enter_text("20"), "Größe 20 außerhalb der Grenzen")
	check(not (panel.get_field("farbe") as TableTextField).enter_text("rot"), "keine Farbe")
	check(not (panel.get_field("name") as TableTextField).enter_text(""), "Name leer")
	check_equal(_mode.history.undo_count(), before_bad, "kein Schritt")
	check_equal(_mode.get_input_errors(), 3, "drei ungültige Eingaben")
	check(_mode.get_save_button().disabled, "Speichern gesperrt")
	# Anderen NPC wählen: Felder zeigen ihn, ungültige Eingaben verfallen.
	tool.choose("haendlerin")
	check_equal(panel.get_field("name").get_text(), "Marta Kesselbach", "Felder des gewählten NPC")
	check_equal(_mode.get_input_errors(), 0, "Eingaben verfallen beim Wechsel")
	# Bestehenden NPC ändern.
	(panel.get_field("titel") as TableTextField).enter_text("Krämerin")
	check_equal(_mode.npc_cells("haendlerin").get("titel"), "Krämerin", "bestehender NPC geändert")
	check_equal(_mode.npc_label("haendlerin"), "Marta Kesselbach (haendlerin)", "Name unverändert")
	_mode.select_tool(&"auswahl")
	check(not panel.visible and _mode.get_input_errors() == 0, "Werkzeug gewechselt: Panel zu, keine Eingabefehler")
	_teardown()


# --- Rückgängig des Anlegens ------------------------------------------------------------

func test_anlegen_rueckgaengig_mit_punkten() -> void:
	_setup("rueckgaengig")
	var tool := _npc_tool()
	var panel := tool.get_panel()
	var id := _create_with_greeting(tool, "Test Zoë", "Hallo!")
	var a := tool.click(_aim(Vector3(30, 0, 30)))
	var b := tool.click(_aim(Vector3(-30, 0, 30)))
	check(a != null and b != null, "zweimal gesetzt")
	check_equal(_mode.history.undo_count(), 4, "Anlegen, Begrüßung, zwei Punkte")
	_mode.undo()
	_mode.undo()
	check(_zone.get_node_or_null(^"Npcs/TestZoe") == null and _zone.get_node_or_null(^"Npcs/TestZoe2") == null,
			"erst die Punkte weg")
	check(_mode.npc_ids().has(id), "Zeile noch da")
	_mode.undo()
	check_equal(_mode.npc_cells(id).get("begruessungen"), "", "Begrüßung zurückgenommen")
	_mode.undo()
	check(not _mode.npc_ids().has(id), "dann die Zeile weg")
	check(not panel.get_npc_field().get_ids().has(id), "Liste frisch")
	check_equal(tool.get_npc(), tool.first_npc(), "Wahl fällt auf einen vorhandenen NPC")
	check(tool.get_npc() != "" and not _mode.npc_cells(tool.get_npc()).is_empty(), "vorhandener NPC")
	check(not _mode.changes.has_dirty(), "nichts ungespeichert")
	# Wiederholen: alles wieder da.
	for i in 4:
		_mode.redo()
	check(_mode.npc_ids().has(id), "Wiederholen: Zeile da")
	check(_zone.get_node_or_null(^"Npcs/TestZoe2") != null, "Wiederholen: Punkte da")
	check_equal(_mode.get_overlay().get_marker_text(_zone.get_node(^"Npcs/TestZoe") as Node3D), "Test Zoë (test_zoe)",
			"Wiederholen: beschriftet")
	_teardown()


# --- Speichern --------------------------------------------------------------------------

## Fertig-wenn (W6a-2): anlegen, zweimal setzen, umbenennen, speichern; die
## Szene neu laden und mit dem gespeicherten Stand ansprechen.
func test_speichern_und_ansprechen() -> void:
	_setup("speichern")
	var old_lines := FileAccess.get_file_as_string(_table_copy).split("\n")
	var tool := _npc_tool()
	var panel := tool.get_panel()
	var id := _create_with_greeting(tool, "Test Zoë", "Hallo, {name}!")
	# Wie in W6a-2 ohne Rolle: die Rolle der Vorlage (#181) wieder entfernen;
	# die neue Rollenzeile verschwindet damit restlos.
	check(tool.remove_role("einfach"), "Rolle der Vorlage entfernt")
	check(not _mode.changes.is_table_dirty("npc_rollen"), "npc_rollen.csv unverändert")
	var a := tool.click(_aim(Vector3(30, 0, 30)))
	var b := tool.click(_aim(Vector3(-30, 0, 30)))
	check(a != null and b != null, "zweimal gesetzt")
	(panel.get_field("name") as TableTextField).enter_text("Test Zoe")
	check(_mode.unsaved_text().contains("npcs.csv") and _mode.unsaved_text().contains("Startdorf"),
			"ungespeichert: %s" % _mode.unsaved_text())
	var report := _mode.save()
	check(report["ok"], "gespeichert: %s" % [report["lines"]])
	check_equal(int(report["saved"]), 2, "Tabelle und Szene")
	check(not _mode.changes.has_dirty(), "danach sauber")
	check(_mode.npc_ids().has(id) and tool.get_npc() == id, "bleibt in der Liste und gewählt")
	var lines := FileAccess.get_file_as_string(_table_copy).split("\n")
	var new_line := ""
	for line in lines:
		if line.begins_with(id + ";"):
			new_line = line
	# Zellen mit „#“ am Anfang setzt der Tabellen-Patcher immer in
	# Anführungszeichen (TableTextPatcher.quote_cell); gelesen wird derselbe Wert.
	check_equal(new_line, "test_zoe;Test Zoe;;freundlich;;\"#808080\";1;Hallo, {name}!;;", "neue Zeile")
	# Alle übrigen Zeilen bytegleich (auch modell, reichweite, notiz).
	var others := PackedStringArray()
	for line in lines:
		if line != new_line:
			others.append(line)
	check_equal(others, old_lines, "übrige Zeilen bytegleich")
	var backups := DirAccess.get_files_at(DIR.path_join("speichern/sicherung"))
	check(Array(backups).any(func(f: String) -> bool: return f.begins_with("npcs-")), "Sicherung der Tabelle: %s" % [backups])
	# Szene neu laden: zwei Punkte mit npc_id test_zoe.
	var scene := ResourceLoader.load(_scene_copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var zone := scene.instantiate() as WorldZone
	var points: Array[NpcSpawnPoint] = []
	for child in zone.get_node(^"Npcs").get_children():
		if child is NpcSpawnPoint and (child as NpcSpawnPoint).npc_id == StringName(id):
			points.append(child)
	check_equal(points.size(), 2, "zwei Punkte mit npc_id test_zoe")
	# Datenprüfung mit der gespeicherten Tabelle: gültig, nur die Warnung
	# „keine Rolle“.
	var data := DataSet.load_all(Data.SCHEMA_DIR, Data.TABLE_DIR, {TABLE: _table_copy})
	check(data.is_valid(), "Daten gültig: %s" % [data.errors.map(func(e: DataError) -> String: return e.to_text())])
	check(data.warnings.any(func(w: DataError) -> bool: return w.message.contains("‚test_zoe‘ hat keine Rolle")),
			"Warnung „keine Rolle“")
	_talk_check(data, zone, id)
	zone.free()
	_teardown()


## Mit dem gespeicherten Stand (data) beide Punkte als NPCs erzeugen und
## ansprechen: Name, Mauszeiger „Sprechen“, Dialog mit Begrüßung (ohne Rolle
## nur „Auf Wiedersehen.“).
func _talk_check(data: DataSet, zone: WorldZone, id: String) -> void:
	var real: DataSet = Data._data
	Data._data = data
	var root := Node3D.new()
	root.name = "NpcEditTest"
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
			npcs.append(manager.spawn(StringName(id), (child as Node3D).transform))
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
	for npc in npcs:
		if npc == null:
			continue
		check_equal(npc.get_unit_name(), "Test Zoe", "neuer Name")
		check(npc.get_roles().is_empty(), "ohne Rolle")
		check_equal(npc.get_cursor(), &"talk", "Mauszeiger „Sprechen“")
		var dialog: NpcDialog = DIALOG_SCENE.instantiate()
		root.add_child(dialog)
		check(not dialog.show_npc(npc, player), "Dialog öffnet sich (keine direkte Option)")
		check_equal(dialog.get_text(), "Hallo, Testname!", "Begrüßung mit Spielernamen")
		check_equal(dialog.get_button_texts(), PackedStringArray(["Auf Wiedersehen."]), "nur „Auf Wiedersehen.“")
		dialog.free()
	root.free()
	Data._data = real


## Strg+S, während das Feld der Begrüßungen noch den Fokus hat: die Eingabe
## wird vor dem Speichern übernommen.
func test_speichern_uebernimmt_offenes_feld() -> void:
	_setup("fokus")
	var tool := _npc_tool()
	var id := tool.create("Test Zoë")
	var edit := _lines_field(tool.get_panel()).get_text_edit()
	edit.grab_focus()
	check(edit.has_focus(), "Feld der Begrüßungen hat den Fokus (nach dem Anlegen)")
	edit.text = "Hallo!"
	check_equal(_mode.npc_cells(id).get("begruessungen"), "", "noch nicht übernommen")
	var report := _mode.save()
	check(report["ok"], "gespeichert: %s" % [report["lines"]])
	check(not edit.has_focus(), "Fokus weg")
	check(FileAccess.get_file_as_string(_table_copy).contains("test_zoe;Test Zoë;;freundlich;;\"#808080\";1;Hallo!;;"),
			"Begrüßung mitgespeichert")
	_teardown()


func test_szene_scheitert_tabelle_zurueckgespielt() -> void:
	_setup("zurueckspielen")
	var old_scene := FileAccess.get_file_as_string(_scene_copy)
	var old_table := FileAccess.get_file_as_string(_table_copy)
	var tool := _npc_tool()
	_create_with_greeting(tool, "Test Zoë", "Hallo!")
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
	check_equal(FileAccess.get_file_as_string(_table_copy), old_table, "npcs.csv wie vorher")
	check_equal(FileAccess.get_file_as_string(_scene_copy), old_scene, "Szene unverändert")
	check(_mode.changes.is_table_dirty(TABLE) and _mode.changes.is_zone_dirty(_scene_copy), "bleibt ungespeichert")
	_mode.saver = working
	check(_mode.save()["ok"], "danach gespeichert")
	_teardown()


# --- Feld-Baustein ----------------------------------------------------------------------

func test_zeilen_feld() -> void:
	var schema := load("res://data/schemas/npcs.tres") as TableSchema
	var field := TableField.create(schema.get_column("begruessungen"))
	check(field is TableLinesField, "Listenspalte: TableLinesField")
	tree.root.add_child(field)
	var lines := field as TableLinesField
	check(lines.get_text_edit().custom_minimum_size.y > 0.0, "Mindesthöhe gesetzt")
	check_equal(lines.get_text_edit().theme_type_variation, &"LineEdit", "Stil des LineEdit aus dem Theme")
	field.set_text("a|b")
	check_equal(lines.get_text_edit().text, "a\nb", "Zelltext als Zeilen")
	var commits: Array = []
	field.committed.connect(func(column_name: String, text: String) -> void: commits.append([column_name, text]))
	check(not lines.enter_text("x|y"), "„|“ abgelehnt")
	check_equal(lines.get_text_edit().theme_type_variation, &"InvalidLineEdit", "rot")
	check_equal(lines.get_input_error(), "‚|‘ ist in einer Zeile nicht erlaubt.", "Standardbezeichnung")
	check(lines.enter_text("a\nc"), "gültig")
	check_equal(commits, [["begruessungen", "a|c"]], "ein committed in Tabellen-Schreibweise")
	check(lines.enter_text("a\n\nc\n"), "gleich bis auf leere Zeilen")
	check_equal(commits.size(), 1, "unverändert: kein committed")
	field.free()
	# Spawner-Panel: keine Listenspalten, die Felder bleiben wie bisher.
	var spawn := load("res://data/schemas/spawngruppen.tres") as TableSchema
	for column in spawn.columns:
		var other := TableField.create(column)
		check(not other is TableLinesField, "spawngruppen.%s kein Zeilen-Feld" % column.name)
		other.free()


# --- Datenprüfung -----------------------------------------------------------------------

func test_datenpruefung_begruessung_pflicht() -> void:
	var dir := DIR.path_join("datenpruefung")
	_remove_dir(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	var copy := dir.path_join("npcs.csv")
	var text := FileAccess.get_file_as_string(NPCS)
	var f := FileAccess.open(copy, FileAccess.WRITE)
	f.store_string(text.strip_edges(false, true) + "\nstumm;Stummer NPC;;freundlich;;#808080;1;;;\n")
	f.close()
	var data := DataSet.load_all(Data.SCHEMA_DIR, Data.TABLE_DIR, {TABLE: copy})
	var found := data.errors.filter(func(e: DataError) -> bool: return e.column == "begruessungen" and e.message.contains("stumm"))
	check_equal(found.size(), 1, "NPC ohne Begrüßung und ohne Startseite: Fehler")
	check(not data.is_valid(), "Stand ungültig")
	var real := DataSet.load_all(Data.SCHEMA_DIR, Data.TABLE_DIR)
	check(real.is_valid(), "echte Daten weiter gültig")
	_remove_dir(dir)
