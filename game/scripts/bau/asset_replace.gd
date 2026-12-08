class_name AssetReplace
extends RefCounted
## „Austauschen“ des Asset-Managers (Ticket #170, W7b-5): ein Asset (Quelle)
## in allen Gebieten oder in einem durch ein anderes (Ziel) ersetzen. Diese
## Klasse ist die reine Prüfung und Vorschau aus dem gespeicherten Text der
## Gebiets-Szenen (nichts wird instanziert oder geschrieben); den
## Verlaufsschritt baut BuildMode.replace_asset.
##
## Regeln (Antworten zu #170):
## - Austauschbar sind nur Instanzen direkt unter Buildings oder Props.
## - Ein Exemplar mit Zusatzeigenschaften (Zeilen außer transform), weiteren
##   Angaben im Knotenkopf (außer name, parent, instance, unique_id),
##   Unterknoten oder einem Eintrag in [connection]/[editable] bricht das
##   ganze Tauschen ab – ohne Änderung, mit einer Liste der Fundstellen.
## - Jedes Gebiet mit Treffern muss in der laufenden Welt geladen sein
##   (Gruppe world_zones), sonst Abbruch („Gebiet X ist nicht geladen“).
## - Das Ziel steht im Katalog, ist ein anderes Asset als die Quelle und
##   lässt sich als Szene laden; Handszenen sind als Quelle und Ziel erlaubt.
## - Gesperrt, solange es ungespeicherte Änderungen gibt (die Zählung aus den
##   Dateien stimmt dann mit der Welt überein).
## - Der Transform des neuen Exemplars ist der aus der Datei (Position samt
##   Höhe, Drehung, Größe); der Knotenname wird neu aus dem Ziel gebildet.

const COLLECTIONS: PackedStringArray = ["Buildings", "Props"]
## Erlaubte Angaben im Knotenkopf eines austauschbaren Exemplars.
const HEADER_KEYS: PackedStringArray = ["name", "parent", "instance", "unique_id"]

const SAVE_FIRST := "Erst speichern: Austauschen geht nur ohne ungespeicherte Änderungen."
const NO_SOURCE := "Kein Asset gewählt."
const NO_TARGET := "Ziel-Asset wählen."
const SAME_ASSET := "Ziel und Quelle sind dasselbe Asset."
const NOT_IN_CATALOG := "Ziel %s steht nicht im Katalog."
const NOT_LOADABLE := "Ziel %s lässt sich nicht als Szene laden."
const NOT_USED := "Nirgends gesetzt: nichts zu ersetzen."
const NOT_USED_IN_ZONE := "In %s nicht gesetzt: nichts zu ersetzen."
const ZONE_NOT_LOADED := "Gebiet %s ist nicht geladen."
const BLOCKERS := "Nicht austauschbar, nichts geändert (%d %s):"
const BLOCKER_LINE := "%s: %s – %s"
## Gründe je Exemplar.
const REASON_COLLECTION := "liegt nicht direkt unter Buildings oder Props"
const REASON_PROPERTIES := "eigene Eigenschaften (%s)"
const REASON_HEADER := "Zusatzangaben im Knotenkopf (%s)"
const REASON_CHILDREN := "hat Unterknoten"
const REASON_CONNECTION := "steht in einer Signalverbindung"
const REASON_EDITABLE := "Kinder bearbeitbar (editable)"
## Vorschau.
const PREVIEW := "%d %s in %d %s %s ersetzt."


## Exemplare der Szene scene_path im Text einer Gebiets-Szene:
## {"found": [{"node_path", "parent", "name", "transform"}] (austauschbar),
##  "blocked": [{"node_path", "reason"}] (nicht austauschbar)}, in
## Dateireihenfolge. transform ist der Wert aus der Datei (ohne Zeile:
## Einheitsmatrix).
static func scan_text(text: String, scene_path: String) -> Dictionary:
	var ids := {}
	var paths := AssetUsage.ext_resource_paths(text)
	for id: String in paths:
		if paths[id] == scene_path:
			ids[id] = true
	var sections := _sections(text)
	var node_paths := PackedStringArray()
	var connections: Array[Dictionary] = []
	var editables := PackedStringArray()
	for section: Dictionary in sections:
		var attrs: Dictionary = section["attrs"]
		match section["kind"]:
			"node":
				node_paths.append(_node_path(attrs))
			"connection":
				connections.append(attrs)
			"editable":
				editables.append(String(attrs.get("path", "")))
	var found: Array[Dictionary] = []
	var blocked: Array[Dictionary] = []
	for section: Dictionary in sections:
		if section["kind"] != "node":
			continue
		var attrs: Dictionary = section["attrs"]
		var instance := String(attrs.get("instance", ""))
		if instance == "":
			continue
		var matches := false
		for id in SceneTextPatcher._ext_ids_in(instance):
			matches = matches or ids.has(id)
		if not matches:
			continue
		var node_path := _node_path(attrs)
		var parent := String(attrs.get("parent", ""))
		var reasons := PackedStringArray()
		if not COLLECTIONS.has(parent):
			reasons.append(REASON_COLLECTION)
		var extra_keys := PackedStringArray()
		for key: String in attrs:
			if not HEADER_KEYS.has(key):
				extra_keys.append(key)
		if not extra_keys.is_empty():
			reasons.append(REASON_HEADER % ", ".join(extra_keys))
		var properties := PackedStringArray()
		var transform := Transform3D.IDENTITY
		for line: String in section["body"]:
			var stripped := line.strip_edges()
			if stripped == "":
				continue
			var key := stripped.get_slice("=", 0).strip_edges()
			if key == "transform":
				var value: Variant = str_to_var(stripped.substr(stripped.find("=") + 1).strip_edges())
				if value is Transform3D:
					transform = value
					continue
			if not properties.has(key):
				properties.append(key)
		if not properties.is_empty():
			reasons.append(REASON_PROPERTIES % ", ".join(properties))
		for other in node_paths:
			if other.begins_with(node_path + "/"):
				reasons.append(REASON_CHILDREN)
				break
		for connection in connections:
			if _touches(String(connection.get("from", "")), node_path) \
					or _touches(String(connection.get("to", "")), node_path):
				reasons.append(REASON_CONNECTION)
				break
		for path in editables:
			if _touches(path, node_path):
				reasons.append(REASON_EDITABLE)
				break
		if reasons.is_empty():
			found.append({"node_path": node_path, "parent": parent, "name": String(attrs.get("name", "")),
					"transform": transform})
		else:
			blocked.append({"node_path": node_path, "reason": ", ".join(reasons)})
	return {"found": found, "blocked": blocked}


## Prüfung und Vorschau eines Tauschs:
## - source/target: Szenenpfade, zone_path: "" = alle Gebiete, sonst nur
##   dieses (Gebiets-Szene wie in AssetUsage).
## - usage: Index „Wo benutzt?“ (welche Gebiete die Quelle enthalten, mit
##   Gebietsnamen); read_text(zone_path) → Text der Gebiets-Szene;
##   is_loaded(zone_path) → Gebiet in der Welt geladen.
## - catalog: Katalog (Ziel muss darin stehen); unsaved: ungespeicherte
##   Änderungen; blocked: Sperrgrund des Bau-Modus oder "".
## Ergebnis: {"ok", "errors": PackedStringArray (erste Zeile = Grund, bei
## Fundstellen eine Zeile je Exemplar), "items": [{"zone_path", "node_path",
## "parent", "name", "transform"}], "count", "zones": PackedStringArray
## (Gebiete mit Treffern), "text": Vorschau oder ""}.
static func plan(source: String, target: String, zone_path: String, usage: AssetUsage, read_text: Callable,
		is_loaded: Callable, catalog: AssetCatalog, unsaved: bool, blocked := "") -> Dictionary:
	var error := _precheck(source, target, catalog, unsaved, blocked)
	if error != "":
		return _failed([error])
	var in_zones := usage.zones_of(source) if usage != null else {}
	var zones := PackedStringArray()
	if zone_path != "":
		if not in_zones.has(zone_path):
			return _failed([NOT_USED_IN_ZONE % (usage.zone_name(zone_path) if usage != null else zone_path)])
		zones.append(zone_path)
	else:
		zones = PackedStringArray(in_zones.keys())
	if zones.is_empty():
		return _failed([NOT_USED])
	for zone in zones:
		if not bool(is_loaded.call(zone)):
			return _failed([ZONE_NOT_LOADED % usage.zone_name(zone)])
	var items: Array[Dictionary] = []
	var blocker_lines := PackedStringArray()
	var hit_zones := PackedStringArray()
	for zone in zones:
		var scanned := scan_text(String(read_text.call(zone)), source)
		for entry: Dictionary in scanned["blocked"]:
			blocker_lines.append(BLOCKER_LINE % [usage.zone_name(zone), entry["node_path"], entry["reason"]])
		for entry: Dictionary in scanned["found"]:
			var item := entry.duplicate()
			item["zone_path"] = zone
			items.append(item)
		if not (scanned["found"] as Array).is_empty() or not (scanned["blocked"] as Array).is_empty():
			hit_zones.append(zone)
	if not blocker_lines.is_empty():
		var lines := PackedStringArray([BLOCKERS % [blocker_lines.size(),
				"Fundstelle" if blocker_lines.size() == 1 else "Fundstellen"]])
		lines.append_array(blocker_lines)
		return _failed(lines)
	if items.is_empty():
		return _failed([NOT_USED])
	return {"ok": true, "errors": PackedStringArray(), "items": items, "count": items.size(), "zones": hit_zones,
			"text": preview_text(items.size(), hit_zones.size())}


static func _failed(errors: PackedStringArray) -> Dictionary:
	return {"ok": false, "errors": errors, "items": [], "count": 0, "zones": PackedStringArray(), "text": ""}


## „5 Exemplare in 2 Gebieten werden ersetzt.“ / „1 Exemplar in 1 Gebiet
## wird ersetzt.“
static func preview_text(count: int, zones: int) -> String:
	return PREVIEW % [count, "Exemplar" if count == 1 else "Exemplare", zones, "Gebiet" if zones == 1 else "Gebieten",
			"wird" if count == 1 else "werden"]


static func _precheck(source: String, target: String, catalog: AssetCatalog, unsaved: bool, blocked: String) -> String:
	if blocked != "":
		return blocked
	if source == "":
		return NO_SOURCE
	if unsaved:
		return SAVE_FIRST
	if target == "":
		return NO_TARGET
	if target == source:
		return SAME_ASSET
	if catalog == null or catalog.find(target).is_empty():
		return NOT_IN_CATALOG % BuildSaver.display_path(target)
	if not ResourceLoader.exists(target, "PackedScene"):
		return NOT_LOADABLE % BuildSaver.display_path(target)
	return ""


## Abschnitte des Texts: [{"kind": "node"/"connection"/"editable"/…,
## "attrs", "body": Array der Zeilen}].
static func _sections(text: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var current: Dictionary = {}
	for raw in text.split("\n"):
		var line := raw.strip_edges(false, true)
		if line.begins_with("[") and line.ends_with("]"):
			var kind := line.substr(1).get_slice(" ", 0).trim_suffix("]")
			current = {"kind": kind, "attrs": SceneTextPatcher.header_attributes(line), "body": []}
			result.append(current)
		elif not current.is_empty():
			(current["body"] as Array).append(line)
	return result


## Knotenpfad relativ zur Wurzel aus den Kopfangaben (Wurzel: ".").
static func _node_path(attrs: Dictionary) -> String:
	if not attrs.has("parent"):
		return "."
	var parent := String(attrs["parent"])
	var node_name := String(attrs.get("name", ""))
	return node_name if parent == "." else "%s/%s" % [parent, node_name]


## path ist node_path oder liegt darunter.
static func _touches(path: String, node_path: String) -> bool:
	return path == node_path or path.begins_with(node_path + "/")
