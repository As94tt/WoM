class_name TablePairsField
extends TableField
## Werte-Paare mit Verweis (Ticket #107), z. B. „gegner“ = wolf_jung:3|
## grauschnauze:1: je Paar eine Zeile (InlineRow) aus Auswahlliste (ID der
## Zieltabelle), Wert (LineEdit, z. B. Gewicht) und „Entfernen“, darunter
## „Hinzufügen“. Jede Änderung setzt den ganzen Text neu zusammen und prüft
## ihn; ungültig (Wert keine Zahl, doppelte ID, leer bei Pflichtfeld) wird
## rot markiert und nicht übernommen.

const VALUE_WIDTH := 80

var _options: Array = []
var _rows: VBoxContainer = null
var _add_button: Button = null
## Je Zeile [OptionButton, LineEdit, Button].
var _row_controls: Array = []


func setup(for_column: ColumnSchema, options: Array) -> void:
	_options = options
	super(for_column, options)


func _build_input() -> void:
	_rows = VBoxContainer.new()
	_rows.name = "Pairs"
	_rows.theme_type_variation = &"ButtonList"
	add_child(_rows)
	_add_button = Button.new()
	_add_button.name = "AddButton"
	_add_button.text = "Hinzufügen"
	_add_button.focus_mode = Control.FOCUS_NONE
	_add_button.pressed.connect(add_pair)
	add_child(_add_button)


## Anzahl der Paar-Zeilen.
func get_pair_count() -> int:
	return _row_controls.size()


## Paar-Zeile index: ID wählen (Tests, Tour).
func set_pair_id(index: int, id: String) -> bool:
	var option: OptionButton = _row_controls[index][0]
	for i in option.item_count:
		if str(option.get_item_metadata(i)) == id:
			option.select(i)
	return _submit_rows()


## Paar-Zeile index: Wert eintippen (Tests, Tour).
func set_pair_value(index: int, text: String) -> bool:
	(_row_controls[index][1] as LineEdit).text = text
	return _submit_rows()


func get_value_edit(index: int) -> LineEdit:
	return _row_controls[index][1]


## Neue Zeile mit der ersten noch nicht genutzten ID und Wert 1.
func add_pair() -> bool:
	var used := {}
	for controls: Array in _row_controls:
		used[_id_of(controls[0])] = true
	var id := ""
	for option: Dictionary in _options:
		if not used.has(option["id"]):
			id = option["id"]
			break
	_add_row(id, "1")
	return _submit_rows()


## Zeile index entfernen.
func remove_pair(index: int) -> bool:
	var row := (_row_controls[index][0] as Control).get_parent()
	_rows.remove_child(row)
	row.queue_free()
	_row_controls.remove_at(index)
	return _submit_rows()


func _show_text(value: String) -> void:
	# Gleicher Inhalt: Zeilen stehen lassen (sonst verschwände das Feld, in
	# dem gerade getippt wurde).
	if not _row_controls.is_empty() and TableTextPatcher.normalize(column, _rows_text())[0] == value:
		return
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	_row_controls.clear()
	for part in value.split(TableReader.LIST_SEPARATOR, false):
		var sep := part.find(TableReader.PAIR_SEPARATOR)
		if sep <= 0:
			continue
		_add_row(part.substr(0, sep).strip_edges(), part.substr(sep + 1).strip_edges())


## Rot sind die Werte, die für sich ungültig sind; liegt der Fehler in der
## Kombination (z. B. doppelte ID), alle.
func _set_invalid(on: bool) -> void:
	var bad: Array[bool] = []
	var any := false
	for controls: Array in _row_controls:
		var single := TableTextPatcher.normalize(column, "%s%s%s" % [_id_of(controls[0]),
				TableReader.PAIR_SEPARATOR, (controls[1] as LineEdit).text])
		bad.append(single[1] != "")
		any = any or single[1] != ""
	for i in _row_controls.size():
		TableField.mark_line_edit(_row_controls[i][1], on and (bad[i] or not any))


func _set_editable(on: bool) -> void:
	_add_button.disabled = not on
	for controls: Array in _row_controls:
		(controls[0] as OptionButton).disabled = not on
		(controls[1] as LineEdit).editable = on
		(controls[2] as Button).disabled = not on


func _add_row(id: String, value: String) -> void:
	var row := HBoxContainer.new()
	row.theme_type_variation = &"InlineRow"
	var option := OptionButton.new()
	option.focus_mode = Control.FOCUS_NONE
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	option.fit_to_longest_item = false
	option.clip_text = true
	var found := false
	for entry: Dictionary in _options:
		option.add_item(entry["label"])
		option.set_item_metadata(option.item_count - 1, entry["id"])
		if entry["id"] == id:
			option.select(option.item_count - 1)
			found = true
	if not found and id != "":
		option.add_item(id + TableChoiceField.MISSING_SUFFIX)
		option.set_item_metadata(option.item_count - 1, id)
		option.select(option.item_count - 1)
	var edit := LineEdit.new()
	edit.text = value
	edit.custom_minimum_size.x = VALUE_WIDTH
	edit.select_all_on_focus = true
	var remove := Button.new()
	remove.text = "Entfernen"
	remove.focus_mode = Control.FOCUS_NONE
	row.add_child(option)
	row.add_child(edit)
	row.add_child(remove)
	_rows.add_child(row)
	var controls := [option, edit, remove]
	_row_controls.append(controls)
	option.item_selected.connect(func(_index: int) -> void: _submit_rows())
	edit.text_submitted.connect(func(_text: String) -> void:
		_submit_rows()
		edit.release_focus())
	edit.focus_exited.connect(func() -> void: _submit_rows())
	remove.pressed.connect(func() -> void: remove_pair(_row_controls.find(controls)))


func _rows_text() -> String:
	var parts := PackedStringArray()
	for controls: Array in _row_controls:
		parts.append("%s%s%s" % [_id_of(controls[0]), TableReader.PAIR_SEPARATOR, (controls[1] as LineEdit).text.strip_edges()])
	return TableReader.LIST_SEPARATOR.join(parts)


func _submit_rows() -> bool:
	var text := _rows_text()
	var normalized := TableTextPatcher.normalize(column, text)
	if normalized[1] != "":
		_set_input_error(String(normalized[1]))
		return false
	_set_input_error("")
	if normalized[0] != _text:
		_text = normalized[0]
		committed.emit(column.name, _text)
	return true


static func _id_of(option: OptionButton) -> String:
	return str(option.get_item_metadata(option.selected)) if option.selected >= 0 else ""
