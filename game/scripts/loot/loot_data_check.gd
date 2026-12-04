class_name LootDataCheck
extends RefCounted
## Datenprüfung der Beute (Ticket #38), aufgerufen von DataSet.load_all,
## sobald alle Tabellen einzeln fehlerfrei sind (wie ItemDataCheck). Arbeitet
## direkt auf dem DataSet.
##
## Fehler (der Stand ist ungültig), beutetabellen.csv:
## - bedingung in unbekannter Schreibweise (LootConditions: stufe>=N,
##   stufe<=N, klasse=<id>, quest=<id>)
## - klasse=<id> mit einer Klasse, die es in klassenausruestung.csv nicht gibt
## - anzahl_min größer als anzahl_max
## - Gruppe („genau einer davon“), deren Chancen zusammen über 100 liegen
## Warnungen (der Stand bleibt gültig):
## - Zeile von weltbeute.csv, für die es bei keiner Gegnerstufe aus
##   gegner_stufenwerte.csv eine passende Ausrüstung gibt (fällt nie)

const TABLE := "beutetabellen"
const CLASS_TABLE := "klassenausruestung"


static func check(data_set: DataSet) -> void:
	var file := "%s.csv" % TABLE
	var group_sums: Dictionary = {}  # "tabelle|gruppe" → [Summe, erste Zeile]
	for row: TableRow in data_set.get_rows(TABLE):
		var condition := str(row.get_value("bedingung", ""))
		var parsed := LootConditions.parse(condition)
		if parsed.has("error"):
			data_set.add_error(file, row.line, "bedingung", str(parsed["error"]))
		elif parsed.get("kind", &"") == LootConditions.KIND_CLASS \
				and data_set.get_row(CLASS_TABLE, String(parsed["value"])) == null:
			data_set.add_error(file, row.line, "bedingung",
					"Klasse ‚%s‘ gibt es nicht (%s.csv)." % [parsed["value"], CLASS_TABLE])
		if int(row.get_value("anzahl_min", 1)) > int(row.get_value("anzahl_max", 1)):
			data_set.add_error(file, row.line, "anzahl_min", "anzahl_min (%d) ist größer als anzahl_max (%d)." % [
					int(row.get_value("anzahl_min", 1)), int(row.get_value("anzahl_max", 1))])
		var group := str(row.get_value("gruppe", ""))
		if group != "":
			var key := "%s|%s" % [row.get_value("tabelle", ""), group]
			if not group_sums.has(key):
				group_sums[key] = [0.0, row.line]
			group_sums[key][0] = float(group_sums[key][0]) + float(row.get_value("chance", 0.0))
	for key: String in group_sums:
		var total := float(group_sums[key][0])
		if total > 100.0 + 0.001:
			var parts := key.split("|")
			data_set.add_error(file, int(group_sums[key][1]), "chance",
					"Gruppe ‚%s‘ in Tabelle ‚%s‘: Chancen zusammen %s %% (höchstens 100)." % [
					parts[1], parts[0], String.num(total, 2)])
	_check_world_loot(data_set)


## Warnung, wenn eine Seltenheit für keine Gegnerstufe Ausrüstung findet.
static func _check_world_loot(data_set: DataSet) -> void:
	var tolerance := 2
	var constant := data_set.get_row("spielkonstanten", "weltbeute_stufen_toleranz")
	if constant != null:
		tolerance = int(constant.get_value("wert", 2.0))
	var levels: Array[int] = []
	for row: TableRow in data_set.get_rows("gegner_stufenwerte"):
		levels.append(int(row.get_value("stufe", 0)))
	var item_levels: Dictionary = {}  # Seltenheit → Gegenstandsstufen
	for row: TableRow in data_set.get_rows("gegenstaende"):
		if str(row.get_value("typ", "")) != String(LootRules.TYPE_EQUIPMENT) \
				or str(row.get_value("slot", "")) == String(LootRules.SLOT_TALISMAN):
			continue
		var rarity := str(row.get_value("seltenheit", ""))
		if not item_levels.has(rarity):
			item_levels[rarity] = []
		(item_levels[rarity] as Array).append(int(row.get_value("gegenstandsstufe", 0)))
	for row: TableRow in data_set.get_rows("weltbeute"):
		var rarity := str(row.get_value("seltenheit", ""))
		var found := false
		for level in levels:
			for item_level: int in item_levels.get(rarity, []):
				if absi(item_level - level) <= tolerance:
					found = true
					break
			if found:
				break
		if not found:
			data_set.add_warning("weltbeute.csv", row.line, "seltenheit",
					"Für ‚%s‘ gibt es bei keiner Gegnerstufe passende Ausrüstung; die Zeile fällt nie." % rarity)
