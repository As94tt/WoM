class_name LootSimulator
extends RefCounted
## Prüfwerkzeug der Beute (Ticket #38): würfelt einen Gegner bzw. eine
## Beutetabelle beliebig oft (Standard 10.000 Kills) mit denselben Regeln wie
## im Spiel (LootRules, LootRoller) und wertet die Verteilung aus. Für
## Balancing und für Agenten, die neue Tabellen anlegen.
##
## Startparameter (headless, wie --daten-pruefen, Rückgabewert 0; 1 bei
## falscher Angabe):
##   --beute-simulieren=<gegner_id|tabelle:<id>>[,stufe=N][,anzahl=N][,klasse=<id>][,quest=<id>][,seed=N]
## Beispiel: godot --headless --path game -- --beute-simulieren=banditenhauptmann,anzahl=10000
## Ohne stufe gilt bei Gegnern die mittlere Stufe ihrer Spawngruppe (sonst 1),
## ohne klasse wird die Weltbeute nicht nach Klasse gefiltert. quest=<id>
## (#103, mehrfach erlaubt) würfelt so, als wäre die Quest aktiv und noch
## nichts gesammelt (Questbeute); ohne fällt keine Questbeute. Ein Gegner
## würfelt alles wie ein Kill (eigene, Familien-, Gebietsbeute ohne Gebiet,
## Weltbeute, Geld), „tabelle:<id>“ nur diese Tabelle.
## Dasselbe gibt es im Entwickler-Panel (Abschnitt „Beute“, LootDevSection).

const ARG := "--beute-simulieren"
const DEFAULT_COUNT := 10000
const MAX_COUNT := 1000000
const TOP_COUNT := 10


## Angabe zerlegen: {"target", "is_table", "level", "count", "class_id",
## "seed"} oder {"error": Text}.
static func parse_spec(text: String) -> Dictionary:
	var parts := text.strip_edges().split(",", false)
	if parts.is_empty():
		return {"error": "Kein Gegner angegeben (z. B. %s=wolf_jung)." % ARG}
	var target := parts[0].strip_edges()
	var spec := {"target": target, "is_table": target.begins_with(LootRoller.TABLE_PREFIX),
			"level": -1, "count": DEFAULT_COUNT, "class_id": &"", "seed": 1, "quests": {}}
	if spec["is_table"]:
		var table := StringName(target.substr(LootRoller.TABLE_PREFIX.length()))
		if Data.beutetabelle(table).is_empty():
			return {"error": "Beutetabelle ‚%s‘ gibt es nicht." % table}
		spec["target"] = table
	elif Data.gegner(StringName(target)) == null:
		return {"error": "Gegner ‚%s‘ gibt es nicht (gegner.csv)." % target}
	else:
		spec["target"] = StringName(target)
	for i in range(1, parts.size()):
		var pair := parts[i].strip_edges().split("=", true, 1)
		if pair.size() != 2:
			return {"error": "„%s“: erwartet name=wert." % parts[i]}
		var value := pair[1].strip_edges()
		match pair[0].strip_edges():
			"stufe":
				if not value.is_valid_int() or int(value) < 1:
					return {"error": "stufe muss eine Zahl ab 1 sein."}
				spec["level"] = int(value)
			"anzahl":
				if not value.is_valid_int() or int(value) < 1 or int(value) > MAX_COUNT:
					return {"error": "anzahl muss zwischen 1 und %d liegen." % MAX_COUNT}
				spec["count"] = int(value)
			"klasse":
				if Data.klassenausruestung(StringName(value)) == null:
					return {"error": "Klasse ‚%s‘ gibt es nicht." % value}
				spec["class_id"] = StringName(value)
			"quest":
				if Data.quest(StringName(value)) == null:
					return {"error": "Quest ‚%s‘ gibt es nicht (quests.csv)." % value}
				(spec["quests"] as Dictionary).merge(quest_context(StringName(value)))
			"seed":
				if not value.is_valid_int():
					return {"error": "seed muss eine Zahl sein."}
				spec["seed"] = int(value)
			_:
				return {"error": "Unbekannte Angabe „%s“ (stufe, anzahl, klasse, quest, seed)." % pair[0]}
	if int(spec["level"]) < 1:
		spec["level"] = 1 if spec["is_table"] else typical_level(spec["target"])
	return spec


## Questkontext wie PlayerQuests.host_loot_context für eine frisch
## angenommene Quest (alle Sammelziele fehlen ganz).
static func quest_context(quest_id: StringName) -> Dictionary:
	var missing: Dictionary = {}
	for goal: TableRow in Data.quest_ziele(quest_id):
		if QuestRules.is_collect(goal):
			missing[StringName(str(goal.get_value("ziel", "")))] = int(goal.get_value("anzahl", 1))
	return {quest_id: missing}


## Mittlere Stufe eines Gegners aus den Spawngruppen (seltene: selten_stufe),
## sonst 1.
static func typical_level(enemy_id: StringName) -> int:
	for row: TableRow in Data.rows("spawngruppen"):
		var weights: Dictionary = row.get_value("gegner", {})
		if weights.has(String(enemy_id)):
			@warning_ignore("integer_division")
			return (int(row.get_value("stufe_min", 1)) + int(row.get_value("stufe_max", 1))) / 2
		if str(row.get_value("selten_gegner", "")) == String(enemy_id):
			return maxi(1, int(row.get_value("selten_stufe", 1)))
	return 1


## Würfelt spec["count"] Kills und gibt die Auswertung zurück:
## {"spec", "kills", "empty", "money_total", "rarity_kills": {Seltenheit: Kills},
##  "item_kills": {id: Kills}, "item_counts": {id: Stück}}.
static func simulate(spec: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec.get("seed", 1))
	var kills := int(spec.get("count", DEFAULT_COUNT))
	var stats := {"spec": spec, "kills": kills, "empty": 0, "money_total": 0,
			"rarity_kills": {}, "item_kills": {}, "item_counts": {}}
	for i in kills:
		var loot: Dictionary
		if spec.get("is_table", false):
			loot = LootRules.roll_single_table(spec["target"], int(spec["level"]), spec["class_id"], rng,
					spec.get("quests", {}))
		else:
			loot = LootRules.roll_for(spec["target"], int(spec["level"]), &"", spec["class_id"], rng,
					spec.get("quests", {}))
		var money := int(loot["money"])
		var items: Array = loot["items"]
		stats["money_total"] = int(stats["money_total"]) + money
		if money <= 0 and items.is_empty():
			stats["empty"] = int(stats["empty"]) + 1
		var rarities: Dictionary = {}
		for item: Dictionary in items:
			var id: StringName = item["id"]
			stats["item_kills"][id] = int(stats["item_kills"].get(id, 0)) + 1
			stats["item_counts"][id] = int(stats["item_counts"].get(id, 0)) + int(item["count"])
			rarities[ItemInfo.rarity_id(id)] = true
		for rarity: StringName in rarities:
			stats["rarity_kills"][rarity] = int(stats["rarity_kills"].get(rarity, 0)) + 1
	return stats


## Auswertung als Textzeilen (Konsole, Entwickler-Panel).
static func report(stats: Dictionary) -> PackedStringArray:
	var spec: Dictionary = stats["spec"]
	var kills := maxi(1, int(stats["kills"]))
	var lines: PackedStringArray = []
	var what := "Tabelle %s" % spec["target"] if spec.get("is_table", false) else \
			"%s (%s)" % [Data.gegner(spec["target"]).get_value("name", spec["target"]), spec["target"]]
	lines.append("Beute-Simulation: %s, Stufe %d, %s Kills, Klasse %s, Seed %d" % [what, int(spec["level"]),
			StatFormat.grouped(int(stats["kills"])),
			spec["class_id"] if spec["class_id"] != &"" else "– (ohne Klassenfilter)", int(spec["seed"])])
	lines.append("Kills ohne Beute: %s" % _percent(int(stats["empty"]), kills))
	var average := float(stats["money_total"]) / kills
	lines.append("Durchschnittliches Geld: %s Kupfer (≈ %s)" % [String.num(average, 1).replace(".", ","),
			ItemInfo.money_text(roundi(average))])
	lines.append("Kills mit mindestens einem Gegenstand je Seltenheit:")
	var rarities: Array[TableRow] = []
	rarities.assign(Data.rows("seltenheiten"))
	rarities.sort_custom(func(a: TableRow, b: TableRow) -> bool:
		return int(a.get_value("reihenfolge", 0)) < int(b.get_value("reihenfolge", 0)))
	for rarity in rarities:
		var count := int(stats["rarity_kills"].get(StringName(rarity.id()), 0))
		lines.append("  %s: %s" % [rarity.get_value("name", rarity.id()), _percent(count, kills)])
	var ids: Array = stats["item_kills"].keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool:
		var ka := int(stats["item_kills"][a])
		var kb := int(stats["item_kills"][b])
		return ka > kb or (ka == kb and String(a) < String(b)))
	lines.append("Häufigste Gegenstände (Anteil der Kills, Ø Anzahl je Fund):")
	if ids.is_empty():
		lines.append("  –")
	for i in mini(TOP_COUNT, ids.size()):
		var id: StringName = ids[i]
		var found := int(stats["item_kills"][id])
		lines.append("  %s (%s, %s): %s, Ø %s" % [ItemInfo.display_name(id), id, ItemInfo.rarity_name(id),
				_percent(found, kills), String.num(float(stats["item_counts"][id]) / found, 2).replace(".", ",")])
	return lines


## Startparameter: simulieren, ausgeben, Rückgabewert (0 = gut, 1 = falsche Angabe).
static func run_command_line(text: String) -> int:
	var spec := parse_spec(text)
	if spec.has("error"):
		printerr("Beute-Simulation: " + str(spec["error"]))
		return 1
	for line in report(simulate(spec)):
		print(line)
	return 0


static func _percent(part: int, total: int) -> String:
	return "%s %%" % String.num(100.0 * part / maxi(1, total), 2).replace(".", ",")
