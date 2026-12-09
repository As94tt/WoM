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
##
## Seit #179 (W6a-3) zeigt das Panel die Rollen des gewählten NPC
## (BuildMode.npc_role_rows) und gibt Hinzufügen, Entfernen, Früher/Später
## und Änderungen an Parameter und Ablehnungstext an BuildMode weiter (je
## ein Schritt im Verlauf). Eine Ablehnung (z. B. „questgeber“ bleibt) steht
## im Panel. Das Panel beginnt unter der Werkzeugleiste (set_toolbar).
##
## Seit #181 (W6a-4) legt „Neu …“ den NPC aus einer Vorlage an
## (BuildMode.NPC_TEMPLATES, „Normaler NPC“ vorgewählt); bei
## „Warenverkäufer“ bekommt danach die Händler-Auswahl den Fokus, sonst das
## Feld „Begrüßungen“. „Eintrag löschen“ (delete_entry) löscht den gewählten
## NPC samt Rollen ohne Rückfrage (BuildMode.delete_npc) oder zeigt im Panel
## alle Gründe, warum er bleibt. Danach ist der erste NPC gewählt; kommt der
## gelöschte durch Rückgängig zurück, wird er wieder gewählt (sofern
## inzwischen kein anderer gewählt wurde). Ohne NPC zeigt das Panel keine
## Felder, „Eintrag löschen“ ist aus und ein Klick setzt nichts.

const PANEL_SCENE := preload("res://scenes/ui/build/build_npc_panel.tscn")

var _npc := ""
## Setzen eingeschaltet (Esc schaltet es aus).
var _armed := true
var _target: Variant = null
var _target_zone: WorldZone = null
var _mouse := Vector2.ZERO
var _panel: BuildNpcPanel = null
## Gewählter NPC, der verschwunden ist (Löschen, Anlegen rückgängig); kommt
## er zurück, wird er wieder gewählt (#181). "" nach einer eigenen Wahl.
var _vanished := ""


func _init() -> void:
	tool_id = &"npcs"
	title = "NPCs"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if build_mode != null:
		# Auffrischen bei jedem Schritt im Verlauf (#176): neue, geänderte oder
		# zurückgenommene NPC-Zeilen, Speichern, Prüfung.
		build_mode.row_applied.connect(func(table: String, _key: String) -> void:
			if table == BuildMode.NPC_TABLE or table == BuildMode.ROLE_TABLE:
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
	if _vanished != "" and _vanished != _npc and not _cells(_vanished).is_empty():
		# Wieder da (Rückgängig des Löschens, #181): wieder wählen.
		_npc = _vanished
		_vanished = ""
	elif _npc == "" or _cells(_npc).is_empty():
		if _npc != "":
			_vanished = _npc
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
		_panel.delete_requested.connect(delete_entry)
		_panel.set_templates(BuildMode.NPC_TEMPLATES)
		_panel.cell_committed.connect(_on_cell_committed)
		_panel.input_errors_changed.connect(func(count: int) -> void:
			build_mode.set_input_errors(count, BuildMode.INPUT_NPC))
		_panel.role_add_requested.connect(add_role)
		_panel.role_remove_requested.connect(remove_role)
		_panel.role_move_requested.connect(move_role)
		_panel.role_cell_committed.connect(_on_role_cell_committed)
		_panel.set_toolbar(build_mode.get_toolbar())
	return _panel


# --- Rollen (#179) ------------------------------------------------------------------------

## Rolle für den gewählten NPC hinzufügen (Panel „Hinzufügen“); der neue
## Block wird sichtbar gescrollt. false mit Grund im Panel.
func add_role(role_id: String) -> bool:
	var reason := build_mode.npc_role_add_error(_npc, role_id)
	var ok := build_mode.add_npc_role(_npc, role_id)
	_after_role_step(ok, reason)
	if ok and _panel != null:
		_panel.scroll_to_role(role_id)
	return ok


## Rolle des gewählten NPC entfernen; false mit Grund im Panel (z. B.
## „questgeber“ bleibt, solange eine Quest den NPC nennt).
func remove_role(role_id: String) -> bool:
	var reason := build_mode.npc_role_remove_error(_npc, role_id)
	var ok := build_mode.remove_npc_role(_npc, role_id)
	_after_role_step(ok, reason)
	return ok


## Rolle früher (-1) oder später (+1).
func move_role(role_id: String, delta: int) -> bool:
	var ok := build_mode.move_npc_role(_npc, role_id, delta)
	_after_role_step(ok, "")
	return ok


func _after_role_step(ok: bool, reason: String) -> void:
	if _panel == null:
		return
	_panel.show_role_error("" if ok else reason)
	refresh()


## Parameter oder Ablehnungstext übernommen: ein Schritt „npc_rollen: …
## ändern“.
func _on_role_cell_committed(role_id: String, column_name: String, text: String) -> void:
	if _npc == "":
		return
	_panel.show_role_error("")
	build_mode.commit_row(BuildMode.ROLE_TABLE, BuildMode.role_key(_npc, role_id), {column_name: text})


## Rollen des gewählten NPC ins Panel.
func _show_roles() -> void:
	var rows := build_mode.npc_role_rows(_npc)
	var options: Dictionary = {}
	var errors: Dictionary = {}
	for entry in rows:
		var role: String = entry["role"]
		var role_options := build_mode.npc_role_options(role)
		if not role_options.is_empty():
			options[role] = role_options
		errors[role] = build_mode.get_row_check_errors(BuildMode.ROLE_TABLE, entry["key"])
	_panel.show_roles(_npc, rows, options, errors, build_mode.npc_free_roles(_npc),
			not Data.npc_seiten(StringName(_npc)).is_empty())


## Erster NPC in der Reihenfolge der Auswahlliste (nach ID sortiert, seit
## #176 mit neuen, ungespeicherten).
func first_npc() -> String:
	var ids := build_mode.npc_ids() if build_mode != null else PackedStringArray()
	return ids[0] if not ids.is_empty() else ""


## Neuen NPC mit diesem Namen aus der Vorlage template_id anlegen (#176,
## „Anlegen“ im Panel; Vorlage seit #181): danach gewählt, Setzen an, Fokus
## im Feld der Begrüßungen bzw. (Vorlage mit focus, „Warenverkäufer“) auf
## der Parameterauswahl der Rolle. Gibt die ID zurück, "" mit dem Grund im
## Panel.
func create(name_text: String, template_id := BuildMode.NPC_TEMPLATE_DEFAULT) -> String:
	var error := build_mode.npc_create_error(name_text, template_id)
	if error != "":
		if _panel != null:
			_panel.show_create_error(error)
		build_mode.show_notice(error)
		return ""
	var id := build_mode.create_npc(name_text, template_id)
	if id == "":
		return ""
	if _panel != null:
		_panel.close_create()
	choose(id)
	refresh()
	if _panel != null:
		var focus := str(BuildMode.npc_template(template_id).get("focus", ""))
		if focus == "" or not _panel.focus_role_parameter(focus):
			_panel.focus_greetings()
	return id


## Gewählten NPC-Eintrag löschen (#181, „Eintrag löschen“, ohne Rückfrage):
## samt Rollen, danach ist der erste NPC gewählt. false mit allen Gründen im
## Panel (und im Infofeld), wenn ein Punkt, eine Quest oder eine
## Gesprächsseite ihn nutzt.
func delete_entry() -> bool:
	if build_mode == null:
		return false
	var reason := build_mode.npc_delete_error(_npc)
	var ok := build_mode.delete_npc(_npc)
	if _panel != null:
		_panel.show_delete_error("" if ok else reason)
	refresh()
	return ok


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
	_vanished = ""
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
	if _npc == "":
		return BuildMode.NO_NPC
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
	if _npc == "":
		# Keine NPCs (#181): Setzen ist aus.
		build_mode.show_notice(BuildMode.NO_NPC)
		return null
	_update_preview()
	if _target == null:
		return null
	var point := build_mode.place_npc(_npc, Vector2(_target.x, _target.z))
	_update_preview()
	return point


func _update_preview() -> void:
	if build_mode == null or not _armed or not build_mode.is_active() or _npc == "":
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
	# Rollen samt Fehlern am Feld (#179).
	_show_roles()


func _cells(npc_id: String) -> Dictionary:
	return build_mode.npc_cells(npc_id) if build_mode != null else {}


func _schema() -> TableSchema:
	return build_mode.table_saver.load_schema(BuildMode.NPC_TABLE) if build_mode != null else null


func _hide_preview() -> void:
	_target = null
	_target_zone = null
	if build_mode != null and build_mode.get_overlay() != null:
		build_mode.get_overlay().hide_npc_preview()
