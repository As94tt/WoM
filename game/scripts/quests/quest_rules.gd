class_name QuestRules
extends RefCounted
## Regeln der Quests (Ticket #102), reine Funktionen ohne Szene und Netzwerk
## (testbar). Inhalte kommen aus quests.csv und quest_ziele.csv (Data).
##
## Zustand einer Figur (nur einfache Typen, wird gespeichert und per RPC
## übertragen):
##   {"aktiv": {Quest-ID: [Zähler je Ziel, in der Reihenfolge der Ziele]},
##    "abgeschlossen": [Quest-IDs]}
## Die Reihenfolge von „aktiv“ ist die Reihenfolge der Annahme. Zähler gibt es
## nur für Kill-Ziele; Sammelziele zählt der Besitzer aus seinem Inventar
## (Callable count_item), ihr Zähler bleibt 0.
##
## Regeln (Refinement #102):
## - Annehmen: Stufe ≥ mindeststufe, Vorgänger abgeschlossen, nicht schon
##   angenommen oder abgeschlossen (nicht wiederholbar), höchstens
##   quest_max_aktiv aktive Quests.
## - Kill: zählt, wenn Gegner-ID bzw. Familie zu einem Ziel einer aktiven
##   Quest passt, nie über die Anzahl hinaus, unabhängig vom Stufenunterschied.
## - Sammeln: Anzahl des Gegenstands im Inventar (auch was vorher schon da
##   war); bei der Abgabe werden die Gegenstände entfernt.
## - Abgabe: alle Ziele erfüllt; bei einer Auswahlbelohnung genau ein
##   Gegenstand aus der Liste.

enum Status { UNKNOWN, LOCKED, AVAILABLE, ACTIVE, COMPLETE, DONE }

const ACTIVE := "aktiv"
const DONE := "abgeschlossen"

const ART_KILL_ENEMY := "toeten_gegner"
const ART_KILL_FAMILY := "toeten_familie"
const ART_COLLECT := "sammeln"

const MSG_UNKNOWN := "Diese Quest gibt es nicht."
const MSG_ACTIVE := "Ihr habt diese Quest bereits angenommen."
const MSG_DONE := "Ihr habt diese Quest bereits abgeschlossen."
const MSG_LEVEL := "Dafür müsst Ihr mindestens Stufe %d sein."
const MSG_PREDECESSOR := "Dafür müsst Ihr zuerst „%s“ abschließen."
const MSG_LOG_FULL := "Questlog ist voll."
const MSG_NOT_ACTIVE := "Ihr habt diese Quest nicht angenommen."
const MSG_NOT_COMPLETE := "Die Quest ist noch nicht erfüllt."
const MSG_CHOOSE := "Wählt zuerst eine Belohnung."
const MSG_BUSY := "Die Abgabe läuft bereits."


## Leerer Zustand (neuer Charakter).
static func empty_state() -> Dictionary:
	return {ACTIVE: {}, DONE: []}


## Höchstzahl aktiver Quests (Spielkonstante quest_max_aktiv).
static func max_active() -> int:
	return maxi(1, int(Data.konstante(&"quest_max_aktiv", 10.0)))


# --- Lesen -------------------------------------------------------------------

static func is_active(state: Dictionary, quest_id: StringName) -> bool:
	return (state.get(ACTIVE, {}) as Dictionary).has(String(quest_id))


static func is_done(state: Dictionary, quest_id: StringName) -> bool:
	return (state.get(DONE, []) as Array).has(String(quest_id))


## Aktive Quests in der Reihenfolge der Annahme.
static func active_ids(state: Dictionary) -> Array[StringName]:
	var result: Array[StringName] = []
	for id: Variant in (state.get(ACTIVE, {}) as Dictionary).keys():
		result.append(StringName(str(id)))
	return result


static func done_ids(state: Dictionary) -> Array[StringName]:
	var result: Array[StringName] = []
	for id: Variant in state.get(DONE, []):
		result.append(StringName(str(id)))
	return result


## Zähler der Kill-Ziele einer aktiven Quest (leer, wenn nicht aktiv).
static func counters(state: Dictionary, quest_id: StringName) -> Array:
	return (state.get(ACTIVE, {}) as Dictionary).get(String(quest_id), [])


## Fortschritt eines Ziels: Kill-Zähler bzw. Anzahl im Inventar (count_item:
## Callable(id: StringName) -> int; ungültig = 0), höchstens die Anzahl.
static func goal_progress(state: Dictionary, quest_id: StringName, index: int, count_item := Callable()) -> int:
	var goals := Data.quest_ziele(quest_id)
	if index < 0 or index >= goals.size():
		return 0
	var goal := goals[index]
	var needed := int(goal.get_value("anzahl", 1))
	if is_collect(goal):
		var have := int(count_item.call(StringName(str(goal.get_value("ziel", ""))))) if count_item.is_valid() else 0
		return clampi(have, 0, needed)
	var list := counters(state, quest_id)
	return clampi(int(list[index]) if index < list.size() else 0, 0, needed)


## true, wenn alle Ziele erfüllt sind. Ohne count_item (Host) zählen nur die
## Kill-Ziele; Sammelziele prüft der Besitzer bei der Abgabe.
static func is_complete(state: Dictionary, quest_id: StringName, count_item := Callable()) -> bool:
	if not is_active(state, quest_id):
		return false
	var goals := Data.quest_ziele(quest_id)
	for i in goals.size():
		if is_collect(goals[i]) and not count_item.is_valid():
			continue
		if goal_progress(state, quest_id, i, count_item) < int(goals[i].get_value("anzahl", 1)):
			return false
	return true


## Status einer Quest für einen Zustand und eine Stufe.
static func status(state: Dictionary, quest_id: StringName, level: int, count_item := Callable()) -> Status:
	if Data.quest(quest_id) == null:
		return Status.UNKNOWN
	if is_done(state, quest_id):
		return Status.DONE
	if is_active(state, quest_id):
		return Status.COMPLETE if is_complete(state, quest_id, count_item) else Status.ACTIVE
	var reason := accept_reason(state, quest_id, level, false)
	return Status.AVAILABLE if reason == "" else Status.LOCKED


static func is_collect(goal: TableRow) -> bool:
	return str(goal.get_value("art", "")) == ART_COLLECT


static func quest_name(quest_id: StringName) -> String:
	var row := Data.quest(quest_id)
	return str(row.get_value("name", quest_id)) if row != null else String(quest_id)


## Name des Ziels: Spalte anzeige, sonst der Name aus den Daten.
static func goal_name(goal: TableRow) -> String:
	var shown := str(goal.get_value("anzeige", ""))
	if shown != "":
		return shown
	var target := StringName(str(goal.get_value("ziel", "")))
	var row: TableRow = null
	match str(goal.get_value("art", "")):
		ART_KILL_ENEMY:
			row = Data.gegner(target)
		ART_KILL_FAMILY:
			row = Data.familie(target)
		ART_COLLECT:
			row = Data.gegenstand(target)
	return str(row.get_value("name", target)) if row != null else String(target)


## Zielzeile, z. B. „Junger Wolf: 3/6“ bzw. „Junger Wolf: 6/6 (erfüllt)“.
static func goal_text(goal: TableRow, progress: int) -> String:
	var needed := int(goal.get_value("anzahl", 1))
	return "%s: %d/%d%s" % [goal_name(goal), progress, needed, " (erfüllt)" if progress >= needed else ""]


# --- Annehmen und Abgeben ----------------------------------------------------

## Grund, warum die Quest nicht angenommen werden kann; "" = in Ordnung.
## check_limit = false für die Anzeige „verfügbar“ (volles Questlog sperrt die
## Quest nicht, die Meldung kommt erst beim Annehmen).
static func accept_reason(state: Dictionary, quest_id: StringName, level: int, check_limit := true) -> String:
	var row := Data.quest(quest_id)
	if row == null:
		return MSG_UNKNOWN
	if is_done(state, quest_id):
		return MSG_DONE
	if is_active(state, quest_id):
		return MSG_ACTIVE
	var min_level := int(row.get_value("mindeststufe", 1))
	if level < min_level:
		return MSG_LEVEL % min_level
	var before := StringName(str(row.get_value("vorgaenger", "")))
	if before != &"" and not is_done(state, before):
		return MSG_PREDECESSOR % quest_name(before)
	if check_limit and (state.get(ACTIVE, {}) as Dictionary).size() >= max_active():
		return MSG_LOG_FULL
	return ""


## Nimmt die Quest an (ohne Prüfung, vorher accept_reason).
static func accept(state: Dictionary, quest_id: StringName) -> void:
	var list: Array = []
	for _goal in Data.quest_ziele(quest_id):
		list.append(0)
	(state[ACTIVE] as Dictionary)[String(quest_id)] = list


## Bricht eine aktive Quest ab (Fortschritt geht verloren). false, wenn sie
## nicht aktiv war.
static func abandon(state: Dictionary, quest_id: StringName) -> bool:
	return (state[ACTIVE] as Dictionary).erase(String(quest_id))


## Schließt die Quest ab: nicht mehr aktiv, dafür abgeschlossen.
static func complete(state: Dictionary, quest_id: StringName) -> void:
	(state[ACTIVE] as Dictionary).erase(String(quest_id))
	var done: Array = state[DONE]
	if not done.has(String(quest_id)):
		done.append(String(quest_id))


## Prüfung des Hosts vor der Abgabe; "" = in Ordnung. choice = gewählter
## Gegenstand der Auswahlbelohnung (leer, wenn es keine gibt).
static func turn_in_reason(state: Dictionary, quest_id: StringName, choice: StringName) -> String:
	if Data.quest(quest_id) == null:
		return MSG_UNKNOWN
	if not is_active(state, quest_id):
		return MSG_DONE if is_done(state, quest_id) else MSG_NOT_ACTIVE
	if not is_complete(state, quest_id):
		return MSG_NOT_COMPLETE
	var choices := reward_choices(quest_id)
	if not choices.is_empty() and not choices.has(choice):
		return MSG_CHOOSE
	if choices.is_empty() and choice != &"":
		return MSG_CHOOSE
	return ""


## Auswahlbelohnung (Gegenstands-IDs, je 1 Stück).
static func reward_choices(quest_id: StringName) -> Array[StringName]:
	var result: Array[StringName] = []
	var row := Data.quest(quest_id)
	if row != null:
		for id: Variant in row.get_value("auswahl_gegenstaende", []):
			result.append(StringName(str(id)))
	return result


## Gegenstände der Belohnung als [{"id", "count"}]: feste plus gewählte.
static func reward_items(quest_id: StringName, choice: StringName) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var row := Data.quest(quest_id)
	if row == null:
		return result
	var fixed: Dictionary = row.get_value("belohnung_gegenstaende", {})
	for id: Variant in fixed.keys():
		result.append({"id": StringName(str(id)), "count": int(fixed[id])})
	if choice != &"":
		result.append({"id": choice, "count": 1})
	return result


static func reward_money(quest_id: StringName) -> int:
	var row := Data.quest(quest_id)
	return maxi(0, int(row.get_value("geld", 0))) if row != null else 0


static func reward_experience(quest_id: StringName) -> int:
	var row := Data.quest(quest_id)
	return maxi(0, int(row.get_value("erfahrung", 0))) if row != null else 0


# --- Anzeigetexte (#121) -----------------------------------------------------
# Gemeinsam für Questseiten im NPC-Dialog (QuestGiverRole, #120) und das
# Questlog (QuestLog, #121), damit beide dasselbe Format zeigen.

const TEXT_GOALS := "Ziele:"
const TEXT_REWARDS := "Belohnung:"
const TEXT_EXPERIENCE := "%d Erfahrung"
const TEXT_CHOICE := "Eine Belohnung zur Wahl: %s"
const TEXT_LIST_ITEM := "– "


## „Ziele:“ und je Ziel eine Zeile, z. B. aus PlayerQuests.get_goal_lines
## („– Junge Wölfe: 3/6“). Ohne Ziele "".
static func goals_text(goal_lines: PackedStringArray) -> String:
	if goal_lines.is_empty():
		return ""
	var lines: PackedStringArray = [TEXT_GOALS]
	for line in goal_lines:
		lines.append(TEXT_LIST_ITEM + line)
	return "\n".join(lines)


## „Belohnung:“ mit Erfahrung, Geld, festen Gegenständen und der Auswahl.
## Ohne Belohnung "".
static func rewards_text(quest_id: StringName) -> String:
	var lines: PackedStringArray = [TEXT_REWARDS]
	var experience := reward_experience(quest_id)
	if experience > 0:
		lines.append(TEXT_LIST_ITEM + TEXT_EXPERIENCE % experience)
	var money := reward_money(quest_id)
	if money > 0:
		lines.append(TEXT_LIST_ITEM + ItemInfo.money_text(money))
	for item: Dictionary in reward_items(quest_id, &""):
		var count := int(item["count"])
		var item_name := ItemInfo.display_name(item["id"])
		lines.append(TEXT_LIST_ITEM + (item_name if count <= 1 else "%s ×%d" % [item_name, count]))
	var choices := reward_choices(quest_id)
	if not choices.is_empty():
		var names: PackedStringArray = []
		for item_id in choices:
			names.append(ItemInfo.display_name(item_id))
		lines.append(TEXT_CHOICE % ", ".join(names))
	return "\n".join(lines) if lines.size() > 1 else ""


## Sammelziele einer Quest als [{"id", "count"}] (werden bei der Abgabe entfernt).
static func collect_items(quest_id: StringName) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for goal in Data.quest_ziele(quest_id):
		if is_collect(goal):
			result.append({"id": StringName(str(goal.get_value("ziel", ""))), "count": int(goal.get_value("anzahl", 1))})
	return result


## Besitzer: Abgabe im eigenen Inventar ausführen – Sammelgegenstände
## entfernen, Belohnung (items: [{"id", "count"}]) hineinlegen, Geld
## gutschreiben. Passt etwas nicht, bleibt das Inventar unverändert.
## Gibt "" oder den Grund zurück (Inventory.MSG_FULL, MSG_UNIQUE, …).
static func apply_turn_in(inventory: Inventory, quest_id: StringName, items: Array, money: int) -> String:
	if inventory == null:
		return Inventory.MSG_INVALID
	for need in collect_items(quest_id):
		if inventory.count_item(need["id"]) < int(need["count"]):
			return MSG_NOT_COMPLETE
	var snapshot := inventory.snapshot()
	for need in collect_items(quest_id):
		inventory.remove_item(need["id"], int(need["count"]))
	for item: Dictionary in items:
		var result := inventory.add_item(StringName(str(item["id"])), int(item["count"]))
		if result != Inventory.AddResult.ADDED:
			inventory.restore(snapshot)
			match result:
				Inventory.AddResult.UNIQUE:
					return Inventory.MSG_UNIQUE
				Inventory.AddResult.UNKNOWN:
					return Inventory.MSG_INVALID
			return Inventory.MSG_FULL
	if money > 0:
		inventory.add_money(money)
	return ""


# --- Kills -------------------------------------------------------------------

## Passt ein getöteter Gegner (ID, Familie) zu diesem Ziel?
static func kill_matches(goal: TableRow, enemy_id: StringName, family: StringName) -> bool:
	var target := StringName(str(goal.get_value("ziel", "")))
	match str(goal.get_value("art", "")):
		ART_KILL_ENEMY:
			return enemy_id != &"" and target == enemy_id
		ART_KILL_FAMILY:
			return family != &"" and target == family
	return false


## Zählt einen Kill für alle aktiven Quests. Gibt die Änderungen als
## [[Quest-ID, Ziel-Index, neuer Zähler], …] zurück (leer = nichts gezählt).
static func add_kill(state: Dictionary, enemy_id: StringName, family: StringName) -> Array:
	var changes: Array = []
	var active: Dictionary = state.get(ACTIVE, {})
	for quest_key: Variant in active.keys():
		var quest_id := StringName(str(quest_key))
		var goals := Data.quest_ziele(quest_id)
		var list: Array = active[quest_key]
		for i in goals.size():
			if not kill_matches(goals[i], enemy_id, family):
				continue
			var needed := int(goals[i].get_value("anzahl", 1))
			var current := int(list[i]) if i < list.size() else 0
			if current >= needed:
				continue
			while list.size() <= i:
				list.append(0)
			list[i] = current + 1
			changes.append([String(quest_id), i, current + 1])
	return changes


## Setzt alle Kill-Ziele einer aktiven Quest auf erfüllt (Entwickler-Panel).
static func fill_kill_goals(state: Dictionary, quest_id: StringName) -> Array:
	var changes: Array = []
	if not is_active(state, quest_id):
		return changes
	var goals := Data.quest_ziele(quest_id)
	var list: Array = (state[ACTIVE] as Dictionary)[String(quest_id)]
	for i in goals.size():
		if is_collect(goals[i]):
			continue
		var needed := int(goals[i].get_value("anzahl", 1))
		if i < list.size() and int(list[i]) < needed:
			list[i] = needed
			changes.append([String(quest_id), i, needed])
	return changes


# --- Laden -------------------------------------------------------------------

## Bereinigt einen mitgebrachten Zustand (Beitreten, Laden): unbekannte Quests
## fallen weg, Zähler passen zu den Zielen (Länge, 0 bis Anzahl, Sammelziele
## 0), abgeschlossen geht vor aktiv, höchstens quest_max_aktiv aktive Quests
## (die zuerst angenommenen bleiben). Gibt {"state", "removed": PackedStringArray}
## zurück; removed enthält lesbare Gründe für die Konsole.
static func sanitize(data: Variant) -> Dictionary:
	var state := empty_state()
	var removed: PackedStringArray = []
	if not data is Dictionary:
		return {"state": state, "removed": removed}
	var done: Array = state[DONE]
	var done_data: Variant = (data as Dictionary).get(DONE, [])
	if done_data is Array or done_data is PackedStringArray:
		for entry: Variant in done_data:
			var id := str(entry)
			if Data.quest(StringName(id)) == null:
				removed.append("abgeschlossene Quest „%s“ unbekannt" % id)
			elif not done.has(id):
				done.append(id)
	var active: Dictionary = state[ACTIVE]
	var active_data: Variant = (data as Dictionary).get(ACTIVE, {})
	if active_data is Dictionary:
		for key: Variant in (active_data as Dictionary).keys():
			var id := str(key)
			if Data.quest(StringName(id)) == null:
				removed.append("aktive Quest „%s“ unbekannt" % id)
				continue
			if done.has(id):
				removed.append("Quest „%s“ ist schon abgeschlossen" % id)
				continue
			if active.size() >= max_active():
				removed.append("Quest „%s“ über dem Limit von %d" % [id, max_active()])
				continue
			var saved: Variant = active_data[key]
			var goals := Data.quest_ziele(StringName(id))
			var list: Array = []
			for i in goals.size():
				var value := 0
				if (saved is Array or saved is PackedInt32Array or saved is PackedInt64Array) and i < saved.size():
					value = int(saved[i]) if (saved[i] is int or saved[i] is float) else 0
				if is_collect(goals[i]):
					value = 0
				list.append(clampi(value, 0, int(goals[i].get_value("anzahl", 1))))
			active[id] = list
	return {"state": state, "removed": removed}
