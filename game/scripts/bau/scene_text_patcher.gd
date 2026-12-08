class_name SceneTextPatcher
extends RefCounted
## Text-Patcher für Gebiets-Szenen (Ticket #132, W1c): ändert in einer .tscn
## nur die Zeile „position = …“ bzw. „transform = …“ einzelner [node]-Blöcke
## (seit W2a, #106, fügt er außerdem neue Instanzen ein und entfernt
## gelöschte, siehe patch()) und lässt alles andere Zeichen für Zeichen gleich (auch Zeilenenden LF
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
## - Seit W2b-1 (#136) gehört der gleichmäßige Größenfaktor „scale“ zum Wert.
##   Ein neuer Faktor wird wie eine Drehung in die 9 Matrixwerte geschrieben
##   (aus position wird transform); eine ungleichmäßige Skalierung der Datei
##   wird dabei auf den Faktor vereinheitlicht. Ohne neuen Faktor bleibt die
##   Matrix als Text, wie sie ist.
##
## Schutz vor veralteter Datei (Frage 2): Steht in der Datei für X, Z, die
## Drehung oder (seit #136) den Größenfaktor etwas anderes als der Basiswert
## aus BuildChanges (Toleranz 0,01 m, 0,01 rad bzw. 0,01), gilt das ganze
## Gebiet als Konflikt und wird nicht gepatcht.

const POSITION_DECIMALS := 2
const BASIS_DECIMALS := 4
## Eigenschaften wie radius (#107).
const PROPERTY_DECIMALS := 2
## Toleranz beim Vergleich Datei ↔ Basiswert (Meter bzw. Bogenmaß).
const TOLERANCE := 0.01

const STALE_REASON := "Datei seit dem Start geändert (Spiel neu starten, Änderung wiederholen)"

## Kopfzeilen der Abschnitte einer .tscn; alles dazwischen gehört zum Block.
static var _section_regex: RegEx = null
## „position = …“ oder „transform = …“ am Zeilenanfang.
static var _property_regex: RegEx = null
## ExtResource("…") in einer Zeile (#106).
static var _ext_id_regex: RegEx = null


# --- Öffentliche Schnittstelle --------------------------------------------------

## Patcht text mit den Änderungen. Ergebnis:
## {"ok": bool, "text": String, "error": String, "stale": bool,
##  "changed_lines": PackedInt32Array (Zeilen im neuen Text),
##  "inserted_lines": PackedInt32Array (eingefügte Zeilen im neuen Text),
##  "removed_lines": PackedInt32Array (entfernte Zeilen im alten Text),
##  "expected": {node_path → {x, z, yaw}} (Soll-Werte nach dem Runden),
##  "added_nodes": {node_path → Szenenpfad} (neu eingefügte Instanzen),
##  "removed_nodes": PackedStringArray (entfernte Knotenpfade),
##  "node_delta": int (Knoten nachher − vorher)}.
## Bei ok == false ist text der unveränderte Eingabetext.
##
## Seit W2a (#106) zusätzlich:
## - added: neue Instanzen [{"node_path": "Props/Zaun", "scene":
##   "res://…/zaun.tscn", "transform": Transform3D (Koordinaten des
##   Elternknotens)}, …] in dieser Reihenfolge. Der Block
##   [node name="Zaun" parent="Props" instance=ExtResource(…)] mit
##   „transform = …“ steht hinter dem letzten Nachfahren des Sammelknotens
##   (bzw. hinter dem Sammelknoten selbst). Fehlt der Sammelknoten, wird er
##   als [node name="Props" type="Node3D" parent="."] am Ende der Knoten
##   angelegt (vor [connection]/[editable]). Eine fehlende ext_resource-Zeile
##   (Id aus laufender Nummer und Dateiname, z. B. „9_zaun“; uid= nur, wenn
##   die Datei ihre ext_resources mit uid= schreibt) kommt hinter die letzte
##   vorhandene; ist die Szene schon eingebunden, wird ihre Id genutzt.
## - removed: zu löschende Knoten [{"node_path": "Buildings/BigTree",
##   "base": {x, z, yaw}}, …]: Block samt Unterknoten und Leerzeile fällt
##   weg, eine dadurch unbenutzte ext_resource-Zeile ebenfalls. Verweist ein
##   [connection]/[editable] auf den Knoten, ist das ein Konflikt. Weicht die
##   Stelle in der Datei vom Basiswert ab, gilt die Datei als veraltet.
## - load_steps im Kopf (falls vorhanden) wird nachgeführt.
##
## Seit W3a (#107) zusätzlich properties: Eigenschaftszeilen einzelner Knoten
## [{"node_path": "Enemies/Woelfe", "property": "radius", "base": 6.0,
## "value": 8.5, "default": 6.0}, …]. Die Zeile „radius = …“ des Blocks wird
## ersetzt; fehlt sie (Standardwert), kommt sie hinter die letzte Zeile des
## Blocks. Zahlen wie Godot („8.5“, „3.0“), auf PROPERTY_DECIMALS gerundet.
## Weicht der Wert in der Datei (fehlt die Zeile: default) vom Basiswert ab,
## gilt die Datei als veraltet. Ergebnis zusätzlich "expected_properties":
## {node_path → {Eigenschaft → Soll-Wert}}.
##
## Seit W3b (#139) können added-Einträge statt einer Szene einen Knoten mit
## Skript beschreiben (Spawnbereich): {"node_path": "Enemies/WolfJung",
## "type": "Marker3D", "script": "res://scripts/world/enemy_spawn_area.gd",
## "properties": {"spawn_group": &"…", "radius": 8.0}, "defaults":
## {"radius": 6.0}, "transform": Transform3D}. Block:
## [node name="WolfJung" type="Marker3D" parent="Enemies"], darunter
## „transform = …“, „script = ExtResource(…)“ und die Eigenschaften in der
## angegebenen Reihenfolge (eine Eigenschaft mit ihrem Standardwert aus
## defaults entfällt). Fehlt die ext_resource-Zeile des Skripts, kommt sie
## wie bei Szenen hinter die letzte vorhandene (type="Script"). Ergebnis
## zusätzlich "added_scripts": {node_path → Skriptpfad}; die Eigenschaften
## stehen in "expected_properties", "added_nodes" hat für solche Knoten "".
## Optional "children": [{"name", "transform"}] = feste Punkte (Marker3D)
## unter dem neuen Knoten. Seit #145 optional "route": {"name": "Route",
## "transform": Transform3D, "points": [{"name", "transform"}]} = Knoten
## [node name="Route" type="Node3D" parent="Enemies/…"] (transform nur, wenn
## nicht die Einheitsmatrix) mit den Wegpunkten (Marker3D) darunter; alle
## zählen in node_delta. route_modus steht in "properties".
##
## Seit #146 zusätzlich routes: Wegpunkte schon gespeicherter Spawnbereiche
## [{"node_path": "Enemies/Patrouille", "base": Stand, "value": Stand}, …],
## Stand = {"transform": Transform3D des Knotens „Route“, "points":
## [{"name", "transform"}, …]} (Reihenfolge = Reihenfolge der Route). Die
## Wegpunkte in der Datei (Marker3D unter <Bereich>/Route) müssen genau base
## entsprechen (Namen, Reihenfolge, X/Z), sonst gilt die Datei als veraltet.
## Bleibt die Reihenfolge der vorhandenen und kommen neue nur hinten dazu,
## ändern verschobene Wegpunkte nur X bzw. Z ihrer Zeile, gelöschte fallen
## samt Leerzeile weg und neue kommen als
## [node name="Wegpunkt1" type="Marker3D" parent="Enemies/…/Route"] hinter den
## letzten Wegpunkt. Seit #151 dürfen Wegpunkte auch umsortiert oder mitten
## in der Route eingefügt werden: Dann stehen an den Stellen der bisherigen
## Wegpunkt-Blöcke (Dateireihenfolge) die Blöcke in der neuen Reihenfolge
## (Text der vorhandenen unverändert bis auf X/Z, Leerzeilen bleiben),
## überzählige Stellen fallen weg, weitere kommen dahinter. Steht unter
## „Route“ etwas anderes als Marker3D oder hat ein Wegpunkt Unterknoten,
## bricht das Speichern mit Meldung ab. Fehlt „Route“, wird er hinter dem
## letzten Nachfahren des Bereichs angelegt; ohne Wegpunkte fällt er samt
## Unterknoten weg. Neue und verschobene Wegpunkte stehen in "expected",
## entfernte in "removed_nodes", die erwartete Reihenfolge je „Route“ in
## "route_orders" ({route_path → [Namen]}).
static func patch(text: String, changes: Array, added: Array = [], removed: Array = [],
		properties: Array = [], routes: Array = []) -> Dictionary:
	var result := {"ok": false, "text": text, "error": "", "stale": false,
			"changed_lines": PackedInt32Array(), "inserted_lines": PackedInt32Array(),
			"removed_lines": PackedInt32Array(), "expected": {}, "added_nodes": {},
			"removed_nodes": PackedStringArray(), "node_delta": 0, "expected_properties": {}, "added_scripts": {},
			"route_orders": {}}
	var lines := text.split("\n")
	var ending := "\r" if lines.size() > 0 and String(lines[0]).ends_with("\r") else ""
	# Ersetzungen: Zeilenindex (Original) → neue Zeile; Einfügungen dahinter:
	# Zeilenindex → [neue Zeilen]; Einfügungen davor: Zeilenindex → [neue
	# Zeilen] (lines.size() = ganz am Ende); entfernte Zeilen.
	var replaced: Dictionary = {}
	var inserted: Dictionary = {}
	var inserted_before: Dictionary = {}
	var removed_set: Dictionary = {}
	var expected: Dictionary = {}
	var removed_paths: Dictionary = {}
	for entry: Dictionary in removed:
		removed_paths[String(entry.get("node_path", ""))] = true
	for change: Dictionary in changes:
		var node_path := String(change.get("node_path", ""))
		if removed_paths.has(node_path):
			result["error"] = "Knoten %s zugleich verschoben und gelöscht" % node_path
			return result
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
		var line_ending := "\r" if String(lines[block["header"]]).ends_with("\r") else ""
		if block["property_line"] >= 0:
			var old_line := String(lines[block["property_line"]])
			line_ending = "\r" if old_line.ends_with("\r") else ""
			if line["text"] + line_ending != old_line:
				replaced[block["property_line"]] = line["text"] + line_ending
		else:
			inserted[block["header"]] = [line["text"] + line_ending]
		expected[node_path] = line["value"]
	# --- Eigenschaften (#107) ---
	var expected_properties: Dictionary = {}
	for change: Dictionary in properties:
		var node_path := String(change.get("node_path", ""))
		var property := String(change.get("property", ""))
		if removed_paths.has(node_path):
			result["error"] = "Knoten %s zugleich geändert und gelöscht" % node_path
			return result
		var block := find_block(lines, node_path)
		if block.is_empty() or property == "":
			result["error"] = "Knoten %s nicht gefunden" % node_path
			return result
		var at := find_property_line(lines, block, property)
		var current: Variant = change.get("default")
		if at >= 0:
			current = str_to_var(_strip_cr(lines[at]).substr(property.length() + 3))
		var base: Variant = change.get("base")
		if not property_values_near(current, base):
			result["error"] = STALE_REASON
			result["stale"] = true
			return result
		var value: Variant = change.get("value")
		var new_text := "%s = %s" % [property, format_property(value)]
		expected_properties.get_or_add(node_path, {})[property] = str_to_var(format_property(value))
		if at >= 0:
			var old_line := String(lines[at])
			var line_ending := "" if old_line.ends_with("") else ""
			if replaced.has(at):
				result["error"] = "Knoten %s: %s doppelt geändert" % [node_path, property]
				return result
			if new_text + line_ending != old_line:
				replaced[at] = new_text + line_ending
		elif not property_values_near(value, current):
			# Hinter die letzte nicht leere Zeile des Blocks.
			var last: int = block["end"] - 1
			while last > block["header"] and _strip_cr(lines[last]) == "":
				last -= 1
			var line_ending := "" if String(lines[last]).ends_with("") else ""
			inserted.get_or_add(last, []).append(new_text + line_ending)
	# --- Entfernen (#106) ---
	var node_delta := 0
	var dropped_ids: Dictionary = {}
	var removed_nodes := PackedStringArray()
	for entry: Dictionary in removed:
		var node_path := String(entry.get("node_path", ""))
		var block := find_block(lines, node_path)
		if block.is_empty():
			result["error"] = "Knoten %s nicht gefunden" % node_path
			return result
		if removed_set.has(block["header"]):
			result["error"] = "Knoten %s doppelt gelöscht" % node_path
			return result
		if entry.has("base"):
			var parsed := read_block_value(lines, block)
			if not parsed["ok"]:
				result["error"] = "%s: %s" % [node_path, parsed["error"]]
				return result
			if not values_near(parsed["value"], entry["base"]):
				result["error"] = STALE_REASON
				result["stale"] = true
				return result
		var conflict := _referencing_section(lines, node_path)
		if conflict != "":
			result["error"] = "Knoten %s wird in %s verwendet" % [node_path, conflict]
			return result
		var blocks: Array[Dictionary] = [block]
		blocks.append_array(_descendant_blocks(lines, node_path))
		for b in blocks:
			node_delta -= 1
			for k in range(b["header"], b["end"]):
				for id in _ext_ids_in(_strip_cr(lines[k])):
					dropped_ids[id] = true
			for k: int in _removal_range(lines, b):
				removed_set[k] = true
		removed_nodes.append(node_path)
	# --- Einfügen (#106) ---
	var ext := _ext_resources(lines)
	var uses_uid := false
	var max_number := 0
	for info: Dictionary in ext["list"]:
		if info["attrs"].has("uid"):
			uses_uid = true
		# Laufende Nummer vor dem „_“ („3_q0w2e“ → 3).
		var number := String(info["attrs"].get("id", "")).get_slice("_", 0)
		if number.is_valid_int():
			max_number = maxi(max_number, number.to_int())
	var used_ids: Dictionary = {}
	var new_ext: Array[Dictionary] = []
	var by_parent: Dictionary = {}
	var added_nodes: Dictionary = {}
	var added_scripts: Dictionary = {}
	for entry: Dictionary in added:
		var node_path := String(entry.get("node_path", ""))
		var slash := node_path.rfind("/")
		if slash <= 0 or node_path.substr(0, slash).contains("/"):
			result["error"] = "Neuer Knoten %s liegt nicht direkt unter einem Sammelknoten" % node_path
			return result
		if added_nodes.has(node_path) or (not find_block(lines, node_path).is_empty() \
				and not removed_paths.has(node_path)):
			result["error"] = "Knoten %s gibt es schon" % node_path
			return result
		var scene_path := String(entry.get("scene", ""))
		var type_name := String(entry.get("type", ""))
		var script_path := String(entry.get("script", ""))
		if scene_path == "" and (type_name == "" or script_path == ""):
			result["error"] = "Neuer Knoten %s ohne Szene" % node_path
			return result
		# Szene (Instanz) oder Skript des Knotens (#139) als ext_resource.
		var resource_path := scene_path if scene_path != "" else script_path
		var resource_type := "PackedScene" if scene_path != "" else "Script"
		var id := ""
		for info: Dictionary in ext["list"]:
			if info["attrs"].get("path", "") == resource_path and info["attrs"].get("type", "") == resource_type \
					and not removed_set.has(info["line"]):
				id = info["attrs"].get("id", "")
				break
		for info in new_ext:
			if id == "" and info["path"] == resource_path and info["type"] == resource_type:
				id = info["id"]
		if id == "":
			max_number += 1
			id = "%d_%s" % [max_number, resource_path.get_file().get_basename().to_snake_case()]
			var uid_text := ""
			if uses_uid:
				var uid := ResourceLoader.get_resource_uid(resource_path)
				if uid != ResourceUID.INVALID_ID:
					uid_text = " uid=\"%s\"" % ResourceUID.id_to_text(uid)
			new_ext.append({"path": resource_path, "id": id, "type": resource_type,
					"text": "[ext_resource type=\"%s\"%s path=\"%s\" id=\"%s\"]" % [resource_type, uid_text,
							resource_path, id]})
		used_ids[id] = true
		var parent := node_path.substr(0, slash)
		var node_name := node_path.substr(slash + 1)
		var transform_line := transform_text(entry.get("transform", Transform3D.IDENTITY))
		if scene_path != "":
			by_parent.get_or_add(parent, []).append([
					"[node name=\"%s\" parent=\"%s\" instance=ExtResource(\"%s\")]" % [node_name, parent, id],
					transform_line])
			added_nodes[node_path] = scene_path
		else:
			var block_lines: Array = [
					"[node name=\"%s\" type=\"%s\" parent=\"%s\"]" % [node_name, type_name, parent],
					transform_line, "script = ExtResource(\"%s\")" % id]
			var props: Dictionary = entry.get("properties", {})
			var defaults: Dictionary = entry.get("defaults", {})
			for property: String in props:
				var value: Variant = props[property]
				expected_properties.get_or_add(node_path, {})[property] = str_to_var(format_property(value))
				if defaults.has(property) and property_values_near(value, defaults[property]):
					continue
				block_lines.append("%s = %s" % [property, format_property(value)])
			by_parent.get_or_add(parent, []).append(block_lines)
			added_nodes[node_path] = ""
			added_scripts[node_path] = script_path
			# Feste Punkte (Marker3D-Kinder), z. B. ein wiederhergestellter
			# Boss-Bereich, dessen Löschen schon gespeichert war.
			for child: Dictionary in entry.get("children", []):
				by_parent[parent].append([
						"[node name=\"%s\" type=\"Marker3D\" parent=\"%s\"]" % [child.get("name", ""), node_path],
						transform_text(child.get("transform", Transform3D.IDENTITY))])
				node_delta += 1
			# Route (#145): Node3D „Route“ mit den Wegpunkten (Marker3D)
			# darunter, z. B. eine wiederhergestellte Patrouille.
			var route: Dictionary = entry.get("route", {})
			if not route.is_empty():
				var route_name := String(route.get("name", "Route"))
				var route_lines: Array = ["[node name=\"%s\" type=\"Node3D\" parent=\"%s\"]" % [route_name, node_path]]
				var route_transform: Transform3D = route.get("transform", Transform3D.IDENTITY)
				if not route_transform.is_equal_approx(Transform3D.IDENTITY):
					route_lines.append(transform_text(route_transform))
				by_parent[parent].append(route_lines)
				node_delta += 1
				for point: Dictionary in route.get("points", []):
					by_parent[parent].append([
							"[node name=\"%s\" type=\"Marker3D\" parent=\"%s/%s\"]" % [point.get("name", ""),
									node_path, route_name],
							transform_text(point.get("transform", Transform3D.IDENTITY))])
					node_delta += 1
		expected[node_path] = parse_property_line(transform_line, "transform")["value"]
		node_delta += 1
	for parent: String in by_parent:
		var blocks: Array = by_parent[parent]
		var collection := find_block(lines, parent)
		var new_lines: Array = []
		var at := -1
		if not collection.is_empty() and not removed_set.has(collection["header"]):
			# Hinter den letzten Nachfahren (bzw. den Sammelknoten selbst).
			var last := collection
			for b in _descendant_blocks(lines, parent):
				if b["end"] > last["end"] or (b["end"] == last["end"] and b["header"] > last["header"]):
					last = b
			at = last["end"]
			if _is_eof_tail(lines, at):
				at = _eof_anchor(lines)
				for b: Array in blocks:
					new_lines.append("")
					new_lines.append_array(b)
			else:
				for b: Array in blocks:
					new_lines.append_array(b)
					new_lines.append("")
		else:
			# Sammelknoten fehlt: am Ende der Knoten anlegen.
			node_delta += 1
			var header := "[node name=\"%s\" type=\"Node3D\" parent=\".\"]" % parent
			at = _first_non_node_section(lines)
			if at < 0:
				at = _eof_anchor(lines)
				new_lines.append_array(["", header])
				for b: Array in blocks:
					new_lines.append("")
					new_lines.append_array(b)
			else:
				new_lines.append_array([header, ""])
				for b: Array in blocks:
					new_lines.append_array(b)
					new_lines.append("")
		inserted_before.get_or_add(at, []).append_array(new_lines)
	# --- Wegpunkte an gespeicherten Spawnbereichen (#146) ---
	if not routes.is_empty():
		var ctx := {"replaced": replaced, "inserted": inserted, "inserted_before": inserted_before,
				"removed_set": removed_set, "expected": expected, "removed_nodes": [], "node_delta": 0,
				"route_orders": result["route_orders"]}
		var route_result := _patch_routes(lines, routes, removed_paths, added_nodes, ctx)
		if route_result["error"] != "":
			result["error"] = route_result["error"]
			result["stale"] = route_result["stale"]
			return result
		node_delta += int(ctx["node_delta"])
		for path: String in ctx["removed_nodes"]:
			removed_nodes.append(path)
	# ext_resource-Zeilen: neue hinter die letzte vorhandene, unbenutzte weg.
	var ext_delta := new_ext.size()
	if not new_ext.is_empty():
		var texts: Array = []
		for info in new_ext:
			texts.append(info["text"])
		if ext["last"] >= 0:
			inserted.get_or_add(ext["last"], []).append_array(texts)
		else:
			inserted.get_or_add(0, []).append_array([""] + texts)
	for id: String in dropped_ids:
		if used_ids.has(id) or _ext_id_still_used(lines, removed_set, id):
			continue
		for info: Dictionary in ext["list"]:
			if info["attrs"].get("id", "") != id:
				continue
			var k: int = info["line"]
			removed_set[k] = true
			ext_delta -= 1
			# Letzte ext_resource-Zeile: ihre Leerzeile fällt mit weg.
			var others := false
			for other: Dictionary in ext["list"]:
				if not removed_set.has(other["line"]):
					others = true
			if not others and new_ext.is_empty() and k + 1 < lines.size() and _strip_cr(lines[k + 1]) == "":
				removed_set[k + 1] = true
	# load_steps im Kopf nachführen.
	if ext_delta != 0 and lines.size() > 0:
		var head := _strip_cr(lines[0])
		var m := RegEx.create_from_string("load_steps=(\\d+)").search(head)
		if m != null:
			replaced[0] = head.substr(0, m.get_start(1)) + str(m.get_string(1).to_int() + ext_delta) \
					+ head.substr(m.get_end(1)) + ("\r" if String(lines[0]).ends_with("\r") else "")
	var out := PackedStringArray()
	var changed_lines := PackedInt32Array()
	var inserted_lines := PackedInt32Array()
	var removed_lines := PackedInt32Array()
	for i in lines.size() + 1:
		for new_line: String in inserted_before.get(i, []):
			inserted_lines.append(out.size())
			out.append(new_line + ending)
		if i == lines.size():
			break
		if removed_set.has(i):
			# Entfernt; was dahinter eingefügt wird (z. B. hinter der letzten
			# ext_resource-Zeile), kommt trotzdem.
			removed_lines.append(i)
		elif replaced.has(i):
			changed_lines.append(out.size())
			out.append(replaced[i])
		else:
			out.append(lines[i])
		for new_line: String in inserted.get(i, []):
			inserted_lines.append(out.size())
			out.append(new_line if new_line.ends_with("\r") else new_line + ending)
	result["ok"] = true
	result["text"] = "\n".join(out)
	result["changed_lines"] = changed_lines
	result["inserted_lines"] = inserted_lines
	result["removed_lines"] = removed_lines
	result["expected"] = expected
	result["added_nodes"] = added_nodes
	result["removed_nodes"] = removed_nodes
	result["node_delta"] = node_delta
	result["expected_properties"] = expected_properties
	result["added_scripts"] = added_scripts
	return result


## Prüfung 1 (Frage 3b): new_text hat genau die Zeilen von old_text, bis auf
## die geänderten (changed_lines) und eingefügten (inserted_lines) Zeilen aus
## patch() und, seit #106, die entfernten (removed_lines, Zeilen im alten
## Text). Liefert "" oder den Grund.
static func verify_lines(old_text: String, new_text: String, changed_lines: PackedInt32Array,
		inserted_lines: PackedInt32Array, removed_lines := PackedInt32Array()) -> String:
	var old_lines := old_text.split("\n")
	var new_lines := new_text.split("\n")
	if new_lines.size() != old_lines.size() + inserted_lines.size() - removed_lines.size():
		return "Zeilenzahl stimmt nicht (vorher %d, nachher %d, eingefügt %d, entfernt %d)" % [
				old_lines.size(), new_lines.size(), inserted_lines.size(), removed_lines.size()]
	var i := 0
	for j in new_lines.size():
		if inserted_lines.has(j):
			continue
		while removed_lines.has(i):
			i += 1
		if i >= old_lines.size():
			return "Unerwartete Zeile %d" % (j + 1)
		if old_lines[i] != new_lines[j] and not changed_lines.has(j):
			return "Unerwartete Änderung in Zeile %d" % (j + 1)
		i += 1
	return ""


## Zeile „transform = Transform3D(…)“ für einen neuen Knoten (#106): Matrix
## mit BASIS_DECIMALS, Position (auch die Höhe) mit POSITION_DECIMALS
## Nachkommastellen, wie Godot ohne überflüssige Nullen.
static func transform_text(t: Transform3D) -> String:
	var numbers := _numbers_of(var_to_str(t))
	var parts := PackedStringArray()
	for k in numbers.size():
		parts.append(format_number(numbers[k].to_float(), BASIS_DECIMALS if k < 9 else POSITION_DECIMALS))
	return "transform = Transform3D(%s)" % ", ".join(parts)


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
		return {"ok": true, "error": "", "kind": "", "value": BuildChanges.make_value(0.0, 0.0, 0.0, 1.0),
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
			"value": BuildChanges.make_value(t.origin.x, t.origin.z, BuildSelection.yaw_of(t.basis),
					BuildSelection.scale_of(t.basis))}


## Neue Zeile für einen Block (ohne Zeilenende): {"text", "value"} mit dem
## gerundeten Soll-Wert {x, z, yaw, scale}. Seit #136 ändert ein neuer
## Größenfaktor (base und value haben scale, sie weichen ab) die 9
## Matrixwerte wie eine Drehung (BuildSelection.with_scale).
static func build_line(parsed: Dictionary, base: Dictionary, value: Dictionary) -> Dictionary:
	var kind: String = parsed["kind"]
	var t: Transform3D = parsed["transform"]
	var turn := absf(angle_difference(float(base.get("yaw", 0.0)), float(value.get("yaw", 0.0)))) > BuildChanges.EPSILON
	var rescale := not BuildChanges.scales_near(base, value, BuildChanges.EPSILON)
	# Matrix neu (Drehung und/oder Größe).
	var rotate := turn or rescale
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
		var basis := t.basis
		if turn:
			var delta := angle_difference(BuildSelection.yaw_of(t.basis), float(value["yaw"]))
			basis = Basis(Vector3.UP, delta) * basis
		if rescale:
			basis = BuildSelection.with_scale(basis, float(value["scale"]))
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


## Zeile „<property> = …“ im Block (#107) oder -1.
static func find_property_line(lines: PackedStringArray, block: Dictionary, property: String) -> int:
	var prefix := property + " = "
	for j in range(int(block["header"]) + 1, int(block["end"])):
		if _strip_cr(lines[j]).begins_with(prefix):
			return j
	return -1


## Wert einer Eigenschaft wie Godot ihn in Szenen schreibt (#107):
## Kommazahlen auf PROPERTY_DECIMALS gerundet mit Punkt („8.5“, „3.0“).
static func format_property(value: Variant) -> String:
	if value is float:
		return var_to_str(snappedf(value, pow(10.0, -PROPERTY_DECIMALS)))
	return var_to_str(value)


## Eigenschaftswerte gleich (Zahlen mit TOLERANCE).
static func property_values_near(a: Variant, b: Variant) -> bool:
	if (a is float or a is int) and (b is float or b is int):
		return absf(float(a) - float(b)) <= TOLERANCE
	return a == b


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


# --- Wegpunkte (#146) -----------------------------------------------------------

## Name des Knotens mit den Wegpunkten (wie EnemySpawnArea.ROUTE_NODE).
const ROUTE_NODE := "Route"
## Unter „Route“ steht etwas anderes als Wegpunkte (#151).
const ROUTE_FOREIGN_REASON := "Unter %s steht „%s“ (kein Wegpunkt): Route nur im Godot-Editor bearbeiten"


## Wert {x, z, yaw} eines Wegpunkts aus einem Stand-Eintrag {"name", "transform"}.
static func route_point_value(point: Dictionary) -> Dictionary:
	var t: Transform3D = point.get("transform", Transform3D.IDENTITY)
	return BuildChanges.make_value(t.origin.x, t.origin.z, BuildSelection.yaw_of(t.basis))


## Blöcke der Wegpunkte unter route_path in Dateireihenfolge:
## [{"name", "block"}, …] (nur direkte Kinder).
static func route_point_blocks(lines: PackedStringArray, route_path: String) -> Array:
	var result: Array = []
	for i in lines.size():
		var line := _strip_cr(lines[i])
		if not line.begins_with("[node "):
			continue
		var attrs := header_attributes(line)
		if attrs.get("parent", "") != route_path:
			continue
		var node_name := String(attrs.get("name", ""))
		result.append({"name": node_name, "block": find_block(lines, "%s/%s" % [route_path, node_name])})
	return result


## Wegpunkt-Änderungen in die Bearbeitungslisten aus patch() eintragen (ctx:
## replaced, inserted, inserted_before, removed_set, expected, removed_nodes,
## node_delta). Ergebnis {"error": String, "stale": bool}.
static func _patch_routes(lines: PackedStringArray, routes: Array, removed_paths: Dictionary,
		added_nodes: Dictionary, ctx: Dictionary) -> Dictionary:
	var fail := func(reason: String, stale: bool) -> Dictionary:
		return {"error": reason, "stale": stale}
	var replaced: Dictionary = ctx["replaced"]
	var inserted: Dictionary = ctx["inserted"]
	var removed_set: Dictionary = ctx["removed_set"]
	var expected: Dictionary = ctx["expected"]
	var removed_nodes: Array = ctx["removed_nodes"]
	for change: Dictionary in routes:
		var area_path := String(change.get("node_path", ""))
		if removed_paths.has(area_path) or added_nodes.has(area_path):
			return fail.call("Knoten %s: Wegpunkte zugleich mit Setzen oder Löschen geändert" % area_path, false)
		var area_block := find_block(lines, area_path)
		if area_block.is_empty():
			return fail.call("Knoten %s nicht gefunden" % area_path, false)
		var route_path := "%s/%s" % [area_path, ROUTE_NODE]
		var route_block := find_block(lines, route_path)
		var file_points := route_point_blocks(lines, route_path)
		# Nur Marker3D ohne Unterknoten unter „Route“ (#151).
		for b in _descendant_blocks(lines, route_path):
			var attrs := header_attributes(_strip_cr(lines[b["header"]]))
			if attrs.get("parent", "") != route_path or attrs.get("type", "") != "Marker3D":
				return fail.call(ROUTE_FOREIGN_REASON % [route_path,
						"%s/%s" % [attrs.get("parent", ""), attrs.get("name", "")]], false)
		var base_points: Array = (change.get("base", {}) as Dictionary).get("points", [])
		var value: Dictionary = change.get("value", {})
		var value_points: Array = value.get("points", [])
		# Datei = Basis (Namen, Reihenfolge, X/Z), sonst veraltet.
		if file_points.size() != base_points.size():
			return fail.call(STALE_REASON, true)
		var base_index: Dictionary = {}
		for i in base_points.size():
			var point: Dictionary = base_points[i]
			var entry: Dictionary = file_points[i]
			if entry["name"] != String(point.get("name", "")):
				return fail.call(STALE_REASON, true)
			var parsed := read_block_value(lines, entry["block"])
			if not parsed["ok"]:
				return fail.call("%s/%s: %s" % [route_path, entry["name"], parsed["error"]], false)
			if not values_near(parsed["value"], route_point_value(point)):
				return fail.call(STALE_REASON, true)
			base_index[entry["name"]] = i
		# Reihenfolge: bleiben die vorhandenen in ihrer Reihenfolge und kommen
		# neue nur dahinter, reicht Ändern an Ort und Stelle; sonst werden die
		# Blöcke neu angeordnet (#151).
		var last_kept := -1
		var seen_new := false
		var reorder := false
		var value_names: Dictionary = {}
		for point: Dictionary in value_points:
			var point_name := String(point.get("name", ""))
			if point_name == "" or value_names.has(point_name):
				return fail.call("Wegpunkt „%s“ in %s doppelt oder ohne Namen" % [point_name, route_path], false)
			value_names[point_name] = true
			if base_index.has(point_name):
				if seen_new or int(base_index[point_name]) < last_kept:
					reorder = true
				last_kept = int(base_index[point_name])
			else:
				seen_new = true
		# Keine Wegpunkte mehr: „Route“ samt Unterknoten entfernen.
		if value_points.is_empty():
			if route_block.is_empty():
				continue
			var conflict := _referencing_section(lines, route_path)
			if conflict != "":
				return fail.call("Knoten %s wird in %s verwendet" % [route_path, conflict], false)
			_remove_with_descendants(lines, route_block, route_path, removed_set, ctx)
			removed_nodes.append(route_path)
			for entry: Dictionary in file_points:
				removed_nodes.append("%s/%s" % [route_path, entry["name"]])
			continue
		var order: Array = []
		for point: Dictionary in value_points:
			order.append(String(point.get("name", "")))
		(ctx["route_orders"] as Dictionary)[route_path] = order
		if reorder:
			var error := _reorder_route(lines, route_path, file_points, base_points, base_index, value_points, ctx)
			if error != "":
				return fail.call(error, false)
			continue
		# Entfernte Wegpunkte.
		for entry: Dictionary in file_points:
			if value_names.has(entry["name"]):
				continue
			var point_path := "%s/%s" % [route_path, entry["name"]]
			var conflict := _referencing_section(lines, point_path)
			if conflict != "":
				return fail.call("Knoten %s wird in %s verwendet" % [point_path, conflict], false)
			_remove_with_descendants(lines, entry["block"], point_path, removed_set, ctx)
			removed_nodes.append(point_path)
		# Verschobene Wegpunkte: nur X/Z der Zeile.
		var new_blocks: Array = []
		for point: Dictionary in value_points:
			var point_name := String(point.get("name", ""))
			var point_path := "%s/%s" % [route_path, point_name]
			if not base_index.has(point_name):
				var transform_line := transform_text(Transform3D(Basis.IDENTITY,
						(point.get("transform", Transform3D.IDENTITY) as Transform3D).origin))
				new_blocks.append(["[node name=\"%s\" type=\"Marker3D\" parent=\"%s\"]" % [point_name, route_path],
						transform_line])
				expected[point_path] = parse_property_line(transform_line, "transform")["value"]
				ctx["node_delta"] = int(ctx["node_delta"]) + 1
				continue
			var entry: Dictionary = file_points[int(base_index[point_name])]
			var block: Dictionary = entry["block"]
			var base_value := route_point_value(base_points[int(base_index[point_name])])
			var new_value := route_point_value(point)
			new_value["yaw"] = base_value["yaw"]
			if BuildChanges.values_equal(base_value, new_value):
				continue
			var parsed := read_block_value(lines, block)
			var line := build_line(parsed, base_value, new_value)
			if block["property_line"] >= 0:
				var old_line := String(lines[block["property_line"]])
				var line_ending := "\r" if old_line.ends_with("\r") else ""
				if replaced.has(block["property_line"]):
					return fail.call("Knoten %s doppelt geändert" % point_path, false)
				if line["text"] + line_ending != old_line:
					replaced[block["property_line"]] = line["text"] + line_ending
			else:
				var line_ending := "\r" if String(lines[block["header"]]).ends_with("\r") else ""
				inserted.get_or_add(block["header"], []).append(line["text"] + line_ending)
			expected[point_path] = line["value"]
		if new_blocks.is_empty():
			continue
		# Neue Wegpunkte hinter den letzten (bzw. hinter „Route“); fehlt
		# „Route“, entsteht er hinter dem letzten Nachfahren des Bereichs.
		var anchor_path := route_path
		var anchor := route_block
		if route_block.is_empty():
			anchor_path = area_path
			anchor = area_block
			var route_lines: Array = ["[node name=\"%s\" type=\"Node3D\" parent=\"%s\"]" % [ROUTE_NODE, area_path]]
			var route_transform: Transform3D = value.get("transform", Transform3D.IDENTITY)
			if not route_transform.is_equal_approx(Transform3D.IDENTITY):
				route_lines.append(transform_text(route_transform))
			new_blocks.push_front(route_lines)
			ctx["node_delta"] = int(ctx["node_delta"]) + 1
		var last := anchor
		for b in _descendant_blocks(lines, anchor_path):
			if b["end"] > last["end"] or (b["end"] == last["end"] and b["header"] > last["header"]):
				last = b
		_insert_blocks(lines, last["end"], new_blocks, ctx["inserted_before"])
	return {"error": "", "stale": false}


## Wegpunkte umsortieren bzw. mitten in der Route einfügen (#151): Stelle k
## der bisherigen Wegpunkt-Blöcke (Dateireihenfolge) bekommt den Block des
## k-ten Wegpunkts aus value_points (vorhandene mit ihrem Text, nur X/Z neu;
## neue als Marker3D-Block). Leerzeilen zwischen den Blöcken bleiben;
## unveränderte Stellen bleiben unberührt. Überzählige Stellen fallen weg,
## weitere Blöcke kommen hinter die letzte Stelle. "" oder der Grund.
static func _reorder_route(lines: PackedStringArray, route_path: String, file_points: Array, base_points: Array,
		base_index: Dictionary, value_points: Array, ctx: Dictionary) -> String:
	var inserted: Dictionary = ctx["inserted"]
	var inserted_before: Dictionary = ctx["inserted_before"]
	var removed_set: Dictionary = ctx["removed_set"]
	var expected: Dictionary = ctx["expected"]
	var removed_nodes: Array = ctx["removed_nodes"]
	var value_names: Dictionary = {}
	for point: Dictionary in value_points:
		value_names[String(point.get("name", ""))] = true
	for entry: Dictionary in file_points:
		if value_names.has(entry["name"]):
			continue
		var point_path := "%s/%s" % [route_path, entry["name"]]
		var conflict := _referencing_section(lines, point_path)
		if conflict != "":
			return "Knoten %s wird in %s verwendet" % [point_path, conflict]
		removed_nodes.append(point_path)
	# Neue Texte der Blöcke in der neuen Reihenfolge.
	var contents: Array = []
	for point: Dictionary in value_points:
		var point_name := String(point.get("name", ""))
		var point_path := "%s/%s" % [route_path, point_name]
		if not base_index.has(point_name):
			var transform_line := transform_text(Transform3D(Basis.IDENTITY,
					(point.get("transform", Transform3D.IDENTITY) as Transform3D).origin))
			contents.append(["[node name=\"%s\" type=\"Marker3D\" parent=\"%s\"]" % [point_name, route_path],
					transform_line])
			expected[point_path] = parse_property_line(transform_line, "transform")["value"]
			continue
		var block: Dictionary = file_points[int(base_index[point_name])]["block"]
		var content := _block_content(lines, block)
		var base_value := route_point_value(base_points[int(base_index[point_name])])
		var new_value := route_point_value(point)
		new_value["yaw"] = base_value["yaw"]
		expected[point_path] = base_value
		if not BuildChanges.values_equal(base_value, new_value):
			var line := build_line(read_block_value(lines, block), base_value, new_value)
			if block["property_line"] >= 0:
				content[int(block["property_line"]) - int(block["header"])] = line["text"]
			else:
				content.insert(1, line["text"])
			expected[point_path] = line["value"]
		contents.append(content)
	# Stellen der bisherigen Blöcke neu füllen.
	for k in file_points.size():
		var block: Dictionary = file_points[k]["block"]
		if k >= contents.size():
			for i: int in _removal_range(lines, block):
				removed_set[i] = true
			continue
		var old := _block_content(lines, block)
		if old == contents[k]:
			continue
		for i in old.size():
			removed_set[int(block["header"]) + i] = true
		inserted_before.get_or_add(int(block["header"]), []).append_array(contents[k])
	if contents.size() > file_points.size():
		var last: Dictionary = file_points[file_points.size() - 1]["block"]
		var after := int(last["header"]) + _block_content(lines, last).size() - 1
		var new_lines: Array = []
		for k in range(file_points.size(), contents.size()):
			new_lines.append("")
			new_lines.append_array(contents[k])
		inserted.get_or_add(after, []).append_array(new_lines)
	ctx["node_delta"] = int(ctx["node_delta"]) + contents.size() - file_points.size()
	return ""


## Zeilen eines Blocks ohne Zeilenende-\r, von der Kopfzeile bis zur letzten
## nicht leeren Zeile.
static func _block_content(lines: PackedStringArray, block: Dictionary) -> Array:
	var from: int = block["header"]
	var to: int = block["end"]
	while to > from + 1 and _strip_cr(lines[to - 1]).strip_edges() == "":
		to -= 1
	var result: Array = []
	for i in range(from, to):
		result.append(_strip_cr(lines[i]))
	return result


## Block samt Unterknoten zum Entfernen vormerken, node_delta nachführen.
static func _remove_with_descendants(lines: PackedStringArray, block: Dictionary, node_path: String,
		removed_set: Dictionary, ctx: Dictionary) -> void:
	var blocks: Array[Dictionary] = [block]
	blocks.append_array(_descendant_blocks(lines, node_path))
	for b in blocks:
		ctx["node_delta"] = int(ctx["node_delta"]) - 1
		for k: int in _removal_range(lines, b):
			removed_set[k] = true


## Neue Blöcke vor Zeile at einfügen (am Dateiende vor der letzten Leerzeile,
## jeweils mit Leerzeile davor, sonst mit Leerzeile dahinter).
static func _insert_blocks(lines: PackedStringArray, at: int, blocks: Array, inserted_before: Dictionary) -> void:
	var new_lines: Array = []
	if _is_eof_tail(lines, at):
		at = _eof_anchor(lines)
		for b: Array in blocks:
			new_lines.append("")
			new_lines.append_array(b)
	else:
		for b: Array in blocks:
			new_lines.append_array(b)
			new_lines.append("")
	inserted_before.get_or_add(at, []).append_array(new_lines)


# --- Hilfen -------------------------------------------------------------------

## Seit #136 auch der Größenfaktor (falls beide einen haben).
static func values_near(a: Dictionary, b: Dictionary) -> bool:
	return absf(float(a.get("x", 0.0)) - float(b.get("x", 0.0))) <= TOLERANCE \
			and absf(float(a.get("z", 0.0)) - float(b.get("z", 0.0))) <= TOLERANCE \
			and absf(angle_difference(float(a.get("yaw", 0.0)), float(b.get("yaw", 0.0)))) <= TOLERANCE \
			and BuildChanges.scales_near(a, b, TOLERANCE)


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


# --- Hilfen für Einfügen und Entfernen (#106) ----------------------------------

## ext_resource-Zeilen: {"list": [{"line", "attrs"}], "last": Index der
## letzten oder -1}.
static func _ext_resources(lines: PackedStringArray) -> Dictionary:
	var result := {"list": [], "last": -1}
	for i in lines.size():
		var line := _strip_cr(lines[i])
		if line.begins_with("[ext_resource "):
			result["list"].append({"line": i, "attrs": header_attributes(line)})
			result["last"] = i
	return result


## Ids aller ExtResource("…") in einer Zeile.
static func _ext_ids_in(line: String) -> PackedStringArray:
	var result := PackedStringArray()
	if _ext_id_regex == null:
		_ext_id_regex = RegEx.create_from_string("ExtResource\\(\\s*\"([^\"]*)\"\\s*\\)")
	for m in _ext_id_regex.search_all(line):
		result.append(m.get_string(1))
	return result


## Wird id außerhalb der entfernten Zeilen noch verwendet?
static func _ext_id_still_used(lines: PackedStringArray, removed_set: Dictionary, id: String) -> bool:
	for k in lines.size():
		if removed_set.has(k):
			continue
		var line := _strip_cr(lines[k])
		if not line.begins_with("[ext_resource ") and _ext_ids_in(line).has(id):
			return true
	return false


## Blöcke aller Unterknoten von node_path (parent = node_path oder darunter).
static func _descendant_blocks(lines: PackedStringArray, node_path: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for i in lines.size():
		var line := _strip_cr(lines[i])
		if not line.begins_with("[node "):
			continue
		var attrs := header_attributes(line)
		var parent: String = attrs.get("parent", "")
		if parent == node_path or parent.begins_with(node_path + "/"):
			var block := find_block(lines, "%s/%s" % [parent, attrs.get("name", "")])
			if not block.is_empty():
				result.append(block)
	return result


## Zeilen, die beim Entfernen eines Blocks wegfallen: Kopfzeile bis vor den
## nächsten Abschnitt (samt Leerzeile). Am Dateiende fällt stattdessen die
## Leerzeile davor weg; die letzte (leere) Zeile bleibt.
static func _removal_range(lines: PackedStringArray, block: Dictionary) -> Array:
	var from: int = block["header"]
	var to: int = block["end"]
	if to >= lines.size():
		if _strip_cr(lines[lines.size() - 1]) == "":
			to = lines.size() - 1
		if from > 0 and _strip_cr(lines[from - 1]) == "":
			from -= 1
	return range(from, to)


## Abschnitt ([connection …] oder [editable …]), der auf node_path oder
## einen Unterknoten verweist, als Text; "" wenn keiner.
static func _referencing_section(lines: PackedStringArray, node_path: String) -> String:
	for i in lines.size():
		var line := _strip_cr(lines[i])
		if not (line.begins_with("[connection") or line.begins_with("[editable")):
			continue
		var attrs := header_attributes(line)
		for key: String in ["from", "to", "path"]:
			var value: String = attrs.get(key, "")
			if value == node_path or value.begins_with(node_path + "/"):
				return "„%s“" % line
	return ""


## Index des ersten Abschnitts nach den Knoten ([connection]/[editable]) oder -1.
static func _first_non_node_section(lines: PackedStringArray) -> int:
	for i in lines.size():
		var line := _strip_cr(lines[i])
		if line.begins_with("[connection") or line.begins_with("[editable"):
			return i
	return -1


## Einfügestelle am Dateiende: vor der letzten (leeren) Zeile.
static func _eof_anchor(lines: PackedStringArray) -> int:
	if lines.size() > 0 and _strip_cr(lines[lines.size() - 1]) == "":
		return lines.size() - 1
	return lines.size()


## Ab at folgen nur noch Leerzeilen (oder nichts mehr).
static func _is_eof_tail(lines: PackedStringArray, at: int) -> bool:
	for k in range(at, lines.size()):
		if _strip_cr(lines[k]) != "":
			return false
	return true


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
