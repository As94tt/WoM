class_name QuestDevSection
extends Node
## Abschnitt „Quests“ im Entwickler-Panel (Ticket #102). Wirkt auf die eigene
## Figur; jede Aktion geht als Wunsch an den Host (PlayerQuests.request_dev),
## der nur als Debug-Build zustimmt. Annehmen und Abgeben gehen hier ohne
## Questgeber (der kommt mit #120), sonst mit denselben Regeln (Stufe,
## Vorgänger, Questlog voll, Ziele erfüllt, Inventar voll).
##
## - Regler „Quest“: wählt eine Quest aus quests.csv; darunter die Infozeilen.
## - Annehmen, Abbrechen, Abgeben (mit der ersten Auswahlbelohnung).
## - Kill-Ziele erfüllen: setzt die Kill-Zähler der gewählten Quest voll.
## - Sammelgegenstände ins Inventar: legt die fehlenden Gegenstände der
##   Sammelziele lokal ins eigene Inventar (wie der Abschnitt „Inventar“).
## - Ziel: Kill zählen: zählt den gewählten Gegner nur für die eigene Figur
##   (echte Kills zählen für alle Berechtigten, QuestService).
## - Alle Quests zurücksetzen: aktive und abgeschlossene vergessen.
## - Infozeilen (unter dem Regler): gewählte Quest mit Status, Zielen und Belohnung, darunter alle
##   aktiven und abgeschlossenen Quests.

const STATUS_TEXT := {
	QuestRules.Status.UNKNOWN: "unbekannt",
	QuestRules.Status.LOCKED: "gesperrt",
	QuestRules.Status.AVAILABLE: "verfügbar",
	QuestRules.Status.ACTIVE: "in Arbeit",
	QuestRules.Status.COMPLETE: "abgebbar",
	QuestRules.Status.DONE: "abgeschlossen",
}

var _world: GameWorld = null
var _choice_label: Label = null
var _slider: HSlider = null
var _info: Label = null
var _index := 0


func setup(panel: DevPanel, world: GameWorld) -> void:
	_world = world
	var section := panel.add_section("Quests")
	_choice_label = panel.add_info(section)
	var count := Data.quests().size()
	_slider = panel.add_slider(section, 0.0, maxf(0.0, count - 1.0), 1.0, 0.0, func(value: float) -> void:
		_index = int(value)
		_update_info())
	_slider.editable = count > 1
	_info = panel.add_info(section)
	panel.add_button(section, "Annehmen", _dev.bind("accept"))
	panel.add_button(section, "Kill-Ziele erfüllen", _dev.bind("fill"))
	panel.add_button(section, "Sammelgegenstände ins Inventar", _add_collect_items)
	panel.add_button(section, "Abgeben (erste Auswahlbelohnung)", _dev.bind("turn_in"))
	panel.add_button(section, "Abbrechen", _dev.bind("abandon"))
	panel.add_button(section, "Ziel: Kill zählen (nur eigene Figur)", _kill_target)
	panel.add_button(section, "Alle Quests zurücksetzen", func() -> void: _request("reset", ""))
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(_update_info)
	add_child(timer)
	_update_info()


func _quest_id() -> StringName:
	var all := Data.quests()
	if all.is_empty():
		return &""
	return StringName(all[clampi(_index, 0, all.size() - 1)].id())


func _quests() -> PlayerQuests:
	var player := _world.get_local_player() if _world != null else null
	return player.get_quests() if player != null else null


func _dev(action: String) -> void:
	if _quest_id() == &"":
		_world.show_error("Es gibt keine Quests in quests.csv.")
		return
	_request(action, String(_quest_id()))


func _request(action: String, value: String) -> void:
	var quests := _quests()
	if quests != null:
		quests.request_dev(action, value)


func _kill_target() -> void:
	var player := _world.get_local_player() if _world != null else null
	var target := player.get_targeting().target if player != null and player.get_targeting() != null else null
	if not target is Enemy:
		_world.show_error("Kein Gegner als Ziel gewählt.")
		return
	_request("kill", str(target.get_path()))


func _add_collect_items() -> void:
	var inventory := _world.get_local_inventory() if _world != null else null
	if inventory == null:
		return
	var items := QuestRules.collect_items(_quest_id())
	if items.is_empty():
		_world.show_error("Die Quest hat kein Sammelziel.")
		return
	for need in items:
		var missing := int(need["count"]) - inventory.count_item(need["id"])
		if missing > 0 and inventory.add_item(need["id"], missing) != Inventory.AddResult.ADDED:
			_world.show_error(Inventory.MSG_FULL)


func _update_info() -> void:
	if _info == null or not _info.is_visible_in_tree():
		return
	var quest_id := _quest_id()
	var quests := _quests()
	if quest_id == &"":
		_choice_label.text = "Quest: keine"
		_info.text = ""
		return
	_choice_label.text = "Quest: %s (%s)" % [QuestRules.quest_name(quest_id), quest_id]
	if quests == null:
		_info.text = "Keine Figur"
		return
	var row := Data.quest(quest_id)
	var lines: PackedStringArray = []
	var status: QuestRules.Status = quests.get_status(quest_id)
	var status_line := "Status: %s" % STATUS_TEXT.get(status, "?")
	if status == QuestRules.Status.LOCKED:
		var level := _world.get_local_player().level
		status_line += " (%s)" % QuestRules.accept_reason(quests.get_state(), quest_id, level, false)
	lines.append(status_line)
	var goals := Data.quest_ziele(quest_id)
	for i in goals.size():
		lines.append("  " + QuestRules.goal_text(goals[i], quests.get_progress(quest_id, i)))
	var rewards: PackedStringArray = []
	if QuestRules.reward_experience(quest_id) > 0:
		rewards.append("%s EP" % StatFormat.grouped(QuestRules.reward_experience(quest_id)))
	if QuestRules.reward_money(quest_id) > 0:
		rewards.append(ItemInfo.money_text(QuestRules.reward_money(quest_id)))
	for item in QuestRules.reward_items(quest_id, &""):
		var count := int(item["count"])
		rewards.append(ItemInfo.display_name(item["id"]) + (" ×%d" % count if count > 1 else ""))
	lines.append("Belohnung: " + (", ".join(rewards) if not rewards.is_empty() else "keine"))
	var choices := QuestRules.reward_choices(quest_id)
	if not choices.is_empty():
		var names: PackedStringArray = []
		for id in choices:
			names.append(ItemInfo.display_name(id))
		lines.append("Auswahl: " + " / ".join(names))
	if row != null and int(row.get_value("mindeststufe", 1)) > 1:
		lines.append("Mindeststufe %d" % int(row.get_value("mindeststufe", 1)))
	var active: PackedStringArray = []
	for id in quests.get_active_ids():
		active.append("%s%s" % [QuestRules.quest_name(id), " (erfüllt)" if quests.is_complete(id) else ""])
	lines.append("Aktiv (%d/%d): %s" % [active.size(), QuestRules.max_active(),
			", ".join(active) if not active.is_empty() else "keine"])
	var done: PackedStringArray = []
	for id in quests.get_done_ids():
		done.append(QuestRules.quest_name(id))
	lines.append("Abgeschlossen: " + (", ".join(done) if not done.is_empty() else "keine"))
	_info.text = "\n".join(lines)
