class_name BuildSelectTool
extends BuildTool
## Werkzeug „Auswahl“ des Bau-Modus (Ticket #131, W1b): vorhandene Objekte
## anklicken, verschieben und drehen. Die Auswahl selbst, der Verlauf und die
## ungespeicherten Änderungen gehören BuildMode; dieses Werkzeug übersetzt
## nur Maus und Tasten.
##
## - Linksklick auf ein Objekt wählt es aus, Klick ins Leere hebt die Auswahl
##   auf.
## - Ziehen mit gedrückter linker Maustaste (ab drag_threshold_px Pixel)
##   verschiebt das Objekt in X/Z; die Höhe folgt dem Gelände, am Rand der
##   Gebietsgrenze bleibt es stehen. Beim Ziehen gibt es nur eine Vorschau,
##   erst das Loslassen legt einen Schritt im Verlauf an.
## - Pfeiltasten (build_nudge_*) verschieben in nudge_step-Schritten, bezogen
##   auf die Blickrichtung der Kamera und auf die nächste Weltachse gerastet
##   („Pfeil hoch“ = weg von der Kamera).
## - R / Umschalt+R (build_rotate_right / build_rotate_left) drehen um
##   rotate_step_deg nach rechts bzw. links.
## - Esc bricht zuerst ein Ziehen ab (Objekt springt zurück), dann hebt es die
##   Auswahl auf (handle_cancel); erst danach beendet BuildMode den Modus.
## - Seit #107: Am ausgewählten Spawnbereich mit Kreis sitzt am Rand ein
##   Griff; Ziehen am Griff ändert den Radius (in radius_step-Schritten, nur
##   Vorschau), Loslassen legt einen Schritt im Verlauf an, Esc bricht ab.
## - Seit #155: Bei eingeschaltetem Raster (G, BuildMode.is_grid_on) rastet
##   die Objektposition beim Ziehen auf grid_step (Griffversatz bleibt, erst
##   danach klemmt die Gebietsgrenze); die Pfeiltasten springen zum nächsten
##   Rasterpunkt (BuildMode.nudge_selected). Der Radius-Griff rastet nicht.

const ACTION_NUDGE_FORWARD := &"build_nudge_forward"
const ACTION_NUDGE_BACK := &"build_nudge_back"
const ACTION_NUDGE_LEFT := &"build_nudge_left"
const ACTION_NUDGE_RIGHT := &"build_nudge_right"
const ACTION_ROTATE_RIGHT := &"build_rotate_right"
const ACTION_ROTATE_LEFT := &"build_rotate_left"

var _pressed := false
var _dragging := false
var _press_position := Vector2.ZERO
var _drag_node: Node3D = null
var _drag_start_value := {}
## Griffpunkt in Welt-XZ und Höhe der Zieh-Ebene.
var _grab_offset := Vector2.ZERO
var _grab_height := 0.0
## Ziehen am Radius-Griff (#107).
var _radius_area: EnemySpawnArea = null
var _radius_start := 0.0


func _init() -> void:
	tool_id = &"auswahl"
	title = "Auswahl"


func deactivate() -> void:
	cancel_drag()
	_pressed = false


func is_dragging() -> bool:
	return _dragging


## Wird gerade am Radius-Griff gezogen (#107)?
func is_dragging_radius() -> bool:
	return _radius_area != null


func get_info_text() -> String:
	var settings := build_mode.settings if build_mode != null else BuildMode.EDIT_SETTINGS
	# Raster an (#155): Pfeiltasten springen zum nächsten Rasterpunkt.
	var nudge_text := StatFormat.number(settings.nudge_step, 1)
	if build_mode != null and build_mode.is_grid_on():
		nudge_text = build_mode.grid_step_text()
	return "Klick wählt · Ziehen verschiebt · Pfeiltasten %s m · %s/%s drehen %s° · %s: Raster" % [
			nudge_text, InputLabels.shortcut_for_action(ACTION_ROTATE_RIGHT),
			InputLabels.shortcut_for_action(ACTION_ROTATE_LEFT), roundi(settings.rotate_step_deg),
			InputLabels.shortcut_for_action(BuildMode.GRID_ACTION)]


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
	if event is InputEventMouseMotion:
		if _pressed:
			drag_to((event as InputEventMouseMotion).position)
			return true
		return false
	if not event is InputEventKey or not event.is_pressed():
		return false
	if event.is_action_pressed(ACTION_ROTATE_LEFT, true, true):
		build_mode.rotate_selected(-1)
		return true
	if event.is_action_pressed(ACTION_ROTATE_RIGHT, true, true):
		build_mode.rotate_selected(1)
		return true
	for action: StringName in [ACTION_NUDGE_FORWARD, ACTION_NUDGE_BACK, ACTION_NUDGE_LEFT, ACTION_NUDGE_RIGHT]:
		if event.is_action_pressed(action, true):
			build_mode.nudge_selected(_nudge_direction(action))
			return true
	return false


## Esc: Ziehen abbrechen, sonst Auswahl aufheben; false = nichts zu tun
## (dann beendet Esc den Bau-Modus).
func handle_cancel() -> bool:
	if _radius_area != null:
		cancel_drag()
		_pressed = false
		return true
	if _dragging or _pressed:
		var was_dragging := _dragging
		cancel_drag()
		_pressed = false
		if was_dragging:
			return true
	if build_mode != null and build_mode.get_selected() != null:
		build_mode.clear_selection()
		return true
	return false


## Linke Maustaste gedrückt: Objekt unter dem Zeiger auswählen (oder Auswahl
## aufheben) und Ziehen vorbereiten.
func press(screen_position: Vector2) -> void:
	cancel_drag()
	# Griff am Kreis des ausgewählten Spawnbereichs (#107) geht vor.
	var selected := build_mode.get_selected()
	if BuildSelection.has_radius_handle(selected) and build_mode.ray_hits_box(screen_position,
			BuildSelection.radius_handle_box(selected, build_mode.settings)):
		_radius_area = selected
		_radius_start = _radius_area.radius
		_pressed = true
		_press_position = screen_position
		return
	var node := build_mode.pick_at(screen_position)
	build_mode.select_node(node)
	_pressed = node != null
	_press_position = screen_position
	if node == null:
		return
	_drag_node = node
	_drag_start_value = BuildSelection.get_value(node)
	var hit := build_mode.ray_hit_box(screen_position, node)
	_grab_height = hit.y
	var plane_hit: Variant = build_mode.ray_on_plane(screen_position, _grab_height)
	var grab := Vector2(hit.x, hit.z) if plane_hit == null else Vector2(plane_hit.x, plane_hit.z)
	_grab_offset = Vector2(node.global_position.x, node.global_position.z) - grab


## Maus bewegt bei gedrückter Taste: ab der Schwelle ziehen (Vorschau ohne
## Verlaufseintrag).
func drag_to(screen_position: Vector2) -> void:
	if _radius_area != null:
		_drag_radius(screen_position)
		return
	if not _pressed or not is_instance_valid(_drag_node):
		return
	if not _dragging:
		if screen_position.distance_to(_press_position) < build_mode.settings.drag_threshold_px:
			return
		_dragging = true
	var hit: Variant = build_mode.ray_on_plane(screen_position, _grab_height)
	if hit == null:
		return
	var world := build_mode.grid_snap(Vector2(hit.x, hit.z) + _grab_offset)
	build_mode.preview_value(_drag_node, BuildSelection.value_at_world(_drag_node, world))


## Taste losgelassen: ein Ziehen wird ein Schritt im Verlauf; ein Klick
## (unter der Schwelle) bleibt nur die Auswahl.
func release(screen_position: Vector2) -> void:
	if _radius_area != null:
		if is_instance_valid(_radius_area):
			if _dragging:
				_drag_radius(screen_position)
			build_mode.commit_property(_radius_area, "radius", _radius_start, _radius_area.radius)
		_radius_area = null
		_pressed = false
		_dragging = false
		return
	if _dragging and is_instance_valid(_drag_node):
		drag_to(screen_position)
		build_mode.commit_value(_drag_node, _drag_start_value, BuildSelection.get_value(_drag_node))
	_pressed = false
	_dragging = false
	_drag_node = null


## Ziehen abbrechen: Objekt springt an den Ausgangspunkt zurück.
func cancel_drag() -> void:
	if _radius_area != null and is_instance_valid(_radius_area):
		build_mode.preview_property(_radius_area, "radius", _radius_start)
	_radius_area = null
	if _dragging and is_instance_valid(_drag_node):
		build_mode.preview_value(_drag_node, _drag_start_value)
	_dragging = false
	_pressed = false
	_drag_node = null


## Radius-Griff gezogen: Abstand des Mauspunkts (auf Griffhöhe) zum
## Mittelpunkt, gerastet (nur Vorschau).
func _drag_radius(screen_position: Vector2) -> void:
	if not is_instance_valid(_radius_area):
		return
	if not _dragging:
		if screen_position.distance_to(_press_position) < build_mode.settings.drag_threshold_px:
			return
		_dragging = true
	var hit: Variant = build_mode.ray_on_plane(screen_position, BuildSelection.radius_handle_position(_radius_area).y)
	if hit == null:
		return
	build_mode.preview_property(_radius_area, "radius",
			BuildSelection.radius_at(_radius_area, Vector2(hit.x, hit.z), build_mode.settings))


## Pfeiltaste → Richtung relativ zur Kamera: x rechts, y vorwärts.
func _nudge_direction(action: StringName) -> Vector2:
	match action:
		ACTION_NUDGE_FORWARD:
			return Vector2(0, 1)
		ACTION_NUDGE_BACK:
			return Vector2(0, -1)
		ACTION_NUDGE_LEFT:
			return Vector2(-1, 0)
		_:
			return Vector2(1, 0)
