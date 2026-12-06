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
	for node_path: String in _zones.get(zone_path, {}):
		if is_node_dirty(zone_path, node_path):
			return true
	return false


## Gebiets-Szenen mit ungespeicherten Änderungen (sortiert).
func get_dirty_zones() -> PackedStringArray:
	var result: PackedStringArray = []
	for zone_path: String in _zones:
		if is_zone_dirty(zone_path):
			result.append(zone_path)
	result.sort()
	return result


func has_dirty() -> bool:
	return not get_dirty_zones().is_empty()


## Anzahl der geänderten Knoten über alle Gebiete.
func dirty_node_count() -> int:
	var count := 0
	for zone_path: String in _zones:
		count += get_changes(zone_path).size()
	return count


## Geänderte Knoten eines Gebiets, nach Knotenpfad sortiert:
## [{"node_path": "Placeholders/Spawn2", "base": {x, z, yaw}, "value": {x, z, yaw}}, …].
## Unveränderte (zurückgenommene) Knoten fehlen.
func get_changes(zone_path: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var nodes: Dictionary = _zones.get(zone_path, {})
	var paths: Array = nodes.keys()
	paths.sort()
	for node_path: String in paths:
		if is_node_dirty(zone_path, node_path):
			result.append({"node_path": node_path, "base": nodes[node_path]["base"].duplicate(),
					"value": nodes[node_path]["value"].duplicate()})
	return result


## Nach dem Speichern (#132): der aktuelle Stand wird zum Basiswert, das
## Gebiet ist sauber. Ein späteres Rückgängig macht es wieder „ungespeichert“.
func mark_saved(zone_path: String) -> void:
	var nodes: Dictionary = _zones.get(zone_path, {})
	if nodes.is_empty():
		return
	for node_path: String in nodes:
		nodes[node_path]["base"] = nodes[node_path]["value"].duplicate()
	changed.emit()


## Alles vergessen (Welt verlassen).
func clear() -> void:
	_zones.clear()
	changed.emit()
