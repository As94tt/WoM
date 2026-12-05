extends TestSuite
## Tests für Erfahrung und Beute getöteter Gegner (Ticket #38), ohne Netzwerk
## (die eigene Instanz ist der Host). Zufall immer mit festem Seed
## (Combat._random in before_all, eigener RandomNumberGenerator je Test).
## - Bedingungen (LootConditions): Schreibweise, Auswertung (quest= mit
##   Questkontext: test_quest_items.gd, #103)
## - Würfeln (LootRoller): Chance, Anzahl, Gruppe „genau einer“, Verweise,
##   jede Tabelle höchstens einmal, Bedingungen beim Würfeln
## - Regeln (LootRules): Tabellen je Gegner, Geld nach Stufe und Rang (Tiere
##   ohne), Weltbeute (Stufenfenster, Klassenfilter, keine Talismane, Boss
##   garantiert), Testbeute aller Test-Gegner
## - Leiche (CorpseLoot) und Ablauf mit echten Figuren (LootService,
##   PlayerLoot): getrennt gewürfelt, nur Berechtigte, Glitzern nur bei
##   eigener Beute, alles nehmen mit Geld, Inventar voll, einzigartig,
##   Reichweite, doppelte Wünsche, Leichenzeit, Verlassen der Sitzung
## - Erfahrung für Kills (#27) nur für Berechtigte (wie die Beute)
## - Prüfwerkzeug (LootSimulator) und Log-Meldungen

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")

var _root: Node3D = null


## Welt-Ersatz für ExperienceService und LootService.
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
	Combat._random.seed = 38
	_root = Node3D.new()
	_root.name = "LootTest"
	tree.root.add_child(_root)


func after_all() -> void:
	Combat._random = null
	if _root != null:
		_root.free()


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _row(values: Dictionary) -> TableRow:
	var row := TableRow.new()
	row.table = "beutetabellen"
	var defaults := {"chance": 100.0, "anzahl_min": 1, "anzahl_max": 1, "gruppe": "", "bedingung": ""}
	defaults.merge(values, true)
	row.values = defaults
	return row


## Zeilen-Quelle für LootRoller aus einem Dictionary Tabelle → Zeilen.
func _lookup(tables: Dictionary) -> Callable:
	return func(id: StringName) -> Array:
		return tables.get(id, [])


func _player(peer_name: String, class_id: StringName, at: Vector3, level := 3) -> PlayerCharacter:
	var player: PlayerCharacter = PLAYER_SCENE.instantiate()
	player.name = peer_name
	player.display_name = "Test" + peer_name
	player.race_id = &"human"
	player.class_id = class_id
	var c := CharacterData.new()
	c.character_name = player.display_name
	c.race_id = &"human"
	c.class_id = class_id
	c.level = level
	player.setup_from_info(NetPlayerInfo.from_character(int(peer_name), c))
	player.position = at
	_root.add_child(player)
	return player


## Welt-Ersatz mit Erfahrung, Beute und Gegner-Spawner. Gibt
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
	loot.set_seed(38)
	var units := Node3D.new()
	units.name = "Units"
	world.add_child(units)
	var manager := EnemySpawnManager.new()
	world.add_child(manager)
	manager.setup(units)
	manager.set_seed(38)
	return [world, loot, manager]


func _spawn(manager: EnemySpawnManager, world: FakeWorld, enemy_id: StringName, level: int, at: Vector3) -> Enemy:
	var enemy := manager.spawn_free(enemy_id, level, Transform3D(Basis.IDENTITY, at))
	enemy.died.connect(func(killer: Unit) -> void: world.unit_died.emit(enemy, killer))
	return enemy


func _kill(enemy: Enemy, killer: Unit) -> void:
	Combat.deal_damage(killer, enemy, enemy.get_stats().health + 1.0, &"physisch")


func _count(items: Array, id: StringName) -> int:
	var total := 0
	for item: Dictionary in items:
		if item["id"] == id:
			total += int(item["count"])
	return total


# --- Bedingungen ---------------------------------------------------------------

func test_bedingungen_schreibweise() -> void:
	check_equal(LootConditions.validate(""), "", "leer ist erlaubt")
	for ok in ["stufe>=5", "stufe<=3", "klasse=mage", "quest=wolfsplage", " stufe >= 2 "]:
		check_equal(LootConditions.validate(ok), "", "%s ist gültig" % ok)
	for bad in ["stufe>5", "stufe>=x", "stufe>=0", "klasse=Mage", "quest=", "nur magier", "level>=2"]:
		check(LootConditions.validate(bad) != "", "%s ist ungültig" % bad)
	var parsed := LootConditions.parse("klasse=mage")
	check_equal([parsed["kind"], parsed["value"]], [LootConditions.KIND_CLASS, &"mage"], "zerlegt")


func test_bedingungen_auswerten() -> void:
	var ctx := {"level": 5, "class_id": &"mage"}
	check(LootConditions.is_met("", ctx), "leer = immer")
	check(LootConditions.is_met("stufe>=5", ctx), "Gegnerstufe 5 ≥ 5")
	check(not LootConditions.is_met("stufe>=6", ctx), "Gegnerstufe 5 < 6")
	check(LootConditions.is_met("stufe<=5", ctx) and not LootConditions.is_met("stufe<=4", ctx), "stufe<=")
	check(LootConditions.is_met("klasse=mage", ctx), "Klasse passt")
	check(not LootConditions.is_met("klasse=warrior", ctx), "andere Klasse")
	check(not LootConditions.is_met("quest=wolfsplage", ctx), "quest= ohne Questkontext nicht erfüllt (#103)")
	check(not LootConditions.is_met("unsinn", ctx), "falsche Schreibweise = nicht erfüllt")


# --- Würfeln -------------------------------------------------------------------

func test_roller_chance_und_anzahl() -> void:
	var tables := {&"t": [_row({"tabelle": "t", "eintrag": "wolfszahn", "chance": 100.0, "anzahl_min": 2, "anzahl_max": 4}),
			_row({"tabelle": "t", "eintrag": "leinenstoff", "chance": 0.0})]}
	var rng := _rng(1)
	var counts: Dictionary = {}
	for i in 200:
		var items := LootRoller.roll_table(&"t", {}, rng, {}, _lookup(tables))
		check_equal(items.size(), 1, "100 % fällt immer, 0 % nie")
		var count := int(items[0]["count"])
		check(count >= 2 and count <= 4, "Anzahl zwischen 2 und 4")
		counts[count] = true
	check_equal(counts.size(), 3, "alle Anzahlen 2, 3 und 4 kommen vor")
	var half := {&"h": [_row({"tabelle": "h", "eintrag": "wolfszahn", "chance": 30.0})]}
	var hits := 0
	for i in 4000:
		hits += LootRoller.roll_table(&"h", {}, rng, {}, _lookup(half)).size()
	check_near(hits / 4000.0, 0.30, 0.03, "30 % Chance trifft etwa 30 %")


func test_roller_gruppe_genau_einer() -> void:
	var rows := [_row({"tabelle": "g", "eintrag": "hauptmann_klinge", "chance": 34.0, "gruppe": "w"}),
			_row({"tabelle": "g", "eintrag": "hauptmann_stab", "chance": 33.0, "gruppe": "w"}),
			_row({"tabelle": "g", "eintrag": "hauptmann_umhang", "chance": 33.0, "gruppe": "w"})]
	var rng := _rng(2)
	var seen: Dictionary = {}
	for i in 600:
		var items := LootRoller.roll_table(&"g", {}, rng, {}, _lookup({&"g": rows}))
		check_equal(items.size(), 1, "Summe 100: garantiert genau einer")
		seen[items[0]["id"]] = int(seen.get(items[0]["id"], 0)) + 1
	check_equal(seen.size(), 3, "alle drei kommen vor")
	for id: StringName in seen:
		check_near(seen[id] / 600.0, 0.333, 0.07, "%s etwa ein Drittel" % id)
	var partial := [_row({"tabelle": "p", "eintrag": "wolfszahn", "chance": 25.0, "gruppe": "x"}),
			_row({"tabelle": "p", "eintrag": "leinenstoff", "chance": 25.0, "gruppe": "x"})]
	var none := 0
	for i in 2000:
		var items := LootRoller.roll_table(&"p", {}, rng, {}, _lookup({&"p": partial}))
		check(items.size() <= 1, "nie zwei aus einer Gruppe")
		none += 1 if items.is_empty() else 0
	check_near(none / 2000.0, 0.5, 0.05, "Summe 50: in etwa der Hälfte keiner")


func test_roller_verweise_und_einmal_je_kill() -> void:
	var tables := {
		&"a": [_row({"tabelle": "a", "eintrag": "tabelle:b"}), _row({"tabelle": "a", "eintrag": "tabelle:b"}),
				_row({"tabelle": "a", "eintrag": "wolfszahn"})],
		&"b": [_row({"tabelle": "b", "eintrag": "leinenstoff"}), _row({"tabelle": "b", "eintrag": "tabelle:a"})],
	}
	var rolled: Dictionary = {}
	var items := LootRoller.merge(LootRoller.roll_table(&"a", {}, _rng(3), rolled, _lookup(tables)))
	check_equal(_count(items, &"leinenstoff"), 1, "b über zwei Verweise nur einmal gewürfelt")
	check_equal(_count(items, &"wolfszahn"), 1, "a trotz Kreis nur einmal")
	check(rolled.has(&"a") and rolled.has(&"b"), "beide als gewürfelt gemerkt")
	check(LootRoller.roll_table(&"a", {}, _rng(3), rolled, _lookup(tables)).is_empty(),
			"schon gewürfelt: kein zweites Mal im selben Kill")
	var merged := LootRoller.merge([{"id": &"x", "count": 1}, {"id": &"y", "count": 2}, {"id": &"x", "count": 3}] as Array[Dictionary])
	check_equal(merged, [{"id": &"x", "count": 4}, {"id": &"y", "count": 2}] as Array[Dictionary], "zusammengefasst")


func test_roller_bedingungen() -> void:
	var tables := {&"c": [_row({"tabelle": "c", "eintrag": "wolfszahn", "bedingung": "stufe>=5"}),
			_row({"tabelle": "c", "eintrag": "leinenstoff", "bedingung": "klasse=mage"}),
			_row({"tabelle": "c", "eintrag": "brot_hart", "bedingung": "quest=wolfsplage"}),
			_row({"tabelle": "c", "eintrag": "hauptmann_klinge", "gruppe": "g", "bedingung": "klasse=warrior"}),
			_row({"tabelle": "c", "eintrag": "hauptmann_stab", "gruppe": "g", "bedingung": "klasse=mage"})]}
	var low := LootRoller.roll_table(&"c", {"level": 3, "class_id": &"warrior"}, _rng(4), {}, _lookup(tables))
	check_equal(low, [{"id": &"hauptmann_klinge", "count": 1}] as Array[Dictionary],
			"Stufe 3, Krieger: nur die Kriegerwaffe aus der Gruppe")
	var high := LootRoller.roll_table(&"c", {"level": 5, "class_id": &"mage"}, _rng(4), {}, _lookup(tables))
	check_equal(high, [{"id": &"wolfszahn", "count": 1}, {"id": &"leinenstoff", "count": 1},
			{"id": &"hauptmann_stab", "count": 1}] as Array[Dictionary], "Stufe 5, Magier; Quest nie")


# --- Regeln und Daten -----------------------------------------------------------

func test_tabellen_je_gegner() -> void:
	check_equal(LootRules.tables_for(&"wolf_jung"), [&"wolf_jung"] as Array[StringName], "Wolf: eigene Spalte")
	for id in [&"bandit", &"banditenschuetze", &"banditenhexer"]:
		check_equal(LootRules.tables_for(id), [&"banditen"] as Array[StringName], "%s: gemeinsame Tabelle" % id)
	check_equal(LootRules.tables_for(&"grizzly_alt"), [&"grizzly_alt"] as Array[StringName],
			"Grizzly: leere Spalte = Tabelle mit der Gegner-ID")
	check_equal(LootRules.tables_for(&"banditenhauptmann", &"trainingsgelaende"),
			[&"banditenhauptmann"] as Array[StringName], "Hauptmann, Gebiet ohne Gebietsbeute")
	check(LootRules.tables_for(&"grauschnauze").is_empty(), "Grauschnauze: nur Weltbeute")
	check(Data.familienbeute("tier") == null, "Beispielzeile der Familienbeute entfernt")
	check(Data.beutetabelle(&"tier_plunder").is_empty(), "Beispieltabelle tier_plunder entfernt")


func test_testbeute_aller_test_gegner() -> void:
	check(Data.is_valid(), "Daten fehlerfrei (--daten-pruefen)")
	for row: TableRow in Data.rows("beutetabellen"):
		check_equal(LootConditions.validate(str(row.get_value("bedingung", ""))), "",
				"Bedingung Zeile %d gültig" % row.line)
	var wolf := {}
	for row: TableRow in Data.beutetabelle(&"wolf_jung"):
		wolf[row.get_value("eintrag")] = row.get_value("chance")
	check_equal(wolf, {"wolfspelz_zerrissen": 60.0, "wolfszahn": 30.0, "wolfsfell_zaeh": 40.0},
			"Junger Wolf: Pelz 60 %, Zahn 30 % und zähes Fell 40 % (beide nur mit Quest, #103)")
	check_equal(ItemInfo.type_id(&"wolfspelz_zerrissen"), &"plunder", "Zerrissener Wolfspelz ist Plunder")
	check_equal(ItemInfo.type_id(&"wolfszahn"), &"questgegenstand", "Wolfszahn ist Questgegenstand (#103)")
	var bandits := {}
	for row: TableRow in Data.beutetabelle(&"banditen"):
		bandits[row.get_value("eintrag")] = row.get_value("chance")
	check_equal(bandits, {"leinenstoff": 40.0, "brot_hart": 15.0}, "Banditen: Leinenstoff 40 %, Brot 15 %")
	var grizzly := Data.beutetabelle(&"grizzly_alt")
	check_equal([grizzly.size(), grizzly[0].get_value("eintrag"), grizzly[0].get_value("chance")],
			[1, "baerenfell_dick", 100.0], "Grizzly: Dickes Bärenfell garantiert")
	var group_sum := 0.0
	var talisman := 0.0
	for row: TableRow in Data.beutetabelle(&"banditenhauptmann"):
		if str(row.get_value("gruppe", "")) != "":
			group_sum += float(row.get_value("chance"))
			check_equal(ItemInfo.rarity_id(StringName(str(row.get_value("eintrag")))), &"selten", "Gruppe: selten")
		elif row.get_value("eintrag") == "siegelring_hauptmann":
			talisman = float(row.get_value("chance"))
	check_equal(group_sum, 100.0, "Hauptmann: garantiert einer von drei")
	check_equal(talisman, 5.0, "Hauptmann: 5 % Talisman")
	check_equal(ItemInfo.slot(&"siegelring_hauptmann"), &"talisman", "Siegelring ist ein Talisman")
	check(ItemInfo.origin(&"siegelring_hauptmann") != "", "Talisman mit Herkunftstext")
	check_equal(ItemInfo.effect_auras(&"siegelring_hauptmann").size(), 1, "Talisman mit Platzhalter-Aura")
	check(not bool(Data.familie(&"tier").get_value("gibt_geld", true)), "Tiere geben kein Geld")
	check(bool(Data.familie(&"humanoid").get_value("gibt_geld", false)), "Humanoide geben Geld")


func test_geld_nach_stufe_und_rang() -> void:
	var rng := _rng(5)
	for i in 100:
		check_equal(LootRules.money_for(3, "normal", &"tier", rng), 0, "Tier: kein Geld")
	var low := 1000000
	var high := 0
	for i in 500:
		var money := LootRules.money_for(3, "normal", &"humanoid", rng)
		low = mini(low, money)
		high = maxi(high, money)
	check(low >= 3 and high <= 12, "Stufe 3 normal: 3 bis 12 Kupfer (%d–%d)" % [low, high])
	check(high > low, "Zufall zwischen geld_min und geld_max")
	for i in 200:
		var boss := LootRules.money_for(10, "boss", &"humanoid", rng)
		check(boss >= 50 and boss <= 175, "Boss Stufe 10: (10–35) × 5")
	check(LootRules.money_for(1, "normal", &"humanoid", rng) >= 1, "mindestens 1 Kupfer")


func test_weltbeute() -> void:
	var common := LootRules.world_candidates(&"gewoehnlich", 1, &"mage")
	check_equal(common, [&"test_ring_gewoehnlich"] as Array[StringName], "Stufe 1, Magier: nur Gegenstandsstufe 1–3, tragbar")
	for level in range(1, 11):
		for rarity in [&"gewoehnlich", &"ungewoehnlich", &"selten"]:
			for class_id in [&"warrior", &"rogue", &"monk", &"mage", &"druid"]:
				check(not LootRules.world_candidates(rarity, level, class_id).is_empty(),
						"Weltbeute %s Stufe %d für %s nicht leer" % [rarity, level, class_id])
	check_equal(LootRules.world_candidates(&"episch", 10, &"mage"), [&"test_kette_episch"] as Array[StringName],
			"Episch nur für Stufe 8–12")
	check(LootRules.world_candidates(&"episch", 5, &"").is_empty(), "Episch für Stufe 5: nichts")
	for level in range(1, 16):
		for id in LootRules.world_candidates(&"selten", level, &""):
			check(ItemInfo.slot(id) != &"talisman", "keine Talismane in der Weltbeute (%s)" % id)
			check(absi(ItemInfo.item_level(id) - level) <= 2, "Stufenfenster ± 2 (%s bei %d)" % [id, level])
	var plate := LootRules.world_candidates(&"selten", 13, &"warrior")
	check(plate.has(&"stahl_helm"), "Krieger: Platte als Weltbeute")
	check(not LootRules.world_candidates(&"selten", 13, &"mage").has(&"stahl_helm"), "Magier: keine Platte")
	check(LootRules.world_candidates(&"selten", 13, &"mage").has(&"seide_helm"), "Magier: Stoff")
	var rng := _rng(6)
	for i in 100:
		var loot := LootRules.world_loot("boss", 10, &"warrior", rng)
		var rare := 0
		for item in loot:
			rare += 1 if ItemInfo.rarity_id(item["id"]) == &"selten" else 0
		check_equal(rare, 1, "Boss: garantiert genau ein seltener Gegenstand")
	var found := 0
	for i in 5000:
		found += LootRules.world_loot("normal", 3, &"warrior", rng).size()
	check_near(found / 5000.0, 0.057, 0.015, "normal: 4 + 1,5 + 0,2 % je Kill")


func test_wurf_fuer_einen_kill() -> void:
	var rng := _rng(7)
	var wolf_money := 0
	var wolf_items := 0
	for i in 500:
		var loot := LootRules.roll_for(&"wolf_jung", 2, &"trainingsgelaende", &"warrior", rng)
		wolf_money += int(loot["money"])
		wolf_items += _count(loot["items"], &"wolfspelz_zerrissen")
	check_equal(wolf_money, 0, "Junger Wolf: kein Geld")
	check_near(wolf_items / 500.0, 0.6, 0.07, "Junger Wolf: Pelz in etwa 60 %")
	for i in 50:
		var boss := LootRules.roll_for(&"banditenhauptmann", 10, &"", &"mage", rng)
		var group := 0
		for id in [&"hauptmann_klinge", &"hauptmann_stab", &"hauptmann_umhang"]:
			group += _count(boss["items"], id)
		check(group >= 1, "Hauptmann: mindestens einer der drei (auch Weltbeute möglich)")
		check(int(boss["money"]) >= 50, "Hauptmann: Geld")
		check_equal(_count(boss["items"], &"baerenfell_dick"), 0, "keine fremde Beute")
	var bear := LootRules.roll_for(&"grizzly_alt", 7, &"", &"warrior", rng)
	check_equal(_count(bear["items"], &"baerenfell_dick"), 1, "Grizzly: Bärenfell garantiert")


# --- Leiche und Ablauf ---------------------------------------------------------

func test_corpse_loot() -> void:
	var loot := CorpseLoot.new()
	loot.set_loot(1, 0, [] as Array[Dictionary])
	check(loot.is_empty() and not loot.had_loot, "leere Beute legt nichts an")
	loot.set_loot(1, 25, [{"id": &"wolfszahn", "count": 2}, {"id": &"leinenstoff", "count": 1}] as Array[Dictionary])
	loot.set_loot(5, 0, [{"id": &"wolfszahn", "count": 1}] as Array[Dictionary])
	check_equal(loot.get_peers().size(), 2, "zwei Peers mit Beute")
	check(loot.has_loot_for(1) and loot.has_loot_for(5) and not loot.has_loot_for(9), "nur Berechtigte")
	check_equal(loot.take_money(1), 25, "Geld herausnehmen")
	check_equal(loot.take_money(1), 0, "Geld nur einmal")
	var items := loot.get_items(1)
	check(loot.remove_item(1, int(items[0]["uid"])), "Eintrag entfernt")
	check(not loot.remove_item(1, int(items[0]["uid"])), "kein zweites Mal")
	check(loot.has_loot_for(1), "einer bleibt")
	loot.remove_item(1, int(items[1]["uid"]))
	check(loot.is_empty_for(1) and not loot.is_empty(), "Peer 1 leer, Peer 5 nicht")
	loot.drop_peer(5)
	check(loot.is_empty() and loot.had_loot, "alles genommen")


func test_persoenliche_beute_und_pluendern() -> void:
	var host := _player("1", &"warrior", Vector3(0, 0, 0))
	var other := _player("5", &"mage", Vector3(2, 0, 0))
	var far := _player("6", &"rogue", Vector3(300, 0, 0))
	var parts := _world([host, other, far] as Array[PlayerCharacter])
	var world: FakeWorld = parts[0]
	var service: LootService = parts[1]
	var manager: EnemySpawnManager = parts[2]
	var inventory := Inventory.new()
	host.get_loot().attach_inventory(inventory)
	var received: Array = []
	var failures: PackedStringArray = []
	host.get_loot().loot_received.connect(func(items: Array, money: int) -> void: received.append([items, money]))
	host.get_loot().loot_failed.connect(func(message: String) -> void: failures.append(message))
	var bandit := _spawn(manager, world, &"bandit", 3, Vector3(1, 0, 1))
	_kill(bandit, host)
	var loot := service.get_corpse_loot(bandit.get_path())
	check(loot != null, "Beute für die Leiche gewürfelt")
	if loot == null:
		world.free()
		return
	check(loot.has_loot_for(1) and loot.has_loot_for(5), "Host und Mitspieler in der Nähe berechtigt (Geld)")
	check(not loot.has_loot_for(6), "zu weit entfernter Spieler: keine Beute")
	check(host.get_loot().has_loot_on(bandit), "eigene Leiche mit Beute bekannt")
	check(bandit.get_node_or_null(^"LootSparkle") != null, "Leiche glitzert für den Host")
	check_near(bandit.get_combat().get_corpse_time_left(), 120.0, 0.5, "Leiche liegt leiche_dauer")
	# Mehrere Kills: getrennt gewürfelt (unterschiedliche Beute vorkommend).
	var differs := false
	for i in 30:
		var corpse := CorpseLoot.new()
		for peer_player: PlayerCharacter in [host, other]:
			var rolled := LootRules.roll_for(&"bandit", 3, &"", peer_player.class_id, _rng(100 + i * 2 + peer_player.peer_id))
			var rolled_items: Array[Dictionary] = []
			rolled_items.assign(rolled["items"])
			corpse.set_loot(peer_player.peer_id, int(rolled["money"]), rolled_items)
		if corpse.get_money(1) != corpse.get_money(5) or corpse.get_items(1).size() != corpse.get_items(5).size():
			differs = true
	check(differs, "Beute je Spieler getrennt gewürfelt")
	# Alles nehmen (Host = eigene Instanz, derselbe Weg wie über das Netz).
	var money := loot.get_money(1)
	var items := loot.get_items(1)
	check_equal(host.get_loot().request_take_all(bandit), "", "Wunsch gesendet")
	check_equal(inventory.money, money, "Geld gutgeschrieben")
	for item in items:
		check_equal(inventory.count_item(item["id"]), int(item["count"]), "%s im Inventar" % item["id"])
	check(not loot.has_loot_for(1), "Host hat alles genommen")
	check(loot.has_loot_for(5), "Beute des Mitspielers bleibt")
	check(not host.get_loot().has_loot_on(bandit), "kein Glitzern mehr bekannt")
	check_equal(received.size(), 1, "eine Meldung")
	check_equal(service.host_take_all(host, bandit.get_path()), "keine Beute für diesen Spieler", "nichts doppelt")
	check_near(bandit.get_combat().get_corpse_time_left(), 120.0, 0.5, "Mitspieler hat noch Beute: Leiche bleibt")
	# Der Mitspieler verlässt die Sitzung: seine Beute verfällt, Leiche kürzer.
	service._on_player_left_world(5)
	check(loot.is_empty(), "alles genommen bzw. verfallen")
	check_near(bandit.get_combat().get_corpse_time_left(), 30.0, 0.5, "danach höchstens leiche_dauer_nach_beute")
	check(failures.is_empty(), "keine Fehlermeldung")
	world.free()
	host.free()
	other.free()
	far.free()


func test_voll_einzigartig_und_reichweite() -> void:
	var host := _player("1", &"warrior", Vector3(0, 0, 0))
	var parts := _world([host] as Array[PlayerCharacter])
	var world: FakeWorld = parts[0]
	var service: LootService = parts[1]
	var manager: EnemySpawnManager = parts[2]
	var inventory := Inventory.new()
	host.get_loot().attach_inventory(inventory)
	var failures: PackedStringArray = []
	host.get_loot().loot_failed.connect(func(message: String) -> void: failures.append(message))
	var wolf := _spawn(manager, world, &"wolf_jung", 2, Vector3(1, 0, 1))
	_kill(wolf, host)
	var path := wolf.get_path()
	# Beute festlegen (nicht vom Zufall abhängig): zwei Einträge.
	var loot := CorpseLoot.new()
	loot.set_loot(1, 0, [{"id": &"wolfszahn", "count": 2}, {"id": &"talisman_eberhauer", "count": 1}] as Array[Dictionary])
	service._corpses[path] = loot
	host.get_loot()._set_state(path, true)
	# Inventar voll: alles bleibt in der Leiche.
	while inventory.get_free_slots() > 0:
		inventory.add_item(&"zahn_zerbrochen", ItemInfo.stack_size(&"zahn_zerbrochen"))
	host.get_loot().request_take_all(wolf)
	check_equal(loot.get_items(1).size(), 2, "Inventar voll: beide Einträge bleiben")
	check(failures.has(Inventory.MSG_FULL), "Meldung „Inventar ist voll.“")
	check(host.get_loot().has_loot_on(wolf), "Leiche glitzert weiter")
	check(not loot.is_pending(1), "Gewährung beantwortet")
	# Platz schaffen; einzigartiger Gegenstand schon im Besitz.
	inventory.clear()
	inventory.add_item(&"talisman_eberhauer")
	failures.clear()
	host.get_loot().request_take_all(wolf)
	check_equal(inventory.count_item(&"wolfszahn"), 2, "Wolfszahn genommen")
	check_equal(loot.get_items(1).size(), 1, "einzigartiger Talisman bleibt in der Leiche")
	check(failures.has(Inventory.MSG_UNIQUE), "Meldung „Ihr besitzt diesen Gegenstand bereits.“")
	check(wolf.get_combat().get_corpse_time_left() > 100.0, "Beute übrig: Leiche bleibt lange")
	# Reichweite: zu weit weg (lokal Meldung, beim Host abgelehnt).
	host.global_position = Vector3(40, 0, 0)
	failures.clear()
	check(host.get_loot().request_take_all(wolf) != "", "lokal abgelehnt")
	check(failures.has(AbilityError.text(AbilityError.Code.OUT_OF_RANGE)), "Meldung „Außer Reichweite.“")
	check_equal(service.host_take_all(host, path), "zu weit entfernt", "Host prüft die Entfernung")
	check(host.get_loot().nearest_lootable() == null, "Taste F: keine Leiche in Reichweite")
	# Ausstehende Gewährung: kein zweites Mal.
	host.global_position = Vector3(0, 0, 0)
	loot.set_pending(1, true)
	check_equal(service.host_take_all(host, path), "Gewährung steht noch aus", "nichts doppelt")
	loot.set_pending(1, false)
	check(host.get_loot().nearest_lootable() == wolf, "Taste F findet die Leiche")
	inventory.clear()
	check(host.get_loot().take_all_nearest(), "Taste F plündert")
	check(loot.is_empty(), "alles genommen")
	check_near(wolf.get_combat().get_corpse_time_left(), 30.0, 0.5, "Leiche verschwindet nach 30 s")
	# Kein Spieler als Töter: keine Beute, Leiche bleibt leiche_dauer.
	var other_wolf := _spawn(manager, world, &"wolf_jung", 2, Vector3(2, 0, 2))
	_kill(other_wolf, null)
	check(service.get_corpse_loot(other_wolf.get_path()) == null, "ohne Spieler als Töter: keine Beute")
	world.free()
	host.free()


func test_glitzern_nur_bei_eigener_beute() -> void:
	var host := _player("1", &"warrior", Vector3(0, 0, 0))
	var parts := _world([host] as Array[PlayerCharacter])
	var world: FakeWorld = parts[0]
	var manager: EnemySpawnManager = parts[2]
	var wolf := _spawn(manager, world, &"wolf_jung", 2, Vector3(1, 0, 1))
	_kill(wolf, null)
	var loot := host.get_loot()
	check(wolf.get_node_or_null(^"LootSparkle") == null, "ohne Beute kein Glitzern")
	loot._set_state(wolf.get_path(), true)
	var sparkle := wolf.get_node_or_null(^"LootSparkle") as LootSparkle
	check(sparkle != null, "mit Beute Glitzern")
	check_equal(UnitColors.loot_sparkle_color(), ThemeDB.get_project_theme().get_color(&"loot_sparkle", &"UnitColors"),
			"Farbe aus dem Theme")
	loot._set_state(wolf.get_path(), false)
	check(sparkle == null or sparkle.is_queued_for_deletion(), "Beute genommen: Glitzern weg")
	check(not loot.has_any_loot(), "keine Leiche mehr mit Beute")
	world.free()
	host.free()


## Auf dem Client kann die Beute-Nachricht des Hosts vor dem Abgleich der
## Lebenspunkte ankommen: der Eintrag darf dann nicht verloren gehen.
func test_beute_vor_dem_tod_bleibt_erhalten() -> void:
	var host := _player("1", &"warrior", Vector3(0, 0, 0))
	var parts := _world([host] as Array[PlayerCharacter])
	var world: FakeWorld = parts[0]
	var manager: EnemySpawnManager = parts[2]
	var wolf := _spawn(manager, world, &"wolf_jung", 2, Vector3(1, 0, 1))
	var loot := host.get_loot()
	loot._set_state(wolf.get_path(), true)
	check(loot.get_lootable_corpses().is_empty(), "lebender Gegner ist noch keine Leiche")
	check(loot.has_any_loot(), "Eintrag bleibt bis zum Tod erhalten")
	_kill(wolf, null)
	check_equal(loot.get_lootable_corpses().size(), 1, "nach dem Tod plünderbar")
	world.free()
	host.free()


# --- Erfahrung -----------------------------------------------------------------

func test_kill_erfahrung_nur_fuer_berechtigte() -> void:
	var near := _player("1", &"warrior", Vector3(0, 0, 0), 2)
	var far := _player("5", &"mage", Vector3(200, 0, 0), 2)
	var parts := _world([near, far] as Array[PlayerCharacter])
	var world: FakeWorld = parts[0]
	var service: LootService = parts[1]
	var manager: EnemySpawnManager = parts[2]
	var wolf := _spawn(manager, world, &"wolf_jung", 2, Vector3(2, 0, 0))
	var eligible := world.experience.get_eligible(wolf, near)
	check_equal(eligible, [near] as Array[PlayerCharacter], "nur der Nahe ist berechtigt")
	check_equal(service.get_eligible(wolf, near), eligible, "Beute nutzt dieselben Berechtigten")
	check(world.experience.get_eligible(wolf, wolf).is_empty(), "Gegner als Töter: niemand")
	_kill(wolf, near)
	check_equal(near.get_experience().experience, LevelRules.kill_experience(2, "normal", 2),
			"Berechtigter erhält die Kill-Erfahrung")
	check_equal(far.get_experience().experience, 0, "Entfernter erhält keine Erfahrung")
	var loot := service.get_corpse_loot(wolf.get_path())
	check(loot == null or not loot.has_loot_for(5), "Entfernter erhält keine Beute")
	world.free()
	near.free()
	far.free()


# --- Prüfwerkzeug und Meldungen -------------------------------------------------

func test_pruefwerkzeug() -> void:
	check(LootSimulator.parse_spec("").has("error"), "ohne Gegner: Fehler")
	check(LootSimulator.parse_spec("gibtsnicht").has("error"), "unbekannter Gegner")
	check(LootSimulator.parse_spec("wolf_jung,stufe=0").has("error"), "Stufe 0")
	check(LootSimulator.parse_spec("wolf_jung,klasse=paladin").has("error"), "unbekannte Klasse")
	check(LootSimulator.parse_spec("tabelle:gibtsnicht").has("error"), "unbekannte Tabelle")
	var spec := LootSimulator.parse_spec("banditenhauptmann,anzahl=2000,klasse=warrior,seed=7")
	check_equal([spec["target"], spec["level"], spec["count"], spec["class_id"], spec["seed"]],
			[&"banditenhauptmann", 10, 2000, &"warrior", 7], "Angabe zerlegt, Stufe aus der Spawngruppe")
	var stats := LootSimulator.simulate(spec)
	check_equal(int(stats["empty"]), 0, "Hauptmann lässt immer etwas fallen")
	check_equal(int(stats["rarity_kills"].get(&"selten", 0)), 2000, "Selten garantiert")
	check_near(int(stats["rarity_kills"].get(&"episch", 0)) / 2000.0, 0.10, 0.03, "Episch etwa 10 %")
	check_near(int(stats["item_kills"].get(&"siegelring_hauptmann", 0)) / 2000.0, 0.05, 0.02, "Talisman etwa 5 %")
	check_equal(LootSimulator.simulate(spec), stats, "fester Seed: gleiches Ergebnis")
	var lines := LootSimulator.report(stats)
	check(lines[0].contains("Banditenhauptmann") and lines[0].contains("2.000"), "Kopfzeile")
	check(lines.size() >= 9, "Seltenheiten und häufigste Gegenstände")
	var wolf := LootSimulator.simulate(LootSimulator.parse_spec("wolf_jung,anzahl=1000,seed=3"))
	check_equal(int(wolf["money_total"]), 0, "Wolf: kein Geld")
	var table := LootSimulator.parse_spec("tabelle:banditen,anzahl=1000")
	check(table["is_table"] and int(LootSimulator.simulate(table)["money_total"]) == 0, "Tabelle allein: ohne Geld")


func test_meldungen() -> void:
	check_equal(GameWorld.loot_messages([{"id": &"wolfszahn", "count": 2}, {"id": &"leinenstoff", "count": 1}], 123),
			PackedStringArray(["Ihr erhaltet Beute: Wolfszahn ×2", "Ihr erhaltet Beute: Leinenstoff",
			"Ihr erhaltet 1 Silber 23 Kupfer"]), "Klartext im Log")
	check(GameWorld.loot_messages([], 0).is_empty(), "nichts erhalten: keine Meldung")
