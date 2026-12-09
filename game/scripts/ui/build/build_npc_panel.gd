class_name BuildNpcPanel
extends PanelContainer
## NPC-Panel des Bau-Modus (Ticket #164, W6a-1), rechts oben, nur sichtbar,
## solange das Werkzeug „NPCs“ gewählt ist. Werkzeug, kein Teil des
## Spiel-Interfaces (UI-Styleguide, „Bau-Modus: Werkzeug „NPCs““). Reine
## Anzeige: das Werkzeug (BuildNpcTool) setzt Auswahl und Bedienzeile, die
## Wahl geht als Signal zurück.
##
## Aufbau (ButtonList): Titel „NPCs“ (Subtitle), Auswahlliste „NPC *“
## (Feld-Baustein TableChoiceField, Verweis auf npcs.csv, Pflicht; Einträge
## „Marta Kesselbach (haendlerin)“, nach ID sortiert) und die Bedienzeile
## (SmallHintText). Anlegen und Bearbeiten von NPC-Einträgen folgt mit #176.

## NPC gewählt (auch erneut derselbe: Setzen wieder an).
signal npc_chosen(npc_id: String)

## Spalte der Auswahlliste.
const NPC_COLUMN := "NPC"

var _npc_field: TableChoiceField = null


func _ready() -> void:
	add_to_group(&"blocks_game_input")
	var npc := ColumnSchema.new()
	npc.name = NPC_COLUMN
	npc.type = ColumnSchema.Type.REF
	npc.ref_table = "npcs"
	npc.ref_label = "NPC"
	npc.required = true
	npc.description = "NPC aus npcs.csv, der gesetzt wird. Name, Aussehen und Rollen kommen aus den Tabellen und gelten für alle Punkte mit diesem NPC."
	_npc_field = TableField.create(npc) as TableChoiceField
	%NpcBox.add_child(_npc_field)
	# Auch ein erneuter Klick auf denselben Eintrag zählt (Setzen wieder an).
	_npc_field.get_option_button().get_popup().index_pressed.connect(func(index: int) -> void:
		var ids := _npc_field.get_ids()
		if index >= 0 and index < ids.size():
			npc_chosen.emit(ids[index]))
	_npc_field.committed.connect(func(_column: String, text: String) -> void: npc_chosen.emit(text))


## Gewählten NPC und Bedienzeile zeigen.
func show_for(npc_id: String, hint: String) -> void:
	_npc_field.set_text(npc_id)
	%ControlsHint.text = hint


func get_npc_field() -> TableChoiceField:
	return _npc_field


func get_controls_hint() -> String:
	return %ControlsHint.text
