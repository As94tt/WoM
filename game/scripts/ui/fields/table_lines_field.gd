class_name TableLinesField
extends TableField
## Mehrzeiliges Feld (Ticket #176) für Listenspalten (ColumnSchema.Type.LIST),
## z. B. die Begrüßungen in npcs.csv: ein Eintrag pro Zeile, gespeichert in
## Tabellen-Schreibweise „a|b|c“ (leere Zeilen und Ränder fallen weg).
## Übernommen wird beim Verlassen des Felds; Enter beginnt eine neue Zeile.
##
## Das Zeichen „|“ trennt in der Tabelle die Einträge und ist in einer Zeile
## nicht erlaubt: Das Feld lehnt den Wert dann ab (rot, Fehlerzeile, kein
## committed). Die Bezeichnung eines Eintrags in der Meldung („Begrüßung“)
## setzt der Nutzer des Felds (item_label).
##
## Aussehen nur aus dem Theme: das TextEdit nutzt die Stile des LineEdit
## (Theme-Variante „LineEdit“, ungültig „InvalidLineEdit“), keine eigenen
## Farben; mindestens MIN_LINES Zeilen hoch, wächst mit dem Inhalt.

const PIPE_ERROR := "‚|‘ ist in einer %s nicht erlaubt."
const MIN_LINES := 3
const VALID_VARIATION := &"LineEdit"

## Bezeichnung eines Eintrags für die Fehlermeldung.
var item_label := "Zeile"

var _edit: TextEdit = null


func _build_input() -> void:
	_edit = TextEdit.new()
	_edit.name = "Edit"
	_edit.theme_type_variation = VALID_VARIATION
	_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_edit.scroll_fit_content_height = true
	_edit.tooltip_text = column.description
	_edit.focus_exited.connect(func() -> void: submit(_edit.text))
	_edit.theme_changed.connect(_update_min_height)
	add_child(_edit)
	_update_min_height()


## Zeilen in Tabellen-Schreibweise: [Text, Fehler] (Fehler "" = gültig).
func lines_to_cell(text: String) -> Array:
	var parts := PackedStringArray()
	for line in text.split("\n"):
		var entry := line.strip_edges()
		if entry == "":
			continue
		if entry.contains(TableReader.LIST_SEPARATOR):
			return ["", PIPE_ERROR % item_label]
		parts.append(entry)
	return [TableReader.LIST_SEPARATOR.join(parts), ""]


## Zelltext „a|b“ als Zeilen „a\nb“.
static func cell_to_lines(cell: String) -> String:
	var lines := PackedStringArray()
	for entry in cell.split(TableReader.LIST_SEPARATOR):
		if entry.strip_edges() != "":
			lines.append(entry.strip_edges())
	return "\n".join(lines)


## Zeilen prüfen und übernehmen (text = Feldinhalt, eine Zeile je Eintrag).
func submit(text: String) -> bool:
	var converted := lines_to_cell(text)
	if converted[1] != "":
		_set_input_error(String(converted[1]))
		return false
	return super(String(converted[0]))


## Text eintippen und übernehmen (Tests, Tour).
func enter_text(text: String) -> bool:
	_edit.text = text
	return submit(text)


func get_text_edit() -> TextEdit:
	return _edit


func _show_text(value: String) -> void:
	var lines := cell_to_lines(value)
	if _edit.text != lines:
		_edit.text = lines


func _set_invalid(on: bool) -> void:
	_edit.theme_type_variation = INVALID_VARIATION if on else VALID_VARIATION


func _set_editable(on: bool) -> void:
	_edit.editable = on


func _update_min_height() -> void:
	var style := _edit.get_theme_stylebox(&"normal")
	var margins := style.get_minimum_size().y if style != null else 0.0
	_edit.custom_minimum_size.y = _edit.get_line_height() * MIN_LINES + margins
