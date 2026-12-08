class_name EnemySpawnArea
extends Marker3D
## Spawnbereich für Gegner (Ticket #36). Liegt in der Unterszene eines
## Gebiets und verweist auf eine Spawngruppe (spawngruppen.csv: Gegnertypen
## mit Gewichtung, Anzahl, Stufen, Respawnzeit, seltene Gegner). Der Bereich
## selbst bestimmt nur den Ort:
##
## - Radius (radius > 0): Gegner erscheinen an zufälligen Stellen im Kreis,
##   auf begehbarem Boden (NavMesh, sonst Geländehöhe). Anzahl aus der Gruppe.
## - Feste Punkte (Marker3D-Kinder): Je Punkt steht ein Gegner (z. B. Wachen,
##   Boss); die Anzahl der Gruppe gilt dann nicht. Er blickt in Richtung -Z
##   des Punkts.
## - Weder Radius noch Punkte: ein Gegner genau an diesem Knoten.
## - Route (#145): Ein Node3D namens „Route“ mit mindestens zwei
##   Marker3D-Kindern (Wegpunkte in Reihenfolge) macht die Gegner zur
##   Patrouille. radius hat dann keine Wirkung; die Anzahl kommt aus der
##   Spawngruppe, Platz i erscheint an Wegpunkt i mod Anzahl der Wegpunkte
##   (auch beim Respawn) und blickt zum nächsten. route_modus: hin und zurück
##   oder Rundlauf. Die Wegpunkte sind Enkel des Bereichs und zählen nicht als
##   feste Punkte.
## - Kolonne (#148): Hat die Spawngruppe außerdem gemeinsamer_angriff = ja
##   (is_column), laufen die Gegner als Kolonne (EnemyPatrol). Dann
##   erscheinen alle Plätze am ersten Wegpunkt (auch beim Respawn), seitlich
##   zufällig bis COLUMN_SPAWN_SPREAD Meter quer zur Laufrichtung versetzt.
##
## Die Gegner erzeugt und verwaltet der Host (EnemySpawnManager). Für das
## Entwickler-Panel kann der Bereich seinen Umriss am Boden zeigen
## (set_debug_visible): Kreis bzw. Punkte und eine Beschriftung, die der
## Manager mit den Respawnzeiten füllt.

const GROUP := &"enemy_spawn_areas"
## Name des Knotens mit den Wegpunkten (#145).
const ROUTE_NODE := "Route"
## Graubox der Anzeige: Farbe der Platzhalter „Spawn“ bzw. „Boss“ (Daten).
const SPAWN_KIND: PlaceholderKind = preload("res://data/world/placeholders/spawn.tres")
const BOSS_KIND: PlaceholderKind = preload("res://data/world/placeholders/boss.tres")
const DEBUG_ALPHA := 0.3
const DEBUG_POINT_RADIUS := 0.8
const DEBUG_LABEL_HEIGHT := 3.5
const DEBUG_LABEL_PIXEL := 0.016
## Kolonne (#148): größter seitlicher Versatz beim Erscheinen in Metern.
const COLUMN_SPAWN_SPREAD := 1.0
## Dicke der Linie zwischen den Wegpunkten im Umriss (#145).
const DEBUG_ROUTE_WIDTH := 0.3

## Laufweise einer Route (#145): bis zum letzten Wegpunkt und denselben Weg
## zurück, oder vom letzten direkt wieder zum ersten.
enum RouteMode { HIN_UND_ZURUECK, RUNDLAUF }

## ID in spawngruppen.csv.
@export var spawn_group: StringName
## Radius in Metern; 0 = feste Punkte (Marker3D-Kinder) bzw. dieser Punkt.
## Ohne Wirkung bei einer Route (#145).
@export_range(0.0, 100.0, 0.5) var radius := 6.0
## Laufweise der Route (#145); ohne Route ohne Wirkung.
@export var route_modus: RouteMode = RouteMode.HIN_UND_ZURUECK

var _debug: Node3D = null
var _debug_label: Label3D = null


func _enter_tree() -> void:
	add_to_group(GROUP)


## Zeile der Spawngruppe oder null.
func get_group_row() -> TableRow:
	return Data.spawngruppe(spawn_group)


## Feste Punkte (Marker3D-Kinder) in Reihenfolge; leer = Radius.
func get_fixed_points() -> Array[Marker3D]:
	var result: Array[Marker3D] = []
	for child in get_children():
		if child is Marker3D:
			result.append(child)
	return result


## true, wenn der Bereich feste Punkte nutzt (Kinder oder kein Radius).
## Bei einer Route false (has_route).
func uses_fixed_points() -> bool:
	if has_route():
		return false
	return not get_fixed_points().is_empty() or radius <= 0.0


## Knoten „Route“ (Node3D, #145) oder null.
func get_route_node() -> Node3D:
	return get_node_or_null(NodePath(ROUTE_NODE)) as Node3D


## Wegpunkte der Route (Marker3D-Kinder von „Route“) in Reihenfolge; leer,
## wenn es keine Route oder weniger als zwei Wegpunkte gibt (#145).
func get_route_points() -> Array[Marker3D]:
	var result: Array[Marker3D] = []
	var route := get_route_node()
	if route == null:
		return result
	for child in route.get_children():
		if child is Marker3D:
			result.append(child)
	if result.size() < 2:
		result.clear()
	return result


## Hat der Bereich eine Route (mindestens zwei Wegpunkte, #145)?
func has_route() -> bool:
	return not get_route_points().is_empty()


## Wegpunkte der Route in Weltkoordinaten (#145).
func get_route_positions() -> PackedVector3Array:
	var result := PackedVector3Array()
	for point in get_route_points():
		result.append(point.global_position)
	return result


## Spaltenwerte der Spawngruppe (#142): values, wenn angegeben (Spawner-
## Vorschau mit dem ungespeicherten Stand), sonst die geladene Zeile; {} wenn
## sie fehlt.
func group_values(values: Variant = null) -> Dictionary:
	if values is Dictionary:
		return values
	var row := get_group_row()
	return row.values if row != null else {}


## Läuft die Patrouille als Kolonne (#148)? Route und Spawngruppe mit
## gemeinsamer_angriff = ja. values: siehe group_values (#142).
func is_column(values: Variant = null) -> bool:
	if not has_route():
		return false
	return bool(group_values(values).get("gemeinsamer_angriff", false))


## Wegpunkt, an dem Platz index beginnt (#145): index mod Anzahl; bei einer
## Kolonne (#148) immer der erste. values: siehe group_values (#142).
func route_start_index(index: int, values: Variant = null) -> int:
	var count := get_route_points().size()
	if count == 0 or is_column(values):
		return 0
	return posmod(index, count)


## Anzahl gleichzeitiger Gegner (ohne zusätzlichen seltenen Gegner): je
## festem Punkt einer, sonst „anzahl“ der Gruppe (0, wenn sie fehlt).
## values: siehe group_values (#142).
func get_slot_count(values: Variant = null) -> int:
	var group := group_values(values)
	if has_route():
		return maxi(1, int(group.get("anzahl", 1))) if not group.is_empty() else 0
	var points := get_fixed_points()
	if not points.is_empty():
		return points.size()
	if radius <= 0.0:
		return 1
	return maxi(1, int(group.get("anzahl", 1))) if not group.is_empty() else 0


## Stelle für Platz index (feste Punkte) bzw. ein zufälliger Punkt im Kreis
## (waagerecht, Höhe dieses Knotens; der Manager setzt ihn auf den Boden).
## Mit Route (#145): Wegpunkt index mod Anzahl, Blick zum nächsten Wegpunkt.
## Kolonne (#148): erster Wegpunkt, seitlich bis COLUMN_SPAWN_SPREAD versetzt.
## values: Gruppenwerte für die Kolonne, siehe group_values (#142).
func get_spawn_point(index: int, rng: RandomNumberGenerator, values: Variant = null) -> Transform3D:
	var route := get_route_positions()
	if route.size() >= 2:
		var start := route_start_index(index, values)
		var next := start + 1
		if next >= route.size():
			next = 0 if route_modus == RouteMode.RUNDLAUF else start - 1
		var from := route[start]
		var dir := route[next] - from
		var flat := Vector2(dir.x, dir.z)
		var yaw := atan2(-dir.x, -dir.z) if flat.length() > 0.001 else 0.0
		if is_column(values) and flat.length() > 0.001:
			var side := Vector2(-flat.y, flat.x).normalized() * rng.randf_range(-COLUMN_SPAWN_SPREAD, COLUMN_SPAWN_SPREAD)
			from += Vector3(side.x, 0.0, side.y)
		return Transform3D(Basis(Vector3.UP, yaw), from)
	var points := get_fixed_points()
	if not points.is_empty():
		var marker := points[index % points.size()]
		return _upright(marker.global_transform)
	if radius <= 0.0:
		return _upright(global_transform)
	# Gleichverteilt in der Kreisfläche, Blickrichtung zufällig.
	var angle := rng.randf() * TAU
	var distance := sqrt(rng.randf()) * radius
	var origin := global_position + Vector3(cos(angle), 0.0, sin(angle)) * distance
	return Transform3D(Basis(Vector3.UP, rng.randf() * TAU), origin)


# --- Entwickler-Panel --------------------------------------------------------

## Umriss am Boden zeigen bzw. verbergen (beim ersten Zeigen erzeugt).
func set_debug_visible(on: bool) -> void:
	if on and _debug == null:
		_debug = _create_debug()
		add_child(_debug)
	if _debug != null:
		_debug.visible = on


func is_debug_visible() -> bool:
	return _debug != null and _debug.visible


## Text der Beschriftung über dem Bereich (Gruppe, Respawnzeiten).
func set_debug_text(text: String) -> void:
	if _debug_label != null:
		_debug_label.text = text


func _create_debug() -> Node3D:
	var root := Node3D.new()
	root.name = "DebugArea"
	var boss := false
	var row := get_group_row()
	if row != null:
		for id: String in (row.get_value("gegner", {}) as Dictionary):
			var enemy := Data.gegner(StringName(id))
			if enemy != null and String(enemy.get_value("rang", "")) == "boss":
				boss = true
	var color := (BOSS_KIND if boss else SPAWN_KIND).color
	color.a = DEBUG_ALPHA
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	var points := get_fixed_points()
	var route := get_route_points()
	if not route.is_empty():
		# Route (#145): Scheiben an den Wegpunkten und Linien dazwischen, kein
		# Kreis (radius hat keine Wirkung).
		var locals: Array[Vector3] = []
		for point in route:
			var local := to_local(point.global_position) if is_inside_tree() else get_route_node().transform * point.position
			locals.append(local)
			_add_disc(root, local, DEBUG_POINT_RADIUS, material)
		for i in locals.size() - 1:
			_add_line(root, locals[i], locals[i + 1], material)
		if route_modus == RouteMode.RUNDLAUF:
			_add_line(root, locals[locals.size() - 1], locals[0], material)
	elif points.is_empty():
		_add_disc(root, Vector3.ZERO, maxf(radius, DEBUG_POINT_RADIUS), material)
	else:
		for point in points:
			_add_disc(root, point.position, DEBUG_POINT_RADIUS, material)
	_debug_label = Label3D.new()
	_debug_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_debug_label.pixel_size = DEBUG_LABEL_PIXEL
	_debug_label.no_depth_test = true
	_debug_label.layers = 1 << (WorldZone.DEV_RENDER_LAYER - 1)
	_debug_label.position = Vector3.UP * DEBUG_LABEL_HEIGHT
	_debug_label.text = String(spawn_group)
	root.add_child(_debug_label)
	return root


func _add_disc(root: Node3D, at: Vector3, disc_radius: float, material: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = disc_radius
	mesh.bottom_radius = disc_radius
	mesh.height = 0.05
	mesh.radial_segments = 48
	mesh.rings = 1
	mesh.material = material
	var disc := MeshInstance3D.new()
	disc.mesh = mesh
	disc.layers = 1 << (WorldZone.DEV_RENDER_LAYER - 1)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.position = at + Vector3.UP * 0.12
	root.add_child(disc)


## Flacher Balken von a nach b (lokal, am Boden) für die Route (#145).
func _add_line(root: Node3D, a: Vector3, b: Vector3, material: Material) -> void:
	var flat := Vector3(b.x - a.x, 0.0, b.z - a.z)
	if flat.length() < 0.01:
		return
	var mesh := BoxMesh.new()
	mesh.size = Vector3(DEBUG_ROUTE_WIDTH, 0.05, flat.length())
	mesh.material = material
	var line := MeshInstance3D.new()
	line.mesh = mesh
	line.layers = 1 << (WorldZone.DEV_RENDER_LAYER - 1)
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	line.transform = Transform3D(Basis(Vector3.UP, atan2(flat.x, flat.z)), (a + b) * 0.5 + Vector3.UP * 0.12)
	root.add_child(line)


static func _upright(t: Transform3D) -> Transform3D:
	var forward := -t.basis.z
	return Transform3D(Basis(Vector3.UP, atan2(-forward.x, -forward.z)), t.origin)
