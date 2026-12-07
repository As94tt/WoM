class_name BuildMode
extends Node
## Bau-Modus des Weltenbauers (Ticket #105, W1a): F12 (Aktion
## „toggle_build_mode“) schaltet zwischen Spiel und Bau-Modus um. Nur
## verfügbar, wenn das Spiel aus dem Godot-Editor läuft
## (OS.has_feature("editor"): F5 im Editor oder „godot --path game“) und
## keine Sitzung läuft (Network.is_online() == false). Sonst erscheint
## BLOCKED_MESSAGE oben in der Mitte.
##
## Eingeschaltet: Die Welt pausiert (get_tree().paused: Figur, Gegner, NPCs,
## Respawn-Zeiten); BuildMode, Flugkamera (BuildCamera) und Werkzeugleiste
## (BuildToolbar) laufen weiter (PROCESS_MODE_ALWAYS). Die Flugkamera startet
## an der Spielerkamera, HUD-Fenster werden geschlossen und das HUD wird
## ausgeblendet (GameWorld.set_hud_visible: Namensplaketten und Kampftext
## blieben sonst an der alten Bildschirmstelle stehen), die Figur bekommt
## keine Eingaben (pausiert). F12, Esc oder „Zurück ins
## Spiel“ beenden den Bau-Modus: Die vorherige Kamera ist wieder aktiv, die
## Figur steht unverändert da. Entsteht doch eine Sitzung, endet der
## Bau-Modus sofort (Network.players_changed, zusätzlich je Frame geprüft).
##
## Andockpunkte für Folgetickets: Werkzeuge melden sich mit register_tool an
## (BuildTool, je ein Button in der Werkzeugleiste); Befehle wie Rückgängig
## oder Speichern kommen über get_toolbar().add_action_button dazu;
## active_changed meldet Ein/Aus. Rein lokal, kein RPC, keine
## Synchronisierung.
##
## Seit W1b (#131) besitzt BuildMode außerdem
## - die Auswahl (select_node, get_selected, selection_changed) mit Umriss und
##   den Markierungen unsichtbarer Punkte (BuildOverlay),
## - den Verlauf (history: BuildHistory, Strg+Z / Strg+Y und Buttons), der
##   nach dem Ausschalten bis zum Verlassen der Welt erhalten bleibt,
## - die ungespeicherten Änderungen (changes: BuildChanges, Grundlage für
##   W1c/#132).
## Bewegt wird über preview_value (ohne Verlauf, z. B. beim Ziehen) und
## commit_value (ein Schritt im Verlauf). Esc bietet dem aktiven Werkzeug
## zuerst handle_cancel an (Ziehen abbrechen, Auswahl aufheben), erst danach
## beendet es den Bau-Modus; F12 und „Zurück ins Spiel“ beenden sofort.
##
## Seit W1c (#132) speichert BuildMode die Änderungen in die Gebiets-Szenen
## (save, Strg+S = Aktion „build_save“, Button „Speichern (Strg+S)“) über
## saver (BuildSaver: Text-Patch mit Prüfung und Sicherung); das Ergebnis
## steht 10 Sekunden im Infofeld. Speichern geht nur im Editor-Start. Vor dem
## Verlassen der Welt (Spielmenü ruft confirm_leave) und beim Schließen des
## Fensters fragt BuildMode bei ungespeicherten Änderungen nach (Speichern /
## Verwerfen / Abbrechen); solange etwas ungespeichert ist, steht
## get_tree().auto_accept_quit auf false.

## Bau-Modus ein- oder ausgeschaltet.
signal active_changed(active: bool)
## Einschalten verweigert oder Bau-Modus von außen beendet (Text der Meldung).
signal message_shown(message: String)
## Verfügbarkeit hat sich vielleicht geändert (Sitzung begonnen/beendet).
signal availability_changed
signal tool_registered(tool: BuildTool)
signal active_tool_changed(tool: BuildTool)
## Auswahl geändert (null = keine).
signal selection_changed(node: Node3D)
## Speichern beendet (Ergebnis wie save()).
signal saved(report: Dictionary)

const TOGGLE_ACTION := &"toggle_build_mode"
## Esc beendet den Bau-Modus (das Spielmenü öffnet dort nicht).
const CANCEL_ACTION := &"game_menu"
const GROUP := &"build_mode"
const TOOLBAR_SCENE := preload("res://scenes/ui/build/build_toolbar.tscn")
## Ebene der Werkzeugleiste, über dem HUD (HudLayer = 1).
const CANVAS_LAYER := 10
const BLOCKED_MESSAGE := "Bau-Modus nur allein im Editor-Start."
const UNDO_ACTION := &"build_undo"
const REDO_ACTION := &"build_redo"
const SAVE_ACTION := &"build_save"
## So lange steht das Speichern-Ergebnis im Infofeld.
const SAVE_REPORT_SECONDS := 10.0
const NOTHING_TO_SAVE := "Nichts zu speichern."
const SAVE_EDITOR_ONLY := "Nicht gespeichert: Speichern nur im Editor-Start."
const EDITOR_RELOAD_HINT := "Falls die Szene im Godot-Editor offen ist: beim Zurückwechseln „Neu laden“ wählen, sonst überschreibt der Editor die Änderung."
const LEAVE_TITLE := "Ungespeicherte Änderungen"
const MESSAGE_DIALOG_SCENE := preload("res://scenes/ui/message_dialog.tscn")
const EDIT_SETTINGS: BuildEditSettings = preload("res://data/world/build_edit.tres")
const ENDED_BY_SESSION_MESSAGE := "Bau-Modus beendet: Eine Sitzung läuft."
## Startpose der Flugkamera, falls keine Kamera aktiv ist: 30 m hoch, Blick
## schräg nach unten.
const FALLBACK_POSITION := Vector3(0, 30, 30)
const FALLBACK_PITCH := -0.6

## Prüfungen als Callables, damit Tests sie ersetzen können.
var editor_check: Callable = func() -> bool: return OS.has_feature("editor")
var online_check: Callable = func() -> bool: return Network.is_online()

var _world: Node = null
var _active := false
var _paused_before := false
var _previous_camera: Camera3D = null
var _camera: BuildCamera = null
var _layer: CanvasLayer = null
var _toolbar: BuildToolbar = null
var _tools: Array[BuildTool] = []
var _active_tool: BuildTool = null

## Schrittweiten, Farben der Markierungen (Daten).
var settings: BuildEditSettings = EDIT_SETTINGS
## Verlauf (Rückgängig/Wiederholen), bleibt bis zum Verlassen der Welt.
var history := BuildHistory.new()
## Ungespeicherte Änderungen je Gebiet (für W1c/#132).
var changes := BuildChanges.new()
## Schreibt die Änderungen in die Gebiets-Szenen (#132); Tests und die
## Bildschirmfoto-Tour leiten über saver.path_resolver auf Kopien um.
var saver := BuildSaver.new()

var _overlay: BuildOverlay = null
var _selected: Node3D = null
var _selectable: Array[Node3D] = []
var _undo_button: Button = null
var _redo_button: Button = null
var _save_button: Button = null
var _save_report: PackedStringArray = []
var _save_report_until_msec := 0
var _leave_dialog: MessageDialog = null
var _leave_callback := Callable()


## Der Bau-Modus der aktuellen Szene oder null (Release-Build, keine Welt).
static func find_in(tree: SceneTree) -> BuildMode:
	return tree.get_first_node_in_group(GROUP) as BuildMode


## Verfügbar nur im Editor-Start und ohne Sitzung.
static func is_available(editor: bool, online: bool) -> bool:
	return editor and not online


## Grund für „gesperrt“ als Text; "" wenn verfügbar.
static func blocked_reason(editor: bool, online: bool) -> String:
	if online:
		return "Eine Sitzung läuft."
	if not editor:
		return "Nur im Editor-Start (Godot-Editor oder „godot --path game“)."
	return ""


func _init() -> void:
	name = "BuildMode"
	process_mode = Node.PROCESS_MODE_ALWAYS


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	_camera = BuildCamera.new()
	add_child(_camera)
	_layer = CanvasLayer.new()
	_layer.name = "BuildLayer"
	_layer.layer = CANVAS_LAYER
	add_child(_layer)
	_toolbar = TOOLBAR_SCENE.instantiate()
	_layer.add_child(_toolbar)
	_toolbar.visible = false
	_toolbar.close_requested.connect(stop)
	_toolbar.tool_selected.connect(select_tool)
	_overlay = BuildOverlay.new()
	_overlay.settings = settings
	_overlay.visible = false
	add_child(_overlay)
	_undo_button = _toolbar.add_action_button(_command_text("Rückgängig", UNDO_ACTION), undo)
	_redo_button = _toolbar.add_action_button(_command_text("Wiederholen", REDO_ACTION), redo)
	_save_button = _toolbar.add_action_button(_command_text("Speichern", SAVE_ACTION), save)
	history.changed.connect(_update_history_buttons)
	changes.changed.connect(_on_changes_changed)
	_update_history_buttons()
	# Rückfrage vor dem Verlassen: eigene Instanz in der BuildLayer, damit sie
	# auch bei ausgeblendetem HUD und nach F12-Aus erscheint.
	_leave_dialog = MESSAGE_DIALOG_SCENE.instantiate()
	_leave_dialog.name = "LeaveDialog"
	_layer.add_child(_leave_dialog)
	_leave_dialog.confirmed.connect(_on_leave_save)
	_leave_dialog.alternative.connect(_on_leave_discard)
	_leave_dialog.cancelled.connect(func() -> void: _leave_callback = Callable())
	_on_changes_changed()
	Network.players_changed.connect(_on_players_changed)


func _exit_tree() -> void:
	# Fenster schließen wieder ohne Rückfrage (die Welt ist weg).
	get_tree().auto_accept_quit = true
	# Welt wird verlassen (Hauptmenü, Spiel beenden): Pause nicht mitnehmen.
	if _active:
		_active = false
		_camera.stop()
		get_tree().paused = _paused_before
		_set_hud_visible(true)


## Welt für Meldungen, HUD und eigene Figur (GameWorld); in Tests null.
func setup(world: Node) -> void:
	_world = world


func is_active() -> bool:
	return _active


func can_start() -> bool:
	return is_available(editor_check.call(), online_check.call())


## Grund für „gesperrt“ oder "".
func get_blocked_reason() -> String:
	return blocked_reason(editor_check.call(), online_check.call())


## Zeile fürs Entwickler-Panel, z. B. „Verfügbar (F12)“ oder „Gesperrt: …“.
func get_status_text() -> String:
	var reason := get_blocked_reason()
	if reason != "":
		return "Gesperrt: %s" % reason
	if _active:
		return "Läuft (%s oder Esc beendet)." % InputLabels.for_action(TOGGLE_ACTION)
	return "Verfügbar (%s), nur allein im Editor-Start." % InputLabels.for_action(TOGGLE_ACTION)


func get_camera() -> BuildCamera:
	return _camera


func get_toolbar() -> BuildToolbar:
	return _toolbar


func toggle() -> void:
	if _active:
		stop()
	else:
		start()


## Schaltet den Bau-Modus ein; false (mit Meldung), wenn er gesperrt ist.
func start() -> bool:
	if _active:
		return true
	if not can_start():
		_show_message(BLOCKED_MESSAGE)
		return false
	var viewport_camera := get_viewport().get_camera_3d()
	_previous_camera = viewport_camera if viewport_camera != _camera else null
	if _previous_camera != null:
		_camera.start_from(_previous_camera.global_transform)
	else:
		_camera.start_from(Transform3D(Basis.from_euler(Vector3(FALLBACK_PITCH, 0.0, 0.0)), FALLBACK_POSITION))
	_camera.make_current()
	_release_game_input()
	_paused_before = get_tree().paused
	get_tree().paused = true
	_toolbar.visible = true
	_active = true
	_selectable = BuildSelection.collect(get_tree())
	_overlay.show_markers(_selectable)
	_overlay.visible = true
	if _active_tool != null:
		_active_tool.activate()
	_update_info()
	active_changed.emit(true)
	return true


## Schaltet den Bau-Modus aus: vorherige Kamera, Welt läuft weiter. message
## erscheint danach oben in der Mitte (z. B. beim Ende durch eine Sitzung).
func stop(message := "") -> void:
	if not _active:
		return
	if _active_tool != null:
		_active_tool.deactivate()
	select_node(null)
	_active = false
	_overlay.clear_markers()
	_overlay.visible = false
	_selectable.clear()
	_camera.stop()
	_camera.current = false
	if is_instance_valid(_previous_camera) and _previous_camera.is_inside_tree():
		_previous_camera.make_current()
	_previous_camera = null
	get_tree().paused = _paused_before
	_toolbar.visible = false
	_set_hud_visible(true)
	active_changed.emit(false)
	if message == "" and changes.has_dirty():
		message = unsaved_message()
	if message != "":
		_show_message(message)


# --- Werkzeuge -----------------------------------------------------------------

## Werkzeug anmelden: bekommt einen Button in der Werkzeugleiste. Das erste
## angemeldete Werkzeug ist gleich gewählt.
func register_tool(tool: BuildTool) -> void:
	if tool == null or tool.tool_id == &"" or get_tool(tool.tool_id) != null:
		push_warning("BuildMode: Werkzeug ohne oder mit doppelter Kennung „%s“." % (tool.tool_id if tool != null else &""))
		return
	tool.build_mode = self
	if tool.name == "" or tool.name.begins_with("@"):
		tool.name = String(tool.tool_id).to_pascal_case()
	add_child(tool)
	_tools.append(tool)
	_toolbar.add_tool_button(tool.tool_id, tool.title)
	tool_registered.emit(tool)
	if _active_tool == null:
		select_tool(tool.tool_id)


func get_tools() -> Array[BuildTool]:
	return _tools


func get_tool(tool_id: StringName) -> BuildTool:
	for tool in _tools:
		if tool.tool_id == tool_id:
			return tool
	return null


func get_active_tool() -> BuildTool:
	return _active_tool


## Werkzeug wählen (auch aus der Werkzeugleiste).
func select_tool(tool_id: StringName) -> void:
	var tool := get_tool(tool_id)
	if tool == null or tool == _active_tool:
		_toolbar.set_active_tool(_active_tool.tool_id if _active_tool != null else &"")
		return
	if _active_tool != null and _active:
		_active_tool.deactivate()
	_active_tool = tool
	if _active:
		tool.activate()
	_toolbar.set_active_tool(tool_id)
	active_tool_changed.emit(tool)


# --- Eingabe und Ablauf ----------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	# Offene Rückfrage: Tasten gehören dem Dialog.
	if _leave_dialog != null and _leave_dialog.visible:
		return
	if event.is_action_pressed(TOGGLE_ACTION) and not event.is_echo():
		toggle()
		get_viewport().set_input_as_handled()
		return
	if not _active:
		return
	if event.is_action_pressed(CANCEL_ACTION) and not event.is_echo():
		if _active_tool == null or not _active_tool.handle_cancel():
			stop()
		get_viewport().set_input_as_handled()
		return
	# Strg+Umschalt+Z passt auch auf „Strg+Z“ (Zusatztasten); daher genau prüfen.
	if event.is_action_pressed(REDO_ACTION, true, true):
		redo()
		_camera.block_actions_for(event)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(UNDO_ACTION, true, true):
		undo()
		_camera.block_actions_for(event)
		get_viewport().set_input_as_handled()
		return
	# Strg+S: S ist zugleich „zurück fliegen“ und bleibt bis zum Loslassen gesperrt.
	if event.is_action_pressed(SAVE_ACTION, false, true):
		save()
		_camera.block_actions_for(event)
		get_viewport().set_input_as_handled()
		return
	if _active_tool != null and _active_tool.handle_input(event):
		get_viewport().set_input_as_handled()
		return
	if _camera.handle_input(event):
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not _active:
		return
	# Sicherheitsnetz zu players_changed: nie im Bau-Modus mit Sitzung.
	if online_check.call():
		stop(ENDED_BY_SESSION_MESSAGE)
		return
	_update_info()


func _on_players_changed() -> void:
	if _active and online_check.call():
		stop(ENDED_BY_SESSION_MESSAGE)
	availability_changed.emit()


## Infofeld: Kameraposition, Tempo, gewähltes Werkzeug und dessen Zeile.
func info_text() -> String:
	var p := _camera.global_position if _camera.is_inside_tree() else _camera.position
	var lines: PackedStringArray = ["Kamera: %s / %s / %s · Blick %d° · Tempo %s m/s" % [
			StatFormat.number(p.x, 1), StatFormat.number(p.y, 1), StatFormat.number(p.z, 1),
			roundi(rad_to_deg(_camera.yaw)), StatFormat.number(_camera.speed, 1)]]
	if _active_tool != null:
		var tool_info := _active_tool.get_info_text()
		lines.append("Werkzeug: %s%s" % [_active_tool.title, " · " + tool_info if tool_info != "" else ""])
	if is_instance_valid(_selected):
		lines.append_array(BuildSelection.describe(_selected))
	if changes.has_dirty():
		lines.append(unsaved_text())
	lines.append_array(get_save_report())
	return "\n".join(lines)


func _update_info() -> void:
	_toolbar.set_info(info_text())


func _show_message(message: String) -> void:
	message_shown.emit(message)
	if _world != null and _world.has_method(&"show_error"):
		_world.show_error(message)


## HUD-Fenster schließen, Textfokus lösen, gehaltene Maustasten der Figur
## loslassen (sonst bliebe der Zeiger gefangen).
func _release_game_input() -> void:
	get_viewport().gui_release_focus()
	if _world == null:
		return
	if _world.has_method(&"get_hud"):
		var hud: Hud = _world.get_hud()
		if hud != null:
			hud.close_all_windows()
	if _world.has_method(&"get_local_player"):
		var player: PlayerCharacter = _world.get_local_player()
		var input := player.get_node_or_null(^"PlayerInput") as PlayerInput if player != null else null
		if input != null:
			input.release_mouse_buttons()
	_set_hud_visible(false)


func _set_hud_visible(on: bool) -> void:
	if _world != null and _world.has_method(&"set_hud_visible"):
		_world.set_hud_visible(on)


# --- Auswahl (#131) --------------------------------------------------------------

func get_selected() -> Node3D:
	return _selected if is_instance_valid(_selected) else null


## node auswählen (null oder nicht auswählbar = Auswahl aufheben).
func select_node(node: Node3D) -> void:
	if node != null and not BuildSelection.is_selectable(node):
		node = null
	if node == get_selected():
		return
	_selected = node
	_overlay.set_selected(node)
	selection_changed.emit(node)
	_update_info()


func clear_selection() -> void:
	select_node(null)


func get_overlay() -> BuildOverlay:
	return _overlay


## Auswählbare Knoten (beim Einschalten gesammelt, sonst neu).
func get_selectable_nodes() -> Array[Node3D]:
	return _selectable if _active else BuildSelection.collect(get_tree())


## Objekt unter dem Bildschirmpunkt oder null.
func pick_at(screen_position: Vector2) -> Node3D:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return null
	return BuildSelection.pick(get_selectable_nodes(), camera.project_ray_origin(screen_position),
			camera.project_ray_normal(screen_position), settings)


## Wo der Strahl durch den Bildschirmpunkt die Hüllbox von node trifft
## (sonst die Position des Knotens).
func ray_hit_box(screen_position: Vector2, node: Node3D) -> Vector3:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		var hit: Variant = BuildSelection.pick_box(node, settings).intersects_ray(
				camera.project_ray_origin(screen_position), camera.project_ray_normal(screen_position))
		if hit != null:
			return hit
	return node.global_position


## Schnittpunkt des Strahls mit der waagerechten Ebene auf height oder null.
func ray_on_plane(screen_position: Vector2, height: float) -> Variant:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return null
	return Plane(Vector3.UP, height).intersects_ray(camera.project_ray_origin(screen_position),
			camera.project_ray_normal(screen_position))


# --- Bewegen (#131) ----------------------------------------------------------------

## Wert sofort setzen, ohne Verlaufseintrag (Vorschau beim Ziehen, Abbruch).
func preview_value(node: Node3D, value: Dictionary) -> void:
	BuildSelection.apply_value(node, value)
	_update_info()


## Änderung von before nach after als Schritt im Verlauf (setzt after).
## merge: Tastenfolgen auf dasselbe Objekt zusammenfassen (< 1 s).
func commit_value(node: Node3D, before: Dictionary, after: Dictionary, merge := false) -> void:
	if not BuildSelection.is_selectable(node):
		return
	if BuildChanges.values_equal(before, after):
		BuildSelection.apply_value(node, before)
		return
	var zone_path := BuildSelection.zone_path_of(node)
	var node_path := BuildSelection.node_path_of(node)
	changes.note_base(zone_path, node_path, before)
	history.add_step("%s bewegen" % node.name, apply_transform_value.bind(zone_path, node_path, after),
			apply_transform_value.bind(zone_path, node_path, before),
			"%s|%s" % [zone_path, node_path] if merge else "")


## Ausgewähltes Objekt um einen Schritt verschieben; direction relativ zur
## Kamera (x rechts, y vorwärts), gerastet auf die nächste Weltachse. Ein
## Schritt über die Gebietsgrenze hinaus wird ignoriert (false).
func nudge_selected(direction: Vector2) -> bool:
	var node := get_selected()
	if node == null or direction == Vector2.ZERO:
		return false
	var forward := camera_forward_axis()
	var right := Vector2(-forward.y, forward.x)
	var delta := (right * direction.x + forward * direction.y) * settings.nudge_step
	var target := Vector2(node.global_position.x, node.global_position.z) + delta
	var zone := BuildSelection.zone_of(node)
	if zone != null and not _rect_contains(zone.get_rect(), target):
		return false
	commit_value(node, BuildSelection.get_value(node), BuildSelection.value_at_world(node, target), true)
	return true


## Ausgewähltes Objekt um steps Drehschritte drehen (positiv = nach rechts,
## im Uhrzeigersinn von oben gesehen), relativ zur vorhandenen Drehung.
func rotate_selected(steps: int) -> bool:
	var node := get_selected()
	if node == null or steps == 0:
		return false
	var before := BuildSelection.get_value(node)
	var after := before.duplicate()
	after["yaw"] = wrapf(float(before["yaw"]) - steps * deg_to_rad(settings.rotate_step_deg), -PI, PI)
	commit_value(node, before, after, true)
	return true


## Blickrichtung der aktiven Kamera, auf die nächste Weltachse gerastet
## (Welt-XZ, z. B. (0, −1) = Blick nach −Z).
func camera_forward_axis() -> Vector2:
	var camera := get_viewport().get_camera_3d()
	var forward := -camera.global_basis.z if camera != null else Vector3.FORWARD
	if absf(forward.x) > absf(forward.z):
		return Vector2(signf(forward.x), 0.0)
	return Vector2(0.0, 1.0 if forward.z > 0.0 else -1.0)


## Verlaufsschritt anwenden (auch bei Rückgängig/Wiederholen): Knoten über
## Gebiets-Szene und Knotenpfad suchen, Wert setzen, als ungespeichert
## merken und auswählen (die Kamera bleibt, wo sie ist).
func apply_transform_value(zone_path: String, node_path: String, value: Dictionary) -> void:
	var node := find_zone_node(zone_path, node_path)
	if node == null:
		push_warning("BuildMode: Knoten %s in %s nicht gefunden." % [node_path, zone_path])
		return
	changes.note_base(zone_path, node_path, BuildSelection.get_value(node))
	BuildSelection.apply_value(node, value)
	changes.set_value(zone_path, node_path, value)
	if _active:
		select_node(node)
	_update_info()


## Knoten über Gebiets-Szene und Knotenpfad oder null.
func find_zone_node(zone_path: String, node_path: String) -> Node3D:
	for zone in get_tree().get_nodes_in_group(WorldZone.GROUP):
		if zone.scene_file_path == zone_path:
			return zone.get_node_or_null(NodePath(node_path)) as Node3D
	return null


# --- Verlauf (#131) ----------------------------------------------------------------

## Rückgängig (nur im Bau-Modus).
func undo() -> bool:
	if not _active:
		return false
	_cancel_tool_drag()
	return history.undo()


## Wiederholen (nur im Bau-Modus).
func redo() -> bool:
	if not _active:
		return false
	_cancel_tool_drag()
	return history.redo()


func get_undo_button() -> Button:
	return _undo_button


func get_redo_button() -> Button:
	return _redo_button


## Zeile fürs Infofeld, z. B. „Ungespeichert: Wolfswiese, Startdorf (3 Objekte)“.
func unsaved_text() -> String:
	var names: PackedStringArray = []
	for zone_path in changes.get_dirty_zones():
		names.append(_zone_display_name(zone_path))
	var count := changes.dirty_node_count()
	return "Ungespeichert: %s (%d %s)" % [", ".join(names), count, "Objekt" if count == 1 else "Objekte"]


## Hinweis beim Ausschalten, z. B. „Ungespeichert: 2 Gebiete“.
func unsaved_message() -> String:
	var count := changes.get_dirty_zones().size()
	return "Ungespeichert: %d %s" % [count, "Gebiet" if count == 1 else "Gebiete"]


func _zone_display_name(zone_path: String) -> String:
	for zone in get_tree().get_nodes_in_group(WorldZone.GROUP):
		if zone.scene_file_path == zone_path:
			return (zone as WorldZone).get_display_name()
	return zone_path.get_file().get_basename()


func _update_history_buttons() -> void:
	if _undo_button != null:
		_undo_button.disabled = not history.can_undo()
	if _redo_button != null:
		_redo_button.disabled = not history.can_redo()


func _on_changes_changed() -> void:
	if _save_button != null:
		_save_button.disabled = not changes.has_dirty()
	# Fenster schließen nur mit Rückfrage, solange etwas ungespeichert ist.
	if is_inside_tree():
		get_tree().auto_accept_quit = not changes.has_dirty()


func _cancel_tool_drag() -> void:
	if _active_tool is BuildSelectTool:
		(_active_tool as BuildSelectTool).cancel_drag()


## Beschriftung mit Tastenkürzel, z. B. „Rückgängig (Strg+Z)“.
static func _command_text(text: String, action: StringName) -> String:
	var key := InputLabels.shortcut_for_action(action)
	return "%s (%s)" % [text, key] if key != "" else text


## Wie Rect2.has_point, aber mit Rand (geklemmte Objekte stehen genau darauf).
static func _rect_contains(rect: Rect2, point: Vector2) -> bool:
	const EPS := 0.0001
	return point.x >= rect.position.x - EPS and point.x <= rect.end.x + EPS \
			and point.y >= rect.position.y - EPS and point.y <= rect.end.y + EPS


# --- Speichern (#132) --------------------------------------------------------------

func get_save_button() -> Button:
	return _save_button


func has_unsaved() -> bool:
	return changes.has_dirty()


## Alle ungespeicherten Gebiete speichern. Ergebnis: {"ok": alles
## geschrieben (oder nichts zu tun), "saved": Anzahl geschriebener Gebiete,
## "lines": Meldungszeilen, "results": Ergebnisse von BuildSaver.save_zone}.
## Die Zeilen stehen SAVE_REPORT_SECONDS lang im Infofeld; ein Fehler
## erscheint zusätzlich oben in der Mitte.
func save() -> Dictionary:
	var report := {"ok": true, "saved": 0, "lines": PackedStringArray(), "results": []}
	var lines := PackedStringArray()
	if not editor_check.call():
		report["ok"] = false
		lines.append(SAVE_EDITOR_ONLY)
	elif not changes.has_dirty():
		lines.append(NOTHING_TO_SAVE)
	else:
		for zone_path in changes.get_dirty_zones():
			var result := saver.save_zone(zone_path, changes.get_changes(zone_path))
			report["results"].append(result)
			var shown := BuildSaver.display_path(result["file"])
			if result["ok"]:
				changes.mark_saved(zone_path)
				report["saved"] += 1
				var count: int = result["count"]
				lines.append("Gespeichert: %s (%d %s)" % [shown, count, "Objekt" if count == 1 else "Objekte"])
				if result["editor_open"]:
					lines.append("Achtung: %s ist im Godot-Editor offen (laut Editor-Layout)." % shown)
			else:
				report["ok"] = false
				lines.append("Nicht gespeichert: %s: %s" % [shown, result["error"]])
		if report["saved"] > 0:
			lines.append(EDITOR_RELOAD_HINT)
	report["lines"] = lines
	_save_report = lines
	_save_report_until_msec = Time.get_ticks_msec() + int(SAVE_REPORT_SECONDS * 1000.0)
	_update_info()
	if not report["ok"]:
		for line in lines:
			if line.begins_with("Nicht gespeichert"):
				_show_message(line)
				break
	saved.emit(report)
	return report


## Zeilen des letzten Speicherns, solange sie im Infofeld stehen.
func get_save_report() -> PackedStringArray:
	return _save_report if Time.get_ticks_msec() < _save_report_until_msec else PackedStringArray()


# --- Rückfrage vor dem Verlassen (#132) ----------------------------------------------

func get_leave_dialog() -> MessageDialog:
	return _leave_dialog


## Vor dem Verlassen der Welt (Spielmenü, Fenster schließen): ohne
## ungespeicherte Änderungen gleich on_done aufrufen (true), sonst die
## Rückfrage „Speichern / Verwerfen / Abbrechen“ öffnen (false). Speichern
## ruft on_done nur bei Erfolg auf, Verwerfen immer, Abbrechen nie.
func confirm_leave(on_done: Callable) -> bool:
	if not changes.has_dirty():
		on_done.call()
		return true
	_leave_callback = on_done
	_leave_dialog.open(LEAVE_TITLE, leave_question(), "Speichern", "Abbrechen", "Verwerfen")
	return false


## Text der Rückfrage, z. B. „Ungespeicherte Änderungen in 2 Gebieten
## (3 Objekte): Wolfswiese, Startdorf.“
func leave_question() -> String:
	var names: PackedStringArray = []
	for zone_path in changes.get_dirty_zones():
		names.append(_zone_display_name(zone_path))
	var count := changes.dirty_node_count()
	return "Ungespeicherte Änderungen in %d %s (%d %s): %s." % [names.size(),
			"Gebiet" if names.size() == 1 else "Gebieten", count, "Objekt" if count == 1 else "Objekte",
			", ".join(names)]


func _on_leave_save() -> void:
	if save()["ok"]:
		_finish_leave()
	else:
		# Spiel bleibt offen; der Grund steht oben in der Mitte.
		_leave_callback = Callable()


func _on_leave_discard() -> void:
	changes.clear()
	_finish_leave()


func _finish_leave() -> void:
	var callback := _leave_callback
	_leave_callback = Callable()
	if callback.is_valid():
		callback.call()


func _notification(what: int) -> void:
	# Fenster schließen (X, Alt+F4): auto_accept_quit ist bei Ungespeichertem
	# aus; erst fragen, dann selbst beenden.
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree() and changes.has_dirty() \
			and _leave_dialog != null and not _leave_dialog.visible:
		confirm_leave(func() -> void: get_tree().quit())
