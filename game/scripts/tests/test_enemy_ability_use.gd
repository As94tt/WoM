extends TestSuite
## Tests für den Einsatz der Gegner-Fähigkeiten (Ticket #85), ohne Netzwerk
## (die eigene Instanz ist der Host) und ohne NavMesh. Die Zeit wird von Hand
## vorgespult (_tick: Zeit des Hosts, UnitCombat, UnitCaster und EnemyAi je
## Bild):
## - Tabelle gegner_einsatz.csv, Data.gegner_einsatzliste, Parser
## - jeder der neun Bedingungs-Typen, Datenprüfung (unbekannte Typen,
##   fehlende Radien, unbekannte Auren, fehlende Zeilen)
## - Auswahl: Priorität, Abklingzeit sperrt, Zauber werden gewählt (#86; beim
##   Zurückweichen nicht), ziel_zaubert wählt einen zaubernden Spieler
## - KI: Wolf springt an (8–20 m), höchstens eine je Takt, GCD, keine
##   Fähigkeiten bei Betäubung, in Ruhe und beim Zurücklaufen
## - Sprint +50 % Lauftempo, Verlangsamung nicht doppelt
## - Übertragung von Ai:last_use, Overlay mit Bereitschaft und Begründung

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const ENEMY_SCENE := preload("res://scenes/units/enemy.tscn")
const DT := 1.0 / 30.0
const TEST_TABLE_DIR := "user://tests/einsatz_tabellen/"

var _root: Node3D = null
var _counter := 0


func before_all() -> void:
	_root = Node3D.new()
	_root.name = "EnemyUseTest"
	tree.root.add_child(_root)


func after_all() -> void:
	if _root != null:
		_root.free()


# --- Hilfen ------------------------------------------------------------------

func _player(at: Vector3, level := 1) -> PlayerCharacter:
	_counter += 1
	var player: PlayerCharacter = PLAYER_SCENE.instantiate()
	player.name = str(1900 + _counter)
	player.display_name = "Einsatz%d" % _counter
	player.race_id = &"human"
	player.class_id = &"warrior"
	var c := CharacterData.new()
	c.character_name = player.display_name
	c.race_id = &"human"
	c.class_id = &"warrior"
	c.level = level
	player.setup_from_info(NetPlayerInfo.from_character(1900 + _counter, c))
	player.position = at
	_root.add_child(player)
	return player


## Gegner mit festen Fähigkeiten (statt gezogener).
func _enemy(id: StringName, level: int, at: Vector3, abilities: Array) -> Enemy:
	_counter += 1
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	enemy.name = "EinsatzGegner%d" % _counter
	enemy.enemy_id = id
	enemy.level = level
	enemy.position = at
	_root.add_child(enemy)
	enemy.ability_ids = PackedStringArray(abilities)
	var ai := enemy.get_ai()
	ai.set_seed(85 + _counter)
	ai.set_home(enemy.global_transform)
	return enemy


func _clear() -> void:
	for child in _root.get_children():
		child.free()


## Zeit vorspulen: GCD und Abklingzeiten der Gegner (Host-Zeit) um DT nach
## vorn schieben (wie in test_warrior), dann Bedrohung und KI je Bild.
func _tick(seconds: float) -> void:
	var elapsed := 0.0
	while elapsed < seconds - 0.0001:
		for unit in Unit.all_units(tree):
			if unit is Enemy and unit.get_caster_node() != null:
				_shift_caster(unit.get_caster_node(), DT)
		for unit in Unit.all_units(tree):
			if unit.get_combat() != null:
				unit.get_combat()._process(DT)
		for unit in Unit.all_units(tree):
			if unit is Enemy and (unit as Enemy).get_ai() != null:
				(unit as Enemy).get_ai().step(DT)
		elapsed += DT


func _shift_caster(caster: UnitCaster, dt: float) -> void:
	caster._gcd = [float(caster._gcd[0]) - dt, float(caster._gcd[1]) - dt]
	for key: String in caster._cooldowns:
		var window: Array = caster._cooldowns[key]
		caster._cooldowns[key] = [float(window[0]) - dt, float(window[1]) - dt]


## Gegner in den Kampf gegen den Spieler bringen (ohne Fähigkeiten zu nutzen).
func _engage(enemy: Enemy, player: Unit) -> void:
	enemy.get_ai().refresh_activity()
	enemy.get_combat().add_threat(player, 1.0)
	var attackers: Array[Unit] = [player]
	enemy.get_ai().join_fight(attackers)
	enemy.get_combat()._process(DT)


func _aura(id: StringName) -> AuraData:
	return GameData.get_aura(id)


# --- Daten -------------------------------------------------------------------

func test_tabelle_und_prioritaetenliste() -> void:
	var list := Data.gegner_einsatzliste()
	check(list.size() >= 19, "mindestens 19 Zeilen (%d)" % list.size())
	var last := 0
	for row in list:
		var priority := int(row.get_value("prioritaet"))
		check(priority >= last, "sortiert nach Priorität (%s)" % row.get_value("faehigkeit"))
		last = priority
	check_equal(str(list[0].get_value("faehigkeit")), "gegner_wutanfall", "Wutanfall zuerst (5, Tabellenreihenfolge)")
	check_equal(str(list[1].get_value("faehigkeit")), "gegner_rueckzug", "Rückzug danach (5)")
	var anspringen := Data.gegner_einsatz(&"gegner_anspringen")
	check(anspringen != null, "Zeile für Anspringen")
	check_equal(int(anspringen.get_value("prioritaet")), 10, "Anspringen Priorität 10")
	check_equal(EnemyAbilityUse.parse(anspringen.get_value("bedingungen")), {"ziel_abstand_min": 8.0},
			"Anspringen: ziel_abstand_min 8")
	for id: StringName in [&"gegner_verband", &"gegner_schattenblitz", &"gegner_lebensentzug"]:
		check(Data.gegner_einsatz(id) != null, "%s hat eine Zeile (#86)" % id)
	check_equal(int(Data.gegner_einsatz(&"gegner_verband").get_value("prioritaet")), 7, "Verband Priorität 7")
	check_equal(EnemyAbilityUse.parse(Data.gegner_einsatz(&"gegner_verband").get_value("bedingungen")),
			{"leben_unter": 40.0}, "Verband: leben_unter 40")
	check_equal(int(Data.gegner_einsatz(&"gegner_lebensentzug").get_value("prioritaet")), 22, "Lebensentzug Priorität 22")
	check_equal(EnemyAbilityUse.parse(Data.gegner_einsatz(&"gegner_lebensentzug").get_value("bedingungen")),
			{"leben_unter": 80.0}, "Lebensentzug: leben_unter 80")
	check_equal(int(Data.gegner_einsatz(&"gegner_schattenblitz").get_value("prioritaet")), 30, "Schattenblitz Priorität 30")
	check(Data.gegner_einsatz(&"gegner_schattenblitz").get_value("bedingungen", {}).is_empty(),
			"Schattenblitz ohne Bedingung")
	check(Data.gegner_einsatz(&"gegner_wuchtschlag").get_value("bedingungen", {}).is_empty(),
			"Wuchtschlag ohne Bedingung")


func test_parser() -> void:
	var parsed := EnemyAbilityUse.parse("leben_unter:50|spieler_min:2|spieler_radius:5,5|ziel_ohne_aura:gegner_blutung|ziel_zaubert:1")
	check_near(float(parsed["leben_unter"]), 50.0, 0.001, "leben_unter als Zahl")
	check_near(float(parsed["spieler_radius"]), 5.5, 0.001, "Komma als Dezimaltrenner")
	check_equal(parsed["ziel_ohne_aura"], &"gegner_blutung", "Aura-ID")
	check_equal(parsed["ziel_zaubert"], true, "ziel_zaubert als Schalter")
	check(EnemyAbilityUse.parse("").is_empty(), "leer = keine Bedingung")
	check(EnemyAbilityUse.parse({"ziel_abstand_max": "5"}).has("ziel_abstand_max"), "Werte-Paare aus der Tabelle")
	check(not EnemyAbilityUse.parse("unsinn:3").has("unsinn"), "unbekannte Typen fallen weg")
	check(EnemyAbilityUse.validate("leben_unter:50|ziel_abstand_min:8").is_empty(), "gültige Bedingungen")
	check(not EnemyAbilityUse.validate("unsinn:3").is_empty(), "unbekannter Typ gemeldet")
	check(not EnemyAbilityUse.validate("leben_unter:viel").is_empty(), "keine Zahl gemeldet")
	check(not EnemyAbilityUse.validate("spieler_min:2").is_empty(), "spieler_min ohne spieler_radius gemeldet")
	check(not EnemyAbilityUse.validate("verbuendete_min:1").is_empty(),
			"verbuendete_min ohne verbuendete_radius gemeldet")
	check(not EnemyAbilityUse.validate("ziel_zaubert:2").is_empty(), "ziel_zaubert nur 1")


func test_datenpruefung_meldet_fehler() -> void:
	DirAccess.make_dir_recursive_absolute(TEST_TABLE_DIR)
	for file in DirAccess.get_files_at(Data.TABLE_DIR):
		if file.ends_with(".csv"):
			var text := FileAccess.get_file_as_string(Data.TABLE_DIR.path_join(file))
			if file == "gegner_einsatz.csv":
				text = text.replace("gegner_schrei;12;spieler_min:1|spieler_radius:10;", "gegner_schrei;12;spieler_min:1;")
				text = text.replace("gegner_ducken;6;leben_unter:50;", "gegner_ducken;6;unsinn:3;")
				text = text.replace("gegner_umwerfen;22;ziel_ohne_aura:gegner_umgeworfen;",
						"gegner_umwerfen;22;ziel_ohne_aura:gibt_es_nicht;")
				text = text.replace("gegner_pranke;30;;\n", "")
				text = text.replace("gegner_schattenblitz;30;;", "#gegner_schattenblitz;30;;")
			var out := FileAccess.open(TEST_TABLE_DIR.path_join(file), FileAccess.WRITE)
			out.store_string(text)
			out.close()
	var data_set := DataSet.load_all(Data.SCHEMA_DIR, TEST_TABLE_DIR)
	var messages := PackedStringArray()
	for e in data_set.errors:
		messages.append(e.to_text())
	var all := "\n".join(messages)
	check(not data_set.is_valid(), "fehlerhafter Stand ist ungültig")
	check(all.contains("spieler_radius"), "fehlender Radius gemeldet")
	check(all.contains("unsinn"), "unbekannter Typ gemeldet")
	check(all.contains("gibt_es_nicht"), "unbekannte Aura gemeldet")
	check(all.contains("gegner_pranke"), "Pool-Fähigkeit ohne Zeile gemeldet")
	check(all.contains("gegner_schattenblitz"), "Zauber ohne Zeile sind ein Fehler (#86)")
	check(not all.contains("gegner_verband"), "Zauber mit Zeile kein Fehler")
	for file in DirAccess.get_files_at(TEST_TABLE_DIR):
		DirAccess.remove_absolute(TEST_TABLE_DIR.path_join(file))


# --- Bedingungen -------------------------------------------------------------

func test_bedingung_leben() -> void:
	var wolf := _enemy(&"wolf_jung", 2, Vector3.ZERO, [])
	var player := _player(Vector3(2, 0, 0), 2)
	var cond := EnemyAbilityUse.parse("leben_unter:50")
	check(not EnemyAbilityUse.check_conditions(wolf, player, cond)[0], "volles Leben: nicht unter 50 %")
	wolf.get_stats().health = wolf.get_stats().max_health * 0.4
	var result := EnemyAbilityUse.check_conditions(wolf, player, cond)
	check(result[0], "40 %: unter 50 %")
	check(str(result[1]).begins_with("leben_unter 50"), "Begründung: %s" % result[1])
	cond = EnemyAbilityUse.parse("ziel_leben_unter:30")
	check(not EnemyAbilityUse.check_conditions(wolf, player, cond)[0], "Ziel voll: nicht unter 30 %")
	player.get_stats().health = player.get_stats().max_health * 0.2
	check(EnemyAbilityUse.check_conditions(wolf, player, cond)[0], "Ziel 20 %: unter 30 %")
	check(not EnemyAbilityUse.check_conditions(wolf, null, cond)[0], "ohne Ziel nicht erfüllt")
	_clear()


func test_bedingung_abstand() -> void:
	var wolf := _enemy(&"wolf_jung", 2, Vector3.ZERO, [])
	var player := _player(Vector3(12, 0, 0), 2)
	var distance := wolf.distance_to_unit(player)
	var min_cond := EnemyAbilityUse.parse("ziel_abstand_min:8")
	var result := EnemyAbilityUse.check_conditions(wolf, player, min_cond)
	check(result[0], "%.1f m ≥ 8" % distance)
	check(str(result[1]).begins_with("ziel_abstand_min 8 ≤ "), "Begründung mit Messwert: %s" % result[1])
	check(not EnemyAbilityUse.check_conditions(wolf, player, EnemyAbilityUse.parse("ziel_abstand_max:5"))[0],
			"zu weit für ziel_abstand_max 5")
	player.global_position = Vector3(3, 0, 0)
	check(not EnemyAbilityUse.check_conditions(wolf, player, min_cond)[0], "zu nah für ziel_abstand_min 8")
	check(EnemyAbilityUse.check_conditions(wolf, player, EnemyAbilityUse.parse("ziel_abstand_max:5"))[0],
			"nah genug für ziel_abstand_max 5")
	_clear()


func test_bedingung_spieler_und_verbuendete() -> void:
	var bandit := _enemy(&"bandit", 2, Vector3.ZERO, [])
	var a := _player(Vector3(2, 0, 0), 2)
	var b := _player(Vector3(9, 0, 0), 2)
	var cond := EnemyAbilityUse.parse("spieler_min:2|spieler_radius:5")
	check(not EnemyAbilityUse.check_conditions(bandit, a, cond)[0], "nur einer innerhalb 5 m")
	b.global_position = Vector3(-2, 0, 0)
	var result := EnemyAbilityUse.check_conditions(bandit, a, cond)
	check(result[0], "beide innerhalb 5 m")
	check(str(result[1]).contains("(5 m)"), "Begründung nennt den Radius: %s" % result[1])
	Combat.deal_damage(bandit, b, b.get_stats().health + 10.0, &"physisch")
	check(not EnemyAbilityUse.check_conditions(bandit, a, cond)[0], "tote Spieler zählen nicht")
	var allies := EnemyAbilityUse.parse("verbuendete_min:1|verbuendete_radius:15")
	check(not EnemyAbilityUse.check_conditions(bandit, a, allies)[0], "allein: keine Verbündeten (ohne sich selbst)")
	var friend := _enemy(&"bandit", 2, Vector3(10, 0, 0), [])
	check(EnemyAbilityUse.check_conditions(bandit, a, allies)[0], "Verbündeter in 15 m")
	friend.global_position = Vector3(30, 0, 0)
	check(not EnemyAbilityUse.check_conditions(bandit, a, allies)[0], "Verbündeter zu weit weg")
	_clear()


func test_bedingung_auren() -> void:
	var wolf := _enemy(&"wolf_jung", 2, Vector3.ZERO, [])
	var player := _player(Vector3(2, 0, 0), 2)
	var self_cond := EnemyAbilityUse.parse("selbst_ohne_aura:gegner_wutanfall")
	check(EnemyAbilityUse.check_conditions(wolf, player, self_cond)[0], "ohne Wutanfall")
	wolf.get_combat().apply_aura(_aura(&"gegner_wutanfall"), wolf)
	check(not EnemyAbilityUse.check_conditions(wolf, player, self_cond)[0], "mit Wutanfall gesperrt")
	var target_cond := EnemyAbilityUse.parse("ziel_ohne_aura:gegner_blutung")
	check(EnemyAbilityUse.check_conditions(wolf, player, target_cond)[0], "Ziel ohne Blutung")
	player.get_combat().apply_aura(_aura(&"gegner_blutung"), wolf)
	check(not EnemyAbilityUse.check_conditions(wolf, player, target_cond)[0], "Ziel blutet: gesperrt")
	_clear()


func test_bedingung_ziel_zaubert() -> void:
	var bandit := _enemy(&"bandit", 2, Vector3.ZERO, [])
	var tank := _player(Vector3(2, 0, 0), 2)
	var mage := _player(Vector3(-2, 0, 0), 2)
	var cond := EnemyAbilityUse.parse("ziel_zaubert:1")
	check(not EnemyAbilityUse.check_conditions(bandit, mage, cond)[0], "zaubert nicht")
	bandit.get_combat().add_threat(tank, 100.0)
	bandit.get_combat().add_threat(mage, 10.0)
	check(EnemyAbilityUse.casting_targets(bandit).is_empty(), "niemand zaubert")
	mage.get_caster_node()._cast = {"ability": GameData.get_ability(&"gegner_verband"), "end": 99999.0}
	check(EnemyAbilityUse.check_conditions(bandit, mage, cond)[0], "Magier zaubert")
	var targets := EnemyAbilityUse.casting_targets(bandit)
	check(targets.size() == 1 and targets[0] == mage, "zaubernder Spieler aus der Bedrohungsliste")
	# Auswahl: Betäubender Hieb trifft den Zaubernden, nicht das Bedrohungsziel.
	bandit.ability_ids = PackedStringArray(["gegner_betaeubender_hieb"])
	bandit.look_at(mage.global_position, Vector3.UP)
	var choice := EnemyAbilityUse.choose(bandit, tank)
	check(not choice.is_empty() and choice["target"] == mage, "Betäubender Hieb auf den Zaubernden")
	mage.get_caster_node()._cast = {}
	check(EnemyAbilityUse.choose(bandit, tank).is_empty(), "ohne Zaubernden kein Hieb")
	_clear()


# --- Auswahl -----------------------------------------------------------------

func test_prioritaet_und_abklingzeit() -> void:
	# Wolf mit Anspringen (10) und Sprint (8): Sprint zuerst, dann Anspringen.
	var wolf := _enemy(&"wolf_jung", 2, Vector3.ZERO, ["gegner_anspringen", "gegner_sprint"])
	var player := _player(Vector3(0, 0, -14), 2)
	_engage(wolf, player)
	var choice := EnemyAbilityUse.choose(wolf, player)
	check(not choice.is_empty() and (choice["ability"] as AbilityData).id == &"gegner_sprint",
			"Sprint (Priorität 8) vor Anspringen (10)")
	check(str(choice.get("reason", "")).begins_with("Sprint: ziel_abstand_min 10"), "Begründung: %s" % choice.get("reason"))
	var caster := wolf.get_caster_node()
	caster.host_use(choice["ability"], player)
	caster._gcd = [0.0, 0.0]
	choice = EnemyAbilityUse.choose(wolf, player)
	check(not choice.is_empty() and (choice["ability"] as AbilityData).id == &"gegner_anspringen",
			"Abklingzeit sperrt Sprint, dann Anspringen")
	_clear()


func test_zauber_werden_gewaehlt() -> void:
	var bandit := _enemy(&"bandit", 2, Vector3.ZERO, ["gegner_verband", "gegner_wuchtschlag"])
	var player := _player(Vector3(0, 0, -1.5), 2)
	bandit.get_stats().health = bandit.get_stats().max_health * 0.3
	_engage(bandit, player)
	check(bandit.get_caster_node().get_cast_type(GameData.get_ability(&"gegner_verband")) != AbilityData.CastType.INSTANT,
			"Verband ist ein Zauber")
	var choice := EnemyAbilityUse.choose(bandit, player)
	check(not choice.is_empty() and (choice["ability"] as AbilityData).id == &"gegner_verband",
			"Verband (Zauber, 7) vor Wuchtschlag (30) gewählt (#86)")
	choice = EnemyAbilityUse.choose(bandit, player, [], false)
	check(not choice.is_empty() and (choice["ability"] as AbilityData).id == &"gegner_wuchtschlag",
			"beim Zurückweichen (allow_casts aus) Verband übersprungen, Wuchtschlag")
	bandit.get_stats().health = bandit.get_stats().max_health * 0.6
	choice = EnemyAbilityUse.choose(bandit, player)
	check(not choice.is_empty() and (choice["ability"] as AbilityData).id == &"gegner_wuchtschlag",
			"über 40 % Leben kein Verband")
	_clear()


func _row(ability: String, priority: int, conditions: String) -> TableRow:
	var row := TableRow.new()
	row.table = "gegner_einsatz"
	row.values = {"faehigkeit": ability, "prioritaet": priority, "bedingungen": EnemyAbilityUse._pairs(conditions)}
	return row


# --- KI ----------------------------------------------------------------------

func test_wolf_springt_an_nur_8_bis_20_m() -> void:
	for case: Array in [[5.0, false], [14.0, true], [26.0, false]]:
		var wolf := _enemy(&"wolf_jung", 2, Vector3.ZERO, ["gegner_anspringen"])
		var player := _player(Vector3(0, 0, -float(case[0])), 2)
		_engage(wolf, player)
		wolf.get_ai().step(DT)
		var used := wolf.get_ai().last_use.begins_with("Anspringen")
		check_equal(used, case[1], "Abstand %.0f m: Anspringen %s (%s)" % [case[0], "ja" if case[1] else "nein",
				wolf.get_ai().last_use])
		if case[1]:
			check(wolf.distance_to_unit(player) < 2.0, "Wolf steht nach dem Sprung am Ziel")
			check(wolf.get_ai().last_use.contains("ziel_abstand_min 8 ≤"), "Begründung: %s" % wolf.get_ai().last_use)
			check(wolf.get_caster_node().get_cooldown(GameData.get_ability(&"gegner_anspringen")).x > 0.0,
					"Abklingzeit läuft")
		_clear()


func test_schuetze_rueckzug_springt_zurueck() -> void:
	var archer := _enemy(&"banditenschuetze", 2, Vector3.ZERO, ["gegner_rueckzug"])
	var player := _player(Vector3(0, 0, -2), 2)
	_engage(archer, player)
	var before := archer.global_position
	archer.get_ai().step(DT)
	check(archer.get_ai().last_use.begins_with("Rückzug: ziel_abstand_max 5"), "Rückzug bei Nähe: %s" % archer.get_ai().last_use)
	var moved := archer.global_position - before
	check_near(Vector2(moved.x, moved.z).length(), 8.0, 0.6, "etwa 8 m zurück")
	check(moved.z > 0.0, "vom Ziel weg")
	check(archer.is_in_front(player), "blickt weiter zum Ziel")
	_clear()


func test_eine_je_takt_und_gcd() -> void:
	var bandit := _enemy(&"bandit", 2, Vector3.ZERO, ["gegner_wuchtschlag", "gegner_kampfruf"])
	var friend := _enemy(&"bandit", 2, Vector3(5, 0, 0), [])
	var player := _player(Vector3(0, 0, -1.5), 2)
	_engage(bandit, player)
	bandit.get_ai().step(DT)
	var caster := bandit.get_caster_node()
	check(bandit.get_ai().last_use.begins_with("Kampfruf"), "Kampfruf (12) zuerst: %s" % bandit.get_ai().last_use)
	check(caster.get_gcd().x > 0.0, "globaler Cooldown läuft")
	check_equal(caster.get_cooldown(GameData.get_ability(&"gegner_wuchtschlag")).x, 0.0,
			"Wuchtschlag im selben Takt nicht eingesetzt")
	_tick(1.0)
	check(bandit.get_ai().last_use.begins_with("Kampfruf"), "während des GCD nichts Neues")
	check(bandit.auto_attacking, "automatischer Angriff läuft weiter")
	_tick(0.8)
	check(bandit.get_ai().last_use.begins_with("Wuchtschlag"), "nach dem GCD Wuchtschlag: %s" % bandit.get_ai().last_use)
	_clear()


func test_keine_faehigkeiten_bei_betaeubung_ruhe_und_zuruecklaufen() -> void:
	var wolf := _enemy(&"wolf_jung", 2, Vector3.ZERO, ["gegner_anspringen"])
	var player := _player(Vector3(0, 0, -14), 2)
	# Ruhe: Ziel in Reichweite, aber die KI ist noch nicht im Kampf.
	wolf.get_ai().refresh_activity()
	wolf.get_ai()._use_abilities(player)
	check_equal(wolf.get_ai().last_use, "", "in Ruhe nichts")
	_engage(wolf, player)
	wolf.get_combat().apply_aura(_aura(&"gegner_betaeubt"), player)
	wolf.get_combat()._process(DT)
	wolf.get_ai().step(DT)
	check_equal(wolf.get_ai().last_use, "", "betäubt nichts")
	wolf.get_combat().remove_aura(&"gegner_betaeubt")
	wolf.get_combat()._process(DT)
	wolf.get_ai().start_return()
	wolf.get_ai()._use_abilities(player)
	check_equal(wolf.get_ai().last_use, "", "beim Zurücklaufen nichts")
	_clear()


func test_sprint_erhoeht_lauftempo() -> void:
	var wolf := _enemy(&"wolf_jung", 2, Vector3.ZERO, [])
	check_near(EnemyAi.speed_factor(wolf), 1.0, 0.001, "ohne Aura Faktor 1")
	wolf.get_combat().apply_aura(_aura(&"gegner_sprint"), wolf)
	wolf.get_combat()._process(DT)
	check_near(EnemyAi.speed_factor(wolf), 1.5, 0.001, "Sprint: +50 %")
	var slow := AuraData.new()
	slow.id = &"test_bremse"
	slow.display_name = "Bremse"
	slow.is_debuff = true
	slow.states = Combat.STATE_SLOWED
	slow.slow_percent = 50.0
	wolf.get_combat().remove_aura(&"gegner_sprint")
	wolf.get_combat().apply_aura(slow, wolf)
	wolf.get_combat()._process(DT)
	check_near(EnemyAi.speed_factor(wolf), 0.5, 0.001, "Verlangsamung 50 % einmal gezählt")
	wolf.get_combat().remove_aura(&"test_bremse")
	wolf.get_combat()._process(DT)
	# Gelaufene Strecke mit Sprint.
	var player := _player(Vector3(40, 0, 0), 2)
	_engage(wolf, player)
	wolf.get_combat().apply_aura(_aura(&"gegner_sprint"), wolf)
	wolf.get_combat()._process(DT)
	var start := wolf.global_position.x
	_tick(1.0)
	var speed := wolf.get_ai_profile().lauftempo_kampf
	check_near(wolf.global_position.x - start, speed * 1.5, 0.5, "läuft mit Sprint etwa %.1f m/s" % (speed * 1.5))
	_clear()


# --- Netzwerk und Overlay ----------------------------------------------------

func test_uebertragung_und_overlay() -> void:
	var wolf := _enemy(&"wolf_jung", 2, Vector3.ZERO, ["gegner_anspringen", "gegner_verband"])
	var config := (wolf.get_node(^"ServerSync") as MultiplayerSynchronizer).replication_config
	check(config.has_property(^"Ai:last_use"), "ServerSync überträgt Ai:last_use")
	check_equal(config.property_get_replication_mode(^"Ai:last_use"), SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE,
			"bei Änderung")
	check(config.property_get_spawn(^"Ai:last_use"), "beim Beitreten")
	var cast_config := (wolf.get_node(^"CastSync") as MultiplayerSynchronizer).replication_config
	check(cast_config.has_property(^"Caster:instant_cast"), "CastSync überträgt Sofort-Fähigkeiten (Effekte auf Clients)")
	check(cast_config.has_property(^"Caster:cooldown_state"), "CastSync überträgt Abklingzeiten")
	var lines := EnemyAiOverlay.describe_abilities(wolf)
	check(lines[1].contains("Anspringen (bereit)"), "Overlay: bereit (%s)" % lines[1])
	check(lines[1].contains("Verband (bereit)"), "Overlay: Zauber wie Sofort-Fähigkeiten (%s)" % lines[1])
	check(lines[lines.size() - 1] == "Zuletzt: –", "Overlay: noch nichts eingesetzt")
	var player := _player(Vector3(0, 0, -14), 2)
	_engage(wolf, player)
	wolf.get_ai().step(DT)
	lines = EnemyAiOverlay.describe_abilities(wolf)
	check(lines[lines.size() - 1].begins_with("Zuletzt: Anspringen: ziel_abstand_min 8 ≤ "),
			"Overlay: Zuletzt mit Begründung (%s)" % lines[lines.size() - 1])
	check(lines[1].contains("Anspringen (1"), "Overlay: Rest-Abklingzeit (%s)" % lines[1])
	_clear()
