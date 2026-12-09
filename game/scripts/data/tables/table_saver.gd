class_name TableSaver
extends RefCounted
## Schreibt Änderungen in eine Datentabelle (Ticket #107, W3a), nach dem
## Vorbild von BuildSaver. Allgemein für jede Tabelle (W5b nutzt ihn
## wieder). Je Tabelle (Antworten in #107, Frage 6):
## 1. Text im Speicher patchen (TableTextPatcher): nur die geänderten Zellen,
##    mit Schutz vor veralteter Datei (Zeile z. B. in Excel geändert).
## 2. Prüfung 1: gleiche Sätze, Zeilenenden und Zellen bis auf die erwarteten
##    (seit W3b, #139, bis auf neue und gelöschte Zeilen).
## 3. Prüfung 2: Die neue Fassung als Ersatzdatei unter check_dir mit allen
##    übrigen Tabellen laden (DataSet.load_all mit overrides): alle Verweise
##    und Prüfungen (z. B. EnemyDataCheck) müssen bestehen, die geänderten
##    Zeilen haben die Soll-Werte. Warnungen werden nur gemeldet.
## Bis hier reicht der Trockenlauf (check_table); save_table schreibt danach:
## 4. Gesperrte Datei (z. B. in Excel offen) erkennen: klare Meldung.
## 5. Alte Fassung nach backup_dir/<tabelle>-<Zeit>-NN.csv kopieren (letzte
##    backup_keep je Tabelle, außerhalb des Repos).
## 6. <datei>.tmp schreiben und über das Original umbenennen.
## Danach lädt der Aufrufer die Tabellen neu (reload, Data.reload_tables).
## Schlägt eine Stufe fehl, bleibt das Original unverändert und das Ergebnis
## nennt den Grund. restore() spielt eine Sicherung zurück (gemeinsames
## Speichern mit der Szene: schlägt die Szene fehl, kommt die alte CSV zurück).
##
## Seit #179 (W6a-3) prüfen check_tables und save_tables mehrere Tabellen
## gemeinsam (Stufe 3 einmal mit allen neuen Fassungen), damit z. B. ein
## neuer NPC (npcs.csv) und seine Rollen (npc_rollen.csv) zusammen bestehen.
## check_table und save_table bleiben für eine einzelne Tabelle.
##
## Tests und die Bildschirmfoto-Tour leiten das Schreiben über path_resolver
## auf Kopien unter user:// um; echte Tabellen fassen sie nie an.

const LOCKED_REASON := "Datei ist gesperrt (in Excel oder einem anderen Programm geöffnet?): dort schließen und erneut speichern"

var schema_dir := "res://data/schemas/"
var table_dir := "res://data/tables/"
## Tabellendatei (table_dir/<tabelle>.csv) → Datei, in die geschrieben wird.
## Standard: dieselbe Datei.
var path_resolver: Callable = func(table_file: String) -> String: return table_file
## Sicherungen der alten Fassungen.
var backup_dir := "user://bau_sicherung"
var backup_keep := 5
## Ablage der Ersatzdatei für die Prüfung.
var check_dir := "user://bau_pruefung"
## Ist die Datei gesperrt? Tests ersetzen die Prüfung.
var lock_check: Callable = func(path: String) -> bool: return is_locked(path)
## Nach dem Schreiben die Daten neu laden (reload); Tests und die Tour
## schalten das ab, weil sie nur Kopien schreiben.
var reload_after_save := true


## Pfad der Tabellendatei, z. B. „res://data/tables/spawngruppen.csv“.
func table_file(table: String) -> String:
	return table_dir.path_join(table + ".csv")


## Datei, in die für table geschrieben wird (path_resolver).
func target_file(table: String) -> String:
	return path_resolver.call(table_file(table))


func load_schema(table: String) -> TableSchema:
	var path := schema_dir.path_join(table + ".tres")
	return load(path) as TableSchema if ResourceLoader.exists(path) else null


## Trockenlauf: Stufen 1–3 ohne zu schreiben. Ergebnis wie save_table.
func check_table(table: String, changes: Array, added: Array = [], removed: Array = []) -> Dictionary:
	return _run(table, changes, added, removed, true)


## Tabelle schreiben (Stufen 1–6). Ergebnis: {"ok", "table", "file",
## "count": geänderte Zeilen, "cells": geänderte Zellen, "error": Grund oder
## "", "stale", "locked", "backup": Sicherung oder "", "errors": Fehler der
## Prüfung (Array[DataError]), "warnings": PackedStringArray, "key_lines":
## {Schlüssel → Zeile}}. Seit W3b (#139) auch neue (added) und gelöschte
## Zeilen (removed), siehe TableTextPatcher.patch; "count" zählt alle
## berührten Zeilen.
func save_table(table: String, changes: Array, added: Array = [], removed: Array = []) -> Dictionary:
	return _run(table, changes, added, removed, false)


## Trockenlauf für mehrere Tabellen gemeinsam (#179, W6a-3): specs =
## [{"table", "changes", "added", "removed"}, …]. Je Tabelle Stufen 1 und 2,
## dann Stufe 3 EINMAL für alle: alle neuen Fassungen als Ersatzdateien in
## einem DataSet.load_all, danach je Tabelle Soll-Werte und gelöschte
## Schlüssel. So besteht z. B. eine neue Zeile in npc_rollen.csv, die auf
## einen neuen, ebenfalls ungespeicherten NPC in npcs.csv verweist.
## Ergebnis: {"ok", "error": erster Grund („<tabelle>.csv: …“) oder "",
## "tables": {Tabelle → Ergebnis im Format von save_table}}. Fehler der
## Ladeprüfung (DataError) gehören zur Tabelle ihrer Datei; Fehler in einer
## Datei ohne Änderung (z. B. quests.csv) zur ersten geänderten Tabelle, damit
## Speichern gesperrt bleibt und das Infofeld sie nennt. Warnungen je Datei
## und geänderter Zeile.
func check_tables(specs: Array) -> Dictionary:
	return _check_many(specs)["result"]


## Mehrere Tabellen gemeinsam prüfen (check_tables) und danach je Tabelle
## Stufen 4–6 (Sperre, Sicherung, .tmp und Umbenennen) ohne erneute
## Einzelprüfung (#179). Ergebnis: Ergebnisse im Format von save_table in der
## Reihenfolge von specs. Scheitert die gemeinsame Prüfung, wird nichts
## geschrieben (alle Ergebnisse, mindestens eines mit ok == false).
## Scheitert ein Schreiben, endet die Liste mit diesem Ergebnis (ok ==
## false); die schon geschriebenen Tabellen spielt der Aufrufer aus ihren
## Sicherungen zurück (BuildMode._fail_and_restore).
func save_tables(specs: Array) -> Array[Dictionary]:
	var checked := _check_many(specs)
	var tables: Dictionary = checked["result"]["tables"]
	var prepared: Dictionary = checked["prepared"]
	var results: Array[Dictionary] = []
	for spec: Dictionary in specs:
		var table := str(spec["table"])
		var result: Dictionary = tables[table]
		results.append(result)
		if not checked["result"]["ok"]:
			continue
		var entry: Dictionary = prepared.get(table, {})
		if entry.is_empty() or entry["new_text"] == entry["old_text"]:
			continue
		_write(entry, result)
		if not result["ok"]:
			return results
	return results


func _check_many(specs: Array) -> Dictionary:
	var result := {"ok": true, "error": "", "tables": {}}
	var prepared: Dictionary = {}
	var order := PackedStringArray()
	for spec: Dictionary in specs:
		var table := str(spec["table"])
		var entry := _prepare(table, spec.get("changes", []), spec.get("added", []), spec.get("removed", []))
		var table_result: Dictionary = entry["result"]
		result["tables"][table] = table_result
		if table_result["error"] != "":
			_fail(result, table_result)
		elif entry.has("new_text"):
			prepared[table] = entry
			order.append(table)
	if not result["ok"]:
		# Stufe 3 entfällt; die übrigen Tabellen zeigen keinen eigenen Fehler,
		# gespeichert wird trotzdem nichts (result ok == false).
		for table in order:
			prepared[table]["result"]["ok"] = true
		return {"result": result, "prepared": prepared}
	if order.is_empty():
		return {"result": result, "prepared": prepared}
	# 3. Einmal mit allen Ersatzdateien laden.
	DirAccess.make_dir_recursive_absolute(check_dir)
	var overrides: Dictionary = {}
	for table in order:
		var copy := check_dir.path_join(table + ".csv")
		overrides[table] = copy
		if not _write_text(copy, prepared[table]["new_text"]):
			for written: String in overrides.values():
				DirAccess.remove_absolute(written)
			var table_result: Dictionary = prepared[table]["result"]
			table_result["error"] = "Prüfung fehlgeschlagen: Ersatzdatei unter %s nicht schreibbar" % check_dir
			_fail(result, table_result)
			return {"result": result, "prepared": prepared}
	var data_set := DataSet.load_all(schema_dir, table_dir, overrides)
	for copy: String in overrides.values():
		DirAccess.remove_absolute(copy)
	# Fehler der Tabelle ihrer Datei zuordnen, sonst der ersten.
	var by_file: Dictionary = {}
	var errors: Dictionary = {}
	for table in order:
		by_file[(prepared[table]["schema"] as TableSchema).file_name()] = table
		errors[table] = []
	for e: DataError in data_set.errors:
		(errors[by_file.get(e.file.get_file(), order[0])] as Array).append(e)
	for table in order:
		var entry: Dictionary = prepared[table]
		var table_result: Dictionary = entry["result"]
		_collect_warnings(entry["schema"], entry["patched"], data_set, table_result)
		var load_error := _error_text(errors[table])
		if load_error != "":
			table_result["errors"] = errors[table]
		else:
			load_error = _verify_rows(table, entry["schema"], entry["patched"], data_set)
		if load_error != "":
			table_result["error"] = "Prüfung fehlgeschlagen: %s" % load_error
			_fail(result, table_result)
		else:
			table_result["ok"] = true
	return {"result": result, "prepared": prepared}


static func _fail(result: Dictionary, table_result: Dictionary) -> void:
	table_result["ok"] = false
	result["ok"] = false
	if result["error"] == "":
		result["error"] = "%s.csv: %s" % [table_result["table"], table_result["error"]]


## Sicherung zurückspielen (über .tmp und Umbenennen). "" oder Grund.
func restore(file: String, backup: String) -> String:
	if backup == "" or not FileAccess.file_exists(backup):
		return "Sicherung %s fehlt" % backup
	return write_and_replace(file, TableTextPatcher.decode(FileAccess.get_file_as_bytes(backup))["text"])


## Daten neu laden (Data.reload_tables), falls reload_after_save. true =
## neu geladen, false = abgeschaltet oder fehlgeschlagen.
func reload() -> bool:
	if not reload_after_save:
		return false
	return Data.reload_tables()


## Datei lässt sich nicht zum Schreiben öffnen (z. B. in Excel offen). Der
## Inhalt bleibt dabei unverändert.
static func is_locked(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ_WRITE)
	if f == null:
		return true
	f.close()
	return false


# --- Stufen -------------------------------------------------------------------

func _run(table: String, changes: Array, added: Array, removed: Array, dry_run: bool) -> Dictionary:
	var entry := _prepare(table, changes, added, removed)
	var result: Dictionary = entry["result"]
	if result["error"] != "" or not entry.has("new_text"):
		return result
	# 3. Mit allen Tabellen laden und prüfen.
	var load_error := _verify_load(table, entry["schema"], entry["new_text"], entry["patched"], result)
	if load_error != "":
		result["error"] = "Prüfung fehlgeschlagen: %s" % load_error
		return result
	if dry_run or entry["new_text"] == entry["old_text"]:
		result["ok"] = true
		return result
	_write(entry, result)
	return result


## Stufen 1 und 2 für eine Tabelle: {"result": Ergebnis wie save_table (ok
## erst nach Stufe 3), bei Erfolg dazu "schema", "file", "old_text",
## "new_text", "patched"}. Ohne Änderungen: result ok, kein "new_text".
func _prepare(table: String, changes: Array, added: Array, removed: Array) -> Dictionary:
	var file := target_file(table)
	var result := {"ok": false, "table": table, "file": file, "count": changes.size() + added.size() + removed.size(),
			"cells": 0, "error": "", "stale": false, "locked": false, "backup": "", "errors": [],
			"warnings": PackedStringArray(), "key_lines": {}}
	var entry := {"result": result}
	if result["count"] == 0:
		result["ok"] = true
		return entry
	var schema := load_schema(table)
	if schema == null:
		result["error"] = "Schema %s fehlt" % table
		return entry
	if not FileAccess.file_exists(file):
		result["error"] = "Datei nicht gefunden"
		return entry
	var decoded := TableTextPatcher.decode(FileAccess.get_file_as_bytes(file))
	var old_text: String = decoded["text"]
	if not decoded["ok"]:
		result["error"] = "Datei ist kein reiner UTF-8-Text (in Excel als „CSV UTF-8“ speichern)"
		return entry
	# 1. Patchen.
	var patched := TableTextPatcher.patch(old_text, schema, changes, added, removed)
	if not patched["ok"]:
		result["error"] = patched["error"]
		result["stale"] = patched["stale"]
		return entry
	var new_text: String = patched["text"]
	result["cells"] = patched["count"]
	result["key_lines"] = patched["key_lines"]
	# 2. Satzprüfung.
	var record_error := TableTextPatcher.verify(old_text, new_text, patched["changed_cells"],
			patched["added_records"], patched["removed_records"])
	if record_error != "":
		result["error"] = "Prüfung fehlgeschlagen: %s" % record_error
		return entry
	entry["schema"] = schema
	entry["file"] = file
	entry["old_text"] = old_text
	entry["new_text"] = new_text
	entry["patched"] = patched
	return entry


## Stufen 4–6 (Sperre, Sicherung, .tmp und Umbenennen) für ein Ergebnis von
## _prepare; setzt result["ok"] bzw. "error", "locked", "backup".
func _write(entry: Dictionary, result: Dictionary) -> void:
	var file: String = entry["file"]
	result["ok"] = false
	# 4. Gesperrt?
	if lock_check.call(file):
		result["error"] = LOCKED_REASON
		result["locked"] = true
		return
	# 5. Sicherung.
	var backup := _backup(file, entry["old_text"])
	if backup == "":
		result["error"] = "Sicherung unter %s nicht möglich" % backup_dir
		return
	result["backup"] = backup
	# 6. Temp-Datei und Umbenennen.
	var write_error := write_and_replace(file, entry["new_text"])
	if write_error != "":
		result["error"] = write_error
		result["locked"] = write_error == LOCKED_REASON
		return
	result["ok"] = true


## Neue Fassung als Ersatzdatei laden; Fehler als Text (die ersten drei),
## Warnungen der geänderten Zeilen in result["warnings"].
func _verify_load(table: String, schema: TableSchema, new_text: String, patched: Dictionary,
		result: Dictionary) -> String:
	DirAccess.make_dir_recursive_absolute(check_dir)
	var copy := check_dir.path_join(table + ".csv")
	if not _write_text(copy, new_text):
		return "Ersatzdatei unter %s nicht schreibbar" % check_dir
	var data_set := DataSet.load_all(schema_dir, table_dir, {table: copy})
	DirAccess.remove_absolute(copy)
	_collect_warnings(schema, patched, data_set, result)
	if not data_set.is_valid():
		result["errors"] = data_set.errors
		return _error_text(data_set.errors)
	return _verify_rows(table, schema, patched, data_set)


## Warnungen der geänderten Zeilen einer Tabelle nach result["warnings"].
static func _collect_warnings(schema: TableSchema, patched: Dictionary, data_set: DataSet,
		result: Dictionary) -> void:
	var lines: Dictionary = {}
	for key: String in patched["key_lines"]:
		lines[int(patched["key_lines"][key])] = true
	for warning: DataError in data_set.warnings:
		if warning.file == schema.file_name() and lines.has(warning.line):
			result["warnings"].append(warning.to_text())


## Fehler als ein Text (die ersten drei), "" ohne Fehler.
static func _error_text(errors: Array) -> String:
	if errors.is_empty():
		return ""
	var texts := PackedStringArray()
	for e: DataError in errors.slice(0, 3):
		texts.append(e.to_text())
	if errors.size() > 3:
		texts.append("… (%d Fehler)" % errors.size())
	return " · ".join(texts)


## Gelöschte Zeilen fehlen in der neuen Fassung, geänderte und neue haben die
## Soll-Werte. "" oder Grund.
static func _verify_rows(table: String, schema: TableSchema, patched: Dictionary, data_set: DataSet) -> String:
	# Gelöschte Zeilen (#139) fehlen in der neuen Fassung.
	for key: String in patched.get("removed_keys", PackedStringArray()):
		if data_set.get_row(table, key) != null:
			return "Zeile ‚%s‘ steht noch in der neuen Fassung" % key
	var expected: Dictionary = patched["expected"]
	for key: String in expected:
		var row := data_set.get_row(table, key)
		if row == null:
			return "Zeile ‚%s‘ fehlt in der neuen Fassung" % key
		for column_name: String in expected[key]:
			if column_name == TableSchema.NOTE_COLUMN:
				continue
			var column := schema.get_column(column_name)
			var want := TableTextPatcher.parse_cell(column, expected[key][column_name])
			if not TableTextPatcher.values_equal(row.get_value(column_name), want[0]):
				return "Zeile ‚%s‘, Spalte %s hat nicht den Soll-Wert" % [key, column_name]
	return ""


## Alte Fassung sichern, älteste über backup_keep löschen. Pfad oder "".
func _backup(file: String, old_text: String) -> String:
	if DirAccess.make_dir_recursive_absolute(backup_dir) != OK and not DirAccess.dir_exists_absolute(backup_dir):
		return ""
	var name := file.get_file().get_basename()
	var stamp := Time.get_datetime_string_from_system(false, true).replace("-", "").replace(":", "").replace(" ", "-")
	# Name <tabelle>-JJJJMMTT-HHMMSS-NN.csv: sortiert nach Zeit, NN zählt
	# Speichervorgänge in derselben Sekunde.
	var n := 1
	for f in list_backups(name):
		if f.begins_with("%s-%s-" % [name, stamp]):
			n = maxi(n, f.get_basename().get_slice("-", f.get_basename().get_slice_count("-") - 1).to_int() + 1)
	var target := backup_dir.path_join("%s-%s-%02d.csv" % [name, stamp, n])
	if not _write_text(target, old_text):
		return ""
	var backups := list_backups(name)
	while backups.size() > backup_keep:
		DirAccess.remove_absolute(backup_dir.path_join(backups[0]))
		backups.remove_at(0)
	return target


## Sicherungen einer Tabelle (Dateinamen, älteste zuerst).
func list_backups(table_name: String) -> PackedStringArray:
	var result := PackedStringArray()
	for f in DirAccess.get_files_at(backup_dir):
		if f.begins_with(table_name + "-") and f.ends_with(".csv"):
			result.append(f)
	result.sort()
	return result


## text in <file>.tmp schreiben und über file umbenennen. "" oder Grund.
func write_and_replace(file: String, text: String) -> String:
	var tmp := file + ".tmp"
	if not _write_text(tmp, text):
		return "Temp-Datei %s nicht schreibbar" % tmp.trim_prefix("res://")
	if FileAccess.get_file_as_bytes(tmp) != text.to_utf8_buffer():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return "Temp-Datei %s fehlerhaft geschrieben" % tmp.trim_prefix("res://")
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(file))
	if err != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		# Unter Windows schlägt das Umbenennen fehl, solange ein Programm die
		# Datei offen hält (Excel).
		return LOCKED_REASON if lock_check.call(file) or err == ERR_FILE_CANT_OPEN or err == ERR_FILE_NO_PERMISSION \
				else "Umbenennen fehlgeschlagen (%s)" % error_string(err)
	return ""


static func _write_text(path: String, text: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(text.to_utf8_buffer())
	f.close()
	return true
