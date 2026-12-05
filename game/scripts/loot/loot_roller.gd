class_name LootRoller
extends RefCounted
## Würfelt Beutetabellen aus (Ticket #38). Reine Logik: Den Zufall
## (RandomNumberGenerator) bekommt jede Funktion übergeben, damit Tests und
## das Prüfwerkzeug mit festem Seed laufen. Die Zeilen kommen über lookup
## (Standard: Data.beutetabelle), Tests können eigene Zeilen geben.
##
## Ablauf je Tabelle (Zeilen in Tabellenreihenfolge):
## - Jede Tabellen-ID wird je Kill höchstens einmal gewürfelt (rolled merkt
##   sich die schon gewürfelten), auch wenn sie über eigene Beute, Familie,
##   Gebiet oder einen Verweis mehrfach vorkommt.
## - Zeilen, deren Bedingung nicht erfüllt ist (LootConditions), fallen weg.
##   Der Eintrag der Zeile steht dabei als „item“ im Kontext (quest=, #103).
## - Zeilen ohne gruppe: einzeln gegen chance (Prozent; 100 = immer).
## - Zeilen mit gleicher gruppe: „genau einer davon“. Ein Wurf von 0 bis 100;
##   chance ist das Gewicht. Summe 100 = garantiert einer, darunter mit dem
##   Rest keiner. Die Gruppe wird an der Stelle ihrer ersten Zeile gewürfelt.
## - Ein Treffer gibt anzahl_min bis anzahl_max Stück; tabelle:<id> würfelt
##   die verschachtelte Tabelle (einmal, die Anzahl gilt dort nicht).
## - Verschachtelung: Kreise verhindert die Datenprüfung, zusätzlich endet sie
##   nach MAX_DEPTH Stufen.
##
## Ergebnis: Liste von {"id": StringName, "count": int}; gleiche Gegenstände
## sind zusammengefasst (merge).

const TABLE_PREFIX := "tabelle:"
const MAX_DEPTH := 8


## Würfelt die Tabelle table_id. rolled: schon gewürfelte Tabellen dieses
## Kills (wird ergänzt). Gibt die Funde zurück (nicht zusammengefasst).
static func roll_table(table_id: StringName, context: Dictionary, rng: RandomNumberGenerator,
		rolled: Dictionary, lookup := Callable(), depth := 0) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if table_id == &"" or rolled.has(table_id) or depth > MAX_DEPTH:
		return result
	rolled[table_id] = true
	var rows: Array = lookup.call(table_id) if lookup.is_valid() else Data.beutetabelle(table_id)
	var groups_done: Dictionary = {}
	for row: TableRow in rows:
		if not row_met(row, context):
			continue
		var group := str(row.get_value("gruppe", ""))
		if group == "":
			if hits(float(row.get_value("chance", 100.0)), rng):
				result.append_array(_take(row, context, rng, rolled, lookup, depth))
			continue
		if groups_done.has(group):
			continue
		groups_done[group] = true
		var members: Array[TableRow] = []
		for other: TableRow in rows:
			if str(other.get_value("gruppe", "")) == group and row_met(other, context):
				members.append(other)
		var chosen := pick_from_group(members, rng)
		if chosen != null:
			result.append_array(_take(chosen, context, rng, rolled, lookup, depth))
	return result


## Bedingung einer Zeile erfüllt? Setzt „item“ im Kontext auf den Eintrag der
## Zeile (Questbeute, LootConditions quest=).
static func row_met(row: TableRow, context: Dictionary) -> bool:
	var condition := str(row.get_value("bedingung", ""))
	if condition == "":
		return true
	context["item"] = StringName(str(row.get_value("eintrag", "")))
	return LootConditions.is_met(condition, context)


## true mit chance Prozent Wahrscheinlichkeit (100 und mehr = immer, 0 = nie).
static func hits(chance: float, rng: RandomNumberGenerator) -> bool:
	if chance >= 100.0:
		return true
	if chance <= 0.0:
		return false
	return rng.randf() * 100.0 < chance


## „Genau einer davon“: chance als Gewicht, Wurf von 0 bis 100. Summe unter
## 100: mit dem Rest keiner; Summe ab 100: immer einer (nach Gewicht).
static func pick_from_group(members: Array[TableRow], rng: RandomNumberGenerator) -> TableRow:
	if members.is_empty():
		return null
	var total := 0.0
	for row in members:
		total += maxf(0.0, float(row.get_value("chance", 0.0)))
	if total <= 0.0:
		return null
	var roll := rng.randf() * maxf(100.0, total)
	var sum := 0.0
	for row in members:
		sum += maxf(0.0, float(row.get_value("chance", 0.0)))
		if roll < sum:
			return row
	return members[members.size() - 1] if total >= 100.0 else null


## Gleiche Gegenstände zusammenfassen (Reihenfolge des ersten Vorkommens).
static func merge(entries: Array[Dictionary]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var index: Dictionary = {}
	for entry in entries:
		var id: StringName = entry["id"]
		if index.has(id):
			result[index[id]]["count"] = int(result[index[id]]["count"]) + int(entry["count"])
		else:
			index[id] = result.size()
			result.append({"id": id, "count": int(entry["count"])})
	return result


static func _take(row: TableRow, context: Dictionary, rng: RandomNumberGenerator, rolled: Dictionary,
		lookup: Callable, depth: int) -> Array[Dictionary]:
	var entry := str(row.get_value("eintrag", ""))
	if entry.begins_with(TABLE_PREFIX):
		return roll_table(StringName(entry.substr(TABLE_PREFIX.length())), context, rng, rolled,
				lookup, depth + 1)
	var low := maxi(1, int(row.get_value("anzahl_min", 1)))
	var high := maxi(low, int(row.get_value("anzahl_max", low)))
	var result: Array[Dictionary] = [{"id": StringName(entry), "count": rng.randi_range(low, high)}]
	return result
