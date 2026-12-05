extends NpcRole
## Rolle „Questgeber“ (Ticket #120, Rollen-ID „questgeber“): bietet Quests an,
## nimmt sie ab und zeigt den Stand über dem Kopf. Keine Parameterspalte: Die
## Quests des NPCs kommen aus quests.csv (Spalten geber und abgabe, über
## Data.quests_von_geber und Data.quests_zu_abgabe).
##
## Alles hier ist lokal und rein lesend: Zeichen, Optionen und Seiten
## entstehen aus dem eigenen, vom Host bestätigten Stand (PlayerQuests,
## Sammelziele aus dem eigenen Inventar). Annehmen und Abgeben schicken nur
## einen Wunsch an den Host (PlayerQuests.request_accept, request_turn_in) und
## schließen den Dialog; das Ergebnis kommt asynchron, Ablehnungen und
## Log-Meldungen zeigt GameWorld. So zeigt der Dialog nie einen veralteten Stand.
##
## Dialog (Refinement #102, Frage 11; #120):
## - Startseite, je Quest in der Reihenfolge von quests.csv: „Neue Quest: …“
##   (verfügbar, nur am Geber), „Abgabe: …“ (erfüllt, nur am Abgabe-NPC),
##   „In Arbeit: …“ (aktiv, nicht erfüllt, nur am Abgabe-NPC). Gesperrte und
##   abgeschlossene Quests erscheinen nicht.
## - Questseite: Name, Text, Ziele, Belohnungen; „Annehmen“, „Zurück“.
## - In-Arbeit-Seite: fortschritt_text (sonst nur Ziele), Ziele; „Zurück“.
## - Abgabeseite: abschluss_text, Belohnungen; „Quest abschließen“ bzw. bei
##   einer Auswahlbelohnung je Gegenstand „Wählen: …“; „Zurück“.

## Seiten dieser Rolle: Vorsilbe + Quest-ID, z. B. &"quest_angebot:wolfsplage".
const PAGE_OFFER := "quest_angebot:"
const PAGE_PROGRESS := "quest_arbeit:"
const PAGE_TURN_IN := "quest_abgabe:"

## Kennungen der Aktionen (NpcOption.key): Aktion|Quest-ID[|Gegenstand].
const ACTION_ACCEPT := "annehmen"
const ACTION_TURN_IN := "abschliessen"

## Symbole der Questoptionen auf der Startseite (vorhandene Grafiken aus dem
## UI-Paket, keine neuen Icons).
const ICON_OFFER := "res://assets/ui/icons/map/quest_available.png"
const ICON_TURN_IN := "res://assets/ui/icons/map/quest_complete.png"

const TEXT_OFFER := "Neue Quest: %s"
const TEXT_TURN_IN := "Abgabe: %s"
const TEXT_PROGRESS := "In Arbeit: %s"
const TEXT_ACCEPT := "Annehmen"
const TEXT_COMPLETE := "Quest abschließen"
const TEXT_CHOOSE := "Wählen: %s"
const TEXT_BACK := "Zurück"
const TEXT_GOALS := "Ziele:"
const TEXT_REWARDS := "Belohnung:"
const TEXT_EXPERIENCE := "%d Erfahrung"
const TEXT_CHOICE := "Eine Belohnung zur Wahl: %s"


func get_cursor() -> StringName:
	return &"talk"


## Zeichen für player: abgebbar (eine erfüllte Quest wird hier abgegeben),
## verfügbar (eine Quest wird hier angeboten), in Arbeit (eine aktive Quest
## wird hier abgegeben). Npc.get_marker wählt das wichtigste.
func get_marker(player: Unit) -> StringName:
	var quests := _quests_of(player)
	if quests == null:
		return MARKER_NONE
	var best := MARKER_NONE
	for entry in _entries(quests):
		var marker: StringName = entry["marker"]
		if int(MARKER_PRIORITY.get(marker, 0)) > int(MARKER_PRIORITY.get(best, 0)):
			best = marker
	return best


func get_page_text(player: Unit, page: StringName) -> String:
	var parts := _parse_page(page)
	if parts.is_empty():
		return ""
	var quests := _quests_of(player)
	var quest_id: StringName = parts[1]
	var row := Data.quest(quest_id)
	if quests == null or row == null:
		return ""
	var blocks: PackedStringArray = [QuestRules.quest_name(quest_id)]
	match parts[0]:
		PAGE_OFFER:
			blocks.append(str(row.get_value("text", "")))
			blocks.append(_goals_text(quests, quest_id))
			blocks.append(_rewards_text(quest_id))
		PAGE_PROGRESS:
			var progress_text := str(row.get_value("fortschritt_text", ""))
			if progress_text != "":
				blocks.append(progress_text)
			blocks.append(_goals_text(quests, quest_id))
		PAGE_TURN_IN:
			blocks.append(str(row.get_value("abschluss_text", "")))
			blocks.append(_rewards_text(quest_id))
	var result: PackedStringArray = []
	for block in blocks:
		if block.strip_edges() != "":
			result.append(block)
	return "\n\n".join(result)


func get_options(player: Unit, page: StringName) -> Array[NpcOption]:
	var result: Array[NpcOption] = []
	var quests := _quests_of(player)
	if quests == null:
		return result
	if page == NpcConversation.START:
		for entry in _entries(quests):
			var quest_name := QuestRules.quest_name(entry["id"])
			match entry["marker"]:
				MARKER_AVAILABLE:
					result.append(NpcOption.create(TEXT_OFFER % quest_name, ICON_OFFER, self,
							StringName(PAGE_OFFER + String(entry["id"]))))
				MARKER_COMPLETE:
					result.append(NpcOption.create(TEXT_TURN_IN % quest_name, ICON_TURN_IN, self,
							StringName(PAGE_TURN_IN + String(entry["id"]))))
				MARKER_PROGRESS:
					result.append(NpcOption.create(TEXT_PROGRESS % quest_name, NpcOption.ICON_TALK, self,
							StringName(PAGE_PROGRESS + String(entry["id"]))))
		return result
	var parts := _parse_page(page)
	if parts.is_empty():
		return result
	var quest_id: StringName = parts[1]
	var status := quests.get_status(quest_id)
	match parts[0]:
		PAGE_OFFER:
			if status == QuestRules.Status.AVAILABLE and _gives(quest_id):
				result.append(NpcOption.create(TEXT_ACCEPT, "", self, &"", _key(ACTION_ACCEPT, quest_id)))
		PAGE_TURN_IN:
			if status == QuestRules.Status.COMPLETE and _takes(quest_id):
				var choices := QuestRules.reward_choices(quest_id)
				if choices.is_empty():
					result.append(NpcOption.create(TEXT_COMPLETE, "", self, &"", _key(ACTION_TURN_IN, quest_id)))
				for item_id in choices:
					result.append(NpcOption.create(TEXT_CHOOSE % ItemInfo.display_name(item_id), "", self, &"",
							_key(ACTION_TURN_IN, quest_id, item_id)))
	result.append(NpcOption.create(TEXT_BACK, "", self, NpcConversation.START))
	return result


## Annehmen bzw. Abgeben als Wunsch an den Host; der Dialog schließt sich.
func on_option(player: Unit, option: NpcOption) -> bool:
	var quests := _quests_of(player)
	var parts := String(option.key).split("|")
	if quests == null or parts.size() < 2:
		return false
	var quest_id := StringName(parts[1])
	match parts[0]:
		ACTION_ACCEPT:
			quests.request_accept(quest_id, get_npc())
			return true
		ACTION_TURN_IN:
			quests.request_turn_in(quest_id, get_npc(), StringName(parts[2]) if parts.size() > 2 else &"")
			return true
	return false


# --- Intern ------------------------------------------------------------------

## Quests der eigenen Figur, sobald der Stand vom Host bestätigt ist (vorher
## weder Zeichen noch Optionen, damit nichts Falsches erscheint).
func _quests_of(player: Unit) -> PlayerQuests:
	var character := player as PlayerCharacter
	if character == null or not is_instance_valid(character):
		return null
	var quests := character.get_quests()
	return quests if quests != null and quests.is_confirmed() else null


## Quests dieses NPCs mit ihrem Zeichen für den eigenen Stand, in der
## Reihenfolge von quests.csv: [{"id", "marker"}]. Gesperrte und
## abgeschlossene Quests fehlen; eine angenommene Quest erscheint nur beim
## Abgabe-NPC.
func _entries(quests: PlayerQuests) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for row: TableRow in Data.quests():
		var quest_id := StringName(row.id())
		var marker := MARKER_NONE
		match quests.get_status(quest_id):
			QuestRules.Status.AVAILABLE:
				if _gives(quest_id):
					marker = MARKER_AVAILABLE
			QuestRules.Status.COMPLETE:
				if _takes(quest_id):
					marker = MARKER_COMPLETE
			QuestRules.Status.ACTIVE:
				if _takes(quest_id):
					marker = MARKER_PROGRESS
		if marker != MARKER_NONE:
			result.append({"id": quest_id, "marker": marker})
	return result


## Vergibt dieser NPC die Quest?
func _gives(quest_id: StringName) -> bool:
	var row := Data.quest(quest_id)
	return row != null and StringName(str(row.get_value("geber", ""))) == npc_id


## Wird die Quest bei diesem NPC abgegeben (Spalte abgabe, leer = Geber)?
func _takes(quest_id: StringName) -> bool:
	var row := Data.quest(quest_id)
	if row == null:
		return false
	var target := str(row.get_value("abgabe", ""))
	if target == "":
		target = str(row.get_value("geber", ""))
	return StringName(target) == npc_id


## [Vorsilbe, Quest-ID] einer Seite dieser Rolle, sonst leer.
func _parse_page(page: StringName) -> Array:
	var text := String(page)
	for prefix in [PAGE_OFFER, PAGE_PROGRESS, PAGE_TURN_IN]:
		if text.begins_with(prefix) and text.length() > prefix.length():
			return [prefix, StringName(text.substr(prefix.length()))]
	return []


static func _key(action: String, quest_id: StringName, item_id: StringName = &"") -> StringName:
	var key := "%s|%s" % [action, quest_id]
	if item_id != &"":
		key += "|" + String(item_id)
	return StringName(key)


## „Ziele:“ und je Ziel eine Zeile mit dem eigenen Fortschritt.
func _goals_text(quests: PlayerQuests, quest_id: StringName) -> String:
	var lines: PackedStringArray = [TEXT_GOALS]
	var goals := Data.quest_ziele(quest_id)
	for i in goals.size():
		lines.append("– " + QuestRules.goal_text(goals[i], quests.get_progress(quest_id, i)))
	return "\n".join(lines) if lines.size() > 1 else ""


## „Belohnung:“ mit Erfahrung, Geld, festen Gegenständen und der Auswahl.
func _rewards_text(quest_id: StringName) -> String:
	var lines: PackedStringArray = [TEXT_REWARDS]
	var experience := QuestRules.reward_experience(quest_id)
	if experience > 0:
		lines.append("– " + TEXT_EXPERIENCE % experience)
	var money := QuestRules.reward_money(quest_id)
	if money > 0:
		lines.append("– " + ItemInfo.money_text(money))
	for item: Dictionary in QuestRules.reward_items(quest_id, &""):
		var count := int(item["count"])
		var item_name := ItemInfo.display_name(item["id"])
		lines.append("– " + (item_name if count <= 1 else "%s ×%d" % [item_name, count]))
	var choices := QuestRules.reward_choices(quest_id)
	if not choices.is_empty():
		var names: PackedStringArray = []
		for item_id in choices:
			names.append(ItemInfo.display_name(item_id))
		lines.append(TEXT_CHOICE % ", ".join(names))
	return "\n".join(lines) if lines.size() > 1 else ""
