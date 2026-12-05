extends TestSuite
## Tests für Quests (Ticket #102, Teil 1a), ohne Netzwerk (die eigene Instanz
## ist der Host; Peer 1 ist die eigene Figur). Zufall (Schaden beim Töten)
## mit festem Seed (Combat._random in before_all).
## - Daten: quests.csv, quest_ziele.csv, quest_max_aktiv, Zugriff über Data
## - Datenprüfung (QuestDataCheck): Ziel passend zur Art, Quest ohne Ziel,
##   Vorgänger-Schleifen, Platzhalter, doppelte Auswahl, Warnungen
## - Regeln (QuestRules): Annehmen (Stufe, Vorgänger, doppelt, abgeschlossen,
##   Questlog voll), Kill-Zuordnung nach ID und Familie, nie über die Anzahl,
##   Zielzeilen, Bereinigen beim Laden
## - Ablauf mit echten Figuren (PlayerQuests, QuestService): Kills für alle
##   Berechtigten (Gruppe im Umkreis), Abgabe mit Erfahrung, Geld und
##   Gegenständen, Sammelziele aus dem Inventar, Inventar voll ohne Verlust,
##   NPC-Prüfung, Abbrechen, ausstehende Abgabe, Zurücksetzen
## - Speichern und Beitreten: CharacterData, NetPlayerInfo (Quests nicht in
##   der Spielerliste an alle), bereinigter Stand beim Erzeugen der Figur

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const KILL_QUEST := &"wolfsplage"
const COLLECT_QUEST := &"zaehne_fuers_dorf"
const FAMILY_QUEST := &"spuren_im_gras"
const NPC := &"dorfbewohnerin"
const FILLER := &"zahn_zerbrochen"

var _root: Node3D = null


## Welt-Ersatz für ExperienceService und QuestService.
class FakeWorld:
	extends Node
	signal unit_died(unit: Unit, killer: Unit)
	var players: Array[PlayerCharacter] = []
	var experience: ExperienceService = null

	func get_all_players() -> Array[PlayerCharacter]:
		return players

	func get_experience_service() -> ExperienceService:
		return experience


func before_all() -> void:
	Combat._random = RandomNumberGenerator.new()
	Combat._random.seed = 102
	_root = Node3D.new()
	_root.name = "QuestTest"
	tree.root.add_child(_root)


func after_all() -> void:
	Combat._random = null
	if _root != null:
		_root.free()


func _player(peer_name: String, at: Vector3, level := 3, quests: Dictionary = {}) -> PlayerCharacter:
	var player: PlayerCharacter = PLAYER_SCENE.instantiate()
	player.name = peer_name
	player.display_name = "Test" + peer_name
	player.race_id = &"human"
	player.class_id = &"warrior"
	var c := CharacterData.new()
	c.character_name = player.display_name
	c.race_id = &"human"
	c.class_id = &"warrior"
	c.level = level
	c.quests = quests
	player.setup_from_info(NetPlayerInfo.from_character(int(peer_name), c))
	player.position = at
	_root.add_child(player)
	return player


## Welt-Ersatz mit Erfahrung, Quests und Gegner-Spawner. Gibt
## [world, quest_service, manager] zurück.
func _world(players: Array[PlayerCharacter]) -> Array:
	var world := FakeWorld.new()
	world.name = "World"
	world.players = players
	_root.add_child(world)
	var experience := ExperienceService.new()
	world.add_child(experience)
	experience.setup(world)
	world.experience = experience
	var quests := QuestService.new()
	world.add_child(quests)
	quests.setup(world)
	var units := Node3D.new()
	units.name = "Units"
	world.add_child(units)
	var manager := EnemySpawnManager.new()
	world.add_child(manager)
	manager.setup(units)
	manager.set_seed(102)
	return [world, quests, manager]


func _spawn(manager: EnemySpawnManager, world: FakeWorld, enemy_id: StringName, level: int, at: Vector3) -> Enemy:
	var enemy := manager.spawn_free(enemy_id, level, Transform3D(Basis.IDENTITY, at))
	enemy.died.connect(func(killer: Unit) -> void: world.unit_died.emit(enemy, killer))
	return enemy


func _kill(enemy: Enemy, killer: Unit) -> void:
	Combat.deal_damage(killer, enemy, enemy.get_stats().health + 1.0, &"physisch")


func _row(table: String, line: int, values: Dictionary) -> TableRow:
	var row := TableRow.new()
	row.table = table
	row.line = line
	row.values = values
	return row


func _errors(data_set: DataSet) -> String:
	var lines: PackedStringArray = []
	for e in data_set.errors:
		lines.append(e.to_text())
	return "\n".join(lines)


## Füllt jeden freien Platz mit vollen Stapeln Plunder.
func _fill(inventory: Inventory) -> void:
	var stack := ItemInfo.stack_size(FILLER)
	while inventory.get_free_slots() > 0:
		inventory.add_item(FILLER, stack)


# --- Daten ---------------------------------------------------------------------

func test_daten() -> void:
	for id: StringName in [KILL_QUEST, COLLECT_QUEST, FAMILY_QUEST]:
		check(Data.quest(id) != null, "Quest %s in quests.csv" % id)
		check(not Data.quest_ziele(id).is_empty(), "Quest %s hat Ziele" % id)
	var kill_goals := Data.quest_ziele(KILL_QUEST)
	check_equal(str(kill_goals[0].get_value("art", "")), "toeten_gegner", "Wolfsplage: töte X")
	check_equal(str(kill_goals[0].get_value("ziel", "")), "wolf_jung", "Ziel Junger Wolf")
	var collect_goals := Data.quest_ziele(COLLECT_QUEST)
	check_equal(str(collect_goals[0].get_value("art", "")), "sammeln", "Zähne fürs Dorf: sammle Y")
	check_equal(str(collect_goals[0].get_value("ziel", "")), "wolfszahn", "Ziel Wolfszahn")
	check_equal(str(Data.quest_ziele(FAMILY_QUEST)[0].get_value("art", "")), "toeten_familie", "Familienziel")
	check_equal(QuestRules.max_active(), 10, "quest_max_aktiv = 10")
	check_equal(Data.quests_von_geber(NPC).size(), 4, "vier Quests bei der Dorfbewohnerin (seit #125 mit Kräuter für Alma)")
	check_equal(Data.quests_zu_abgabe(NPC).size(), 3, "leere Abgabe = beim Questgeber")
	check_equal(Data.quests_zu_abgabe(&"schmied").size(), 2,
			"Zähne fürs Dorf (#120) und Folgequest Felle für den Schmied (#103) beim Schmied")
	check(Data.quests_von_geber(&"niemand").is_empty(), "unbekannter NPC: keine Quests")
	var errors := Data.get_errors()
	check(errors.filter(func(e: DataError) -> bool: return e.file.begins_with("quest")).is_empty(),
			"keine Fehler in den Quest-Tabellen")


func test_datenpruefung() -> void:
	var data_set := DataSet.new()
	data_set.tables["gegner"] = [_row("gegner", 3, {"id": "wolf_jung"})]
	data_set.tables["familien"] = [_row("familien", 3, {"familie": "tier"})]
	data_set.tables["gegenstaende"] = [_row("gegenstaende", 3, {"id": "wolfszahn"})]
	data_set.tables["npc_rollen"] = [_row("npc_rollen", 3, {"npc": "anna", "rolle": "questgeber"})]
	var quest := func(line: int, id: String, values: Dictionary) -> TableRow:
		var defaults := {"id": id, "text": "Text", "fortschritt_text": "", "abschluss_text": "Fertig",
				"geber": "anna", "abgabe": "", "vorgaenger": "", "erfahrung": 10, "geld": 0,
				"belohnung_gegenstaende": {}, "auswahl_gegenstaende": []}
		defaults.merge(values, true)
		return _row("quests", line, defaults)
	data_set.tables["quests"] = [
		quest.call(3, "gut", {}),
		quest.call(4, "ohne_ziel", {}),
		quest.call(5, "a", {"vorgaenger": "b", "text": "Hallo {volk}"}),
		quest.call(6, "b", {"vorgaenger": "a"}),
		quest.call(7, "selbst", {"vorgaenger": "selbst"}),
		quest.call(8, "leer", {"erfahrung": 0}),
		quest.call(9, "doppelt", {"auswahl_gegenstaende": ["wolfszahn", "wolfszahn"]}),
	]
	data_set.tables["quest_ziele"] = [
		_row("quest_ziele", 3, {"quest": "gut", "art": "toeten_gegner", "ziel": "wolf_jung"}),
		_row("quest_ziele", 4, {"quest": "gut", "art": "toeten_familie", "ziel": "tier"}),
		_row("quest_ziele", 5, {"quest": "gut", "art": "sammeln", "ziel": "wolfszahn"}),
		_row("quest_ziele", 6, {"quest": "a", "art": "toeten_gegner", "ziel": "tier"}),
		_row("quest_ziele", 7, {"quest": "b", "art": "toeten_familie", "ziel": "wolf_jung"}),
		_row("quest_ziele", 8, {"quest": "selbst", "art": "sammeln", "ziel": "baer"}),
		_row("quest_ziele", 9, {"quest": "leer", "art": "sammeln", "ziel": "wolfszahn"}),
		_row("quest_ziele", 10, {"quest": "doppelt", "art": "sammeln", "ziel": "wolfszahn"}),
	]
	QuestDataCheck.check(data_set)
	var text := _errors(data_set)
	check(not text.contains("Zeile 3,"), "gültige Quest und Ziele ohne Fehler: %s" % text)
	check(text.contains("Gegner ‚tier‘ gibt es nicht"), "Gegner-Ziel geprüft")
	check(text.contains("Familie ‚wolf_jung‘ gibt es nicht"), "Familien-Ziel geprüft")
	check(text.contains("Gegenstand ‚baer‘ gibt es nicht"), "Sammel-Ziel geprüft")
	check(text.contains("‚ohne_ziel‘ hat kein Ziel"), "Quest ohne Ziel gemeldet")
	check(text.contains("Vorgänger-Schleife: a → b → a") or text.contains("Vorgänger-Schleife: b → a → b"),
			"Schleife a/b gemeldet")
	check(text.contains("Vorgänger-Schleife: selbst → selbst"), "Quest als eigener Vorgänger gemeldet")
	check_equal(text.count("Vorgänger-Schleife"), 2, "jede Schleife einmal")
	check(text.contains("{volk}"), "unbekannter Platzhalter gemeldet")
	check(text.contains("‚wolfszahn‘ steht doppelt"), "doppelte Auswahl gemeldet")
	var warnings: PackedStringArray = []
	for w in data_set.warnings:
		warnings.append(w.to_text())
	var warning_text := "\n".join(warnings)
	check(warning_text.contains("‚leer‘ hat keine Belohnung"), "Warnung: keine Belohnung")
	check_equal(data_set.warnings.size(), 1, "sonst keine Warnung")
	# Rolle „questgeber“ (#120): geprüft, sobald sie registriert ist.
	var had_role := NpcRoles.has_role(&"questgeber")
	if not had_role:
		NpcRoles.register(&"questgeber", load("res://scripts/npc/roles/simple_role.gd"))
	var roles := DataSet.new()
	roles.tables = data_set.tables.duplicate()
	roles.tables["quests"] = [quest.call(3, "gut", {"abgabe": "bert"})]
	QuestDataCheck.check(roles)
	check(_errors(roles).contains("‚bert‘ hat nicht die Rolle „questgeber“"), "Abgabe-NPC ohne Rolle gemeldet")
	check(not _errors(roles).contains("‚anna‘"), "Geber mit Rolle in Ordnung")
	if not had_role:
		NpcRoles.unregister(&"questgeber")
	check(Data.get_warnings().filter(func(w: DataError) -> bool: return w.file.begins_with("quest")).is_empty(),
			"keine Warnungen zu den Quest-Tabellen")


# --- Regeln --------------------------------------------------------------------

func test_annehmen_regeln() -> void:
	var state := QuestRules.empty_state()
	check_equal(QuestRules.accept_reason(state, &"gibt_es_nicht", 5), QuestRules.MSG_UNKNOWN, "unbekannt")
	check_equal(QuestRules.status(state, KILL_QUEST, 1), QuestRules.Status.AVAILABLE, "Wolfsplage verfügbar")
	check_equal(QuestRules.status(state, FAMILY_QUEST, 5), QuestRules.Status.LOCKED, "ohne Vorgänger gesperrt")
	check_equal(QuestRules.accept_reason(state, FAMILY_QUEST, 5), QuestRules.MSG_PREDECESSOR % "Wolfsplage",
			"Vorgänger fehlt")
	check_equal(QuestRules.accept_reason(state, KILL_QUEST, 1), "", "annehmbar")
	QuestRules.accept(state, KILL_QUEST)
	check_equal(QuestRules.counters(state, KILL_QUEST), [0], "ein Zähler je Ziel")
	check_equal(QuestRules.accept_reason(state, KILL_QUEST, 1), QuestRules.MSG_ACTIVE, "schon angenommen")
	check_equal(QuestRules.status(state, KILL_QUEST, 1), QuestRules.Status.ACTIVE, "in Arbeit")
	QuestRules.complete(state, KILL_QUEST)
	check(not QuestRules.is_active(state, KILL_QUEST) and QuestRules.is_done(state, KILL_QUEST), "abgeschlossen")
	check_equal(QuestRules.accept_reason(state, KILL_QUEST, 1), QuestRules.MSG_DONE, "nicht wiederholbar")
	check_equal(QuestRules.accept_reason(state, FAMILY_QUEST, 1), QuestRules.MSG_LEVEL % 2, "Mindeststufe 2")
	check_equal(QuestRules.status(state, FAMILY_QUEST, 1), QuestRules.Status.LOCKED, "unter der Mindeststufe gesperrt")
	check_equal(QuestRules.accept_reason(state, FAMILY_QUEST, 2), "", "mit Vorgänger und Stufe annehmbar")
	# Questlog voll: so viele aktive Quests wie quest_max_aktiv.
	var full := QuestRules.empty_state()
	for i in QuestRules.max_active():
		(full[QuestRules.ACTIVE] as Dictionary)["platzhalter_%d" % i] = [0]
	check_equal(QuestRules.accept_reason(full, KILL_QUEST, 1), QuestRules.MSG_LOG_FULL, "Questlog ist voll.")
	check_equal(QuestRules.status(full, KILL_QUEST, 1), QuestRules.Status.AVAILABLE, "volles Questlog sperrt nicht")
	check(QuestRules.abandon(state, FAMILY_QUEST) == false, "Abbrechen einer nicht aktiven Quest: nichts")


func test_kill_zuordnung() -> void:
	var state := QuestRules.empty_state()
	QuestRules.accept(state, KILL_QUEST)
	QuestRules.complete(state, KILL_QUEST)
	QuestRules.accept(state, FAMILY_QUEST)
	check(QuestRules.add_kill(state, &"bandit", &"humanoid").is_empty(), "Bandit zählt nicht")
	var changes := QuestRules.add_kill(state, &"wolf_jung", &"tier")
	check_equal(changes, [[String(FAMILY_QUEST), 0, 1]], "Wolf zählt über die Familie Tier")
	var again := QuestRules.empty_state()
	QuestRules.accept(again, KILL_QUEST)
	QuestRules.accept(again, FAMILY_QUEST)
	(again[QuestRules.DONE] as Array).append(String(KILL_QUEST))  # nur für den Test, Vorgänger egal
	changes = QuestRules.add_kill(again, &"wolf_jung", &"tier")
	check_equal(changes.size(), 2, "ein Kill zählt für beide Quests (ID und Familie)")
	check(QuestRules.add_kill(again, &"", &"tier").size() == 1, "nur Familie: nur das Familienziel")
	for i in 10:
		QuestRules.add_kill(again, &"wolf_jung", &"tier")
	check_equal(QuestRules.counters(again, KILL_QUEST), [6], "nie über die Anzahl (6)")
	check_equal(QuestRules.counters(again, FAMILY_QUEST), [3], "nie über die Anzahl (3)")
	check(QuestRules.add_kill(again, &"wolf_jung", &"tier").is_empty(), "erfüllte Ziele zählen nicht weiter")
	check(QuestRules.is_complete(again, KILL_QUEST), "Wolfsplage erfüllt")
	var goal := Data.quest_ziele(KILL_QUEST)[0]
	check_equal(QuestRules.goal_text(goal, 3), "Junge Wölfe: 3/6", "Zielzeile mit Anzeige-Text")
	check_equal(QuestRules.goal_text(goal, 6), "Junge Wölfe: 6/6 (erfüllt)", "erfüllt als Text")
	var collect := Data.quest_ziele(COLLECT_QUEST)[0]
	check_equal(QuestRules.goal_text(collect, 1), "Wolfszahn: 1/4", "ohne Anzeige: Name aus den Daten")


func test_sanitize() -> void:
	var result := QuestRules.sanitize({
		"aktiv": {"wolfsplage": [99], "gibt_es_nicht": [1], "zaehne_fuers_dorf": [3], "spuren_im_gras": ["x"]},
		"abgeschlossen": ["spuren_im_gras", "alt", "spuren_im_gras"],
	})
	var state: Dictionary = result["state"]
	check_equal(QuestRules.counters(state, KILL_QUEST), [6], "Zähler auf die Anzahl begrenzt")
	check_equal(QuestRules.counters(state, COLLECT_QUEST), [0], "Sammelziel ohne Zähler")
	check(not QuestRules.is_active(state, &"gibt_es_nicht"), "unbekannte aktive Quest verworfen")
	check(not QuestRules.is_active(state, FAMILY_QUEST), "abgeschlossen geht vor aktiv")
	check_equal(QuestRules.done_ids(state), [FAMILY_QUEST] as Array[StringName], "unbekannte und doppelte abgeschlossene verworfen")
	check_equal((result["removed"] as PackedStringArray).size(), 3, "drei Gründe")
	check_equal(QuestRules.sanitize("Unsinn")["state"], QuestRules.empty_state(), "falscher Typ: leer")
	check_equal(QuestRules.sanitize({"aktiv": {"wolfsplage": "x"}})["state"][QuestRules.ACTIVE], {"wolfsplage": [0]},
			"falsche Zähler: 0")


# --- Ablauf mit Figuren ----------------------------------------------------------

func test_kills_fuer_berechtigte() -> void:
	var host := _player("1", Vector3.ZERO)
	var mate := _player("5", Vector3(2, 0, 0))
	var far := _player("6", Vector3(300, 0, 0))
	var idle := _player("7", Vector3(1, 0, 2))
	var parts := _world([host, mate, far, idle] as Array[PlayerCharacter])
	var world: FakeWorld = parts[0]
	var manager: EnemySpawnManager = parts[2]
	var progress: Array = []
	host.get_quests().quest_progress.connect(func(quest_id: StringName, index: int, value: int, needed: int) -> void:
		progress.append([quest_id, index, value, needed]))
	for player: PlayerCharacter in [host, mate, far]:
		check_equal(player.get_quests().host_accept(KILL_QUEST, NodePath(), true), "", "%s nimmt an" % player.name)
	# Grauer Gegner (Stufe 1 gegen Stufe 3) zählt trotzdem.
	var wolf := _spawn(manager, world, &"wolf_jung", 1, Vector3(1, 0, 1))
	_kill(wolf, mate)
	check_equal(QuestRules.counters(host.get_quests().get_state(), KILL_QUEST), [1], "Host im Umkreis zählt (Kill des Mitspielers)")
	check_equal(QuestRules.counters(mate.get_quests().get_state(), KILL_QUEST), [1], "Töter zählt")
	check_equal(QuestRules.counters(far.get_quests().get_state(), KILL_QUEST), [0], "zu weit weg: zählt nicht")
	check(not idle.get_quests().is_active(KILL_QUEST), "ohne Quest: nichts")
	check_equal(progress, [[KILL_QUEST, 0, 1, 6]], "Fortschritt beim Besitzer gemeldet")
	var bandit := _spawn(manager, world, &"bandit", 3, Vector3(1, 0, -1))
	_kill(bandit, host)
	check_equal(QuestRules.counters(host.get_quests().get_state(), KILL_QUEST), [1], "falscher Gegner zählt nicht")
	# Kill eines Gegners durch einen Gegner (kein Spieler): niemand zählt.
	var service: QuestService = parts[1]
	var other := _spawn(manager, world, &"wolf_jung", 2, Vector3(0, 0, 3))
	check(service.host_count_kill(other, bandit).is_empty(), "Gegner als Töter: niemand")
	world.free()
	for player in [host, mate, far, idle]:
		player.free()


func test_abgabe_mit_belohnung() -> void:
	var host := _player("1", Vector3.ZERO, 2)
	var parts := _world([host] as Array[PlayerCharacter])
	var world: FakeWorld = parts[0]
	var quests := host.get_quests()
	var inventory := Inventory.new()
	quests.attach_inventory(inventory)
	var events: PackedStringArray = []
	var rewards: Array = []
	var failures: PackedStringArray = []
	quests.quest_accepted.connect(func(id: StringName) -> void: events.append("angenommen:" + id))
	quests.quest_completed.connect(func(id: StringName) -> void: events.append("abgeschlossen:" + id))
	quests.rewards_received.connect(func(items: Array, money: int) -> void: rewards.append([items, money]))
	quests.request_failed.connect(func(message: String) -> void: failures.append(message))
	quests.request_dev("accept", String(KILL_QUEST))
	check(quests.is_active(KILL_QUEST), "über das Entwickler-Panel angenommen")
	check_equal(quests.request_turn_in(KILL_QUEST, null), QuestRules.MSG_NOT_COMPLETE, "noch nicht erfüllt")
	check(failures.has(QuestRules.MSG_NOT_COMPLETE), "Meldung „noch nicht erfüllt“")
	failures.clear()
	quests.request_dev("fill", String(KILL_QUEST))
	check(quests.is_complete(KILL_QUEST), "Kill-Ziele erfüllt")
	check_equal(quests.get_goal_lines(KILL_QUEST), PackedStringArray(["Junge Wölfe: 6/6 (erfüllt)"]), "Zielzeile")
	check_equal(quests.get_status(KILL_QUEST), QuestRules.Status.COMPLETE, "abgebbar")
	# Ohne Auswahl: abgelehnt; mit falscher Auswahl ebenso.
	check_equal(quests.host_turn_in(KILL_QUEST, NodePath(), &"", true), QuestRules.MSG_CHOOSE, "Auswahl nötig")
	check_equal(quests.host_turn_in(KILL_QUEST, NodePath(), &"wolfsfell", true), QuestRules.MSG_CHOOSE, "falsche Auswahl")
	var xp_before := host.get_experience().experience
	var level_before := host.level
	check_equal(quests.host_turn_in(KILL_QUEST, NodePath(), &"eisen_schuhe", true), "", "Abgabe mit Auswahl")
	check(quests.is_done(KILL_QUEST) and not quests.is_active(KILL_QUEST), "abgeschlossen")
	check_equal(inventory.count_item(&"brot_hart"), 5, "feste Belohnung im Inventar")
	check_equal(inventory.count_item(&"eisen_schuhe"), 1, "gewählte Belohnung im Inventar")
	check_equal(inventory.count_item(&"leinen_schuhe"), 0, "nicht gewählte Belohnung nicht")
	check_equal(inventory.money, 150, "Geld gutgeschrieben")
	check(host.level > level_before or host.get_experience().experience == xp_before + 250, "250 Erfahrung gewährt")
	check_equal(events, PackedStringArray(["angenommen:wolfsplage", "abgeschlossen:wolfsplage"]), "Ereignisse")
	check_equal(rewards.size(), 1, "eine Belohnungsmeldung")
	check_equal(quests.host_turn_in(KILL_QUEST, NodePath(), &"eisen_schuhe", true), QuestRules.MSG_DONE, "nicht doppelt")
	check_equal(inventory.count_item(&"brot_hart"), 5, "nichts doppelt")
	# Danach ist die Folgequest frei (Stufe 2, Vorgänger erledigt).
	check_equal(quests.get_status(FAMILY_QUEST), QuestRules.Status.AVAILABLE, "Folgequest verfügbar")
	check(failures.is_empty(), "keine Fehlermeldung: %s" % ", ".join(failures))
	world.free()
	host.free()


func test_sammeln_und_inventar_voll() -> void:
	var host := _player("1", Vector3.ZERO)
	var parts := _world([host] as Array[PlayerCharacter])
	var world: FakeWorld = parts[0]
	var quests := host.get_quests()
	var inventory := Inventory.new()
	quests.attach_inventory(inventory)
	var progress: Array = []
	var failures: PackedStringArray = []
	quests.quest_progress.connect(func(_id: StringName, _index: int, value: int, _needed: int) -> void:
		progress.append(value))
	quests.request_failed.connect(func(message: String) -> void: failures.append(message))
	inventory.add_item(&"wolfszahn", 1)
	quests.request_dev("accept", String(COLLECT_QUEST))
	check_equal(quests.get_progress(COLLECT_QUEST, 0), 1, "zählt auch, was vorher da war")
	check(not quests.is_complete(COLLECT_QUEST), "1/4 nicht erfüllt")
	inventory.add_item(&"wolfszahn", 2)
	check_equal(progress, [3], "Fortschritt bei Inventaränderung gemeldet")
	check_equal(quests.request_turn_in(COLLECT_QUEST, null), QuestRules.MSG_NOT_COMPLETE, "3/4 nicht abgebbar")
	# Der Host kennt das Inventar nicht: er lässt den Besitzer prüfen.
	check_equal(quests.host_turn_in(COLLECT_QUEST, NodePath(), &"", true), "", "Host schickt die Abgabe")
	check(quests.is_active(COLLECT_QUEST), "Besitzer lehnt ab: Quest bleibt aktiv")
	check_equal(inventory.count_item(&"wolfszahn"), 3, "nichts entfernt")
	check(not quests.is_turn_in_pending(COLLECT_QUEST), "nichts mehr ausstehend")
	inventory.add_item(&"wolfszahn", 3)
	check_equal(quests.get_goal_lines(COLLECT_QUEST), PackedStringArray(["Wolfszahn: 4/4 (erfüllt)"]), "höchstens 4/4")
	# Inventar voll: Die Zähne liegen in einem Stapel, das Entfernen macht
	# keinen Platz frei; der Umhang passt nicht.
	_fill(inventory)
	var snapshot := inventory.to_save()
	progress.clear()
	quests.request_dev("turn_in", String(COLLECT_QUEST))
	check(quests.is_active(COLLECT_QUEST), "Inventar voll: Quest bleibt aktiv")
	check_equal(inventory.to_save(), snapshot, "Inventar unverändert")
	check_equal(inventory.money, 0, "kein Geld")
	check(failures.has(Inventory.MSG_FULL), "„Inventar ist voll.“ gemeldet")
	check(progress.is_empty(), "keine Fortschrittsmeldung beim Zurücknehmen")
	# Platz schaffen: Abgabe klappt, genau 4 Zähne weg.
	var plunder := inventory.find_item(FILLER)
	inventory.remove_at(plunder.x, plunder.y)
	quests.request_dev("turn_in", String(COLLECT_QUEST))
	check(quests.is_done(COLLECT_QUEST), "abgegeben")
	check_equal(inventory.count_item(&"wolfszahn"), 2, "vier Zähne entfernt, Rest bleibt")
	check_equal(inventory.count_item(&"umhang_wolle"), 1, "Belohnung im Inventar")
	check_equal(inventory.money, 100, "Geld gutgeschrieben")
	check(progress.is_empty(), "keine Fortschrittsmeldung bei der Abgabe")
	world.free()
	host.free()


func test_npc_pruefung_abbrechen_und_zuruecksetzen() -> void:
	var host := _player("1", Vector3.ZERO)
	var mate := _player("5", Vector3(1, 0, 0))
	var parts := _world([host, mate] as Array[PlayerCharacter])
	var world: FakeWorld = parts[0]
	var units := Node3D.new()
	units.name = "NpcUnits"
	world.add_child(units)
	var npcs := NpcSpawnManager.new()
	units.add_child(npcs)
	npcs.setup(units)
	var npc := npcs.spawn(NPC, Transform3D(Basis.IDENTITY, Vector3(0, 0, -2)))
	var quests := host.get_quests()
	var path := npc.get_path()
	check_equal(quests.host_accept(KILL_QUEST, NodePath()), "Diese Quest gibt es hier nicht.", "ohne NPC abgelehnt")
	check_equal(quests.host_accept(KILL_QUEST, path), AbilityError.text(AbilityError.Code.OUT_OF_RANGE),
			"ohne Gespräch abgelehnt")
	npc.host_begin_talk(host)
	check_equal(quests.host_accept(KILL_QUEST, path), "", "im Gespräch mit dem Geber angenommen")
	check_equal(mate.get_quests().host_accept(KILL_QUEST, path), AbilityError.text(AbilityError.Code.OUT_OF_RANGE),
			"anderer Spieler spricht nicht mit dem NPC")
	check(not mate.get_quests().is_active(KILL_QUEST), "Mitspieler hat die Quest nicht")
	var failures: PackedStringArray = []
	quests.request_failed.connect(func(message: String) -> void: failures.append(message))
	check_equal(quests.request_accept(KILL_QUEST, npc), QuestRules.MSG_ACTIVE, "doppelt: lokale Prüfung")
	check(failures.has(QuestRules.MSG_ACTIVE), "Meldung beim Besitzer")
	# Abgabe beim NPC: ausstehend blockiert Abbrechen.
	quests.host_dev("fill", String(KILL_QUEST))
	quests._pending[String(KILL_QUEST)] = "eisen_schuhe"
	check_equal(quests.host_abandon(KILL_QUEST), QuestRules.MSG_BUSY, "ausstehende Abgabe blockiert Abbrechen")
	check_equal(quests.host_turn_in(KILL_QUEST, path, &"eisen_schuhe"), QuestRules.MSG_BUSY, "keine zweite Abgabe")
	quests.host_turn_in_result(KILL_QUEST, Inventory.MSG_FULL)
	check(quests.is_active(KILL_QUEST), "abgelehnte Abgabe: weiter aktiv")
	var abandoned: Array = []
	quests.quest_abandoned.connect(func(id: StringName) -> void: abandoned.append(id))
	check_equal(quests.request_abandon(KILL_QUEST), "", "abbrechen")
	check(not quests.is_active(KILL_QUEST) and not quests.is_done(KILL_QUEST), "Fortschritt verloren")
	check_equal(abandoned, [KILL_QUEST], "Abbruch gemeldet")
	check_equal(quests.host_accept(KILL_QUEST, path), "", "danach neu annehmbar")
	check_equal(QuestRules.counters(quests.get_state(), KILL_QUEST), [0], "Zähler bei 0")
	# Tote können nichts annehmen oder abgeben.
	host.get_stats().health = 0.0
	if host.is_dead():
		check_equal(quests.host_turn_in(KILL_QUEST, path, &""), AbilityError.text(AbilityError.Code.DEAD), "tot")
	quests.host_dev("reset", "")
	check_equal(quests.get_state(), QuestRules.empty_state(), "zurückgesetzt")
	world.free()
	host.free()
	mate.free()


# --- Speichern und Beitreten -----------------------------------------------------

func test_speichern_und_beitreten() -> void:
	var c := CharacterData.new()
	c.character_name = "Questtest"
	c.race_id = &"human"
	c.class_id = &"warrior"
	c.quests = {"aktiv": {"wolfsplage": [4], "gibt_es_nicht": [1]}, "abgeschlossen": ["zaehne_fuers_dorf"]}
	var data := c.to_dict()
	check_equal(data["quests"], {"aktiv": {"wolfsplage": [4], "gibt_es_nicht": [1]},
			"abgeschlossen": ["zaehne_fuers_dorf"]}, "to_dict mit Quests (einfache Typen)")
	var copy := CharacterData.from_dict(data)
	check_equal(copy.quests, c.get_quest_dict(), "from_dict übernimmt die Quests")
	check_equal(CharacterData.clean_quests({"aktiv": "x", "abgeschlossen": [1, ""]}),
			{"aktiv": {}, "abgeschlossen": ["1"]}, "clean_quests nimmt nur einfache Typen")
	var info := NetPlayerInfo.from_character(5, copy)
	check(info.to_dict().has("quests"), "Host behält die Quests")
	check(not info.to_dict(false).has("quests"), "Spielerliste an alle ohne Quests")
	check(NetPlayerInfo.from_dict(info.to_dict(false)).quests.is_empty(), "Mitspieler erfahren nichts")
	# Speichern als Resource und wieder laden.
	var path := "user://test_quests_character.tres"
	check_equal(ResourceSaver.save(c, path), OK, "gespeichert")
	var loaded := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as CharacterData
	check(loaded != null and loaded.quests == c.quests, "nach dem Laden gleich")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	# Beitreten: Der Host übernimmt den bereinigten Stand (unbekannte Quests
	# verwirft er mit Warnung, siehe test_sanitize; hier ein zu hoher Zähler).
	var player := _player("1", Vector3.ZERO, 3, {"aktiv": {"wolfsplage": [4], "spuren_im_gras": [99]},
			"abgeschlossen": ["zaehne_fuers_dorf"]})
	var state := player.get_quests().get_state()
	check_equal(QuestRules.active_ids(state), [KILL_QUEST, FAMILY_QUEST] as Array[StringName], "aktive Quests übernommen")
	check_equal(QuestRules.counters(state, KILL_QUEST), [4], "Fortschritt bleibt")
	check_equal(QuestRules.counters(state, FAMILY_QUEST), [3], "Zähler begrenzt")
	check(QuestRules.is_done(state, COLLECT_QUEST), "abgeschlossen bleibt abgeschlossen")
	player.free()


func test_meldungen() -> void:
	var lines := GameWorld.quest_reward_messages([{"id": &"brot_hart", "count": 5}, {"id": &"eisen_schuhe", "count": 1}], 150)
	check_equal(lines.size(), 3, "drei Zeilen")
	check(lines[0].begins_with("Ihr erhaltet: ") and lines[0].ends_with(" ×5"), "Gegenstand mit Anzahl")
	check(not lines[1].contains("×"), "einzelner Gegenstand ohne Anzahl")
	check_equal(lines[2], "Ihr erhaltet %s" % ItemInfo.money_text(150), "Geld")
