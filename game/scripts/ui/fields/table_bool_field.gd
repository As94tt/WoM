class_name TableBoolField
extends TableField
## Ja/Nein-Feld (Ticket #107): CheckBox „ja“; Umschalten übernimmt sofort.

var _check: CheckBox = null


func _build_input() -> void:
	_check = CheckBox.new()
	_check.name = "Check"
	_check.text = "ja"
	_check.focus_mode = Control.FOCUS_NONE
	_check.tooltip_text = column.description
	_check.toggled.connect(func(on: bool) -> void:
		submit(TableReader.TRUE_WORDS[0] if on else TableReader.FALSE_WORDS[0]))
	add_child(_check)


func get_check_box() -> CheckBox:
	return _check


func _show_text(value: String) -> void:
	var parsed := TableTextPatcher.parse_cell(column, value)
	_check.set_pressed_no_signal(parsed[1] == "" and bool(parsed[0]))


func _set_editable(on: bool) -> void:
	_check.disabled = not on
