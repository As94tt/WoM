class_name TableTextField
extends TableField
## Feld mit LineEdit (Ticket #107) für Zahlen, Text, IDs, Listen und Farben.
## Übernommen wird bei Enter und beim Verlassen des Felds.

var _edit: LineEdit = null


func _build_input() -> void:
	_edit = LineEdit.new()
	_edit.name = "Edit"
	_edit.select_all_on_focus = true
	_edit.tooltip_text = column.description
	_edit.text_submitted.connect(func(text: String) -> void:
		submit(text)
		_edit.release_focus())
	_edit.focus_exited.connect(func() -> void: submit(_edit.text))
	add_child(_edit)


## Text eintippen und übernehmen (Tests, Tour).
func enter_text(text: String) -> bool:
	_edit.text = text
	return submit(text)


func get_line_edit() -> LineEdit:
	return _edit


func _show_text(value: String) -> void:
	_edit.text = value


func _set_invalid(on: bool) -> void:
	TableField.mark_line_edit(_edit, on)


func _set_editable(on: bool) -> void:
	_edit.editable = on
