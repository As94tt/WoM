extends TestSuite
## Tabellen-Schreiber (#107, W3a): TableTextPatcher (nur geänderte Zellen,
## BOM, Kommentare, Anführungszeichen, Zeilenenden, unveränderte Zeilen,
## ungültige Werte, veraltete Datei) und TableSaver auf Kopien unter
## user:// (Prüfung mit DataSet.load_all und Ersatzdatei, Sicherung, Temp-
## Datei, gesperrte Datei, Zurückspielen). Die echten Tabellen unter
## data/tables werden nur gelesen (Prüfsumme vorher/nachher).

const TABLE_DIR := "res://data/tables"
const SPAWN := "res://data/tables/spawngruppen.csv"
const DIR := "user://test_tabellen"

var _real_hashes: Dictionary = {}


func before_all() -> void:
	for f in DirAccess.get_files_at(TABLE_DIR):
		if f.ends_with(".csv"):
			_real_hashes[f] = FileAccess.get_md5(TABLE_DIR.path_join(f))
	_remove_dir(DIR)


func after_all() -> void:
	_remove_dir(DIR)
	_check_real_files_unchanged()


func _remove_dir(path: String) -> void:
	if not path.begins_with("user://test_") or not DirAccess.dir_exists_absolute(path):
		return
	for sub in DirAccess.get_directories_at(path):
		_remove_dir(path.path_join(sub))
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)


func _check_real_files_unchanged() -> void:
	for f: String in _real_hashes:
		check_equal(FileAccess.get_md5(TABLE_DIR.path_join(f)), _real_hashes[f], "echte Tabelle %s unverändert" % f)


## Kleines Schema: id (ID), stufe (INT), tempo (FLOAT), aktiv (BOOL), ziel
## (PAIRS mit INT), name (TEXT).
func _schema() -> TableSchema:
	var schema := TableSchema.new()
	schema.table = "probe"
	schema.key_columns = PackedStringArray(["id"])
	var specs := [["id", ColumnSchema.Type.ID, true], ["stufe", ColumnSchema.Type.INT, true],
			["tempo", ColumnSchema.Type.FLOAT, false], ["aktiv", ColumnSchema.Type.BOOL, false],
			["ziel", ColumnSchema.Type.PAIRS, false], ["name", ColumnSchema.Type.TEXT, false]]
	for spec: Array in specs:
		var column := ColumnSchema.new()
		column.name = spec[0]
		column.type = spec[1]
		column.required = spec[2]
		if column.name == "stufe":
			column.has_min = true
			column.min_value = 1
		if column.type == ColumnSchema.Type.PAIRS:
			column.item_type = ColumnSchema.Type.INT
		schema.columns.append(column)
	return schema


const SAMPLE := "﻿# Kommentar; mit \"Anführung\" und Semikolon\nid;stufe;tempo;aktiv;ziel;name;notiz\nwolf;3;1,5;ja;a:1|b:2;\"Wolf; grau\";alt\n# mittendrin\n\nbaer;7;2;nein;;Bär;\nfuchs;1\n"


func _change(key: String, base: Dictionary, value: Dictionary) -> Dictionary:
	return {"key": key, "base": base, "value": value}


func _diff_lines(a: String, b: String) -> PackedInt32Array:
	var la := a.split("\n")
	var lb := b.split("\n")
	var result := PackedInt32Array()
	for i in maxi(la.size(), lb.size()):
		if i >= la.size() or i >= lb.size() or la[i] != lb[i]:
			result.append(i)
	return result


func test_nur_geaenderte_zelle_bom_und_kommentare_bleiben() -> void:
	var schema := _schema()
	var result := TableTextPatcher.patch(SAMPLE, schema, [_change("baer", {"stufe": "7"}, {"stufe": "8"})])
	check(result["ok"], "gepatcht: %s" % result["error"])
	var text: String = result["text"]
	check(text.begins_with("﻿# Kommentar; mit \"Anführung\""), "BOM und Kommentarzeile bleiben")
	check_equal(_diff_lines(SAMPLE, text), PackedInt32Array([5]), "nur die Zeile von baer")
	check_equal(text.split("\n")[5], "baer;8;2;nein;;Bär;", "nur die Zelle stufe")
	check_equal(TableTextPatcher.verify(SAMPLE, text, result["changed_cells"]), "", "Prüfung 1 besteht")
	check_equal(int(result["key_lines"]["baer"]), 6, "Zeile von baer (ab 1)")
	check_equal(result["count"], 1, "eine Zelle")
	# Unverändert: identisch.
	check_equal(TableTextPatcher.patch(SAMPLE, schema, [])["text"], SAMPLE, "ohne Änderungen identisch")


func test_anfuehrungszeichen_und_semikolon() -> void:
	var schema := _schema()
	# Zelle neben einer Zelle in Anführungszeichen ändern: die bleibt wörtlich.
	var result := TableTextPatcher.patch(SAMPLE, schema, [_change("wolf", {"stufe": "3"}, {"stufe": "4"})])
	check_equal(String(result["text"]).split("\n")[2], "wolf;4;1,5;ja;a:1|b:2;\"Wolf; grau\";alt",
			"Text in Anführungszeichen bleibt wörtlich")
	# Neuer Text mit Semikolon und Anführungszeichen wird geschützt.
	var quoted := TableTextPatcher.patch(SAMPLE, schema,
			[_change("baer", {"name": "Bär"}, {"name": "Der \"große\"; Bär"})])
	check(quoted["ok"], "Text mit Semikolon: %s" % quoted["error"])
	check_equal(String(quoted["text"]).split("\n")[5], "baer;7;2;nein;;\"Der \"\"große\"\"; Bär\";",
			"in Anführungszeichen, \"\" verdoppelt")
	var cells := TableTextPatcher.row_cells(quoted["text"], schema, "baer")
	check_equal(cells.get("name", ""), "Der \"große\"; Bär", "liest sich zurück wie get_csv_line")
	check_equal(TableTextPatcher.quote_cell("einfach"), "einfach", "ohne Sonderzeichen ohne Anführungszeichen")
	check_equal(TableTextPatcher.quote_cell(" rand"), "\" rand\"", "Leerzeichen am Rand geschützt")
	# Notiz-Spalte (nicht im Schema) ist freier Text.
	var note := TableTextPatcher.patch(SAMPLE, schema, [_change("wolf", {"notiz": "alt"}, {"notiz": "neu; mit Semikolon"})])
	check_equal(String(note["text"]).split("\n")[2], "wolf;3;1,5;ja;a:1|b:2;\"Wolf; grau\";\"neu; mit Semikolon\"",
			"Notiz geändert")


func test_zeilenenden_crlf_und_fehlende_zellen() -> void:
	var schema := _schema()
	var crlf := SAMPLE.replace("\n", "\r\n")
	var result := TableTextPatcher.patch(crlf, schema, [_change("baer", {"tempo": "2"}, {"tempo": "2,25"})])
	check(result["ok"], "CRLF gepatcht")
	check_equal(String(result["text"]).split("\r\n")[5], "baer;7;2,25;nein;;Bär;", "CRLF bleibt, Komma")
	check_equal(String(result["text"]).count("\r\n"), crlf.count("\r\n"), "gleich viele Zeilenenden")
	check_equal(TableTextPatcher.verify(crlf, result["text"], result["changed_cells"]), "", "Prüfung 1 mit CRLF")
	# Zeile mit weniger Zellen als die Kopfzeile: fehlende werden angehängt.
	var short := TableTextPatcher.patch(SAMPLE, schema, [_change("fuchs", {"name": ""}, {"name": "Fuchs"})])
	check(short["ok"], "kurze Zeile: %s" % short["error"])
	check_equal(String(short["text"]).split("\n")[6], "fuchs;1;;;;Fuchs", "Zellen bis name angehängt")
	check_equal(TableTextPatcher.verify(SAMPLE, short["text"], short["changed_cells"]), "", "Prüfung 1 kurze Zeile")


func test_schreibweise_nach_schema() -> void:
	var schema := _schema()
	var pairs := schema.get_column("ziel")
	check_equal(TableTextPatcher.format_value(pairs, {"wolf_jung": 3, "grauschnauze": 1}), "wolf_jung:3|grauschnauze:1",
			"Werte-Paare")
	check_equal(TableTextPatcher.format_value(schema.get_column("tempo"), 1.5), "1,5", "Kommazahl mit Komma")
	check_equal(TableTextPatcher.format_value(schema.get_column("tempo"), 180.0), "180", "ganze Kommazahl ohne ,0")
	check_equal(TableTextPatcher.format_value(schema.get_column("aktiv"), true), "ja", "ja")
	check_equal(TableTextPatcher.format_value(schema.get_column("aktiv"), false), "nein", "nein")
	check_equal(TableTextPatcher.normalize(schema.get_column("tempo"), " 2.50 "), ["2,5", ""], "Eingabe vereinheitlicht")
	check_equal(TableTextPatcher.normalize(pairs, "a: 2 | b:1"), ["a:2|b:1", ""], "Paare vereinheitlicht")
	check_equal(TableTextPatcher.normalize(schema.get_column("name"), ""), ["", ""], "leer bleibt leer")
	# Gleicher Wert in anderer Schreibweise: Zelle bleibt.
	var same := TableTextPatcher.patch(SAMPLE, schema, [_change("wolf", {"tempo": "1,5"}, {"tempo": "1.5"})])
	check_equal(same["text"], SAMPLE, "1.5 = 1,5: nichts geändert")


func test_ungueltige_werte() -> void:
	var schema := _schema()
	var stufe := schema.get_column("stufe")
	check(TableTextPatcher.normalize(stufe, "drei")[1] != "", "keine Ganzzahl")
	check(String(TableTextPatcher.normalize(stufe, "0")[1]).contains("Minimum"), "unter dem Minimum")
	check(String(TableTextPatcher.normalize(stufe, "")[1]).contains("Pflichtfeld"), "Pflichtfeld leer")
	check(TableTextPatcher.normalize(schema.get_column("ziel"), "a:1|a:2")[1] != "", "doppelter Schlüssel")
	check(TableTextPatcher.normalize(schema.get_column("ziel"), "a:x")[1] != "", "Wert keine Zahl")
	var result := TableTextPatcher.patch(SAMPLE, schema, [_change("wolf", {"stufe": "3"}, {"stufe": "drei"})])
	check(not result["ok"] and result["text"] == SAMPLE, "ungültiger Wert: nichts gepatcht")
	var missing := TableTextPatcher.patch(SAMPLE, schema, [_change("wolf", {"gibts": ""}, {"gibts": "1"})])
	check(not missing["ok"] and String(missing["error"]).contains("gibts"), "unbekannte Spalte")


func test_veraltete_datei() -> void:
	var schema := _schema()
	# Basiswert 3 vom Start, in der Datei steht inzwischen 5 (in Excel geändert).
	var changed := SAMPLE.replace("wolf;3;", "wolf;5;")
	var result := TableTextPatcher.patch(changed, schema, [_change("wolf", {"stufe": "3"}, {"stufe": "4"})])
	check(not result["ok"] and result["stale"], "veraltet erkannt")
	check_equal(result["text"], changed, "nichts gepatcht")
	# Andere Zelle derselben Zeile geändert: nur die eigene Zelle zählt.
	var other := SAMPLE.replace("wolf;3;1,5;", "wolf;3;9;")
	var ok := TableTextPatcher.patch(other, schema, [_change("wolf", {"stufe": "3"}, {"stufe": "4"})])
	check(ok["ok"], "fremde Zelle geändert: eigene Zelle passt noch")
	var gone := TableTextPatcher.patch(SAMPLE.replace("baer;", "luchs;"), schema,
			[_change("baer", {"stufe": "7"}, {"stufe": "8"})])
	check(not gone["ok"] and gone["stale"], "Zeile fehlt: veraltet")
	# Prüfung 1 findet fremde Änderungen.
	check(TableTextPatcher.verify(SAMPLE, SAMPLE.replace("# mittendrin", "# anders"), {}) != "",
			"Prüfung 1: Kommentar verändert")


func test_echte_spawngruppen_lesen_und_patchen() -> void:
	var bytes := FileAccess.get_file_as_bytes(SPAWN)
	var text: String = TableTextPatcher.decode(bytes)["text"]
	var schema := load("res://data/schemas/spawngruppen.tres") as TableSchema
	var row := Data.spawngruppe(&"training_woelfe")
	var cells := TableTextPatcher.row_cells(text, schema, "training_woelfe")
	for column in schema.columns:
		check(TableTextPatcher.same_value(column, cells.get(column.name, ""), TableTextPatcher.row_text(row, column)),
				"Spalte %s: Datei = Daten" % column.name)
	var source := text
	var result := TableTextPatcher.patch(source, schema, [_change("training_woelfe",
			{"gegner": "wolf_jung:1", "stufe_max": "3"}, {"gegner": "wolf_jung:3|grauschnauze:1", "stufe_max": "4"})])
	check(result["ok"], "gepatcht: %s" % result["error"])
	var new_text: String = result["text"]
	check(new_text.begins_with(TableTextPatcher.BOM), "BOM bleibt")
	var diff := _diff_lines(source, new_text)
	check_equal(diff.size(), 1, "eine Zeile geändert")
	check_equal(new_text.split("\n")[diff[0]],
			"training_woelfe;trainingsgelaende;wolf_jung:3|grauschnauze:1;1;4;4;180;ja;grauschnauze;6;15;0;0;;Rudel, 15 % Chance je Erscheinen auf Grauschnauze",
			"nur gegner und stufe_max")
	check(text != "", "Datei lesbar")


# --- TableSaver ------------------------------------------------------------------

## Kopie von spawngruppen.csv in DIR/sub und ein Saver, der dorthin schreibt.
func _saver(sub: String) -> TableSaver:
	var dir := DIR.path_join(sub)
	_remove_dir(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	var copy := dir.path_join("spawngruppen.csv")
	var f := FileAccess.open(copy, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(SPAWN))
	f.close()
	var saver := TableSaver.new()
	saver.path_resolver = func(_file: String) -> String: return copy
	saver.backup_dir = dir.path_join("sicherung")
	saver.check_dir = dir.path_join("pruefung")
	saver.reload_after_save = false
	return saver


func test_speichern_auf_kopie() -> void:
	var saver := _saver("speichern")
	var copy := saver.target_file("spawngruppen")
	var old_text := FileAccess.get_file_as_string(copy)
	var changes := [_change("training_banditen", {"anzahl": "2", "respawn_s": "180"}, {"anzahl": "3", "respawn_s": "60"})]
	var dry := saver.check_table("spawngruppen", changes)
	check(dry["ok"], "Trockenlauf ok: %s" % dry["error"])
	check_equal(FileAccess.get_file_as_string(copy), old_text, "Trockenlauf schreibt nichts")
	var result := saver.save_table("spawngruppen", changes)
	check(result["ok"], "gespeichert: %s" % result["error"])
	var new_text := FileAccess.get_file_as_string(copy)
	var diff := _diff_lines(old_text, new_text)
	check_equal(diff.size(), 1, "eine Zeile geändert")
	check_equal(new_text.split("\n")[diff[0]], "training_banditen;trainingsgelaende;bandit:1;3;5;3;60;ja;;0;0;0;0;;",
			"anzahl und respawn_s")
	check_equal(FileAccess.get_file_as_bytes(copy).slice(0, 3), PackedByteArray([0xEF, 0xBB, 0xBF]), "BOM bleibt")
	check(String(result["backup"]).begins_with(saver.backup_dir), "Sicherung angelegt")
	check_equal(FileAccess.get_file_as_string(result["backup"]), old_text, "Sicherung = alte Fassung")
	check(not FileAccess.file_exists(copy + ".tmp"), "keine Temp-Datei übrig")
	check_equal(DirAccess.get_files_at(saver.check_dir).size(), 0, "keine Ersatzdatei übrig")
	# Neu laden mit der Kopie als Ersatzdatei: Werte gelten.
	var data := DataSet.load_all(Data.SCHEMA_DIR, Data.TABLE_DIR, {"spawngruppen": copy})
	check(data.is_valid(), "Kopie besteht die Datenprüfung")
	var row := data.get_row("spawngruppen", "training_banditen")
	check_equal(row.get_value("anzahl"), 3, "anzahl neu")
	check_near(float(row.get_value("respawn_s")), 60.0, 0.001, "respawn_s neu")
	# Zurückspielen.
	check_equal(saver.restore(copy, result["backup"]), "", "zurückgespielt")
	check_equal(FileAccess.get_file_as_string(copy), old_text, "wieder die alte Fassung")


func test_pruefung_lehnt_ab() -> void:
	var saver := _saver("pruefung")
	var copy := saver.target_file("spawngruppen")
	var old_text := FileAccess.get_file_as_string(copy)
	# Stufe min größer als max: einzeln gültig, die Gesamtprüfung lehnt ab.
	var result := saver.save_table("spawngruppen", [_change("training_woelfe", {"stufe_min": "1"}, {"stufe_min": "5"})])
	check(not result["ok"], "abgelehnt")
	check(String(result["error"]).contains("stufe_min"), "Grund nennt stufe_min: %s" % result["error"])
	check(not (result["errors"] as Array).is_empty() and (result["errors"][0] as DataError).column == "stufe_min",
			"Fehler mit Spalte")
	check_equal(FileAccess.get_file_as_string(copy), old_text, "Datei unverändert")
	check(not DirAccess.dir_exists_absolute(saver.backup_dir) or DirAccess.get_files_at(saver.backup_dir).is_empty(),
			"keine Sicherung")
	# Verweis auf einen Gegner, den es nicht gibt.
	var bad_ref := saver.check_table("spawngruppen", [_change("training_woelfe", {"gegner": "wolf_jung:1"},
			{"gegner": "einhorn:1"})])
	check(not bad_ref["ok"] and String(bad_ref["error"]).contains("einhorn"), "unbekannter Gegner")
	# Veraltete Datei.
	var f := FileAccess.open(copy, FileAccess.WRITE)
	f.store_string(old_text.replace("training_hexer;trainingsgelaende;banditenhexer:1;4;6;1;",
			"training_hexer;trainingsgelaende;banditenhexer:1;4;6;2;"))
	f.close()
	var stale := saver.save_table("spawngruppen", [_change("training_hexer", {"anzahl": "1"}, {"anzahl": "3"})])
	check(not stale["ok"] and stale["stale"], "veraltete Datei nicht geschrieben")
	check(String(stale["error"]).contains("seit dem Start geändert"), "Grund")


func test_gesperrte_datei() -> void:
	var saver := _saver("gesperrt")
	var copy := saver.target_file("spawngruppen")
	var old_text := FileAccess.get_file_as_string(copy)
	check(not TableSaver.is_locked(copy), "Kopie ist nicht gesperrt")
	saver.lock_check = func(_path: String) -> bool: return true
	var changes := [_change("training_hexer", {"anzahl": "1"}, {"anzahl": "2"})]
	check(saver.check_table("spawngruppen", changes)["ok"], "Trockenlauf ok (prüft keine Sperre)")
	var result := saver.save_table("spawngruppen", changes)
	check(not result["ok"] and result["locked"], "gesperrt erkannt")
	check_equal(result["error"], TableSaver.LOCKED_REASON, "klare Meldung")
	check(String(result["error"]).contains("Excel"), "nennt Excel")
	check_equal(FileAccess.get_file_as_string(copy), old_text, "Datei unverändert")


func test_sicherungen_hoechstens_fuenf() -> void:
	var saver := _saver("sicherungen")
	var anzahl := 1
	for i in 7:
		var result := saver.save_table("spawngruppen", [_change("training_hexer", {"anzahl": str(anzahl)},
				{"anzahl": str(anzahl + 1)})])
		check(result["ok"], "Speichern %d ok: %s" % [i, result["error"]])
		anzahl += 1
	var backups := saver.list_backups("spawngruppen")
	check_equal(backups.size(), 5, "nur die letzten 5 Sicherungen")
	check(FileAccess.get_file_as_string(saver.backup_dir.path_join(backups[4])).contains("banditenhexer:1;4;6;7;"),
			"jüngste Sicherung = Fassung vor dem letzten Speichern")
	check(FileAccess.get_file_as_string(saver.target_file("spawngruppen")).contains("banditenhexer:1;4;6;8;"),
			"Datei hat den letzten Stand")


# --- Zeilen anlegen und löschen (#139, W3b) ------------------------------------------

func _added(key: String, cells: Dictionary) -> Dictionary:
	return {"key": key, "cells": cells}


func _removed(key: String, base: Dictionary) -> Dictionary:
	return {"key": key, "base": base}


func test_zeile_anlegen_hinter_letzter_datenzeile() -> void:
	var schema := _schema()
	# Kommentar und Leerzeile am Ende: die neue Zeile kommt davor.
	var source := SAMPLE + "# Ende\n\n"
	var result := TableTextPatcher.patch(source, schema, [], [_added("luchs", {"stufe": "4", "aktiv": "ja",
			"name": "Luchs; flink"})])
	check(result["ok"], "angelegt: %s" % result["error"])
	var lines := String(result["text"]).split("\n")
	check_equal(lines[7], "luchs;4;;ja;;\"Luchs; flink\";", "alle Spalten der Kopfzeile, Schutz bei Semikolon")
	check_equal(lines[6], "fuchs;1", "hinter der letzten Datenzeile")
	check_equal(lines[8], "# Ende", "Kommentar am Ende bleibt dahinter")
	check(String(result["text"]).begins_with(TableTextPatcher.BOM), "BOM bleibt")
	check_equal(result["added_records"], PackedInt32Array([7]), "neuer Satz")
	check_equal(int(result["key_lines"]["luchs"]), 8, "Zeile des neuen Schlüssels")
	check_equal(TableTextPatcher.verify(source, result["text"], result["changed_cells"], result["added_records"],
			result["removed_records"]), "", "Prüfung 1 kennt neue Zeilen")
	check(TableTextPatcher.verify(source, result["text"], result["changed_cells"]) != "",
			"ohne Angabe der neuen Zeile schlägt Prüfung 1 an")
	check_equal(TableTextPatcher.row_cells(result["text"], schema, "luchs").get("name", ""), "Luchs; flink",
			"liest sich zurück")
	# Mehrere neue Zeilen in Reihenfolge, zusammen mit einer Zellenänderung an derselben Stelle.
	var two := TableTextPatcher.patch(SAMPLE, schema, [_change("fuchs", {"name": ""}, {"name": "Fuchs"})],
			[_added("luchs", {"stufe": "4"}), _added("dachs", {"stufe": "2"})])
	check(two["ok"], "zwei neue: %s" % two["error"])
	var two_lines := String(two["text"]).split("\n")
	check_equal([two_lines[6], two_lines[7], two_lines[8]], ["fuchs;1;;;;Fuchs", "luchs;4;;;;;", "dachs;2;;;;;"],
			"geänderte Zeile, dann die neuen in Reihenfolge")
	check_equal(TableTextPatcher.verify(SAMPLE, two["text"], two["changed_cells"], two["added_records"],
			two["removed_records"]), "", "Prüfung 1 mit Änderung und neuen Zeilen")


func test_zeile_anlegen_crlf_und_ohne_zeilenende() -> void:
	var schema := _schema()
	var crlf := SAMPLE.replace("\n", "\r\n")
	var result := TableTextPatcher.patch(crlf, schema, [], [_added("luchs", {"stufe": "4"})])
	check(result["ok"], "CRLF angelegt")
	check_equal(String(result["text"]).split("\r\n")[7], "luchs;4;;;;;", "neue Zeile")
	check_equal(String(result["text"]).count("\r\n"), crlf.count("\r\n") + 1, "Zeilenende wie die Datei (CRLF)")
	check(not String(result["text"]).replace("\r\n", "").contains("\n"), "kein einzelnes LF")
	check_equal(TableTextPatcher.verify(crlf, result["text"], {}, result["added_records"], result["removed_records"]),
			"", "Prüfung 1 mit CRLF")
	# Datei ohne Zeilenende am Schluss.
	var bare := SAMPLE.trim_suffix("\n")
	var tail := TableTextPatcher.patch(bare, schema, [], [_added("luchs", {"stufe": "4"})])
	check(String(tail["text"]).ends_with("fuchs;1\nluchs;4;;;;;"), "angehängt mit LF davor")
	check_equal(TableTextPatcher.verify(bare, tail["text"], {}, tail["added_records"], tail["removed_records"]), "",
			"Prüfung 1 ohne Zeilenende")


func test_zeile_anlegen_abgelehnt() -> void:
	var schema := _schema()
	var exists := TableTextPatcher.patch(SAMPLE, schema, [], [_added("wolf", {"stufe": "1"})])
	check(not exists["ok"] and exists["stale"], "Schlüssel steht schon in der Datei: veraltet")
	check_equal(exists["text"], SAMPLE, "nichts gepatcht")
	var invalid := TableTextPatcher.patch(SAMPLE, schema, [], [_added("luchs", {"stufe": "0"})])
	check(not invalid["ok"] and String(invalid["error"]).contains("stufe"), "ungültiger Wert")
	var required := TableTextPatcher.patch(SAMPLE, schema, [], [_added("luchs", {})])
	check(not required["ok"] and String(required["error"]).contains("Pflichtfeld"), "Pflichtfeld fehlt")
	var unknown := TableTextPatcher.patch(SAMPLE, schema, [], [_added("luchs", {"stufe": "1", "gibts": "x"})])
	check(not unknown["ok"] and String(unknown["error"]).contains("gibts"), "unbekannte Spalte")
	var twice := TableTextPatcher.patch(SAMPLE, schema, [], [_added("luchs", {"stufe": "1"}),
			_added("luchs", {"stufe": "2"})])
	check(not twice["ok"], "doppelt angelegt")


func test_zeile_loeschen() -> void:
	var schema := _schema()
	# baer steht unter Kommentar und Leerzeile: die bleiben stehen.
	var result := TableTextPatcher.patch(SAMPLE, schema, [], [], [_removed("baer", {"stufe": "7", "name": "Bär"})])
	check(result["ok"], "gelöscht: %s" % result["error"])
	check_equal(result["text"], SAMPLE.replace("baer;7;2;nein;;Bär;\n", ""), "nur der Satz samt Zeilenende fällt weg")
	check_equal(result["removed_records"], PackedInt32Array([5]), "gelöschter Satz (alter Text)")
	check_equal(TableTextPatcher.verify(SAMPLE, result["text"], {}, result["added_records"], result["removed_records"]),
			"", "Prüfung 1 kennt gelöschte Zeilen")
	check(TableTextPatcher.verify(SAMPLE, result["text"], {}) != "", "ohne Angabe schlägt Prüfung 1 an")
	# Letzte Zeile ohne Zeilenende: das Zeilenende davor fällt weg.
	var bare := SAMPLE.trim_suffix("\n")
	var last := TableTextPatcher.patch(bare, schema, [], [], [_removed("fuchs", {"stufe": "1"})])
	check_equal(last["text"], bare.trim_suffix("\nfuchs;1"), "letzte Zeile ohne Zeilenende")
	check_equal(TableTextPatcher.verify(bare, last["text"], {}, last["added_records"], last["removed_records"]), "",
			"Prüfung 1 letzte Zeile")
	# CRLF: auch das CR fällt weg.
	var crlf := SAMPLE.replace("\n", "\r\n")
	var crlf_result := TableTextPatcher.patch(crlf, schema, [], [], [_removed("wolf", {})])
	check_equal(crlf_result["text"], crlf.replace("wolf;3;1,5;ja;a:1|b:2;\"Wolf; grau\";alt\r\n", ""), "CRLF")
	# Löschen und anlegen zusammen: die neue Zeile kommt hinter die letzte übrige.
	var both := TableTextPatcher.patch(SAMPLE, schema, [], [_added("luchs", {"stufe": "4"})],
			[_removed("fuchs", {"stufe": "1"})])
	check(String(both["text"]).ends_with("baer;7;2;nein;;Bär;\nluchs;4;;;;;\n"), "Löschen und Anlegen zusammen")
	check_equal(TableTextPatcher.verify(SAMPLE, both["text"], {}, both["added_records"], both["removed_records"]), "",
			"Prüfung 1 mit beidem")


func test_zeile_loeschen_veraltet() -> void:
	var schema := _schema()
	var changed := TableTextPatcher.patch(SAMPLE.replace("baer;7;", "baer;9;"), schema, [], [],
			[_removed("baer", {"stufe": "7"})])
	check(not changed["ok"] and changed["stale"], "andere Werte in der Datei: veraltet")
	var gone := TableTextPatcher.patch(SAMPLE, schema, [], [], [_removed("luchs", {})])
	check(not gone["ok"] and gone["stale"], "Zeile fehlt: veraltet")
	var both := TableTextPatcher.patch(SAMPLE, schema, [_change("baer", {"stufe": "7"}, {"stufe": "8"})], [],
			[_removed("baer", {})])
	check(not both["ok"], "zugleich geändert und gelöscht")


func test_speichern_neue_und_geloeschte_zeile_auf_kopie() -> void:
	var saver := _saver("anlegen")
	var copy := saver.target_file("spawngruppen")
	var old_text := FileAccess.get_file_as_string(copy)
	var cells := {"gebiet": "wolfswiese", "gegner": "wolf_jung:1", "stufe_min": "2", "stufe_max": "4", "anzahl": "4",
			"respawn_s": "60", "gemeinsamer_angriff": "nein", "selten_stufe": "0", "selten_chance": "0",
			"selten_zeit_min_s": "0", "selten_zeit_max_s": "0"}
	var result := saver.save_table("spawngruppen", [], [_added("wolfswiese_wolf_jung", cells)],
			[_removed("training_hexer", {"anzahl": "1"})])
	check(result["ok"], "gespeichert: %s" % result["error"])
	check_equal(result["count"], 2, "zwei Zeilen")
	var new_text := FileAccess.get_file_as_string(copy)
	var lines := new_text.split("\n")
	check_equal(lines.size(), old_text.split("\n").size(), "eine weg, eine dazu")
	check(not new_text.contains("training_hexer"), "Hexer-Zeile weg")
	check(new_text.contains("# Testgelände (#36)"), "Kommentar bleibt")
	check_equal(lines[lines.size() - 2], "wolfswiese_wolf_jung;wolfswiese;wolf_jung:1;2;4;4;60;nein;;0;0;0;0;;",
			"neue Zeile am Ende")
	var data := DataSet.load_all(Data.SCHEMA_DIR, Data.TABLE_DIR, {"spawngruppen": copy})
	check(data.is_valid(), "Kopie besteht die Datenprüfung")
	check(data.get_row("spawngruppen", "training_hexer") == null, "gelöschte Zeile fehlt")
	check_equal(data.get_row("spawngruppen", "wolfswiese_wolf_jung").get_value("anzahl"), 4, "neue Zeile gilt")
	# Neue Zeile mit Verweis auf einen unbekannten Gegner: Prüfung lehnt ab.
	var bad := cells.duplicate()
	bad["gegner"] = "einhorn:1"
	var rejected := saver.check_table("spawngruppen", [], [_added("wolfswiese_einhorn", bad)])
	check(not rejected["ok"] and String(rejected["error"]).contains("einhorn"), "unbekannter Gegner")
	# Schlüssel steht schon in der Datei (z. B. zweimal gespeichert): veraltet.
	var again := saver.check_table("spawngruppen", [], [_added("wolfswiese_wolf_jung", cells)])
	check(not again["ok"] and again["stale"], "schon vorhanden: veraltet")
