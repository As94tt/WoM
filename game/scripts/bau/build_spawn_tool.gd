class_name BuildSpawnTool
extends BuildTool
## Werkzeug „Spawner“ des Bau-Modus (Ticket #139, W3b): Spawnbereiche für
## Gegner setzen. Solange es gewählt ist, zeigt das Spawner-Panel rechts oben
## die Auswahlliste „Gegner“ (alle aus gegner.csv, Pflicht; der zuletzt
## benutzte bleibt gewählt, zu Beginn der erste) und die Bedienung.
##
## - Unter dem Mauszeiger zeigt ein Kreis (Standardradius 6 m) die Stelle
##   auf dem Gelände; außerhalb aller Gebiete ist er grau und das Infofeld
##   nennt den Grund.
## - Linksklick setzt (BuildMode.place_spawner): Knoten unter Enemies plus
##   neue Zeile in spawngruppen.csv, ein Schritt im Verlauf. Der neue
##   Spawner ist danach ausgewählt; seine Werte stellt man im Panel ein.
## - Esc beendet zuerst das Setzen (Kreis weg, ein Klick wählt dann einen
##   Spawnbereich aus), dann hebt es die Auswahl auf, dann endet der
##   Bau-Modus. Einen Gegner wählen (auch denselben) oder das Werkzeug neu
##   wählen schaltet das Setzen wieder ein.
## - Entf und Strg+D (BuildMode) gelten wie im Werkzeug „Auswahl“.

var _enemy := ""
## Setzen eingeschaltet (Esc schaltet es aus).
var _armed := true
var _target: Variant = null
var _target_zone: WorldZone = null
var _mouse := Vector2.ZERO


func _init() -> void:
	tool_id = &"spawner"
	title = "Spawner"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func activate() -> void:
	if _enemy == "" or Data.gegner(StringName(_enemy)) == null:
		_enemy = first_enemy()
	_armed = true
	var editor := _editor()
	if editor != null:
		if not editor.enemy_chosen.is_connected(choose):
			editor.enemy_chosen.connect(choose)
		editor.set_create_mode(true, _enemy, controls_text())
	_update_preview()


func deactivate() -> void:
	var editor := _editor()
	if editor != null:
		editor.set_create_mode(false)
	_hide_preview()


## Erster Gegner in der Reihenfolge der Auswahlliste (nach ID sortiert).
static func first_enemy() -> String:
	var ids := PackedStringArray()
	for row: TableRow in Data.rows("gegner"):
		ids.append(row.id())
	ids.sort()
	return ids[0] if not ids.is_empty() else ""


## Bedienzeile unter der Auswahlliste.
static func controls_text() -> String:
	return "Klick in die Welt setzt einen Spawner · %s löscht · %s kopiert · Esc: Setzen beenden" % [
			InputLabels.shortcut_for_action(BuildMode.DELETE_ACTION),
			InputLabels.shortcut_for_action(BuildMode.DUPLICATE_ACTION)]


## Gegner wählen (auch aus dem Panel); schaltet das Setzen ein.
func choose(enemy_id: String) -> void:
	if enemy_id == "":
		return
	_enemy = enemy_id
	_armed = true
	var editor := _editor()
	if editor != null and editor.is_create_mode() and editor.get_panel().get_enemy_field().get_text() != enemy_id:
		editor.get_panel().get_enemy_field().set_text(enemy_id)
	_update_preview()


func get_enemy() -> String:
	return _enemy


func is_armed() -> bool:
	return _armed


func get_target() -> Variant:
	return _target


func get_target_zone() -> WorldZone:
	return _target_zone


func get_info_text() -> String:
	if not _armed:
		return "Klick wählt einen Spawner · Gegner wählen setzt wieder"
	var row := Data.gegner(StringName(_enemy))
	var name := "%s (%s)" % [row.get_value("name", _enemy), _enemy] if row != null else _enemy
	var where := ""
	if _target == null:
		where = "Mauszeiger auf das Gelände"
	elif _target_zone == null:
		where = BuildMode.OUTSIDE_ZONES.trim_suffix(".")
	else:
		where = "Ziel: %s" % _target_zone.get_display_name()
	return "Setzen: %s · %s" % [name, where]


func handle_input(event: InputEvent) -> bool:
	if build_mode == null:
		return false
	if event is InputEventMouseMotion:
		update_mouse((event as InputEventMouseMotion).position)
		return false
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index != MOUSE_BUTTON_LEFT:
			return false
		if button.pressed:
			click(button.position)
		return true
	return false


func handle_cancel() -> bool:
	if _armed:
		_armed = false
		_hide_preview()
		return true
	if build_mode != null and build_mode.get_selected() != null:
		build_mode.clear_selection()
		return true
	return false


## Mauszeiger bewegt: Ziel auf dem Gelände und Kreis nachführen.
func update_mouse(screen_position: Vector2) -> void:
	_mouse = screen_position
	_update_preview()


## Linksklick: Spawner setzen bzw. (Setzen aus) Spawnbereich auswählen.
func click(screen_position: Vector2) -> EnemySpawnArea:
	_mouse = screen_position
	if not _armed:
		build_mode.select_node(build_mode.pick_at(screen_position))
		return null
	_update_preview()
	if _target == null:
		return null
	var area := build_mode.place_spawner(_enemy, Vector2(_target.x, _target.z))
	_update_preview()
	return area


func _editor() -> BuildSpawnerEditor:
	return build_mode.get_spawner_editor() if build_mode != null else null


func _update_preview() -> void:
	if build_mode == null or not _armed or not build_mode.is_active():
		_hide_preview()
		return
	_target = build_mode.ray_on_ground(_mouse) if build_mode.is_inside_tree() else null
	_target_zone = build_mode.zone_at(Vector2(_target.x, _target.z)) if _target != null else null
	if _target == null:
		build_mode.get_overlay().hide_spawn_preview()
		return
	build_mode.get_overlay().show_spawn_preview(_target, BuildMode.spawn_area_default_radius(), _target_zone != null)


func _hide_preview() -> void:
	_target = null
	_target_zone = null
	if build_mode != null and build_mode.get_overlay() != null:
		build_mode.get_overlay().hide_spawn_preview()
