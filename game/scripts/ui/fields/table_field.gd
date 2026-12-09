class_name TableField
extends VBoxContainer
## Eingabefeld für eine Spalte einer Datentabelle (Ticket #107, W3a),
## gebaut aus dem Schema (ColumnSchema). Allgemeiner Baustein: das
## Spawner-Panel des Bau-Modus nutzt ihn, der Daten-Editor (W5b) soll ihn
## wiederverwenden. create() wählt die passende Art:
## - Zahl, Text, ID, Farbe: TableTextField (LineEdit),
## - Liste: seit #176 TableLinesField (TextEdit, ein Eintrag pro Zeile,
##   z. B. die Begrüßungen in npcs.csv),
## - Ja/Nein: TableBoolField (CheckBox),
## - Auswahl und Verweis: TableChoiceField (OptionButton mit den IDs aus den
##   Daten bzw. den erlaubten Werten),
## - Werte-Paare: TablePairsField (je Paar Auswahlliste + Wert, z. B.
##   „Gegner + Gewicht“).
##
## Aufbau (nur Theme-Typen, keine Farben im Code): Spaltenname als
## SmallLabel (Tooltip = Beschreibung aus dem Schema), darunter die Eingabe,
## darunter eine Fehlerzeile (ErrorText, nur bei Fehler sichtbar).
##
## Eingaben werden mit den Regeln des Tabellen-Lesers geprüft
## (TableTextPatcher.normalize: Typ, Pflichtfeld, Bereich, Schreibweise).
## Ungültig: Feld rot (Theme-Variante InvalidLineEdit), Fehlerzeile mit dem
## Grund, der Wert wird NICHT übernommen (kein committed). Gültig: der Text
## in Tabellen-Schreibweise wird übernommen (committed). Fehler der
## Gesamtprüfung (z. B. stufe_min größer als stufe_max) zeigt
## set_check_error an derselben Stelle, ohne den Wert zu verwerfen.

## Gültiger, geänderter Wert (Text in Tabellen-Schreibweise).
signal committed(column_name: String, text: String)
## Eingabefehler kam hinzu oder ist weg.
signal input_error_changed(field: TableField)

const INVALID_VARIATION := &"InvalidLineEdit"
## Eintrag „keiner“ in Auswahllisten nicht-pflichtiger Spalten.
const NONE_LABEL := "–"

var column: ColumnSchema = null

var _text := ""
var _input_error := ""
var _check_error := ""
var _label: Label = null
var _error_label: Label = null


## Feld für column (Art nach Schema). options: [{"id", "label"}] für
## Auswahllisten; leer = options_for(column).
static func create(for_column: ColumnSchema, options: Array = []) -> TableField:
	var field: TableField
	match for_column.type:
		ColumnSchema.Type.BOOL:
			field = TableBoolField.new()
		ColumnSchema.Type.CHOICE, ColumnSchema.Type.REF:
			field = TableChoiceField.new()
		ColumnSchema.Type.PAIRS:
			field = TablePairsField.new() if for_column.is_reference() else TableTextField.new()
		ColumnSchema.Type.LIST:
			field = TableLinesField.new()
		_:
			field = TableTextField.new()
	field.setup(for_column, options if not options.is_empty() else options_for(for_column))
	return field


## Auswahlwerte einer Spalte: erlaubte Werte (CHOICE) bzw. die IDs der
## Zieltabelle (Verweis, Schlüssel der Werte-Paare), mit Namen, wo die
## Zieltabelle eine Spalte „name“ hat: [{"id", "label"}], sortiert.
static func options_for(for_column: ColumnSchema) -> Array:
	var result: Array = []
	if for_column.type == ColumnSchema.Type.CHOICE:
		for choice in for_column.choices:
			result.append({"id": choice, "label": choice})
		return result
	if for_column.ref_table == "":
		return result
	var seen: Dictionary = {}
	for row: TableRow in Data.rows(for_column.ref_table):
		var id := str(row.get_value(for_column.ref_column)) if for_column.ref_column != "" else row.id()
		if id == "" or seen.has(id):
			continue
		seen[id] = true
		var name := str(row.get_value("name", ""))
		result.append({"id": id, "label": "%s (%s)" % [name, id] if name != "" and name != id else id})
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["id"] < b["id"])
	return result


func setup(for_column: ColumnSchema, _options: Array) -> void:
	column = for_column
	name = "Field_" + column.name
	theme_type_variation = &"ButtonList"
	_label = Label.new()
	_label.name = "NameLabel"
	_label.theme_type_variation = &"SmallLabel"
	_label.text = column.name + (" *" if column.required else "")
	_label.tooltip_text = column.description
	_label.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_label)
	_build_input()
	_error_label = Label.new()
	_error_label.name = "ErrorLabel"
	_error_label.theme_type_variation = &"ErrorText"
	_error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_error_label.visible = false
	add_child(_error_label)


## Beschriftung über der Eingabe ändern (#179, z. B. „Händler-ID *“ statt
## des Spaltennamens „parameter“).
func set_label_text(text: String) -> void:
	_label.text = text


func get_label_text() -> String:
	return _label.text


## Übernommenen Wert setzen (ohne committed); verwirft eine ungültige
## Eingabe.
func set_text(text: String) -> void:
	_text = text
	_set_input_error("")
	_show_text(text)


## Übernommener Wert (Text in Tabellen-Schreibweise).
func get_text() -> String:
	return _text


func has_input_error() -> bool:
	return _input_error != ""


func get_input_error() -> String:
	return _input_error


## Fehler der Gesamtprüfung anzeigen ("" = keiner); der Wert bleibt.
func set_check_error(message: String) -> void:
	_check_error = message
	_update_error()


func get_check_error() -> String:
	return _check_error


## Fehlerzeile sichtbar und Feld rot?
func is_marked_invalid() -> bool:
	return _error_label.visible


func get_error_text() -> String:
	return _error_label.text if _error_label.visible else ""


func set_editable(on: bool) -> void:
	_set_editable(on)


## Eingabe prüfen und übernehmen; false bei ungültiger Eingabe (rot, nicht
## übernommen).
func submit(text: String) -> bool:
	var normalized := TableTextPatcher.normalize(column, text)
	if normalized[1] != "":
		_set_input_error(String(normalized[1]))
		return false
	_set_input_error("")
	var value: String = normalized[0]
	_show_text(value)
	if value != _text:
		_text = value
		committed.emit(column.name, value)
	return true


# --- Für die Unterarten -------------------------------------------------------

func _build_input() -> void:
	pass


func _show_text(_value: String) -> void:
	pass


## Eingabe rot markieren bzw. normal (Theme-Variante).
func _set_invalid(_on: bool) -> void:
	pass


func _set_editable(_on: bool) -> void:
	pass


func _set_input_error(message: String) -> void:
	var had := _input_error != ""
	_input_error = message
	_update_error()
	if had != (message != ""):
		input_error_changed.emit(self)


func _update_error() -> void:
	var message := _input_error if _input_error != "" else _check_error
	_error_label.text = message
	_error_label.visible = message != ""
	_set_invalid(message != "")


## LineEdit rot bzw. normal.
static func mark_line_edit(edit: LineEdit, invalid: bool) -> void:
	edit.theme_type_variation = INVALID_VARIATION if invalid else &""
