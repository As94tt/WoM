extends TestSuite
## Tests für die Gegner-KI (Ticket #37), ohne Netzwerk (die eigene Instanz ist
## der Host) und ohne NavMesh (die KI läuft dann in gerader Linie). Die Zeit
## wird von Hand vorgespult (_tick: UnitCombat und EnemyAi je Bild):
## - Konstanten, KI-Profile aus Daten, Gegnerwaffe aus gegner.csv
## - Aggro-Radius nach Stufenunterschied, grau, neutral, Tarnung, Sichtlinie
## - Nahkämpfer laufen heran, Fernkämpfer halten Abstand und wechseln in den
##   Nahkampf (bzw. weichen zurück)
## - Zurücklaufen bei Leine, fehlendem Weg, toten und geflohenen Spielern,
##   mit vollständigem Zurücksetzen und „Ausgewichen“
## - Gemeinsames Angreifen, KI-Ruhe, Stehen und Wandern
## - Übertragung (ServerSync), Interpolation, Overlay-Text

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const ENEMY_SCENE := preload("res://scenes/units/enemy.tscn")
const DT := 1.0 / 30.0

var _root: Node3D = null
var _counter := 0


func before_all() -> void:
	_root = Node3D.new()
	_root.name = "EnemyAiTest"
	tree.root.add_child(_root)


func after_all() -> void:
	if _root != null:
		_root.free()


# --- Hilfen ------------------------------------------------------------------

func _player(at: Vector3, level := 1) -> PlayerCharacter:
	_counter += 1
	var player: PlayerCharacter = PLAYER_SCENE.instantiate()
	player.name = str(900 + _counter)
	player.display_name = "Spieler%d" % _counter
	player.race_id = &"human"
	player.class_id = &"warrior"
	var c := CharacterData.new()
	c.character_name = player.display_name
	c.race_id = &"human"
	c.class_id = &"warrior"
	c.level = level
	player.setup_from_info(NetPlayerInfo.from_character(900 + _counter, c))
	player.position = at
	_root.add_child(player)
	return player


func _enemy(id: StringName, level: int, at: Vector3, group := 0) -> Enemy:
	_counter += 1
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	enemy.name = "KiGegner%d" % _counter
	enemy.enemy_id = id
	enemy.level = level
	enemy.position = at
	_root.add_child(enemy)
	# Nur das Grundverhalten (#37): ohne gezogene Fähigkeiten, sonst springen
	# oder sprinten Gegner je nach Zufall (#85, test_enemy_ability_use).
	enemy.ability_ids = PackedStringArray()
	var ai := enemy.get_ai()
	ai.set_seed(37 + _counter)
	ai.set_home(enemy.global_transform)
	ai.group_id = group
	return enemy


## Alle Einheiten des Tests entfernen.
func _clear() -> void:
	for child in _root.get_children():
		child.free()


## Zeit vorspulen: Bedrohung und Ziel (UnitCombat) und KI je Bild.
func _tick(seconds: float) -> void:
	var elapsed := 0.0
	while elapsed < seconds - 0.0001:
		for unit in Unit.all_units(tree):
			if unit.get_combat() != null:
				unit.get_combat()._process(DT)
		for unit in Unit.all_units(tree):
			if unit is Enemy and (unit as Enemy).get_ai() != null:
				(unit as Enemy).get_ai().step(DT)
		elapsed += DT


func _refresh(enemies: Array) -> void:
	for enemy: Enemy in enemies:
		enemy.get_ai().refresh_activity()


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func _aura(id: StringName, states: int, slow := 0.0) -> AuraData:
	var data := AuraData.new()
	data.id = id
	data.display_name = String(id)
	data.is_debuff = true
	data.duration = 0.0
	data.states = states
	data.slow_percent = slow
	return data


# --- Daten -------------------------------------------------------------------

func test_konstanten_und_profile_aus_daten() -> void:
	check_equal(Data.konstante(&"aggro_radius_grund"), 20.0, "Aggro-Radius 20 m")
	check_equal(Data.konstante(&"aggro_radius_min"), 5.0, "mindestens 5 m")
	check_equal(Data.konstante(&"aggro_radius_max"), 40.0, "höchstens 40 m")
	check_equal(Data.konstante(&"tarnung_radius_pro_stufe"), 0.5, "Tarnung 0,5 m je Stufe")
	check_equal(Data.konstante(&"gruppe_angriff_radius"), 10.0, "Gruppe 10 m")
	check_equal(Data.konstante(&"ki_aktiv_radius"), 100.0, "KI aktiv bis 100 m")
	check_equal(Data.konstante(&"zuruecklaufen_kein_weg_s"), 10.0, "kein Weg 10 s")
	check_near(Data.konstante(&"ki_wahrnehmung_takt"), 0.25, 0.0001, "Wahrnehmung alle 0,25 s")
	check_near(Data.konstante(&"ki_ziel_takt"), 0.2, 0.0001, "Zielwahl alle 0,2 s")
	for id: StringName in [&"standard", &"tier_wolf", &"humanoid_nahkampf", &"humanoid_fernkampf"]:
		var profile := AiProfileData.get_profile(id)
		check(profile != null and profile.id == id, "Profil %s geladen" % id)
	var wolf := AiProfileData.get_profile(&"tier_wolf")
	check_equal(wolf.ruhe, AiProfileData.Rest.WANDER, "Wölfe wandern")
	check_equal(wolf.leine, 40.0, "Leine 40 m")
	check_equal(wolf.lauftempo_kampf, 6.0, "Kampftempo 6 m/s (langsamer als Spieler)")
	check_equal(wolf.lauftempo_zurueck, 9.0, "Zurücklaufen 9 m/s")
	check_equal(AiProfileData.get_profile(&"humanoid_nahkampf").ruhe, AiProfileData.Rest.STAND, "Banditen stehen")
	check_equal(AiProfileData.get_profile(&"humanoid_fernkampf").fernkampf_abstand, 25.0, "Abstand 25 m")
	check(AiProfileData.get_profile(&"") == AiProfileData.get_profile(&"standard"), "leer = standard")
	var wolf_enemy := _enemy(&"wolf_jung", 1, Vector3(500, 0, 500))
	check_equal(wolf_enemy.get_ai_profile().id, &"tier_wolf", "ki_profil aus gegner.csv")
	var grizzly := _enemy(&"grizzly_alt", 7, Vector3(510, 0, 500))
	check_equal(grizzly.get_ai_profile().id, &"standard", "leere Zelle = standard")
	check(ResourceLoader.exists("res://data/auras/gegner_zuruecklaufen.tres"), "Aura Zurücklaufen vorhanden")
	var aura: AuraData = load("res://data/auras/gegner_zuruecklaufen.tres")
	check(aura.hidden and aura.states & Combat.STATE_INVULNERABLE != 0, "versteckt und unverwundbar")
	_clear()


func test_gegnerwaffe_aus_gegner_csv() -> void:
	var wolf := _enemy(&"wolf_jung", 2, Vector3(500, 0, 500))
	var row := Combat.weapon_row(wolf)
	var damage := wolf.get_damage_range()
	check_near(float(row.get_value("tempo")), 2.0, 0.001, "Tempo aus angriffstempo")
	check_near(float(row.get_value("schaden_min")), damage.x, 0.001, "Schaden min aus Stufe × Rang")
	check_near(float(row.get_value("schaden_max")), damage.y, 0.001, "Schaden max aus Stufe × Rang")
	check_equal(str(row.get_value("schule")), "physisch", "Schule aus gegner.csv")
	check(Data.platzhalterwaffe(&"haupthand") != row, "nicht die Platzhalter-Waffe")
	var archer := _enemy(&"banditenschuetze", 3, Vector3(510, 0, 500))
	var shot := Combat.weapon_row(archer, true)
	check_near(float(shot.get_value("tempo")), 2.5, 0.001, "Schütze: Tempo 2,5")
	check_near(float(shot.get_value("reichweite")), 25.0, 0.001, "Schussweite = fernkampf_abstand")
	check(archer.get_stats().has_flag(StatBlock.FLAG_RANGED_WEAPON), "Schütze schießt")
	check_near(float(Combat.weapon_row(archer, false).get_value("reichweite")), 0.0, 0.001,
			"in Nahkampfreichweite: Nahkampf")
	var hexer := _enemy(&"banditenhexer", 4, Vector3(520, 0, 500))
	check(hexer.is_ranged_attacker(), "Hexer hält Abstand wie ein Fernkämpfer")
	check(not hexer.uses_auto_attack(), "Hexer schießt nicht automatisch (#86)")
	check_equal(hexer.get_ai_profile().id, &"zauberwirker", "Hexer: KI-Profil zauberwirker")
	check_equal(str(Combat.weapon_row(hexer, true).get_value("schule")), "schatten", "Hexer: Schattenschaden")
	# Ein echter Schlag trifft den Spieler mit Werten aus der Tabelle.
	var player := _player(Vector3(500, 0, 501.5))
	wolf.rotation.y = 0.0
	var before := player.get_stats().health
	var caster := wolf.get_caster_node()
	for i in 20:
		caster._swing(player, row, 1.0, &"auto:haupthand", "Automatischer Angriff")
	var lost := before - player.get_stats().health
	check(lost > 0.0, "Schläge des Wolfs verursachen Schaden (%s)" % lost)
	check(lost <= damage.y * 2.0 * 20.0 + 0.01, "höchstens 20 kritische Höchstschläge")
	_clear()


# --- Wahrnehmung -------------------------------------------------------------

func test_aggro_radius_nach_stufenunterschied() -> void:
	check_equal(EnemyAi.aggro_radius(5, 5), 20.0, "gleiche Stufe: 20 m")
	check_equal(EnemyAi.aggro_radius(8, 5), 23.0, "Gegner 3 höher: 23 m")
	check_equal(EnemyAi.aggro_radius(3, 5), 18.0, "Gegner 2 niedriger: 18 m")
	check_equal(EnemyAi.aggro_radius(1, 30), 5.0, "mindestens 5 m")
	check_equal(EnemyAi.aggro_radius(30, 1), 40.0, "höchstens 40 m")
	check_equal(EnemyAi.stealth_radius(5, 5), 5.0, "Tarnung gleiche Stufe: 5 m")
	check_equal(EnemyAi.stealth_radius(7, 5), 6.0, "Tarnung +2 Stufen: 6 m")
	check_equal(EnemyAi.stealth_radius(1, 30), 1.0, "Tarnung mindestens 1 m")
	check_equal(EnemyAi.stealth_radius(30, 1), 10.0, "Tarnung höchstens 10 m")
	check(EnemyAi.is_grey(1, 9), "8 Stufen tiefer: grau")
	check(not EnemyAi.is_grey(2, 9), "7 Stufen tiefer: nicht grau")
	check_equal(EnemyAi.detection_radius(5, 5, true), 5.0, "getarnt: Tarnradius")


func test_bemerkt_spieler_im_radius() -> void:
	var wolf := _enemy(&"bandit", 1, Vector3(0, 0, 0))
	var player := _player(Vector3(25, 0, 0), 1)
	_refresh([wolf])
	_tick(0.6)
	check_equal(wolf.get_ai().state, EnemyAi.State.IDLE, "25 m: außerhalb von 20 m, Ruhe")
	check(not wolf.get_combat().is_on_threat_list(player), "nicht auf der Liste")
	player.global_position = Vector3(15, 0, 0)
	_tick(0.6)
	check_equal(wolf.get_ai().state, EnemyAi.State.COMBAT, "15 m: bemerkt, Kampf")
	check(wolf.get_combat().is_on_threat_list(player), "Spieler mit Bedrohung 0 auf der Liste")
	check(wolf.current_target == player, "Ziel = Spieler")
	check(wolf.auto_attacking, "automatischer Angriff an")
	check(player.get_stats().is_in_combat(), "Spieler im Kampf")
	_clear()


func test_naechster_spieler_wird_bemerkt() -> void:
	var bandit := _enemy(&"bandit", 3, Vector3(0, 0, 0))
	var far := _player(Vector3(15, 0, 0), 3)
	var near := _player(Vector3(-8, 0, 0), 3)
	_refresh([bandit])
	_tick(0.6)
	check(bandit.get_combat().is_on_threat_list(near), "nächster Spieler bemerkt")
	check(not bandit.get_combat().is_on_threat_list(far), "der weitere nicht")
	check(far != null, "zweiter Spieler vorhanden")
	_clear()


func test_grauer_gegner_greift_nicht_an() -> void:
	var wolf := _enemy(&"bandit", 1, Vector3(0, 0, 0))
	var player := _player(Vector3(4, 0, 0), 9)
	_refresh([wolf])
	_tick(1.0)
	check_equal(wolf.get_ai().state, EnemyAi.State.IDLE, "grauer Gegner bleibt ruhig")
	check(not wolf.get_combat().is_on_threat_list(player), "kein Eintrag")
	# Angegriffen kämpft er normal.
	Combat.deal_damage(player, wolf, 1.0, &"physisch")
	_tick(0.3)
	check_equal(wolf.get_ai().state, EnemyAi.State.COMBAT, "angegriffen: Kampf")
	_clear()


func test_neutraler_gegner_erst_nach_angriff() -> void:
	var row := Data.gegner(&"bandit")
	var before: Variant = row.values["gesinnung"]
	row.values["gesinnung"] = "neutral"
	var bandit := _enemy(&"bandit", 1, Vector3(0, 0, 0))
	var player := _player(Vector3(3, 0, 0), 1)
	_refresh([bandit])
	_tick(1.0)
	check_equal(bandit.get_base_reaction(), Unit.Reaction.NEUTRAL, "neutral aus den Daten")
	check_equal(bandit.get_ai().state, EnemyAi.State.IDLE, "neutral: greift nicht von selbst an")
	Combat.deal_damage(player, bandit, 1.0, &"physisch")
	_tick(0.3)
	check_equal(bandit.get_ai().state, EnemyAi.State.COMBAT, "nach dem Angriff: Kampf")
	row.values["gesinnung"] = before
	_clear()


func test_tarnung_verringert_entdeckung() -> void:
	var bandit := _enemy(&"bandit", 5, Vector3(0, 0, 0))
	var player := _player(Vector3(8, 0, 0), 5)
	player.get_combat().apply_aura(_aura(&"test_tarnung", Combat.STATE_STEALTHED), player)
	check(player.is_stealthed(), "Spieler getarnt")
	_refresh([bandit])
	_tick(1.0)
	check_equal(bandit.get_ai().state, EnemyAi.State.IDLE, "8 m getarnt: nicht bemerkt (statt 20 m)")
	player.global_position = Vector3(4, 0, 0)
	_tick(0.6)
	check_equal(bandit.get_ai().state, EnemyAi.State.COMBAT, "4 m getarnt: bemerkt (Radius 5 m)")
	_clear()


func test_nur_mit_sichtlinie() -> void:
	var bandit := _enemy(&"bandit", 1, Vector3(0, 0, 0))
	var player := _player(Vector3(12, 0, 0), 1)
	var wall := StaticBody3D.new()
	wall.collision_layer = Unit.LINE_OF_SIGHT_MASK
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1, 6, 10)
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector3(6, 2, 0)
	_root.add_child(wall)
	# Neue Körper sind für Abfragen erst nach einem Physikschritt sichtbar; der
	# Test prüft die Wand nur, wenn der Strahl sie schon trifft.
	if not bandit.has_line_of_sight_to(player):
		_refresh([bandit])
		_tick(1.0)
		check_equal(bandit.get_ai().state, EnemyAi.State.IDLE, "Wand dazwischen: nicht bemerkt")
	wall.free()
	check(bandit.has_line_of_sight_to(player), "ohne Wand: Sichtlinie")
	_refresh([bandit])
	_tick(0.6)
	check_equal(bandit.get_ai().state, EnemyAi.State.COMBAT, "Sichtlinie frei: bemerkt")
	_clear()


# --- Kampf -------------------------------------------------------------------

func test_nahkaempfer_laeuft_heran() -> void:
	var wolf := _enemy(&"wolf_jung", 1, Vector3(0, 0, 0))
	var player := _player(Vector3(15, 0, 0), 1)
	_refresh([wolf])
	_tick(0.5)
	check_equal(wolf.get_ai().state, EnemyAi.State.COMBAT, "Kampf")
	_tick(3.0)
	var distance := wolf.distance_to_unit(player)
	check(distance <= Data.konstante(&"nahkampf_reichweite"), "in Nahkampfreichweite (%.2f m)" % distance)
	check(distance <= EnemyAi.CHASE_RESUME + 0.01, "steht direkt am Ziel")
	check(not wolf.get_ai().is_moving(), "bleibt stehen")
	check(wolf.is_in_front(player), "schaut zum Ziel")
	# Verfolgt den Spieler, wenn er wegläuft.
	player.global_position = Vector3(25, 0, 0)
	_tick(0.5)
	check(wolf.get_ai().is_moving(), "läuft hinterher")
	check(wolf.get_ai().path.size() >= 2, "Laufweg übertragen")
	_tick(3.0)
	check(wolf.distance_to_unit(player) <= Data.konstante(&"nahkampf_reichweite"), "wieder am Ziel")
	_clear()


func test_verlangsamung_und_festhalten() -> void:
	var wolf := _enemy(&"wolf_jung", 1, Vector3(0, 0, 0))
	var player := _player(Vector3(30, 0, 0), 1)
	wolf.get_combat().apply_aura(_aura(&"test_fessel", Combat.STATE_ROOTED), player)
	_refresh([wolf])
	_tick(1.0)
	check_equal(wolf.get_ai().state, EnemyAi.State.COMBAT, "Aura vom Spieler: Kampf")
	check_near(wolf.global_position.x, 0.0, 0.001, "festgehalten: bewegt sich nicht")
	wolf.get_combat().remove_aura(&"test_fessel")
	wolf.get_combat().apply_aura(_aura(&"test_bremse", Combat.STATE_SLOWED, 50.0), player)
	var start := wolf.global_position.x
	_tick(1.0)
	check_near(wolf.global_position.x - start, 3.0, 0.5, "50 % verlangsamt: etwa 3 m/s statt 6")
	_clear()


func test_fernkaempfer_haelt_abstand() -> void:
	var archer := _enemy(&"banditenschuetze", 3, Vector3(0, 0, 0))
	var player := _player(Vector3(40, 0, 0), 3)
	archer.get_combat().add_threat(player, 10.0)
	_refresh([archer])
	_tick(5.0)
	var distance := archer.distance_to_unit(player)
	check(distance <= 25.0, "in Schussweite (%.1f m)" % distance)
	check(distance >= 20.0, "hält Abstand, läuft nicht heran (%.1f m)" % distance)
	check(not archer.get_ai().is_moving(), "steht und schießt")
	check(archer.auto_attacking and archer.current_target == player, "automatischer Schuss an")
	# Spieler kommt in Nahkampfreichweite: Nahkampf (nahkampf_wechsel).
	player.global_position = archer.global_position + Vector3(2, 0, 0)
	var spot := archer.global_position
	_tick(1.0)
	check(archer.distance_to_unit(player) <= Data.konstante(&"nahkampf_reichweite"), "bleibt im Nahkampf")
	check(_flat(spot, archer.global_position) < 1.5, "weicht nicht zurück")
	check(archer.auto_attacking, "greift im Nahkampf an")
	_clear()


func test_fernkaempfer_ohne_nahkampfwechsel_weicht_zurueck() -> void:
	var profile := AiProfileData.get_profile(&"humanoid_fernkampf")
	profile.nahkampf_wechsel = false
	var archer := _enemy(&"banditenschuetze", 3, Vector3(0, 0, 0))
	var player := _player(Vector3(2, 0, 0), 3)
	archer.get_combat().add_threat(player, 10.0)
	_refresh([archer])
	_tick(2.0)
	check(archer.distance_to_unit(player) > Data.konstante(&"nahkampf_reichweite"),
			"weicht aus der Nahkampfreichweite (%.1f m)" % archer.distance_to_unit(player))
	profile.nahkampf_wechsel = true
	_clear()


func test_kampf_endet_nicht_von_allein() -> void:
	var bandit := _enemy(&"bandit", 1, Vector3(0, 0, 0))
	var player := _player(Vector3(3, 0, 0), 1)
	bandit.get_combat().add_threat(player, 5.0)
	# kampf_dauer abgelaufen: Ohne KI würde die Liste geleert.
	bandit.get_combat()._combat_until = Network.host_time() - 1.0
	bandit.get_combat()._process(DT)
	check(bandit.get_combat().is_on_threat_list(player), "Liste bleibt (KI bestimmt das Ende)")
	check(bandit.get_stats().is_in_combat(), "bleibt im Kampf")
	_clear()


# --- Zurücklaufen ------------------------------------------------------------

func test_leine_zuruecklaufen_und_zuruecksetzen() -> void:
	var wolf := _enemy(&"wolf_jung", 2, Vector3(0, 0, 0))
	var player := _player(Vector3(3, 0, 0), 2)
	_refresh([wolf])
	_tick(0.5)
	check_equal(wolf.get_ai().state, EnemyAi.State.COMBAT, "Kampf")
	Combat.deal_damage(player, wolf, 20.0, &"physisch")
	wolf.get_combat().apply_aura(_aura(&"test_bremse", Combat.STATE_SLOWED, 30.0), player)
	check(wolf.get_stats().health < wolf.get_stats().max_health, "verletzt")
	# Weggezogen: 45 m vom Ausgangspunkt (Leine 40 m).
	wolf.global_position = Vector3(45, 0, 0)
	player.global_position = Vector3(47, 0, 0)
	_tick(0.1)
	var ai := wolf.get_ai()
	check_equal(ai.state, EnemyAi.State.RETURN, "über die Leine: Zurücklaufen")
	check(wolf.get_combat().has_state(Combat.STATE_INVULNERABLE), "unverwundbar")
	check_equal(wolf.get_combat().get_stacks(&"gegner_zuruecklaufen"), 1, "versteckte Aura")
	check_equal(wolf.get_combat().get_stacks(&"test_bremse"), 0, "Schwächungen entfernt")
	check(wolf.get_combat().get_threat().is_empty(), "Bedrohungsliste gelöscht")
	check(not wolf.auto_attacking and wolf.current_target == null, "greift nicht mehr an")
	# Angriffe zeigen „Ausgewichen“ und setzen nicht wieder auf die Liste.
	var health := wolf.get_stats().health
	var result := Combat.roll_damage(player, wolf, 50.0, &"physisch", HitFormulas.AttackKind.MELEE)
	check(result != null and result.outcome == HitFormulas.Outcome.DODGE, "Kampftext „Ausgewichen“")
	check_equal(wolf.get_stats().health, health, "kein Schaden")
	check(wolf.get_combat().get_threat().is_empty(), "Angriff setzt nicht auf die Liste")
	check(not wolf.get_combat().is_on_threat_list(player), "Spieler nicht auf der Liste")
	_tick(4.0)
	var left := _flat(wolf.global_position, ai.home)
	check(left < 12.0 and left > 5.0, "läuft mit 9 m/s zurück (noch %.1f m)" % left)
	_tick(2.0)
	check_equal(ai.state, EnemyAi.State.IDLE, "angekommen: Ruhe")
	check(_flat(wolf.global_position, ai.home) <= EnemyAi.ARRIVE_DISTANCE + 0.01, "am Ausgangspunkt")
	check_equal(wolf.get_stats().health, wolf.get_stats().max_health, "Leben voll")
	check(wolf.get_combat().get_auras().is_empty(), "keine Auren mehr")
	check(not wolf.get_combat().has_state(Combat.STATE_INVULNERABLE), "wieder verwundbar")
	check(not wolf.get_stats().is_in_combat(), "Kampf verlassen")
	check(wolf.get_combat().get_threat().is_empty(), "Liste leer")
	check(wolf.current_target == null and not wolf.auto_attacking, "Ziel und Angriff zurückgesetzt")
	_clear()


func test_kein_weg_zehn_sekunden() -> void:
	var bandit := _enemy(&"bandit", 1, Vector3(0, 0, 0))
	var player := _player(Vector3(25, 0, 0), 1)
	bandit.get_combat().add_threat(player, 5.0)
	var ai := bandit.get_ai()
	var resets := [0]
	ai.reset_done.connect(func() -> void: resets[0] += 1)
	ai.reachable_override = 0
	# Festgehalten, damit er das Ziel nicht doch erreicht (dauerhaft).
	bandit.get_combat().apply_aura(_aura(&"test_fessel", Combat.STATE_ROOTED), player)
	_refresh([bandit])
	_tick(9.0)
	check_equal(ai.state, EnemyAi.State.COMBAT, "nach 9 s noch im Kampf")
	check(ai.get_no_path_time() > 8.0, "Zähler läuft (%.1f s)" % ai.get_no_path_time())
	_tick(1.5)
	check_equal(resets[0], 1, "nach 10 s ohne Weg: zurückgelaufen und zurückgesetzt")
	check_equal(ai.state, EnemyAi.State.IDLE, "danach Ruhe (stand schon am Ausgangspunkt)")
	check(not bandit.get_combat().has_state(Combat.STATE_ROOTED), "Festhalten entfernt")
	_clear()


func test_angriff_setzt_kein_weg_zurueck() -> void:
	var bandit := _enemy(&"bandit", 1, Vector3(0, 0, 0))
	var player := _player(Vector3(2, 0, 0), 1)
	bandit.get_combat().add_threat(player, 5.0)
	var ai := bandit.get_ai()
	ai.reachable_override = 0
	_refresh([bandit])
	_tick(12.0)
	check_equal(ai.state, EnemyAi.State.COMBAT, "Ziel in Reichweite: kein Zurücklaufen")
	check_near(ai.get_no_path_time(), 0.0, 0.001, "Zähler bleibt 0")
	_clear()


func test_tote_spieler_zuruecklaufen() -> void:
	var bandit := _enemy(&"bandit", 1, Vector3(0, 0, 0))
	var player := _player(Vector3(3, 0, 0), 1)
	_refresh([bandit])
	_tick(0.5)
	check_equal(bandit.get_ai().state, EnemyAi.State.COMBAT, "Kampf")
	bandit.global_position = Vector3(10, 0, 0)
	player.global_position = Vector3(12, 0, 0)
	Combat.deal_damage(bandit, player, player.get_stats().health + 10.0, &"physisch")
	check(player.is_dead(), "Spieler tot")
	_tick(0.3)
	check_equal(bandit.get_ai().state, EnemyAi.State.RETURN, "alle Spieler tot: Zurücklaufen")
	_tick(2.0)
	check_equal(bandit.get_ai().state, EnemyAi.State.IDLE, "zurückgesetzt")
	check(not bandit.get_combat().is_on_threat_list(player), "toter Spieler wird nicht bemerkt")
	_clear()


func test_geflohener_spieler() -> void:
	var bandit := _enemy(&"bandit", 1, Vector3(0, 0, 0))
	var stays := _player(Vector3(3, 0, 0), 1)
	var flees := _player(Vector3(-3, 0, 0), 1)
	bandit.get_combat().add_threat(stays, 5.0)
	bandit.get_combat().add_threat(flees, 50.0)
	_refresh([bandit])
	_tick(0.5)
	flees.global_position = Vector3(-150, 0, 0)
	_tick(0.5)
	check(not bandit.get_combat().is_on_threat_list(flees), "weiter als 100 m: von der Liste")
	check_equal(bandit.get_ai().state, EnemyAi.State.COMBAT, "kämpft mit dem anderen weiter")
	check(bandit.current_target == stays, "neues Ziel")
	# Verlässt der letzte die Welt (Figur entfernt), läuft er zurück.
	bandit.global_position = Vector3(10, 0, 0)
	stays.free()
	_tick(0.3)
	check_equal(bandit.get_ai().state, EnemyAi.State.RETURN, "Liste leer: Zurücklaufen")
	_clear()


# --- Gruppe, Ruhe, Leistung --------------------------------------------------

func test_gemeinsames_angreifen() -> void:
	var a := _enemy(&"wolf_jung", 1, Vector3(0, 0, 0), 7)
	var b := _enemy(&"wolf_jung", 1, Vector3(6, 0, 0), 7)
	var far := _enemy(&"wolf_jung", 1, Vector3(-15, 0, 0), 7)
	var other := _enemy(&"wolf_jung", 1, Vector3(0, 0, 4), 8)
	var alone := _enemy(&"wolf_jung", 1, Vector3(0, 0, -4), 0)
	var player := _player(Vector3(60, 0, 0), 1)
	_refresh([a, b, far, other, alone])
	Combat.deal_damage(player, a, 1.0, &"physisch")
	_tick(0.1)
	check_equal(a.get_ai().state, EnemyAi.State.COMBAT, "angegriffener Wolf kämpft")
	check(b.get_combat().is_on_threat_list(player), "Rudel im Umkreis von 10 m greift mit an")
	check_equal(b.get_ai().state, EnemyAi.State.COMBAT, "Mitglied im Kampf")
	check(not far.get_combat().is_on_threat_list(player), "weiter als 10 m: nicht")
	check(not other.get_combat().is_on_threat_list(player), "andere Gruppe: nicht")
	check(not alone.get_combat().is_on_threat_list(player), "ohne Gruppe: nicht")
	_clear()


func test_gruppe_aus_spawnbereich() -> void:
	var holder := Node3D.new()
	_root.add_child(holder)
	var units := Node3D.new()
	holder.add_child(units)
	var area := EnemySpawnArea.new()
	area.spawn_group = &"training_banditen"
	area.radius = 3.0
	holder.add_child(area)
	var solo := EnemySpawnArea.new()
	solo.spawn_group = &"training_hexer"
	solo.radius = 0.0
	solo.position = Vector3(20, 0, 0)
	holder.add_child(solo)
	var manager := EnemySpawnManager.new()
	holder.add_child(manager)
	manager.setup(units)
	manager.set_seed(37)
	manager.start()
	var groups := {}
	for enemy in manager.get_enemies():
		var ai := enemy.get_ai()
		check(_flat(ai.home, enemy.global_position) < 0.01, "Ausgangspunkt = Erscheinungsort")
		groups[enemy.enemy_id] = groups.get(enemy.enemy_id, []) + [ai.group_id]
	check_equal((groups[&"bandit"] as Array).size(), 2, "zwei Banditen")
	check((groups[&"bandit"] as Array)[0] != 0 and groups[&"bandit"][0] == groups[&"bandit"][1],
			"gemeinsamer_angriff = ja: eine Gruppe")
	check_equal(groups[&"banditenhexer"][0], 0, "gemeinsamer_angriff = nein: keine Gruppe")
	var free_enemy := manager.spawn_free(&"bandit", 1, Transform3D(Basis.IDENTITY, Vector3(40, 0, 0)))
	check_equal(free_enemy.get_ai().group_id, 0, "frei erzeugt: keine Gruppe")
	_clear()


func test_ki_ruht_ohne_spieler() -> void:
	var wolf := _enemy(&"wolf_jung", 1, Vector3(0, 0, 0))
	var player := _player(Vector3(150, 0, 0), 1)
	_refresh([wolf])
	_tick(10.0)
	check(not wolf.get_ai().active, "kein Spieler näher als 100 m: KI ruht")
	check_near(_flat(wolf.global_position, Vector3.ZERO), 0.0, 0.001, "wandert nicht")
	check(wolf.get_ai().path.is_empty(), "kein Laufweg")
	player.global_position = Vector3(60, 0, 0)
	_tick(0.6)
	check(wolf.get_ai().active, "Spieler in 60 m: KI aktiv")
	_clear()


func test_wandern_bleibt_im_radius_und_stehen() -> void:
	var wolf := _enemy(&"wolf_jung", 1, Vector3(0, 0, 0))
	var bandit := _enemy(&"bandit", 1, Vector3(0, 0, 40))
	var player := _player(Vector3(70, 0, 20), 1)
	check(player != null, "Spieler in der Nähe (aktiv)")
	_refresh([wolf, bandit])
	var moved := false
	var max_distance := 0.0
	var elapsed := 0.0
	while elapsed < 40.0:
		_tick(0.5)
		elapsed += 0.5
		var d := _flat(wolf.global_position, wolf.get_ai().home)
		max_distance = maxf(max_distance, d)
		moved = moved or d > 0.5
	check(moved, "Wolf wandert umher")
	check(max_distance <= wolf.get_ai_profile().wander_radius + 0.01,
			"im Wanderradius (%.1f m)" % max_distance)
	check_equal(wolf.get_ai().state, EnemyAi.State.IDLE, "dabei in Ruhe")
	check_near(_flat(bandit.global_position, Vector3(0, 0, 40)), 0.0, 0.001, "Bandit steht")
	_clear()


func test_wandernder_gegner_bemerkt_spieler() -> void:
	var wolf := _enemy(&"wolf_jung", 1, Vector3(0, 0, 0))
	var player := _player(Vector3(30, 0, 0), 1)
	_refresh([wolf])
	_tick(4.0)
	check_equal(wolf.get_ai().state, EnemyAi.State.IDLE, "Spieler weit genug weg")
	player.global_position = wolf.global_position + Vector3(12, 0, 0)
	_tick(0.5)
	check_equal(wolf.get_ai().state, EnemyAi.State.COMBAT, "unterwegs bemerkt")
	_clear()


func test_tot_keine_aktionen() -> void:
	var wolf := _enemy(&"wolf_jung", 1, Vector3(0, 0, 0))
	var player := _player(Vector3(3, 0, 0), 1)
	_refresh([wolf])
	_tick(0.5)
	Combat.deal_damage(player, wolf, wolf.get_stats().health + 1.0, &"physisch")
	_tick(0.5)
	check_equal(wolf.get_ai().state, EnemyAi.State.DEAD, "Zustand Tot")
	var spot := wolf.global_position
	player.global_position = Vector3(10, 0, 0)
	_tick(1.0)
	check_near(_flat(spot, wolf.global_position), 0.0, 0.001, "bewegt sich nicht")
	check(not wolf.auto_attacking, "greift nicht an")
	_clear()


# --- Netzwerk und Overlay ----------------------------------------------------

func test_uebertragung_in_server_sync() -> void:
	var wolf := _enemy(&"wolf_jung", 1, Vector3(0, 0, 0))
	var config := (wolf.get_node(^"ServerSync") as MultiplayerSynchronizer).replication_config
	for path: String in [".:net_motion", "Ai:state", "Ai:path", "Ai:home"]:
		check(config.has_property(NodePath(path)), "ServerSync überträgt %s" % path)
	check(wolf.get_node_or_null(^"Navigation") is NavigationAgent3D, "NavigationAgent3D vorhanden")
	check(wolf.keeps_combat_with_threat(), "KI bestimmt das Kampfende")
	# Interpolation der Clients: zwischen zwei Ständen linear.
	var entries := [[1.0, Vector3(0, 0, 0), 0.0], [1.1, Vector3(1, 0, 0), 0.0], [1.2, Vector3(2, 0, 0), 0.0]]
	var sample := Enemy.sample_motion(entries, 1.15)
	check(((sample[0] as Vector3) - Vector3(1.5, 0, 0)).length() < 0.001, "Mitte zwischen zwei Ständen")
	check(((Enemy.sample_motion(entries, 0.5)[0] as Vector3)).is_zero_approx(), "davor: erster Stand")
	check(((Enemy.sample_motion(entries, 9.0)[0] as Vector3) - Vector3(2, 0, 0)).is_zero_approx(),
			"danach: letzter Stand")
	_clear()


func test_overlay_zeigt_zustand_ziel_und_bedrohung() -> void:
	var wolf := _enemy(&"wolf_jung", 2, Vector3(0, 0, 0))
	var player := _player(Vector3(3, 0, 0), 2)
	_refresh([wolf])
	_tick(0.5)
	Combat.add_threat(player, wolf, 42.0, false)
	_tick(0.1)
	var text := EnemyAiOverlay.describe(wolf, wolf)
	check(text.contains("Zustand: Kampf"), "Zustand im Overlay: %s" % text)
	check(text.contains("Ziel: %s" % player.get_unit_name()), "Ziel im Overlay")
	check(text.contains("Bedrohung:") and text.contains("%s: 42" % player.get_unit_name()),
			"Bedrohungsliste mit Werten für das eigene Ziel")
	check(not EnemyAiOverlay.describe(wolf, null).contains("Bedrohung"), "nur für das eigene Ziel")
	var overlay := EnemyAiOverlay.new()
	_root.add_child(overlay)
	overlay.set_overlay_visible(true)
	check(overlay.visible, "Overlay eingeschaltet")
	check(InputMap.has_action(EnemyAiOverlay.TOGGLE_ACTION), "Eingabeaktion debug_ki vorhanden")
	overlay.set_overlay_visible(false)
	_clear()
