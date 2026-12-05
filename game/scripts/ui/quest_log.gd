class_name QuestLog
extends VBoxContainer
## Inhalt des Questlogs (Taste L, Ticket #121), eingesetzt vom HUD in das
## Fenster „questlog“ (Hud.setup_quests).
##
## Links die aktiven Quests in der Reihenfolge der Annahme (ChoiceButton, die
## gewählte mit „(gewählt)“), rechts Name, Annahmetext, Ziele mit Fortschritt
## und Belohnung der gewählten Quest (Texte wie im Questgeber-Dialog über
## QuestRules.goals_text/rewards_text). Unten „Quest abbrechen“ und „Quests:
## 3 / 10“. Ohne aktive Quest steht „Keine aktiven Quests.“ da.
##
## Rein lokal und nur lesend: zeigt den vom Host bestätigten Stand der eigenen
## Figur (PlayerQuests, Sammelziele aus dem eigenen Inventar). Abbrechen fragt
## über confirm_handler (im Spiel Hud.ask) nach und schickt erst nach der
## Bestätigung den Wunsch an den Host (PlayerQuests.request_abandon); die
## Quest verschwindet erst, wenn der Host den neuen Stand schickt. Ohne
## confirm_handler (Tests) wird nichts abgebrochen.

const TEXT_EMPTY := "Keine aktiven Quests."
const TEXT_CHOSEN := " (gewählt)"
const TEXT_COUNT := "Quests: %d / %d"
const TEXT_ABANDON_TITLE := "Quest abbrechen"
const TEXT_ABANDON_MESSAGE := "„%s“ wirklich abbrechen? Der Fortschritt geht verloren."
const TEXT_ABANDON_CONFIRM := "Quest abbrechen"
const TEXT_ABANDON_CANCEL := "Abbrechen"

## Callable(title, message, confirm_text, cancel_text, on_confirm) für die
## Rückfrage beim Abbrechen; leer = nichts abbrechen.
var confirm_handler: Callable

var _quests: PlayerQuests = null
var _player: PlayerCharacter = null
## Gewählte Quest (bleibt bei Aktualisierung, solange sie aktiv ist).
var _selected: StringName = &""
var _group := ButtonGroup.new()

@onready var _list: VBoxContainer = %QuestList
@onready var _details: VBoxContainer = %Details
@onready var _name_label: Label = %NameLabel
@onready var _text_label: Label = %TextLabel
@onready var _goals_label: Label = %GoalsLabel
@onready var _rewards_label: Label = %RewardsLabel
@onready var _empty_label: Label = %EmptyLabel
@onready var _abandon_button: Button = %AbandonButton
@onready var _count_label: Label = %CountLabel


func _ready() -> void:
	_abandon_button.pressed.connect(press_abandon)
	visibility_changed.connect(_on_visibility_changed)
	refresh()


## Eigene Quests (Hud.setup_quests, sobald die eigene Figur bereit ist).
func setup(quests: PlayerQuests, player: PlayerCharacter = null) -> void:
	if _quests != null and is_instance_valid(_quests) and _quests.quests_changed.is_connected(_on_quests_changed):
		_quests.quests_changed.disconnect(_on_quests_changed)
	_quests = quests
	_player = player
	if _quests != null:
		_quests.quests_changed.connect(_on_quests_changed)
	_selected = &""
	refresh()


# --- Lesen (auch für Tests) --------------------------------------------------

## Aktive Quests, die angezeigt werden (leer, solange der Host den Stand noch
## nicht bestätigt hat).
func get_quest_ids() -> Array[StringName]:
	if _quests == null or not is_instance_valid(_quests) or not _quests.is_confirmed():
		return []
	return _quests.get_active_ids()


func get_selected_id() -> StringName:
	return _selected


## Texte der Listeneinträge, z. B. ["Wolfsplage (gewählt)", "Zähne fürs Dorf"].
func get_list_texts() -> PackedStringArray:
	var result: PackedStringArray = []
	for button in _list_buttons():
		result.append(button.text)
	return result


## Name, Text, Ziele und Belohnung der gewählten Quest als ein Text (Absätze
## getrennt durch Leerzeilen), ohne Quest "".
func get_detail_text() -> String:
	if not _details.visible:
		return ""
	var parts: PackedStringArray = []
	for label: Label in [_name_label, _text_label, _goals_label, _rewards_label]:
		if label.visible and label.text != "":
			parts.append(label.text)
	return "\n\n".join(parts)


func get_goals_text() -> String:
	return _goals_label.text if _details.visible else ""


func get_count_text() -> String:
	return _count_label.text


func is_empty_shown() -> bool:
	return _empty_label.visible


func get_abandon_button() -> Button:
	return _abandon_button


# --- Bedienung ---------------------------------------------------------------

## Wählt eine aktive Quest (wie ein Klick auf ihren Eintrag).
func select(quest_id: StringName) -> void:
	if not get_quest_ids().has(quest_id):
		return
	_selected = quest_id
	refresh()


## „Quest abbrechen“: fragt nach; erst bei Bestätigung geht der Wunsch an den
## Host. Ohne Rückfrage-Handler passiert nichts.
func press_abandon() -> void:
	var quest_id := _selected
	if quest_id == &"" or not get_quest_ids().has(quest_id) or not confirm_handler.is_valid():
		return
	var quests := _quests
	confirm_handler.call(TEXT_ABANDON_TITLE, TEXT_ABANDON_MESSAGE % QuestRules.quest_name(quest_id),
			TEXT_ABANDON_CONFIRM, TEXT_ABANDON_CANCEL, func() -> void:
				if quests != null and is_instance_valid(quests) and quests.is_active(quest_id):
					quests.request_abandon(quest_id))


## Neu zeichnen (beim Öffnen und bei Änderungen, solange sichtbar).
func refresh() -> void:
	if not is_node_ready():
		return
	var ids := get_quest_ids()
	if not ids.has(_selected):
		_selected = ids[0] if not ids.is_empty() else &""
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for quest_id in ids:
		var button := Button.new()
		button.theme_type_variation = &"ChoiceButton"
		button.toggle_mode = true
		button.button_group = _group
		button.focus_mode = Control.FOCUS_NONE
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.text = QuestRules.quest_name(quest_id) + (TEXT_CHOSEN if quest_id == _selected else "")
		button.button_pressed = quest_id == _selected
		button.pressed.connect(select.bind(quest_id))
		_list.add_child(button)
	var has_quest := _selected != &""
	_empty_label.visible = not has_quest
	_details.visible = has_quest
	_abandon_button.disabled = not has_quest
	if has_quest:
		var row := Data.quest(_selected)
		_name_label.text = QuestRules.quest_name(_selected)
		_text_label.text = NpcText.fill(str(row.get_value("text", "")) if row != null else "", _player)
		_text_label.visible = _text_label.text != ""
		_goals_label.text = QuestRules.goals_text(_quests.get_goal_lines(_selected))
		_goals_label.visible = _goals_label.text != ""
		_rewards_label.text = QuestRules.rewards_text(_selected)
		_rewards_label.visible = _rewards_label.text != ""
	_count_label.text = TEXT_COUNT % [ids.size(), QuestRules.max_active()]


func _list_buttons() -> Array[Button]:
	var result: Array[Button] = []
	for child in _list.get_children():
		if child is Button and not child.is_queued_for_deletion():
			result.append(child)
	return result


## Nur neu zeichnen, wenn das Fenster offen ist; sonst beim Öffnen.
func _on_quests_changed() -> void:
	if is_visible_in_tree():
		refresh()


func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		refresh()
