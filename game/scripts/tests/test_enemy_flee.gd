extends TestSuite
## Tests für die Flucht der Gegner-KI (Ticket #80), ohne Netzwerk (die eigene
## Instanz ist der Host) und ohne NavMesh (gerade Linie). Die Zeit wird von
## Hand vorgespult (_tick: UnitCombat und EnemyAi je Bild):
## - Profilwerte (15 %, 4 bis 6 s, 12 m bei humanoid_nahkampf/_fernkampf)
## - Schwelle, Sprechblase, Hilferuf beim Fliehen, einmal je Kampf
## - Dauer und Rückkehr in den Kampf
## - Richtung weg vom Ziel mit der höchsten Bedrohung, innerhalb der Leine
## - nicht unverwundbar, keine Heilung, keine Angriffe
## - Bosse und Tiere fliehen nicht
## - neuer Zustand FLEE („Flucht“), übertragene Zahlen der alten Zustände gleich

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const ENEMY_SCENE := preload("res://scenes/units/enemy.tscn")
const DT := 1.0 / 30.0

var _root: Node3D = null
var _counter := 0


func before_all() -> void:
	_root = Node3D.new()
	_root.name = "EnemyFleeTest"
	tree.root.add_child(_root)


func after_all() -> void:
	if _root != null:
		_root.free()


# --- Hilfen ------------------------------------------------------------------

## Spieler mit hoher Stufe: Für ihn sind die Gegner grau, sie bemerken ihn
## nicht von selbst (die Tests setzen die Bedrohung von Hand).
func _player(at: Vector3, level := 20) -> PlayerCharacter:
	_counter += 1
	var player: PlayerCharacter = PLAYER_SCENE.instantiate()
	player.name = str(750 + _counter)
	player.display_name = "Jaeger%d" % _counter
	player.race_id = &"human"
	player.class_id = &"warrior"
	var c := CharacterData.new()
	c.character_name = player.display_name
	c.race_id = &"human"
	c.class_id = &"warrior"
	c.level = level
	player.setup_from_info(NetPlayerInfo.from_character(750 + _counter, c))
	player.position = at
	_root.add_child(player)
	return player


func _enemy(id: StringName, at: Vector3, level := 5) -> Enemy:
	_counter += 1
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	enemy.name = "FluchtGegner%d" % _counter
	enemy.enemy_id = id
	enemy.level = level
	enemy.position = at
	_root.add_child(enemy)
	enemy.ability_ids = PackedStringArray()
	var ai := enemy.get_ai()
	ai.set_seed(800 + _counter)
	ai.set_home(enemy.global_transform)
	return enemy


func _clear() -> void:
	for child in _root.get_children():
		child.free()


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


## Spieler am Leben halten (die Gegner schlagen zu).
func _tick_alive(seconds: float, players: Array) -> void:
	var elapsed := 0.0
	while elapsed < seconds - 0.0001:
		_tick(DT)
		for player: Unit in players:
			player.get_stats().refill()
		elapsed += DT


## Gegner mit player in den Kampf bringen und Leben in Prozent setzen.
func _engage(enemy: Enemy, player: Unit, percent: float) -> void:
	enemy.get_ai().refresh_activity()
	enemy.get_combat().add_threat(player, 10.0)
	_tick(DT)
	_set_health(enemy, percent)


static func _set_health(enemy: Enemy, percent: float) -> void:
	enemy.get_stats().set_health(enemy.get_stats().max_health * percent / 100.0)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func _texts(id: StringName) -> PackedStringArray:
	var result := PackedStringArray()
	for row: TableRow in Data.sprueche(id):
		result.append(str(row.get_value("text", "")))
	return result


## Gegner mit derselben Tabellenzeile, aber anderem KI-Profil bzw. Rang.
static func _override_row(enemy: Enemy, changes: Dictionary) -> void:
	var row := TableRow.new()
	row.table = "gegner"
	row.values = enemy.get_row().values.duplicate()
	for key: String in changes:
		row.values[key] = changes[key]
	enemy._row = row


# --- Daten und Zustand -------------------------------------------------------

func test_profile_und_zustand() -> void:
	for id: StringName in [&"humanoid_nahkampf", &"humanoid_fernkampf", &"zauberwirker"]:
		var profile := AiProfileData.get_profile(id)
		check(profile.has_flight(), "%s flieht" % id)
		check_equal(profile.flucht_ab_leben, 15.0, "%s: unter 15 %%" % id)
		check_equal(profile.flucht_dauer_min, 4.0, "%s: mindestens 4 s" % id)
		check_equal(profile.flucht_dauer_max, 6.0, "%s: höchstens 6 s" % id)
		check_equal(profile.flucht_strecke, 12.0, "%s: 12 m" % id)
		check_equal(profile.flucht_spruch, &"humanoid_flucht", "%s: Spruch" % id)
	for id: StringName in [&"tier_wolf", &"boss_hauptmann", &"standard"]:
		check(not AiProfileData.get_profile(id).has_flight(), "%s flieht nicht" % id)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var profile := AiProfileData.get_profile(&"humanoid_nahkampf")
	for i in 50:
		var duration := profile.flight_duration(rng)
		if duration < 4.0 or duration > 6.0:
			check(false, "Dauer %s außerhalb 4 bis 6 s" % duration)
	# Übertragene Zahlen der alten Zustände bleiben gleich (ServerSync Ai:state).
	check_equal(EnemyAi.State.IDLE, 0, "Ruhe = 0")
	check_equal(EnemyAi.State.COMBAT, 1, "Kampf = 1")
	check_equal(EnemyAi.State.RETURN, 2, "Zurücklaufen = 2")
	check_equal(EnemyAi.State.DEAD, 3, "Tot = 3")
	check_equal(EnemyAi.State.FLEE, 4, "Flucht = 4")
	check_equal(EnemyAi.STATE_NAMES[EnemyAi.State.FLEE], "Flucht", "Anzeige „Flucht“")


# --- Schwelle ----------------------------------------------------------------

func test_schwelle_spruch_und_hilferuf() -> void:
	var player := _player(Vector3(0, 0, 2))
	var bandit := _enemy(&"bandit", Vector3.ZERO)
	_engage(bandit, player, 16.0)
	_tick_alive(0.2, [player])
	check_equal(bandit.get_ai().state, EnemyAi.State.COMBAT, "16 %: kämpft weiter")
	check(not bandit.get_ai().has_fled, "16 %: keine Flucht")
	check(bandit.get_ai().help_called, "unter 70 %: schon um Hilfe gerufen")
	_set_health(bandit, 14.0)
	_tick_alive(DT, [player])
	check_equal(bandit.get_ai().state, EnemyAi.State.FLEE, "14 %: Flucht")
	check_equal(bandit.get_ai().get_state_name(), "Flucht", "Zustand „Flucht“")
	check(_texts(&"humanoid_flucht").has(bandit.get_speech()), "Sprechblase „%s“" % bandit.get_speech())
	check(not bandit.auto_attacking, "kein automatischer Angriff auf der Flucht")
	var limit := bandit.get_ai().get_flee_limit()
	check(limit >= 4.0 and limit <= 6.0, "Dauer %.2f s zwischen 4 und 6 s" % limit)
	_clear()


func test_hexer_flieht() -> void:
	var player := _player(Vector3(0, 0, 2))
	var hexer := _enemy(&"banditenhexer", Vector3.ZERO)
	_engage(hexer, player, 16.0)
	_tick_alive(0.2, [player])
	check_equal(hexer.get_ai().state, EnemyAi.State.COMBAT, "16 %: Hexer kämpft weiter")
	check(not hexer.get_ai().has_fled, "16 %: keine Flucht")
	_set_health(hexer, 14.0)
	_tick_alive(DT, [player])
	check_equal(hexer.get_ai().state, EnemyAi.State.FLEE, "14 %: Hexer flieht")
	check(_texts(&"humanoid_flucht").has(hexer.get_speech()), "Sprechblase „%s“" % hexer.get_speech())
	var caster := hexer.get_caster_node()
	check(caster == null or not caster.is_casting(), "kein Zauber auf der Flucht")
	var limit := hexer.get_ai().get_flee_limit()
	check(limit >= 4.0 and limit <= 6.0, "Dauer %.2f s zwischen 4 und 6 s" % limit)
	_clear()


func test_fliehender_ruft_wenn_noch_nicht_gerufen() -> void:
	var player := _player(Vector3(0, 0, 2))
	var bandit := _enemy(&"bandit", Vector3.ZERO)
	var neighbour := _enemy(&"bandit", Vector3(-8, 0, 0))
	neighbour.get_ai().refresh_activity()
	# Ein Treffer von 100 % auf 10 %: Hilferuf und Flucht im selben Takt.
	_engage(bandit, player, 100.0)
	_set_health(bandit, 10.0)
	_tick_alive(DT, [player])
	check(bandit.get_ai().help_called, "beim Fliehen um Hilfe gerufen")
	check_equal(bandit.get_ai().state, EnemyAi.State.FLEE, "und geflohen")
	check_equal(neighbour.get_ai().state, EnemyAi.State.COMBAT, "Nachbar kommt")
	check(_texts(&"humanoid_flucht").has(bandit.get_speech()), "zuletzt der Fluchtspruch")
	_clear()


# --- Dauer und Rückkehr ------------------------------------------------------

func test_dauer_und_rueckkehr_in_den_kampf() -> void:
	var player := _player(Vector3(0, 0, 2))
	var bandit := _enemy(&"bandit", Vector3.ZERO)
	_engage(bandit, player, 10.0)
	_tick_alive(DT, [player])
	check_equal(bandit.get_ai().state, EnemyAi.State.FLEE, "flieht")
	var limit := bandit.get_ai().get_flee_limit()
	var fled := DT
	var farthest := 0.0
	while bandit.get_ai().state == EnemyAi.State.FLEE and fled < 10.0:
		_tick_alive(DT, [player])
		fled += DT
		farthest = maxf(farthest, _flat(bandit.global_position, player.global_position))
	check_near(fled, limit, DT * 2.0, "Flucht dauert die gewürfelte Zeit (%.2f s)" % limit)
	check(fled >= 4.0 - DT and fled <= 6.0 + DT, "zwischen 4 und 6 s")
	check(farthest > 8.0, "weit weggelaufen (%.1f m)" % farthest)
	check_equal(bandit.get_ai().state, EnemyAi.State.COMBAT, "zurück im Kampf")
	check(bandit.auto_attacking, "greift wieder an")
	check(bandit.get_combat().is_on_threat_list(player), "Liste blieb erhalten")
	var back := 0.0
	while _flat(bandit.global_position, player.global_position) > 3.0 and back < 10.0:
		_tick_alive(0.1, [player])
		back += 0.1
	check(_flat(bandit.global_position, player.global_position) <= 3.0,
			"läuft wieder zum Ziel (nach %.1f s, aus %.1f m)" % [back, farthest])
	# Einmal je Kampf: weiter unter 15 %, keine zweite Flucht.
	check(bandit.get_ai().has_fled, "Flucht gezählt")
	check_equal(bandit.get_ai().state, EnemyAi.State.COMBAT, "keine zweite Flucht")
	_clear()


func test_nicht_unverwundbar_keine_heilung() -> void:
	var player := _player(Vector3(0, 0, 2))
	var bandit := _enemy(&"bandit", Vector3.ZERO)
	_engage(bandit, player, 12.0)
	_tick_alive(DT, [player])
	check_equal(bandit.get_ai().state, EnemyAi.State.FLEE, "flieht")
	var before := bandit.get_stats().health
	_tick_alive(1.0, [player])
	check(bandit.get_stats().health <= before + 0.001, "keine Heilung auf der Flucht")
	check(not bandit.is_evading(), "weicht nicht aus")
	check(bandit.accepts_threat(), "nimmt Bedrohung an")
	check(not bandit.get_combat().has_state(Combat.STATE_INVULNERABLE), "nicht unverwundbar")
	Combat.deal_damage(player, bandit, 5.0, &"physisch")
	check(bandit.get_stats().health < before, "Schaden wirkt (%s → %s)" % [before, bandit.get_stats().health])
	_clear()


# --- Richtung und Leine ------------------------------------------------------

func test_richtung_weg_vom_ziel() -> void:
	var player := _player(Vector3(0, 0, 3))
	var tank := _player(Vector3(-3, 0, 0))
	var bandit := _enemy(&"bandit", Vector3.ZERO)
	bandit.get_ai().refresh_activity()
	bandit.get_combat().add_threat(player, 5.0)
	bandit.get_combat().add_threat(tank, 50.0)
	_tick(DT)
	check(bandit.get_combat().get_threat_target() == tank, "Tank hat die höchste Bedrohung")
	var away := bandit.get_ai().flee_direction()
	check(away.dot(Vector2(1, 0)) > 0.99, "Richtung weg vom Tank (+x), nicht vom Spieler")
	for i in 60:
		var point: Variant = bandit.get_ai().choose_flee_point()
		check(point != null, "Fluchtpunkt gefunden")
		if point == null:
			continue
		var offset := Vector2((point as Vector3).x, (point as Vector3).z)
		if offset.dot(away) <= 0.0:
			check(false, "Punkt %s liegt nicht weg vom Tank" % point)
		if absf(offset.length() - 12.0) > 0.01:
			check(false, "Punkt %s nicht 12 m entfernt" % point)
	# Auch der echte Lauf geht weg vom Tank.
	_set_health(bandit, 10.0)
	_tick_alive(1.0, [player, tank])
	check_equal(bandit.get_ai().state, EnemyAi.State.FLEE, "flieht")
	check(_flat(bandit.global_position, tank.global_position) > 7.0, "Abstand zum Tank wächst")
	check(bandit.global_position.x > 3.0, "läuft nach +x")
	_clear()


func test_innerhalb_der_leine() -> void:
	var player := _player(Vector3(31, 0, 0))
	var bandit := _enemy(&"bandit", Vector3.ZERO)
	# Ausgangspunkt bei 0, Gegner bei 33 m: weg vom Spieler geht es Richtung Leine.
	bandit.global_position = Vector3(33, 0, 0)
	bandit.get_ai().refresh_activity()
	bandit.get_combat().add_threat(player, 10.0)
	_tick(DT)
	var leash := bandit.get_ai_profile().leine
	var found := 0
	for i in 60:
		var point: Variant = bandit.get_ai().choose_flee_point()
		if point == null:
			continue
		found += 1
		if _flat(point, Vector3.ZERO) > leash - EnemyAi.FLEE_LEASH_MARGIN + 0.01:
			check(false, "Punkt %s außerhalb der Leine" % point)
		if Vector2((point as Vector3).x - 33.0, (point as Vector3).z).dot(Vector2(1, 0)) <= 0.0:
			check(false, "Punkt %s nicht weg vom Spieler" % point)
	check(found > 0, "es gibt Fluchtpunkte innerhalb der Leine (%d von 60)" % found)
	# Echte Flucht: bleibt innerhalb der Leine, kein Zurücklaufen.
	_set_health(bandit, 10.0)
	var farthest := 0.0
	for i in 150:
		_tick_alive(DT, [player])
		farthest = maxf(farthest, _flat(bandit.global_position, Vector3.ZERO))
	check(farthest <= leash, "höchstens %.0f m vom Ausgangspunkt (%.1f)" % [leash, farthest])
	check(bandit.get_ai().state != EnemyAi.State.RETURN, "kein Zurücklaufen wegen der Flucht")
	_clear()
	# Am Rand der Leine, Spieler davor: kein Punkt weg vom Ziel, keine Flucht.
	var player2 := _player(Vector3(38, 0, 0))
	var cornered := _enemy(&"bandit", Vector3.ZERO)
	cornered.global_position = Vector3(39.5, 0, 0)
	cornered.get_ai().refresh_activity()
	cornered.get_combat().add_threat(player2, 10.0)
	_tick(DT)
	check_equal(cornered.get_ai().state, EnemyAi.State.COMBAT, "kämpft am Rand der Leine")
	_set_health(cornered, 10.0)
	_tick_alive(DT, [player2])
	check(cornered.get_ai().has_fled, "Flucht versucht")
	check_equal(cornered.get_ai().state, EnemyAi.State.COMBAT, "kein Fluchtpunkt: bleibt im Kampf")
	_clear()


func test_liste_leer_zuruecklaufen() -> void:
	var player := _player(Vector3(0, 0, 2))
	var bandit := _enemy(&"bandit", Vector3.ZERO)
	_engage(bandit, player, 10.0)
	_tick_alive(DT, [player])
	check_equal(bandit.get_ai().state, EnemyAi.State.FLEE, "flieht")
	bandit.get_combat().clear_threat()
	_tick(DT)
	check_equal(bandit.get_ai().state, EnemyAi.State.RETURN, "Liste leer: Zurücklaufen")
	_clear()


# --- Wer flieht nicht --------------------------------------------------------

func test_bosse_und_tiere_fliehen_nicht() -> void:
	var player := _player(Vector3(0, 0, 2))
	var wolf := _enemy(&"wolf_jung", Vector3.ZERO, 2)
	_engage(wolf, player, 5.0)
	_tick_alive(0.5, [player])
	check(not wolf.get_ai().can_flee(), "Wolf kann nicht fliehen")
	check(wolf.get_ai().state != EnemyAi.State.FLEE, "Wolf flieht nicht")
	_clear()
	var player2 := _player(Vector3(0, 0, 2))
	var boss := _enemy(&"banditenhauptmann", Vector3.ZERO, 10)
	# Leben über 50 %, sonst ruft Phase 2 Helfer (ohne Spawn-Manager im Test).
	_engage(boss, player2, 60.0)
	_tick_alive(0.5, [player2])
	check(not boss.get_ai().can_flee(), "Boss kann nicht fliehen")
	check(boss.get_ai().state != EnemyAi.State.FLEE, "Boss flieht nicht")
	check(not boss.get_ai().start_flee(), "auch nicht von Hand")
	_clear()
	# Rang boss mit einem Profil, das Flucht hätte: trotzdem nie.
	var player3 := _player(Vector3(0, 0, 2))
	var chief := _enemy(&"bandit", Vector3.ZERO)
	_override_row(chief, {"rang": "boss", "ki_profil": "humanoid_nahkampf"})
	check(chief.get_ai_profile().has_flight(), "Profil hätte Flucht")
	_engage(chief, player3, 5.0)
	_tick_alive(0.5, [player3])
	check(not chief.get_ai().can_flee(), "Rang boss flieht nie")
	check(chief.get_ai().state != EnemyAi.State.FLEE, "kein Fluchtzustand")
	_clear()
