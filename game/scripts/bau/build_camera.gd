class_name BuildCamera
extends Camera3D
## Flugkamera des Bau-Modus (Ticket #105). Übernimmt beim Einschalten die
## Pose der Spielerkamera (start_from) und fliegt frei durch die pausierte
## Welt; beim Ausschalten macht BuildMode die vorherige Kamera wieder aktiv.
##
## Bedienung (bestehende Aktionen der Figur, damit eine Umbelegung auch hier
## gilt): W/S vor/zurück in Blickrichtung (move_forward/move_backward), A/D
## seitlich (turn_left/turn_right), Q/E runter/hoch (strafe_left/strafe_right),
## rechte Maustaste halten zum Umsehen (camera_steer), Mausrad ändert die
## Grundgeschwindigkeit (camera_zoom_in/camera_zoom_out). Umschalt hält schnell,
## Strg langsam (feste Zusatztasten wie im Godot-Editor). Werte aus
## BuildCameraSettings (res://data/camera/build_camera.tres).
##
## Eingaben bekommt die Kamera nur über handle_input von BuildMode (nach dem
## aktiven Werkzeug); sie hat kein eigenes _unhandled_input.
##
## Tastenkürzel mit Strg (Strg+Z, Strg+Y, später Strg+S): Strg allein heißt
## „langsamer“, die Buchstabentaste kann aber eine Flugtaste sein (Strg+S =
## langsam zurück). BuildMode meldet ein verbrauchtes Kürzel mit
## block_actions_for; die Flugaktionen dieser Taste bleiben dann gesperrt,
## bis sie losgelassen wird.

const ACTION_FORWARD := &"move_forward"
const ACTION_BACK := &"move_backward"
const ACTION_LEFT := &"turn_left"
const ACTION_RIGHT := &"turn_right"
const ACTION_DOWN := &"strafe_left"
const ACTION_UP := &"strafe_right"
const ACTION_LOOK := &"camera_steer"
const ACTION_FASTER := &"camera_zoom_in"
const ACTION_SLOWER := &"camera_zoom_out"
const FAST_KEY := KEY_SHIFT
const SLOW_KEY := KEY_CTRL
const MOVE_ACTIONS: Array[StringName] = [ACTION_FORWARD, ACTION_BACK, ACTION_LEFT, ACTION_RIGHT,
		ACTION_DOWN, ACTION_UP]

@export var settings: BuildCameraSettings = preload("res://data/camera/build_camera.tres")

## true, solange der Bau-Modus läuft (nur dann bewegt sich die Kamera).
var flying := false
## Aktuelle Grundgeschwindigkeit in Metern pro Sekunde (Mausrad).
var speed := 0.0
## Blickrichtung (Bogenmaß): yaw um die Hochachse, pitch nach oben/unten.
var yaw := 0.0
var pitch := 0.0

var _looking := false
var _cursor_position := Vector2.ZERO
## Flugaktionen, die bis zum Loslassen gesperrt sind (Tastenkürzel).
var _blocked: Array[StringName] = []


func _init() -> void:
	name = "BuildCamera"
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	far = settings.far
	speed = settings.base_speed
	current = false


## Pose übernehmen (z. B. die der Spielerkamera) und losfliegen. Die Drehung
## um die Blickachse fällt weg (Kamera steht immer gerade).
func start_from(pose: Transform3D) -> void:
	var euler := pose.basis.get_euler()
	set_pose(pose.origin, euler.y, euler.x)
	flying = true


## Kamera an position setzen, mit Blick nach yaw/pitch (Bogenmaß).
func set_pose(position_value: Vector3, yaw_value: float, pitch_value: float) -> void:
	yaw = wrapf(yaw_value, -PI, PI)
	pitch = _clamp_pitch(pitch_value)
	transform = Transform3D(_view_basis(), position_value)


## Anhalten: Umsehen beenden, Mauszeiger wieder frei.
func stop() -> void:
	flying = false
	_set_looking(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_set_looking(false)


func _process(delta: float) -> void:
	_release_blocks()
	if not flying:
		return
	# Tippen ins Suchfeld des Katalogs (#106) und seit #176 ins mehrzeilige
	# Feld der Begrüßungen fliegt nicht.
	if is_inside_tree():
		var focus := get_viewport().gui_get_focus_owner()
		if focus is LineEdit or focus is TextEdit:
			return
	fly(delta, read_direction(), Input.is_physical_key_pressed(FAST_KEY),
			Input.is_physical_key_pressed(SLOW_KEY))


## Richtung aus den gehaltenen Tasten (x rechts, y hoch, z zurück);
## gesperrte Aktionen zählen nicht.
func read_direction() -> Vector3:
	return Vector3(_axis(ACTION_LEFT, ACTION_RIGHT), _axis(ACTION_DOWN, ACTION_UP),
			_axis(ACTION_FORWARD, ACTION_BACK))


## Ein Tastenkürzel (z. B. Strg+S) wurde verbraucht: Flugaktionen, die auf
## derselben Taste liegen, bis zum Loslassen sperren.
func block_actions_for(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	for action in MOVE_ACTIONS:
		if InputMap.has_action(action) and event.is_action(action) and not _blocked.has(action):
			_blocked.append(action)


func is_action_blocked(action: StringName) -> bool:
	return _blocked.has(action)


func _axis(negative: StringName, positive: StringName) -> float:
	var low := 0.0 if _blocked.has(negative) else Input.get_action_strength(negative)
	var high := 0.0 if _blocked.has(positive) else Input.get_action_strength(positive)
	return high - low


## Sperren aufheben, sobald die Taste losgelassen ist.
func _release_blocks() -> void:
	for i in range(_blocked.size() - 1, -1, -1):
		if not Input.is_action_pressed(_blocked[i]):
			_blocked.remove_at(i)


## Einen Schritt fliegen: direction wie read_direction, fast/slow wie Umschalt/Strg.
func fly(delta: float, direction: Vector3, fast: bool, slow: bool) -> void:
	transform.origin += velocity_for(direction, fast, slow) * delta


## Geschwindigkeit in Weltkoordinaten: vor/zurück und seitlich in
## Blickrichtung (auch nach oben/unten geneigt), Q/E immer senkrecht.
## Schräg ist nicht schneller als gerade.
func velocity_for(direction: Vector3, fast: bool, slow: bool) -> Vector3:
	var move := _view_basis() * Vector3(direction.x, 0.0, direction.z) + Vector3.UP * direction.y
	if move.length() > 1.0:
		move = move.normalized()
	var factor := 1.0
	if fast:
		factor *= settings.fast_factor
	if slow:
		factor *= settings.slow_factor
	return move * speed * factor


## Grundgeschwindigkeit um steps Mausrad-Rasten ändern (positiv = schneller).
func change_speed(steps: int) -> void:
	speed = clampf(speed * pow(settings.speed_step_factor, steps), settings.min_speed, settings.max_speed)


## Umsehen um relative Pixel (wie Mausbewegung).
func look(relative: Vector2) -> void:
	var step := deg_to_rad(settings.mouse_sensitivity_deg)
	yaw = wrapf(yaw - relative.x * step, -PI, PI)
	pitch = _clamp_pitch(pitch - relative.y * step)
	transform.basis = _view_basis()


## Eingabe von BuildMode; true = verbraucht.
func handle_input(event: InputEvent) -> bool:
	if not flying:
		return false
	if event is InputEventMouseButton:
		if event.is_action(ACTION_LOOK):
			_set_looking(event.pressed)
			return true
		if event.pressed and event.is_action(ACTION_FASTER):
			change_speed(1)
			return true
		if event.pressed and event.is_action(ACTION_SLOWER):
			change_speed(-1)
			return true
	elif event is InputEventMouseMotion and _looking:
		look((event as InputEventMouseMotion).relative)
		return true
	return false


func is_looking() -> bool:
	return _looking


func _view_basis() -> Basis:
	return Basis.from_euler(Vector3(pitch, yaw, 0.0))


func _clamp_pitch(value: float) -> float:
	return clampf(value, deg_to_rad(settings.min_pitch_deg), deg_to_rad(settings.max_pitch_deg))


## Rechte Maustaste: Zeiger fangen und beim Loslassen an derselben Stelle
## wieder zeigen (wie bei der Spielerkamera).
func _set_looking(on: bool) -> void:
	if on == _looking:
		return
	_looking = on
	if not is_inside_tree():
		return
	if on:
		_cursor_position = get_viewport().get_mouse_position()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_viewport().warp_mouse(_cursor_position)
