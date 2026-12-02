class_name EnemyDataCheck
extends RefCounted
## Datenprüfung der Spawngruppen (Ticket #36), aufgerufen von
## DataSet.load_all, sobald alle Tabellen einzeln fehlerfrei sind (wie
## ItemDataCheck). Arbeitet direkt auf dem DataSet.
##
## Fehler (der Stand ist ungültig):
## - stufe_min größer als stufe_max
## - selten_chance oder selten_zeit_* gesetzt, aber kein selten_gegner
## - nur eine der beiden Zeiten selten_zeit_min_s/selten_zeit_max_s gesetzt,
##   oder die kleinste größer als die größte
## - Fähigkeits-Pools (#79): Schlüssel passt nicht zur Art (Familie,
##   Gegnerklasse bzw. Rang), dieselbe Fähigkeit zweimal im selben Pool
## - Einsatz (#85, gegner_einsatz.csv): unbekannter Bedingungs-Typ, keine
##   Zahl, unbekannte Aura, spieler_min ohne spieler_radius bzw.
##   verbuendete_min ohne verbuendete_radius; Pool-Fähigkeit ohne Zeile
##   (auch Zauber und Kanäle, seit #86)
## - Warnflächen (#81, #90, AbilityData.warning, WarningData.validate): ohne
##   Flächen-Effekt (Kreis, Kegel, Linie), ohne zauberzeit, mit
##   castable_while_moving oder ohne werte.radius; Anker passt nicht zur Form
##   (AROUND_POINT nur mit TARGET_POINT, Kegel, Linie und AROUND_CASTER nur
##   mit CASTER); Kegel mit cone_angle außerhalb 1 bis 180, Linie ohne
##   line_width (Fehler in faehigkeitswerte.csv)
## Warnungen (der Stand bleibt gültig):
## - selten_gegner ohne Chance und ohne Zeit (erscheint nie)
## - Stufe ohne Zeile in gegner_stufenwerte.csv (es gilt die höchste
##   vorhandene darunter, siehe Enemy.level_row)

const TABLE := "spawngruppen"
const POOL_TABLE := "faehigkeitspools"
const USE_TABLE := "gegner_einsatz"
const AURA_FOLDER := "res://data/auras/"
const ABILITY_FOLDER := "res://data/abilities/"
const ABILITY_TABLE := "faehigkeitswerte"


static func check(data_set: DataSet) -> void:
	var file := "%s.csv" % TABLE
	var levels: Dictionary = {}
	for row: TableRow in data_set.get_rows("gegner_stufenwerte"):
		levels[int(row.get_value("stufe", 0))] = true
	for row: TableRow in data_set.get_rows(TABLE):
		var low := int(row.get_value("stufe_min", 1))
		var high := int(row.get_value("stufe_max", 1))
		if low > high:
			data_set.add_error(file, row.line, "stufe_min", "stufe_min (%d) ist größer als stufe_max (%d)." % [low, high])
			continue
		var rare := str(row.get_value("selten_gegner", ""))
		var chance := float(row.get_value("selten_chance", 0.0))
		var time_min := float(row.get_value("selten_zeit_min_s", 0.0))
		var time_max := float(row.get_value("selten_zeit_max_s", 0.0))
		if rare == "" and (chance > 0.0 or time_min > 0.0 or time_max > 0.0):
			data_set.add_error(file, row.line, "selten_gegner", "Chance oder Zeit für seltene Gegner ohne selten_gegner.")
		if (time_min > 0.0) != (time_max > 0.0):
			data_set.add_error(file, row.line, "selten_zeit_min_s",
					"selten_zeit_min_s und selten_zeit_max_s nur zusammen nutzen (oder beide 0).")
		elif time_min > time_max:
			data_set.add_error(file, row.line, "selten_zeit_min_s", "selten_zeit_min_s ist größer als selten_zeit_max_s.")
		if rare != "" and chance <= 0.0 and time_min <= 0.0:
			data_set.add_warning(file, row.line, "selten_gegner",
					"Seltener Gegner ohne selten_chance und ohne selten_zeit_* erscheint nie.")
		var wanted: Array[int] = []
		for level in range(low, high + 1):
			wanted.append(level)
		var rare_level := int(row.get_value("selten_stufe", 0))
		if rare != "" and rare_level > 0:
			wanted.append(rare_level)
		for level in wanted:
			if not levels.has(level):
				data_set.add_warning(file, row.line, "stufe_max",
						"Stufe %d fehlt in gegner_stufenwerte.csv, es gilt die höchste darunter." % level)
				break
	_check_pools(data_set)
	_check_use(data_set)
	_check_warnings(data_set)


## Warnflächen (#81, #90): Jede Fähigkeit mit AbilityData.warning braucht
## einen Flächen-Effekt (Kreis, Kegel oder Linie) mit passendem Anker und
## gültigem Winkel bzw. gültiger Breite, zauberzeit > 0 (Vorwarnzeit),
## werte.radius und darf nicht castable_while_moving sein. Gemeldet an ihrer
## Zeile in faehigkeitswerte.csv.
static func _check_warnings(data_set: DataSet) -> void:
	# Ohne geladene Fähigkeitswerte (z. B. Teilstände in Tests) nichts prüfen.
	if not data_set.tables.has(ABILITY_TABLE) or not DirAccess.dir_exists_absolute(ABILITY_FOLDER):
		return
	var file := "%s.csv" % ABILITY_TABLE
	for name in ResourceLoader.list_directory(ABILITY_FOLDER):
		if not name.ends_with(".tres"):
			continue
		var ability := load(ABILITY_FOLDER.path_join(name)) as AbilityData
		if ability == null or ability.warning == null:
			continue
		var row := data_set.get_row(ABILITY_TABLE, String(ability.id))
		for message in WarningData.validate(ability, row):
			data_set.add_error(file, row.line if row != null else 0, "zauberzeit",
					"%s: %s" % [ability.id, message])


## Einsatz der Gegner-Fähigkeiten (#85, gegner_einsatz.csv): bekannte
## Bedingungs-Typen, gültige Zahlen, vorhandene Auren, spieler_min mit
## spieler_radius und verbuendete_min mit verbuendete_radius. Jede Fähigkeit
## aus den Pools und aus gegner.csv (Spalte faehigkeiten) braucht eine Zeile,
## sonst setzt die KI sie nie ein. Seit #86 gilt das auch für Zauber und Kanäle.
static func _check_use(data_set: DataSet) -> void:
	var file := "%s.csv" % USE_TABLE
	var auras := data_set._get_folder_ids(AURA_FOLDER)
	var listed := {}
	for row: TableRow in data_set.get_rows(USE_TABLE):
		listed[str(row.get_value("faehigkeit", ""))] = true
		var conditions: Variant = row.get_value("bedingungen", {})
		for message in EnemyAbilityUse.validate(conditions):
			data_set.add_error(file, row.line, "bedingungen", message)
		for aura in EnemyAbilityUse.aura_ids(conditions):
			if TableReader.is_valid_id(aura) and not auras.is_empty() and not auras.has(aura):
				data_set.add_error(file, row.line, "bedingungen", "Aura ‚%s‘ gibt es nicht (%s)." % [aura, AURA_FOLDER])
	var needed := {}
	for row: TableRow in data_set.get_rows(POOL_TABLE):
		needed[str(row.get_value("faehigkeit", ""))] = ["%s.csv" % POOL_TABLE, row.line]
	for row: TableRow in data_set.get_rows("gegner"):
		for id: Variant in row.get_value("faehigkeiten", []):
			if not needed.has(str(id)):
				needed[str(id)] = ["gegner.csv", row.line]
	for id: String in needed:
		if listed.has(id):
			continue
		var where: Array = needed[id]
		data_set.add_error(where[0], where[1], "faehigkeit",
				"Fähigkeit ‚%s‘ hat keine Zeile in %s, die KI setzt sie nie ein." % [id, file])


## Fähigkeits-Pools (#79): Der Schlüssel muss zur Art passen (Familie aus
## familien.csv, Klasse aus gegnerklassen.csv, Rang aus gegner_raenge.csv);
## dieselbe Fähigkeit zweimal im selben Pool ist ein Fehler.
static func _check_pools(data_set: DataSet) -> void:
	var file := "%s.csv" % POOL_TABLE
	var keys := {
		"rasse": _ids(data_set, "familien", "familie"),
		"klasse": _ids(data_set, "gegnerklassen", "klasse"),
		"rang": _ids(data_set, "gegner_raenge", "rang"),
	}
	var labels := {"rasse": "Familie (familien.csv)", "klasse": "Gegnerklasse (gegnerklassen.csv)",
			"rang": "Rang (gegner_raenge.csv)"}
	var seen := {}
	for row: TableRow in data_set.get_rows(POOL_TABLE):
		var art := str(row.get_value("art", ""))
		var key := str(row.get_value("schluessel", ""))
		if keys.has(art) and not (keys[art] as Dictionary).has(key):
			data_set.add_error(file, row.line, "schluessel", "%s ‚%s‘ gibt es nicht." % [labels[art], key])
		var entry := "%s|%s|%s" % [art, key, str(row.get_value("faehigkeit", ""))]
		if seen.has(entry):
			data_set.add_error(file, row.line, "faehigkeit", "Fähigkeit ‚%s‘ steht zweimal im Pool %s ‚%s‘."
					% [str(row.get_value("faehigkeit", "")), art, key])
		seen[entry] = true


static func _ids(data_set: DataSet, table: String, column: String) -> Dictionary:
	var result := {}
	for row: TableRow in data_set.get_rows(table):
		result[str(row.get_value(column, ""))] = true
	return result
