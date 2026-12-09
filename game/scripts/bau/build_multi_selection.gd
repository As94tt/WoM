class_name BuildMultiSelection
extends RefCounted
## Mehrfachauswahl des Bau-Modus (Ticket #156, W2b-3). Gehört zu BuildMode
## (BuildMode.get_selection, select_nodes, toggle_selected); BuildMode behält
## den Anker (get_selected = zuletzt gewähltes bzw. angeklicktes Objekt).
##
## - Auswahlmenge: Reihenfolge der Wahl, ohne Doppelte, nur auswählbare
##   Knoten; gelöschte oder entfernte Knoten fallen von selbst heraus.
## - Gruppe verschieben (Ziehen, Pfeiltasten): Raster und Gebietsgrenze
##   gelten für den Anker, alle anderen bekommen denselben Versatz. Der
##   Versatz wird so begrenzt, dass kein Objekt sein Gebiet verlässt (die
##   Gruppe bleibt starr). Ein Schritt im Verlauf („3 Objekte bewegen“,
##   BuildMode.apply_group_values); Pfeiltasten werden über merge_key (die
##   sortierten Knotenpfade) zusammengefasst.
## - Gruppe löschen: nur, was BuildSelection.can_delete erlaubt (seit #164
##   auch NPC-Punkte unter Npcs); Spawner
##   werden in Gruppen nicht mitgelöscht (sie dürfen aber mitverschoben
##   werden). Meldung „1 von 3 nicht gelöscht: …“; der Rest bleibt gewählt.
## - Gruppe drehen (#159, W2b-4): R/Umschalt+R drehen alle Positionen um den
##   gemeinsamen Mittelpunkt (Mittelwert der Positionen, nicht gerastet) und
##   jedes Objekt um denselben Winkel; kein Nachrasten. Verließe ein Objekt
##   sein Gebiet, wird der ganze Schritt abgelehnt (Hinweis). Tastenfolgen
##   werden über merge_key („gruppe-drehen|…“) ein Schritt.
## - Gruppe skalieren (#159): + = Faktor 1 + scale_step, − = Kehrwert. Die
##   Positionen werden vom Mittelpunkt aus gestreckt, die Größe jedes
##   skalierbaren Objekts mit dem Faktor multipliziert. Nicht skalierbare
##   (Spawner, Punkte, NPCs …) behalten ihre Größe, rücken aber mit (Hinweis).
##   Verletzte ein Objekt scale_min/scale_max oder verließe es sein Gebiet,
##   wird der ganze Schritt abgelehnt. merge_key „gruppe-groesse|…“.
## - Gruppe kopieren (#159, Strg+D): was BuildSelection.can_duplicate erlaubt,
##   ohne Spawner („Spawner einzeln kopieren“, eigene Zeile in
##   spawngruppen.csv je Kopie). Die Gruppe wird starr um copy_offset nach
##   Kamera-rechts versetzt, der Versatz an den Gebietsgrenzen begrenzt; ohne
##   Platz keine Kopie. Ein Schritt („3 Objekte kopieren“); danach sind nur
##   die Kopien gewählt (Anker = Kopie des Ankers), Rückgängig wählt wieder
##   die Originale.
## Rein lokal, kein RPC (der Bau-Modus gibt es nur offline).

const LEAVES_ZONE := "Gruppe würde das Gebiet verlassen: nichts geändert."
const KEEP_SIZE_ONE := "1 Objekt behält seine Größe."
const KEEP_SIZE_MANY := "%d Objekte behalten ihre Größe."
const NOT_DELETED := "%d von %d nicht gelöscht: %s."
const SPAWNER_SINGLE := "Spawner einzeln löschen"
const NOT_COPIED := "%d von %d nicht kopiert: %s."
const SPAWNER_COPY_SINGLE := "Spawner einzeln kopieren"
const NOTHING_COPYABLE := "Nichts kopiert: %s."
const NO_ROOM := "Kein Platz im Gebiet: nichts kopiert."
const ONLY_BUILDINGS_PROPS := "nur Objekte unter Buildings und Props und NPC-Punkte"
const NOTHING_DELETABLE := "Nichts gelöscht: %s."
## So viele Namen nennt die Auswahlzeile, danach „und 2 weitere“.
const NAMES_SHOWN := 3

var mode: BuildMode = null
var _nodes: Array[Node3D] = []


func _init(build_mode: BuildMode) -> void:
	mode = build_mode


# --- Auswahlmenge ------------------------------------------------------------------

## Gewählte Knoten in der Reihenfolge der Wahl (nur gültige im Baum).
func get_nodes() -> Array[Node3D]:
	var result: Array[Node3D] = []
	for node in _nodes:
		if is_instance_valid(node) and node.is_inside_tree():
			result.append(node)
	return result


func size() -> int:
	return get_nodes().size()


func has(node: Node3D) -> bool:
	return node != null and get_nodes().has(node)


## Menge setzen (Doppelte und nicht auswählbare fallen weg).
func set_nodes(nodes: Array) -> void:
	_nodes.clear()
	for node: Variant in nodes:
		if is_instance_valid(node) and node is Node3D and BuildSelection.is_selectable(node) and not _nodes.has(node):
			_nodes.append(node)


func erase(node: Node3D) -> void:
	_nodes.erase(node)


# --- Verschieben --------------------------------------------------------------------

## Ausgangslage aller gewählten Knoten: {Knoten: {"value": Wert, "world":
## Welt-XZ}} (für Vorschau, Abbruch und den Verlaufsschritt).
func capture() -> Dictionary:
	var start := {}
	for node in get_nodes():
		start[node] = {"value": BuildSelection.get_value(node), "world": _xz(node)}
	return start


## Versatz delta so begrenzen, dass jeder Punkt in seinem Rechteck bleibt
## (Rand inklusive). Liegt ein Punkt schon außerhalb, darf er stehen bleiben.
static func clamp_delta(points: Array[Vector2], rects: Array[Rect2], delta: Vector2) -> Vector2:
	var lo := Vector2(-INF, -INF)
	var hi := Vector2(INF, INF)
	for i in points.size():
		var p := points[i]
		var r := rects[i]
		lo.x = maxf(lo.x, minf(r.position.x - p.x, 0.0))
		lo.y = maxf(lo.y, minf(r.position.y - p.y, 0.0))
		hi.x = minf(hi.x, maxf(r.end.x - p.x, 0.0))
		hi.y = minf(hi.y, maxf(r.end.y - p.y, 0.0))
	return Vector2(clampf(delta.x, lo.x, hi.x), clampf(delta.y, lo.y, hi.y))


## Vorschau ohne Verlaufseintrag: Gruppe so verschieben, dass anchor (aus
## start) bei anchor_world landet; der Versatz wird an den Gebietsgrenzen
## aller Objekte begrenzt. Rückgabe: angewandter Versatz.
func preview_move(start: Dictionary, anchor: Node3D, anchor_world: Vector2) -> Vector2:
	if not start.has(anchor):
		return Vector2.ZERO
	var delta := anchor_world - (start[anchor]["world"] as Vector2)
	delta = _clamp_to_zones(start, delta)
	_apply_delta(start, delta)
	return delta


## Ausgangslage wiederherstellen (Abbruch).
func restore(start: Dictionary) -> void:
	for node: Variant in start:
		if is_instance_valid(node):
			BuildSelection.apply_value(node, start[node]["value"])


## Gruppe um einen Pfeiltasten-Schritt verschieben (Ziel des Ankers wie
## BuildMode.nudge_target). false, wenn ein Objekt sein Gebiet verlassen
## würde (wie bei einem einzelnen Objekt) oder nichts gewählt ist.
func nudge(direction: Vector2) -> bool:
	var anchor := mode.get_selected()
	if anchor == null or direction == Vector2.ZERO:
		return false
	var start := capture()
	var delta := mode.nudge_target(anchor, direction) - _xz(anchor)
	for node: Node3D in start:
		var zone := BuildSelection.zone_of(node)
		if zone != null and not BuildMode._rect_contains(zone.get_rect(), (start[node]["world"] as Vector2) + delta):
			return false
	_apply_delta(start, delta)
	return commit_move(start, true)


## Verschiebung seit start als ein Schritt im Verlauf (die Knoten stehen
## schon am Ziel). merge: Pfeiltastenfolgen zusammenfassen. false, wenn
## sich nichts geändert hat.
func commit_move(start: Dictionary, merge := false) -> bool:
	return commit_values(start, "bewegen", "gruppe|" if merge else "")


## Änderung seit start (die Knoten stehen schon am Ziel) als ein Schritt
## „3 Objekte <verb>“ im Verlauf (BuildMode.apply_group_values). merge_prefix
## ≠ "": Tastenfolgen mit demselben Präfix und denselben Knoten werden ein
## Schritt (eigener Präfix je Befehl, damit Drehen nicht mit Bewegen
## verschmilzt). false (und Ausgangslage), wenn sich nichts geändert hat.
func commit_values(start: Dictionary, verb: String, merge_prefix := "") -> bool:
	var before: Array[Dictionary] = []
	var after: Array[Dictionary] = []
	var keys := PackedStringArray()
	var anchor := mode.get_selected()
	var anchor_index := 0
	var changed := false
	for node: Variant in start:
		if not is_instance_valid(node):
			continue
		var zone_path := BuildSelection.zone_path_of(node)
		var node_path := BuildSelection.node_path_of(node)
		var old_value: Dictionary = start[node]["value"]
		var new_value := BuildSelection.get_value(node)
		if not BuildChanges.values_equal(old_value, new_value):
			changed = true
		mode.changes.note_base(zone_path, node_path, old_value)
		if node == anchor:
			anchor_index = before.size()
		before.append({"zone_path": zone_path, "node_path": node_path, "value": old_value})
		after.append({"zone_path": zone_path, "node_path": node_path, "value": new_value})
		keys.append("%s|%s" % [zone_path, node_path])
	if not changed:
		restore(start)
		return false
	keys.sort()
	mode.history.add_step(step_name(after.size(), verb, String((start.keys()[0] as Node).name)),
			mode.apply_group_values.bind(after, anchor_index),
			mode.apply_group_values.bind(before, anchor_index),
			merge_prefix + ",".join(keys) if merge_prefix != "" else "")
	return true


func _apply_delta(start: Dictionary, delta: Vector2) -> void:
	for node: Variant in start:
		if is_instance_valid(node):
			BuildSelection.apply_value(node, BuildSelection.value_at_world(node, (start[node]["world"] as Vector2) + delta))


func _clamp_to_zones(start: Dictionary, delta: Vector2) -> Vector2:
	var points: Array[Vector2] = []
	var rects: Array[Rect2] = []
	for node: Variant in start:
		var zone := BuildSelection.zone_of(node) if is_instance_valid(node) else null
		if zone == null:
			continue
		points.append(start[node]["world"])
		rects.append(zone.get_rect())
	return clamp_delta(points, rects, delta)


# --- Drehen (#159) -------------------------------------------------------------------

## Gruppe um steps Drehschritte (settings.rotate_step_deg; positiv = nach
## rechts, im Uhrzeigersinn von oben) um den gemeinsamen Mittelpunkt drehen.
## Ein Schritt im Verlauf; false (mit Hinweis), wenn ein Objekt sein Gebiet
## verlassen würde.
func rotate(steps: int) -> bool:
	if steps == 0 or get_nodes().is_empty():
		return false
	var angle := -steps * deg_to_rad(mode.settings.rotate_step_deg)
	var start := capture()
	var targets := BuildGroupTransform.rotate_points(_points(start), BuildGroupTransform.center(_points(start)), angle)
	if not BuildGroupTransform.all_inside(targets, _rects(start)):
		mode.show_notice(LEAVES_ZONE)
		return false
	var i := 0
	for node: Node3D in start:
		var value := BuildSelection.value_at_world(node, targets[i])
		value["yaw"] = wrapf(float(start[node]["value"]["yaw"]) + angle, -PI, PI)
		value["scale"] = start[node]["value"]["scale"]
		BuildSelection.apply_value(node, value)
		i += 1
	return commit_values(start, "drehen", "gruppe-drehen|")


# --- Skalieren (#159) ----------------------------------------------------------------

## Gruppe um steps Größenschritte größer (positiv) bzw. kleiner machen
## (BuildGroupTransform.scale_factor). Ein Schritt im Verlauf; false (mit
## Hinweis), wenn nichts skalierbar ist, eine Größe die Grenzen verletzte
## oder ein Objekt sein Gebiet verließe.
func scale(steps: int) -> bool:
	if steps == 0 or get_nodes().is_empty():
		return false
	var start := capture()
	var sizes: Array[float] = []
	for node: Node3D in start:
		if BuildSelection.can_scale(node):
			sizes.append(float(start[node]["value"]["scale"]))
	if sizes.is_empty():
		mode.show_notice(BuildMode.NOT_SCALABLE)
		return false
	var settings := mode.settings
	var factor := BuildGroupTransform.scale_factor(steps, settings.scale_step)
	if not BuildGroupTransform.scales_in_range(sizes, factor, settings.scale_min, settings.scale_max):
		mode.show_notice(mode.scale_limit_text())
		return false
	var targets := BuildGroupTransform.scale_points(_points(start), BuildGroupTransform.center(_points(start)), factor)
	if not BuildGroupTransform.all_inside(targets, _rects(start)):
		mode.show_notice(LEAVES_ZONE)
		return false
	var i := 0
	for node: Node3D in start:
		var old_value: Dictionary = start[node]["value"]
		var value := BuildSelection.value_at_world(node, targets[i])
		value["yaw"] = old_value["yaw"]
		value["scale"] = BuildGroupTransform.scaled(float(old_value["scale"]), factor) 				if BuildSelection.can_scale(node) else old_value["scale"]
		BuildSelection.apply_value(node, value)
		i += 1
	if not commit_values(start, "skalieren", "gruppe-groesse|"):
		return false
	var kept := start.size() - sizes.size()
	if kept > 0:
		mode.show_notice(keep_size_text(kept))
	return true


## „1 Objekt behält seine Größe.“ bzw. „3 Objekte behalten ihre Größe.“
static func keep_size_text(count: int) -> String:
	return KEEP_SIZE_ONE if count == 1 else KEEP_SIZE_MANY % count


## Welt-XZ aller Knoten aus start (Reihenfolge wie start).
func _points(start: Dictionary) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for node: Variant in start:
		result.append(start[node]["world"])
	return result


## Gebietsrechteck je Knoten aus start (ohne Gebiet: Rect2() = keine Grenze).
func _rects(start: Dictionary) -> Array[Rect2]:
	var result: Array[Rect2] = []
	for node: Variant in start:
		var zone := BuildSelection.zone_of(node) if is_instance_valid(node) else null
		result.append(zone.get_rect() if zone != null else Rect2())
	return result


# --- Löschen ------------------------------------------------------------------------

## Gewählte Objekte löschen, soweit erlaubt (ohne Spawner); ein Schritt im
## Verlauf. Nicht gelöschte bleiben gewählt, Hinweis „n von m nicht
## gelöscht: …“. false, wenn nichts gelöscht werden durfte.
func delete() -> bool:
	var nodes := get_nodes()
	var removes: Array[Dictionary] = []
	var adds: Array[Dictionary] = []
	var kept: Array[Dictionary] = []
	var reasons := PackedStringArray()
	for node in nodes:
		var zone_path := BuildSelection.zone_path_of(node)
		var node_path := BuildSelection.node_path_of(node)
		var reason := ""
		if BuildSelection.is_spawn_area(node):
			reason = SPAWNER_SINGLE
		elif not BuildSelection.can_delete(node):
			reason = ONLY_BUILDINGS_PROPS
		if reason != "":
			kept.append({"zone_path": zone_path, "node_path": node_path})
			if not reasons.has(reason):
				reasons.append(reason)
			continue
		removes.append({"zone_path": zone_path, "node_path": node_path})
		adds.append({"zone_path": zone_path, "entry": mode._entry_of(node)})
	if removes.is_empty():
		mode.show_notice(NOTHING_DELETABLE % "; ".join(reasons))
		return false
	mode.history.add_step(step_name(removes.size(), "löschen", String(adds[0]["entry"]["name"])),
			mode.apply_group_remove.bind(removes, kept), mode.apply_group_add.bind(adds))
	if not kept.is_empty():
		mode.show_notice(NOT_DELETED % [kept.size(), nodes.size(), "; ".join(reasons)])
	return true


# --- Kopieren (#159) -----------------------------------------------------------------

## Gewählte Objekte kopieren, soweit erlaubt (ohne Spawner); ein Schritt im
## Verlauf, danach sind nur die Kopien gewählt. Rückgabe: Kopie des Ankers
## (bzw. die letzte Kopie) oder null (mit Hinweis), wenn nichts kopiert wurde.
func duplicate() -> Node3D:
	var nodes := get_nodes()
	var anchor := mode.get_selected()
	var copyable: Array[Node3D] = []
	var reasons := PackedStringArray()
	for node in nodes:
		var reason := ""
		if BuildSelection.is_spawn_area(node):
			reason = SPAWNER_COPY_SINGLE
		elif not BuildSelection.can_duplicate(node):
			reason = ONLY_BUILDINGS_PROPS
		if reason != "":
			if not reasons.has(reason):
				reasons.append(reason)
			continue
		copyable.append(node)
	if copyable.is_empty():
		mode.show_notice(NOTHING_COPYABLE % "; ".join(reasons))
		return null
	var points: Array[Vector2] = []
	var rects: Array[Rect2] = []
	for node in copyable:
		points.append(_xz(node))
		rects.append(BuildSelection.zone_of(node).get_rect())
	var delta := clamp_delta(points, rects, mode.copy_direction() * mode.settings.copy_offset)
	if delta.length() <= BuildChanges.EPSILON:
		mode.show_notice(NO_ROOM)
		return null
	# Kopien (Namen auch untereinander eindeutig) und die bisherige Auswahl.
	var adds: Array[Dictionary] = []
	var removes: Array[Dictionary] = []
	var taken := {}
	var copy_anchor := copyable.size() - 1
	for i in copyable.size():
		var node := copyable[i]
		var zone_path := BuildSelection.zone_path_of(node)
		var parent := String(node.get_parent().name)
		var key := "%s|%s" % [zone_path, parent]
		var names: PackedStringArray = taken.get(key, PackedStringArray())
		var entry := mode.copy_entry(node, points[i] + delta, names)
		names.append(String(entry["name"]))
		taken[key] = names
		adds.append({"zone_path": zone_path, "entry": entry})
		removes.append({"zone_path": zone_path, "node_path": "%s/%s" % [parent, entry["name"]]})
		if node == anchor:
			copy_anchor = i
	var originals: Array[Dictionary] = []
	var original_anchor := -1
	for node in nodes:
		if node == anchor:
			original_anchor = originals.size()
		originals.append({"zone_path": BuildSelection.zone_path_of(node), "node_path": BuildSelection.node_path_of(node)})
	mode.history.add_step(step_name(adds.size(), "kopieren", String(copyable[0].name)),
			mode.apply_group_add.bind(adds, copy_anchor),
			mode.apply_group_remove.bind(removes, originals, original_anchor))
	if copyable.size() < nodes.size():
		mode.show_notice(NOT_COPIED % [nodes.size() - copyable.size(), nodes.size(), "; ".join(reasons)])
	var entry: Dictionary = adds[copy_anchor]["entry"]
	return mode.find_zone_node(adds[copy_anchor]["zone_path"], "%s/%s" % [entry["parent"], entry["name"]])


# --- Anzeige ------------------------------------------------------------------------

## Name eines Verlaufsschritts: „Zaun bewegen“ (ein Objekt) bzw.
## „3 Objekte bewegen“.
static func step_name(count: int, verb: String, single_name: String) -> String:
	return "%s %s" % [single_name, verb] if count == 1 else "%d Objekte %s" % [count, verb]


## „Zaun, Zaun2, Baum“ bzw. ab vier Namen „Zaun, Zaun2, Baum und 2 weitere“.
static func names_text(names: PackedStringArray) -> String:
	if names.size() <= NAMES_SHOWN:
		return ", ".join(names)
	var rest := names.size() - NAMES_SHOWN
	return "%s und %d %s" % [", ".join(names.slice(0, NAMES_SHOWN)), rest, "weiteres" if rest == 1 else "weitere"]


## Zeilen fürs Infofeld bei einer Gruppe: Auswahlzeile „Auswahl: 3 Objekte
## · Zaun, Zaun2, Baum · Wolfswiese“ (mehrere Gebiete: „Gebiete:
## Wolfswiese, Startdorf“), danach der Neustart-Hinweis (falls ein Objekt
## ihn braucht) und die Tastenzeile (nur Gruppenbefehle, keys_text).
func describe() -> PackedStringArray:
	var nodes := get_nodes()
	var names := PackedStringArray()
	var zones := PackedStringArray()
	var restart := false
	var deletable := false
	var copyable := false
	var scalable := false
	for node in nodes:
		names.append(String(node.name))
		var zone := BuildSelection.zone_of(node)
		var zone_name := zone.get_display_name() if zone != null else "–"
		if not zones.has(zone_name):
			zones.append(zone_name)
		restart = restart or BuildSelection.needs_restart_hint(node)
		deletable = deletable or (BuildSelection.can_delete(node) and not BuildSelection.is_spawn_area(node))
		copyable = copyable or (BuildSelection.can_duplicate(node) and not BuildSelection.is_spawn_area(node))
		scalable = scalable or BuildSelection.can_scale(node)
	var where := zones[0] if zones.size() == 1 else "Gebiete: %s" % ", ".join(zones)
	var lines: PackedStringArray = ["Auswahl: %d Objekte · %s · %s" % [nodes.size(), names_text(names), where]]
	if restart:
		lines.append(BuildSelection.RESTART_HINT)
	lines.append(keys_text(deletable, copyable, scalable))
	return lines


## Tastenzeile einer Gruppe (#159): „R/Umschalt+R drehen um die Mitte ·
## +/− Größe · Strg+D kopiert · Entf löscht“, nur was für die Auswahl gilt.
static func keys_text(deletable: bool, copyable: bool, scalable: bool) -> String:
	var keys: PackedStringArray = ["%s/%s drehen um die Mitte" % [
			InputLabels.shortcut_for_action(BuildSelectTool.ACTION_ROTATE_RIGHT),
			InputLabels.shortcut_for_action(BuildSelectTool.ACTION_ROTATE_LEFT)]]
	if scalable:
		keys.append("%s/%s Größe" % [InputLabels.shortcut_for_action(BuildMode.SCALE_UP_ACTION),
				InputLabels.shortcut_for_action(BuildMode.SCALE_DOWN_ACTION)])
	if copyable:
		keys.append("%s kopiert" % InputLabels.shortcut_for_action(BuildMode.DUPLICATE_ACTION))
	if deletable:
		keys.append("%s löscht" % InputLabels.shortcut_for_action(BuildMode.DELETE_ACTION))
	return " · ".join(keys)


## Auswählbare Knoten aus nodes, deren Weltposition auf dem Bildschirm im
## Rechteck rect liegt (vor der Kamera, sichtbar).
static func nodes_in_rect(nodes: Array[Node3D], camera: Camera3D, rect: Rect2) -> Array[Node3D]:
	var result: Array[Node3D] = []
	if camera == null:
		return result
	for node in nodes:
		if not is_instance_valid(node) or not BuildSelection.is_pickable(node):
			continue
		var position := node.global_position
		if camera.is_position_behind(position):
			continue
		if rect.has_point(camera.unproject_position(position)):
			result.append(node)
	return result


static func _xz(node: Node3D) -> Vector2:
	return Vector2(node.global_position.x, node.global_position.z)
