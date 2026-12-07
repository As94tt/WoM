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
	var file := target_file(table)
	var result := {"ok": false, "table": table, "file": file, "count": changes.size() + added.size() + removed.size(),
			"cells": 0, "error": "", "stale": false, "locked": false, "backup": "", "errors": [],
			"warnings": PackedStringArray(), "key_lines": {}}
	if result["count"] == 0:
		result["ok"] = true
		return result
	var schema := load_schema(table)
	if schema == null:
		result["error"] = "Schema %s fehlt" % table
		return result
	if not FileAccess.file_exists(file):
		result["error"] = "Datei nicht gefunden"
		return result
	var decoded := TableTextPatcher.decode(FileAccess.get_file_as_bytes(file))
	var old_text: String = decoded["text"]
	if not decoded["ok"]:
		result["error"] = "Datei ist kein reiner UTF-8-Text (in Excel als „CSV UTF-8“ speichern)"
		return result
	# 1. Patchen.
	var patched := TableTextPatcher.patch(old_text, schema, changes, added, removed)
	if not patched["ok"]:
		result["error"] = patched["error"]
		result["stale"] = patched["stale"]
		return result
	var new_text: String = patched["text"]
	result["cells"] = patched["count"]
	result["key_lines"] = patched["key_lines"]
	# 2. Satzprüfung.
	var record_error := TableTextPatcher.verify(old_text, new_text, patched["changed_cells"],
			patched["added_records"], patched["removed_records"])
	if record_error != "":
		result["error"] = "Prüfung fehlgeschlagen: %s" % record_error
		return result
	# 3. Mit allen Tabellen laden und prüfen.
	var load_error := _verify_load(table, schema, new_text, patched, result)
	if load_error != "":
		result["error"] = "Prüfung fehlgeschlagen: %s" % load_error
		return result
	if dry_run or new_text == old_text:
		result["ok"] = true
		return result
	# 4. Gesperrt?
	if lock_check.call(file):
		result["error"] = LOCKED_REASON
		result["locked"] = true
		return result
	# 5. Sicherung.
	var backup := _backup(file, old_text)
	if backup == "":
		result["error"] = "Sicherung unter %s nicht möglich" % backup_dir
		return result
	result["backup"] = backup
	# 6. Temp-Datei und Umbenennen.
	var write_error := write_and_replace(file, new_text)
	if write_error != "":
		result["error"] = write_error
		result["locked"] = write_error == LOCKED_REASON
		return result
	result["ok"] = true
	return result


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
	var lines: Dictionary = {}
	for key: String in patched["key_lines"]:
		lines[int(patched["key_lines"][key])] = true
	for warning: DataError in data_set.warnings:
		if warning.file == schema.file_name() and lines.has(warning.line):
			result["warnings"].append(warning.to_text())
	if not data_set.is_valid():
		result["errors"] = data_set.errors
		var texts := PackedStringArray()
		for e: DataError in data_set.errors.slice(0, 3):
			texts.append(e.to_text())
		if data_set.errors.size() > 3:
			texts.append("… (%d Fehler)" % data_set.errors.size())
		return " · ".join(texts)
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
