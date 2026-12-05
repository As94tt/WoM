class_name LootRules
extends RefCounted
## Regeln der Beute (Ticket #38), reine Funktionen über die Daten. Den Zufall
## (RandomNumberGenerator) bekommt jede Funktion übergeben.
##
## Welche Tabellen gelten für einen Gegner (tables_for), je Kill jede höchstens
## einmal:
## 1. eigene Beute: gegner.csv Spalte beutetabelle; leer = die Tabelle mit der
##    Gegner-ID, falls es sie gibt,
## 2. Familienbeute (familienbeute.csv),
## 3. Beute der Spawngruppe, aus der der Gegner erschienen ist
##    (spawngruppen.csv, Spalte beutetabelle; #103, z. B. Questbeute),
## 4. Gebietsbeute des Gebiets, in dem der Gegner erschienen ist (gebiete.csv,
##    Spalte gebietsbeute; Gebiet aus der Spawngruppe),
## 5. Weltbeute des Rangs (weltbeute.csv) für alle Gegner automatisch.
##
## Weltbeute (world_loot): je Zeile von weltbeute.csv (Rang, Seltenheit) ein
## eigener Wurf mit chance. Ein Treffer wählt zufällig eine Ausrüstung dieser
## Seltenheit mit Gegenstandsstufe = Gegnerstufe ± weltbeute_stufen_toleranz,
## ohne Talismane, die die Klasse des Plündernden tragen kann
## (EquipmentRules.class_reason). Gibt es keine passende, fällt nichts.
##
## Geld (money_for): nur wenn die Familie gibt_geld hat (familien.csv; Tiere
## nicht). Zufall zwischen geld_min und geld_max der Stufe
## (gegner_stufenwerte.csv, fehlende Stufe wie Enemy.level_row) ×
## geld_faktor des Rangs (gegner_raenge.csv), gerundet, mindestens 1 Kupfer.
##
## roll_for würfelt alles zusammen für einen Plündernden; jeder Berechtigte
## würfelt getrennt (LootService), mit seinem Questkontext (quests:
## {Quest-ID: {Gegenstands-ID: fehlende Anzahl}}, PlayerQuests.host_loot_context)
## für die Bedingung quest=<id> (#103).

const TYPE_EQUIPMENT := &"ausruestung"
const SLOT_TALISMAN := &"talisman"

## Kandidaten der Weltbeute je Seltenheit/Stufe/Klasse, gültig für eine
## Prüfsumme der Daten (Prüfwerkzeug würfelt tausende Kills).
static var _candidate_cache: Dictionary = {}
static var _cache_checksum := ""


## Tabellen-IDs für einen Gegner in der Reihenfolge eigene, Familie,
## Spawngruppe, Gebiet (ohne doppelte). Die Weltbeute ist keine Tabelle
## (world_loot).
static func tables_for(enemy_id: StringName, zone_id: StringName = &"",
		spawn_group_id: StringName = &"") -> Array[StringName]:
	var result: Array[StringName] = []
	var row := Data.gegner(enemy_id)
	if row != null:
		var own := StringName(str(row.get_value("beutetabelle", "")))
		if own == &"" and not Data.beutetabelle(enemy_id).is_empty():
			own = enemy_id
		_append_unique(result, own)
		var family := Data.familienbeute(str(row.get_value("familie", "")))
		if family != null:
			_append_unique(result, StringName(str(family.get_value("beutetabelle", ""))))
	if spawn_group_id != &"":
		var group := Data.spawngruppe(spawn_group_id)
		if group != null:
			_append_unique(result, StringName(str(group.get_value("beutetabelle", ""))))
	if zone_id != &"":
		var zone := Data.gebiet(zone_id)
		if zone != null:
			_append_unique(result, StringName(str(zone.get_value("gebietsbeute", ""))))
	return result


## Geld in Kupfer für einen Kill (0 = keins).
static func money_for(level: int, rank: String, family: StringName, rng: RandomNumberGenerator) -> int:
	var family_row := Data.familie(family)
	if family_row != null and not bool(family_row.get_value("gibt_geld", true)):
		return 0
	var base := Enemy.level_row(level)
	if base == null:
		return 0
	var low := maxi(0, int(base.get_value("geld_min", 0)))
	var high := maxi(low, int(base.get_value("geld_max", low)))
	if high <= 0:
		return 0
	var rank_row := Data.gegner_rang(rank)
	var factor := float(rank_row.get_value("geld_faktor", 1.0)) if rank_row != null else 1.0
	return maxi(1, roundi(rng.randi_range(low, high) * factor))


## Weltbeute: Liste von {"id", "count": 1} (je Seltenheit höchstens einer).
static func world_loot(rank: String, level: int, class_id: StringName,
		rng: RandomNumberGenerator) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for row: TableRow in Data.weltbeute(rank):
		if not LootRoller.hits(float(row.get_value("chance", 0.0)), rng):
			continue
		var candidates := world_candidates(StringName(str(row.get_value("seltenheit", ""))), level, class_id)
		if candidates.is_empty():
			continue
		result.append({"id": candidates[rng.randi_range(0, candidates.size() - 1)], "count": 1})
	return result


## Ausrüstung einer Seltenheit, die als Weltbeute für einen Gegner der Stufe
## level fallen kann (Stufenfenster, ohne Talismane, für class_id tragbar;
## class_id leer = ohne Klassenfilter). In Tabellenreihenfolge.
static func world_candidates(rarity: StringName, level: int, class_id: StringName) -> Array[StringName]:
	var checksum := Data.get_checksum()
	if checksum != _cache_checksum:
		_candidate_cache.clear()
		_cache_checksum = checksum
	var key := "%s|%d|%s" % [rarity, level, class_id]
	if _candidate_cache.has(key):
		return _candidate_cache[key]
	var tolerance := int(Data.konstante(&"weltbeute_stufen_toleranz", 2.0))
	var result: Array[StringName] = []
	for row: TableRow in Data.gegenstaende():
		var id := StringName(row.id())
		if StringName(str(row.get_value("typ", ""))) != TYPE_EQUIPMENT \
				or StringName(str(row.get_value("seltenheit", ""))) != rarity \
				or StringName(str(row.get_value("slot", ""))) == SLOT_TALISMAN:
			continue
		if absi(int(row.get_value("gegenstandsstufe", 0)) - level) > tolerance:
			continue
		if class_id != &"" and EquipmentRules.class_reason(id, class_id) != "":
			continue
		result.append(id)
	_candidate_cache[key] = result
	return result


## Alles für einen Plündernden: {"money": int, "items": [{"id", "count"}]}.
## enemy_id/level/zone_id/spawn_group_id beschreiben den Gegner, class_id und
## quests (Questkontext, siehe oben; leer = keine Quest) den Plündernden.
static func roll_for(enemy_id: StringName, level: int, zone_id: StringName, class_id: StringName,
		rng: RandomNumberGenerator, quests: Dictionary = {}, spawn_group_id: StringName = &"") -> Dictionary:
	var row := Data.gegner(enemy_id)
	var rank := str(row.get_value("rang", "normal")) if row != null else "normal"
	var family := StringName(str(row.get_value("familie", ""))) if row != null else &""
	var context := {"level": level, "class_id": class_id, "quests": quests}
	var rolled: Dictionary = {}
	var items: Array[Dictionary] = []
	for table in tables_for(enemy_id, zone_id, spawn_group_id):
		items.append_array(LootRoller.roll_table(table, context, rng, rolled))
	items.append_array(world_loot(rank, level, class_id, rng))
	return {"money": money_for(level, rank, family, rng), "items": LootRoller.merge(items)}


## Würfelt eine einzelne Tabelle wie bei einem Kill (Prüfwerkzeug
## „tabelle:<id>“): ohne Weltbeute und Geld.
static func roll_single_table(table_id: StringName, level: int, class_id: StringName,
		rng: RandomNumberGenerator, quests: Dictionary = {}) -> Dictionary:
	var items := LootRoller.roll_table(table_id, {"level": level, "class_id": class_id, "quests": quests},
			rng, {})
	return {"money": 0, "items": LootRoller.merge(items)}


static func _append_unique(list: Array[StringName], id: StringName) -> void:
	if id != &"" and not list.has(id):
		list.append(id)
