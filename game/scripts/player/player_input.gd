class_name PlayerInput
extends Node
## Eingabe für die eigene Spielfigur (Ticket #16): Tastatur und Maus nach
## klassischer WoW-Steuerung. Alle Tasten sind benannte Aktionen der Input Map
## (project.godot), damit sie später im Optionsmenü neu belegt werden können.
##
## Nur aktiv auf der Instanz, die die Multiplayer-Authority der Figur hat;
## fremde Figuren reagieren nicht auf die lokale Eingabe.
##
## Trennung von Oberfläche und Spielwelt (für das HUD, #17):
## - Mausklicks und Mausrad werden in _unhandled_input ausgewertet. Ein
##   Control mit mouse_filter STOP (z. B. ein Button der Aktionsleiste)
##   bekommt den Klick zuerst; Kamera und Bewegung sehen ihn dann nicht.
## - Erst wenn ein Ziehen in der Spielwelt begonnen hat, werden Mausbewegung
##   und Loslassen in _input ausgewertet, damit das Ziehen nicht abbricht,
##   wenn der (ausgeblendete) Zeiger über einem UI-Element liegt.
## - Ein Klick in die Spielwelt nimmt der Oberfläche den Fokus.
## - Hat ein Textfeld (LineEdit/TextEdit) den Fokus, z. B. später der Chat,
##   oder ist ein Knoten der Gruppe „blocks_game_input“ sichtbar (z. B. das
##   Spielmenü aus #17), werden die Bewegungstasten ignoriert.
##
## Zielauswahl (#31): Drücken und Loslassen einer Maustaste in der Spielwelt
## ohne nennenswerte Mausbewegung (klickweg_max in spielkonstanten.csv) ist ein
## Klick und geht an Targeting (Linksklick wählt, Rechtsklick wählt und greift
## an). Mit Bewegung bleibt es beim Drehen der Kamera.
##
## Aufhelfen (#35): Aktion „interact“ (F) gedrückt halten hilft einem toten
## Mitspieler auf (PlayerAbilities.start_help_up), Loslassen bricht ab.
##
## Plündern (#38): Rechtsklick (als Klick, ohne Drehen) auf eine Leiche mit
## eigener Beute nimmt alles (PlayerLoot.request_take_all) statt das Ziel zu
## wählen. Taste F plündert die nächste solche Leiche in pluender_reichweite,
## wenn niemandem aufzuhelfen ist (Aufhelfen hat Vorrang). Über solchen
## Leichen zeigt der Mauszeiger „Plündern“ (MouseCursors, Theme).
##
## NPCs (#28): Rechtsklick (als Klick) auf einen NPC wählt ihn als Ziel und
## spricht ihn an (PlayerInteraction.request_interact; zu weit weg: „Außer
## Reichweite.“). Taste F: Aufhelfen, dann Plündern, dann der nächste NPC in
## Reichweite vor der Figur. Über NPCs zeigt der Mauszeiger das Symbol ihrer
## Hauptrolle (Npc.get_cursor, „Sprechen“ beim einfachen NPC), auch außer
## Reichweite.
##
## Sammelobjekte (#125): Rechtsklick (als Klick) auf ein für die eigene Figur
## sammelbares Objekt sammelt es (PlayerGather.pick_at, eigener Strahl auf
## Physikebene 4; zu weit weg: „Außer Reichweite.“). Rechtsklick prüft in der
## Reihenfolge Leiche → Sammelobjekt → NPC. Taste F: Aufhelfen, Plündern, dann
## das nächste sammelbare Objekt in Reichweite (ohne Blickwinkel), dann der
## NPC. Über sammelbaren Objekten zeigt der Mauszeiger vorläufig „Plündern“;
## Objekte ohne passende Quest lassen den Zeiger auf „Standard“, Linksklick
## und Tab wählen sie nie an.

## Kamera der Figur.
@export var camera: PlayerCamera

## Automatisch laufen (Num Lock). Endet bei W oder S.
var autorun := false
## Gehen statt Laufen (Numpad /). Beim Start gilt Laufen.
var walking := false

@onready var _player: PlayerCharacter = get_parent()

## Linke Maustaste in der Spielwelt gedrückt: nur Kamera drehen.
var _look_held := false
## Rechte Maustaste in der Spielwelt gedrückt: Figur und Kamera drehen.
var _steer_held := false
## Position des Mauszeigers beim Ausblenden (Viewport-Koordinaten).
var _cursor_position := Vector2.ZERO
## Mausweg in Pixeln, seit die Taste gedrückt wurde (Klick oder Drehen?).
var _drag_travel := 0.0
## Gesetzter Mauszeiger in der Spielwelt (#38 „Plündern“, #28 Rolle des NPCs).
var _world_cursor: StringName = &"standard"


func _ready() -> void:
	# Eingabe vor der Bewegung der Figur auswerten (kein Frame Verzögerung).
	process_physics_priority = -1


func _exit_tree() -> void:
	_release_mouse_buttons()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_release_mouse_buttons()


func _is_local() -> bool:
	return _player != null and _player.is_multiplayer_authority()


func _unhandled_input(event: InputEvent) -> void:
	if not _is_local():
		return
	if event is InputEventMouseButton and event.pressed:
		_handle_mouse_press(event)
		return
	# Aufhelfen (#35): F gedrückt halten; Loslassen bricht ab (auch wenn die
	# Tastatur inzwischen gesperrt ist).
	if event.is_action_released("interact"):
		_player.get_abilities().stop_help_up()
		return
	if _keyboard_blocked():
		return
	if event.is_action_pressed("interact"):
		_interact()
	elif event.is_action_pressed("jump"):
		_player.request_jump()
	elif event.is_action_pressed("autorun_toggle"):
		autorun = not autorun
	elif event.is_action_pressed("walk_toggle"):
		walking = not walking
	elif event.is_action_pressed("move_forward") or event.is_action_pressed("move_backward"):
		autorun = false
	else:
		return
	get_viewport().set_input_as_handled()


func _handle_mouse_press(event: InputEventMouseButton) -> void:
	# Bodenziel (#33): Linksklick setzt den Zauber, Rechtsklick bricht ab.
	var ground := _player.get_node_or_null(^"GroundTargeting") as GroundTargeting
	if ground != null and ground.is_active() and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		if event.button_index == MOUSE_BUTTON_LEFT:
			ground.confirm(get_viewport().get_mouse_position())
		else:
			ground.cancel()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("camera_zoom_in"):
		camera.zoom(-1.0)
	elif event.is_action_pressed("camera_zoom_out"):
		camera.zoom(1.0)
	elif event.is_action_pressed("camera_look"):
		if not _steer_held:
			_drag_travel = 0.0
		_look_held = true
		_update_cursor()
	elif event.is_action_pressed("camera_steer"):
		if not _look_held:
			_drag_travel = 0.0
		_steer_held = true
		_update_cursor()
	else:
		return
	# Klick in die Spielwelt: Fokus von UI-Elementen nehmen, damit z. B. die
	# Leertaste keinen zuletzt geklickten Button auslöst.
	get_viewport().gui_release_focus()
	get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if not (_look_held or _steer_held):
		return
	if event is InputEventMouseMotion:
		var sensitivity := deg_to_rad(camera.settings.mouse_sensitivity_deg)
		_drag_travel += (event.screen_relative as Vector2).length()
		var rel: Vector2 = event.screen_relative * sensitivity
		if _steer_held:
			_player.add_yaw(-rel.x)
		else:
			camera.add_yaw_offset(-rel.x)
		camera.add_pitch(-rel.y)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and not event.pressed:
		var right := false
		if _look_held and event.is_action_released("camera_look"):
			_look_held = false
		elif _steer_held and event.is_action_released("camera_steer"):
			_steer_held = false
			right = true
		else:
			return
		var click := not (_look_held or _steer_held) \
				and _drag_travel <= Data.konstante(&"klickweg_max", 6.0)
		var click_position := _cursor_position
		_update_cursor()
		get_viewport().set_input_as_handled()
		# Plündern (#38): Rechtsklick auf eine Leiche mit eigener Beute.
		if click and right and _try_loot_at(click_position):
			return
		# Sammelobjekt (#125): Rechtsklick sammelt das getroffene Objekt.
		if click and right and _try_gather_at(click_position):
			return
		# NPC ansprechen (#28): Rechtsklick wählt ihn und öffnet den Dialog.
		if click and right and _try_talk_at(click_position):
			return
		if click and _player.get_targeting() != null:
			_player.get_targeting().handle_world_click(click_position, right)


func _physics_process(_delta: float) -> void:
	if not _is_local():
		return
	var forward := 0.0
	var strafe := 0.0
	var turn := 0.0
	var keys_held := false
	if not _keyboard_blocked():
		var w := Input.is_action_pressed("move_forward")
		var s := Input.is_action_pressed("move_backward")
		var q := Input.is_action_pressed("strafe_left")
		var e := Input.is_action_pressed("strafe_right")
		var a := Input.is_action_pressed("turn_left")
		var d := Input.is_action_pressed("turn_right")
		forward += float(w) - float(s)
		strafe += float(e) - float(q)
		if _steer_held:
			# Mit rechter Maustaste werden A/D zu Seitwärts gehen.
			strafe += float(d) - float(a)
		else:
			turn += float(a) - float(d)
		keys_held = w or s or q or e
	if autorun or (_look_held and _steer_held):
		forward += 1.0
	_player.move_input = Vector2(clampf(strafe, -1.0, 1.0), clampf(forward, -1.0, 1.0))
	_player.turn_input = turn
	_player.walking = walking
	# Kamera schwenkt hinter die Figur zurück bei rechter Maustaste oder
	# W/S/Q/E. Solange nur die linke Maustaste gehalten wird, bleibt sie, wo
	# der Spieler sie hingedreht hat.
	camera.follow_behind = _steer_held or (keys_held and not _look_held)
	_update_world_cursor()


# --- Plündern (#38) ----------------------------------------------------------

## Taste F: Aufhelfen hat Vorrang (toter Mitspieler in Reichweite), sonst die
## nächste Leiche mit eigener Beute in Plünder-Reichweite, dann (#125) das
## nächste sammelbare Objekt in Reichweite, dann (#28) der nächste NPC in
## Reichweite vor der Figur; gibt es nichts davon, bleibt es beim Aufhelfen
## (Meldung „niemand zum Aufhelfen“).
func _interact() -> void:
	var abilities := _player.get_abilities()
	var loot := _player.get_loot()
	var gather := _player.get_gather()
	var interaction := _player.get_interaction()
	if abilities != null and abilities.has_help_target():
		abilities.start_help_up()
	elif loot != null and loot.take_all_nearest():
		return
	elif gather != null and gather.gather_nearest():
		return
	elif interaction != null and interaction.interact_nearest():
		return
	elif abilities != null:
		abilities.start_help_up()


## Rechtsklick an screen_position: Liegt dort eine Leiche mit eigener Beute,
## wird sie geplündert (außer Reichweite: Meldung). true = Klick verbraucht.
func _try_loot_at(screen_position: Vector2) -> bool:
	var loot := _player.get_loot()
	var targeting := _player.get_targeting()
	if loot == null or targeting == null or not loot.has_any_loot():
		return false
	var unit := targeting.unit_at_screen_position(screen_position)
	if not loot.has_loot_on(unit):
		return false
	loot.request_take_all(unit)
	return true


## Rechtsklick an screen_position (#125): Liegt dort ein für die eigene Figur
## sammelbares Objekt, wird es gesammelt (außer Reichweite: Meldung). true =
## Klick verbraucht.
func _try_gather_at(screen_position: Vector2) -> bool:
	var gather := _player.get_gather()
	if gather == null or not gather.has_any_gatherable():
		return false
	var node := gather.pick_at(screen_position)
	if node == null:
		return false
	gather.request_gather(node)
	return true


## Rechtsklick an screen_position (#28): Steht dort ein NPC, wird er Ziel
## und angesprochen (außer Reichweite: Meldung). true = Klick verbraucht.
func _try_talk_at(screen_position: Vector2) -> bool:
	var targeting := _player.get_targeting()
	var interaction := _player.get_interaction()
	if targeting == null or interaction == null:
		return false
	var npc := targeting.unit_at_screen_position(screen_position) as Npc
	if npc == null or not npc.is_visible_to(_player):
		return false
	targeting.select(npc)
	interaction.request_interact(npc)
	return true


## Mauszeiger in der Spielwelt (nur ohne gehaltene Maustaste; sonst Standard):
## „Plündern“ über einer Leiche mit eigener Beute (#38) und über einem
## sammelbaren Objekt (#125), über einem NPC das Symbol seiner Hauptrolle (#28).
func _update_world_cursor() -> void:
	var shape := &"standard"
	if not (_look_held or _steer_held) and _player.get_targeting() != null:
		shape = cursor_at(get_viewport().get_mouse_position())
	if shape != _world_cursor:
		_world_cursor = shape
		MouseCursors.set_world_cursor(get_tree(), shape)


## Mauszeiger über unit: &"loot" (eigene Beute, #38), die Rolle eines NPCs
## (#28) oder &"standard".
func cursor_for(unit: Unit) -> StringName:
	var loot := _player.get_loot()
	if loot != null and loot.has_any_loot() and loot.has_loot_on(unit):
		return &"loot"
	var npc := unit as Npc
	if npc != null and not npc.is_dead() and npc.is_visible_to(_player):
		return npc.get_cursor()
	return &"standard"


## Mauszeiger an screen_position in der Reihenfolge des Rechtsklicks: Leiche
## mit eigener Beute (&"loot"), sammelbares Objekt (&"loot", #125), NPC,
## sonst &"standard".
func cursor_at(screen_position: Vector2) -> StringName:
	var targeting := _player.get_targeting()
	var unit := targeting.unit_at_screen_position(screen_position) if targeting != null else null
	var shape := cursor_for(unit)
	if shape == &"loot":
		return shape
	var gather := _player.get_gather()
	if gather != null and gather.has_any_gatherable() and gather.pick_at(screen_position) != null:
		return &"loot"
	return shape


## Aktuell gesetzter Mauszeiger in der Spielwelt.
func get_world_cursor() -> StringName:
	return _world_cursor


## Blendet den Zeiger aus, solange eine Maustaste in der Spielwelt gehalten
## wird, und zeigt ihn beim Loslassen an derselben Stelle wieder.
func _update_cursor() -> void:
	var dragging := _look_held or _steer_held
	if dragging and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		_cursor_position = get_viewport().get_mouse_position()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif not dragging and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_viewport().warp_mouse(_cursor_position)


## Gehaltene Maustasten loslassen und den Zeiger freigeben (z. B. beim
## Wechsel in den Bau-Modus, #105, während die Figur pausiert).
func release_mouse_buttons() -> void:
	_release_mouse_buttons()


func _release_mouse_buttons() -> void:
	if not (_look_held or _steer_held):
		return
	_look_held = false
	_steer_held = false
	if is_inside_tree():
		_update_cursor()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Tastatur für die Figur gesperrt: Textfeld mit Fokus oder ein sichtbares
## Element der Gruppe „blocks_game_input“ (z. B. das Spielmenü).
func _keyboard_blocked() -> bool:
	return is_keyboard_blocked(self)


## Wie _keyboard_blocked, für andere Knoten der Spielfigur (Targeting, #31).
static func is_keyboard_blocked(node: Node) -> bool:
	var focus := node.get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit:
		return true
	for blocker in node.get_tree().get_nodes_in_group(&"blocks_game_input"):
		if blocker is CanvasItem and blocker.is_visible_in_tree():
			return true
	return false
