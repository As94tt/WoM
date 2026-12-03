class_name EnemyAbilityUse
extends RefCounted
## Einsatz der Gegner-Fähigkeiten nach Prioritätenliste (Ticket #85, Zauber
## und Kanäle seit #86). Rein
## statisch, ohne Netzwerk; aufgerufen vom Host (EnemyAi im Zielwahl-Takt).
##
## Daten: gegner_einsatz.csv (Data.gegner_einsatzliste), eine Zeile je
## Fähigkeit mit prioritaet (kleiner zuerst) und bedingungen (typ:wert, mit |
## verbunden, alle müssen stimmen, leer = immer).
##
## Bedingungs-Typen:
##   leben_unter        eigenes Leben unter X %
##   ziel_leben_unter   Leben des Ziels unter X %
##   ziel_abstand_min   Ziel mindestens X m entfernt (Rand zu Rand)
##   ziel_abstand_max   Ziel höchstens X m entfernt (Rand zu Rand)
##   spieler_min        mindestens X lebende Spieler im spieler_radius
##   verbuendete_min    mindestens X lebende Gegner (ohne den Wirker) im
##                      verbuendete_radius
##   selbst_ohne_aura   der Gegner hat die Aura (ID) nicht
##   ziel_ohne_aura     das Ziel hat die Aura (ID) nicht
##   ziel_zaubert       1 = Ziel ist ein zaubernder Spieler der Bedrohungsliste
##   phasenzeit_min     Bosskampf (#82): mindestens X Sekunden seit Beginn
##                      der aktuellen Phase (BossEncounter)
##   kampfzeit_min      Bosskampf (#82): mindestens X Sekunden seit
##                      Kampfbeginn (BossEncounter)
## spieler_radius und verbuendete_radius sind keine eigenen Bedingungen,
## sondern gehören zu spieler_min bzw. verbuendete_min.
##
## Bosse mit Phasen (#82): Statt gegner_einsatz.csv gilt die Liste der
## aktuellen Phase (BossPhaseData.einsatz, list_for).
##
## Auswahl (choose): die gezogenen Fähigkeiten des Gegners in der Reihenfolge
## der Liste, alle Wirkarten (Sofort, Zauberzeit, Kanal; #86). Die erste,
## deren Bedingungen stimmen und für die UnitCaster.check OK meldet
## (Abklingzeit, globaler Cooldown, Reichweite, Blickrichtung, gesperrte
## Schule, Stille …), gewinnt. Ist allow_casts aus (der Gegner weicht gerade
## zurück), werden Zauber und Kanäle ohne castable_while_moving übersprungen.
## Ziel ist das Bedrohungsziel; mit ziel_zaubert:1 ein zaubernder Spieler der
## Bedrohungsliste. Fähigkeiten ohne Ziel (Schrei, Sprint …) wirken trotzdem
## auf den Gegner selbst bzw. um ihn herum (UnitCaster löst das Ziel auf).

## Bekannte Typen → Art des Werts: "zahl", "aura" oder "schalter".
const TYPES := {
	"leben_unter": "zahl",
	"ziel_leben_unter": "zahl",
	"ziel_abstand_min": "zahl",
	"ziel_abstand_max": "zahl",
	"spieler_min": "zahl",
	"spieler_radius": "zahl",
	"verbuendete_min": "zahl",
	"verbuendete_radius": "zahl",
	"selbst_ohne_aura": "aura",
	"ziel_ohne_aura": "aura",
	"ziel_zaubert": "schalter",
	"phasenzeit_min": "zahl",
	"kampfzeit_min": "zahl",
}
## Typen, die einen zweiten Typ brauchen (Anzahl → Radius).
const PAIRED := {"spieler_min": "spieler_radius", "verbuendete_min": "verbuendete_radius"}
## Reihenfolge, in der die Bedingungen geprüft und beschrieben werden.
const ORDER: Array[String] = ["phasenzeit_min", "kampfzeit_min", "leben_unter", "ziel_leben_unter", "ziel_abstand_min", "ziel_abstand_max",
		"spieler_min", "verbuendete_min", "selbst_ohne_aura", "ziel_ohne_aura", "ziel_zaubert"]


## Bedingungen aus der Tabelle (Werte-Paare als Dictionary) oder als Text
## („typ:wert|typ:wert“) in typisierte Werte umwandeln: Zahlen als float,
## Aura-IDs als StringName, ziel_zaubert als bool. Unbekannte Typen und
## ungültige Werte fallen weg (die Datenprüfung meldet sie, siehe validate).
static func parse(value: Variant) -> Dictionary:
	var pairs := _pairs(value)
	var result := {}
	for key: String in pairs:
		if not TYPES.has(key):
			continue
		var text := str(pairs[key]).strip_edges()
		match TYPES[key]:
			"zahl":
				var number := text.replace(",", ".")
				if number.is_valid_float():
					result[key] = number.to_float()
			"aura":
				if text != "":
					result[key] = StringName(text)
			"schalter":
				result[key] = text == "1" or text == "ja"
	return result


## Fehler in den Bedingungen einer Zeile (für die Datenprüfung), ohne
## Aura-Verweise (die prüft EnemyDataCheck gegen res://data/auras/).
static func validate(value: Variant) -> PackedStringArray:
	var pairs := _pairs(value)
	var errors := PackedStringArray()
	for key: String in pairs:
		var text := str(pairs[key]).strip_edges()
		if not TYPES.has(key):
			errors.append("Unbekannter Bedingungs-Typ ‚%s‘ (erlaubt: %s)." % [key, ", ".join(PackedStringArray(TYPES.keys()))])
			continue
		match TYPES[key]:
			"zahl":
				var number := text.replace(",", ".")
				if not number.is_valid_float():
					errors.append("Wert von ‚%s‘ ist keine Zahl: ‚%s‘." % [key, text])
				elif number.to_float() < 0.0:
					errors.append("Wert von ‚%s‘ darf nicht negativ sein." % key)
			"aura":
				if not TableReader.is_valid_id(text):
					errors.append("Wert von ‚%s‘ ist keine gültige Aura-ID: ‚%s‘." % [key, text])
			"schalter":
				if text != "1":
					errors.append("‚%s‘ kennt nur den Wert 1." % key)
	for key: String in PAIRED:
		var partner: String = PAIRED[key]
		if pairs.has(key) and not pairs.has(partner):
			errors.append("‚%s‘ braucht ‚%s‘." % [key, partner])
		elif pairs.has(partner) and not pairs.has(key):
			errors.append("‚%s‘ ohne ‚%s‘ hat keine Wirkung." % [partner, key])
	return errors


## Aura-IDs in den Bedingungen (für die Datenprüfung).
static func aura_ids(value: Variant) -> PackedStringArray:
	var pairs := _pairs(value)
	var result := PackedStringArray()
	for key: String in pairs:
		if TYPES.get(key, "") == "aura":
			result.append(str(pairs[key]).strip_edges())
	return result


## Stimmen alle Bedingungen? Gibt [ok, Begründung] zurück. Bei Erfolg nennt
## die Begründung alle Bedingungen mit dem gemessenen Wert (z. B.
## „ziel_abstand_min 8 ≤ 12,4“), sonst die erste, die nicht stimmt.
static func check_conditions(enemy: Unit, target: Unit, conditions: Dictionary) -> Array:
	if conditions.is_empty():
		return [true, "ohne Bedingung"]
	var parts := PackedStringArray()
	for key in ORDER:
		if not conditions.has(key):
			continue
		var result := _check_one(enemy, target, key, conditions)
		if not result[0]:
			return [false, result[1]]
		parts.append(result[1])
	return [true, ", ".join(parts)]


## Host: erste einsetzbare Fähigkeit des Gegners nach der Prioritätenliste.
## Gibt {ability, target, reason} zurück („reason“ = „Name: Begründung“) oder
## ein leeres Dictionary, wenn keine passt. list: eigene, schon sortierte
## Zeilen (Tests); leer = list_for(enemy). allow_casts: Zauber und
## Kanäle erlaubt (aus, solange der Gegner läuft und nicht anhalten will).
static func choose(enemy: Enemy, target: Unit, list: Array[TableRow] = [], allow_casts := true) -> Dictionary:
	var caster := enemy.get_caster_node() if enemy != null else null
	if caster == null or enemy.is_dead():
		return {}
	var known := enemy.get_ability_ids()
	if known.is_empty():
		return {}
	if list.is_empty():
		list = list_for(enemy)
	for row: TableRow in list:
		var id := str(row.get_value("faehigkeit", ""))
		if not known.has(id):
			continue
		var ability := GameData.get_ability(StringName(id))
		if ability == null:
			continue
		if not allow_casts and not ability.castable_while_moving 				and caster.get_cast_type(ability) != AbilityData.CastType.INSTANT:
			continue
		var conditions := parse(row.get_value("bedingungen", {}))
		var candidates: Array[Unit] = []
		if bool(conditions.get("ziel_zaubert", false)):
			candidates = casting_targets(enemy)
		elif target != null:
			candidates.append(target)
		for candidate in candidates:
			var result := check_conditions(enemy, candidate, conditions)
			if not result[0]:
				continue
			if caster.check(ability, candidate)[0] != AbilityError.Code.OK:
				continue
			return {"ability": ability, "target": candidate, "reason": "%s: %s" % [ability.display_name, result[1]]}
	return {}


## Prioritätenliste des Gegners: bei einem Bosskampf mit Phasen (#82) die der
## aktuellen Phase, sonst gegner_einsatz.csv (Data.gegner_einsatzliste).
static func list_for(enemy: Enemy) -> Array[TableRow]:
	if enemy != null and enemy.is_boss_encounter():
		return enemy.get_boss().get_use_rows()
	return Data.gegner_einsatzliste()


## Zaubernde, lebende Spieler auf der Bedrohungsliste des Gegners, höchste
## Bedrohung zuerst.
static func casting_targets(enemy: Unit) -> Array[Unit]:
	var result: Array[Unit] = []
	var combat := enemy.get_combat()
	if combat == null:
		return result
	var entries: Array = []
	var threat := combat.get_threat()
	for key: String in threat:
		var unit := Unit.from_path(enemy.get_tree(), NodePath(key))
		if unit == null or unit.is_dead() or not unit.is_player_unit():
			continue
		var caster := unit.get_caster_node()
		if caster == null or not caster.is_casting():
			continue
		entries.append([float(threat[key]), unit])
	entries.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for entry: Array in entries:
		result.append(entry[1])
	return result


## Lebende Spieler im Umkreis (Rand zu Rand) um den Gegner.
static func count_players(enemy: Unit, radius: float) -> int:
	var count := 0
	for unit in Unit.all_units(enemy.get_tree()):
		if unit.is_player_unit() and not unit.is_dead() and enemy.distance_to_unit(unit) <= radius:
			count += 1
	return count


## Lebende Gegner im Umkreis (Rand zu Rand) um den Gegner, ohne ihn selbst.
static func count_allies(enemy: Unit, radius: float) -> int:
	var count := 0
	for unit in Unit.all_units(enemy.get_tree()):
		if unit is Enemy and unit != enemy and not unit.is_dead() and enemy.distance_to_unit(unit) <= radius:
			count += 1
	return count


# --- Intern ------------------------------------------------------------------

## [ok, Text] für eine Bedingung.
static func _check_one(enemy: Unit, target: Unit, key: String, conditions: Dictionary) -> Array:
	var value: Variant = conditions[key]
	match key:
		"leben_unter":
			var health := EffectCondition._health_percent(enemy)
			return [health < float(value), "leben_unter %s %s %s %%" % [_num(value), ">" if health < float(value) else "≤", _num(health)]]
		"ziel_leben_unter":
			if not _valid(target):
				return [false, "ziel_leben_unter: kein Ziel"]
			var health := EffectCondition._health_percent(target)
			return [health < float(value), "ziel_leben_unter %s %s %s %%" % [_num(value), ">" if health < float(value) else "≤", _num(health)]]
		"ziel_abstand_min":
			if not _valid(target):
				return [false, "ziel_abstand_min: kein Ziel"]
			var distance := enemy.distance_to_unit(target)
			var ok := distance >= float(value)
			return [ok, "ziel_abstand_min %s %s %s" % [_num(value), "≤" if ok else ">", _num(distance)]]
		"ziel_abstand_max":
			if not _valid(target):
				return [false, "ziel_abstand_max: kein Ziel"]
			var distance := enemy.distance_to_unit(target)
			var ok := distance <= float(value)
			return [ok, "ziel_abstand_max %s %s %s" % [_num(value), "≥" if ok else "<", _num(distance)]]
		"spieler_min":
			var radius := float(conditions.get("spieler_radius", 0.0))
			var count := count_players(enemy, radius)
			var ok := count >= int(value)
			return [ok, "spieler_min %s %s %d (%s m)" % [_num(value), "≤" if ok else ">", count, _num(radius)]]
		"verbuendete_min":
			var radius := float(conditions.get("verbuendete_radius", 0.0))
			var count := count_allies(enemy, radius)
			var ok := count >= int(value)
			return [ok, "verbuendete_min %s %s %d (%s m)" % [_num(value), "≤" if ok else ">", count, _num(radius)]]
		"selbst_ohne_aura":
			var combat := enemy.get_combat()
			var ok := combat == null or combat.get_stacks(StringName(value)) <= 0
			return [ok, "selbst_ohne_aura %s%s" % [value, "" if ok else " (hat sie)"]]
		"ziel_ohne_aura":
			if not _valid(target):
				return [false, "ziel_ohne_aura: kein Ziel"]
			var combat := target.get_combat()
			var ok := combat == null or combat.get_stacks(StringName(value)) <= 0
			return [ok, "ziel_ohne_aura %s%s" % [value, "" if ok else " (hat sie)"]]
		"phasenzeit_min", "kampfzeit_min":
			var boss := (enemy as Enemy).get_boss() if enemy is Enemy and (enemy as Enemy).is_boss_encounter() else null
			var seconds := 0.0
			if boss != null:
				seconds = boss.get_phase_time() if key == "phasenzeit_min" else boss.get_fight_time()
			var ok := seconds >= float(value)
			return [ok, "%s %s %s %s s" % [key, _num(value), "≤" if ok else ">", _num(seconds)]]
		"ziel_zaubert":
			if not bool(value):
				return [true, "ziel_zaubert 0"]
			if not _valid(target):
				return [false, "ziel_zaubert: kein Ziel"]
			var caster := target.get_caster_node()
			var ok := target.is_player_unit() and caster != null and caster.is_casting()
			return [ok, "ziel_zaubert %s%s" % [target.get_unit_name(), "" if ok else " (zaubert nicht)"]]
	return [false, "unbekannt: %s" % key]


static func _valid(unit: Unit) -> bool:
	return unit != null and is_instance_valid(unit) and not unit.is_dead()


static func _pairs(value: Variant) -> Dictionary:
	if value is Dictionary:
		return value
	var result := {}
	for part in str(value).split("|"):
		var pair := part.strip_edges()
		var sep := pair.find(":")
		if sep <= 0:
			continue
		result[pair.substr(0, sep).strip_edges()] = pair.substr(sep + 1).strip_edges()
	return result


## Zahl mit höchstens einer Nachkommastelle und Komma, z. B. 12,4 oder 8.
static func _num(value: Variant) -> String:
	var number := snappedf(float(value), 0.1)
	if is_equal_approx(number, roundf(number)):
		return str(int(roundf(number)))
	return ("%.1f" % number).replace(".", ",")
