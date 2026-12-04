class_name LootDevSection
extends Node
## Abschnitt „Beute“ im Entwickler-Panel (Ticket #38). Rein lokal, nichts
## davon ändert fremde Beute:
## - „Ziel: Beute simulieren“: würfelt den gewählten Gegner (Typ und Stufe)
##   mit der eigenen Klasse 10.000-mal wie das Prüfwerkzeug
##   (LootSimulator, --beute-simulieren) und zeigt die Verteilung.
## - „Alle Test-Gegner simulieren“: dasselbe kurz für jeden Gegnertyp in
##   gegner.csv (ausführlich in der Konsole).
## - „Inventar mit Plunder füllen“: füllt jeden freien Platz mit vollen
##   Stapeln Plunder, um „Inventar ist voll.“ beim Plündern zu testen
##   (leeren: Abschnitt „Inventar“).

const KILLS := 10000
const FILLER_ITEM := &"zahn_zerbrochen"

var _world: GameWorld = null
var _info: Label = null


func setup(panel: DevPanel, world: GameWorld) -> void:
	_world = world
	var section := panel.add_section("Beute")
	panel.add_button(section, "Ziel: Beute simulieren (%s Kills)" % StatFormat.grouped(KILLS), _simulate_target)
	panel.add_button(section, "Alle Test-Gegner simulieren (je %s Kills)" % StatFormat.grouped(KILLS),
			_simulate_all)
	panel.add_button(section, "Inventar mit Plunder füllen", _fill_inventory)
	_info = panel.add_info(section, "Gegner als Ziel wählen und simulieren.")


func _class_id() -> StringName:
	var player := _world.get_local_player() if _world != null else null
	return player.class_id if player != null else &""


func _simulate_target() -> void:
	var player := _world.get_local_player()
	var target := player.get_targeting().target if player != null and player.get_targeting() != null else null
	var enemy := target as Enemy
	if enemy == null:
		_world.show_error("Kein Gegner als Ziel gewählt.")
		return
	var spec := {"target": enemy.enemy_id, "is_table": false, "level": enemy.level, "count": KILLS,
			"class_id": _class_id(), "seed": randi()}
	var lines := LootSimulator.report(LootSimulator.simulate(spec))
	for line in lines:
		print(line)
	_info.text = "\n".join(lines)


func _simulate_all() -> void:
	var lines: PackedStringArray = []
	for row in Data.alle_gegner():
		var id := StringName(row.id())
		var spec := {"target": id, "is_table": false, "level": LootSimulator.typical_level(id),
				"count": KILLS, "class_id": _class_id(), "seed": randi()}
		var stats := LootSimulator.simulate(spec)
		for line in LootSimulator.report(stats):
			print(line)
		var kills := maxi(1, int(stats["kills"]))
		var rarities: Dictionary = stats["rarity_kills"]
		lines.append("%s (Stufe %d): ohne Beute %s %%, Ø %s, selten %s %%, episch %s %%" % [
				row.get_value("name", id), int(spec["level"]), _pct(int(stats["empty"]), kills),
				ItemInfo.money_text(roundi(float(stats["money_total"]) / kills)),
				_pct(int(rarities.get(&"selten", 0)), kills), _pct(int(rarities.get(&"episch", 0)), kills)])
	_info.text = "\n".join(lines)


static func _pct(part: int, total: int) -> String:
	return String.num(100.0 * part / maxi(1, total), 1).replace(".", ",")


func _fill_inventory() -> void:
	var inventory := _world.get_local_inventory() if _world != null else null
	if inventory == null:
		return
	var stack := ItemInfo.stack_size(FILLER_ITEM)
	var added := 0
	while inventory.get_free_slots() > 0 and inventory.add_item(FILLER_ITEM, stack) == Inventory.AddResult.ADDED:
		added += 1
	_info.text = "Inventar gefüllt (%d Stapel %s)." % [added, ItemInfo.display_name(FILLER_ITEM)]
