class_name BuildNpcPanel
extends PanelContainer
## NPC-Panel des Bau-Modus (Ticket #164, W6a-1), rechts oben, nur sichtbar,
## solange das Werkzeug „NPCs“ gewählt ist. Werkzeug, kein Teil des
## Spiel-Interfaces (UI-Styleguide, „Bau-Modus: Werkzeug „NPCs““). Reine
## Anzeige: das Werkzeug (BuildNpcTool) setzt Auswahl, Werte, Prüfergebnis
## und Bedienzeile, Eingaben gehen als Signale zurück.
##
## Aufbau (ButtonList): Titel „NPCs“ (Subtitle), Auswahlliste „NPC *“
## (Feld-Baustein TableChoiceField, Verweis auf npcs.csv, Pflicht; Einträge
## „Marta Kesselbach (haendlerin)“, nach ID sortiert) und die Bedienzeile
## (SmallHintText).
##
## Seit #176 (W6a-2) darunter:
## - Button „Neu …“: öffnet im Panel ein Namensfeld mit „Anlegen“ und
##   „Abbrechen“ (Enter = Anlegen); ein Grund, warum nichts angelegt wurde,
##   steht darunter (ErrorText).
## - Die Felder des gewählten NPC (Feld-Bausteine aus dem Schema von
##   npcs.csv, nur EDIT_COLUMNS): name, titel, gesinnung, farbe, groesse und
##   begruessungen (TableLinesField, eine Begrüßung pro Zeile). Die ID steht
##   nur als Text darüber; modell, reichweite und notiz erscheinen nicht.
##   Fehler der Prüfung stehen am Feld, Fehler ohne Feld darunter.

## NPC gewählt (auch erneut derselbe: Setzen wieder an).
signal npc_chosen(npc_id: String)
## „Anlegen“ mit diesem Namen gedrückt (#176).
signal create_requested(name_text: String)
## Gültiger, geänderter Wert des gewählten NPC (#176).
signal cell_committed(column_name: String, text: String)
## Anzahl ungültiger (nicht übernommener) Eingaben hat sich geändert (#176).
signal input_errors_changed(count: int)

## Spalte der Auswahlliste.
const NPC_COLUMN := "NPC"
## Bearbeitbare Spalten von npcs.csv in Anzeigereihenfolge (#176).
const EDIT_COLUMNS: Array[String] = ["name", "titel", "gesinnung", "farbe", "groesse", "begruessungen"]
const GREETINGS_COLUMN := "begruessungen"
const ID_TEXT := "ID: %s (fest)"
const GREETING_HINT := "Eine Begrüßung pro Zeile, beim Ansprechen wird eine zufällig gewählt · Platzhalter {name} und {klasse} · „|“ nicht erlaubt · Feld verlassen übernimmt"
const CREATE_HINT := "Die ID entsteht aus dem Namen und bleibt danach fest · danach eine Begrüßung eintragen"

var _npc_field: TableChoiceField = null
var _schema: TableSchema = null
var _fields: Dictionary[String, TableField] = {}
var _input_errors := 0
var _npc := ""


func _ready() -> void:
	add_to_group(&"blocks_game_input")
	var npc := ColumnSchema.new()
	npc.name = NPC_COLUMN
	npc.type = ColumnSchema.Type.REF
	npc.ref_table = "npcs"
	npc.ref_label = "NPC"
	npc.required = true
	npc.description = "NPC aus npcs.csv, der gesetzt und unten bearbeitet wird. Name, Aussehen und Rollen kommen aus den Tabellen und gelten für alle Punkte mit diesem NPC."
	_npc_field = TableField.create(npc) as TableChoiceField
	%NpcBox.add_child(_npc_field)
	# Auch ein erneuter Klick auf denselben Eintrag zählt (Setzen wieder an).
	_npc_field.get_option_button().get_popup().index_pressed.connect(func(index: int) -> void:
		var ids := _npc_field.get_ids()
		if index >= 0 and index < ids.size():
			npc_chosen.emit(ids[index]))
	_npc_field.committed.connect(func(_column: String, text: String) -> void: npc_chosen.emit(text))
	# Neu … (#176)
	%NewButton.tooltip_text = "Neuen NPC-Eintrag in npcs.csv anlegen (ungespeichert, Strg+Z nimmt zurück)."
	%NewButton.pressed.connect(open_create)
	%CreateButton.pressed.connect(func() -> void: create_requested.emit(%NameEdit.text))
	%NameEdit.text_submitted.connect(func(text: String) -> void: create_requested.emit(text))
	%CancelButton.pressed.connect(close_create)
	%CreateHint.text = CREATE_HINT
	%GreetingHint.text = GREETING_HINT


## Gewählten NPC und Bedienzeile zeigen.
func show_for(npc_id: String, hint: String) -> void:
	_npc_field.set_text(npc_id)
	%ControlsHint.text = hint


## Einträge der Auswahlliste neu setzen (#176): [{"id", "label"}].
func set_options(options: Array) -> void:
	_npc_field.set_options(options)


## Felder des NPC npc_id mit den Zellen cells ({Spalte: Text}; {} = keiner
## gewählt, die Felder verschwinden) und dem Schema von npcs.csv füllen
## (#176). Nicht übernommene Eingaben verfallen.
func show_npc(npc_id: String, cells: Dictionary, schema: TableSchema) -> void:
	if schema != _schema:
		_build_fields(schema)
	_npc = npc_id
	%EditBox.visible = not cells.is_empty()
	%IdLabel.text = ID_TEXT % npc_id
	for column_name: String in _fields:
		_fields[column_name].set_text(str(cells.get(column_name, "")))
	_count_input_errors()


## Prüfergebnis der Zeile (#176): errors {Spalte → Meldung} markiert die
## Felder (Wert bleibt); Fehler anderer Spalten stehen unter den Feldern.
func set_check(errors: Dictionary) -> void:
	var other := PackedStringArray()
	for column_name: String in errors:
		if not _fields.has(column_name):
			other.append(str(errors[column_name]))
	for column_name: String in _fields:
		_fields[column_name].set_check_error(str(errors.get(column_name, "")))
	%CheckLabel.text = "\n".join(other)
	%CheckLabel.visible = not other.is_empty()


## Namensfeld für einen neuen NPC zeigen (#176).
func open_create() -> void:
	%NewButton.visible = false
	%CreateBox.visible = true
	%NameEdit.text = ""
	show_create_error("")
	if is_inside_tree():
		%NameEdit.grab_focus()


## Namensfeld schließen (#176).
func close_create() -> void:
	%CreateBox.visible = false
	%NewButton.visible = true
	show_create_error("")
	if %NameEdit.has_focus():
		%NameEdit.release_focus()


func is_create_open() -> bool:
	return %CreateBox.visible


## Grund, warum nichts angelegt wurde ("" = keiner).
func show_create_error(message: String) -> void:
	%CreateError.text = message
	%CreateError.visible = message != ""
	TableField.mark_line_edit(%NameEdit, message != "")


func get_create_error() -> String:
	return %CreateError.text if %CreateError.visible else ""


## Fokus ins Feld der Begrüßungen (nach dem Anlegen, #176).
func focus_greetings() -> void:
	var field := _fields.get(GREETINGS_COLUMN) as TableLinesField
	if field != null and field.is_inside_tree():
		field.get_text_edit().grab_focus()


func get_npc_field() -> TableChoiceField:
	return _npc_field


func get_controls_hint() -> String:
	return %ControlsHint.text


func get_field(column_name: String) -> TableField:
	return _fields.get(column_name)


## Spaltennamen der Felder in Anzeigereihenfolge.
func get_field_names() -> PackedStringArray:
	var result := PackedStringArray()
	for child in %Fields.get_children():
		if child is TableField:
			result.append((child as TableField).column.name)
	return result


func is_edit_visible() -> bool:
	return %EditBox.visible


func get_id_text() -> String:
	return %IdLabel.text


func get_check_text() -> String:
	return %CheckLabel.text if %CheckLabel.visible else ""


func get_new_button() -> Button:
	return %NewButton


func get_name_edit() -> LineEdit:
	return %NameEdit


func get_create_button() -> Button:
	return %CreateButton


func get_cancel_button() -> Button:
	return %CancelButton


func get_input_error_count() -> int:
	return _input_errors


func _build_fields(schema: TableSchema) -> void:
	_schema = schema
	for child in %Fields.get_children():
		%Fields.remove_child(child)
		child.queue_free()
	_fields.clear()
	if schema == null:
		return
	for column_name in EDIT_COLUMNS:
		var column := schema.get_column(column_name)
		if column == null:
			continue
		var field := TableField.create(column)
		if field is TableLinesField:
			(field as TableLinesField).item_label = "Begrüßung"
		%Fields.add_child(field)
		_fields[column_name] = field
		field.committed.connect(func(name: String, text: String) -> void: cell_committed.emit(name, text))
		field.input_error_changed.connect(func(_field: TableField) -> void: _count_input_errors())


func _count_input_errors() -> void:
	var count := 0
	for column_name: String in _fields:
		if _fields[column_name].has_input_error():
			count += 1
	if count != _input_errors:
		_input_errors = count
		input_errors_changed.emit(count)
