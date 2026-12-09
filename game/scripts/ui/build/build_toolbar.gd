class_name BuildToolbar
extends Control
## Werkzeugleiste des Bau-Modus (Ticket #105), oben mittig, nur sichtbar
## solange der Bau-Modus läuft. Werkzeug, kein Teil des Spiel-Interfaces
## (siehe UI-Styleguide, „Bau-Modus“).
##
## Aufbau: Kopfzeile mit Titel, Platz für Befehle (ActionButtons: W1b
## Rückgängig/Wiederholen, W1c Speichern) und „Zurück ins Spiel“; darunter
## die Werkzeug-Buttons (ToolButtons, je angemeldetem BuildTool ein
## ChoiceButton) bzw. solange es keine gibt ein Hinweis; dann das Infofeld
## und eine Zeile mit der Bedienung der Flugkamera.
##
## Die Buttons nehmen keinen Tastaturfokus, damit Pfeiltasten, Leertaste und
## Enter frei für Werkzeuge bleiben.
##
## Seit W2b-1 (#136) steht bei einer Auswahl unter der Auswahlzeile das
## Zahlenfeld (ValueRow): vier LineEdits „X“, „Z“, „Drehung (°)“ und „Größe“.
## Enter oder Feld verlassen übernimmt (value_handler, ein Schritt im
## Verlauf), Esc stellt den alten Wert her und gibt den Fokus an die Welt
## zurück; Ungültiges wird rot markiert (InvalidLineEdit) bzw. beim
## Verlassen verworfen. „Größe“ ist nur bei skalierbaren Objekten bedienbar.

## Ein Werkzeug-Button wurde gewählt.
signal tool_selected(tool_id: StringName)
## „Zurück ins Spiel“ gedrückt.
signal close_requested
## Lage oder Größe der Leiste hat sich geändert (#179: das NPC-Panel hängt
## darunter).
signal layout_changed

const EMPTY_HINT := "Werkzeuge folgen: Objekte, Spawner, Gelände, Daten."
## Zahlenfeld (#136): Felder in Reihenfolge und ihre Tooltips.
const VALUE_FIELDS: Array[StringName] = [&"x", &"z", &"yaw", &"scale"]
const SCALE_TOOLTIP := "Größe (gleichmäßiger Faktor) · Enter oder Feld verlassen übernimmt · Esc: alter Wert"
const VALUE_TOOLTIPS := {
	&"x": "X in Gebietskoordinaten (m) · Enter oder Feld verlassen übernimmt · Esc: alter Wert",
	&"z": "Z in Gebietskoordinaten (m) · Enter oder Feld verlassen übernimmt · Esc: alter Wert",
	&"yaw": "Drehung um die Hochachse (Grad) · Enter oder Feld verlassen übernimmt · Esc: alter Wert",
	&"scale": SCALE_TOOLTIP,
}
const SCALE_LOCKED_TOOLTIP := "Skalieren nur für Objekte unter Buildings und Props."

## Übernimmt einen Wert aus dem Zahlenfeld (#136): func(field: StringName,
## text: String) -> String (Fehlermeldung oder ""). Setzt BuildMode.
var value_handler := Callable()

var _tool_group := ButtonGroup.new()
var _tool_buttons: Dictionary[StringName, Button] = {}
var _edits: Dictionary = {}
## Zuletzt angezeigter Text je Feld (Esc stellt ihn wieder her).
var _shown: Dictionary = {}
var _releasing := false


func _ready() -> void:
	add_to_group(&"blocks_game_input")
	var key := InputLabels.for_action(BuildMode.TOGGLE_ACTION)
	%TitleLabel.text = "Bau-Modus"
	%CloseButton.text = "Zurück ins Spiel (%s)" % key if key != "" else "Zurück ins Spiel"
	%CloseButton.focus_mode = Control.FOCUS_NONE
	%CloseButton.pressed.connect(close_requested.emit)
	%EmptyHint.text = EMPTY_HINT
	%ControlsLabel.text = controls_text()
	_setup_value_fields()
	# Größe und Lage (die Leiste wächst mit dem Infofeld).
	%Panel.item_rect_changed.connect(layout_changed.emit)


## Rechteck der Leiste auf dem Bildschirm (#179), z. B. für Panels, die
## darunter beginnen.
func get_panel_rect() -> Rect2:
	return (%Panel as Control).get_global_rect()


## Bedienzeile der Flugkamera, z. B. „W/A/S/D fliegen · Q/E runter/hoch · …“.
static func controls_text() -> String:
	var keys := func(actions: Array) -> String:
		var parts: PackedStringArray = []
		for action: StringName in actions:
			parts.append(InputLabels.for_action(action))
		return "/".join(parts)
	return " · ".join([
		"%s fliegen" % keys.call([BuildCamera.ACTION_FORWARD, BuildCamera.ACTION_LEFT,
				BuildCamera.ACTION_BACK, BuildCamera.ACTION_RIGHT]),
		"%s runter/hoch" % keys.call([BuildCamera.ACTION_DOWN, BuildCamera.ACTION_UP]),
		"rechte Maustaste: umsehen",
		"Umschalt schnell, Strg langsam",
		"Mausrad: Tempo",
		"%s/%s: zurück" % [InputLabels.for_action(BuildMode.TOGGLE_ACTION),
				InputLabels.for_action(BuildMode.CANCEL_ACTION)],
	])


## Auswahlbutton für ein Werkzeug (ChoiceButton in einer ButtonGroup).
func add_tool_button(tool_id: StringName, title: String) -> Button:
	var button := Button.new()
	button.theme_type_variation = &"ChoiceButton"
	button.text = title
	button.toggle_mode = true
	button.button_group = _tool_group
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(tool_selected.emit.bind(tool_id))
	%ToolButtons.add_child(button)
	_tool_buttons[tool_id] = button
	%EmptyHint.visible = false
	return button


## Gewähltes Werkzeug markieren (ohne tool_selected auszulösen).
func set_active_tool(tool_id: StringName) -> void:
	for id: StringName in _tool_buttons:
		_tool_buttons[id].set_pressed_no_signal(id == tool_id)


func get_tool_button(tool_id: StringName) -> Button:
	return _tool_buttons.get(tool_id)


func has_tools() -> bool:
	return not _tool_buttons.is_empty()


## Befehls-Button in der Kopfzeile (Folgetickets: Rückgängig, Wiederholen,
## Speichern), vor „Zurück ins Spiel“.
func add_action_button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(callback)
	%ActionButtons.add_child(button)
	return button


## Infofeld (Kamera, Werkzeug, Auswahl). Seit #136 in zwei Teilen: text bis
## zur Auswahlzeile, darunter das Zahlenfeld (set_values), darunter details
## (Hinweise, Prüfung, Ungespeichert, Speichern-Ergebnis; leer = ausgeblendet).
func set_info(text: String, details := "") -> void:
	if %InfoLabel.text != text:
		%InfoLabel.text = text
	if %DetailLabel.text != details:
		%DetailLabel.text = details
	%DetailLabel.visible = details != ""


## Sichtbarer Text des Infofelds samt Zahlenfeld-Zeile.
func get_info() -> String:
	var lines := PackedStringArray([%InfoLabel.text])
	if %ValueRow.visible:
		lines.append("X %s · Z %s · Drehung %s° · Größe %s" % [_edits[&"x"].text, _edits[&"z"].text,
				_edits[&"yaw"].text, _edits[&"scale"].text])
	if %DetailLabel.visible:
		lines.append(%DetailLabel.text)
	return "\n".join(lines)


# --- Zahlenfeld (#136) -------------------------------------------------------------

## Werte des ausgewählten Objekts als Text ({"x", "z", "yaw", "scale"}, wie
## BuildSelection.value_texts); {} blendet das Zahlenfeld aus. Ein Feld mit
## Fokus behält, was gerade getippt wird. scale_editable: Feld „Größe“
## bedienbar (sonst ausgegraut).
func set_values(texts: Dictionary, scale_editable: bool) -> void:
	%ValueRow.visible = not texts.is_empty()
	if texts.is_empty():
		for field: StringName in _edits:
			if _edits[field].has_focus():
				_edits[field].release_focus()
		_shown.clear()
		return
	for field: StringName in VALUE_FIELDS:
		var edit: LineEdit = _edits[field]
		var text := String(texts.get(String(field), ""))
		_shown[field] = text
		if not edit.has_focus() and edit.text != text:
			edit.text = text
			TableField.mark_line_edit(edit, false)
	var scale_edit: LineEdit = _edits[&"scale"]
	if scale_edit.editable != scale_editable:
		scale_edit.editable = scale_editable
		scale_edit.focus_mode = Control.FOCUS_ALL if scale_editable else Control.FOCUS_NONE
		scale_edit.tooltip_text = SCALE_TOOLTIP if scale_editable else SCALE_LOCKED_TOOLTIP


func get_value_edit(field: StringName) -> LineEdit:
	return _edits.get(field)


func is_value_row_visible() -> bool:
	return %ValueRow.visible


## Wert eintippen und mit Enter übernehmen (Tests, Tour); true = übernommen.
func enter_value(field: StringName, text: String) -> bool:
	var edit: LineEdit = _edits[field]
	edit.grab_focus()
	edit.text = text
	return _submit(field, true)


## Esc im Feld (Tests, Tour): alter Wert zurück, Fokus weg.
func cancel_value(field: StringName) -> void:
	_cancel(field)


func _setup_value_fields() -> void:
	_edits = {&"x": %XEdit, &"z": %ZEdit, &"yaw": %YawEdit, &"scale": %ScaleEdit}
	for field: StringName in VALUE_FIELDS:
		var edit: LineEdit = _edits[field]
		edit.tooltip_text = VALUE_TOOLTIPS[field]
		edit.text_submitted.connect(func(_text: String) -> void: _submit(field, true))
		edit.focus_exited.connect(func() -> void: _on_focus_exited(field))
		edit.gui_input.connect(func(event: InputEvent) -> void: _on_edit_input(field, event))


## Enter bzw. Feld verlassen: an value_handler geben. Unverändert (Text wie
## angezeigt) ist nichts zu tun. Bei Erfolg (oder unverändert) und release
## verliert das Feld den Fokus; bei Fehler bleibt es rot markiert.
func _submit(field: StringName, release: bool) -> bool:
	var edit: LineEdit = _edits[field]
	var error := ""
	if edit.text != String(_shown.get(field, "")) and value_handler.is_valid():
		error = value_handler.call(field, edit.text)
	TableField.mark_line_edit(edit, error != "")
	if error != "":
		return false
	if release and edit.has_focus():
		_releasing = true
		edit.release_focus()
		_releasing = false
	edit.text = String(_shown.get(field, edit.text))
	return true


func _on_focus_exited(field: StringName) -> void:
	if _releasing:
		return
	# Feld verlassen (Klick in die Welt, Tab): übernehmen; Ungültiges verwerfen.
	if not _submit(field, false):
		_cancel(field)


func _cancel(field: StringName) -> void:
	var edit: LineEdit = _edits[field]
	edit.text = String(_shown.get(field, edit.text))
	TableField.mark_line_edit(edit, false)
	if edit.has_focus():
		_releasing = true
		edit.release_focus()
		_releasing = false


## Esc im Feld: alter Wert zurück, Fokus an die Welt (der Bau-Modus bleibt).
func _on_edit_input(field: StringName, event: InputEvent) -> void:
	if event is InputEventKey and event.is_pressed() and not event.is_echo() \
			and (event as InputEventKey).keycode == KEY_ESCAPE:
		_cancel(field)
		_edits[field].accept_event()
