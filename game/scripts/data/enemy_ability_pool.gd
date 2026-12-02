class_name EnemyAbilityPool
extends RefCounted
## Fähigkeits-Pools der Gegner (Ticket #79): zieht die Fähigkeiten eines
## Gegners beim Erscheinen. Rein statisch, ohne Netzwerk; aufgerufen vom Host
## (Enemy._apply_data). Der Zufall kommt von außen (RandomNumberGenerator),
## damit Tests feste Ziehungen bekommen.
##
## Ablauf für einen Gegnertyp (gegner.csv) auf einer Stufe:
## 1. Pool der Rasse (Spalte familie), der Klasse (klasse) und des Rangs (rang)
##    aus faehigkeitspools.csv; Einträge mit stufe_min über der Stufe und
##    Gewicht 0 fallen weg.
## 2. Aus jedem Pool zug_rasse, zug_klasse bzw. zug_rang Fähigkeiten
##    (gegner_raenge.csv), gewichtet ohne Zurücklegen. Ist ein Pool kleiner
##    als die Zugzahl, kommen alle.
## 3. Die festen Fähigkeiten des Typs (Spalte faehigkeiten) kommen immer dazu.
## Ergebnis: Fähigkeits-IDs ohne doppelte, feste zuerst, dann Rasse, Klasse,
## Rang.

## Pool-Arten in der Reihenfolge des Ziehens → Spalte der Zugzahl.
const DRAW_COLUMNS := {"rasse": "zug_rasse", "klasse": "zug_klasse", "rang": "zug_rang"}


## Fähigkeiten für einen Gegnertyp auf einer Stufe (leer, wenn der Typ fehlt).
static func draw_for(enemy_id: StringName, level: int, rng: RandomNumberGenerator) -> PackedStringArray:
	var row := Data.gegner(enemy_id)
	var result := PackedStringArray()
	if row == null:
		return result
	for id: Variant in row.get_value("faehigkeiten", []):
		if not result.has(str(id)):
			result.append(str(id))
	var rank_id := String(row.get_value("rang", "normal"))
	var rank := Data.gegner_rang(rank_id)
	var keys := {
		"rasse": StringName(str(row.get_value("familie", ""))),
		"klasse": StringName(str(row.get_value("klasse", ""))),
		"rang": StringName(rank_id),
	}
	for art: String in DRAW_COLUMNS:
		var count := int(rank.get_value(DRAW_COLUMNS[art], 0)) if rank != null else 0
		for id in draw(pool_entries(art, keys[art], level), count, rng):
			if not result.has(id):
				result.append(id)
	return result


## Ziehbare Einträge eines Pools für eine Stufe: [[Fähigkeits-ID, Gewicht], …]
## in Tabellenreihenfolge (ohne stufe_min über level und ohne Gewicht 0).
static func pool_entries(art: String, key: StringName, level: int) -> Array:
	var result: Array = []
	if key == &"":
		return result
	for r: TableRow in Data.faehigkeitspool(art, key):
		var weight := float(r.get_value("gewicht", 1.0))
		if weight <= 0.0 or int(r.get_value("stufe_min", 1)) > level:
			continue
		result.append([str(r.get_value("faehigkeit", "")), weight])
	return result


## count Einträge gewichtet ohne Zurücklegen aus entries ([[ID, Gewicht], …]).
## Ist der Pool nicht größer als count, kommen alle (in Tabellenreihenfolge).
static func draw(entries: Array, count: int, rng: RandomNumberGenerator) -> PackedStringArray:
	var result := PackedStringArray()
	if count <= 0:
		return result
	if entries.size() <= count:
		for entry: Array in entries:
			result.append(str(entry[0]))
		return result
	var left := entries.duplicate()
	for i in count:
		var total := 0.0
		for entry: Array in left:
			total += float(entry[1])
		var roll := rng.randf() * total
		var index := left.size() - 1
		for j in left.size():
			roll -= float(left[j][1])
			if roll < 0.0:
				index = j
				break
		result.append(str(left[index][0]))
		left.remove_at(index)
	return result


## Rang-Auren (Spalte auren in gegner_raenge.csv) eines Gegnertyps als IDs.
static func rank_auras_for(enemy_id: StringName) -> PackedStringArray:
	var result := PackedStringArray()
	var row := Data.gegner(enemy_id)
	if row == null:
		return result
	var rank := Data.gegner_rang(String(row.get_value("rang", "normal")))
	if rank == null:
		return result
	for id: Variant in rank.get_value("auren", []):
		result.append(str(id))
	return result
