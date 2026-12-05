class_name LootConditions
extends RefCounted
## Bedingungen der Beutetabellen (Ticket #38), Spalte „bedingung“ in
## beutetabellen.csv. Höchstens eine Bedingung je Zeile; leer = immer erfüllt.
##
## Schreibweise:
##   stufe>=N      Stufe des Gegners mindestens N
##   stufe<=N      Stufe des Gegners höchstens N
##   klasse=<id>   Klasse des Plündernden (ID aus res://data/classes/)
##   quest=<id>    Questbeute (#103): nur mit aktiver Quest <id> des
##                 Plündernden, solange für den Gegenstand der Zeile noch
##                 etwas fehlt (Sammelziel nicht erfüllt). Bei tabelle:<id>
##                 genügt „Quest aktiv“. Ist der Gegenstand kein Sammelziel
##                 der Quest, gilt sie als nicht erfüllt (Datenprüfung warnt).
##
## Kontext (Dictionary) beim Würfeln: „level“ (Stufe des Gegners, int),
## „class_id“ (Klasse des Plündernden, StringName; leer = unbekannt, dann gilt
## klasse= als nicht erfüllt), „quests“ (aktive Quests des Plündernden:
## {Quest-ID: {Gegenstands-ID: fehlende Anzahl}}, PlayerQuests.host_loot_context;
## fehlt = keine Quest aktiv) und „item“ (Eintrag der gerade geprüften Zeile,
## setzt LootRoller).

const KIND_LEVEL_MIN := &"stufe_min"
const KIND_LEVEL_MAX := &"stufe_max"
const KIND_CLASS := &"klasse"
const KIND_QUEST := &"quest"

const ID_PATTERN := "^[a-z0-9_]+$"

static var _id_regex: RegEx = null


## Zerlegt die Bedingung: {} für leer, {"error": Text} bei falscher
## Schreibweise, sonst {"kind": KIND_*, "value": int bzw. StringName}.
static func parse(text: String) -> Dictionary:
	var condition := text.strip_edges().replace(" ", "")
	if condition == "":
		return {}
	for entry: Array in [["stufe>=", KIND_LEVEL_MIN], ["stufe<=", KIND_LEVEL_MAX]]:
		var prefix: String = entry[0]
		if condition.begins_with(prefix):
			var number := condition.substr(prefix.length())
			if not number.is_valid_int() or int(number) < 1:
				return {"error": "„%s“: nach %s muss eine Stufe ab 1 stehen." % [text, prefix]}
			return {"kind": entry[1], "value": int(number)}
	for entry: Array in [["klasse=", KIND_CLASS], ["quest=", KIND_QUEST]]:
		var prefix: String = entry[0]
		if condition.begins_with(prefix):
			var id := condition.substr(prefix.length())
			if not _is_id(id):
				return {"error": "„%s“: nach %s muss eine ID stehen (Kleinbuchstaben, Ziffern, _)." % [text, prefix]}
			return {"kind": entry[1], "value": StringName(id)}
	return {"error": "„%s“ ist keine bekannte Bedingung (stufe>=N, stufe<=N, klasse=<id>, quest=<id>)." % text}


## Leer = Schreibweise in Ordnung, sonst die Fehlermeldung.
static func validate(text: String) -> String:
	return str(parse(text).get("error", ""))


## true, wenn die Bedingung im Kontext erfüllt ist (leer = immer). Falsche
## Schreibweise gilt als nicht erfüllt (die Datenprüfung meldet sie).
static func is_met(text: String, context: Dictionary) -> bool:
	var condition := parse(text)
	if condition.is_empty():
		return true
	if condition.has("error"):
		return false
	match condition["kind"]:
		KIND_LEVEL_MIN:
			return int(context.get("level", 1)) >= int(condition["value"])
		KIND_LEVEL_MAX:
			return int(context.get("level", 1)) <= int(condition["value"])
		KIND_CLASS:
			return StringName(context.get("class_id", &"")) == condition["value"]
		KIND_QUEST:
			return _quest_met(condition["value"], context)
	return false


## quest=<id>: Quest aktiv und (außer bei tabelle:<id>) für „item“ fehlt
## noch etwas.
static func _quest_met(quest_id: StringName, context: Dictionary) -> bool:
	var quests: Variant = context.get("quests", {})
	if not quests is Dictionary:
		return false
	var missing: Variant = _get_id(quests as Dictionary, quest_id)
	if not missing is Dictionary:
		return false
	var item := str(context.get("item", ""))
	if item.begins_with(LootRoller.TABLE_PREFIX):
		return true
	return int(_get_id(missing as Dictionary, StringName(item), 0)) > 0


## Wert zu einer ID, egal ob als StringName oder String gespeichert.
static func _get_id(values: Dictionary, id: StringName, default: Variant = null) -> Variant:
	if values.has(id):
		return values[id]
	return values.get(String(id), default)


static func _is_id(value: String) -> bool:
	if _id_regex == null:
		_id_regex = RegEx.create_from_string(ID_PATTERN)
	return _id_regex.search(value) != null
