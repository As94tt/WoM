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
## - Bosskampf (#82, KI-Profil mit phasen bzw. raum_radius): raum_radius
##   negativ; erste Phase nicht leben_unter 100, leben_unter nicht streng
##   absteigend, leere Phase oder Zeile; Bedingungen wie bei gegner_einsatz
##   (auch phasenzeit_min, kampfzeit_min) mit Aura-Verweisen; Fähigkeit in
##   einsatz oder beim_start fehlt in res://data/abilities/ oder in der Spalte
##   faehigkeiten des Gegners; Phasen bei einem Gegner ohne Rang boss; feste
##   Fähigkeit eines Bosses, die in keiner Phase vorkommt (die Liste der
##   Phase ersetzt gegner_einsatz.csv)
## - Helfer rufen (#95, SummonEffect in einer Fähigkeit): enemy_id fehlt in
##   gegner.csv, count außerhalb 1 bis 8, abstand negativ, gerufener Gegner
##   mit Rang boss oder mit eigener Summon-Fähigkeit (keine Helfer von Helfern)
## - Hilferuf und Flucht (#80, KI-Profil): hilferuf_radius nicht positiv,
##   Schwellen außerhalb 0 bis 100, Fluchtdauer oder -strecke ungültig,
##   hilferuf_spruch bzw. flucht_spruch fehlt in sprueche.csv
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
const PROFILE_FOLDER := "res://data/ai_profiles/"
const SPEECH_TABLE := "sprueche"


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
	_check_bosses(data_set)
	_check_summons(data_set)


## Helfer rufen (#95): Jede Fähigkeit mit SummonEffect in res://data/abilities/
## prüfen (summon_errors). Gemeldet an ihrer Zeile in faehigkeitswerte.csv.
static func _check_summons(data_set: DataSet) -> void:
	if not data_set.tables.has("gegner") or not DirAccess.dir_exists_absolute(ABILITY_FOLDER):
		return
	var summoners := {}
	var abilities: Array[AbilityData] = []
	for name in ResourceLoader.list_directory(ABILITY_FOLDER):
		if not name.ends_with(".tres"):
			continue
		var ability := load(ABILITY_FOLDER.path_join(name)) as AbilityData
		if ability != null and not summon_effects(ability).is_empty():
			summoners[String(ability.id)] = true
			abilities.append(ability)
	var enemies := {}
	for row: TableRow in data_set.get_rows("gegner"):
		enemies[row.id()] = row
	var pools: Array = []
	for row: TableRow in data_set.get_rows(POOL_TABLE):
		pools.append([str(row.get_value("art", "")), str(row.get_value("schluessel", "")),
				str(row.get_value("faehigkeit", ""))])
	var file := "%s.csv" % ABILITY_TABLE
	for ability in abilities:
		var row := data_set.get_row(ABILITY_TABLE, String(ability.id))
		for message in summon_errors(ability, enemies, pools, summoners):
			data_set.add_error(file, row.line if row != null else 0, "werte", message)


## Alle SummonEffect einer Fähigkeit (#95).
static func summon_effects(ability: AbilityData) -> Array[SummonEffect]:
	var result: Array[SummonEffect] = []
	for effect in ability.effects:
		if effect is SummonEffect:
			result.append(effect)
	return result


## Fehler der SummonEffect einer Fähigkeit (#95): unbekannte enemy_id, count
## außerhalb 1 bis 8, abstand negativ, gerufener Gegner mit Rang boss oder
## mit eigener Summon-Fähigkeit (feste Fähigkeit oder aus einem Pool seiner
## Familie, Klasse bzw. seines Rangs; keine Helfer von Helfern).
## enemies: ID → TableRow aus gegner.csv; pools: [art, schluessel,
## faehigkeit] aus faehigkeitspools.csv; summoners: IDs der Fähigkeiten mit
## SummonEffect. Auch für Tests.
static func summon_errors(ability: AbilityData, enemies: Dictionary, pools: Array,
		summoners: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	for effect in summon_effects(ability):
		var id := String(effect.enemy_id)
		if effect.count < 1 or effect.count > SummonEffect.MAX_COUNT:
			errors.append("%s: count %d liegt nicht zwischen 1 und %d." % [ability.id, effect.count, SummonEffect.MAX_COUNT])
		if effect.abstand < 0.0:
			errors.append("%s: abstand darf nicht negativ sein (%s)." % [ability.id, effect.abstand])
		if not enemies.has(id):
			errors.append("%s: Gegner ‚%s‘ gibt es nicht (gegner.csv)." % [ability.id, id])
			continue
		var row: TableRow = enemies[id]
		if str(row.get_value("rang", "")) == "boss":
			errors.append("%s: Gegner ‚%s‘ hat Rang boss und darf nicht gerufen werden." % [ability.id, id])
		var own: Array[String] = []
		for fixed: Variant in row.get_value("faehigkeiten", []):
			own.append(str(fixed))
		var keys := {"rasse": str(row.get_value("familie", "")), "klasse": str(row.get_value("klasse", "")),
				"rang": str(row.get_value("rang", ""))}
		for entry: Array in pools:
			if keys.get(entry[0], null) == entry[1]:
				own.append(entry[2])
		for other in own:
			if summoners.has(other):
				errors.append("%s: Der gerufene Gegner ‚%s‘ ruft selbst Helfer (%s), keine Helfer von Helfern."
						% [ability.id, id, other])
				break
	return errors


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
		# Bosse mit Phasen (#82): Die Liste der Phase gilt, siehe _check_bosses.
		var profile := _profile(str(row.get_value("ki_profil", "")))
		if profile != null and profile.has_phases():
			continue
		for id: Variant in row.get_value("faehigkeiten", []):
			if not needed.has(str(id)):
				needed[str(id)] = ["gegner.csv", row.line]
	for id: String in needed:
		if listed.has(id):
			continue
		var where: Array = needed[id]
		data_set.add_error(where[0], where[1], "faehigkeit",
				"Fähigkeit ‚%s‘ hat keine Zeile in %s, die KI setzt sie nie ein." % [id, file])


## Bosskampf (#82): Profile mit Phasen bzw. Boss-Raum und die Gegner, die
## sie nutzen. Fehler am Profil stehen unter ai_profiles/<id>.tres (Zeile 0),
## Fehler zum Gegner an seiner Zeile in gegner.csv.
static func _check_bosses(data_set: DataSet) -> void:
	if not DirAccess.dir_exists_absolute(PROFILE_FOLDER):
		return
	var abilities := data_set._get_folder_ids(ABILITY_FOLDER)
	var auras := data_set._get_folder_ids(AURA_FOLDER)
	var lines := _ids(data_set, SPEECH_TABLE, "id")
	var check_lines := data_set.tables.has(SPEECH_TABLE)
	for name in ResourceLoader.list_directory(PROFILE_FOLDER):
		if not name.ends_with(".tres"):
			continue
		var profile := load(PROFILE_FOLDER.path_join(name)) as AiProfileData
		if profile == null:
			continue
		for message in profile_errors(profile, abilities, auras):
			data_set.add_error("ai_profiles/%s" % name, 0, "phasen", message)
		for message in help_flight_errors(profile, lines, check_lines):
			data_set.add_error("ai_profiles/%s" % name, 0, "hilferuf/flucht", message)
	for row: TableRow in data_set.get_rows("gegner"):
		for message in enemy_boss_errors(row, _profile(str(row.get_value("ki_profil", "")))):
			data_set.add_error("gegner.csv", row.line, "faehigkeiten", message)


## Fehler eines Gegners zu seinem Boss-Profil (#82): Phasen nur bei Rang
## boss, jede Fähigkeit der Phasen steht in faehigkeiten und jede feste
## Fähigkeit in mindestens einer Phase. Auch für Tests.
static func enemy_boss_errors(row: TableRow, profile: AiProfileData) -> PackedStringArray:
	var errors := PackedStringArray()
	if profile == null or not profile.has_phases():
		return errors
	if str(row.get_value("rang", "")) != "boss":
		errors.append("KI-Profil ‚%s‘ hat Phasen, die nur Gegner mit Rang boss haben dürfen." % profile.id)
	var fixed := {}
	for id: Variant in row.get_value("faehigkeiten", []):
		fixed[str(id)] = true
	var used := {}
	for phase in profile.phasen:
		if phase == null:
			continue
		var ids: Array[String] = []
		for use in phase.einsatz:
			if use != null:
				ids.append(String(use.faehigkeit))
		for id in phase.beim_start:
			ids.append(String(id))
		for id in ids:
			used[id] = true
			if id != "" and not fixed.has(id):
				errors.append("Fähigkeit ‚%s‘ aus Phase ‚%s‘ (KI-Profil %s) fehlt in faehigkeiten." % [id, phase.id, profile.id])
	for id: String in fixed:
		if not used.has(id):
			errors.append("Fähigkeit ‚%s‘ steht in keiner Phase des KI-Profils %s, die KI setzt sie nie ein." % [id, profile.id])
	return errors


## Fehler eines KI-Profils (#82): raum_radius, Reihenfolge der Phasen,
## Bedingungen und Verweise. abilities und auras: bekannte IDs (leer = nicht
## prüfen). Auch für Tests.
static func profile_errors(profile: AiProfileData, abilities: Dictionary, auras: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	if profile.raum_radius < 0.0:
		errors.append("raum_radius darf nicht negativ sein (%s)." % profile.raum_radius)
	var previous := INF
	for i in profile.phasen.size():
		var phase := profile.phasen[i]
		if phase == null:
			errors.append("Phase %d ist leer." % (i + 1))
			continue
		var label := "Phase %d (%s)" % [i + 1, phase.id]
		if i == 0 and not is_equal_approx(phase.leben_unter, 100.0):
			errors.append("%s: Die erste Phase braucht leben_unter 100 (ist %s)." % [label, phase.leben_unter])
		elif i > 0 and phase.leben_unter >= previous:
			errors.append("%s: leben_unter (%s) muss kleiner sein als in der Phase davor (%s)."
					% [label, phase.leben_unter, previous])
		previous = phase.leben_unter
		for use in phase.einsatz:
			if use == null:
				errors.append("%s: leere Zeile in einsatz." % label)
				continue
			var id := String(use.faehigkeit)
			if not abilities.is_empty() and not abilities.has(id):
				errors.append("%s: Fähigkeit ‚%s‘ gibt es nicht (%s)." % [label, id, ABILITY_FOLDER])
			for message in EnemyAbilityUse.validate(use.bedingungen):
				errors.append("%s, %s: %s" % [label, id, message])
			for aura in EnemyAbilityUse.aura_ids(use.bedingungen):
				if TableReader.is_valid_id(aura) and not auras.is_empty() and not auras.has(aura):
					errors.append("%s, %s: Aura ‚%s‘ gibt es nicht (%s)." % [label, id, aura, AURA_FOLDER])
		for id in phase.beim_start:
			if not abilities.is_empty() and not abilities.has(String(id)):
				errors.append("%s: Fähigkeit ‚%s‘ in beim_start gibt es nicht (%s)." % [label, id, ABILITY_FOLDER])
	return errors


## Fehler zu Hilferuf und Flucht eines KI-Profils (#80): Radius, Schwellen,
## Dauer und Strecke, Verweise auf sprueche.csv. lines: bekannte Spruch-IDs;
## check_lines false = Verweise nicht prüfen (Datensatz ohne sprueche.csv,
## z. B. in Tests). Auch für Tests.
static func help_flight_errors(profile: AiProfileData, lines: Dictionary,
		check_lines := true) -> PackedStringArray:
	var errors := PackedStringArray()
	if profile.hilferuf:
		if profile.hilferuf_radius <= 0.0:
			errors.append("hilferuf_radius muss größer als 0 sein (%s)." % profile.hilferuf_radius)
		if profile.hilferuf_ab_leben <= 0.0 or profile.hilferuf_ab_leben > 100.0:
			errors.append("hilferuf_ab_leben muss zwischen 0 und 100 liegen (%s)." % profile.hilferuf_ab_leben)
	if profile.flucht_ab_leben < 0.0 or profile.flucht_ab_leben > 100.0:
		errors.append("flucht_ab_leben muss zwischen 0 und 100 liegen (%s)." % profile.flucht_ab_leben)
	if profile.has_flight():
		if profile.flucht_dauer_min <= 0.0 or profile.flucht_dauer_max < profile.flucht_dauer_min:
			errors.append("Fluchtdauer: 0 < flucht_dauer_min ≤ flucht_dauer_max (ist %s bis %s)."
					% [profile.flucht_dauer_min, profile.flucht_dauer_max])
		if profile.flucht_strecke <= 0.0:
			errors.append("flucht_strecke muss größer als 0 sein (%s)." % profile.flucht_strecke)
	for field: String in ["hilferuf_spruch", "flucht_spruch"]:
		var id := String(profile.get(field))
		if check_lines and id != "" and not lines.has(id):
			errors.append("%s: Spruch ‚%s‘ gibt es nicht in %s.csv." % [field, id, SPEECH_TABLE])
	return errors


## KI-Profil aus der Spalte ki_profil (leer = standard) oder null, ohne
## Warnung (fehlende Profile meldet die Spalte ki_profil selbst).
static func _profile(profile_id: String) -> AiProfileData:
	var path := PROFILE_FOLDER + (profile_id if profile_id != "" else String(AiProfileData.DEFAULT_ID)) + ".tres"
	return load(path) as AiProfileData if ResourceLoader.exists(path) else null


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
