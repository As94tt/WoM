class_name BuildSpawnerEditor
extends Node
## Spawner bearbeiten im Bau-Modus (Ticket #107, W3a): verbindet die Auswahl
## eines Spawnbereichs (EnemySpawnArea unter Enemies) mit dem Spawner-Panel
## (BuildSpawnerPanel). Ist ein Spawnbereich ausgewählt, zeigt das Panel
## Radius und die Zeile seiner Spawngruppe aus spawngruppen.csv; Eingaben
## werden Schritte im Verlauf (BuildMode.commit_property bzw. commit_row),
## nach Rückgängig/Wiederholen, Speichern und der Prüfung zeigt das Panel
## den neuen Stand. Kind von BuildMode, läuft auch bei pausierter Welt.
## Seit W3b (#139) zeigt das Panel mit dem Werkzeug „Spawner“ zusätzlich die
## Gegner-Auswahl (set_create_mode); es ist dann auch ohne ausgewählten
## Spawnbereich sichtbar. Ein neu gesetzter Spawner wird ausgewählt und
## zeigt seine (neue) Zeile.
## Seit #146 zeigt das Panel bei einer Route die Auswahlliste „Laufweise“
## (route_modus, BuildMode.commit_property) und frischt sich nach jedem
## Schritt des Werkzeugs „Route“ auf (BuildMode.route_applied).
## Seit #151 führt es „Früher“/„Später“ (über das Werkzeug „Route“, das den
## aktiven Wegpunkt kennt) und „Route entfernen“ (BuildMode.remove_route) aus
## und gibt die Tasten frei, wenn der aktive Wegpunkt wechselt.
## Seit #142 würfelt der Button „Vorschau“ eine Spawner-Vorschau
## (BuildSpawnerPreview) mit dem ungespeicherten Stand der Zeile; sie
## verschwindet bei Änderung, Abwahl, Speichern, Rückgängig und Löschen.

## Gegner im Panel gewählt (Werkzeug „Spawner“).
signal enemy_chosen(enemy_id: String)

const PANEL_SCENE := preload("res://scenes/ui/build/build_spawner_panel.tscn")
## Infofeld, wenn die Vorschau keinen Gegner zeigt (#142).
const NO_PREVIEW_ENEMIES := "Vorschau: keine Gegner in der Gruppe."

var build_mode: BuildMode = null

var _panel: BuildSpawnerPanel = null
## Spawner-Vorschau (#142), Kind von BuildMode.
var _preview: BuildSpawnerPreview = null
var _area: EnemySpawnArea = null
## Werkzeug „Spawner“ aktiv (#139).
var _create_mode := false


func _init() -> void:
	name = "SpawnerEditor"
	process_mode = Node.PROCESS_MODE_ALWAYS


## Panel anlegen (in der Ebene der Werkzeugleiste) und Signale verbinden.
func setup(mode: BuildMode) -> void:
	build_mode = mode
	_panel = PANEL_SCENE.instantiate()
	_panel.visible = false
	mode.get_canvas_layer().add_child(_panel)
	mode.selection_changed.connect(_on_selection_changed)
	mode.active_changed.connect(func(_active: bool) -> void: _on_selection_changed(mode.get_selected()))
	mode.row_applied.connect(func(table: String, key: String) -> void:
		if _area != null and table == BuildMode.SPAWN_TABLE and key == String(_area.spawn_group):
			refresh())
	mode.property_applied.connect(func(_zone: String, _node: String, property: String) -> void:
		if _area == null:
			return
		if property == "route_modus":
			refresh()
		else:
			_panel.set_radius(_area.radius))
	mode.route_applied.connect(func(_zone: String, _node: String) -> void:
		if _area != null:
			refresh())
	mode.check_changed.connect(_update_check)
	mode.saved.connect(func(_report: Dictionary) -> void:
		if _area != null:
			refresh())
	_panel.cell_committed.connect(_on_cell_committed)
	_panel.radius_committed.connect(_on_radius_committed)
	_panel.route_mode_committed.connect(_on_route_mode_committed)
	_panel.route_order_requested.connect(_on_route_order_requested)
	_panel.route_remove_requested.connect(_on_route_remove_requested)
	for tool in mode.get_tools():
		_watch_tool(tool)
	mode.tool_registered.connect(_watch_tool)
	mode.active_tool_changed.connect(func(_tool: BuildTool) -> void: _update_route_edit())
	_panel.input_errors_changed.connect(func(count: int) -> void: mode.set_input_errors(count))
	_panel.enemy_chosen.connect(func(enemy_id: String) -> void: enemy_chosen.emit(enemy_id))
	# Spawner-Vorschau (#142): verschwindet bei jedem Schritt im Verlauf
	# (Änderung, Verschieben, Rückgängig, Wiederholen, Löschen), beim
	# Speichern und beim Ende des Bau-Modus; Abwahl in _on_selection_changed.
	_preview = BuildSpawnerPreview.new()
	_preview.settings = mode.settings
	mode.add_child(_preview)
	_panel.preview_requested.connect(show_preview)
	mode.history.changed.connect(clear_preview)
	mode.saved.connect(func(_report: Dictionary) -> void: clear_preview())
	mode.active_changed.connect(func(active: bool) -> void:
		if not active:
			clear_preview())


## Vorschau des ausgewählten Spawnbereichs mit dem ungespeicherten Stand
## würfeln (#142, Button „Vorschau“; jeder Aufruf würfelt neu). Ohne
## gültige Gegner steht NO_PREVIEW_ENEMIES im Infofeld. Gibt die Anzahl
## der Kapseln zurück.
func show_preview() -> int:
	if not is_instance_valid(_area) or not can_preview():
		return 0
	var count := _preview.show_for(_area, _preview_values())
	_panel.set_preview_info(true, _preview.get_rare_line())
	if count == 0:
		build_mode.show_notice(NO_PREVIEW_ENEMIES)
	return count


## Vorschau ausblenden (#142).
func clear_preview() -> void:
	if _preview == null:
		return
	_preview.clear()
	_panel.set_preview_info(false)


func get_preview() -> BuildSpawnerPreview:
	return _preview


## Lässt sich die Vorschau würfeln? Keine ungültige Eingabe im Panel, kein
## Prüffehler in der Zeile und die Zellen lassen sich umwandeln.
func can_preview() -> bool:
	if not is_instance_valid(_area) or _panel.get_input_error_count() > 0:
		return false
	if not build_mode.get_row_check_errors(BuildMode.SPAWN_TABLE, String(_area.spawn_group)).is_empty():
		return false
	return not _preview_values().is_empty()


## Spaltenwerte der Spawngruppe im ungespeicherten Stand ({} bei Fehlern).
func _preview_values() -> Dictionary:
	var schema := build_mode.table_saver.load_schema(BuildMode.SPAWN_TABLE)
	var cells := build_mode.current_row_cells(BuildMode.SPAWN_TABLE, String(_area.spawn_group))
	return SpawnRoll.values_from_cells(schema, cells)["values"]


func get_panel() -> BuildSpawnerPanel:
	return _panel


## Werkzeug „Spawner“ an/aus (#139): Gegner-Auswahl mit enemy_id und der
## Bedienzeile hint oben im Panel; das Panel bleibt dann auch ohne Auswahl
## sichtbar.
func set_create_mode(on: bool, enemy_id := "", hint := "") -> void:
	_create_mode = on
	_panel.set_create_mode(on, enemy_id, hint)
	_update_visibility()


func is_create_mode() -> bool:
	return _create_mode


## Spawnbereich, den das Panel zeigt, oder null.
func get_area() -> EnemySpawnArea:
	return _area if is_instance_valid(_area) else null


## Panel mit dem aktuellen Stand neu füllen.
func refresh() -> void:
	if not is_instance_valid(_area):
		return
	var key := String(_area.spawn_group)
	var zone := BuildSelection.zone_of(_area)
	var schema := build_mode.table_saver.load_schema(BuildMode.SPAWN_TABLE)
	var users := 0
	for node in get_tree().get_nodes_in_group(EnemySpawnArea.GROUP):
		if String((node as EnemySpawnArea).spawn_group) == key:
			users += 1
	_panel.show_spawner({"area": "%s · %s" % [BuildSelection.node_path_of(_area),
			zone.get_display_name() if zone != null else "–"],
			"group": key, "users": maxi(users, 1), "schema": schema,
			"cells": build_mode.current_row_cells(BuildMode.SPAWN_TABLE, key),
			"radius": _area.radius,
			"fixed_points": 0 if BuildSelection.has_radius_handle(_area) or _area.has_route() 					else maxi(1, _area.get_fixed_points().size()),
			"route_points": _area.get_route_points().size(),
			"route_mode": BuildSelection.route_mode_text(_area),
			"route_mode_value": int(_area.route_modus),
			"route_incomplete": BuildSelection.route_markers(_area).size() == 1})
	_update_route_edit()
	_update_check()


func _on_selection_changed(node: Node3D) -> void:
	# Mehrfachauswahl (#156): Panel aus, auch wenn der Anker ein Spawner ist.
	var area := node as EnemySpawnArea if not build_mode.is_multi_selected() else null
	if area != _area or not build_mode.is_active():
		# Abwahl oder anderer Bereich: Vorschau weg (#142).
		clear_preview()
	if area == null or not build_mode.is_active():
		_area = null
		_update_visibility()
		# Nicht übernommene Eingaben verfallen mit dem Panel.
		build_mode.set_input_errors(0)
		return
	if area == _area and _panel.visible and _panel.is_spawner_visible():
		return
	_area = area
	_update_visibility()
	refresh()


## Panel sichtbar, solange ein Spawnbereich ausgewählt oder das Werkzeug
## „Spawner“ aktiv ist; der Teil mit den Werten nur mit Auswahl.
func _update_visibility() -> void:
	var active := build_mode != null and build_mode.is_active()
	var has_area := is_instance_valid(_area)
	_panel.set_spawner_visible(has_area)
	_panel.visible = active and (has_area or _create_mode)


func _on_cell_committed(column_name: String, text: String) -> void:
	if _area == null:
		return
	build_mode.commit_row(BuildMode.SPAWN_TABLE, String(_area.spawn_group), {column_name: text})


func _on_radius_committed(value: float) -> void:
	if _area == null:
		return
	build_mode.commit_property(_area, "radius", _area.radius, value)


func _on_route_mode_committed(value: int) -> void:
	if _area == null:
		return
	build_mode.commit_property(_area, "route_modus", int(_area.route_modus), value)


## Werkzeug „Route“ (#151): Wechsel des aktiven Wegpunkts gibt die Tasten frei.
func _watch_tool(tool: BuildTool) -> void:
	if tool is BuildRouteTool:
		(tool as BuildRouteTool).active_point_changed.connect(func(_index: int) -> void: _update_route_edit())


func _route_tool() -> BuildRouteTool:
	return build_mode.get_active_tool() as BuildRouteTool if build_mode != null else null


## Zeile „Früher · Später · Route entfernen“ nachführen (#151).
func _update_route_edit() -> void:
	if not is_instance_valid(_area):
		return
	var tool := _route_tool()
	_panel.set_route_edit(BuildSelection.route_markers(_area).size(),
			tool != null and tool.get_area() == _area and tool.can_move_active(-1),
			tool != null and tool.get_area() == _area and tool.can_move_active(1))


func _on_route_order_requested(delta: int) -> void:
	var tool := _route_tool()
	if _area == null or tool == null or tool.get_area() != _area:
		return
	tool.move_active(delta)
	_update_route_edit()


func _on_route_remove_requested() -> void:
	if _area == null:
		return
	build_mode.remove_route(_area)


## Prüfergebnis der Zeile ins Panel (rote Felder, Prüfzeile).
func _update_check() -> void:
	if not is_instance_valid(_area) or not _panel.visible:
		return
	var key := String(_area.spawn_group)
	_panel.set_check(build_mode.get_row_check_errors(BuildMode.SPAWN_TABLE, key), build_mode.get_check_lines())
	_panel.set_preview_enabled(can_preview())
