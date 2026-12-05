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

## Bau-Modus ein- oder ausgeschaltet.
signal active_changed(active: bool)
## Einschalten verweigert oder Bau-Modus von außen beendet (Text der Meldung).
signal message_shown(message: String)
## Verfügbarkeit hat sich vielleicht geändert (Sitzung begonnen/beendet).
signal availability_changed
signal tool_registered(tool: BuildTool)
signal active_tool_changed(tool: BuildTool)

const TOGGLE_ACTION := &"toggle_build_mode"
## Esc beendet den Bau-Modus (das Spielmenü öffnet dort nicht).
const CANCEL_ACTION := &"game_menu"
const GROUP := &"build_mode"
const TOOLBAR_SCENE := preload("res://scenes/ui/build/build_toolbar.tscn")
## Ebene der Werkzeugleiste, über dem HUD (HudLayer = 1).
const CANVAS_LAYER := 10
const BLOCKED_MESSAGE := "Bau-Modus nur allein im Editor-Start."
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
	Network.players_changed.connect(_on_players_changed)


func _exit_tree() -> void:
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
	_active = false
	if _active_tool != null:
		_active_tool.deactivate()
	_camera.stop()
	_camera.current = false
	if is_instance_valid(_previous_camera) and _previous_camera.is_inside_tree():
		_previous_camera.make_current()
	_previous_camera = null
	get_tree().paused = _paused_before
	_toolbar.visible = false
	_set_hud_visible(true)
	active_changed.emit(false)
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
	if event.is_action_pressed(TOGGLE_ACTION) and not event.is_echo():
		toggle()
		get_viewport().set_input_as_handled()
		return
	if not _active:
		return
	if event.is_action_pressed(CANCEL_ACTION) and not event.is_echo():
		stop()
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
