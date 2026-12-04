class_name QuestDataCheck
extends RefCounted
## Datenprüfung der Quests (Ticket #102), aufgerufen von DataSet.load_all,
## sobald alle Tabellen einzeln fehlerfrei sind (wie NpcDataCheck). Einfache
## Verweise (Geber, Abgabe, Vorgänger, Belohnungen, Quest eines Ziels) prüfen
## schon die Schemas.
##
## Fehler (der Stand ist ungültig):
## - quest_ziele.csv: ziel passt nicht zur art (Gegner, Familie, Gegenstand)
## - Quest ohne Ziel
## - Vorgänger-Schleifen (auch eine Quest, die sich selbst voraussetzt)
## - unbekannte Platzhalter in den Texten (erlaubt {name} und {klasse}, NpcText)
## - derselbe Gegenstand doppelt in der Auswahlbelohnung
## - Geber oder Abgabe-NPC ohne die Rolle „questgeber“ – erst, sobald die Rolle
##   in NpcRoles registriert ist (#120); bis dahin lassen sich Quests nur über
##   das Entwickler-Panel annehmen und es wird nichts geprüft
## Warnungen (der Stand bleibt gültig):
## - Quest ohne Belohnung (keine Erfahrung, kein Geld, keine Gegenstände)

const QUESTS := "quests"
const GOALS := "quest_ziele"
const GIVER_ROLE := &"questgeber"
const TEXT_COLUMNS: PackedStringArray = ["text", "fortschritt_text", "abschluss_text"]

## Art eines Ziels → Tabelle, in der die ID stehen muss.
const GOAL_TABLES := {
	"toeten_gegner": "gegner",
	"toeten_familie": "familien",
	"sammeln": "gegenstaende",
}
## Schlüsselspalte dieser Tabellen.
const GOAL_KEYS := {"gegner": "id", "familien": "familie", "gegenstaende": "id"}
const GOAL_LABELS := {
	"toeten_gegner": "Gegner",
	"toeten_familie": "Familie",
	"sammeln": "Gegenstand",
}


static func check(data_set: DataSet) -> void:
	var known: Dictionary = {}  # Tabelle → {ID: true}
	for table: String in GOAL_KEYS:
		var ids: Dictionary = {}
		for row: TableRow in data_set.get_rows(table):
			ids[str(row.get_value(GOAL_KEYS[table], ""))] = true
		known[table] = ids
	var goal_count: Dictionary = {}  # Quest → Anzahl Ziele
	for row: TableRow in data_set.get_rows(GOALS):
		var quest := str(row.get_value("quest", ""))
		goal_count[quest] = int(goal_count.get(quest, 0)) + 1
		var art := str(row.get_value("art", ""))
		var target := str(row.get_value("ziel", ""))
		var table: String = GOAL_TABLES.get(art, "")
		if table != "" and not (known[table] as Dictionary).has(target):
			data_set.add_error(GOALS + ".csv", row.line, "ziel",
					"%s ‚%s‘ gibt es nicht (%s.csv)." % [GOAL_LABELS[art], target, table])
	var roles_by_npc: Dictionary = {}  # NPC → Array[String] Rollen
	for row: TableRow in data_set.get_rows("npc_rollen"):
		var npc := str(row.get_value("npc", ""))
		if not roles_by_npc.has(npc):
			roles_by_npc[npc] = []
		(roles_by_npc[npc] as Array).append(str(row.get_value("rolle", "")))
	var predecessor: Dictionary = {}  # Quest → [Vorgänger, Zeile]
	for row: TableRow in data_set.get_rows(QUESTS):
		var id := row.id()
		var file := QUESTS + ".csv"
		if int(goal_count.get(id, 0)) == 0:
			data_set.add_error(file, row.line, "id", "Quest ‚%s‘ hat kein Ziel (quest_ziele.csv)." % id)
		for column in TEXT_COLUMNS:
			var unknown := NpcText.unknown_placeholders(str(row.get_value(column, "")))
			if not unknown.is_empty():
				data_set.add_error(file, row.line, column, _placeholder_message(unknown))
		var choices: Array = row.get_value("auswahl_gegenstaende", [])
		var seen: Dictionary = {}
		for item: Variant in choices:
			if seen.has(str(item)):
				data_set.add_error(file, row.line, "auswahl_gegenstaende",
						"Gegenstand ‚%s‘ steht doppelt in der Auswahl." % item)
			seen[str(item)] = true
		var items: Dictionary = row.get_value("belohnung_gegenstaende", {})
		if int(row.get_value("erfahrung", 0)) <= 0 and int(row.get_value("geld", 0)) <= 0 \
				and items.is_empty() and choices.is_empty():
			data_set.add_warning(file, row.line, "id", "Quest ‚%s‘ hat keine Belohnung." % id)
		if NpcRoles.has_role(GIVER_ROLE):
			for column in ["geber", "abgabe"]:
				var npc := str(row.get_value(column, ""))
				if npc != "" and not (roles_by_npc.get(npc, []) as Array).has(String(GIVER_ROLE)):
					data_set.add_error(file, row.line, column,
							"NPC ‚%s‘ hat nicht die Rolle „%s“ (npc_rollen.csv)." % [npc, GIVER_ROLE])
		var before := str(row.get_value("vorgaenger", ""))
		if before != "":
			predecessor[id] = [before, row]
	_check_chains(data_set, predecessor)


## Vorgänger dürfen keine Schleife bilden (jede Quest hat höchstens einen
## Vorgänger, die Kette endet also oder kehrt zurück).
static func _check_chains(data_set: DataSet, predecessor: Dictionary) -> void:
	var reported: Dictionary = {}
	var ids := predecessor.keys()
	ids.sort()
	for start: String in ids:
		var path: Array[String] = [start]
		var current := start
		while predecessor.has(current):
			current = str((predecessor[current] as Array)[0])
			if path.has(current):
				var circle := path.slice(path.find(current))
				circle.append(current)
				var key := ",".join(PackedStringArray(_sorted(path.slice(path.find(current)))))
				if not reported.has(key):
					reported[key] = true
					var row: TableRow = (predecessor[current] as Array)[1]
					data_set.add_error(QUESTS + ".csv", row.line, "vorgaenger",
							"Vorgänger-Schleife: %s." % " → ".join(PackedStringArray(circle)))
				break
			path.append(current)


static func _sorted(values: Array) -> Array:
	var copy := values.duplicate()
	copy.sort()
	return copy


static func _placeholder_message(unknown: PackedStringArray) -> String:
	var names: PackedStringArray = []
	for key in unknown:
		names.append("{%s}" % key)
	return "Unbekannter Platzhalter %s (erlaubt: {name}, {klasse})." % ", ".join(names)
