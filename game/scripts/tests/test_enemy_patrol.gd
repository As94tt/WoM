extends TestSuite
## Tests für die Patrouille der Gegner-KI (Ticket #145, 80b), ohne Netzwerk
## (die eigene Instanz ist der Host) und ohne NavMesh (gerade Linie). Die
## Zeit wird von Hand vorgespult (_tick: UnitCombat und EnemyAi je Bild).
## Ein Spieler mit Stufe 20 hält die KI aktiv (ki_aktiv_radius), ist für die
## Gegner aber grau und wird nicht bemerkt.
## - Route lesen (EnemySpawnArea), Startplätze und Respawn an den Wegpunkten
## - Pausen an den Wegpunkten (patrouille_pause_min/max)
## - „hin und zurück“ und „Rundlauf“
## - Leine ab Kampfbeginn, Rückkehr zum nächsten Wegpunkt und Fortsetzen
## - Hilferuf und Flucht auf der Route
## - Gegner ohne Route unverändert

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const ENEMY_SCENE := preload("res://scenes/units/enemy.tscn")
const DT := 1.0 / 30.0
## Spawngruppe mit Route (Banditenlager; seit #148 eine Kolonne, siehe
## test_enemy_patrol_column.gd).
const PATROL_GROUP := &"banditenlager_patrouille"
## Spawngruppe mit gemeinsamer_angriff = nein (anzahl 1): Patrouille ohne
## Kolonne wie in 80b.
const SINGLE_GROUP := &"banditenstrasse_bandit"

var _root: Node3D = null
var _counter := 0


func before_all() -> void:
	_root = Node3D.new()
	_root.name = "EnemyPatrolTest"
	tree.root.add_child(_root)


func after_all() -> void:
	if _root != null:
		_root.free()


# --- Hilfen ------------------------------------------------------------------

func _player(at: Vector3, level := 20) -> PlayerCharacter:
	_counter += 1
	var player: PlayerCharacter = PLAYER_SCENE.instantiate()
	player.name = str(900 + _counter)
	player.display_name = "Wanderer%d" % _counter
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


func _enemy(id: StringName, at: Vector3, level := 5) -> Enemy:
	_counter += 1
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	enemy.name = "PatrouillenGegner%d" % _counter
	enemy.enemy_id = id
	enemy.level = level
	enemy.position = at
	_root.add_child(enemy)
	enemy.ability_ids = PackedStringArray()
	var ai := enemy.get_ai()
	ai.set_seed(1450 + _counter)
	ai.set_home(enemy.global_transform)
	return enemy


## Patrouille an Wegpunkt start der Route points.
func _patrol(points: Array, loop := false, start := 0, id := &"bandit") -> Enemy:
	var route := PackedVector3Array(points)
	var enemy := _enemy(id, route[start])
	enemy.get_ai().set_route(route, loop, start)
	enemy.get_ai().refresh_activity()
	return enemy


## Spawnbereich mit Route (Node3D „Route“, Marker3D-Kinder) an at.
func _area(at: Vector3, points: Array, mode := EnemySpawnArea.RouteMode.HIN_UND_ZURUECK,
		group := PATROL_GROUP) -> EnemySpawnArea:
	var area := EnemySpawnArea.new()
	area.name = "Patrouille%d" % _counter
	area.spawn_group = group
	area.radius = 4.0
	area.route_modus = mode
	area.position = at
	var route := Node3D.new()
	route.name = EnemySpawnArea.ROUTE_NODE
	area.add_child(route)
	for i in points.size():
		var marker := Marker3D.new()
		marker.name = "Punkt%d" % (i + 1)
		marker.position = points[i]
		route.add_child(marker)
	_root.add_child(area)
	return area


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


## Erreichte Wegpunkte (route_index nach jeder Ankunft) über seconds Sekunden.
func _visits(enemy: Enemy, seconds: float) -> Array[int]:
	var ai := enemy.get_ai()
	var result: Array[int] = [ai.route_index]
	var elapsed := 0.0
	while elapsed < seconds - 0.0001:
		_tick(DT)
		elapsed += DT
		if ai.route_index != result[result.size() - 1]:
			result.append(ai.route_index)
	return result


static func _set_health(enemy: Enemy, percent: float) -> void:
	enemy.get_stats().set_health(enemy.get_stats().max_health * percent / 100.0)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- Route und Startplätze ---------------------------------------------------

func test_route_lesen() -> void:
	var area := _area(Vector3(10, 0, 0), [Vector3(0, 0, 5), Vector3(0, 0, -5), Vector3(4, 0, -5)])
	check(area.has_route(), "Route mit drei Wegpunkten")
	var points := area.get_route_points()
	check_equal(points.size(), 3, "drei Wegpunkte")
	check_equal(String(points[0].name), "Punkt1", "Reihenfolge wie in der Szene")
	check(area.get_fixed_points().is_empty(), "Wegpunkte sind keine festen Punkte")
	check(not area.uses_fixed_points(), "Route: keine festen Punkte")
	var positions := area.get_route_positions()
	check(positions[0].is_equal_approx(Vector3(10, 0, 5)), "Wegpunkt in Weltkoordinaten")
	check_equal(area.get_slot_count(), int(Data.spawngruppe(PATROL_GROUP).get_value("anzahl", 0)),
			"Anzahl aus der Spawngruppe")
	# Nur ein Wegpunkt: keine Route, wieder Radius.
	var single := _area(Vector3(-10, 0, 0), [Vector3.ZERO])
	check(not single.has_route(), "ein Wegpunkt ist keine Route")
	check(not single.uses_fixed_points(), "ohne Route wieder Radius")
	_clear()


## Ohne Kolonne (gemeinsamer_angriff = nein): Platz i an Wegpunkt i mod
## Anzahl. Kolonnen beginnen alle am ersten Wegpunkt (#148,
## test_enemy_patrol_column.gd).
func test_startplaetze_und_respawn() -> void:
	var rng := RandomNumberGenerator.new()
	var area := _area(Vector3.ZERO, [Vector3(0, 0, 10), Vector3(0, 0, -10), Vector3(6, 0, -10)],
			EnemySpawnArea.RouteMode.HIN_UND_ZURUECK, SINGLE_GROUP)
	check(not area.is_column(), "keine Kolonne")
	for i in 5:
		var at := area.get_spawn_point(i, rng)
		check(at.origin.is_equal_approx(area.get_route_positions()[i % 3]), "Platz %d an Wegpunkt %d" % [i, i % 3])
	# Blick zum nächsten Wegpunkt (von 0 nach 1 = −Z).
	var forward := -area.get_spawn_point(0, rng).basis.z
	check(forward.is_equal_approx(Vector3(0, 0, -1)), "Platz 0 blickt zu Wegpunkt 1 (%s)" % forward)
	# Spawn-Manager: ein Platz an Wegpunkt 0, KI mit Route.
	var units := Node3D.new()
	units.name = "Units"
	_root.add_child(units)
	var manager := EnemySpawnManager.new()
	_root.add_child(manager)
	manager.setup(units)
	manager.set_seed(145)
	manager.start()
	var slots := manager.get_slots().filter(func(s: EnemySpawnManager.Slot) -> bool:
		return s.area == area and not s.rare_timer)
	check_equal(slots.size(), 1, "ein Platz (anzahl 1)")
	for slot: EnemySpawnManager.Slot in slots:
		var enemy := slot.get_enemy()
		check(enemy != null, "Platz %d besetzt" % slot.index)
		if enemy == null:
			continue
		var ai := enemy.get_ai()
		check(ai.has_route(), "Platz %d: Patrouille" % slot.index)
		check_equal(ai.route_index, slot.index % 3, "Platz %d startet an Wegpunkt %d" % [slot.index, slot.index % 3])
		check(_flat(enemy.global_position, area.get_route_positions()[slot.index % 3]) < 0.01,
				"Platz %d steht am Wegpunkt" % slot.index)
	check(manager.get_patrol(area) == null, "keine Kolonne")
	# Respawn am selben Wegpunkt.
	var first: EnemySpawnManager.Slot = slots[0]
	var old := first.get_enemy()
	old.get_stats().set_health(0.0)
	old.get_combat().check_death()
	manager.advance(float(area.get_group_row().get_value("respawn_s", 300.0)) + 1.0)
	var again := first.get_enemy()
	check(again != null and again != old, "Platz 0 wieder besetzt")
	if again != null:
		check(_flat(again.global_position, area.get_route_positions()[0]) < 0.01, "Respawn an Wegpunkt 0")
		check_equal(again.get_ai().route_index, 0, "Respawn startet an Wegpunkt 0")
	_clear()


# --- Laufen ------------------------------------------------------------------

func test_pausen() -> void:
	for id: StringName in [&"humanoid_nahkampf", &"humanoid_fernkampf", &"zauberwirker", &"standard"]:
		var profile := AiProfileData.get_profile(id)
		check_equal(profile.patrouille_pause_min, 0.0, "%s: Pause ab 0 s" % id)
		check_equal(profile.patrouille_pause_max, 2.0, "%s: Pause bis 2 s" % id)
	var rng := RandomNumberGenerator.new()
	rng.seed = 145
	var profile := AiProfileData.get_profile(&"humanoid_nahkampf")
	for i in 50:
		var pause := profile.patrol_pause(rng)
		if pause < 0.0 or pause > 2.0:
			check(false, "Pause %.2f außerhalb 0–2 s" % pause)
	# Wartet am Wegpunkt höchstens 2 s, läuft dann mit lauftempo_wandern.
	_player(Vector3(60, 0, 0))
	var bandit := _patrol([Vector3.ZERO, Vector3(0, 0, 10)])
	var waited := 0.0
	while not bandit.get_ai().is_moving() and waited < 5.0:
		_tick(DT)
		waited += DT
	check(waited <= 2.0 + 2.0 * DT, "Startpause höchstens 2 s (%.2f)" % waited)
	check(bandit.get_ai().is_patrolling(), "läuft als Patrouille")
	check_equal(bandit.get_ai().state, EnemyAi.State.IDLE, "Zustand Ruhe")
	var before := bandit.global_position
	_tick(1.0)
	check_near(_flat(bandit.global_position, before), bandit.get_ai_profile().lauftempo_wandern, 0.2,
			"Tempo lauftempo_wandern")
	# Ankunft: steht, wartet, läuft zurück.
	_tick(4.0)
	check_equal(bandit.get_ai().route_index, 1, "Wegpunkt 1 erreicht")
	_clear()


func test_hin_und_zurueck() -> void:
	_player(Vector3(60, 0, 0))
	var bandit := _patrol([Vector3.ZERO, Vector3(0, 0, 6), Vector3(6, 0, 6)])
	var visits := _visits(bandit, 30.0)
	check(visits.size() >= 5, "mindestens fünf Wegpunkte erreicht (%s)" % [visits])
	check_equal(visits.slice(0, 5), [0, 1, 2, 1, 0], "hin und zurück")
	# Start am letzten Wegpunkt: zuerst rückwärts.
	var reverse := _patrol([Vector3(20, 0, 0), Vector3(20, 0, 6), Vector3(26, 0, 6)], false, 2)
	check_equal(reverse.get_ai().route_dir, -1, "am Ende beginnt er rückwärts")
	_clear()


func test_rundlauf() -> void:
	_player(Vector3(60, 0, 0))
	var bandit := _patrol([Vector3.ZERO, Vector3(0, 0, 6), Vector3(6, 0, 6)], true)
	var visits := _visits(bandit, 30.0)
	check(visits.size() >= 5, "mindestens fünf Wegpunkte erreicht (%s)" % [visits])
	check_equal(visits.slice(0, 5), [0, 1, 2, 0, 1], "Rundlauf")
	_clear()


# --- Leine und Rückkehr ------------------------------------------------------

func test_leine_ab_kampfbeginn() -> void:
	var player := _player(Vector3(0, 0, 62))
	# Erschienen bei 0, unterwegs bei 60 m: weiter als die Leine vom Ausgangspunkt.
	var bandit := _patrol([Vector3.ZERO, Vector3(0, 0, 80)])
	bandit.global_position = Vector3(0, 0, 60)
	var ai := bandit.get_ai()
	var leash := bandit.get_ai_profile().leine
	bandit.get_combat().add_threat(player, 10.0)
	_tick(DT)
	check_equal(ai.state, EnemyAi.State.COMBAT, "Kampf 60 m vom Erscheinungsort")
	check(ai.leash_center.is_equal_approx(Vector3(0, 0, 60)), "Leine ab Kampfbeginn (%s)" % ai.leash_center)
	check(ai.home.is_equal_approx(Vector3.ZERO), "Ausgangspunkt bleibt der Erscheinungsort")
	_tick(0.5)
	check(ai.state == EnemyAi.State.COMBAT, "kein Zurücklaufen wegen des Erscheinungsorts")
	# Leine vom Kampfbeginn überschritten: Zurücklaufen.
	bandit.global_position = Vector3(0, 0, 60 + leash + 1.0)
	player.global_position = bandit.global_position + Vector3(0, 0, 2)
	_tick(DT)
	check_equal(ai.state, EnemyAi.State.RETURN, "Leine ab Kampfbeginn überschritten")
	_clear()


func test_rueckkehr_zum_naechsten_wegpunkt() -> void:
	var player := _player(Vector3(12, 0, 22))
	var points := [Vector3.ZERO, Vector3(0, 0, 20), Vector3(0, 0, 40)]
	var bandit := _patrol(points)
	var ai := bandit.get_ai()
	# Unterwegs von 1 nach 2 (vorwärts), Kampf neben Wegpunkt 1.
	ai.route_index = 1
	ai.route_dir = 1
	bandit.global_position = Vector3(10, 0, 22)
	check(ai.return_point().is_equal_approx(Vector3(0, 0, 20)), "Rückweg zum nächsten Wegpunkt")
	bandit.get_combat().add_threat(player, 10.0)
	_tick(DT)
	_set_health(bandit, 50.0)
	ai.start_return()
	check_equal(ai.state, EnemyAi.State.RETURN, "läuft zurück")
	var waited := 0.0
	while ai.state == EnemyAi.State.RETURN and waited < 10.0:
		_tick(DT)
		waited += DT
	check_equal(ai.state, EnemyAi.State.IDLE, "wieder in Ruhe")
	check(_flat(bandit.global_position, Vector3(0, 0, 20)) <= EnemyAi.HOME_TOLERANCE, "am Wegpunkt 1")
	check_near(bandit.get_stats().health, bandit.get_stats().max_health, 0.01, "Leben voll")
	check_equal(ai.route_index, 1, "Wegpunkt 1 erreicht")
	# Fortsetzen in der bisherigen Richtung: weiter zu Wegpunkt 2.
	var visits := _visits(bandit, 12.0)
	check(visits.size() >= 2 and visits[1] == 2, "setzt die Route vorwärts fort (%s)" % [visits])
	# Rückwärts unterwegs: nach der Rückkehr weiter zu Wegpunkt 0.
	_clear()
	var player2 := _player(Vector3(12, 0, 18))
	var back := _patrol(points)
	back.get_ai().route_index = 1
	back.get_ai().route_dir = -1
	back.global_position = Vector3(8, 0, 18)
	back.get_combat().add_threat(player2, 10.0)
	_tick(DT)
	back.get_ai().start_return()
	waited = 0.0
	while back.get_ai().state == EnemyAi.State.RETURN and waited < 10.0:
		_tick(DT)
		waited += DT
	var back_visits := _visits(back, 12.0)
	check(back_visits.size() >= 2 and back_visits[1] == 0, "setzt die Route rückwärts fort (%s)" % [back_visits])
	_clear()


# --- Hilferuf und Flucht -----------------------------------------------------

func test_hilferuf_holt_laufende_patrouille() -> void:
	var player := _player(Vector3(60, 0, 0))
	var patrol := _patrol([Vector3(0, 0, -10), Vector3(0, 0, 10)])
	var waited := 0.0
	while not patrol.get_ai().is_patrolling() and waited < 3.0:
		_tick(DT)
		waited += DT
	check(patrol.get_ai().is_patrolling(), "Patrouille läuft")
	check(EnemyAi.answers_help(_enemy(&"bandit", Vector3(100, 0, 0)), patrol, 12.0) == false,
			"zu weit weg: folgt nicht")
	var caller := _enemy(&"bandit", patrol.global_position + Vector3(8, 0, 0))
	caller.get_ai().refresh_activity()
	caller.get_combat().add_threat(player, 10.0)
	_tick(DT)
	var joined := caller.get_ai().call_for_help()
	check(patrol in joined, "laufende Patrouille folgt dem Hilferuf")
	check_equal(patrol.get_ai().state, EnemyAi.State.COMBAT, "Patrouille kämpft")
	check(patrol.get_ai().leash_center.distance_to(patrol.global_position) < 0.5, "Leine ab dem Ort des Rufs")
	_clear()


func test_flucht_auf_der_route() -> void:
	var player := _player(Vector3(0, 0, 58))
	var bandit := _patrol([Vector3.ZERO, Vector3(0, 0, 80)])
	bandit.global_position = Vector3(0, 0, 60)
	var ai := bandit.get_ai()
	bandit.get_combat().add_threat(player, 10.0)
	_tick(DT)
	var leash := bandit.get_ai_profile().leine
	var found := 0
	for i in 40:
		var point: Variant = ai.choose_flee_point()
		if point == null:
			continue
		found += 1
		if _flat(point, ai.leash_center) > leash - EnemyAi.FLEE_LEASH_MARGIN + 0.01:
			check(false, "Fluchtpunkt %s außerhalb der Leine ab Kampfbeginn" % point)
	check(found > 0, "Fluchtpunkte 60 m vom Erscheinungsort (%d von 40)" % found)
	_set_health(bandit, 10.0)
	_tick(DT)
	check_equal(ai.state, EnemyAi.State.FLEE, "flieht trotz Abstand zum Erscheinungsort")
	_tick(1.0)
	check_equal(ai.state, EnemyAi.State.FLEE, "kein Zurücklaufen während der Flucht")
	_clear()


# --- Ohne Route --------------------------------------------------------------

func test_ohne_route_unveraendert() -> void:
	var player := _player(Vector3(0, 0, 3))
	var bandit := _enemy(&"bandit", Vector3(5, 0, 5))
	bandit.rotation.y = 0.0
	bandit.get_ai().set_home(Transform3D(Basis(Vector3.UP, 1.0), Vector3(5, 0, 5)))
	var ai := bandit.get_ai()
	check(not ai.has_route(), "keine Route")
	check(ai.leash_center.is_equal_approx(ai.home), "Leine am Ausgangspunkt")
	check(ai.return_point().is_equal_approx(ai.home), "Rückweg zum Ausgangspunkt")
	ai.refresh_activity()
	bandit.get_combat().add_threat(player, 10.0)
	_tick(DT)
	check_equal(ai.state, EnemyAi.State.COMBAT, "Kampf")
	check(ai.leash_center.is_equal_approx(ai.home), "Leine bleibt am Ausgangspunkt")
	bandit.global_position = Vector3(5, 0, 5 + bandit.get_ai_profile().leine + 1.0)
	player.global_position = bandit.global_position + Vector3(0, 0, 2)
	_tick(DT)
	check_equal(ai.state, EnemyAi.State.RETURN, "Leine vom Ausgangspunkt")
	var waited := 0.0
	while ai.state == EnemyAi.State.RETURN and waited < 15.0:
		_tick(DT)
		waited += DT
	check_equal(ai.state, EnemyAi.State.IDLE, "zurück in Ruhe")
	check(_flat(bandit.global_position, Vector3(5, 0, 5)) <= EnemyAi.HOME_TOLERANCE, "am Ausgangspunkt")
	check_near(bandit.rotation.y, 1.0, 0.01, "Blickrichtung wie beim Erscheinen")
	# Stehender Gegner läuft in Ruhe nicht los (Profil „stehen“).
	player.global_position = Vector3(60, 0, 0)
	var before := bandit.global_position
	_tick(3.0)
	check(_flat(bandit.global_position, before) < 0.01, "steht still")
	_clear()
