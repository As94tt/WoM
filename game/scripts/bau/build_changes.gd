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
## „Ungespeichert“ heißt: aktueller Wert ≠ Basiswert. Rückgängig bis zum
## Ausgangszustand macht ein Gebiet also wieder sauber. Spätere Werkzeuge
## (W2–W6) melden ihre Änderungen hier ebenfalls an.

## Ein Gebiet ist sauber geworden oder hat neue Änderungen.
signal changed

## Toleranz beim Vergleich von Werten (Meter bzw. Bogenmaß).
const EPSILON := 0.0001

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


## Wert {x, z, yaw}.
static func make_value(x: float, z: float, yaw: float) -> Dictionary:
	return {"x": x, "z": z, "yaw": yaw}


static func values_equal(a: Dictionary, b: Dictionary) -> bool:
	return absf(float(a.get("x", 0.0)) - float(b.get("x", 0.0))) <= EPSILON \
			and absf(float(a.get("z", 0.0)) - float(b.get("z", 0.0))) <= EPSILON \
			and absf(angle_difference(float(a.get("yaw", 0.0)), float(b.get("yaw", 0.0)))) <= EPSILON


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
	return false


# --- Setzen und Löschen (#106) ------------------------------------------------------

## Objekt erscheint (gesetzt, kopiert oder Löschen rückgängig gemacht).
## Stand es zum Löschen vor, hebt sich das auf; sonst ist es neu.
func note_added(zone_path: String, node_path: String, entry: Dictionary) -> void:
	var removed: Dictionary = _removed.get(zone_path, {})
	if removed.has(node_path):
		removed.erase(node_path)
	else:
		_added.get_or_add(zone_path, {})[node_path] = entry.duplicate()
	changed.emit()


## Objekt verschwindet (gelöscht oder Setzen rückgängig gemacht). War es neu,
## hebt sich das auf (auch seine Verschiebungen); sonst wird es beim
## Speichern aus der Datei entfernt. entry["base"] ist der Wert in der Datei.
func note_removed(zone_path: String, node_path: String, entry: Dictionary) -> void:
	var added: Dictionary = _added.get(zone_path, {})
	if added.has(node_path):
		added.erase(node_path)
		_zones.get(zone_path, {}).erase(node_path)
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
## Patcher: [{"node_path", "scene", "transform"}, …].
func get_added(zone_path: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var added: Dictionary = _added.get(zone_path, {})
	for node_path: String in added:
		result.append({"node_path": node_path, "scene": added[node_path]["scene"],
				"transform": added[node_path]["transform"]})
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
	for zones: Dictionary in [_zones, _added, _removed]:
		for zone_path: String in zones:
			if not result.has(zone_path) and is_zone_dirty(zone_path):
				result.append(zone_path)
	result.sort()
	return result


func has_dirty() -> bool:
	return not get_dirty_zones().is_empty()


## Anzahl der geänderten, gesetzten und gelöschten Knoten über alle Gebiete.
func dirty_node_count() -> int:
	var count := 0
	for zone_path: String in _zones:
		count += get_changes(zone_path).size()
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
	for node_path: String in _removed.get(zone_path, {}):
		nodes.erase(node_path)
	_added.erase(zone_path)
	_removed.erase(zone_path)
	for node_path: String in nodes:
		nodes[node_path]["base"] = nodes[node_path]["value"].duplicate()
	changed.emit()


## Alles vergessen (Welt verlassen).
func clear() -> void:
	_zones.clear()
	_added.clear()
	_removed.clear()
	changed.emit()
