class_name QuestTracker
extends VBoxContainer
## Zielverfolgung am rechten Rand (Ticket #121): unter den eigenen Auren
## (Kind von PlayerAuras in hud.tscn, rückt mit ihnen nach unten), ohne
## Fläche über der Spielwelt. Je aktiver Quest der Name (TrackerTitle) und
## darunter je Ziel eine Zeile (TrackerText, PlayerQuests.get_goal_lines,
## z. B. „Junge Wölfe: 3/6“, erfüllt „Junge Wölfe: 6/6 (erfüllt)“).
##
## Höchstens MAX_QUESTS Quests, die zuletzt angenommenen (in der Reihenfolge
## der Annahme); bei mehr eine Zeile „+2 weitere im Questlog (L)“ (TrackerText).
## Ohne aktive Quest unsichtbar. Kein Fenster, nicht per Taste schaltbar,
## fängt keine Mausklicks ab.
##
## Rein lokal: liest den vom Host bestätigten Stand der eigenen Figur und
## aktualisiert sich bei PlayerQuests.quests_changed (Kill, Inventar,
## Annahme, Abbruch, Abgabe, Stand vom Host).

## Höchstzahl angezeigter Quests (wie BossBarStack.MAX_BARS).
const MAX_QUESTS := 5
const TEXT_MORE := "+%d weitere im %s"
const QUEST_LOG_ACTION := &"toggle_quest_log"
const QUEST_LOG_TITLE := "Questlog"

## Höchstzahl für diese Anzeige (Tests setzen weniger).
var limit := MAX_QUESTS

var _quests: PlayerQuests = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	refresh()


## Eigene Quests (Hud.setup_quests).
func setup(quests: PlayerQuests) -> void:
	if _quests != null and is_instance_valid(_quests) and _quests.quests_changed.is_connected(refresh):
		_quests.quests_changed.disconnect(refresh)
	_quests = quests
	if _quests != null:
		_quests.quests_changed.connect(refresh)
	refresh()


## Aufteilung der aktiven Quests (Reihenfolge der Annahme): [angezeigt,
## Zahl der weiteren]. Angezeigt werden die zuletzt angenommenen.
static func split_ids(ids: Array[StringName], max_count: int) -> Array:
	var shown: Array[StringName] = ids.duplicate()
	var count := maxi(0, max_count)
	if shown.size() > count:
		shown = shown.slice(shown.size() - count)
	return [shown, ids.size() - shown.size()]


## Angezeigte Quests (leer, solange der Host den Stand nicht bestätigt hat).
func get_shown_ids() -> Array[StringName]:
	return split_ids(_active_ids(), limit)[0]


## Alle Zeilen von oben nach unten (Titel, Ziele, Hinweis), für Tests.
func get_lines() -> PackedStringArray:
	var result: PackedStringArray = []
	for child in get_children():
		if child is Label and not child.is_queued_for_deletion():
			result.append((child as Label).text)
		elif child is Container and not child.is_queued_for_deletion():
			for label in child.get_children():
				if label is Label:
					result.append((label as Label).text)
	return result


## Neu zeichnen.
func refresh() -> void:
	if not is_node_ready():
		return
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var split := split_ids(_active_ids(), limit)
	var shown: Array[StringName] = split[0]
	var more: int = split[1]
	for quest_id in shown:
		var block := VBoxContainer.new()
		block.theme_type_variation = &"SlotColumn"
		block.mouse_filter = Control.MOUSE_FILTER_IGNORE
		block.add_child(_label(QuestRules.quest_name(quest_id), &"TrackerTitle"))
		for line in _quests.get_goal_lines(quest_id):
			block.add_child(_label(line, &"TrackerText"))
		add_child(block)
	if more > 0:
		var key := InputLabels.for_action(QUEST_LOG_ACTION)
		var title := "%s (%s)" % [QUEST_LOG_TITLE, key] if key != "" else QUEST_LOG_TITLE
		add_child(_label(TEXT_MORE % [more, title], &"TrackerText"))
	visible = not shown.is_empty()


func _active_ids() -> Array[StringName]:
	if _quests == null or not is_instance_valid(_quests) or not _quests.is_confirmed():
		return []
	return _quests.get_active_ids()


static func _label(text: String, variation: StringName) -> Label:
	var label := Label.new()
	label.theme_type_variation = variation
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
