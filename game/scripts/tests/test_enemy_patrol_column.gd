extends TestSuite
## Tests für die Patrouille als Kolonne (Ticket #148, 80d), ohne Netzwerk
## (die eigene Instanz ist der Host) und ohne NavMesh (gerade Linie). Die
## Zeit wird von Hand vorgespult (_tick: UnitCombat, EnemyAi und
## EnemyPatrol je Bild). Ein Spieler mit Stufe 20 hält die KI aktiv
## (ki_aktiv_radius), ist für die Gegner aber grau und wird nicht bemerkt.
## - Anführerwahl, Rollen, Folger ohne eigene Route
## - Abstände (patrouille_abstand) und Versatz (patrouille_versatz)
## - nur der Anführer pausiert, Wende am Routenende
## - Kampf: lösen, Rückkehr, hinten anhängen; Übergabe der Führung
## - Tod des Anführers, Respawn am ersten Wegpunkt hinten an
## - gemeinsamer_angriff = nein und Gegner ohne Route unverändert

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const ENEMY_SCENE := preload("res://scenes/units/enemy.tscn")
const DT := 1.0 / 30.0
## Spawngruppe mit Route und gemeinsamer_angriff = ja (Banditenlager).
const COLUMN_GROUP := &"banditenlager_patrouille"
## Spawngruppe mit gemeinsamer_angriff = nein.
const SINGLE_GROUP := &"banditenstrasse_bandit"

var _root: Node3D = null
var _counter := 0
## Kolonnen, die _tick mitlaufen lässt.
var _patrols: Array[EnemyPatrol] = []


func before_all() -> void:
	_root = Node3D.new()
	_root.name = "EnemyPatrolColumnTest"
	tree.root.add_child(_root)


func after_all() -> void:
	if _root != null:
		_root.free()


# --- Hilfen ------------------------------------------------------------------

func _player(at: Vector3, level := 20) -> PlayerCharacter:
	_counter += 1
	var player: PlayerCharacter = PLAYER_SCENE.instantiate()
	player.name = str(1480 + _counter)
	player.display_name = "Beobachter%d" % _counter
	player.race_id = &"human"
	player.class_id = &"warrior"
	var c := CharacterData.new()
	c.character_name = player.display_name
	c.race_id = &"human"
	c.class_id = &"warrior"
	c.level = level
	player.setup_from_info(NetPlayerInfo.from_character(1480 + _counter, c))
	player.position = at
	_root.add_child(player)
	return player


## Gegner mit Route an at (Wegpunkt start, Blick zum nächsten).
func _member(points: Array, at: Vector3, start := 0) -> Enemy:
	_counter += 1
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	enemy.name = "KolonnenGegner%d" % _counter
	enemy.enemy_id = &"bandit"
	enemy.level = 5
	enemy.position = at
	_root.add_child(enemy)
	enemy.ability_ids = PackedStringArray()
	var ai := enemy.get_ai()
	ai.set_seed(1480 + _counter)
	ai.set_home(enemy.global_transform)
	ai.set_route(PackedVector3Array(points), false, start)
	ai.refresh_activity()
	return enemy


## Kolonne aus count Gegnern am ersten Wegpunkt (seitlich versetzt, wie
## beim Erscheinen). Gibt [EnemyPatrol, Mitglieder] zurück.
func _column(points: Array, count := 3) -> Array:
	var patrol := EnemyPatrol.new()
	var members: Array[Enemy] = []
	for i in count:
		var side := [0.0, 0.5, -0.5, 0.9, -0.9][i % 5] as float
		var enemy := _member(points, points[0] + Vector3(side, 0, 0))
		patrol.add_member(enemy)
		members.append(enemy)
	_patrols.append(patrol)
	patrol.step(DT)
	return [patrol, members]


## Spawnbereich mit Route an at.
func _area(at: Vector3, points: Array, group := COLUMN_GROUP) -> EnemySpawnArea:
	var area := EnemySpawnArea.new()
	area.name = "Kolonne%d" % _counter
	area.spawn_group = group
	area.radius = 4.0
	area.position = at
	if not points.is_empty():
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


func _manager() -> EnemySpawnManager:
	var units := Node3D.new()
	units.name = "Units"
	_root.add_child(units)
	var manager := EnemySpawnManager.new()
	_root.add_child(manager)
	manager.setup(units)
	manager.set_seed(148)
	manager.start()
	return manager


func _clear() -> void:
	_patrols.clear()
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
		for patrol in _patrols:
			patrol.step(DT)
		elapsed += DT


## Vorspulen, bis condition wahr ist (höchstens limit Sekunden). Gibt
## zurück, ob sie eintrat.
func _tick_until(condition: Callable, limit: float) -> bool:
	var elapsed := 0.0
	while elapsed < limit:
		if condition.call():
			return true
		_tick(DT)
		elapsed += DT
	return condition.call()


func _kill(enemy: Enemy) -> void:
	enemy.get_stats().set_health(0.0)
	enemy.get_combat().check_death()


## Gegner zurück in Ruhe bringen: Rückkehr zum nächsten Wegpunkt abwarten.
func _return_to_rest(enemy: Enemy) -> bool:
	enemy.get_ai().start_return()
	return _tick_until(func() -> bool: return enemy.get_ai().state == EnemyAi.State.IDLE, 20.0)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- Anführer und Formation --------------------------------------------------

func test_anfuehrerwahl() -> void:
	_player(Vector3(60, 0, 0))
	var parts := _column([Vector3.ZERO, Vector3(0, 0, 30)])
	var patrol: EnemyPatrol = parts[0]
	var members: Array[Enemy] = parts[1]
	check(patrol.get_leader() == members[0], "Anführer ist das erste Mitglied")
	check_equal(patrol.get_column().size(), 3, "drei in der Kolonne")
	for k in 3:
		check_equal(members[k].get_ai().column_role, k, "Rolle von Mitglied %d" % k)
	check(not members[0].get_ai().is_following(), "Anführer folgt niemandem")
	check(members[1].get_ai().is_following() and members[2].get_ai().is_following(), "die anderen folgen")
	# Folger laufen keine eigene Route und pausieren nicht.
	var ok := _tick_until(func() -> bool: return members[0].get_ai().is_patrolling(), 3.0)
	check(ok, "Anführer läuft die Route")
	for i in 90:
		_tick(DT)
		for k in [1, 2]:
			if members[k].get_ai().is_patrolling():
				check(false, "Folger %d läuft eine eigene Route" % k)
				_clear()
				return
	_clear()


func test_abstand_und_versatz() -> void:
	_player(Vector3(60, 0, 0))
	var parts := _column([Vector3.ZERO, Vector3(0, 0, 20)])
	var patrol: EnemyPatrol = parts[0]
	var members: Array[Enemy] = parts[1]
	var leader := members[0]
	var spacing := Data.konstante(&"patrouille_abstand", 0.0)
	var offset := Data.konstante(&"patrouille_versatz", 0.0)
	check_near(spacing, 1.5, 0.001, "patrouille_abstand 1,5")
	check_near(offset, 1.0, 0.001, "patrouille_versatz 1,0")
	check_near(Data.konstante(&"patrouille_aufholfaktor", 0.0), 1.2, 0.001, "patrouille_aufholfaktor 1,2")
	# Unterwegs: Folger hinter dem Anführer, nicht weiter als Platz + Aufholgrenze.
	_tick_until(func() -> bool: return leader.global_position.z > 8.0, 10.0)
	for k in [1, 2]:
		var follower := members[k]
		check(follower.global_position.z < leader.global_position.z - 0.5, "Folger %d hinter dem Anführer" % k)
		var slot: Variant = follower.get_ai().get_follow_target()
		check(slot != null and _flat(follower.global_position, slot) <= EnemyAi.FOLLOW_CATCH_UP + 0.3,
				"Folger %d nahe seinem Platz unterwegs" % k)
	# Am Wegpunkt 1 eine lange Pause: Die Folger schließen zu ihren Plätzen auf.
	var arrived := _tick_until(func() -> bool:
		return leader.get_ai().route_index == 1 and not leader.get_ai().is_moving(), 15.0)
	check(arrived, "Anführer am Wegpunkt 1")
	leader.get_ai()._wander_wait = 4.0
	_tick(3.0)
	var head := leader.global_position
	# Laufrichtung +Z: links ist −X (Folger 1), rechts +X (Folger 2).
	check_near(members[1].global_position.z, head.z - spacing, 0.6, "Folger 1: 1,5 m hinter dem Anführer")
	check_near(members[1].global_position.x, head.x - offset, 0.6, "Folger 1: 1 m links")
	check_near(members[2].global_position.z, head.z - 2.0 * spacing, 0.6, "Folger 2: 3 m hinter dem Anführer")
	check_near(members[2].global_position.x, head.x + offset, 0.6, "Folger 2: 1 m rechts")
	# Spur: Punkte im Abstand von etwa TRAIL_STEP.
	var trail := patrol.get_trail()
	check(trail.size() >= 10, "Spur aufgezeichnet (%d Punkte)" % trail.size())
	_clear()


func test_platz_auf_dem_navmesh() -> void:
	var trail_point := Vector3(0, 0, 10)
	var offset_point := Vector3(-1, 0, 10)
	# Ohne Verschiebung: versetzter Platz.
	var same := func(p: Vector3) -> Vector3: return p
	check(EnemyPatrol.formation_point(trail_point, offset_point, same).is_equal_approx(offset_point),
			"versetzter Platz auf dem NavMesh")
	# Das NavMesh schiebt den versetzten Punkt weit weg (z. B. hinter eine
	# Mauer): Spurpunkt ohne Versatz.
	var wall := func(p: Vector3) -> Vector3: return p + Vector3(-3, 0, 0) if p.x < -0.5 else p
	check(EnemyPatrol.formation_point(trail_point, offset_point, wall).is_equal_approx(trail_point),
			"zu weit weg: Spurpunkt ohne Versatz")


func test_nur_der_anfuehrer_pausiert() -> void:
	_player(Vector3(60, 0, 0))
	var parts := _column([Vector3.ZERO, Vector3(0, 0, 8)])
	var members: Array[Enemy] = parts[1]
	var leader := members[0]
	var arrived := _tick_until(func() -> bool:
		return leader.get_ai().route_index == 1 and not leader.get_ai().is_moving(), 10.0)
	check(arrived, "Anführer am Wegpunkt 1")
	leader.get_ai()._wander_wait = 3.0
	_tick(2.0)
	check(not leader.get_ai().is_moving(), "Anführer pausiert")
	for k in [1, 2]:
		check(not members[k].get_ai().is_moving(), "Folger %d steht während der Pause" % k)
		check_equal(members[k].get_ai().route_index, 1, "Folger %d kennt den Wegpunkt des Anführers" % k)
	# Pause vorbei: Anführer läuft, Folger ohne eigene Pause hinterher.
	_tick(1.5)
	check(leader.get_ai().is_patrolling(), "Anführer läuft weiter")
	var followed := _tick_until(func() -> bool: return members[1].get_ai().is_moving(), 2.0)
	check(followed, "Folger läuft ohne eigene Pause los")
	_clear()


func test_wende() -> void:
	_player(Vector3(60, 0, 0))
	var parts := _column([Vector3.ZERO, Vector3(0, 0, 10)])
	var members: Array[Enemy] = parts[1]
	var leader := members[0]
	var turned := _tick_until(func() -> bool:
		return leader.get_ai().route_dir == -1 and leader.get_ai().is_patrolling() \
				and leader.global_position.z < 4.0, 20.0)
	check(turned, "Anführer kehrt am Ende um und läuft zurück")
	_tick(1.0)
	for k in [1, 2]:
		check(members[k].global_position.z > leader.global_position.z + 0.5,
				"Folger %d nach der Wende hinter dem Anführer (z %.1f / %.1f)" % [k,
				members[k].global_position.z, leader.global_position.z])
		check_equal(members[k].get_ai().route_dir, -1, "Folger %d kennt die neue Richtung" % k)
	_clear()


# --- Kampf, Tod, Respawn -----------------------------------------------------

func test_kampf_und_wiedereinreihen() -> void:
	var player := _player(Vector3(60, 0, 0))
	var parts := _column([Vector3.ZERO, Vector3(0, 0, 30)])
	var patrol: EnemyPatrol = parts[0]
	var members: Array[Enemy] = parts[1]
	var a := members[0]
	var b := members[1]
	var c := members[2]
	_tick(4.0)
	# Folger b kämpft: löst sich, c rückt auf.
	b.get_combat().add_threat(player, 10.0)
	_tick(DT * 2.0)
	check_equal(b.get_ai().state, EnemyAi.State.COMBAT, "Folger kämpft")
	check(b not in patrol.get_column(), "Kämpfender gehört nicht zur Kolonne")
	check_equal(b.get_ai().column_role, -1, "Kämpfender ohne Rolle")
	check_equal(c.get_ai().column_role, 1, "der Nächste rückt auf")
	check(patrol.get_leader() == a, "Anführer bleibt")
	# Rückkehr zum nächsten Wegpunkt, dann hinten an.
	check(_return_to_rest(b), "Folger wieder in Ruhe")
	_tick(DT)
	check_equal(patrol.get_column(), [a, c, b] as Array[Enemy], "hängt sich hinten an")
	check_equal(b.get_ai().column_role, 2, "jetzt Folger 2")
	check(b.get_ai().is_following(), "folgt wieder")
	# Anführer kämpft: der Nächste übernimmt Wegpunkt und Richtung.
	var index := a.get_ai().route_index
	var dir := a.get_ai().route_dir
	a.get_combat().add_threat(player, 10.0)
	_tick(DT * 2.0)
	check(patrol.get_leader() == c, "c führt, solange a kämpft")
	check_equal(c.get_ai().route_index, index, "übernimmt den Wegpunkt")
	check_equal(c.get_ai().route_dir, dir, "übernimmt die Richtung")
	check(not c.get_ai().is_following(), "der neue Anführer folgt niemandem")
	check(_tick_until(func() -> bool: return c.get_ai().is_patrolling(), 1.0), "läuft ohne Pause weiter")
	check(_return_to_rest(a), "a wieder in Ruhe")
	_tick(DT)
	check(patrol.get_leader() == c, "a nimmt die Führung nicht zurück")
	check_equal(patrol.get_column(), [c, b, a] as Array[Enemy], "a hängt sich hinten an")
	_clear()


func test_alle_kaempfen() -> void:
	# Nah genug, dass niemand wegen der Leine von selbst zurückläuft.
	var player := _player(Vector3(6, 0, 6))
	var parts := _column([Vector3.ZERO, Vector3(0, 0, 30), Vector3(0, 0, 60)])
	var patrol: EnemyPatrol = parts[0]
	var members: Array[Enemy] = parts[1]
	_tick(3.0)
	for enemy in members:
		enemy.get_combat().add_threat(player, 10.0)
	_tick(DT * 2.0)
	check(patrol.get_leader() == null, "niemand ruht: kein Anführer")
	check(patrol.get_column().is_empty(), "Kolonne leer")
	# c kehrt zuerst zurück und führt in seiner bisherigen Richtung.
	var c := members[2]
	c.global_position = Vector3(3, 0, 28)
	c.get_ai().route_dir = -1
	check(_return_to_rest(c), "c wieder in Ruhe")
	_tick(DT)
	check(patrol.get_leader() == c, "der Erste, der wieder ruht, führt")
	check_equal(c.get_ai().route_index, 1, "am nächsten Wegpunkt")
	check_equal(c.get_ai().route_dir, -1, "in seiner bisherigen Richtung")
	check(_return_to_rest(members[0]), "a wieder in Ruhe")
	_tick(DT)
	check_equal(patrol.get_column(), [c, members[0]] as Array[Enemy], "a hängt sich an")
	_clear()


func test_tod_des_anfuehrers() -> void:
	_player(Vector3(60, 0, 0))
	var parts := _column([Vector3.ZERO, Vector3(0, 0, 30)])
	var patrol: EnemyPatrol = parts[0]
	var members: Array[Enemy] = parts[1]
	_tick(4.0)
	var index := members[0].get_ai().route_index
	var dir := members[0].get_ai().route_dir
	_kill(members[0])
	_tick(DT * 2.0)
	check(patrol.get_leader() == members[1], "der Nächste führt")
	check_equal(patrol.get_members().size(), 2, "Tote fallen heraus")
	check_equal(members[1].get_ai().route_index, index, "übernimmt den Wegpunkt")
	check_equal(members[1].get_ai().route_dir, dir, "übernimmt die Richtung")
	check_equal(members[2].get_ai().column_role, 1, "der Letzte rückt auf")
	var before := members[1].global_position
	_tick(2.0)
	check(members[1].global_position.z > before.z + 2.0, "die Kolonne läuft weiter")
	check(members[2].global_position.z < members[1].global_position.z, "Folger hinter dem neuen Anführer")
	_clear()


func test_erscheinen_und_respawn_hinten() -> void:
	var area := _area(Vector3(0, 0, 0), [Vector3(0, 0, 20), Vector3(0, 0, -20)])
	check(area.is_column(), "Route und gemeinsamer_angriff: Kolonne")
	var manager := _manager()
	var patrol := manager.get_patrol(area)
	check(patrol != null, "Manager legt die Kolonne an")
	if patrol == null:
		_clear()
		return
	var slots := manager.get_slots().filter(func(s: EnemySpawnManager.Slot) -> bool:
		return s.area == area and not s.rare_timer)
	check_equal(slots.size(), 3, "drei Plätze (anzahl 3)")
	var start := area.get_route_positions()[0]
	for slot: EnemySpawnManager.Slot in slots:
		var enemy := slot.get_enemy()
		check(enemy != null and _flat(enemy.global_position, start) <= EnemySpawnArea.COLUMN_SPAWN_SPREAD + 0.01,
				"Platz %d erscheint am ersten Wegpunkt" % slot.index)
		check(enemy != null and enemy.get_ai().route_index == 0, "Platz %d beginnt bei Wegpunkt 0" % slot.index)
	manager.step_patrols(DT)
	var leader := patrol.get_leader()
	check(leader == (slots[0] as EnemySpawnManager.Slot).get_enemy(), "Platz 0 führt")
	# Anführer stirbt, Respawn erscheint am ersten Wegpunkt und hängt sich hinten an.
	_kill(leader)
	manager.step_patrols(DT)
	check(patrol.get_leader() == (slots[1] as EnemySpawnManager.Slot).get_enemy(), "Platz 1 führt nach dem Tod")
	manager.advance(float(area.get_group_row().get_value("respawn_s", 300.0)) + 1.0)
	var again := (slots[0] as EnemySpawnManager.Slot).get_enemy()
	check(again != null and again != leader, "Platz 0 wieder besetzt")
	if again != null:
		manager.step_patrols(DT)
		check(_flat(again.global_position, start) <= EnemySpawnArea.COLUMN_SPAWN_SPREAD + 0.01, "Respawn am ersten Wegpunkt")
		var column := patrol.get_column()
		check(column.size() == 3 and column[2] == again, "Respawn hängt sich hinten an")
		check_equal(again.get_ai().column_role, 2, "Respawn ist Folger 2")
		check(patrol.get_leader() != again, "Respawn führt nicht")
	# Allein: Ein Respawn führt.
	for enemy in patrol.get_members():
		_kill(enemy)
	manager.step_patrols(DT)
	check(patrol.get_leader() == null, "alle tot: kein Anführer")
	manager.advance(float(area.get_group_row().get_value("respawn_s", 300.0)) + 1.0)
	manager.step_patrols(DT)
	check(patrol.get_leader() != null and patrol.get_leader().get_ai().route_index == 0,
			"der erste Respawn führt ab Wegpunkt 0")
	_clear()


# --- Ohne Kolonne ------------------------------------------------------------

func test_gemeinsamer_angriff_nein() -> void:
	_player(Vector3(60, 0, 0))
	check(not bool(Data.spawngruppe(SINGLE_GROUP).get_value("gemeinsamer_angriff", true)),
			"%s hat gemeinsamer_angriff = nein" % SINGLE_GROUP)
	var area := _area(Vector3(30, 0, 0), [Vector3(0, 0, 10), Vector3(0, 0, -10), Vector3(5, 0, -10)], SINGLE_GROUP)
	check(area.has_route() and not area.is_column(), "Route ohne gemeinsamen Angriff: keine Kolonne")
	var rng := RandomNumberGenerator.new()
	for i in 3:
		check(area.get_spawn_point(i, rng).origin.is_equal_approx(area.get_route_positions()[i]),
				"Platz %d an Wegpunkt %d wie in 80b" % [i, i])
	var manager := _manager()
	check(manager.get_patrol(area) == null, "keine EnemyPatrol")
	var enemy: Enemy = null
	for slot in manager.get_slots():
		if slot.area == area:
			enemy = slot.get_enemy()
	check(enemy != null, "Gegner erschienen")
	if enemy != null:
		enemy.get_ai().refresh_activity()
		check(not enemy.get_ai().is_following() and enemy.get_ai().column_role == -1, "läuft einzeln")
		check(_tick_until(func() -> bool: return enemy.get_ai().is_patrolling(), 3.0), "läuft seine Route")
	_clear()


func test_ohne_route_unveraendert() -> void:
	var area := _area(Vector3(-30, 0, 0), [])
	check(not area.has_route() and not area.is_column(), "ohne Route keine Kolonne")
	var manager := _manager()
	check(manager.get_patrol(area) == null, "keine EnemyPatrol ohne Route")
	for slot in manager.get_slots():
		if slot.area == area and slot.get_enemy() != null:
			var ai := slot.get_enemy().get_ai()
			check(not ai.has_route() and not ai.is_following() and ai.column_role == -1,
					"Platz %d: kein Patrouillengegner" % slot.index)
			check(_flat(slot.get_enemy().global_position, area.global_position) <= area.radius + 0.01,
					"Platz %d im Radius" % slot.index)
	_clear()
