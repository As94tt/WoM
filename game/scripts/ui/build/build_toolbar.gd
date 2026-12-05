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

## Ein Werkzeug-Button wurde gewählt.
signal tool_selected(tool_id: StringName)
## „Zurück ins Spiel“ gedrückt.
signal close_requested

const EMPTY_HINT := "Werkzeuge folgen: Objekte, Spawner, Gelände, Daten."

var _tool_group := ButtonGroup.new()
var _tool_buttons: Dictionary[StringName, Button] = {}


func _ready() -> void:
	add_to_group(&"blocks_game_input")
	var key := InputLabels.for_action(BuildMode.TOGGLE_ACTION)
	%TitleLabel.text = "Bau-Modus"
	%CloseButton.text = "Zurück ins Spiel (%s)" % key if key != "" else "Zurück ins Spiel"
	%CloseButton.focus_mode = Control.FOCUS_NONE
	%CloseButton.pressed.connect(close_requested.emit)
	%EmptyHint.text = EMPTY_HINT
	%ControlsLabel.text = controls_text()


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


## Infofeld (Kamera, Werkzeug, später Auswahl).
func set_info(text: String) -> void:
	if %InfoLabel.text != text:
		%InfoLabel.text = text


func get_info() -> String:
	return %InfoLabel.text
