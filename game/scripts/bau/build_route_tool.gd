class_name BuildRouteTool
extends BuildTool
## Werkzeug „Route“ des Bau-Modus (Ticket #146, 146a): Wegpunkte einer
## Patrouille (#145) auf dem ausgewählten Spawnbereich setzen.
##
## - Ohne ausgewählten Spawnbereich wählt ein Klick einen aus (Infofeld:
##   „Erst einen Spawner auswählen“).
## - Linksklick auf das Gelände hängt einen Wegpunkt hinten an
##   (BuildMode.add_route_point: Name Wegpunkt1, Wegpunkt2 …, an der
##   Gebietsgrenze geklemmt, höchstens route_max_points, mindestens
##   route_min_distance Meter zum Nachbarn). Der neue Wegpunkt ist aktiv.
## - Klick auf einen Wegpunkt macht ihn aktiv (hell); Ziehen verschiebt ihn
##   (nur Vorschau, Loslassen legt einen Schritt im Verlauf an).
## - Entf löscht den aktiven Wegpunkt; der letzte nimmt den Knoten „Route“
##   mit (der Bereich ist wieder ein Kreis).
## - Esc bricht zuerst ein Ziehen ab, dann hebt es den aktiven Wegpunkt auf,
##   dann die Auswahl, dann endet der Bau-Modus.
## - Klick auf die Markierung eines anderen Spawnbereichs wählt ihn aus.
## - Seit #151 fügt ein Klick auf die Verbindungslinie zwischen zwei
##   Wegpunkten dort einen ein (Trefferbreite route_segment_pick_width; die
##   Schlusslinie vom letzten zum ersten zählt nur bei Rundlauf). Name: die
##   nächste freie Zahl (WegpunktN), maßgeblich ist die Reihenfolge.
## - „Früher“/„Später“ im Spawner-Panel verschieben den aktiven Wegpunkt um
##   eine Stelle (move_active), „Route entfernen“ entfernt die ganze Route
##   (remove_route); je ein Schritt im Verlauf.
## Spawnbereiche mit festen Punkten (Boss, Hauptmann) bekommen keine Route.
## Die Route wirkt erst nach Speichern und Neustart.

## Aktiver Wegpunkt gewechselt (-1 = keiner, #151: Panel-Tasten).
signal active_point_changed(index: int)

const NO_SELECTION := "Erst einen Spawner auswählen · Klick wählt einen aus"
## Infofeld (#151), ab zwei Wegpunkten.
const INSERT_HINT := "Klick auf Linie fügt ein"

## Aktiver Wegpunkt (Index in der Route) oder -1.
var _active := -1
## Spawnbereich, zu dem der aktive Wegpunkt gehört.
var _active_area: EnemySpawnArea = null
var _pressed := false
var _dragging := false
var _press_position := Vector2.ZERO
var _drag_before := {}
var _drag_area: EnemySpawnArea = null


func _init() -> void:
	tool_id = &"route"
	title = "Route"


func activate() -> void:
	_set_active(-1)
	if build_mode != null and not build_mode.selection_changed.is_connected(_on_selection_changed):
		build_mode.selection_changed.connect(_on_selection_changed)


func deactivate() -> void:
	cancel_drag()
	_set_active(-1)


## Ausgewählter Spawnbereich oder null.
func get_area() -> EnemySpawnArea:
	if build_mode == null:
		return null
	var selected := build_mode.get_selected()
	return selected as EnemySpawnArea if selected != null and BuildSelection.is_spawn_area(selected) else null


func get_active_point() -> int:
	return _active


func is_dragging() -> bool:
	return _dragging


## Bedienzeile, z. B. „Klick setzt Wegpunkt 3 · Ziehen verschiebt · Entf
## löscht · Esc hebt auf“.
func get_info_text() -> String:
	var area := get_area()
	if area == null:
		return NO_SELECTION
	if not BuildSelection.can_have_route(area):
		return BuildSelection.ROUTE_FIXED_POINTS
	var count := BuildSelection.route_markers(area).size()
	var delete_key := InputLabels.shortcut_for_action(BuildMode.DELETE_ACTION)
	var text := "Klick setzt Wegpunkt %d · %sZiehen verschiebt · %s löscht · Esc hebt auf" % [count + 1,
			INSERT_HINT + " · " if count >= 2 else "", delete_key]
	if count >= build_mode.settings.route_max_points:
		text = "%s · Ziehen verschiebt · %s löscht · Esc hebt auf" % [
				BuildMode.ROUTE_MAX_POINTS % build_mode.settings.route_max_points, delete_key]
	if _active >= 0 and _active < count:
		text = "Wegpunkt %d aktiv · %s" % [_active + 1, text]
	return text


func handle_input(event: InputEvent) -> bool:
	if build_mode == null:
		return false
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index != MOUSE_BUTTON_LEFT:
			return false
		if button.pressed:
			press(button.position)
		else:
			release(button.position)
		return true
	if event is InputEventMouseMotion and _pressed:
		drag_to((event as InputEventMouseMotion).position)
		return true
	return false


## Entf: aktiven Wegpunkt löschen. Ohne aktiven Wegpunkt nur ein Hinweis
## (der Spawner selbst wird in diesem Werkzeug nicht per Entf gelöscht).
func handle_delete() -> bool:
	var area := get_area()
	if area == null:
		return false
	if _active < 0:
		build_mode.show_notice("Erst einen Wegpunkt anklicken, dann %s." %
				InputLabels.shortcut_for_action(BuildMode.DELETE_ACTION))
		return true
	delete_active()
	return true


func handle_cancel() -> bool:
	if _dragging or _pressed:
		var was_dragging := _dragging
		cancel_drag()
		if was_dragging:
			return true
	if _active >= 0:
		_set_active(-1)
		return true
	if build_mode != null and build_mode.get_selected() != null:
		build_mode.clear_selection()
		return true
	return false


## Aktiven Wegpunkt löschen (ein Schritt im Verlauf).
func delete_active() -> bool:
	var area := get_area()
	if area == null or _active < 0:
		return false
	var index := _active
	_set_active(-1)
	return build_mode.remove_route_point(area, index)


## Linke Maustaste gedrückt: Wegpunkt treffen (aktiv, Ziehen vorbereiten),
## anderen Spawnbereich auswählen oder einen Wegpunkt anhängen.
func press(screen_position: Vector2) -> void:
	cancel_drag()
	_press_position = screen_position
	var area := get_area()
	if area == null:
		_set_active(-1)
		var node := build_mode.pick_at(screen_position)
		if node != null and BuildSelection.is_spawn_area(node):
			build_mode.select_node(node)
		else:
			build_mode.show_notice(NO_SELECTION)
		return
	var hit := pick_point(screen_position)
	if hit >= 0:
		_set_active(hit)
		_pressed = true
		_drag_area = area
		_drag_before = BuildSelection.route_state(area)
		return
	var other := _pick_other_area(screen_position, area)
	if other != null:
		_set_active(-1)
		build_mode.select_node(other)
		return
	var ground: Variant = build_mode.ray_on_ground(screen_position)
	# Klick auf die Verbindungslinie fügt ein (#151).
	var segment := pick_segment(screen_position)
	if not segment.is_empty():
		var at: Vector2 = Vector2(ground.x, ground.z) if ground != null else segment["xz"]
		insert_point_at(int(segment["index"]), at, bool(segment["closing"]))
		return
	if ground == null:
		return
	add_point_at(Vector2(ground.x, ground.z))


## Wegpunkt an Welt-X/Z anhängen; der neue ist danach aktiv.
func add_point_at(world_xz: Vector2) -> bool:
	var area := get_area()
	if area == null:
		return false
	if not build_mode.add_route_point(area, world_xz):
		return false
	_set_active(BuildSelection.route_markers(area).size() - 1)
	return true


## Wegpunkt an Stelle index einfügen (#151; closing: auf der Schlusslinie
## eines Rundlaufs); der neue ist danach aktiv.
func insert_point_at(index: int, world_xz: Vector2, closing := false) -> bool:
	var area := get_area()
	if area == null:
		return false
	if not build_mode.add_route_point(area, world_xz, index, closing):
		return false
	_set_active(index)
	return true


## Aktiven Wegpunkt um delta Stellen verschieben (#151, „Früher“ −1,
## „Später“ +1); er bleibt aktiv.
func move_active(delta: int) -> bool:
	var area := get_area()
	if area == null or _active < 0:
		return false
	var target := _active + delta
	if not build_mode.move_route_point_order(area, _active, delta):
		return false
	_set_active(target)
	return true


## Route des ausgewählten Bereichs ganz entfernen (#151).
func remove_route() -> bool:
	var area := get_area()
	if area == null:
		return false
	_set_active(-1)
	return build_mode.remove_route(area)


## „Früher“ bzw. „Später“ möglich? (aktiver Wegpunkt nicht am Rand)
func can_move_active(delta: int) -> bool:
	var area := get_area()
	if area == null or _active < 0 or _active_area != area:
		return false
	var target := _active + delta
	return target >= 0 and target < BuildSelection.route_markers(area).size()


## Wegpunkt index an Welt-X/Z verschieben (Vorschau wie beim Ziehen, dann
## ein Schritt im Verlauf); false bei zu kleinem Abstand.
func move_point_to(index: int, world_xz: Vector2) -> bool:
	var area := get_area()
	if area == null or index < 0 or index >= BuildSelection.route_markers(area).size():
		return false
	var before := BuildSelection.route_state(area)
	if not _preview(area, index, world_xz, before):
		return false
	build_mode.commit_route(area, before, BuildSelection.route_state(area),
			"%s: %s verschieben" % [area.name, before["points"][index]["name"]])
	_set_active(index)
	return true


## Maus bewegt bei gedrückter Taste: ab der Schwelle den aktiven Wegpunkt
## ziehen (nur Vorschau).
func drag_to(screen_position: Vector2) -> void:
	if not _pressed or not is_instance_valid(_drag_area) or _active < 0:
		return
	if not _dragging:
		if screen_position.distance_to(_press_position) < build_mode.settings.drag_threshold_px:
			return
		_dragging = true
	var ground: Variant = build_mode.ray_on_ground(screen_position)
	if ground == null:
		return
	_preview(_drag_area, _active, Vector2(ground.x, ground.z), _drag_before)


## Losgelassen: ein Ziehen wird ein Schritt im Verlauf.
func release(screen_position: Vector2) -> void:
	if _dragging and is_instance_valid(_drag_area):
		drag_to(screen_position)
		var point_name := String(_drag_before["points"][_active]["name"]) if _active >= 0 else ""
		build_mode.commit_route(_drag_area, _drag_before, BuildSelection.route_state(_drag_area),
				"%s: %s verschieben" % [_drag_area.name, point_name])
	_pressed = false
	_dragging = false
	_drag_area = null
	_drag_before = {}


## Ziehen abbrechen: Wegpunkt springt zurück.
func cancel_drag() -> void:
	if _dragging and is_instance_valid(_drag_area) and _active >= 0:
		var points: Array = _drag_before.get("points", [])
		if _active < points.size():
			var origin: Vector3 = (points[_active]["transform"] as Transform3D).origin
			build_mode.preview_route_point(_drag_area, _active, Vector2(origin.x, origin.z))
	_pressed = false
	_dragging = false
	_drag_area = null
	_drag_before = {}


## Index des Wegpunkts des ausgewählten Bereichs unter dem Bildschirmpunkt
## oder -1 (der nächste zur Kamera).
func pick_point(screen_position: Vector2) -> int:
	var area := get_area()
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if area == null or camera == null:
		return -1
	var from := camera.project_ray_origin(screen_position)
	var dir := camera.project_ray_normal(screen_position)
	var best := -1
	var best_distance := INF
	var markers := BuildSelection.route_markers(area)
	for i in markers.size():
		var hit: Variant = BuildSelection.route_point_hit(markers[i], from, dir, build_mode.settings)
		if hit != null and from.distance_to(hit) < best_distance:
			best = i
			best_distance = from.distance_to(hit)
	return best


## Verbindungslinie unter dem Bildschirmpunkt (#151): {"index", "closing",
## "xz": nächster Punkt der Linie in Welt-X/Z} oder {}.
func pick_segment(screen_position: Vector2) -> Dictionary:
	var area := get_area()
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if area == null or camera == null:
		return {}
	var from := camera.project_ray_origin(screen_position)
	var dir := camera.project_ray_normal(screen_position)
	var hit := BuildSelection.route_segment_hit(area, from, dir, build_mode.settings)
	if hit.is_empty():
		return hit
	var p := from + dir.normalized() * float(hit["distance"])
	hit["xz"] = Vector2(p.x, p.z)
	return hit


## Vorschau: Wegpunkt index auf world_xz (geklemmt), wenn der Abstand zu
## den Nachbarn reicht; sonst bleibt er stehen (false).
func _preview(area: EnemySpawnArea, index: int, world_xz: Vector2, state: Dictionary) -> bool:
	var xz := build_mode.route_local_xz(area, world_xz)
	if not BuildSelection.route_point_allowed(BuildMode.route_xz_list(state), index, xz,
			build_mode.settings.route_min_distance):
		return false
	build_mode.preview_route_point(area, index, xz)
	return true


## Anderer Spawnbereich, dessen Markierung (nicht die Kreisfläche) unter dem
## Bildschirmpunkt liegt, oder null.
func _pick_other_area(screen_position: Vector2, current: EnemySpawnArea) -> EnemySpawnArea:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera == null:
		return null
	var from := camera.project_ray_origin(screen_position)
	var dir := camera.project_ray_normal(screen_position)
	for node in build_mode.get_selectable_nodes():
		if node == current or not is_instance_valid(node) or not BuildSelection.is_spawn_area(node) \
				or not BuildSelection.is_pickable(node):
			continue
		if BuildSelection.marker_box(node, build_mode.settings).intersects_ray(from, dir) != null:
			return node as EnemySpawnArea
	return null


func _set_active(index: int) -> void:
	_active = index
	_active_area = get_area() if index >= 0 else null
	if build_mode != null and build_mode.get_overlay() != null:
		build_mode.get_overlay().set_active_route_point(index)
	active_point_changed.emit(index)


func _on_selection_changed(_node: Node3D) -> void:
	# Auswahl gewechselt (auch per Rückgängig): kein aktiver Wegpunkt, außer
	# er gehört noch zur Route.
	var area := get_area()
	if area == null or area != _active_area or _active >= BuildSelection.route_markers(area).size():
		_set_active(-1)
