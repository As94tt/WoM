extends TestSuite
## Tests für Questgegenstände, Questbeute und die Testkette (Ticket #103,
## Teil 2a), ohne Netzwerk (die eigene Instanz ist der Host; Peer 1 ist die
## eigene Figur, Peer 5 ein Mitspieler ohne eigenes Inventar auf dem Host).
## Zufall immer mit festem Seed (Combat._random in before_all, eigener
## RandomNumberGenerator je Test, LootService.set_seed).
## - Bedingung quest=<id> mit Questkontext (aktiv, nicht aktiv, Ziel erfüllt,
##   tabelle:, kein Sammelziel) und beim Würfeln (LootRoller, Gruppe)
## - ItemInfo.is_quest_item / is_sellable (Haken für den Händler, #116)
## - Daten: Testkette, Questbeute des Jungen Wolfs, Datenprüfung (unbekannte
##   Quest, kein Sammelziel, Verkaufswert)
## - Beute der Spawngruppe (Spalte beutetabelle, LootRules.tables_for)
## - Bestandsmeldung und Questkontext (PlayerQuests.host_loot_context)
## - Ablauf mit echten Figuren (LootService): nur wer die Quest hat, bekommt
##   Questbeute; ist das Ziel erfüllt, fällt keine mehr
## - Kette zaehne_fuers_dorf → felle_fuer_den_schmied, Abgabe entfernt die
##   Questgegenstände, Abbrechen lässt sie im Inventar

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const TEETH_QUEST := &"zaehne_fuers_dorf"
const PELT_QUEST := &"felle_fuer_den_schmied"
const TOOTH := &"wolfszahn"
const PELT := &"wolfsfell_zaeh"

var _root: Node3D = null


## Welt-Ersatz für ExperienceService, LootService und QuestService.
class FakeWorld:
	extends Node
	signal unit_died(unit: Unit, killer: Unit)
	var players: Array[PlayerCharacter] = []
	var experience: ExperienceService = null

	func get_all_players() -> Array[PlayerCharacter]:
		return players

	func get_player(peer_id: int) -> PlayerCharacter:
		for player in players:
			if player.peer_id == peer_id:
				return player
		return null

	func get_experience_service() -> ExperienceService:
		return experience


func before_all() -> void:
	Combat._random = RandomNumberGenerator.new()
	Combat._random.seed = 103
	_root = Node3D.new()
	_root.name = "QuestItemTest"
	tree.root.add_child(_root)


func after_all() -> void:
	Combat._random = null
	if _root != null:
		_root.free()


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _loot_row(values: Dictionary) -> TableRow:
	var row := TableRow.new()
	row.table = "beutetabellen"
	var defaults := {"chance": 100.0, "anzahl_min": 1, "anzahl_max": 1, "gruppe": "", "bedingung": ""}
	defaults.merge(values, true)
	row.values = defaults
	return row


func _row(table: String, line: int, values: Dictionary) -> TableRow:
	var row := TableRow.new()
	row.table = table
	row.line = line
	row.values = values
	return row


func _lookup(tables: Dictionary) -> Callable:
	return func(id: StringName) -> Array:
		return tables.get(id, [])


func _count(items: Array, id: StringName) -> int:
	var total := 0
	for item: Dictionary in items:
		if item["id"] == id:
			total += int(item["count"])
	return total


func _texts(entries: Array) -> String:
	var lines: PackedStringArray = []
	for entry: DataError in entries:
		lines.append(entry.to_text())
	return "\n".join(lines)


func _player(peer_name: String, at: Vector3, quests: Dictionary = {}) -> PlayerCharacter:
	var player: PlayerCharacter = PLAYER_SCENE.instantiate()
	player.name = peer_name
	player.display_name = "Test" + peer_name
	player.race_id = &"human"
	player.class_id = &"warrior"
	var c := CharacterData.new()
	c.character_name = player.display_name
	c.race_id = &"human"
	c.class_id = &"warrior"
	c.level = 3
	c.quests = quests
	player.setup_from_info(NetPlayerInfo.from_character(int(peer_name), c))
	player.position = at
	_root.add_child(player)
	return player


## Welt-Ersatz mit Erfahrung, Beute, Quests und Gegner-Spawner. Gibt
## [world, loot_service, manager] zurück.
func _world(players: Array[PlayerCharacter]) -> Array:
	var world := FakeWorld.new()
	world.name = "World"
	world.players = players
	_root.add_child(world)
	var experience := ExperienceService.new()
	world.add_child(experience)
	experience.setup(world)
	world.experience = experience
	var loot := LootService.new()
	world.add_child(loot)
	loot.setup(world)
	loot.set_seed(103)
	var quests := QuestService.new()
	world.add_child(quests)
	quests.setup(world)
	var units := Node3D.new()
	units.name = "Units"
	world.add_child(units)
	var manager := EnemySpawnManager.new()
	world.add_child(manager)
	manager.setup(units)
	manager.set_seed(103)
	return [world, loot, manager]


func _spawn(manager: EnemySpawnManager, world: FakeWorld, enemy_id: StringName, level: int, at: Vector3) -> Enemy:
	var enemy := manager.spawn_free(enemy_id, level, Transform3D(Basis.IDENTITY, at))
	enemy.died.connect(func(killer: Unit) -> void: world.unit_died.emit(enemy, killer))
	return enemy


func _kill(enemy: Enemy, killer: Unit) -> void:
	Combat.deal_damage(killer, enemy, enemy.get_stats().health + 1.0, &"physisch")


# --- Bedingung quest= --------------------------------------------------------------

func test_bedingung_quest_mit_kontext() -> void:
	var active := {"level": 2, "quests": {TEETH_QUEST: {TOOTH: 3}}}
	var cond := "quest=%s" % TEETH_QUEST
	active["item"] = TOOTH
	check(LootConditions.is_met(cond, active), "Quest aktiv, 3 fehlen: erfüllt")
	active["quests"] = {TEETH_QUEST: {TOOTH: 0}}
	check(not LootConditions.is_met(cond, active), "Ziel erfüllt (0 fehlen): nicht erfüllt")
	check(not LootConditions.is_met(cond, {"level": 2, "item": TOOTH}), "ohne Questkontext: nicht erfüllt")
	check(not LootConditions.is_met(cond, {"quests": {PELT_QUEST: {PELT: 3}}, "item": TOOTH}),
			"andere Quest aktiv: nicht erfüllt")
	check(not LootConditions.is_met(cond, {"quests": {TEETH_QUEST: {TOOTH: 4}}, "item": PELT}),
			"Gegenstand ist kein Sammelziel der Quest: nicht erfüllt")
	check(LootConditions.is_met(cond, {"quests": {TEETH_QUEST: {}}, "item": &"tabelle:irgendwas"}),
			"tabelle:<id>: Quest aktiv genügt")
	check(not LootConditions.is_met(cond, {"quests": {}, "item": &"tabelle:irgendwas"}),
			"tabelle:<id> ohne aktive Quest: nicht erfüllt")
	check(LootConditions.is_met(cond, {"quests": {"zaehne_fuers_dorf": {"wolfszahn": 1}}, "item": TOOTH}),
			"Schlüssel als String (z. B. nach RPC) gehen auch")


func test_wuerfeln_mit_questbeute() -> void:
	var tables := {&"t": [
		_loot_row({"tabelle": "t", "eintrag": "wolfszahn", "bedingung": "quest=zaehne_fuers_dorf"}),
		_loot_row({"tabelle": "t", "eintrag": "wolfsfell_zaeh", "bedingung": "quest=felle_fuer_den_schmied"}),
		_loot_row({"tabelle": "t", "eintrag": "tabelle:q", "bedingung": "quest=felle_fuer_den_schmied"}),
		_loot_row({"tabelle": "t", "eintrag": "leinenstoff"}),
	], &"q": [_loot_row({"tabelle": "q", "eintrag": "brot_hart"})]}
	var none := LootRoller.roll_table(&"t", {"level": 1}, _rng(1), {}, _lookup(tables))
	check_equal(LootRoller.merge(none), [{"id": &"leinenstoff", "count": 1}] as Array[Dictionary],
			"ohne Quest: nur der freie Eintrag")
	var teeth := LootRoller.roll_table(&"t", {"level": 1, "quests": {TEETH_QUEST: {TOOTH: 2}}}, _rng(1), {},
			_lookup(tables))
	check_equal(_count(teeth, TOOTH), 1, "mit Zahn-Quest: Zahn")
	check_equal(_count(teeth, PELT) + _count(teeth, &"brot_hart"), 0, "nichts aus der Fell-Quest")
	var pelts := LootRoller.roll_table(&"t", {"level": 1, "quests": {PELT_QUEST: {PELT: 3}}}, _rng(1), {},
			_lookup(tables))
	check_equal([_count(pelts, TOOTH), _count(pelts, PELT), _count(pelts, &"brot_hart")], [0, 1, 1],
			"mit Fell-Quest: Fell und verschachtelte Tabelle")
	# Gruppe „genau einer davon“: die Questzeile fällt ohne Quest heraus.
	var group := {&"g": [
		_loot_row({"tabelle": "g", "eintrag": "wolfszahn", "chance": 100.0, "gruppe": "x",
				"bedingung": "quest=zaehne_fuers_dorf"}),
		_loot_row({"tabelle": "g", "eintrag": "leinenstoff", "chance": 0.0, "gruppe": "x"}),
	]}
	check(LootRoller.roll_table(&"g", {}, _rng(2), {}, _lookup(group)).is_empty(), "Gruppe ohne Quest: nichts")
	check_equal(_count(LootRoller.roll_table(&"g", {"quests": {TEETH_QUEST: {TOOTH: 1}}}, _rng(2), {},
			_lookup(group)), TOOTH), 1, "Gruppe mit Quest: Zahn")


# --- Gegenstände und Daten ----------------------------------------------------------

func test_questgegenstand_nicht_verkaufbar() -> void:
	for id: StringName in [TOOTH, PELT]:
		check(ItemInfo.is_quest_item(id), "%s ist Questgegenstand" % id)
		check(not ItemInfo.is_sellable(id), "%s ist nicht verkaufbar" % id)
		check_equal(ItemInfo.sell_value(id), 0, "%s ohne Verkaufswert" % id)
		check_equal(ItemInfo.type_name(id), "Questgegenstand", "Typname")
		check(ItemInfo.stack_size(id) > 1, "%s stapelt in normalen Plätzen" % id)
	check(ItemInfo.is_sellable(&"leinenstoff"), "Material ist verkaufbar")
	check(ItemInfo.is_sellable(&"eisen_schuhe"), "Ausrüstung ist verkaufbar")
	check(not ItemInfo.is_quest_item(&"leinenstoff"), "Material ist kein Questgegenstand")
	check(not ItemInfo.is_sellable(&"gibtsnicht"), "unbekannter Gegenstand: nicht verkaufbar")


func test_daten_testkette() -> void:
	check(Data.is_valid(), "Daten fehlerfrei (--daten-pruefen)")
	var pelt_quest := Data.quest(PELT_QUEST)
	check(pelt_quest != null, "Folgequest in quests.csv")
	if pelt_quest == null:
		return
	check_equal(str(pelt_quest.get_value("geber", "")), "schmied", "Geber Schmied")
	check_equal(str(pelt_quest.get_value("vorgaenger", "")), String(TEETH_QUEST), "Vorgänger Zähne fürs Dorf")
	var goals := Data.quest_ziele(PELT_QUEST)
	check_equal(goals.size(), 1, "ein Ziel")
	check_equal([str(goals[0].get_value("art", "")), str(goals[0].get_value("ziel", "")),
			int(goals[0].get_value("anzahl", 0))], ["sammeln", String(PELT), 3], "3 zähe Wolfsfelle")
	var conditions := {}
	for row: TableRow in Data.beutetabelle(&"wolf_jung"):
		conditions[str(row.get_value("eintrag", ""))] = str(row.get_value("bedingung", ""))
	check_equal(conditions.get("wolfszahn"), "quest=zaehne_fuers_dorf", "Zahn nur mit Zahn-Quest")
	check_equal(conditions.get("wolfsfell_zaeh"), "quest=felle_fuer_den_schmied", "Fell nur mit Fell-Quest")
	check_equal(conditions.get("wolfspelz_zerrissen"), "", "Plunder fällt frei")
	var warnings := _texts(Data._data.warnings.filter(func(w: DataError) -> bool:
		return w.file == "beutetabellen.csv" or w.file == "gegenstaende.csv"))
	check(not warnings.contains("Sammelziel") and not warnings.contains("Questgegenst"),
			"keine Warnung zu Questbeute oder Questgegenständen: %s" % warnings)


func test_datenpruefung() -> void:
	var data_set := DataSet.new()
	data_set.tables["quests"] = [_row("quests", 3, {"id": "q"})]
	data_set.tables["quest_ziele"] = [_row("quest_ziele", 3, {"quest": "q", "art": "sammeln", "ziel": "zahn"}),
			_row("quest_ziele", 4, {"quest": "q", "art": "toeten_gegner", "ziel": "fell"})]
	data_set.tables["beutetabellen"] = [
		_row("beutetabellen", 3, {"tabelle": "t", "eintrag": "zahn", "bedingung": "quest=q"}),
		_row("beutetabellen", 4, {"tabelle": "t", "eintrag": "zahn", "bedingung": "quest=gibtsnicht"}),
		_row("beutetabellen", 5, {"tabelle": "t", "eintrag": "fell", "bedingung": "quest=q"}),
		_row("beutetabellen", 6, {"tabelle": "t", "eintrag": "tabelle:u", "bedingung": "quest=q"}),
	]
	data_set._index["quests"] = {"q": data_set.tables["quests"][0]}
	LootDataCheck.check(data_set)
	var errors := _texts(data_set.errors)
	var warnings := _texts(data_set.warnings)
	check(not errors.contains("Zeile 3") and not warnings.contains("Zeile 3"), "gültige Questbeute ohne Meldung")
	check(errors.contains("Quest ‚gibtsnicht‘ gibt es nicht"), "unbekannte Quest ist ein Fehler: %s" % errors)
	check(warnings.contains("‚fell‘ ist kein Sammelziel der Quest ‚q‘"), "kein Sammelziel: Warnung: %s" % warnings)
	check(not warnings.contains("tabelle:u"), "tabelle:<id> ohne Warnung")
	check_equal(data_set.errors.size(), 1, "genau ein Fehler")
	# Verkaufswert bei Questgegenständen (ItemDataCheck).
	var items := DataSet.new()
	items.tables["gegenstaende"] = [
		_row("gegenstaende", 3, {"id": "zahn", "typ": "questgegenstand", "verkaufswert": 0}),
		_row("gegenstaende", 4, {"id": "teuer", "typ": "questgegenstand", "verkaufswert": 5}),
		_row("gegenstaende", 5, {"id": "stoff", "typ": "material", "verkaufswert": 5}),
	]
	ItemDataCheck.check(items)
	var item_warnings := _texts(items.warnings)
	check(item_warnings.contains("Zeile 4") and item_warnings.contains("nicht verkaufbar"),
			"Questgegenstand mit Verkaufswert: Warnung: %s" % item_warnings)
	check(not item_warnings.contains("Zeile 3") and not item_warnings.contains("Zeile 5"), "sonst keine Warnung")
	check(items.errors.is_empty(), "keine Fehler")


func test_beute_der_spawngruppe() -> void:
	check(Data.spawngruppe(&"training_woelfe") != null, "Spawngruppe vorhanden")
	check_equal(LootRules.tables_for(&"wolf_jung", &"trainingsgelaende", &"training_woelfe"),
			[&"wolf_jung"] as Array[StringName], "leere Spalte: keine zusätzliche Tabelle")
	# Spalte vorübergehend setzen (die Testdaten nutzen sie noch nicht).
	var group := Data.spawngruppe(&"training_woelfe")
	var before: Variant = group.values.get("beutetabelle", "")
	group.values["beutetabelle"] = "banditen"
	check_equal(LootRules.tables_for(&"wolf_jung", &"trainingsgelaende", &"training_woelfe"),
			[&"wolf_jung", &"banditen"] as Array[StringName], "Tabelle der Spawngruppe nach der eigenen")
	check_equal(LootRules.tables_for(&"wolf_jung", &"trainingsgelaende"), [&"wolf_jung"] as Array[StringName],
			"ohne Spawngruppe: nicht dabei")
	var found := 0
	var rng := _rng(5)
	for i in 200:
		found += _count(LootRules.roll_for(&"wolf_jung", 2, &"trainingsgelaende", &"warrior", rng, {},
				&"training_woelfe")["items"], &"leinenstoff")
	check(found > 0, "Beute der Spawngruppe fällt (Leinenstoff aus „banditen“)")
	group.values["beutetabelle"] = before


func test_spawngruppe_am_gegner() -> void:
	var holder := Node3D.new()
	holder.name = "Holder"
	_root.add_child(holder, true)
	var area := EnemySpawnArea.new()
	area.name = "Area"
	area.spawn_group = &"training_woelfe"
	area.radius = 3.0
	area.position = Vector3(100, 0, 100)
	holder.add_child(area)
	var units := Node3D.new()
	units.name = "Units"
	holder.add_child(units)
	var manager := EnemySpawnManager.new()
	holder.add_child(manager)
	manager.setup(units)
	manager.set_seed(103)
	var spawned: Array = []
	manager.enemy_spawned.connect(func(enemy: Enemy, _slot: Variant) -> void: spawned.append(enemy))
	manager.start()
	check(not spawned.is_empty(), "Gegner erschienen")
	if not spawned.is_empty():
		var enemy: Enemy = spawned[0]
		check_equal(enemy.spawn_group_id, &"training_woelfe", "Spawngruppe am Gegner")
		check_equal(enemy.zone_id, &"trainingsgelaende", "Gebiet am Gegner")
	holder.free()


# --- Bestand, Questkontext und Ablauf -------------------------------------------------

func test_bestandsmeldung_und_kontext() -> void:
	var host := _player("1", Vector3.ZERO)
	var parts := _world([host] as Array[PlayerCharacter])
	var world: FakeWorld = parts[0]
	var quests := host.get_quests()
	var inventory := Inventory.new()
	quests.attach_inventory(inventory)
	check_equal(quests.host_loot_context(), {}, "ohne Quest: leerer Kontext")
	inventory.add_item(TOOTH, 1)
	check(quests.get_reported_stock().is_empty(), "ohne aktive Sammelziele: nichts gemeldet")
	quests.request_dev("accept", String(TEETH_QUEST))
	check_equal(quests.get_reported_stock(), {"wolfszahn": 1}, "nach dem Annehmen gemeldet (was vorher da war)")
	check_equal(quests.host_loot_context(), {TEETH_QUEST: {TOOTH: 3}}, "3 fehlen")
	inventory.add_item(TOOTH, 2)
	check_equal(quests.host_loot_context(), {TEETH_QUEST: {TOOTH: 1}}, "Inventaränderung gemeldet: 1 fehlt")
	inventory.add_item(TOOTH, 3)
	check_equal(quests.host_loot_context(), {TEETH_QUEST: {TOOTH: 0}}, "6 im Inventar: nichts fehlt")
	# Ohne Ziel fällt nichts; mit fehlendem Zahn fällt er (fester Zufall).
	var rng := _rng(11)
	var full := 0
	for i in 100:
		full += _count(LootRules.roll_for(&"wolf_jung", 2, &"", &"warrior", rng, quests.host_loot_context())["items"],
				TOOTH)
	check_equal(full, 0, "Ziel erfüllt: kein Zahn mehr")
	inventory.remove_item(TOOTH, 4)
	var some := 0
	for i in 100:
		some += _count(LootRules.roll_for(&"wolf_jung", 2, &"", &"warrior", rng, quests.host_loot_context())["items"],
				TOOTH)
	check(some > 0, "2 fehlen wieder: Zahn fällt")
	# Meldung über das Netz nur vom Besitzer (offline Absender 0 = abgelehnt),
	# der Host nimmt nur Gegenstände aus Sammelzielen an.
	quests._rpc_report_stock({"wolfszahn": 99})
	check_equal(quests.get_reported_stock(), {"wolfszahn": 2}, "fremde Meldung abgelehnt")
	quests.host_set_stock({"wolfszahn": -3, "leinenstoff": 5, "gibtsnicht": 1})
	check_equal(quests.get_reported_stock(), {"wolfszahn": 0}, "bereinigt (kein Sammelziel, negativ)")
	# Kette: Kontext kennt nur aktive Quests; eine Quest ohne Sammelziel ist
	# mit leerem Eintrag dabei.
	quests.request_dev("accept", "wolfsplage")
	check_equal(quests.host_loot_context().get(&"wolfsplage"), {}, "Kill-Quest mit leerem Eintrag")
	world.free()
	host.free()


func test_questbeute_nur_mit_quest() -> void:
	var host := _player("1", Vector3.ZERO)
	var mate := _player("5", Vector3(2, 0, 0))
	var parts := _world([host, mate] as Array[PlayerCharacter])
	var world: FakeWorld = parts[0]
	var service: LootService = parts[1]
	var manager: EnemySpawnManager = parts[2]
	var inventory := Inventory.new()
	host.get_loot().attach_inventory(inventory)
	host.get_quests().attach_inventory(inventory)
	# Der Mitspieler hat die Zahn-Quest nicht, der Host schon.
	check_equal(host.get_quests().host_dev("accept", String(TEETH_QUEST)), "", "Host nimmt die Zahn-Quest an")
	var host_teeth := 0
	var mate_teeth := 0
	var mate_pelts := 0
	for i in 30:
		var wolf := _spawn(manager, world, &"wolf_jung", 2, Vector3(1, 0, 1))
		_kill(wolf, host)
		var loot := service.get_corpse_loot(wolf.get_path())
		if loot != null:
			host_teeth += _count(loot.get_items(1), TOOTH)
			mate_teeth += _count(loot.get_items(5), TOOTH)
			mate_pelts += _count(loot.get_items(5), PELT)
		wolf.free()
	check(host_teeth > 0, "Host mit Quest bekommt Wolfszähne")
	check_equal(mate_teeth, 0, "Mitspieler ohne Quest bekommt nie einen Wolfszahn")
	check_equal(mate_pelts, 0, "Mitspieler ohne Fell-Quest bekommt kein Fell")
	# Ziel erfüllt (4 im Inventar, gemeldet): keine Questbeute mehr.
	inventory.add_item(TOOTH, 4)
	var after := 0
	var plunder := 0
	for i in 30:
		var wolf := _spawn(manager, world, &"wolf_jung", 2, Vector3(1, 0, 1))
		_kill(wolf, host)
		var loot := service.get_corpse_loot(wolf.get_path())
		if loot != null:
			after += _count(loot.get_items(1), TOOTH)
			plunder += _count(loot.get_items(1), &"wolfspelz_zerrissen")
		wolf.free()
	check_equal(after, 0, "Ziel erfüllt: kein Wolfszahn mehr")
	check(plunder > 0, "übrige Beute fällt weiter")
	# Der Mitspieler nimmt die Fell-Quest an (Stand auf dem Host, Bestand
	# unbekannt = 0): er bekommt Felle, der Host nicht.
	check_equal(mate.get_quests().host_dev("accept", String(PELT_QUEST)),
			QuestRules.MSG_PREDECESSOR % "Zähne fürs Dorf", "Fell-Quest erst nach der Zahn-Quest")
	mate.get_quests().host_load({"aktiv": {}, "abgeschlossen": [String(TEETH_QUEST)]})
	check_equal(mate.get_quests().host_dev("accept", String(PELT_QUEST)), "", "nach Abschluss annehmbar")
	var pelts := [0, 0]
	for i in 20:
		var wolf := _spawn(manager, world, &"wolf_jung", 2, Vector3(1, 0, 1))
		_kill(wolf, host)
		var loot := service.get_corpse_loot(wolf.get_path())
		if loot != null:
			pelts[0] += _count(loot.get_items(1), PELT)
			pelts[1] += _count(loot.get_items(5), PELT)
		wolf.free()
	check_equal(pelts[0], 0, "Host ohne Fell-Quest: keine Felle")
	check(pelts[1] > 0, "Mitspieler mit Fell-Quest: Felle")
	world.free()
	host.free()
	mate.free()


func test_kette_abgabe_und_abbrechen() -> void:
	var host := _player("1", Vector3.ZERO)
	var parts := _world([host] as Array[PlayerCharacter])
	var world: FakeWorld = parts[0]
	var quests := host.get_quests()
	var inventory := Inventory.new()
	quests.attach_inventory(inventory)
	check_equal(quests.get_status(PELT_QUEST), QuestRules.Status.LOCKED, "Folgequest gesperrt")
	check_equal(quests.host_dev("accept", String(PELT_QUEST)), QuestRules.MSG_PREDECESSOR % "Zähne fürs Dorf",
			"vor der Abgabe nicht annehmbar")
	quests.request_dev("accept", String(TEETH_QUEST))
	inventory.add_item(TOOTH, 3)
	# Abbrechen: die Zähne bleiben und zählen bei erneuter Annahme wieder.
	quests.request_dev("abandon", String(TEETH_QUEST))
	check(not quests.is_active(TEETH_QUEST), "abgebrochen")
	check_equal(inventory.count_item(TOOTH), 3, "Abbrechen: Questgegenstände bleiben im Inventar")
	check_equal(quests.host_loot_context(), {}, "abgebrochen: keine Questbeute mehr")
	quests.request_dev("accept", String(TEETH_QUEST))
	check_equal(quests.get_progress(TEETH_QUEST, 0), 3, "zählen nach erneuter Annahme wieder")
	check_equal(quests.host_loot_context(), {TEETH_QUEST: {TOOTH: 1}}, "Bestand nach erneuter Annahme gemeldet")
	check_equal(quests.get_status(PELT_QUEST), QuestRules.Status.LOCKED, "Folgequest weiter gesperrt")
	inventory.add_item(TOOTH, 1)
	quests.request_dev("turn_in", String(TEETH_QUEST))
	check(quests.is_done(TEETH_QUEST), "Zahn-Quest abgegeben")
	check_equal(inventory.count_item(TOOTH), 0, "Abgabe entfernt die Questgegenstände")
	check_equal(quests.get_status(PELT_QUEST), QuestRules.Status.AVAILABLE, "Folgequest verfügbar")
	check_equal(quests.host_dev("accept", String(PELT_QUEST)), "", "Folgequest annehmbar")
	check_equal(quests.host_loot_context(), {PELT_QUEST: {PELT: 3}}, "Fell-Quest: 3 Felle fehlen")
	inventory.add_item(PELT, 3)
	quests.request_dev("turn_in", String(PELT_QUEST))
	check(quests.is_done(PELT_QUEST), "Kette abgeschlossen")
	check_equal(inventory.count_item(PELT), 0, "Felle abgegeben")
	check_equal(inventory.count_item(&"brot_hart"), 3, "Platzhalter-Belohnung erhalten")
	world.free()
	host.free()


func test_volles_inventar_questgegenstand_bleibt_in_der_leiche() -> void:
	var host := _player("1", Vector3.ZERO)
	var parts := _world([host] as Array[PlayerCharacter])
	var world: FakeWorld = parts[0]
	var service: LootService = parts[1]
	var manager: EnemySpawnManager = parts[2]
	var inventory := Inventory.new()
	host.get_loot().attach_inventory(inventory)
	var wolf := _spawn(manager, world, &"wolf_jung", 2, Vector3(1, 0, 1))
	_kill(wolf, host)
	var loot := CorpseLoot.new()
	loot.set_loot(1, 0, [{"id": TOOTH, "count": 2}] as Array[Dictionary])
	service._corpses[wolf.get_path()] = loot
	host.get_loot()._set_state(wolf.get_path(), true)
	while inventory.get_free_slots() > 0:
		inventory.add_item(&"zahn_zerbrochen", ItemInfo.stack_size(&"zahn_zerbrochen"))
	host.get_loot().request_take_all(wolf)
	check_equal(loot.get_items(1).size(), 1, "Inventar voll: Questgegenstand bleibt in der Leiche")
	inventory.clear()
	host.get_loot().request_take_all(wolf)
	check_equal(inventory.count_item(TOOTH), 2, "danach genommen, in einem normalen Platz")
	check(loot.is_empty_for(1), "Leiche leer")
	world.free()
	host.free()


func test_pruefwerkzeug_mit_quest() -> void:
	check(LootSimulator.parse_spec("wolf_jung,quest=gibtsnicht").has("error"), "unbekannte Quest: Fehler")
	var without := LootSimulator.simulate(LootSimulator.parse_spec("wolf_jung,anzahl=500,seed=3"))
	check_equal(int(without["item_kills"].get(TOOTH, 0)), 0, "ohne quest=: kein Wolfszahn")
	var spec := LootSimulator.parse_spec("wolf_jung,anzahl=2000,quest=zaehne_fuers_dorf,seed=3")
	check(not spec.has("error"), "quest= wird angenommen")
	var stats := LootSimulator.simulate(spec)
	check_near(int(stats["item_kills"].get(TOOTH, 0)) / 2000.0, 0.3, 0.04, "mit quest=: Zahn in etwa 30 %")
	check_equal(int(stats["item_kills"].get(PELT, 0)), 0, "Fell nur mit der Fell-Quest")
