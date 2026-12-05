class_name GatherDataCheck
extends RefCounted
## Datenprüfung der Sammelobjekte (Ticket #125), aufgerufen von
## DataSet.load_all, sobald alle Tabellen einzeln fehlerfrei sind (wie
## LootDataCheck). Arbeitet direkt auf dem DataSet.
##
## Fehler (der Stand ist ungültig), sammelobjekte.csv:
## - quest, die es in quests.csv nicht gibt
## - gegenstand, den es in gegenstaende.csv nicht gibt
## - anzahl_min größer als anzahl_max
## - Quest ohne Sammelziel (quest_ziele.csv, art sammeln) für den Gegenstand:
##   Das Objekt wäre nie sammelbar.
## Warnungen (der Stand bleibt gültig):
## - gegenstand ist kein Questgegenstand (typ questgegenstand)
##
## Unbekannte Verweise meldet schon die Verweisprüfung der Tabelle; die
## eigene Prüfung hält die Regeln auch für Tests ohne Verweisprüfung an einem
## Ort zusammen.

const TABLE := "sammelobjekte"
const QUEST_TABLE := "quests"
const ITEM_TABLE := "gegenstaende"
const QUEST_ITEM_TYPE := "questgegenstand"


static func check(data_set: DataSet) -> void:
	var file := "%s.csv" % TABLE
	var collect_goals: Dictionary = {}  # "quest|gegenstand" → true
	for goal: TableRow in data_set.get_rows("quest_ziele"):
		if str(goal.get_value("art", "")) == QuestRules.ART_COLLECT:
			collect_goals["%s|%s" % [goal.get_value("quest", ""), goal.get_value("ziel", "")]] = true
	for row: TableRow in data_set.get_rows(TABLE):
		var quest_id := str(row.get_value("quest", ""))
		var item_id := str(row.get_value("gegenstand", ""))
		var min_count := int(row.get_value("anzahl_min", 1))
		var max_count := int(row.get_value("anzahl_max", 1))
		if min_count > max_count:
			data_set.add_error(file, row.line, "anzahl_min",
					"anzahl_min (%d) ist größer als anzahl_max (%d)." % [min_count, max_count])
		var quest_known := data_set.get_row(QUEST_TABLE, quest_id) != null
		if not quest_known:
			data_set.add_error(file, row.line, "quest",
					"Quest ‚%s‘ gibt es nicht (%s.csv)." % [quest_id, QUEST_TABLE])
		var item := data_set.get_row(ITEM_TABLE, item_id)
		if item == null:
			data_set.add_error(file, row.line, "gegenstand",
					"Gegenstand ‚%s‘ gibt es nicht (%s.csv)." % [item_id, ITEM_TABLE])
		elif str(item.get_value("typ", "")) != QUEST_ITEM_TYPE:
			data_set.add_warning(file, row.line, "gegenstand",
					"‚%s‘ ist kein Questgegenstand (typ %s)." % [item_id, QUEST_ITEM_TYPE])
		if quest_known and not collect_goals.has("%s|%s" % [quest_id, item_id]):
			data_set.add_error(file, row.line, "quest",
					"Die Quest ‚%s‘ hat kein Sammelziel für ‚%s‘ (quest_ziele.csv); das Objekt wäre nie sammelbar." % [
					quest_id, item_id])
