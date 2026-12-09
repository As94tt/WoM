class_name BuildNpcTool
extends BuildTool
## Werkzeug „NPCs“ des Bau-Modus (Ticket #164, W6a-1): vorhandene NPCs aus
## npcs.csv als Punkte setzen. Solange es gewählt ist, zeigt das NPC-Panel
## rechts oben (BuildNpcPanel) die Auswahlliste „NPC“ (alle aus npcs.csv,
## nach ID sortiert, Pflicht; der zuletzt gewählte bleibt gewählt, zu Beginn
## der erste) und die Bedienung.
##
## - Unter dem Mauszeiger zeigt eine Markierung (Würfel mit Pfeil, Name des
##   NPCs) die Stelle auf dem Gelände; außerhalb aller Gebiete ist sie grau
##   und das Infofeld nennt den Grund. Keine Live-Kapsel: NPCs erscheinen
##   erst nach Speichern und Neustart.
## - Linksklick setzt (BuildMode.place_npc): NpcSpawnPoint unter Npcs mit
##   der npc_id, ein Schritt im Verlauf. Derselbe NPC darf mehrfach stehen
##   (Haendlerin, Haendlerin2 …). Die Tabellen bleiben unverändert.
## - Esc beendet zuerst das Setzen (ein Klick wählt dann ein Objekt aus),
##   dann hebt es die Auswahl auf, dann endet der Bau-Modus. Einen NPC wählen
##   (auch denselben) oder das Werkzeug neu wählen schaltet das Setzen wieder
##   ein.
## - Entf und Strg+D (BuildMode) gelten wie im Werkzeug „Auswahl“; die Kopie
##   eines NPC-Punkts verweist auf dieselbe npc_id.
##
## Seit #176 (W6a-2) legt „Neu …“ im Panel einen NPC-Eintrag an
## (BuildMode.create_npc, ID aus dem Namen); er ist danach gewählt und das
## Setzen an. Die Felder des Panels bearbeiten immer den gewählten NPC
## (BuildMode.commit_row auf npcs.csv). Liste, Felder, Vorschau, Infofeld und
## die Beschriftung aller Punkte lesen „Daten + ungespeicherter Stand“
## (BuildMode.npc_ids/npc_cells) und frischen sich bei jedem Schritt im
## Verlauf auf (auch Rückgängig/Wiederholen und nach dem Speichern). Ist der
## gewählte NPC danach weg (Anlegen rückgängig), wird der erste gewählt.
## Rein lokal, kein RPC (den Bau-Modus gibt es nur offline).

const PANEL_SCENE := preload("res://scenes/ui/build/build_npc_panel.tscn")

var _npc := ""
## Setzen eingeschaltet (Esc schaltet es aus).
var _armed := true
var _target: Variant = null
var _target_zone: WorldZone = null
var _mouse := Vector2.ZERO
var _panel: BuildNpcPanel = null


func _init() -> void:
	tool_id = &"npcs"
	title = "NPCs"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if build_mode != null:
		# Auffrischen bei jedem Schritt im Verlauf (#176): neue, geänderte oder
		# zurückgenommene NPC-Zeilen, Speichern, Prüfung.
		build_mode.row_applied.connect(func(table: String, _key: String) -> void:
			if table == BuildMode.NPC_TABLE:
				refresh())
		build_mode.changes.changed.connect(refresh)
		build_mode.saved.connect(func(_report: Dictionary) -> void: refresh())
		build_mode.check_changed.connect(_update_check)


func activate() -> void:
	if _npc == "" or _cells(_npc).is_empty():
		_npc = first_npc()
	_armed = true
	var panel := get_panel()
	if panel != null:
		panel.close_create()
		panel.visible = true
	refresh()


func deactivate() -> void:
	if _panel != null:
		_panel.visible = false
		# Nicht übernommene Eingaben verfallen mit dem Panel.
		_panel.close_create()
		_panel.show_npc(_npc, _cells(_npc), _schema())
	if build_mode != null:
		build_mode.set_input_errors(0, BuildMode.INPUT_NPC)
	_hide_preview()


## Liste, Felder, Beschriftungen und Vorschau mit dem aktuellen Stand neu
## zeigen (#176). Ist der gewählte NPC weg, wird der erste gewählt.
func refresh() -> void:
	if build_mode == null:
		return
	if _npc == "" or _cells(_npc).is_empty():
		_npc = first_npc()
	if _panel != null and _panel.visible:
		_panel.set_options(npc_options())
		_panel.show_for(_npc, controls_text())
		_panel.show_npc(_npc, _cells(_npc), _schema())
		_update_check()
	if build_mode.get_overlay() != null:
		build_mode.get_overlay().refresh_marker_labels()
	if build_mode.get_active_tool() == self:
		_update_preview()


## Einträge der Auswahlliste: [{"id", "label": „Name (id)“}], nach ID.
func npc_options() -> Array:
	var result: Array = []
	for id in build_mode.npc_ids():
		result.append({"id": id, "label": build_mode.npc_label(id)})
	return result


## NPC-Panel (beim ersten Aufruf in der Ebene der Werkzeugleiste angelegt).
func get_panel() -> BuildNpcPanel:
	if _panel == null and build_mode != null and build_mode.get_canvas_layer() != null:
		_panel = PANEL_SCENE.instantiate()
		_panel.visible = false
		build_mode.get_canvas_layer().add_child(_panel)
		_panel.npc_chosen.connect(choose)
		_panel.create_requested.connect(create)
		_panel.cell_committed.connect(_on_cell_committed)
		_panel.input_errors_changed.connect(func(count: int) -> void:
			build_mode.set_input_errors(count, BuildMode.INPUT_NPC))
	return _panel


## Erster NPC in der Reihenfolge der Auswahlliste (nach ID sortiert, seit
## #176 mit neuen, ungespeicherten).
func first_npc() -> String:
	var ids := build_mode.npc_ids() if build_mode != null else PackedStringArray()
	return ids[0] if not ids.is_empty() else ""


## Neuen NPC mit diesem Namen anlegen (#176, „Anlegen“ im Panel): danach
## gewählt, Setzen an, Fokus im Feld der Begrüßungen. Gibt die ID zurück, ""
## mit dem Grund im Panel.
func create(name_text: String) -> String:
	var error := build_mode.npc_create_error(name_text)
	if error != "":
		if _panel != null:
			_panel.show_create_error(error)
		build_mode.show_notice(error)
		return ""
	var id := build_mode.create_npc(name_text)
	if id == "":
		return ""
	if _panel != null:
		_panel.close_create()
	choose(id)
	refresh()
	if _panel != null:
		_panel.focus_greetings()
	return id


## Bedienzeile unter der Auswahlliste.
static func controls_text() -> String:
	return "Klick setzt einen NPC · %s löscht · %s kopiert · Esc: Setzen beenden" % [
			InputLabels.shortcut_for_action(BuildMode.DELETE_ACTION),
			InputLabels.shortcut_for_action(BuildMode.DUPLICATE_ACTION)]


## NPC wählen (auch aus dem Panel); schaltet das Setzen ein.
func choose(npc_id: String) -> void:
	if npc_id == "":
		return
	var changed := npc_id != _npc
	_npc = npc_id
	_armed = true
	if _panel != null and _panel.get_npc_field().get_text() != npc_id:
		_panel.get_npc_field().set_text(npc_id)
	if _panel != null and changed:
		_panel.show_npc(_npc, _cells(_npc), _schema())
		_update_check()
	_update_preview()


func get_npc() -> String:
	return _npc


func is_armed() -> bool:
	return _armed


func get_target() -> Variant:
	return _target


func get_target_zone() -> WorldZone:
	return _target_zone


func get_info_text() -> String:
	if not _armed:
		return "Klick wählt ein Objekt · NPC wählen setzt wieder"
	var where := ""
	if _target == null:
		where = "Mauszeiger auf das Gelände"
	elif _target_zone == null:
		where = BuildMode.OUTSIDE_ZONES.trim_suffix(".")
	else:
		where = "Ziel: %s" % _target_zone.get_display_name()
	return "Setzen: %s · %s" % [BuildSelection.npc_label(StringName(_npc), build_mode), where]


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


## Mauszeiger bewegt: Ziel auf dem Gelände und Markierung nachführen.
func update_mouse(screen_position: Vector2) -> void:
	_mouse = screen_position
	_update_preview()


## Linksklick: NPC setzen bzw. (Setzen aus) Objekt auswählen.
func click(screen_position: Vector2) -> NpcSpawnPoint:
	_mouse = screen_position
	if not _armed:
		build_mode.select_node(build_mode.pick_at(screen_position))
		return null
	_update_preview()
	if _target == null:
		return null
	var point := build_mode.place_npc(_npc, Vector2(_target.x, _target.z))
	_update_preview()
	return point


func _update_preview() -> void:
	if build_mode == null or not _armed or not build_mode.is_active():
		_hide_preview()
		return
	_target = build_mode.ray_on_ground(_mouse) if build_mode.is_inside_tree() else null
	_target_zone = build_mode.zone_at(Vector2(_target.x, _target.z)) if _target != null else null
	if _target == null:
		build_mode.get_overlay().hide_npc_preview()
		return
	build_mode.get_overlay().show_npc_preview(_target, BuildSelection.npc_label(StringName(_npc), build_mode),
			_target_zone != null)


## Feld im Panel übernommen: ein Schritt „npcs: <id> ändern“ (#176).
func _on_cell_committed(column_name: String, text: String) -> void:
	if _npc == "" or _cells(_npc).is_empty():
		return
	build_mode.commit_row(BuildMode.NPC_TABLE, _npc, {column_name: text})


## Prüfergebnis der Zeile des gewählten NPC ins Panel (#176).
func _update_check() -> void:
	if _panel == null or build_mode == null or not _panel.visible:
		return
	_panel.set_check(build_mode.get_row_check_errors(BuildMode.NPC_TABLE, _npc))


func _cells(npc_id: String) -> Dictionary:
	return build_mode.npc_cells(npc_id) if build_mode != null else {}


func _schema() -> TableSchema:
	return build_mode.table_saver.load_schema(BuildMode.NPC_TABLE) if build_mode != null else null


func _hide_preview() -> void:
	_target = null
	_target_zone = null
	if build_mode != null and build_mode.get_overlay() != null:
		build_mode.get_overlay().hide_npc_preview()
