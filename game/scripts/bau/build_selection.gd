class_name BuildSelection
extends RefCounted
## Regeln für Auswahl und Bewegung im Bau-Modus (Ticket #131, W1b), als
## statische Hilfen ohne eigenen Zustand (BuildMode hält die Auswahl).
##
## Auswählbar sind nur Knoten der Gebiets-Szene selbst (node.owner ist die
## Gebietswurzel WorldZone), die direkt unter einem der Sammelknoten
## COLLECTIONS hängen. Damit fallen Teile von Unterszenen (z. B. die Krone des
## großen Baums) und zur Laufzeit erzeugte Knoten (Lehrer-Pfähle der
## ClassTrainers-Reihe, Spawn-Anzeigen, Gegner, NPCs, Spielfiguren) heraus;
## Dummies (Training), Hills, Bounds, Wege und Gelände sind keine
## Sammelknoten dieser Liste; Enemies (Spawnbereiche) ist es seit #107.
##
## Angeklickt wird per Strahl gegen die Hüllbox der sichtbaren Meshes eines
## Knotens (ohne Spawn-Fläche „Area“, Glitzern und Beschriftung), keine
## Physik. Knoten ohne sichtbares Mesh (Teleport-, Start-, Wiedereinstiegs-
## und NPC-Punkte) bekommen im Bau-Modus eine Markierung (BuildOverlay); ihr
## Klickbereich ist ein Würfel um diese Markierung.
##
## Werte: Position X/Z und Drehung um die Hochachse in den lokalen
## Koordinaten des Elternknotens, seit #136 der gleichmäßige Größenfaktor
## (siehe BuildChanges; skalierbar nur nach can_scale). Die Höhe bleibt, wie
## sie ist; Knoten mit Geländeanpassung (GroundSnap, PlaceholderPost mit
## snap_to_ground, GatherNode) setzen sie nach einer Bewegung neu.

## Sammelknoten, deren direkte Kinder auswählbar sind.
## Props (#106): neue Objekte aus dem Asset-Katalog. Enemies (#107):
## Spawnbereiche (EnemySpawnArea), bisher nur im Trainingsgelände.
const COLLECTIONS: Array[StringName] = [&"Buildings", &"Placeholders", &"Gather", &"Points", &"Npcs", &"Props",
		&"Enemies"]
## Sammelknoten, deren Szenen-Instanzen gelöscht und kopiert werden dürfen
## (#106); Punkte und Sammelobjekte gehören W4 bis W6.
const DELETABLE_COLLECTIONS: Array[StringName] = [&"Buildings", &"Props"]
## Sammelknoten der NPC-Punkte (#164): dort dürfen NpcSpawnPoint-Knoten
## gelöscht und kopiert werden (gleiche npc_id, die Tabellen bleiben).
const NPC_COLLECTION := &"Npcs"
## Sammelknoten der Spawnbereiche (#139): dort dürfen EnemySpawnArea-Knoten
## gelöscht und (mit Radius) kopiert werden; die Platzhalter-Pfosten unter
## Placeholders bleiben ausgenommen.
const SPAWN_COLLECTION := &"Enemies"
## Teile eines Knotens, die nicht zur Hüllbox zählen (Spawn-Fläche der
## Platzhalter, Glitzern der Sammelobjekte, Umriss der Spawnbereiche).
const SKIP_NAMES: Array[StringName] = [&"Area", &"LootSparkle", &"DebugArea"]
## Hinweis im Infofeld bei Objekten, denen Navigation, Karte oder NPCs erst
## nach Speichern und Neustart folgen.
const RESTART_HINT := "Navigation, Karte und NPCs erst nach Speichern und Neustart."
const RESTART_COLLECTIONS: Array[StringName] = [&"Buildings", &"Npcs", &"Props"]
## Achslängen, die weniger als das voneinander abweichen, gelten als
## gleichmäßige Skalierung (#136).
const UNIFORM_TOLERANCE := 0.001


## Gebiet, zu dessen Szene node gehört, oder null.
static func zone_of(node: Node) -> WorldZone:
	return node.owner as WorldZone if node != null else null


## node gehört zur Gebiets-Szene und hängt direkt unter einem Sammelknoten.
static func is_selectable(node: Node) -> bool:
	if not node is Node3D:
		return false
	var zone := zone_of(node)
	if zone == null:
		return false
	var parent := node.get_parent()
	return parent != null and parent.get_parent() == zone and COLLECTIONS.has(parent.name)


## Darf gelöscht werden (#106): auswählbare Szenen-Instanz direkt unter
## Buildings oder Props, seit #139 auch ein Spawnbereich unter Enemies, seit
## #164 ein NPC-Punkt unter Npcs.
static func can_delete(node: Node) -> bool:
	if not is_selectable(node):
		return false
	if is_spawn_area(node) or is_npc_point(node):
		return true
	return node.scene_file_path != "" and DELETABLE_COLLECTIONS.has(node.get_parent().name)


## Darf kopiert werden: wie can_delete, Spawnbereiche aber nur mit Radius
## (feste Punkte, z. B. ein Boss, sind nicht kopierbar, #139; eine Route,
## #145, ebenfalls nicht).
static func can_duplicate(node: Node) -> bool:
	return can_delete(node) and (not is_spawn_area(node) or has_radius_handle(node))


## NPC-Punkt (NpcSpawnPoint) direkt unter Npcs (#164).
static func is_npc_point(node: Node) -> bool:
	return node is NpcSpawnPoint and node.get_parent() != null and node.get_parent().name == NPC_COLLECTION


## Beschriftung eines NPC-Punkts (#164): „Name (npc_id)“ aus npcs.csv, bei
## unbekannter ID „? npc_id“. Seit #176 mit mode aus „Daten +
## ungespeicherter Stand“ des Bau-Modus (BuildMode.npc_cells), sonst aus den
## Daten.
static func npc_label(npc_id: StringName, mode: BuildMode = null) -> String:
	if mode != null:
		return mode.npc_label(String(npc_id))
	var row := Data.npc(npc_id)
	return npc_label_from(npc_id, {"name": str(row.get_value("name", ""))} if row != null else {})


## Beschriftung aus den Zellen einer NPC-Zeile ({} = unbekannte ID).
static func npc_label_from(npc_id: StringName, cells: Dictionary) -> String:
	if cells.is_empty():
		return "? %s" % npc_id
	var name := str(cells.get("name", ""))
	return "%s (%s)" % [name, npc_id] if name != "" and name != String(npc_id) else String(npc_id)


## Bau-Modus des Baums, in dem node hängt, oder null.
static func build_mode_of(node: Node) -> BuildMode:
	return BuildMode.find_in(node.get_tree()) if node != null and node.is_inside_tree() else null


## Spawnbereich (EnemySpawnArea) direkt unter Enemies (#139).
static func is_spawn_area(node: Node) -> bool:
	return node is EnemySpawnArea and node.get_parent() != null and node.get_parent().name == SPAWN_COLLECTION


## Auswählbar und sichtbar (im Entwickler-Panel ausgeblendete Platzhalter
## sind nicht anklickbar).
static func is_pickable(node: Node) -> bool:
	return is_selectable(node) and (node as Node3D).is_visible_in_tree()


## Alle auswählbaren Knoten aller Gebiete im Baum.
static func collect(tree: SceneTree) -> Array[Node3D]:
	var result: Array[Node3D] = []
	for zone in tree.get_nodes_in_group(WorldZone.GROUP):
		for collection in COLLECTIONS:
			var parent := zone.get_node_or_null(NodePath(String(collection)))
			if parent == null:
				continue
			for child in parent.get_children():
				if is_selectable(child):
					result.append(child)
	return result


## Gebiets-Szene als Schlüssel, z. B. „res://scenes/world/zones/wolfswiese.tscn“.
static func zone_path_of(node: Node) -> String:
	var zone := zone_of(node)
	return zone.scene_file_path if zone != null else ""


## Knotenpfad relativ zur Gebietswurzel, z. B. „Placeholders/Spawn2“.
static func node_path_of(node: Node) -> String:
	var zone := zone_of(node)
	return String(zone.get_path_to(node)) if zone != null else ""


## Drehung um die Hochachse (Bogenmaß) einer Basis, auch mit Skalierung.
static func yaw_of(basis: Basis) -> float:
	return atan2(basis.z.x, basis.z.z)


## Gleichmäßiger Größenfaktor einer Basis (#136): Mittel der drei
## Achslängen (bei ungleichmäßiger Skalierung also der Mittelwert).
static func scale_of(basis: Basis) -> float:
	var s := basis.get_scale().abs()
	return (s.x + s.y + s.z) / 3.0


## Alle drei Achsen gleich lang (#136)? Sonst zeigt das Zahlenfeld „–“.
static func is_uniform_scale(basis: Basis) -> bool:
	var s := basis.get_scale().abs()
	return maxf(s.x, maxf(s.y, s.z)) - minf(s.x, minf(s.y, s.z)) <= UNIFORM_TOLERANCE


## Basis mit dem gleichmäßigen Größenfaktor target (#136): Drehung und
## Neigung bleiben. Eine ungleichmäßige Skalierung wird dabei vereinheitlicht.
static func with_scale(basis: Basis, target: float) -> Basis:
	var current := scale_of(basis)
	if is_uniform_scale(basis) and current > 0.000001:
		return basis * (target / current)
	return basis.orthonormalized() * target


## Darf skaliert werden (#136)? Nur Szenen-Instanzen unter Buildings und
## Props (wie Löschen und Kopieren, ohne Spawnbereiche); Punkte, NPCs,
## Sammelobjekte, Platzhalter und Spawner bleiben bei Faktor 1.
static func can_scale(node: Node) -> bool:
	return is_selectable(node) and node.scene_file_path != "" \
			and DELETABLE_COLLECTIONS.has(node.get_parent().name)


## Wert {x, z, yaw, scale} des Knotens in den Koordinaten seines
## Elternknotens (scale seit #136).
static func get_value(node: Node3D) -> Dictionary:
	return BuildChanges.make_value(node.position.x, node.position.z, yaw_of(node.transform.basis),
			scale_of(node.transform.basis))


## Wert setzen: X/Z, Drehung um die Hochachse (Neigung bleibt), seit #136 der
## Größenfaktor (nur wenn der Wert einen hat und er sich ändert; eine
## ungleichmäßige Skalierung bleibt sonst unangetastet), danach die Höhe ans
## Gelände anpassen, wo der Knoten das tut.
static func apply_value(node: Node3D, value: Dictionary) -> void:
	var t := node.transform
	var delta := angle_difference(yaw_of(t.basis), float(value["yaw"]))
	t.basis = Basis(Vector3.UP, delta) * t.basis
	if value.has("scale") and absf(scale_of(t.basis) - float(value["scale"])) > BuildChanges.EPSILON:
		t.basis = with_scale(t.basis, float(value["scale"]))
	t.origin.x = float(value["x"])
	t.origin.z = float(value["z"])
	node.transform = t
	snap_height(node)


## Höhe ans Gelände anpassen wie beim Start (GroundSnap, PlaceholderPost mit
## snap_to_ground, GatherNode); andere Knoten behalten ihre Höhe.
static func snap_height(node: Node3D) -> void:
	if node is GroundSnap:
		GroundSnap.snap(node, (node as GroundSnap).height_offset)
	elif node is PlaceholderPost:
		if (node as PlaceholderPost).snap_to_ground:
			GroundSnap.snap(node)
	elif node is GatherNode:
		GroundSnap.snap(node)


## Welt-XZ → Wert-XZ (Koordinaten des Elternknotens).
static func world_to_local_xz(node: Node3D, world_xz: Vector2) -> Vector2:
	var parent := node.get_parent() as Node3D
	if parent == null:
		return world_xz
	var p := parent.global_transform.affine_inverse() * Vector3(world_xz.x, node.global_position.y, world_xz.y)
	return Vector2(p.x, p.z)


## Wert-XZ → Welt-XZ.
static func local_to_world_xz(node: Node3D, local_xz: Vector2) -> Vector2:
	var parent := node.get_parent() as Node3D
	if parent == null:
		return local_xz
	var p := parent.global_transform * Vector3(local_xz.x, node.position.y, local_xz.y)
	return Vector2(p.x, p.z)


## Punkt in Welt-XZ an den Rand von rect klemmen.
static func clamp_to_rect(rect: Rect2, world_xz: Vector2) -> Vector2:
	return Vector2(clampf(world_xz.x, rect.position.x, rect.end.x), clampf(world_xz.y, rect.position.y, rect.end.y))


## Raster (#155): Welt-XZ auf den nächsten Rasterpunkt (Vielfache von step,
## absolut in Welt-X/Z). step <= 0: unverändert.
static func snap_to_grid(world_xz: Vector2, step: float) -> Vector2:
	if step <= 0.0:
		return world_xz
	return Vector2(snappedf(world_xz.x, step), snappedf(world_xz.y, step))


## Raster (#155): nächster Rasterpunkt einer Koordinate strikt in Richtung
## direction (> 0 aufwärts, < 0 abwärts), z. B. von 0,3 aufwärts 1,0, von
## 1,0 aufwärts 2,0. direction == 0 oder step <= 0: unverändert.
static func grid_next(value: float, direction: float, step: float) -> float:
	if step <= 0.0 or direction == 0.0:
		return value
	const EPS := 0.0001
	if direction > 0.0:
		return (floorf(value / step + EPS) + 1.0) * step
	return (ceilf(value / step - EPS) - 1.0) * step


## Wert für node mit neuer Welt-XZ-Position (an der Gebietsgrenze
## geklemmt), Drehung unverändert.
static func value_at_world(node: Node3D, world_xz: Vector2) -> Dictionary:
	var zone := zone_of(node)
	if zone != null:
		world_xz = clamp_to_rect(zone.get_rect(), world_xz)
	var local := world_to_local_xz(node, world_xz)
	return BuildChanges.make_value(local.x, local.y, yaw_of(node.transform.basis), scale_of(node.transform.basis))


## Hüllbox der sichtbaren Meshes in den Koordinaten von node; Größe null,
## wenn es keine gibt (unsichtbarer Punkt).
static func local_visual_aabb(node: Node3D) -> AABB:
	var inverse := node.global_transform.affine_inverse()
	var result := AABB()
	var found := false
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var current: Node = stack.pop_back()
		if current != node:
			if SKIP_NAMES.has(current.name):
				continue
			if current is Node3D and not (current as Node3D).visible:
				continue
		var box := _visual_box(current)
		if box.size != Vector3.ZERO:
			var local := inverse * (current as Node3D).global_transform * box
			result = local if not found else result.merge(local)
			found = true
		# CSG-Kinder stecken schon in der Hüllbox der CSG-Wurzel.
		if not current is CSGShape3D:
			stack.append_array(current.get_children())
	return result


## Knoten hat sichtbare Meshes (sonst bekommt er eine Markierung).
static func has_visual(node: Node3D) -> bool:
	return local_visual_aabb(node).size != Vector3.ZERO


## Wo die Markierung eines unsichtbaren Punkts steht: an seiner Position,
## mindestens auf Geländehöhe (Punkte stehen in der Datei oft auf Höhe 0).
static func marker_position(node: Node3D) -> Vector3:
	var p := node.global_position
	var terrain := WorldTerrain.find_in(node.get_tree()) if node.is_inside_tree() else null
	if terrain != null:
		p.y = maxf(p.y, terrain.get_surface_height(p.x, p.z))
	return p


## Klickbereich in Weltkoordinaten: Hüllbox der Meshes bzw. Würfel um die
## Markierung; bei Spawnbereichen mit Radius (#107) zusätzlich die flache
## Kreisfläche (als Box; pick prüft den Kreis genau).
static func pick_box(node: Node3D, settings: BuildEditSettings) -> AABB:
	var local := local_visual_aabb(node)
	if local.size != Vector3.ZERO:
		return node.global_transform * local
	var box := marker_box(node, settings)
	if has_radius_handle(node):
		var r := (node as EnemySpawnArea).radius
		var c := marker_position(node)
		box = box.merge(AABB(c - Vector3(r, 0.0, r), Vector3(r * 2.0, settings.marker_size, r * 2.0)))
	return box


## Würfel um die Markierung eines unsichtbaren Punkts (Weltkoordinaten).
static func marker_box(node: Node3D, settings: BuildEditSettings) -> AABB:
	var size := maxf(settings.marker_size * 2.0, settings.marker_arrow_length * 2.0)
	var center := marker_position(node) + Vector3.UP * settings.marker_size * 0.5
	return AABB(center - Vector3.ONE * size * 0.5, Vector3.ONE * size)


## Wo der Strahl den Klickbereich von node trifft oder null. Spawnbereiche
## (#107): Markierung oder Kreisfläche (nicht die Ecken der Box).
static func pick_hit(node: Node3D, from: Vector3, dir: Vector3, settings: BuildEditSettings) -> Variant:
	if not has_radius_handle(node) or has_visual(node):
		return pick_box(node, settings).intersects_ray(from, dir)
	var hit: Variant = marker_box(node, settings).intersects_ray(from, dir)
	var c := marker_position(node)
	var disc: Variant = Plane(Vector3.UP, c.y + settings.marker_size * 0.5).intersects_ray(from, dir)
	if disc != null and Vector2(disc.x - c.x, disc.z - c.z).length() <= (node as EnemySpawnArea).radius:
		if hit == null or from.distance_to(disc) < from.distance_to(hit):
			hit = disc
	return hit


# --- Spawnbereiche (#107) ------------------------------------------------------------

## Spawnbereich mit Kreis (Radius > 0, keine festen Punkte): hat einen
## Radius-Griff und ein Radius-Feld im Panel. Mit Route (#145) nicht: Dort
## hat der Radius keine Wirkung.
static func has_radius_handle(node: Node) -> bool:
	if not node is EnemySpawnArea:
		return false
	var area := node as EnemySpawnArea
	return not area.uses_fixed_points() and not area.has_route()


## Kurztext der Form eines Spawnbereichs (#145): „Radius 6 m“, „feste Punkte
## (2)“ oder „Route (2 Wegpunkte, hin und zurück)“.
static func spawn_shape_text(area: EnemySpawnArea) -> String:
	if area.has_route():
		return "Route (%d Wegpunkte, %s)" % [area.get_route_points().size(), route_mode_text(area)]
	if has_radius_handle(area):
		var text := "Radius %s m" % StatFormat.number(area.radius, 1)
		# Ein einzelner Wegpunkt (#146): noch keine Route.
		return text + " · Route unvollständig (1 Wegpunkt)" if route_markers(area).size() == 1 else text
	return "feste Punkte (%d)" % maxi(1, area.get_fixed_points().size())


## Hinweis bei genau einem Wegpunkt (#146): noch keine Route, der Radius
## gilt, Speichern ist gesperrt.
const ROUTE_INCOMPLETE := "Route unvollständig (1 Wegpunkt): mindestens 2, bis dahin gilt der Radius."
## Werkzeug „Route“ auf einem Bereich mit festen Punkten (#146).
const ROUTE_FIXED_POINTS := "Feste Punkte und Route schließen sich aus."


# --- Wegpunkte (#146) ----------------------------------------------------------------

## Darf der Spawnbereich eine Route bekommen? Nicht mit festen Punkten
## (Marker3D-Kinder, z. B. Boss oder Hauptmann) und nicht als einzelner
## Punkt (Radius 0 ohne Route).
static func can_have_route(area: EnemySpawnArea) -> bool:
	if area == null or not area.get_fixed_points().is_empty():
		return false
	return area.radius > 0.0 or area.get_route_node() != null


## Alle Wegpunkte (Marker3D unter „Route“) in Reihenfolge, auch wenn es
## weniger als zwei sind (EnemySpawnArea.get_route_points zählt erst ab zwei).
static func route_markers(area: EnemySpawnArea) -> Array[Marker3D]:
	var result: Array[Marker3D] = []
	var route := area.get_route_node() if area != null else null
	if route == null:
		return result
	for child in route.get_children():
		if child is Marker3D:
			result.append(child)
	return result


## Stand der Route für Verlauf, BuildChanges und Patcher: {"transform":
## Lage von „Route“ (ohne Route die Einheitsmatrix), "points": [{"name",
## "transform"}, …]}.
static func route_state(area: EnemySpawnArea) -> Dictionary:
	var route := area.get_route_node()
	var points: Array = []
	for marker in route_markers(area):
		points.append({"name": String(marker.name), "transform": marker.transform})
	return {"transform": route.transform if route != null else Transform3D.IDENTITY, "points": points}


## Darf ein Wegpunkt an Stelle index (index = Anzahl: hinten anhängen) auf
## xz liegen? Mindestabstand zu den Nachbarn in der Reihenfolge der Route.
static func route_point_allowed(points: Array[Vector2], index: int, xz: Vector2, min_distance: float) -> bool:
	for neighbour in [index - 1, index + 1]:
		if neighbour < 0 or neighbour >= points.size() or neighbour == index:
			continue
		if points[neighbour].distance_to(xz) < min_distance - 0.0001:
			return false
	return true


## Wo der Strahl den Ring eines Wegpunkts trifft (Scheibe mit
## spawn_point_ring_radius auf Höhe der Markierung) oder null.
static func route_point_hit(point: Node3D, from: Vector3, dir: Vector3, settings: BuildEditSettings) -> Variant:
	var c := marker_position(point)
	var hit: Variant = Plane(Vector3.UP, c.y + 0.1).intersects_ray(from, dir)
	if hit == null or Vector2(hit.x - c.x, hit.z - c.z).length() > settings.spawn_point_ring_radius:
		return null
	return hit


## Verbindungslinie der Route unter dem Strahl (#151): {"index": Stelle für
## einen eingefügten Wegpunkt, "closing": Schlusslinie (letzter → erster,
## nur bei Rundlauf), "distance": Abstand zur Kamera} oder {}. Getroffen ist
## eine Strecke, wenn der Strahl ihr näher als route_segment_pick_width / 2
## kommt (Strecken auf Höhe der Ringe, wie die Anzeige). Bei mehreren die
## nächste zur Kamera, bei Gleichstand die frühere.
static func route_segment_hit(area: EnemySpawnArea, from: Vector3, dir: Vector3,
		settings: BuildEditSettings) -> Dictionary:
	if area == null:
		return {}
	var points := area.get_route_points()
	if points.size() < 2:
		return {}
	var segments := points.size() if area.route_modus == EnemySpawnArea.RouteMode.RUNDLAUF else points.size() - 1
	var far := from + dir.normalized() * 10000.0
	var best := {}
	for i in segments:
		var a := marker_position(points[i]) + Vector3.UP * 0.1
		var b := marker_position(points[(i + 1) % points.size()]) + Vector3.UP * 0.1
		var closest := Geometry3D.get_closest_points_between_segments(from, far, a, b)
		if closest[0].distance_to(closest[1]) > settings.route_segment_pick_width * 0.5:
			continue
		var distance := from.distance_to(closest[0])
		if best.is_empty() or distance < float(best["distance"]) - 0.001:
			best = {"index": i + 1, "closing": i + 1 == points.size(), "distance": distance}
	return best


## „hin und zurück“ bzw. „Rundlauf“ (#145).
static func route_mode_text(area: EnemySpawnArea) -> String:
	return "Rundlauf" if area.route_modus == EnemySpawnArea.RouteMode.RUNDLAUF else "hin und zurück"


## Griff am Kreisrand (Welt, Richtung +X), auf Höhe der Markierung.
static func radius_handle_position(area: EnemySpawnArea) -> Vector3:
	return marker_position(area) + Vector3(area.radius, 0.0, 0.0)


## Klickbereich des Griffs (Weltkoordinaten), etwas größer als der Würfel.
static func radius_handle_box(area: EnemySpawnArea, settings: BuildEditSettings) -> AABB:
	var size := settings.radius_handle_size * 1.5
	var center := radius_handle_position(area) + Vector3.UP * settings.radius_handle_size * 0.5
	return AABB(center - Vector3.ONE * size * 0.5, Vector3.ONE * size)


## Radius für einen Welt-Punkt (Abstand zum Mittelpunkt), auf radius_step
## gerastet und auf radius_min … radius_max begrenzt.
static func radius_at(area: EnemySpawnArea, world_xz: Vector2, settings: BuildEditSettings) -> float:
	var c := area.global_position
	var r := snappedf(Vector2(c.x, c.z).distance_to(world_xz), settings.radius_step)
	return clampf(r, settings.radius_min, settings.radius_max)


## Nächster anklickbarer Knoten auf dem Strahl (from, dir) oder null.
static func pick(nodes: Array, from: Vector3, dir: Vector3, settings: BuildEditSettings) -> Node3D:
	var best: Node3D = null
	var best_distance := INF
	for node: Node3D in nodes:
		if not is_instance_valid(node) or not is_pickable(node):
			continue
		var box := pick_box(node, settings)
		var hit: Variant = pick_hit(node, from, dir, settings)
		if hit == null:
			continue
		var distance := from.distance_to(hit)
		# Gleich weit (z. B. Kamera in einer Hüllbox): das kleinere Objekt.
		if distance < best_distance - 0.001 or (absf(distance - best_distance) <= 0.001 \
				and best != null and box.get_volume() < pick_box(best, settings).get_volume()):
			best = node
			best_distance = distance
	return best


## Hinweis „erst nach Neustart“ für Gebäude, NPC-Punkte und Spawns.
static func needs_restart_hint(node: Node) -> bool:
	var parent := node.get_parent()
	if parent != null and RESTART_COLLECTIONS.has(parent.name):
		return true
	if node is PlaceholderPost and (node as PlaceholderPost).spawn_group_id != &"":
		return true
	return node is EnemySpawnArea


## Zeilen fürs Infofeld, z. B.
## „Auswahl: Spawn2 · Wolfswiese · Placeholders/Spawn2“ und
## „X −70,0 · Z −55,0 · Drehung 0°“ (lokale Gebietskoordinaten), seit #136
## bei skalierbaren Objekten mit „· Größe 1,00“ (ungleichmäßig: „–“).
static func describe(node: Node3D) -> PackedStringArray:
	var zone := zone_of(node)
	var texts := value_texts(node)
	var line := "X %s · Z %s · Drehung %s°" % [texts["x"], texts["z"], texts["yaw"]]
	if can_scale(node):
		line += " · Größe %s" % texts["scale"]
	var lines: PackedStringArray = [
		"Auswahl: %s · %s · %s" % [node.name, zone.get_display_name() if zone != null else "–", node_path_of(node)],
		line,
	]
	if node is EnemySpawnArea:
		var area := node as EnemySpawnArea
		lines.append("Spawner: %s · %s" % [area.spawn_group, spawn_shape_text(area)])
	if node is NpcSpawnPoint:
		lines.append("NPC: %s" % npc_label((node as NpcSpawnPoint).npc_id, build_mode_of(node)))
	if needs_restart_hint(node):
		lines.append(RESTART_HINT)
	return lines


## Werte als Text fürs Infofeld und das Zahlenfeld (#136): {"x", "z" (zwei
## Nachkommastellen), "yaw" (ganze Grad), "scale" (zwei Nachkommastellen,
## ungleichmäßig „–“)}, z. B. {"x": "−70,00", "yaw": "15", "scale": "1,00"}.
static func value_texts(node: Node3D) -> Dictionary:
	var value := get_value(node)
	return {
		"x": format_fixed(float(value["x"]), 2),
		"z": format_fixed(float(value["z"]), 2),
		"yaw": format_fixed(rad_to_deg(float(value["yaw"])), 0),
		"scale": format_fixed(float(value["scale"]), 2) if is_uniform_scale(node.transform.basis) else "–",
	}


## Zahl mit genau decimals Nachkommastellen, Komma und „−“, z. B.
## „−70,00“, „1,10“, „15“ (#136).
static func format_fixed(amount: float, decimals: int) -> String:
	var text := ("%." + str(maxi(decimals, 0)) + "f") % amount
	if text.trim_prefix("-").replace("0", "").replace(".", "") == "":
		text = text.trim_prefix("-")
	return text.replace(".", ",").replace("-", StatFormat.MINUS)


## Zahl aus einem Eingabefeld (#136): Komma oder Punkt, Minus als „-“ oder
## „−“, Leerzeichen und ein angehängtes „°“ erlaubt. null, wenn es keine
## Zahl ist.
static func parse_number(text: String) -> Variant:
	var clean := text.strip_edges().replace(StatFormat.MINUS, "-").replace(",", ".").trim_suffix("°").strip_edges()
	if clean == "" or not clean.is_valid_float():
		return null
	return clean.to_float()


static func _visual_box(node: Node) -> AABB:
	if node is CSGShape3D:
		return (node as CSGShape3D).get_aabb() if (node as CSGShape3D).is_root_shape() else AABB()
	if node is MeshInstance3D or node is MultiMeshInstance3D:
		return (node as VisualInstance3D).get_aabb()
	return AABB()
