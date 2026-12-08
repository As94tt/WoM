class_name BuildChanges
extends RefCounted
## Ungespeicherte Änderungen des Weltenbauers (Ticket #131, W1b): je
## geändertem Knoten der Basiswert (Stand der Datei bzw. beim letzten
## Speichern) und der aktuelle Wert. Grundlage fürs Speichern (#132, W1c).
##
## Schlüssel: Gebiets-Szene (zone.scene_file_path, z. B.
## „res://scenes/world/zones/wolfswiese.tscn“) und Knotenpfad relativ zur
## Gebietswurzel (z. B. „Placeholders/Spawn2“), also genau das, was in der
## .tscn als [node name="Spawn2" parent="Placeholders" …] steht.
##
## Ein Wert ist ein Dictionary {x, z, yaw}: Position X/Z und Drehung um die
## Hochachse (Bogenmaß) in den lokalen Koordinaten des Elternknotens, also so,
## wie sie in der Datei stehen (die Sammelknoten Buildings, Points … liegen im
## Ursprung des Gebiets, damit sind es lokale Gebietskoordinaten). Die Höhe
## gehört nie dazu (zur Laufzeit setzt GroundSnap sie neu).
##
## Seit W2b-1 (#136) zusätzlich "scale": gleichmäßiger Größenfaktor (Mittel
## der drei Achslängen der Matrix, BuildSelection.scale_of). Er ist optional:
## Fehlt er in einem der beiden Werte, zählt er beim Vergleich nicht (ältere
## Aufrufer und Wegpunkte kennen nur {x, z, yaw}). Werte aus
## BuildSelection.get_value, dem Patcher und BuildSaver haben ihn immer.
##
## „Ungespeichert“ heißt: aktueller Wert ≠ Basiswert. Rückgängig bis zum
## Ausgangszustand macht ein Gebiet also wieder sauber. Spätere Werkzeuge
## (W2–W6) melden ihre Änderungen hier ebenfalls an.
##
## Seit W3a (#107) zwei weitere Teile mit derselben Regel:
## - Eigenschaften je Knoten (z. B. radius eines Spawnbereichs): Basiswert,
##   aktueller Wert und Standardwert der Eigenschaft (fehlt die Zeile in der
##   Datei, gilt er). Sie gehören zum Gebiet (is_zone_dirty, mark_saved).
## - Tabellenzeilen (z. B. spawngruppen.csv): je Tabelle und Schlüssel die
##   Zellen als Text in Tabellen-Schreibweise ({Spalte: Text}, "" = leer),
##   Basis (Stand der Daten beim ersten Berühren bzw. beim letzten Speichern)
##   und aktueller Stand. Gespeichert wird mit TableSaver (get_table_changes,
##   mark_table_saved).
##
## Seit W3b (#139) können Zeilen neu sein (add_row: stehen noch nicht in der
## Datei, get_table_added) oder gelöscht werden (remove_row: stehen noch in
## der Datei, get_table_removed). Eine neue, nie gespeicherte Zeile, die
## wieder gelöscht wird, verschwindet restlos. Gesetzte Knoten können statt
## einer Szene ein Skript mit Eigenschaften haben (Spawnbereiche: "type",
## "script", "properties", "defaults"); spätere Radius-Änderungen an einem
## neuen Knoten rechnet get_added in seinen Eintrag ein.
##
## Seit #146 Wegpunkte je Spawnbereich (Werkzeug „Route“): Basis und
## aktueller Stand der Route als {"transform": Transform3D des Knotens
## „Route“, "points": [{"name", "transform"}, …]} (Reihenfolge der Route,
## leer = keine Route). Schon gespeicherte Bereiche speichert der Patcher
## über get_route_changes, neue (gesetzte) über ihren Eintrag in get_added.

## Ein Gebiet ist sauber geworden oder hat neue Änderungen.
signal changed

## Toleranz beim Vergleich von Werten (Meter bzw. Bogenmaß).
const EPSILON := 0.0001
## Name des Knotens mit den Wegpunkten (#146, wie EnemySpawnArea.ROUTE_NODE).
const ROUTE_NODE := "Route"

## zone_path → {node_path → {"base": Wert, "value": Wert}}
var _zones: Dictionary = {}
## Seit W2a (#106): gesetzte (noch nicht gespeicherte) und gelöschte (noch in
## der Datei stehende) Szenen-Instanzen, je Gebiet in der Reihenfolge des
## Setzens: zone_path → {node_path → Eintrag}. Eintrag: {"scene": Szenenpfad,
## "parent": Sammelknoten, "name": Knotenname, "transform": Transform3D im
## Elternknoten}, bei gelöschten zusätzlich "base" (Wert in der Datei).
## Wird ein gesetztes Objekt vor dem Speichern wieder gelöscht (oder ein
## gelöschtes wieder hergestellt), heben sich beide auf.
var _added: Dictionary = {}
var _removed: Dictionary = {}
## Seit W3a (#107): zone_path → {node_path → {Eigenschaft → {"base",
## "value", "default"}}}.
var _properties: Dictionary = {}
## Seit W3a (#107): Tabelle → {Schlüssel → {"base": {Spalte: Text},
## "value": {Spalte: Text}}}; seit W3b (#139) zusätzlich "exists_base"
## (Zeile steht in der Datei) und "exists" (Zeile gibt es jetzt).
var _rows: Dictionary = {}
## Seit #146: zone_path → {node_path → {"base": Stand, "value": Stand}}.
var _routes: Dictionary = {}


## Wert {x, z, yaw}, seit #136 mit scale > 0 zusätzlich {scale}.
static func make_value(x: float, z: float, yaw: float, scale := 0.0) -> Dictionary:
	var value := {"x": x, "z": z, "yaw": yaw}
	if scale > 0.0:
		value["scale"] = scale
	return value


static func values_equal(a: Dictionary, b: Dictionary) -> bool:
	return absf(float(a.get("x", 0.0)) - float(b.get("x", 0.0))) <= EPSILON \
			and absf(float(a.get("z", 0.0)) - float(b.get("z", 0.0))) <= EPSILON \
			and absf(angle_difference(float(a.get("yaw", 0.0)), float(b.get("yaw", 0.0)))) <= EPSILON \
			and scales_near(a, b, EPSILON)


## Größenfaktoren gleich (#136)? Fehlt er in einem der Werte, ja.
static func scales_near(a: Dictionary, b: Dictionary, tolerance: float) -> bool:
	if not a.has("scale") or not b.has("scale"):
		return true
	return absf(float(a["scale"]) - float(b["scale"])) <= tolerance


## Basiswert merken, falls der Knoten zum ersten Mal berührt wird (sonst
## ohne Wirkung). base ist der Wert vor der ersten Änderung.
func note_base(zone_path: String, node_path: String, base: Dictionary) -> void:
	var nodes: Dictionary = _zones.get_or_add(zone_path, {})
	if not nodes.has(node_path):
		nodes[node_path] = {"base": base.duplicate(), "value": base.duplicate()}


## Aktuellen Wert setzen (Basiswert vorher mit note_base merken; fehlt er,
## gilt value als Basis).
func set_value(zone_path: String, node_path: String, value: Dictionary) -> void:
	note_base(zone_path, node_path, value)
	_zones[zone_path][node_path]["value"] = value.duplicate()
	changed.emit()


## Aktueller Wert eines berührten Knotens oder {} (nie berührt).
func get_value(zone_path: String, node_path: String) -> Dictionary:
	var entry: Dictionary = _zones.get(zone_path, {}).get(node_path, {})
	return entry.get("value", {}).duplicate()


## Basiswert eines berührten Knotens oder {} (nie berührt).
func get_base(zone_path: String, node_path: String) -> Dictionary:
	var entry: Dictionary = _zones.get(zone_path, {}).get(node_path, {})
	return entry.get("base", {}).duplicate()


func is_node_dirty(zone_path: String, node_path: String) -> bool:
	var entry: Dictionary = _zones.get(zone_path, {}).get(node_path, {})
	return not entry.is_empty() and not values_equal(entry["base"], entry["value"])


func is_zone_dirty(zone_path: String) -> bool:
	if not _added.get(zone_path, {}).is_empty() or not _removed.get(zone_path, {}).is_empty():
		return true
	for node_path: String in _zones.get(zone_path, {}):
		if is_node_dirty(zone_path, node_path) and not _is_added_or_removed(zone_path, node_path):
			return true
	return not get_property_changes(zone_path).is_empty() or not get_route_changes(zone_path).is_empty()


# --- Eigenschaften (#107) ---------------------------------------------------------

static func property_values_equal(a: Variant, b: Variant) -> bool:
	if (a is float or a is int) and (b is float or b is int):
		return absf(float(a) - float(b)) <= EPSILON
	return a == b


## Basiswert und Standardwert einer Eigenschaft merken, falls sie zum ersten
## Mal berührt wird (sonst ohne Wirkung).
func note_property_base(zone_path: String, node_path: String, property: String, base: Variant,
		default: Variant) -> void:
	var props: Dictionary = _properties.get_or_add(zone_path, {}).get_or_add(node_path, {})
	if not props.has(property):
		props[property] = {"base": base, "value": base, "default": default}


## Aktuellen Wert setzen (Basiswert vorher mit note_property_base merken;
## fehlt er, gilt value als Basis und Standard).
func set_property(zone_path: String, node_path: String, property: String, value: Variant) -> void:
	note_property_base(zone_path, node_path, property, value, value)
	_properties[zone_path][node_path][property]["value"] = value
	changed.emit()


## Aktueller Wert einer berührten Eigenschaft oder null.
func get_property(zone_path: String, node_path: String, property: String) -> Variant:
	var entry: Dictionary = _properties.get(zone_path, {}).get(node_path, {}).get(property, {})
	return entry.get("value")


## Geänderte Eigenschaften eines Gebiets, nach Knotenpfad sortiert:
## [{"node_path", "property", "base", "value", "default"}, …] (ohne gesetzte
## und gelöschte Knoten).
func get_property_changes(zone_path: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var nodes: Dictionary = _properties.get(zone_path, {})
	var paths: Array = nodes.keys()
	paths.sort()
	for node_path: String in paths:
		if _is_added_or_removed(zone_path, node_path):
			continue
		var props: Dictionary = nodes[node_path]
		var names: Array = props.keys()
		names.sort()
		for property: String in names:
			var entry: Dictionary = props[property]
			if not property_values_equal(entry["base"], entry["value"]):
				result.append({"node_path": node_path, "property": property, "base": entry["base"],
						"value": entry["value"], "default": entry["default"]})
	return result


# --- Tabellenzeilen (#107) ----------------------------------------------------------

## Basis einer Zeile merken (alle Zellen als Text), falls sie zum ersten Mal
## berührt wird (sonst ohne Wirkung).
func note_row_base(table: String, key: String, cells: Dictionary) -> void:
	var rows: Dictionary = _rows.get_or_add(table, {})
	if not rows.has(key):
		rows[key] = {"base": cells.duplicate(), "value": cells.duplicate(), "exists_base": true, "exists": true}


## Aktuelle Zellen einer Zeile setzen (Basis vorher mit note_row_base
## merken). Fehlende Spalten bleiben, wie sie sind.
func set_row(table: String, key: String, cells: Dictionary) -> void:
	note_row_base(table, key, cells)
	var value: Dictionary = _rows[table][key]["value"]
	for column: String in cells:
		value[column] = str(cells[column])
	changed.emit()


## Aktuelle Zellen einer berührten Zeile oder {} (nie berührt oder
## gelöscht).
func get_row(table: String, key: String) -> Dictionary:
	var entry: Dictionary = _rows.get(table, {}).get(key, {})
	if entry.is_empty() or not entry["exists"]:
		return {}
	return (entry["value"] as Dictionary).duplicate()


## Basis einer berührten Zeile oder {}.
func get_row_base(table: String, key: String) -> Dictionary:
	return (_rows.get(table, {}).get(key, {}).get("base", {}) as Dictionary).duplicate()


func is_row_dirty(table: String, key: String) -> bool:
	var entry: Dictionary = _rows.get(table, {}).get(key, {})
	if entry.is_empty():
		return false
	if entry["exists"] != entry["exists_base"]:
		return true
	if not entry["exists"]:
		return false
	for column: String in entry["value"]:
		if str(entry["value"][column]) != str(entry["base"].get(column, "")):
			return true
	return false


func is_table_dirty(table: String) -> bool:
	for key: String in _rows.get(table, {}):
		if is_row_dirty(table, key):
			return true
	return false


## Tabellen mit ungespeicherten Zeilen (sortiert).
func get_dirty_tables() -> PackedStringArray:
	var result := PackedStringArray()
	for table: String in _rows:
		if is_table_dirty(table):
			result.append(table)
	result.sort()
	return result


## Geänderte Zeilen einer Tabelle für TableSaver, nach Schlüssel sortiert:
## [{"key", "base": {Spalte: Text}, "value": {Spalte: Text}}, …], nur die
## geänderten Spalten.
func get_table_changes(table: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var rows: Dictionary = _rows.get(table, {})
	var keys: Array = rows.keys()
	keys.sort()
	for key: String in keys:
		var entry: Dictionary = rows[key]
		if not entry["exists"] or not entry["exists_base"]:
			continue
		var base := {}
		var value := {}
		for column: String in entry["value"]:
			var now := str(entry["value"][column])
			var before := str(entry["base"].get(column, ""))
			if now != before:
				base[column] = before
				value[column] = now
		if not value.is_empty():
			result.append({"key": key, "base": base, "value": value})
	return result


## Anzahl ungespeicherter Zeilen über alle Tabellen (seit #139 auch neue
## und gelöschte).
func dirty_row_count() -> int:
	var count := 0
	for table: String in _rows:
		count += get_table_changes(table).size() + get_table_added(table).size() + get_table_removed(table).size()
	return count


## Nach dem Speichern einer Tabelle: der aktuelle Stand wird zur Basis; neue
## Zeilen stehen jetzt in der Datei, gelöschte nicht mehr (#139).
func mark_table_saved(table: String) -> void:
	var rows: Dictionary = _rows.get(table, {})
	for key: String in rows.keys():
		var entry: Dictionary = rows[key]
		if not entry["exists"]:
			rows.erase(key)
			continue
		entry["base"] = (entry["value"] as Dictionary).duplicate()
		entry["exists_base"] = true
	changed.emit()


# --- Zeilen anlegen und löschen (#139) -----------------------------------------------

## Zeile erscheint (angelegt, kopiert oder Löschen rückgängig gemacht) mit
## den Zellen cells ({Spalte: Text}). Stand sie zum Löschen vor, ist sie
## wieder da (mit cells als aktuellem Stand); sonst ist sie neu.
func add_row(table: String, key: String, cells: Dictionary) -> void:
	var rows: Dictionary = _rows.get_or_add(table, {})
	if rows.has(key):
		rows[key]["exists"] = true
		rows[key]["value"] = cells.duplicate()
	else:
		rows[key] = {"base": {}, "value": cells.duplicate(), "exists_base": false, "exists": true}
	changed.emit()


## Zeile verschwindet (gelöscht oder Anlegen rückgängig gemacht). base sind
## die Zellen in der Datei, falls die Zeile noch nie berührt wurde. Eine
## neue, nie gespeicherte Zeile verschwindet restlos.
func remove_row(table: String, key: String, base: Dictionary) -> void:
	note_row_base(table, key, base)
	var rows: Dictionary = _rows[table]
	if not rows[key]["exists_base"]:
		rows.erase(key)
	else:
		rows[key]["exists"] = false
	changed.emit()


## Zeile ist neu (steht noch nicht in der Datei).
func is_row_added(table: String, key: String) -> bool:
	var entry: Dictionary = _rows.get(table, {}).get(key, {})
	return not entry.is_empty() and entry["exists"] and not entry["exists_base"]


## Zeile wird beim Speichern gelöscht (steht noch in der Datei).
func is_row_removed(table: String, key: String) -> bool:
	var entry: Dictionary = _rows.get(table, {}).get(key, {})
	return not entry.is_empty() and not entry["exists"]


## Schlüssel aller berührten Zeilen einer Tabelle (auch neue und gelöschte).
func touched_keys(table: String) -> PackedStringArray:
	return PackedStringArray(_rows.get(table, {}).keys())


## Neue Zeilen in der Reihenfolge des Anlegens, für TableSaver:
## [{"key", "cells": {Spalte: Text}}, …].
func get_table_added(table: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var rows: Dictionary = _rows.get(table, {})
	for key: String in rows:
		if rows[key]["exists"] and not rows[key]["exists_base"]:
			result.append({"key": key, "cells": (rows[key]["value"] as Dictionary).duplicate()})
	return result


## Gelöschte Zeilen, nach Schlüssel sortiert, für TableSaver:
## [{"key", "base": {Spalte: Text}}, …].
func get_table_removed(table: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var rows: Dictionary = _rows.get(table, {})
	var keys: Array = rows.keys()
	keys.sort()
	for key: String in keys:
		if not rows[key]["exists"] and rows[key]["exists_base"]:
			result.append({"key": key, "base": (rows[key]["base"] as Dictionary).duplicate()})
	return result


# --- Wegpunkte (#146) ---------------------------------------------------------------

## Zwei Stände einer Route gleich (Namen, Reihenfolge, X/Z, Lage von „Route“)?
static func routes_equal(a: Dictionary, b: Dictionary) -> bool:
	var pa: Array = a.get("points", [])
	var pb: Array = b.get("points", [])
	if pa.size() != pb.size():
		return false
	for i in pa.size():
		if String(pa[i].get("name", "")) != String(pb[i].get("name", "")):
			return false
		var ta: Transform3D = pa[i].get("transform", Transform3D.IDENTITY)
		var tb: Transform3D = pb[i].get("transform", Transform3D.IDENTITY)
		if absf(ta.origin.x - tb.origin.x) > EPSILON or absf(ta.origin.z - tb.origin.z) > EPSILON:
			return false
	return pa.is_empty() or (a.get("transform", Transform3D.IDENTITY) as Transform3D).is_equal_approx(
			b.get("transform", Transform3D.IDENTITY))


## Basis-Stand der Route merken, falls der Bereich zum ersten Mal berührt
## wird (sonst ohne Wirkung).
func note_route_base(zone_path: String, node_path: String, base: Dictionary) -> void:
	var routes: Dictionary = _routes.get_or_add(zone_path, {})
	if not routes.has(node_path):
		routes[node_path] = {"base": base.duplicate(true), "value": base.duplicate(true)}


## Aktuellen Stand der Route setzen (Basis vorher mit note_route_base merken).
func set_route(zone_path: String, node_path: String, value: Dictionary) -> void:
	note_route_base(zone_path, node_path, value)
	_routes[zone_path][node_path]["value"] = value.duplicate(true)
	changed.emit()


## Aktueller Stand einer berührten Route oder {}.
func get_route(zone_path: String, node_path: String) -> Dictionary:
	return (_routes.get(zone_path, {}).get(node_path, {}).get("value", {}) as Dictionary).duplicate(true)


## Basis-Stand einer berührten Route oder {}.
func get_route_base(zone_path: String, node_path: String) -> Dictionary:
	return (_routes.get(zone_path, {}).get(node_path, {}).get("base", {}) as Dictionary).duplicate(true)


## Geänderte Routen schon gespeicherter Bereiche, nach Knotenpfad sortiert,
## für den Patcher: [{"node_path", "base": Stand, "value": Stand}, …] (ohne
## gesetzte und gelöschte Bereiche; deren Route steht in get_added).
func get_route_changes(zone_path: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var routes: Dictionary = _routes.get(zone_path, {})
	var paths: Array = routes.keys()
	paths.sort()
	for node_path: String in paths:
		if _is_added_or_removed(zone_path, node_path):
			continue
		var entry: Dictionary = routes[node_path]
		if not routes_equal(entry["base"], entry["value"]):
			result.append({"node_path": node_path, "base": (entry["base"] as Dictionary).duplicate(true),
					"value": (entry["value"] as Dictionary).duplicate(true)})
	return result


## Berührte Routen mit genau einem Wegpunkt (unvollständig: Speichern
## gesperrt), ohne gelöschte Bereiche: [{"zone_path", "node_path"}, …].
func get_incomplete_routes() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var zone_paths: Array = _routes.keys()
	zone_paths.sort()
	for zone_path: String in zone_paths:
		var paths: Array = (_routes[zone_path] as Dictionary).keys()
		paths.sort()
		for node_path: String in paths:
			if is_removed(zone_path, node_path):
				continue
			if (_routes[zone_path][node_path]["value"].get("points", []) as Array).size() == 1:
				result.append({"zone_path": zone_path, "node_path": node_path})
	return result


# --- Setzen und Löschen (#106) ------------------------------------------------------

## Objekt erscheint (gesetzt, kopiert oder Löschen rückgängig gemacht).
## Stand es zum Löschen vor, hebt sich das auf; sonst ist es neu.
func note_added(zone_path: String, node_path: String, entry: Dictionary) -> void:
	var removed: Dictionary = _removed.get(zone_path, {})
	if removed.has(node_path):
		removed.erase(node_path)
	else:
		_added.get_or_add(zone_path, {})[node_path] = entry.duplicate(true)
	changed.emit()


## Objekt verschwindet (gelöscht oder Setzen rückgängig gemacht). War es neu,
## hebt sich das auf (auch seine Verschiebungen); sonst wird es beim
## Speichern aus der Datei entfernt. entry["base"] ist der Wert in der Datei.
func note_removed(zone_path: String, node_path: String, entry: Dictionary) -> void:
	var added: Dictionary = _added.get(zone_path, {})
	if added.has(node_path):
		added.erase(node_path)
		_zones.get(zone_path, {}).erase(node_path)
		_properties.get(zone_path, {}).erase(node_path)
		_routes.get(zone_path, {}).erase(node_path)
	else:
		var copy := entry.duplicate()
		if not copy.has("base"):
			copy["base"] = get_base(zone_path, node_path)
		_removed.get_or_add(zone_path, {})[node_path] = copy
	changed.emit()


## Matrix eines gesetzten Objekts nachführen (nach Verschieben/Drehen).
func set_added_transform(zone_path: String, node_path: String, transform: Transform3D) -> void:
	var added: Dictionary = _added.get(zone_path, {})
	if added.has(node_path):
		added[node_path]["transform"] = transform


func is_added(zone_path: String, node_path: String) -> bool:
	return _added.get(zone_path, {}).has(node_path)


func is_removed(zone_path: String, node_path: String) -> bool:
	return _removed.get(zone_path, {}).has(node_path)


## Gesetzte Objekte eines Gebiets in der Reihenfolge des Setzens, für den
## Patcher: [{"node_path", "scene", "transform"}, …]; seit #139 bei Knoten
## mit Skript statt "scene" "type", "script", "properties" (mit den
## aktuellen Werten, z. B. einem später geänderten Radius) und "defaults",
## dazu "children" (feste Punkte) und seit #145 "route" (Route mit Wegpunkten).
func get_added(zone_path: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var added: Dictionary = _added.get(zone_path, {})
	for node_path: String in added:
		var entry: Dictionary = added[node_path]
		var item := {"node_path": node_path, "scene": entry.get("scene", ""), "transform": entry["transform"]}
		if entry.get("script", "") != "":
			var properties: Dictionary = (entry.get("properties", {}) as Dictionary).duplicate()
			var touched: Dictionary = _properties.get(zone_path, {}).get(node_path, {})
			for property: String in touched:
				properties[property] = touched[property]["value"]
			item["type"] = entry.get("type", "")
			item["script"] = entry["script"]
			item["properties"] = properties
			item["defaults"] = (entry.get("defaults", {}) as Dictionary).duplicate()
			if not (entry.get("children", []) as Array).is_empty():
				item["children"] = (entry["children"] as Array).duplicate(true)
			# Route einer Patrouille (#145).
			if not (entry.get("route", {}) as Dictionary).is_empty():
				item["route"] = (entry["route"] as Dictionary).duplicate(true)
			# Wegpunkte aus dem Werkzeug „Route“ (#146) gehen vor.
			var tracked: Dictionary = _routes.get(zone_path, {}).get(node_path, {})
			if not tracked.is_empty():
				var points: Array = tracked["value"].get("points", [])
				item.erase("route")
				if not points.is_empty():
					item["route"] = {"name": ROUTE_NODE, "points": points.duplicate(true),
							"transform": tracked["value"].get("transform", Transform3D.IDENTITY)}
		result.append(item)
	return result


## Gelöschte Objekte eines Gebiets, für den Patcher: [{"node_path", "base"}, …].
func get_removed(zone_path: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var removed: Dictionary = _removed.get(zone_path, {})
	for node_path: String in removed:
		var entry := {"node_path": node_path}
		if not (removed[node_path].get("base", {}) as Dictionary).is_empty():
			entry["base"] = removed[node_path]["base"]
		result.append(entry)
	return result


## Ungespeichert gesetzte und gelöschte Exemplare einer Szene (#163, „Wo
## benutzt?“): {Gebiets-Szene → {"added": n, "removed": m}}, nur Gebiete mit
## mindestens einem.
func unsaved_scene_counts(scene_path: String) -> Dictionary:
	var result := {}
	for part: Array in [[_added, "added"], [_removed, "removed"]]:
		var by_zone: Dictionary = part[0]
		for zone_path: String in by_zone:
			for node_path: String in by_zone[zone_path]:
				if String(by_zone[zone_path][node_path].get("scene", "")) == scene_path:
					var counts: Dictionary = result.get_or_add(zone_path, {"added": 0, "removed": 0})
					counts[part[1]] += 1
	return result


## Namen, die in parent noch in der Datei stehen, aber gelöscht werden
## (dürfen für neue Objekte nicht vergeben werden).
func removed_names(zone_path: String, parent: String) -> PackedStringArray:
	var result := PackedStringArray()
	for node_path: String in _removed.get(zone_path, {}):
		if node_path.get_base_dir() == parent:
			result.append(node_path.get_file())
	return result


func _is_added_or_removed(zone_path: String, node_path: String) -> bool:
	return is_added(zone_path, node_path) or is_removed(zone_path, node_path)


## Gebiets-Szenen mit ungespeicherten Änderungen (sortiert).
func get_dirty_zones() -> PackedStringArray:
	var result: PackedStringArray = []
	for zones: Dictionary in [_zones, _added, _removed, _properties, _routes]:
		for zone_path: String in zones:
			if not result.has(zone_path) and is_zone_dirty(zone_path):
				result.append(zone_path)
	result.sort()
	return result


## Seit #107 auch ungespeicherte Tabellenzeilen.
func has_dirty() -> bool:
	return not get_dirty_zones().is_empty() or not get_dirty_tables().is_empty()


## Anzahl der geänderten, gesetzten und gelöschten Knoten über alle Gebiete
## (ein Knoten mit neuer Stelle und neuem Radius zählt einmal, #107).
func dirty_node_count() -> int:
	var count := 0
	var zone_paths: Dictionary = {}
	for zones: Dictionary in [_zones, _properties, _routes]:
		for zone_path: String in zones:
			zone_paths[zone_path] = true
	for zone_path: String in zone_paths:
		var nodes: Dictionary = {}
		for change in get_changes(zone_path):
			nodes[change["node_path"]] = true
		for change in get_property_changes(zone_path):
			nodes[change["node_path"]] = true
		for change in get_route_changes(zone_path):
			nodes[change["node_path"]] = true
		count += nodes.size()
	for zone_path: String in _added:
		count += (_added[zone_path] as Dictionary).size()
	for zone_path: String in _removed:
		count += (_removed[zone_path] as Dictionary).size()
	return count


## Geänderte Knoten eines Gebiets, nach Knotenpfad sortiert:
## [{"node_path": "Placeholders/Spawn2", "base": {x, z, yaw}, "value": {x, z, yaw}}, …].
## Unveränderte (zurückgenommene) Knoten fehlen, ebenso gesetzte und
## gelöschte (die stehen in get_added bzw. get_removed, #106).
func get_changes(zone_path: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var nodes: Dictionary = _zones.get(zone_path, {})
	var paths: Array = nodes.keys()
	paths.sort()
	for node_path: String in paths:
		if is_node_dirty(zone_path, node_path) and not _is_added_or_removed(zone_path, node_path):
			result.append({"node_path": node_path, "base": nodes[node_path]["base"].duplicate(),
					"value": nodes[node_path]["value"].duplicate()})
	return result


## Nach dem Speichern (#132): der aktuelle Stand wird zum Basiswert, das
## Gebiet ist sauber. Ein späteres Rückgängig macht es wieder „ungespeichert“.
## Gesetzte Objekte stehen jetzt in der Datei, gelöschte nicht mehr (#106).
func mark_saved(zone_path: String) -> void:
	var nodes: Dictionary = _zones.get(zone_path, {})
	var routes: Dictionary = _routes.get(zone_path, {})
	for node_path: String in _removed.get(zone_path, {}):
		nodes.erase(node_path)
		routes.erase(node_path)
	for node_path: String in routes:
		routes[node_path]["base"] = (routes[node_path]["value"] as Dictionary).duplicate(true)
	_added.erase(zone_path)
	_removed.erase(zone_path)
	for node_path: String in nodes:
		nodes[node_path]["base"] = nodes[node_path]["value"].duplicate()
	var props: Dictionary = _properties.get(zone_path, {})
	for node_path: String in props:
		for property: String in props[node_path]:
			props[node_path][property]["base"] = props[node_path][property]["value"]
	changed.emit()


## Alles vergessen (Welt verlassen).
func clear() -> void:
	_zones.clear()
	_added.clear()
	_removed.clear()
	_properties.clear()
	_rows.clear()
	_routes.clear()
	changed.emit()
