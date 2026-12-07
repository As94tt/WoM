class_name TableTextPatcher
extends RefCounted
## Text-Patcher für Datentabellen (Ticket #107, W3a): ersetzt in einer
## CSV-Tabelle nur die geänderten Zellen einzelner Zeilen und lässt alles
## andere Zeichen für Zeichen gleich (BOM, Zeilenenden LF oder CRLF,
## Kommentarzeilen, Leerzeilen, Reihenfolge, Anführungszeichen anderer
## Zellen). Reine Textarbeit ohne Dateizugriff; Prüfen, Sichern und Schreiben
## übernimmt TableSaver. Allgemein gehalten, damit der Daten-Editor (W5b) ihn
## für jede Tabelle wiederverwendet.
##
## Gelesen wird wie TableReader (FileAccess.get_csv_line): Semikolon trennt
## Zellen, Anführungszeichen schützen Semikolons und Zeilenumbrüche („""“ in
## Anführungszeichen ist ein Anführungszeichen), Zeilen mit # am Anfang und
## leere Zeilen zählen nicht, die erste übrige Zeile ist die Kopfzeile.
##
## Schreibweise neuer Zellen (format_value, Antworten in #107, Frage 6):
## Ganzzahlen ohne Komma, Kommazahlen mit Komma („1,5“, ganze Werte ohne
## „,0“), Ja/Nein als „ja“/„nein“, Listen „a|b“, Werte-Paare
## „id:gewicht|id:gewicht“, Farben „#rrggbb“; Text mit Semikolon,
## Anführungszeichen oder Leerzeichen am Rand steht in Anführungszeichen.
##
## Eingabe sind Zeilenänderungen [{"key": "training_woelfe", "base": {Spalte:
## Text}, "value": {Spalte: Text}}, …] (BuildChanges.get_table_changes):
## Texte in Tabellen-Schreibweise, "" = leere Zelle. Schutz vor veralteter
## Datei: Weicht der Wert einer zu ändernden Zelle in der Datei vom
## Basiswert ab (verglichen wird der umgewandelte Wert, „1,5“ = „1.5“), wird
## nichts gepatcht.
##
## Seit W3b (#139) legt patch() außerdem ganze Zeilen an (added) und löscht
## sie (removed), siehe dort.

const DELIMITER := ";"
const QUOTE := "\""
const BOM := "﻿"

const STALE_REASON := "Zeile seit dem Start geändert (z. B. in Excel): Tabellen neu laden (F6) oder Spiel neu starten, Änderung wiederholen"


# --- Öffentliche Schnittstelle --------------------------------------------------

## Patcht text mit den Zeilenänderungen. Ergebnis:
## {"ok": bool, "text": String, "error": String, "stale": bool,
##  "changed_cells": {Satznummer (alter Text) → PackedInt32Array (Zellen)},
##  "key_lines": {Schlüssel → Zeilennummer (ab 1) im neuen Text},
##  "expected": {Schlüssel → {Spalte → Text}}, "count": geänderte Zellen,
##  "added_records": PackedInt32Array (neue Sätze, Nummern im neuen Text),
##  "removed_records": PackedInt32Array (gelöschte Sätze, Nummern im alten
##  Text), "removed_keys": PackedStringArray}.
## Bei ok == false ist text der unveränderte Eingabetext.
##
## Seit W3b (#139) zusätzlich Zeilen anlegen und löschen:
## - added: [{"key": "wolfswiese_wolf_jung", "cells": {Spalte: Text}}, …] in
##   dieser Reihenfolge. Die neuen Zeilen stehen hinter der letzten
##   Datenzeile (nicht hinter Kommentaren oder Leerzeilen am Ende), mit dem
##   Zeilenende der Datei (LF oder CRLF), alle Spalten der Kopfzeile in ihrer
##   Reihenfolge (fehlende Zellen leer, Schlüsselspalten aus dem Schlüssel).
##   Steht der Schlüssel schon in der Datei, gilt sie als veraltet.
## - removed: [{"key", "base": {Spalte: Text}}, …]: Der ganze Satz samt
##   Zeilenende fällt weg, Kommentarzeilen darüber bleiben stehen. Fehlt die
##   Zeile oder weicht eine Zelle vom Basiswert ab, gilt die Datei als
##   veraltet.
static func patch(text: String, schema: TableSchema, changes: Array, added: Array = [],
		removed: Array = []) -> Dictionary:
	var result := {"ok": false, "text": text, "error": "", "stale": false, "changed_cells": {},
			"key_lines": {}, "expected": {}, "count": 0, "added_records": PackedInt32Array(),
			"removed_records": PackedInt32Array(), "removed_keys": PackedStringArray()}
	var table := read_table(text, schema)
	if not table["ok"]:
		result["error"] = table["error"]
		return result
	var records: Array = table["records"]
	var header: Dictionary = table["header"]
	var rows: Dictionary = table["rows"]
	# --- Löschen (#139) ---
	var removed_keys: Dictionary = {}
	for entry: Dictionary in removed:
		var key := str(entry.get("key", ""))
		if removed_keys.has(key):
			result["error"] = "Zeile ‚%s‘ doppelt gelöscht" % key
			return result
		if not rows.has(key):
			result["error"] = "Zeile ‚%s‘ fehlt in %s (%s)" % [key, schema.file_name(), STALE_REASON]
			result["stale"] = true
			return result
		var record: Dictionary = records[rows[key]]
		var base: Dictionary = entry.get("base", {})
		for column_name: String in base:
			var column := column_of(schema, column_name)
			if column == null or not header.has(column_name):
				result["error"] = "Spalte %s gibt es in %s nicht" % [column_name, schema.file_name()]
				return result
			if not same_value(column, cell_value(text, record, header[column_name]), str(base[column_name])):
				result["error"] = STALE_REASON
				result["stale"] = true
				return result
		removed_keys[key] = rows[key]
	# --- Zellen ändern ---
	# Satznummer → {Zellennummer → neuer Rohtext}
	var replacements: Dictionary = {}
	var expected: Dictionary = {}
	for change: Dictionary in changes:
		var key := str(change.get("key", ""))
		if removed_keys.has(key):
			result["error"] = "Zeile ‚%s‘ zugleich geändert und gelöscht" % key
			return result
		if not rows.has(key):
			result["error"] = "Zeile ‚%s‘ fehlt in %s (%s)" % [key, schema.file_name(), STALE_REASON]
			result["stale"] = true
			return result
		var index: int = rows[key]
		var record: Dictionary = records[index]
		var base: Dictionary = change.get("base", {})
		var value: Dictionary = change.get("value", {})
		for column_name: String in value:
			var new_text := str(value[column_name])
			var base_text := str(base.get(column_name, ""))
			var column := column_of(schema, column_name)
			if column == null or not header.has(column_name):
				result["error"] = "Spalte %s gibt es in %s nicht" % [column_name, schema.file_name()]
				return result
			var check := parse_cell(column, new_text)
			if check[1] != "":
				result["error"] = "%s, %s: %s" % [key, column_name, check[1]]
				return result
			var cell: int = header[column_name]
			var current := cell_value(text, record, cell)
			if not same_value(column, current, base_text):
				result["error"] = STALE_REASON
				result["stale"] = true
				return result
			expected.get_or_add(key, {})[column_name] = new_text
			# Gleicher Wert (auch „1.5“ statt „1,5“): Zelle bleibt, wie sie ist.
			if same_value(column, current, new_text):
				continue
			replacements.get_or_add(index, {})[cell] = quote_cell(new_text)
	# --- Anlegen (#139) ---
	var new_lines := PackedStringArray()
	var added_keys: Dictionary = {}
	for entry: Dictionary in added:
		var key := str(entry.get("key", ""))
		if added_keys.has(key):
			result["error"] = "Zeile ‚%s‘ doppelt angelegt" % key
			return result
		if rows.has(key):
			result["error"] = "Zeile ‚%s‘ steht schon in %s (%s)" % [key, schema.file_name(), STALE_REASON]
			result["stale"] = true
			return result
		var built := _build_row(schema, header, records[table["header_index"]], text, key, entry.get("cells", {}))
		if built["error"] != "":
			result["error"] = built["error"]
			return result
		added_keys[key] = true
		new_lines.append(built["line"])
		expected[key] = built["cells"]
	# --- Bearbeitungen am alten Text: [Anfang, Ende, neuer Text, Vorrang] ---
	var edits: Array = []
	var count := 0
	var changed_cells: Dictionary = {}
	for index: int in replacements:
		var record: Dictionary = records[index]
		var cells: Array = record["cells"]
		var cell_map: Dictionary = replacements[index]
		var changed := PackedInt32Array()
		var tail := ""
		var last_cell := cells.size() - 1
		var cell_indices := cell_map.keys()
		cell_indices.sort()
		for cell: int in cell_indices:
			count += 1
			changed.append(cell)
			if cell < cells.size():
				var span: Dictionary = cells[cell]
				var start: int = span["start"]
				if index == 0 and cell == 0 and text.substr(start, 1) == BOM:
					start += 1
				edits.append([start, int(span["end"]), str(cell_map[cell]), 1])
			else:
				# Zeile hat weniger Zellen als die Kopfzeile: fehlende anhängen.
				tail += DELIMITER.repeat(cell - last_cell) + str(cell_map[cell])
				last_cell = cell
		if tail != "":
			edits.append([int(record["end"]), int(record["end"]), tail, 1])
		changed_cells[index] = changed
	for key: String in removed_keys:
		var index: int = removed_keys[key]
		var record: Dictionary = records[index]
		var to := _next_start(records, index, text.length())
		var from: int = record["start"]
		if to == int(record["end"]) and index > 0:
			# Letzter Satz ohne Zeilenende: das Zeilenende davor fällt weg.
			from = records[index - 1]["end"]
		edits.append([from, to, "", 0])
	if not new_lines.is_empty():
		var anchor := _last_data_record(text, records, table["header_index"], removed_keys.values())
		var at: int = records[anchor]["end"]
		var ending := _line_ending(text, records, anchor)
		var insert := ""
		for line in new_lines:
			insert += ending + line
		edits.append([at, at, insert, 2])
	# Von hinten nach vorn anwenden; an gleicher Stelle zuerst das längere
	# Stück, bei leeren Stücken zuerst die neuen Zeilen (Zellen kommen davor).
	edits.sort_custom(func(a: Array, b: Array) -> bool:
		if a[0] != b[0]:
			return a[0] > b[0]
		if a[1] != b[1]:
			return a[1] > b[1]
		return a[3] > b[3])
	var out := text
	for edit: Array in edits:
		out = out.substr(0, edit[0]) + str(edit[2]) + out.substr(edit[1])
	# Nummern der neuen und gelöschten Sätze, Zeilen der Schlüssel.
	var new_table := read_table(out, schema)
	var key_lines: Dictionary = {}
	var added_records := PackedInt32Array()
	for key: String in expected:
		if new_table["rows"].has(key):
			var index: int = new_table["rows"][key]
			key_lines[key] = new_table["records"][index]["line"]
			if added_keys.has(key):
				added_records.append(index)
	added_records.sort()
	var removed_records := PackedInt32Array(removed_keys.values())
	removed_records.sort()
	result["ok"] = true
	result["text"] = out
	result["changed_cells"] = changed_cells
	result["key_lines"] = key_lines
	result["expected"] = expected
	result["count"] = count
	result["added_records"] = added_records
	result["removed_records"] = removed_records
	result["removed_keys"] = PackedStringArray(removed_keys.keys())
	return result


## Prüfung 1: new_text hat dieselben Sätze wie old_text, dieselben Zeichen
## zwischen den Sätzen (Zeilenenden, BOM) und in jedem Satz dieselben Zellen,
## bis auf die Zellen aus changed_cells (patch(), Satznummern im alten Text).
## Seit #139 zählen neue (added_records, Nummern im neuen Text) und gelöschte
## Sätze (removed_records, Nummern im alten Text) nicht mit; nur vor einem
## neuen bzw. gelöschten letzten Satz darf ein Zeilenende kommen oder gehen.
## "" oder der Grund.
static func verify(old_text: String, new_text: String, changed_cells: Dictionary,
		added_records := PackedInt32Array(), removed_records := PackedInt32Array()) -> String:
	if old_text.begins_with(BOM) != new_text.begins_with(BOM):
		return "BOM verändert"
	var old_records := split_records(old_text)
	var new_records := split_records(new_text)
	var old_kept: Array[int] = []
	var new_kept: Array[int] = []
	for i in old_records.size():
		if not removed_records.has(i):
			old_kept.append(i)
	for j in new_records.size():
		if not added_records.has(j):
			new_kept.append(j)
	if old_kept.size() != new_kept.size() \
			or old_records.size() - removed_records.size() + added_records.size() != new_records.size():
		return "Satzzahl stimmt nicht (vorher %d, nachher %d, neu %d, gelöscht %d)" % [old_records.size(),
				new_records.size(), added_records.size(), removed_records.size()]
	for k in old_kept.size():
		var i := old_kept[k]
		var j := new_kept[k]
		var old_record: Dictionary = old_records[i]
		var new_record: Dictionary = new_records[j]
		var old_gap := old_text.substr(old_record["end"], _next_start(old_records, i, old_text.length()) - old_record["end"])
		var new_gap := new_text.substr(new_record["end"], _next_start(new_records, j, new_text.length()) - new_record["end"])
		if old_gap != new_gap:
			var appended := old_gap == "" and added_records.has(j + 1)
			var dropped := new_gap == "" and j == new_records.size() - 1 and removed_records.has(i + 1)
			if not appended and not dropped:
				return "Zeilenende nach Zeile %d verändert" % old_record["line"]
		var changed: PackedInt32Array = changed_cells.get(i, PackedInt32Array())
		if changed.is_empty():
			if _record_text(old_text, old_record) != _record_text(new_text, new_record):
				return "Unerwartete Änderung in Zeile %d" % old_record["line"]
			continue
		var old_cells: Array = old_record["cells"]
		var new_cells: Array = new_record["cells"]
		if new_cells.size() < old_cells.size():
			return "Zeile %d hat weniger Zellen" % old_record["line"]
		for c in new_cells.size():
			if changed.has(c):
				continue
			var a := _span_text(old_text, old_cells[c]) if c < old_cells.size() else ""
			if a != _span_text(new_text, new_cells[c]):
				return "Unerwartete Änderung in Zeile %d, Zelle %d" % [old_record["line"], c + 1]
	return ""


## Kopfzeile und Zeilen: {"ok", "error", "records": split_records(),
## "header": {Spalte → Zellennummer}, "header_index": Satznummer,
## "rows": {Schlüssel → Satznummer}}. Schlüssel wie DataSet (mehrere
## Schlüsselspalten mit „|“ verbunden).
static func read_table(text: String, schema: TableSchema) -> Dictionary:
	var result := {"ok": false, "error": "", "records": [], "header": {}, "header_index": -1, "rows": {}}
	var records := split_records(text)
	result["records"] = records
	var header: Dictionary = {}
	var rows: Dictionary = {}
	for i in records.size():
		var record: Dictionary = records[i]
		var values := record_values(text, record)
		if _is_blank_or_comment(values):
			continue
		if header.is_empty():
			for c in values.size():
				if values[c] != "" and not header.has(values[c]):
					header[values[c]] = c
			result["header_index"] = i
			continue
		var parts := PackedStringArray()
		for key_column in schema.key_columns:
			var c: int = header.get(key_column, -1)
			parts.append(values[c] if c >= 0 and c < values.size() else "")
		var key := DataSet.KEY_JOIN.join(parts)
		if not rows.has(key):
			rows[key] = i
	if header.is_empty():
		result["error"] = "%s hat keine Kopfzeile" % schema.file_name()
		return result
	for key_column in schema.key_columns:
		if not header.has(key_column):
			result["error"] = "Schlüsselspalte %s fehlt in %s" % [key_column, schema.file_name()]
			return result
	result["ok"] = true
	result["header"] = header
	result["rows"] = rows
	return result


## Zellen einer Zeile als Text (ohne Anführungszeichen, ohne Leerraum am Rand)
## über die Kopfzeile: {Spalte → Text}, {} wenn die Zeile fehlt. Auch die
## Spalte „notiz“.
static func row_cells(text: String, schema: TableSchema, key: String) -> Dictionary:
	var table := read_table(text, schema)
	if not table["ok"] or not table["rows"].has(key):
		return {}
	var record: Dictionary = table["records"][table["rows"][key]]
	var result := {}
	for column_name: String in table["header"]:
		result[column_name] = cell_value(text, record, table["header"][column_name])
	return result


## Sätze der Datei: [{"start", "end" (ohne Zeilenende), "line" (ab 1),
## "cells": [{"start", "end"}]}]. Ein Satz endet am Zeilenumbruch, außer ein
## Anführungszeichen ist noch offen (wie FileAccess.get_csv_line).
static func split_records(text: String) -> Array:
	var records: Array = []
	var n := text.length()
	var pos := 0
	var line := 1
	while pos < n:
		var start := pos
		var quotes := 0
		var lines_in := 0
		var end := pos
		var next := n
		while true:
			var nl := text.find("\n", end)
			var line_end := n if nl < 0 else nl
			quotes += text.substr(end, line_end - end).count(QUOTE)
			lines_in += 1
			if nl < 0:
				end = n
				next = n
				break
			if quotes % 2 == 0:
				end = nl
				next = nl + 1
				break
			end = nl + 1
		if end > start and text[end - 1] == "\r":
			end -= 1
		records.append({"start": start, "end": end, "line": line, "cells": _split_cells(text, start, end)})
		line += lines_in
		pos = next
	return records


## Texte aller Zellen eines Satzes (ohne Anführungszeichen, ohne Leerraum am
## Rand, ohne BOM).
static func record_values(text: String, record: Dictionary) -> PackedStringArray:
	var result := PackedStringArray()
	for c in (record["cells"] as Array).size():
		result.append(cell_value(text, record, c))
	return result


## Text einer Zelle wie TableReader ihn sieht ("" wenn es die Zelle nicht gibt).
static func cell_value(text: String, record: Dictionary, cell: int) -> String:
	var cells: Array = record["cells"]
	if cell < 0 or cell >= cells.size():
		return ""
	return unquote(_span_text(text, cells[cell])).trim_prefix(BOM).strip_edges()


## Rohtext einer Zelle ohne Anführungszeichen (wie get_csv_line).
static func unquote(raw: String) -> String:
	if not raw.contains(QUOTE):
		return raw
	var out := ""
	var in_quote := false
	var i := 0
	while i < raw.length():
		var c := raw[i]
		if c == QUOTE and in_quote and i + 1 < raw.length() and raw[i + 1] == QUOTE:
			out += QUOTE
			i += 1
		elif c == QUOTE:
			in_quote = not in_quote
		else:
			out += c
		i += 1
	return out


## Zelltext für die Datei: in Anführungszeichen, wenn er Semikolon,
## Anführungszeichen, Zeilenumbruch, # am Anfang oder Leerraum am Rand enthält.
static func quote_cell(text: String) -> String:
	var needs := text.contains(DELIMITER) or text.contains(QUOTE) or text.contains("\n") or text.contains("\r") \
			or text.begins_with("#") or (text != "" and text.strip_edges() != text)
	if not needs:
		return text
	return QUOTE + text.replace(QUOTE, QUOTE + QUOTE) + QUOTE


## Dateiinhalt als Text, BOM bleibt als erstes Zeichen erhalten. "" mit
## ok = false, wenn die Bytes kein reines UTF-8 sind: {"ok", "text"}.
static func decode(bytes: PackedByteArray) -> Dictionary:
	var text := bytes.get_string_from_utf8()
	var has_bom := bytes.size() >= 3 and bytes[0] == 0xEF and bytes[1] == 0xBB and bytes[2] == 0xBF
	if has_bom and not text.begins_with(BOM):
		text = BOM + text
	return {"ok": text.to_utf8_buffer() == bytes, "text": text}


# --- Werte -------------------------------------------------------------------

## Spalte des Schemas; „notiz“ (jede Tabelle) als freier Text.
static func column_of(schema: TableSchema, column_name: String) -> ColumnSchema:
	var column := schema.get_column(column_name)
	if column == null and column_name == TableSchema.NOTE_COLUMN:
		column = ColumnSchema.new()
		column.name = TableSchema.NOTE_COLUMN
		column.type = ColumnSchema.Type.TEXT
	return column


## Zelltext umwandeln wie TableReader: [Wert, Fehlertext] ("" = gültig).
## Leere Zelle: Pflichtfeld-Fehler bzw. Standardwert.
static func parse_cell(column: ColumnSchema, text: String) -> Array:
	var trimmed := text.strip_edges()
	if trimmed == "":
		if column.required:
			return [null, "Pflichtfeld ist leer"]
		return TableReader.default_for(column)
	return TableReader.parse_value(column, trimmed)


## Eingabe in Tabellen-Schreibweise bringen: [Text, Fehlertext]. Leer bleibt
## leer (Standardwert), sonst format_value des umgewandelten Werts.
static func normalize(column: ColumnSchema, text: String) -> Array:
	var parsed := parse_cell(column, text)
	if parsed[1] != "":
		return ["", parsed[1]]
	if text.strip_edges() == "":
		return ["", ""]
	return [format_value(column, parsed[0]), ""]


## Zwei Zelltexte meinen denselben Wert (ungültige nur bei gleichem Text).
static func same_value(column: ColumnSchema, a: String, b: String) -> bool:
	var pa := parse_cell(column, a)
	var pb := parse_cell(column, b)
	if pa[1] != "" or pb[1] != "":
		return a.strip_edges() == b.strip_edges()
	return values_equal(pa[0], pb[0])


## Zelltext einer Zeile aus den Daten (TableRow): leere Zellen bleiben leer.
static func row_text(row: TableRow, column: ColumnSchema) -> String:
	if row == null or row.is_blank(column.name) or not row.values.has(column.name):
		return ""
	return format_value(column, row.get_value(column.name))


## Wert in Tabellen-Schreibweise (siehe Kopf).
static func format_value(column: ColumnSchema, value: Variant) -> String:
	match column.type:
		ColumnSchema.Type.LIST:
			var parts := PackedStringArray()
			for item: Variant in value:
				parts.append(_format_single(column.item_type, item))
			return TableReader.LIST_SEPARATOR.join(parts)
		ColumnSchema.Type.PAIRS:
			var parts := PackedStringArray()
			for key: Variant in (value as Dictionary):
				parts.append("%s%s%s" % [key, TableReader.PAIR_SEPARATOR, _format_single(column.item_type, value[key])])
			return TableReader.LIST_SEPARATOR.join(parts)
	return _format_single(column.type, value)


static func _format_single(type: ColumnSchema.Type, value: Variant) -> String:
	match type:
		ColumnSchema.Type.INT:
			return str(int(value))
		ColumnSchema.Type.FLOAT:
			return format_float(float(value))
		ColumnSchema.Type.BOOL:
			return TableReader.TRUE_WORDS[0] if bool(value) else TableReader.FALSE_WORDS[0]
		ColumnSchema.Type.COLOR:
			return "#" + (value as Color).to_html(false)
	return str(value)


## Kommazahl mit Komma, ganze Werte ohne Nachkommastellen („180“, „1,5“).
static func format_float(value: float) -> String:
	if is_equal_approx(value, roundf(value)) and absf(value) < 1e15:
		return str(int(roundf(value)))
	var s := String.num(value, 6)
	if s.contains("."):
		s = s.rstrip("0").rstrip(".")
	return s.replace(".", ",")


static func values_equal(a: Variant, b: Variant) -> bool:
	if (a is float or a is int) and (b is float or b is int):
		return is_equal_approx(float(a), float(b))
	if a is Dictionary and b is Dictionary:
		if (a as Dictionary).size() != (b as Dictionary).size():
			return false
		for key: Variant in a:
			if not (b as Dictionary).has(key) or not values_equal(a[key], b[key]):
				return false
		return (a as Dictionary).keys() == (b as Dictionary).keys()
	if a is Array and b is Array:
		if (a as Array).size() != (b as Array).size():
			return false
		for i in (a as Array).size():
			if not values_equal(a[i], b[i]):
				return false
		return true
	return typeof(a) == typeof(b) and a == b


# --- Hilfen -------------------------------------------------------------------

static func _split_cells(text: String, start: int, end: int) -> Array:
	var cells: Array = []
	var in_quote := false
	var cell_start := start
	for i in range(start, end):
		var c := text[i]
		if c == QUOTE:
			in_quote = not in_quote
		elif c == DELIMITER and not in_quote:
			cells.append({"start": cell_start, "end": i})
			cell_start = i + 1
	cells.append({"start": cell_start, "end": end})
	return cells


static func _span_text(text: String, span: Dictionary) -> String:
	return text.substr(span["start"], int(span["end"]) - int(span["start"]))


static func _record_text(text: String, record: Dictionary) -> String:
	return text.substr(record["start"], int(record["end"]) - int(record["start"]))


static func _next_start(records: Array, i: int, length: int) -> int:
	return records[i + 1]["start"] if i + 1 < records.size() else length


## Neue Zeile (#139): {"line": Text ohne Zeilenende, "cells": {Spalte: Text}
## der Schema-Spalten und notiz, "error"}. Zellen in der Reihenfolge der
## Kopfzeile; fehlende bleiben leer, Schlüsselspalten kommen aus key.
static func _build_row(schema: TableSchema, header: Dictionary, header_record: Dictionary, text: String,
		key: String, cells: Dictionary) -> Dictionary:
	var result := {"line": "", "cells": {}, "error": ""}
	var values := cells.duplicate()
	var parts := key.split(DataSet.KEY_JOIN)
	for k in schema.key_columns.size():
		var key_column := schema.key_columns[k]
		var key_part := parts[k] if k < parts.size() else ""
		if values.has(key_column) and str(values[key_column]) != key_part:
			result["error"] = "Zeile ‚%s‘: Schlüsselspalte %s passt nicht" % [key, key_column]
			return result
		values[key_column] = key_part
	for column_name: String in values:
		if column_of(schema, column_name) == null or not header.has(column_name):
			result["error"] = "Spalte %s gibt es in %s nicht" % [column_name, schema.file_name()]
			return result
	for column in schema.columns:
		var check := parse_cell(column, str(values.get(column.name, "")))
		if check[1] != "":
			result["error"] = "%s, %s: %s" % [key, column.name, check[1]]
			return result
	var names := record_values(text, header_record)
	var line := PackedStringArray()
	for c in names.size():
		var column_name := names[c]
		var own: bool = int(header.get(column_name, -1)) == c
		var cell := str(values.get(column_name, "")) if own else ""
		line.append(quote_cell(cell))
		if own and column_of(schema, column_name) != null:
			result["cells"][column_name] = cell
	result["line"] = DELIMITER.join(line)
	return result


## Letzter Datensatz (keine Kommentar- oder Leerzeile), der nicht gelöscht
## wird; ohne Daten die Kopfzeile (#139).
static func _last_data_record(text: String, records: Array, header_index: int, removed: Array) -> int:
	var last := header_index
	for i in range(header_index + 1, records.size()):
		if removed.has(i) or _is_blank_or_comment(record_values(text, records[i])):
			continue
		last = i
	return last


## Zeilenende hinter Satz index; am Dateiende das der Datei (sonst LF).
static func _line_ending(text: String, records: Array, index: int) -> String:
	var record: Dictionary = records[index]
	var gap := text.substr(record["end"], _next_start(records, index, text.length()) - int(record["end"]))
	if gap != "":
		return gap
	return "\r\n" if text.contains("\r\n") else "\n"


static func _is_blank_or_comment(values: PackedStringArray) -> bool:
	if values.is_empty():
		return true
	if values[0].begins_with(TableReader.COMMENT_PREFIX):
		return true
	for value in values:
		if value != "":
			return false
	return true
