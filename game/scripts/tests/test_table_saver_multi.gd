extends TestSuite
## Weltenbauer W6a-3 (#179): TableSaver prüft mehrere geänderte Tabellen
## gemeinsam (check_tables, save_tables). Auf Kopien von npcs.csv,
## npc_rollen.csv und spawngruppen.csv unter user://; die echten Tabellen
## werden nur gelesen (Prüfsumme vorher/nachher).

const TABLE_DIR := "res://data/tables"
const DIR := "user://test_table_saver_multi"
const NEW_NPC := "test_haendlerin"

var _real_hashes: Dictionary = {}


func before_all() -> void:
	for f in DirAccess.get_files_at(TABLE_DIR):
		if f.ends_with(".csv"):
			_real_hashes[TABLE_DIR.path_join(f)] = FileAccess.get_md5(TABLE_DIR.path_join(f))
	_remove_dir(DIR)


func after_all() -> void:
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


## TableSaver, der npcs.csv, npc_rollen.csv und spawngruppen.csv in Kopien
## unter DIR/sub schreibt (andere Tabellen: Ordner, den es nicht gibt).
func _saver(sub: String) -> TableSaver:
	var dir := DIR.path_join(sub)
	_remove_dir(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	for table in ["npcs", "npc_rollen", "spawngruppen"]:
		var f := FileAccess.open(dir.path_join(table + ".csv"), FileAccess.WRITE)
		f.store_buffer(FileAccess.get_file_as_bytes(TABLE_DIR.path_join(table + ".csv")))
		f.close()
	var saver := TableSaver.new()
	saver.path_resolver = func(file: String) -> String:
		if file.get_file() in ["npcs.csv", "npc_rollen.csv", "spawngruppen.csv"]:
			return dir.path_join(file.get_file())
		return dir.path_join("nicht_erlaubt").path_join(file.get_file())
	saver.backup_dir = dir.path_join("sicherung")
	saver.check_dir = dir.path_join("pruefung")
	saver.reload_after_save = false
	return saver


func _npc_spec(id: String) -> Dictionary:
	return {"table": "npcs", "changes": [], "removed": [], "added": [{"key": id, "cells": {"id": id,
			"name": "Test Händlerin", "gesinnung": "freundlich", "farbe": "#808080", "groesse": "1",
			"begruessungen": "Willkommen, {name}!"}}]}


func _role_spec(npc: String, entries: Array) -> Dictionary:
	var added: Array = []
	for entry: Array in entries:
		added.append({"key": "%s|%s" % [npc, entry[0]], "cells": {"npc": npc, "rolle": entry[0], "parameter": entry[1],
				"text": "", "reihenfolge": str(entry[2])}})
	return {"table": "npc_rollen", "changes": [], "removed": [], "added": added}


# --- Anlegen ------------------------------------------------------------------------------

func test_neuer_npc_mit_rollen() -> void:
	var saver := _saver("anlegen")
	var npcs := saver.target_file("npcs")
	var roles := saver.target_file("npc_rollen")
	var old_npcs := FileAccess.get_file_as_string(npcs)
	var old_roles := FileAccess.get_file_as_string(roles)
	var specs := [_npc_spec(NEW_NPC), _role_spec(NEW_NPC, [["haendler", "dorfhaendler", 1], ["einfach", "", 2]])]
	# Einzeln scheitert die Rolle am Verweis auf den neuen NPC.
	var single := saver.check_table("npc_rollen", [], specs[1]["added"])
	check(not single["ok"], "einzeln: Verweis auf den neuen NPC scheitert")
	# Gemeinsam besteht alles.
	var checked := saver.check_tables(specs)
	check(checked["ok"], "gemeinsam ok: %s" % checked["error"])
	check_equal(checked["error"], "", "kein Grund")
	check(checked["tables"]["npcs"]["ok"] and checked["tables"]["npc_rollen"]["ok"], "beide Tabellen ok")
	check_equal(FileAccess.get_file_as_string(npcs), old_npcs, "Trockenlauf schreibt npcs.csv nicht")
	check_equal(FileAccess.get_file_as_string(roles), old_roles, "Trockenlauf schreibt npc_rollen.csv nicht")
	check(checked["tables"]["npc_rollen"]["key_lines"].has("%s|haendler" % NEW_NPC), "Zeile der neuen Rolle bekannt")
	# Schreiben.
	var results := saver.save_tables(specs)
	check_equal(results.size(), 2, "zwei Ergebnisse")
	for result in results:
		check(result["ok"], "%s geschrieben: %s" % [result["table"], result["error"]])
		check(String(result["backup"]).begins_with(saver.backup_dir), "%s: Sicherung" % result["table"])
	var new_roles := FileAccess.get_file_as_string(roles)
	check(new_roles.contains("%s;haendler;dorfhaendler;;1;" % NEW_NPC), "Händler-Rolle geschrieben")
	check(new_roles.contains("%s;einfach;;;2;" % NEW_NPC), "Gesprächsrolle geschrieben")
	check(new_roles.begins_with(old_roles.strip_edges(false, true)), "alte Zeilen bytegleich vorne")
	check(FileAccess.get_file_as_string(npcs).contains(NEW_NPC + ";Test Händlerin;"), "NPC geschrieben")
	# Mit den geschriebenen Kopien gültig.
	var data := DataSet.load_all(Data.SCHEMA_DIR, Data.TABLE_DIR, {"npcs": npcs, "npc_rollen": roles})
	check(data.is_valid(), "Daten gültig: %s" % [data.errors.map(func(e: DataError) -> String: return e.to_text())])
	check(not data.warnings.any(func(w: DataError) -> bool: return w.message.contains("‚%s‘ hat keine Rolle" % NEW_NPC)),
			"keine Warnung „keine Rolle“")


# --- Fehler ---------------------------------------------------------------------------------

func test_fehler_in_zweiter_tabelle_schreibt_nichts() -> void:
	var saver := _saver("fehler")
	var npcs := saver.target_file("npcs")
	var roles := saver.target_file("npc_rollen")
	var old_npcs := FileAccess.get_file_as_string(npcs)
	var old_roles := FileAccess.get_file_as_string(roles)
	var specs := [_npc_spec(NEW_NPC), _role_spec(NEW_NPC, [["haendler", "gibt_es_nicht", 1]])]
	var checked := saver.check_tables(specs)
	check(not checked["ok"], "gemeinsam abgelehnt")
	check(checked["tables"]["npcs"]["ok"], "npcs.csv selbst in Ordnung")
	var role_result: Dictionary = checked["tables"]["npc_rollen"]
	check(not role_result["ok"], "npc_rollen.csv mit Fehler")
	check(role_result["errors"].any(func(e: DataError) -> bool: return e.column == "parameter"),
			"Fehler an der Spalte parameter")
	check(checked["error"].begins_with("npc_rollen.csv: "), "Grund nennt die Tabelle: %s" % checked["error"])
	var results := saver.save_tables(specs)
	check(results.any(func(r: Dictionary) -> bool: return not r["ok"]), "Speichern abgelehnt")
	check(results.all(func(r: Dictionary) -> bool: return r["backup"] == ""), "keine Sicherung, nichts geschrieben")
	check_equal(FileAccess.get_file_as_string(npcs), old_npcs, "npcs.csv unverändert")
	check_equal(FileAccess.get_file_as_string(roles), old_roles, "npc_rollen.csv unverändert")


## Fehler in einer Datei ohne Änderung (quests.csv) gehört zur ersten
## geänderten Tabelle: Rolle questgeber des Schmieds entfernen.
func test_fehler_in_unveraenderter_datei() -> void:
	var saver := _saver("quests")
	var base := {"npc": "schmied", "rolle": "questgeber", "parameter": "", "text": "", "reihenfolge": "1"}
	var specs := [{"table": "npc_rollen", "changes": [], "added": [], "removed": [{"key": "schmied|questgeber", "base": base}]}]
	var checked := saver.check_tables(specs)
	check(not checked["ok"], "abgelehnt")
	var result: Dictionary = checked["tables"]["npc_rollen"]
	check(not result["ok"], "der geänderten Tabelle zugeordnet")
	check(result["errors"].any(func(e: DataError) -> bool: return e.file.begins_with("quests")),
			"Fehler aus quests.csv: %s" % result["error"])


## Schreiben der zweiten Tabelle scheitert (gesperrt): die erste ist
## geschrieben und hat eine Sicherung zum Zurückspielen.
func test_schreiben_scheitert_bei_zweiter() -> void:
	var saver := _saver("gesperrt")
	var npcs := saver.target_file("npcs")
	var roles := saver.target_file("npc_rollen")
	var old_npcs := FileAccess.get_file_as_string(npcs)
	saver.lock_check = func(path: String) -> bool: return path.get_file() == "npc_rollen.csv"
	var results := saver.save_tables([_npc_spec(NEW_NPC), _role_spec(NEW_NPC, [["einfach", "", 1]])])
	check_equal(results.size(), 2, "endet mit dem gescheiterten Ergebnis")
	check(results[0]["ok"] and results[0]["backup"] != "", "npcs.csv geschrieben, mit Sicherung")
	check(not results[1]["ok"] and results[1]["locked"], "npc_rollen.csv gesperrt")
	check_equal(saver.restore(npcs, results[0]["backup"]), "", "zurückgespielt")
	check_equal(FileAccess.get_file_as_string(npcs), old_npcs, "npcs.csv wie vorher")
	check(not FileAccess.get_file_as_string(roles).contains(NEW_NPC), "npc_rollen.csv unverändert")


# --- Eine Tabelle -----------------------------------------------------------------------------

func test_eine_tabelle_wie_bisher() -> void:
	var saver := _saver("einzeln")
	var change := {"key": "training_banditen", "base": {"anzahl": "2", "respawn_s": "180"},
			"value": {"anzahl": "3", "respawn_s": "60"}}
	var single := saver.check_table("spawngruppen", [change])
	var multi := saver.check_tables([{"table": "spawngruppen", "changes": [change], "added": [], "removed": []}])
	check(single["ok"] and multi["ok"], "beide ok")
	var result: Dictionary = multi["tables"]["spawngruppen"]
	for key in ["count", "cells", "key_lines", "file", "warnings"]:
		check_equal(result[key], single[key], "gleiches Ergebnis: %s" % key)
	# Ungültig: beide lehnen ab.
	var bad := {"key": "training_banditen", "base": {"stufe_min": "3"}, "value": {"stufe_min": "9"}}
	check(not saver.check_table("spawngruppen", [bad])["ok"], "einzeln abgelehnt")
	check(not saver.check_tables([{"table": "spawngruppen", "changes": [bad]}])["ok"], "gemeinsam abgelehnt")
	# Ohne Änderung: ok, nichts zu tun.
	var empty := saver.check_tables([{"table": "spawngruppen", "changes": [], "added": [], "removed": []}])
	check(empty["ok"] and empty["tables"]["spawngruppen"]["count"] == 0, "ohne Änderung ok")
	var saved := saver.save_tables([{"table": "spawngruppen", "changes": [change], "added": [], "removed": []}])
	check(saved.size() == 1 and saved[0]["ok"], "geschrieben")
	check(FileAccess.get_file_as_string(saver.target_file("spawngruppen")).contains("training_banditen;trainingsgelaende;bandit:1;3;5;3;60;"),
			"Wert in der Kopie")
