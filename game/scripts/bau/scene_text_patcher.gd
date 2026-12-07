class_name SceneTextPatcher
extends RefCounted
## Text-Patcher für Gebiets-Szenen (Ticket #132, W1c): ändert in einer .tscn
## nur die Zeile „position = …“ bzw. „transform = …“ einzelner [node]-Blöcke
## und lässt alles andere Zeichen für Zeichen gleich (auch Zeilenenden LF
## oder CRLF, Reihenfolge, Leerzeilen, uid=, unique_id=). Reine Textarbeit
## ohne Dateizugriff; Schreiben, Prüfen und Sichern übernimmt BuildSaver.
##
## Eingabe sind die Änderungen aus BuildChanges.get_changes():
## [{"node_path": "Placeholders/Spawn2", "base": {x, z, yaw}, "value": {x, z, yaw}}, …].
## Gesucht wird der Block über name= und parent= der Kopfzeile, egal in
## welcher Reihenfolge die Attribute stehen („Placeholders/Spawn2“ =
## [node name="Spawn2" parent="Placeholders" …]). Unterszenen (instance=)
## werden nie geöffnet, nur die Zeile der Instanz im Gebiet ändert sich.
##
## Schreibweise (Antworten in #132, Frage 1, und #131, Frage 4):
## - Die Form der Zeile bleibt: transform bleibt transform (auch bei
##   Einheitsmatrix), position bleibt position. Erst eine Drehung macht aus
##   position an derselben Stelle eine transform-Zeile. Fehlt die Zeile
##   (Ursprung), wird sie direkt unter der Kopfzeile eingefügt.
## - Reines Verschieben ändert nur die Zahl für X bzw. Z; Höhe (Y) und die
##   9 Matrixwerte bleiben als Text, wie sie sind.
## - Bei einer Drehung wird die Matrix aus der Matrix der Datei plus der
##   Drehung um die Hochachse neu berechnet (Skalierung und Neigung bleiben
##   wie in BuildSelection.apply_value), 4 Nachkommastellen.
## - Positionen mit 2 Nachkommastellen; Zahlen ohne überflüssige Nullen,
##   nie „-0“.
##
## Schutz vor veralteter Datei (Frage 2): Steht in der Datei für X, Z oder
## die Drehung etwas anderes als der Basiswert aus BuildChanges (Toleranz
## 0,01 m bzw. 0,01 rad), gilt das ganze Gebiet als Konflikt und wird nicht
## gepatcht.

const POSITION_DECIMALS := 2
const BASIS_DECIMALS := 4
## Toleranz beim Vergleich Datei ↔ Basiswert (Meter bzw. Bogenmaß).
const TOLERANCE := 0.01

const STALE_REASON := "Datei seit dem Start geändert (Spiel neu starten, Änderung wiederholen)"

## Kopfzeilen der Abschnitte einer .tscn; alles dazwischen gehört zum Block.
static var _section_regex: RegEx = null
## „position = …“ oder „transform = …“ am Zeilenanfang.
static var _property_regex: RegEx = null


# --- Öffentliche Schnittstelle --------------------------------------------------

## Patcht text mit den Änderungen. Ergebnis:
## {"ok": bool, "text": String, "error": String, "stale": bool,
##  "changed_lines": PackedInt32Array (Zeilen im neuen Text),
##  "inserted_lines": PackedInt32Array (eingefügte Zeilen im neuen Text),
##  "expected": {node_path → {x, z, yaw}} (Soll-Werte nach dem Runden)}.
## Bei ok == false ist text der unveränderte Eingabetext.
static func patch(text: String, changes: Array) -> Dictionary:
	var result := {"ok": false, "text": text, "error": "", "stale": false,
			"changed_lines": PackedInt32Array(), "inserted_lines": PackedInt32Array(), "expected": {}}
	var lines := text.split("\n")
	# Ersetzungen: Zeilenindex (Original) → neue Zeile; Einfügungen:
	# Zeilenindex der Kopfzeile → neue Zeile (kommt direkt danach).
	var replaced: Dictionary = {}
	var inserted: Dictionary = {}
	var expected: Dictionary = {}
	for change: Dictionary in changes:
		var node_path := String(change.get("node_path", ""))
		var block := find_block(lines, node_path)
		if block.is_empty():
			result["error"] = "Knoten %s nicht gefunden" % node_path
			return result
		if replaced.has(block["property_line"]) or inserted.has(block["header"]):
			result["error"] = "Knoten %s doppelt geändert" % node_path
			return result
		var parsed := read_block_value(lines, block)
		if not parsed["ok"]:
			result["error"] = "%s: %s" % [node_path, parsed["error"]]
			return result
		var base: Dictionary = change.get("base", {})
		var value: Dictionary = change.get("value", {})
		if not values_near(parsed["value"], base):
			result["error"] = STALE_REASON
			result["stale"] = true
			return result
		var line := build_line(parsed, base, value)
		var ending := "\r" if String(lines[block["header"]]).ends_with("\r") else ""
		if block["property_line"] >= 0:
			var old_line := String(lines[block["property_line"]])
			ending = "\r" if old_line.ends_with("\r") else ""
			if line["text"] + ending != old_line:
				replaced[block["property_line"]] = line["text"] + ending
		else:
			inserted[block["header"]] = line["text"] + ending
		expected[node_path] = line["value"]
	var out := PackedStringArray()
	var changed_lines := PackedInt32Array()
	var inserted_lines := PackedInt32Array()
	for i in lines.size():
		if replaced.has(i):
			changed_lines.append(out.size())
			out.append(replaced[i])
		else:
			out.append(lines[i])
		if inserted.has(i):
			inserted_lines.append(out.size())
			out.append(inserted[i])
	result["ok"] = true
	result["text"] = "\n".join(out)
	result["changed_lines"] = changed_lines
	result["inserted_lines"] = inserted_lines
	result["expected"] = expected
	return result


## Prüfung 1 (Frage 3b): new_text hat genau die Zeilen von old_text, bis auf
## die geänderten (changed_lines) und eingefügten (inserted_lines) Zeilen aus
## patch(). Liefert "" oder den Grund.
static func verify_lines(old_text: String, new_text: String, changed_lines: PackedInt32Array,
		inserted_lines: PackedInt32Array) -> String:
	var old_lines := old_text.split("\n")
	var new_lines := new_text.split("\n")
	if new_lines.size() != old_lines.size() + inserted_lines.size():
		return "Zeilenzahl stimmt nicht (vorher %d, nachher %d, eingefügt %d)" % [
				old_lines.size(), new_lines.size(), inserted_lines.size()]
	var i := 0
	for j in new_lines.size():
		if inserted_lines.has(j):
			continue
		if old_lines[i] != new_lines[j] and not changed_lines.has(j):
			return "Unerwartete Änderung in Zeile %d" % (j + 1)
		i += 1
	return ""


## Block eines Knotens: {"header": Zeile der Kopfzeile, "end": erste Zeile
## danach, die nicht mehr dazugehört, "property_line": Zeile mit position/
## transform oder -1, "kind": "position", "transform" oder ""}. {} wenn der
## Knoten nicht vorkommt. node_path relativ zur Szenenwurzel
## („Placeholders/Spawn2“, direkte Kinder der Wurzel: „Buildings“).
static func find_block(lines: PackedStringArray, node_path: String) -> Dictionary:
	if node_path == "" or node_path == ".":
		return {}
	var slash := node_path.rfind("/")
	var want_name := node_path.substr(slash + 1)
	var want_parent := node_path.substr(0, slash) if slash >= 0 else "."
	for i in lines.size():
		var line := _strip_cr(lines[i])
		if not line.begins_with("[node "):
			continue
		var attrs := header_attributes(line)
		if attrs.get("name", "") != want_name or attrs.get("parent", "") != want_parent:
			continue
		var block := {"header": i, "end": lines.size(), "property_line": -1, "kind": ""}
		for j in range(i + 1, lines.size()):
			var inner := _strip_cr(lines[j])
			if _is_section_header(inner):
				block["end"] = j
				break
			if block["property_line"] < 0:
				var m := _property().search(inner)
				if m != null:
					block["property_line"] = j
					block["kind"] = m.get_string(1)
		return block
	return {}


## Attribute einer Kopfzeile wie [node name="House" parent="Buildings"
## instance=ExtResource("2_house")] als Dictionary (Zeichenketten ohne
## Anführungszeichen, entschlüsselt). Reihenfolge egal, Zeichenketten mit
## Leerzeichen und Klammern werden richtig übersprungen.
static func header_attributes(line: String) -> Dictionary:
	var attrs := {}
	var text := line.strip_edges()
	if text.begins_with("["):
		text = text.substr(1)
	if text.ends_with("]"):
		text = text.substr(0, text.length() - 1)
	var i := text.find(" ")
	if i < 0:
		return attrs
	var n := text.length()
	while i < n:
		while i < n and text[i] == " ":
			i += 1
		var key_start := i
		while i < n and text[i] != "=" and text[i] != " ":
			i += 1
		var key := text.substr(key_start, i - key_start)
		if i >= n or text[i] != "=":
			continue
		i += 1
		var value_start := i
		var depth := 0
		var in_string := false
		while i < n:
			var c := text[i]
			if in_string:
				if c == "\\":
					i += 1
				elif c == "\"":
					in_string = false
			elif c == "\"":
				in_string = true
			elif c == "(" or c == "[" or c == "{":
				depth += 1
			elif c == ")" or c == "]" or c == "}":
				depth -= 1
			elif c == " " and depth == 0:
				break
			i += 1
		var raw := text.substr(value_start, i - value_start)
		if raw.length() >= 2 and raw.begins_with("\"") and raw.ends_with("\""):
			raw = raw.substr(1, raw.length() - 2).c_unescape()
		attrs[key] = raw
	return attrs


## Wert der Zeile eines Blocks: {"ok", "error", "kind", "value": {x, z, yaw},
## "transform": Transform3D, "tokens": PackedStringArray (Zahlen als Text,
## 3 bei position, 12 bei transform), "separators": Text vor jeder Zahl}.
## Ohne Zeile: Ursprung, kind "".
static func read_block_value(lines: PackedStringArray, block: Dictionary) -> Dictionary:
	var kind: String = block.get("kind", "")
	if block.get("property_line", -1) < 0:
		return {"ok": true, "error": "", "kind": "", "value": BuildChanges.make_value(0.0, 0.0, 0.0),
				"transform": Transform3D.IDENTITY, "tokens": PackedStringArray(), "separators": PackedStringArray()}
	var line := _strip_cr(lines[block["property_line"]])
	return parse_property_line(line, kind)


## Zeile „position = Vector3(…)“ bzw. „transform = Transform3D(…)“ zerlegen.
static func parse_property_line(line: String, kind: String) -> Dictionary:
	var fail := func(reason: String) -> Dictionary:
		return {"ok": false, "error": reason, "kind": kind}
	var prefix := "%s = " % kind
	if not line.begins_with(prefix):
		return fail.call("Zeile „%s“ nicht lesbar" % line)
	var expr := line.substr(prefix.length())
	var type_name := "Vector3" if kind == "position" else "Transform3D"
	var count := 3 if kind == "position" else 12
	if not expr.begins_with(type_name + "(") or not expr.ends_with(")"):
		return fail.call("Zeile „%s“ nicht lesbar" % line)
	var inner := expr.substr(type_name.length() + 1, expr.length() - type_name.length() - 2)
	var parts := inner.split(",")
	if parts.size() != count:
		return fail.call("Zeile „%s“ hat %d statt %d Zahlen" % [line, parts.size(), count])
	var tokens := PackedStringArray()
	var separators := PackedStringArray()
	for part in parts:
		var number := part.strip_edges()
		if not number.is_valid_float():
			return fail.call("Zeile „%s“: „%s“ ist keine Zahl" % [line, number])
		separators.append(part.substr(0, part.find(number)))
		tokens.append(number)
	var parsed: Variant = str_to_var(expr)
	var t := Transform3D.IDENTITY
	if kind == "position":
		if not parsed is Vector3:
			return fail.call("Zeile „%s“ nicht lesbar" % line)
		t.origin = parsed
	else:
		if not parsed is Transform3D:
			return fail.call("Zeile „%s“ nicht lesbar" % line)
		t = parsed
	return {"ok": true, "error": "", "kind": kind, "transform": t, "tokens": tokens, "separators": separators,
			"value": BuildChanges.make_value(t.origin.x, t.origin.z, BuildSelection.yaw_of(t.basis))}


## Neue Zeile für einen Block (ohne Zeilenende): {"text", "value"} mit dem
## gerundeten Soll-Wert {x, z, yaw}.
static func build_line(parsed: Dictionary, base: Dictionary, value: Dictionary) -> Dictionary:
	var kind: String = parsed["kind"]
	var t: Transform3D = parsed["transform"]
	var rotate := absf(angle_difference(float(base.get("yaw", 0.0)), float(value.get("yaw", 0.0)))) > BuildChanges.EPSILON
	var move_x := absf(float(value.get("x", 0.0)) - float(base.get("x", 0.0))) > BuildChanges.EPSILON
	var move_z := absf(float(value.get("z", 0.0)) - float(base.get("z", 0.0))) > BuildChanges.EPSILON
	var tokens: PackedStringArray = parsed["tokens"].duplicate()
	var separators: PackedStringArray = parsed["separators"].duplicate()
	if kind == "":
		# Ohne Zeile (Ursprung): neue Zeile in Godots Schreibweise.
		kind = "transform" if rotate else "position"
		tokens = _numbers_of(var_to_str(Transform3D.IDENTITY)) if rotate else PackedStringArray(["0", "0", "0"])
		separators = _default_separators(tokens.size())
	elif kind == "position" and rotate:
		# Gedreht wird aus position an derselben Stelle transform; X/Y/Z
		# bleiben als Text.
		var position_tokens := tokens
		tokens = _numbers_of(var_to_str(Transform3D.IDENTITY))
		for k in 3:
			tokens[9 + k] = position_tokens[k]
		separators = _default_separators(12)
		kind = "transform"
	var ix := 0 if kind == "position" else 9
	var iz := 2 if kind == "position" else 11
	if rotate:
		var delta := angle_difference(BuildSelection.yaw_of(t.basis), float(value["yaw"]))
		var basis := Basis(Vector3.UP, delta) * t.basis
		var numbers := _numbers_of(var_to_str(Transform3D(basis, Vector3.ZERO)))
		for k in 9:
			tokens[k] = format_number(numbers[k].to_float(), BASIS_DECIMALS)
	if move_x:
		tokens[ix] = format_number(float(value["x"]), POSITION_DECIMALS)
	if move_z:
		tokens[iz] = format_number(float(value["z"]), POSITION_DECIMALS)
	var parts := PackedStringArray()
	for k in tokens.size():
		parts.append(separators[k] + tokens[k])
	var type_name := "Vector3" if kind == "position" else "Transform3D"
	var text := "%s = %s(%s)" % [kind, type_name, ",".join(parts)]
	# Soll-Wert so, wie er nach dem Laden der neuen Zeile herauskommt.
	var check := parse_property_line(text, kind)
	return {"text": text, "value": check["value"]}


## Zahl mit höchstens decimals Nachkommastellen, ohne überflüssige Nullen,
## nie „-0“ (wie Godot es in Szenen schreibt: „-8“, „-15.5“, „0.944“).
static func format_number(v: float, decimals: int) -> String:
	var factor := pow(10.0, decimals)
	var r := roundf(v * factor) / factor
	var s := String.num(r, decimals)
	if s.contains("."):
		s = s.rstrip("0").rstrip(".")
	if s == "-0" or s == "":
		return "0"
	return s


## Alle auswählbaren Knoten einer Szene (direkte Kinder der Sammelknoten aus
## BuildSelection.COLLECTIONS): Knotenpfade wie „Placeholders/Spawn2“. Für
## Tests und die Prüfung echter Gebiets-Szenen.
static func selectable_paths(text: String) -> PackedStringArray:
	var result := PackedStringArray()
	for line in text.split("\n"):
		line = _strip_cr(line)
		if not line.begins_with("[node "):
			continue
		var attrs := header_attributes(line)
		var parent: String = attrs.get("parent", "")
		if BuildSelection.COLLECTIONS.has(StringName(parent)):
			result.append("%s/%s" % [parent, attrs.get("name", "")])
	return result


# --- Hilfen -------------------------------------------------------------------

static func values_near(a: Dictionary, b: Dictionary) -> bool:
	return absf(float(a.get("x", 0.0)) - float(b.get("x", 0.0))) <= TOLERANCE \
			and absf(float(a.get("z", 0.0)) - float(b.get("z", 0.0))) <= TOLERANCE \
			and absf(angle_difference(float(a.get("yaw", 0.0)), float(b.get("yaw", 0.0)))) <= TOLERANCE


## Zahlen aus „Transform3D(…)“ bzw. „Vector3(…)“ in Godots Reihenfolge.
static func _numbers_of(expr: String) -> PackedStringArray:
	var inner := expr.substr(expr.find("(") + 1)
	inner = inner.substr(0, inner.rfind(")"))
	var result := PackedStringArray()
	for part in inner.split(","):
		result.append(part.strip_edges())
	return result


static func _default_separators(count: int) -> PackedStringArray:
	var result := PackedStringArray()
	for k in count:
		result.append("" if k == 0 else " ")
	return result


static func _strip_cr(line: String) -> String:
	return line.substr(0, line.length() - 1) if line.ends_with("\r") else line


static func _is_section_header(line: String) -> bool:
	if _section_regex == null:
		_section_regex = RegEx.create_from_string(
				"^\\[(gd_scene|gd_resource|ext_resource|sub_resource|node|connection|editable|resource)[ \\]]")
	return _section_regex.search(line) != null


static func _property() -> RegEx:
	if _property_regex == null:
		_property_regex = RegEx.create_from_string("^(position|transform) = ")
	return _property_regex
