class_name BuildSpawnerPanel
extends PanelContainer
## Spawner-Panel des Bau-Modus (Ticket #107, W3a), am rechten Rand, nur
## sichtbar, solange ein Spawnbereich ausgewählt ist. Werkzeug, kein Teil
## des Spiel-Interfaces (UI-Styleguide, „Bau-Modus: Spawner-Panel“). Reine
## Anzeige: Werte und Prüfergebnisse kommen von BuildSpawnerEditor, Eingaben
## gehen als Signale zurück.
##
## Aufbau (ButtonList): Titel „Spawner“, Bereich („Enemies/Woelfe ·
## Trainingsgelände“), Gruppe („Gruppe training_woelfe · von 1 Bereich
## genutzt“), Radius-Feld (bzw. Hinweis bei festen Punkten), Überschrift
## „Werte (spawngruppen.csv)“, die Felder aus dem Schema der Tabelle
## (TableField.create, ohne die Schlüsselspalte) in einer Bildlaufliste,
## Prüfergebnis und Bedienung. Neue Spalten im Schema erscheinen von selbst.

## Gültiger, geänderter Zellwert.
signal cell_committed(column_name: String, text: String)
## Gültiger, geänderter Radius.
signal radius_committed(value: float)
## Anzahl ungültiger (nicht übernommener) Eingaben hat sich geändert.
signal input_errors_changed(count: int)

const RADIUS_COLUMN := "radius"
const CHECK_OK := "Prüfung: in Ordnung."
const HINT := "Enter oder Feld verlassen übernimmt · ungültige Eingaben werden rot markiert und nicht übernommen · Strg+Z nimmt zurück"
const FIXED_POINTS_HINT := "Feste Punkte (%d): kein Radius, verschieben verschiebt alle Punkte mit."

var _schema: TableSchema = null
var _fields: Dictionary[String, TableField] = {}
var _radius_field: TableTextField = null
var _input_errors := 0


func _ready() -> void:
	add_to_group(&"blocks_game_input")
	%HintLabel.text = HINT
	var radius := ColumnSchema.new()
	radius.name = RADIUS_COLUMN
	radius.type = ColumnSchema.Type.FLOAT
	radius.required = true
	radius.has_min = true
	radius.min_value = BuildMode.EDIT_SETTINGS.radius_min
	radius.has_max = true
	radius.max_value = BuildMode.EDIT_SETTINGS.radius_max
	radius.description = "Radius des Spawnbereichs in Metern (steht in der Gebiets-Szene, nicht in der Tabelle). Auch per Griff am Kreis."
	_radius_field = TableField.create(radius) as TableTextField
	%RadiusBox.add_child(_radius_field)
	_radius_field.committed.connect(func(_column: String, text: String) -> void:
		radius_committed.emit(float(TableTextPatcher.parse_cell(radius, text)[0])))
	_radius_field.input_error_changed.connect(_on_input_error_changed)


## Spawner anzeigen. info: {"area": Text Bereich, "group": Schlüssel,
## "users": Anzahl Bereiche der Gruppe, "schema": TableSchema, "cells":
## {Spalte: Text} oder {} (Zeile fehlt), "radius": float, "fixed_points":
## Anzahl fester Punkte (0 = Kreis)}.
func show_spawner(info: Dictionary) -> void:
	var schema: TableSchema = info.get("schema")
	if schema != _schema:
		_build_fields(schema)
	%AreaLabel.text = "Bereich: %s" % info.get("area", "")
	var users: int = info.get("users", 1)
	%GroupLabel.text = "Gruppe %s · von %d %s genutzt%s" % [info.get("group", ""), users,
			"Bereich" if users == 1 else "Bereichen", " (Werte gelten für alle)" if users > 1 else ""]
	var fixed: int = info.get("fixed_points", 0)
	_radius_field.visible = fixed == 0
	%RadiusHint.visible = fixed > 0
	%RadiusHint.text = FIXED_POINTS_HINT % fixed
	set_radius(float(info.get("radius", 0.0)))
	var cells: Dictionary = info.get("cells", {})
	var missing := cells.is_empty()
	%Scroll.visible = not missing
	%ValuesTitle.visible = not missing
	%MissingLabel.visible = missing
	%MissingLabel.text = "Gruppe %s fehlt in %s (anlegen folgt mit W3b)." % [info.get("group", ""),
			schema.file_name() if schema != null else "der Tabelle"]
	set_cells(cells)
	set_check({}, PackedStringArray())


## Übernommene Werte setzen (verwirft ungültige Eingaben).
func set_cells(cells: Dictionary) -> void:
	for column_name: String in _fields:
		_fields[column_name].set_text(str(cells.get(column_name, "")))
	_count_input_errors()


func set_radius(value: float) -> void:
	_radius_field.set_text(TableTextPatcher.format_float(snappedf(value, 0.01)))
	_count_input_errors()


## Prüfergebnis: errors {Spalte → Meldung} markiert die Felder (Wert bleibt),
## lines erscheinen als Prüfzeile (leer = „in Ordnung“).
func set_check(errors: Dictionary, lines: PackedStringArray) -> void:
	for column_name: String in _fields:
		_fields[column_name].set_check_error(str(errors.get(column_name, "")))
	%CheckLabel.theme_type_variation = &"ErrorText" if not lines.is_empty() else &"SmallLabel"
	%CheckLabel.text = CHECK_OK if lines.is_empty() else "\n".join(lines)


func get_check_text() -> String:
	return %CheckLabel.text


func get_field(column_name: String) -> TableField:
	return _fields.get(column_name)


## Spaltennamen der Felder in Anzeigereihenfolge.
func get_field_names() -> PackedStringArray:
	var result := PackedStringArray()
	for child in %Fields.get_children():
		if child is TableField:
			result.append((child as TableField).column.name)
	return result


func get_radius_field() -> TableTextField:
	return _radius_field


func get_input_error_count() -> int:
	return _input_errors


func get_group_text() -> String:
	return %GroupLabel.text


func _build_fields(schema: TableSchema) -> void:
	_schema = schema
	for child in %Fields.get_children():
		%Fields.remove_child(child)
		child.queue_free()
	_fields.clear()
	if schema == null:
		return
	for column in schema.columns:
		if schema.key_columns.has(column.name):
			continue
		var field := TableField.create(column)
		%Fields.add_child(field)
		_fields[column.name] = field
		field.committed.connect(func(column_name: String, text: String) -> void: cell_committed.emit(column_name, text))
		field.input_error_changed.connect(_on_input_error_changed)


func _on_input_error_changed(_field: TableField) -> void:
	_count_input_errors()


func _count_input_errors() -> void:
	var count := 1 if _radius_field != null and _radius_field.has_input_error() else 0
	for column_name: String in _fields:
		if _fields[column_name].has_input_error():
			count += 1
	if count != _input_errors:
		_input_errors = count
		input_errors_changed.emit(count)
