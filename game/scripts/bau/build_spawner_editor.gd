class_name BuildSpawnerEditor
extends Node
## Spawner bearbeiten im Bau-Modus (Ticket #107, W3a): verbindet die Auswahl
## eines Spawnbereichs (EnemySpawnArea unter Enemies) mit dem Spawner-Panel
## (BuildSpawnerPanel). Ist ein Spawnbereich ausgewählt, zeigt das Panel
## Radius und die Zeile seiner Spawngruppe aus spawngruppen.csv; Eingaben
## werden Schritte im Verlauf (BuildMode.commit_property bzw. commit_row),
## nach Rückgängig/Wiederholen, Speichern und der Prüfung zeigt das Panel
## den neuen Stand. Kind von BuildMode, läuft auch bei pausierter Welt.
## Anlegen, Löschen, Kopieren und Vorschau folgen mit W3b (#139).

const PANEL_SCENE := preload("res://scenes/ui/build/build_spawner_panel.tscn")

var build_mode: BuildMode = null

var _panel: BuildSpawnerPanel = null
var _area: EnemySpawnArea = null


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
	mode.property_applied.connect(func(_zone: String, _node: String, _property: String) -> void:
		if _area != null:
			_panel.set_radius(_area.radius))
	mode.check_changed.connect(_update_check)
	mode.saved.connect(func(_report: Dictionary) -> void:
		if _area != null:
			refresh())
	_panel.cell_committed.connect(_on_cell_committed)
	_panel.radius_committed.connect(_on_radius_committed)
	_panel.input_errors_changed.connect(func(count: int) -> void: mode.set_input_errors(count))


func get_panel() -> BuildSpawnerPanel:
	return _panel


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
			"fixed_points": 0 if BuildSelection.has_radius_handle(_area) else maxi(1, _area.get_fixed_points().size())})
	_update_check()


func _on_selection_changed(node: Node3D) -> void:
	var area := node as EnemySpawnArea
	if area == null or not build_mode.is_active():
		_area = null
		_panel.visible = false
		# Nicht übernommene Eingaben verfallen mit dem Panel.
		build_mode.set_input_errors(0)
		return
	if area == _area and _panel.visible:
		return
	_area = area
	_panel.visible = true
	refresh()


func _on_cell_committed(column_name: String, text: String) -> void:
	if _area == null:
		return
	build_mode.commit_row(BuildMode.SPAWN_TABLE, String(_area.spawn_group), {column_name: text})


func _on_radius_committed(value: float) -> void:
	if _area == null:
		return
	build_mode.commit_property(_area, "radius", _area.radius, value)


## Prüfergebnis der Zeile ins Panel (rote Felder, Prüfzeile).
func _update_check() -> void:
	if _area == null or not _panel.visible:
		return
	var key := String(_area.spawn_group)
	_panel.set_check(build_mode.get_row_check_errors(BuildMode.SPAWN_TABLE, key), build_mode.get_check_lines())
