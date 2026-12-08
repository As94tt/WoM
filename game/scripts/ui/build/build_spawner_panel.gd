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
##
## Seit W3b (#139) zeigt das Panel mit dem Werkzeug „Spawner“ oben die
## Auswahlliste „Gegner“ (alle aus gegner.csv) und die Bedienung zum Setzen
## (set_create_mode); den Teil mit den Werten nur, solange ein Spawnbereich
## ausgewählt ist (set_spawner_visible).
##
## Seit #146 steht bei einer Route unter dem Hinweis die Auswahlliste
## „Laufweise“ (hin und zurück / Rundlauf, Eigenschaft route_modus der
## Szene); bei genau einem Wegpunkt zeigt der Hinweis „Route unvollständig“
## unter dem Radius-Feld.
##
## Seit #151 steht darunter ab einem Wegpunkt eine Zeile (ButtonRow) mit
## „Früher“ und „Später“ (verschieben den aktiven Wegpunkt des Werkzeugs
## „Route“ um eine Stelle; ohne aktiven Wegpunkt bzw. am Rand ausgegraut)
## und „Route entfernen“ (ohne Rückfrage, Strg+Z nimmt zurück).
##
## Seit #142 folgt der Button „Vorschau“ (würfelt bei jedem Klick neu; bei
## Eingabe- oder Prüffehlern der Zeile deaktiviert, set_preview_enabled),
## darunter bei sichtbarer Vorschau die Zeile des Seltenen nach Zeit
## („Selten nach 20–40 min: …“) und ein Hinweis (set_preview_info).

## Gültiger, geänderter Zellwert.
signal cell_committed(column_name: String, text: String)
## Gültiger, geänderter Radius.
signal radius_committed(value: float)
## Anzahl ungültiger (nicht übernommener) Eingaben hat sich geändert.
signal input_errors_changed(count: int)
## Gegner im Werkzeug „Spawner“ gewählt (auch erneut derselbe, #139).
signal enemy_chosen(enemy_id: String)
## Laufweise der Route gewählt (#146, EnemySpawnArea.RouteMode als Zahl).
signal route_mode_committed(mode: int)
## „Früher“ (−1) bzw. „Später“ (+1) gedrückt (#151).
signal route_order_requested(delta: int)
## „Route entfernen“ gedrückt (#151).
signal route_remove_requested
## „Vorschau“ gedrückt (#142).
signal preview_requested

const RADIUS_COLUMN := "radius"
const CHECK_OK := "Prüfung: in Ordnung."
const HINT := "Enter oder Feld verlassen übernimmt · ungültige Eingaben werden rot markiert und nicht übernommen · Strg+Z nimmt zurück"
const FIXED_POINTS_HINT := "Feste Punkte (%d): kein Radius, verschieben verschiebt alle Punkte mit."
## Route (#145): Der Radius wirkt nicht, die Anzahl kommt aus der Tabelle.
const ROUTE_HINT := "Route (%d Wegpunkte, %s): kein Radius, die Gegner beginnen an den Wegpunkten (bei gemeinsamem Angriff alle am ersten); verschieben verschiebt die Route mit."
## Spalte der Auswahlliste im Werkzeug „Spawner“ (#139).
const ENEMY_COLUMN := "Gegner"
## Auswahlliste „Laufweise“ (#146).
const ROUTE_MODE_COLUMN := "Laufweise"
## Tooltips der Routen-Tasten (#151).
const EARLIER_TIP := "Aktiven Wegpunkt eine Stelle früher (Werkzeug „Route“, Wegpunkt anklicken)"
const LATER_TIP := "Aktiven Wegpunkt eine Stelle später (Werkzeug „Route“, Wegpunkt anklicken)"
const REMOVE_ROUTE_TIP := "Alle Wegpunkte entfernen; der Bereich ist wieder ein Kreis (Strg+Z nimmt zurück)"
## Spawner-Vorschau (#142).
const PREVIEW_TIP := "Würfelt Gegner und Stufen wie im Spiel; nichts wird gespeichert."
const PREVIEW_DISABLED_TIP := "Erst die Eingabefehler beheben."
const PREVIEW_HINT := "Vorschau zeigt den ungespeicherten Stand · Änderung, Abwahl, Speichern oder Rückgängig blenden sie aus · Höhe nur vom Gelände, im Spiel bis %d m Abweichung möglich"

var _schema: TableSchema = null
var _fields: Dictionary[String, TableField] = {}
var _radius_field: TableTextField = null
var _input_errors := 0
var _enemy_field: TableChoiceField = null
var _route_mode_field: TableChoiceField = null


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
	# Auswahlliste „Gegner“ des Werkzeugs „Spawner“ (#139).
	var enemy := ColumnSchema.new()
	enemy.name = ENEMY_COLUMN
	enemy.type = ColumnSchema.Type.REF
	enemy.ref_table = "gegner"
	enemy.ref_label = "Gegner"
	enemy.required = true
	enemy.description = "Gegner des neuen Spawners (gegner.csv). Die Stufen kommen vom Gebiet; alles Weitere danach unten im Panel."
	_enemy_field = TableField.create(enemy) as TableChoiceField
	%EnemyBox.add_child(_enemy_field)
	# Auch ein erneuter Klick auf denselben Eintrag zählt (Setzen wieder an).
	_enemy_field.get_option_button().get_popup().index_pressed.connect(func(index: int) -> void:
		var ids := _enemy_field.get_ids()
		if index >= 0 and index < ids.size():
			enemy_chosen.emit(ids[index]))
	_enemy_field.committed.connect(func(_column: String, text: String) -> void: enemy_chosen.emit(text))
	# Auswahlliste „Laufweise“ (#146): Werte von EnemySpawnArea.RouteMode.
	var mode := ColumnSchema.new()
	mode.name = ROUTE_MODE_COLUMN
	mode.type = ColumnSchema.Type.CHOICE
	mode.required = true
	mode.choices = PackedStringArray([str(EnemySpawnArea.RouteMode.HIN_UND_ZURUECK), str(EnemySpawnArea.RouteMode.RUNDLAUF)])
	mode.description = "Laufweise der Route (steht in der Gebiets-Szene als route_modus, nicht in der Tabelle): bis zum letzten Wegpunkt und zurück oder vom letzten direkt wieder zum ersten."
	_route_mode_field = TableField.create(mode, [
			{"id": str(EnemySpawnArea.RouteMode.HIN_UND_ZURUECK), "label": "hin und zurück"},
			{"id": str(EnemySpawnArea.RouteMode.RUNDLAUF), "label": "Rundlauf"}]) as TableChoiceField
	%RouteModeBox.add_child(_route_mode_field)
	_route_mode_field.committed.connect(func(_column: String, text: String) -> void:
		route_mode_committed.emit(text.to_int()))
	# Reihenfolge und „Route entfernen“ (#151).
	%EarlierButton.tooltip_text = EARLIER_TIP
	%LaterButton.tooltip_text = LATER_TIP
	%RemoveRouteButton.tooltip_text = REMOVE_ROUTE_TIP
	%EarlierButton.pressed.connect(func() -> void: route_order_requested.emit(-1))
	%LaterButton.pressed.connect(func() -> void: route_order_requested.emit(1))
	%RemoveRouteButton.pressed.connect(func() -> void: route_remove_requested.emit())
	# Vorschau (#142).
	%PreviewButton.tooltip_text = PREVIEW_TIP
	%PreviewButton.pressed.connect(func() -> void: preview_requested.emit())
	%PreviewHint.text = PREVIEW_HINT % roundi(EnemySpawnManager.NAV_SNAP_MAX)


## Spawner anzeigen. info: {"area": Text Bereich, "group": Schlüssel,
## "users": Anzahl Bereiche der Gruppe, "schema": TableSchema, "cells":
## {Spalte: Text} oder {} (Zeile fehlt), "radius": float, "fixed_points":
## Anzahl fester Punkte (0 = Kreis), "route_points": Anzahl Wegpunkte einer
## Route (#145, 0 = keine), "route_mode": „hin und zurück“ bzw. „Rundlauf“,
## seit #146 "route_mode_value": route_modus als Zahl und "route_incomplete":
## genau ein Wegpunkt (noch keine Route)}.
func show_spawner(info: Dictionary) -> void:
	var schema: TableSchema = info.get("schema")
	if schema != _schema:
		_build_fields(schema)
	%AreaLabel.text = "Bereich: %s" % info.get("area", "")
	var users: int = info.get("users", 1)
	%GroupLabel.text = "Gruppe %s · von %d %s genutzt%s" % [info.get("group", ""), users,
			"Bereich" if users == 1 else "Bereichen", " (Werte gelten für alle)" if users > 1 else ""]
	var fixed: int = info.get("fixed_points", 0)
	var route: int = info.get("route_points", 0)
	_radius_field.visible = fixed == 0 and route == 0
	var incomplete: bool = info.get("route_incomplete", false)
	%RadiusHint.visible = fixed > 0 or route > 0 or incomplete
	if route > 0:
		%RadiusHint.text = ROUTE_HINT % [route, info.get("route_mode", "")]
	elif incomplete:
		%RadiusHint.text = BuildSelection.ROUTE_INCOMPLETE
	else:
		%RadiusHint.text = FIXED_POINTS_HINT % fixed
	%RouteModeBox.visible = route > 0
	_route_mode_field.set_text(str(int(info.get("route_mode_value", 0))))
	set_radius(float(info.get("radius", 0.0)))
	var cells: Dictionary = info.get("cells", {})
	var missing := cells.is_empty()
	%Scroll.visible = not missing
	%ValuesTitle.visible = not missing
	%MissingLabel.visible = missing
	%MissingLabel.text = "Gruppe %s fehlt in %s." % [info.get("group", ""),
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


## Zeile „Früher · Später · Route entfernen“ (#151): sichtbar ab einem
## Wegpunkt; Früher/Später nur bedienbar, wenn es geht.
func set_route_edit(points: int, can_earlier: bool, can_later: bool) -> void:
	%RouteEditBox.visible = points > 0
	%EarlierButton.disabled = not can_earlier
	%LaterButton.disabled = not can_later


func is_route_edit_visible() -> bool:
	return %RouteEditBox.visible


func get_earlier_button() -> Button:
	return %EarlierButton


func get_later_button() -> Button:
	return %LaterButton


func get_remove_route_button() -> Button:
	return %RemoveRouteButton


## Button „Vorschau“ (#142) bedienbar bzw. ausgegraut (Eingabe- oder
## Prüffehler); der Tooltip sagt, warum.
func set_preview_enabled(enabled: bool) -> void:
	%PreviewButton.disabled = not enabled
	%PreviewButton.tooltip_text = PREVIEW_TIP if enabled else PREVIEW_DISABLED_TIP


## Zustand der Vorschau (#142): shown = Hinweiszeile zeigen, rare_line =
## Zeile des Seltenen nach Zeit ("" = keine).
func set_preview_info(shown: bool, rare_line := "") -> void:
	%PreviewHint.visible = shown
	%PreviewRareLabel.visible = shown and rare_line != ""
	%PreviewRareLabel.text = rare_line if shown else ""


func get_preview_button() -> Button:
	return %PreviewButton


func get_preview_hint() -> String:
	return %PreviewHint.text if %PreviewHint.visible else ""


func get_preview_rare_text() -> String:
	return %PreviewRareLabel.text if %PreviewRareLabel.visible else ""


## Auswahlliste „Laufweise“ (#146).
func get_route_mode_field() -> TableChoiceField:
	return _route_mode_field


func is_route_mode_visible() -> bool:
	return %RouteModeBox.visible


func get_radius_hint() -> String:
	return %RadiusHint.text if %RadiusHint.visible else ""


## Teil „Gegner wählen und setzen“ zeigen (Werkzeug „Spawner“, #139):
## enemy_id ist der gewählte Gegner, hint die Bedienzeile.
func set_create_mode(on: bool, enemy_id := "", hint := "") -> void:
	%CreateBox.visible = on
	if on:
		_enemy_field.set_text(enemy_id)
		%CreateHint.text = hint


func is_create_mode() -> bool:
	return %CreateBox.visible


## Teil mit Bereich, Radius und Werten zeigen (ein Spawnbereich ist
## ausgewählt).
func set_spawner_visible(on: bool) -> void:
	%SpawnerBox.visible = on


func is_spawner_visible() -> bool:
	return %SpawnerBox.visible


func get_enemy_field() -> TableChoiceField:
	return _enemy_field


func get_create_hint() -> String:
	return %CreateHint.text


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
