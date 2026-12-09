class_name TableChoiceField
extends TableField
## Auswahlliste (Ticket #107) für Auswahl- und Verweis-Spalten: erlaubte
## Werte bzw. IDs der Zieltabelle (z. B. Gegner, Beutetabellen), bei nicht
## pflichtigen Spalten zuerst „–“ (leer). Ein Wert, den es nicht (mehr)
## gibt, erscheint als „id (fehlt)“. Wählen übernimmt sofort.

const MISSING_SUFFIX := " (fehlt)"

var _option: OptionButton = null
var _options: Array = []


func setup(for_column: ColumnSchema, options: Array) -> void:
	_options = options
	super(for_column, options)


func _build_input() -> void:
	_option = OptionButton.new()
	_option.name = "Option"
	_option.focus_mode = Control.FOCUS_NONE
	_option.tooltip_text = column.description
	_option.fit_to_longest_item = false
	_option.item_selected.connect(func(index: int) -> void: submit(str(_option.get_item_metadata(index))))
	add_child(_option)
	_fill("")


## Einträge neu setzen (#176, z. B. nach einem neuen NPC): [{"id",
## "label"}]. Die Wahl bleibt; ein Wert, den es nicht mehr gibt, steht als
## „id (fehlt)“ in der Liste.
func set_options(options: Array) -> void:
	_options = options
	_fill(get_text())


## Eintrag mit dieser ID wählen und übernehmen (Tests, Tour).
func choose(id: String) -> bool:
	return submit(id)


func get_option_button() -> OptionButton:
	return _option


## IDs der Einträge in Anzeigereihenfolge ("" = „–“).
func get_ids() -> PackedStringArray:
	var result := PackedStringArray()
	for i in _option.item_count:
		result.append(str(_option.get_item_metadata(i)))
	return result


func _show_text(value: String) -> void:
	_fill(value)


func _set_editable(on: bool) -> void:
	_option.disabled = not on


func _fill(selected: String) -> void:
	_option.clear()
	if not column.required:
		_add(NONE_LABEL, "")
	var found := selected == "" and not column.required
	for option: Dictionary in _options:
		_add(option["label"], option["id"])
		found = found or option["id"] == selected
	if not found and selected != "":
		_add(selected + MISSING_SUFFIX, selected)
	for i in _option.item_count:
		if str(_option.get_item_metadata(i)) == selected:
			_option.select(i)
			return
	_option.select(-1)


func _add(label: String, id: String) -> void:
	_option.add_item(label)
	_option.set_item_metadata(_option.item_count - 1, id)
