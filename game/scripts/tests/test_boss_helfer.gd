extends TestSuite
## Tests für Phase 2 des Banditenhauptmanns (Ticket #95): Helfer und
## Rundumschlag. Ohne Netzwerk (die eigene Instanz ist der Host) und ohne
## NavMesh; die Zeit wird von Hand vorgespult wie in test_boss_encounter.gd.
## Fester Zufall für Treffer und Schaden (Combat._random).
## - Daten: gegner_helfer_rufen (SummonEffect bandit, 2, −2, 3 m),
##   gegner_rundumschlag (Kreis 7 m, 2 s, 18 s, 2 × Waffe, nicht
##   unterbrechbar), Phase 2 (beim_start, Priorität 5, phasenzeit_min 20),
##   Konstante boss_beim_start_wiederholung_s
## - Ring der Plätze (erster in Blickrichtung, gleichmäßig verteilt)
## - Phase 2 ruft 2 Banditen der Stufe Boss − 2, die sofort die Spieler auf
##   der Liste des Bosses angreifen (Ausgangspunkt und Raum des Bosses)
## - Takt: Rundumschlag alle 20 s (Kreis-Warnfläche, 7 m), Hieb alle 12 s
## - Aufräumen: Wipe (Beginn des Zurücklaufens), Tod des Bosses, Leine des
##   Helfers, jeweils ohne died (also ohne Beute und Erfahrung); getötete
##   Helfer sterben normal und bleiben als Leiche liegen; nach dem Wipe ruft
##   Phase 2 erneut
## - beim_start während eines Zaubers (Abbruch ohne Abklingzeit), Wiederholung
##   bei CANNOT_ACT, Verwerfen nach der Frist
## - Datenprüfung der SummonEffect (Fehlerfälle, echte Daten fehlerfrei)
## - Overlay-Zeile „Helfer: n“, Entwickler-Aktion „Leben auf 51 %“

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const ENEMY_SCENE := preload("res://scenes/units/enemy.tscn")
const DT := 1.0 / 30.0
const BOSS := &"banditenhauptmann"
const PROFILE := &"boss_hauptmann"
const HIEB := &"gegner_wuchtiger_hieb"
const RUNDUM := &"gegner_rundumschlag"
const RUFEN := &"gegner_helfer_rufen"
const KNOCKDOWN: AuraData = preload("res://data/auras/gegner_umgeworfen.tres")

var _root: Node3D = null
var _effects: Node3D = null
var _manager: EnemySpawnManager = null
var _counter := 0


func before_all() -> void:
	_root = Node3D.new()
	_root.name = "BossHelferTest"
	tree.root.add_child(_root)
	_effects = Node3D.new()
	_effects.name = "Effects"
	_effects.add_to_group(GroundArea.CONTAINER_GROUP)
	_root.add_child(_effects)
	_manager = EnemySpawnManager.new()
	tree.root.add_child(_manager)
	_manager.setup(_root)
	Combat._random = RandomNumberGenerator.new()
	Combat._random.seed = 95


func after_all() -> void:
	Combat._random = null
	if _manager != null:
		_manager.free()
	if _root != null:
		_root.free()


# --- Hilfen ------------------------------------------------------------------

func _player(at: Vector3, level := 10) -> PlayerCharacter:
	_counter += 1
	var player: PlayerCharacter = PLAYER_SCENE.instantiate()
	player.name = str(9500 + _counter)
	player.display_name = "Helfer%d" % _counter
	player.race_id = &"human"
	player.class_id = &"warrior"
	var c := CharacterData.new()
	c.character_name = player.display_name
	c.race_id = &"human"
	c.class_id = &"warrior"
	c.level = level
	player.setup_from_info(NetPlayerInfo.from_character(9500 + _counter, c))
	player.position = at
	_root.add_child(player)
	return player


## Hauptmann (Stufe 10) am Ursprung, Blick nach −Z.
func _boss(at := Vector3.ZERO) -> Enemy:
	_counter += 1
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	enemy.name = "Hauptmann%d" % _counter
	enemy.enemy_id = BOSS
	enemy.level = 10
	enemy.position = at
	_root.add_child(enemy)
	var ai := enemy.get_ai()
	ai.set_seed(95 + _counter)
	ai.set_home(enemy.global_transform)
	return enemy


func _clear() -> void:
	for child in _root.get_children():
		if child != _effects:
			child.free()
	for child in _effects.get_children():
		child.free()


func _engage(enemy: Enemy, players: Array) -> void:
	enemy.get_ai().refresh_activity()
	var attackers: Array[Unit] = []
	for player: Unit in players:
		enemy.get_combat().add_threat(player, 1.0)
		attackers.append(player)
	enemy.get_ai().join_fight(attackers)
	enemy.get_combat()._process(DT)


## Zeit vorspulen (wie test_boss_encounter.gd).
func _tick(seconds: float, on_step := Callable()) -> void:
	var elapsed := 0.0
	while elapsed < seconds - 0.0001:
		for unit in Unit.all_units(tree):
			_shift(unit, DT)
		for node in _effects.get_children():
			if node is WarningArea:
				(node as WarningArea).start -= DT
				(node as WarningArea).end -= DT
		for unit in Unit.all_units(tree):
			if unit.get_caster_node() != null:
				unit.get_caster_node()._host_process()
			if unit.get_combat() != null:
				unit.get_combat()._process(DT)
		for unit in Unit.all_units(tree):
			if unit is Enemy and (unit as Enemy).get_ai() != null:
				(unit as Enemy).get_ai().step(DT)
		elapsed += DT
		if on_step.is_valid():
			on_step.call(elapsed)


func _shift(unit: Unit, dt: float) -> void:
	var caster := unit.get_caster_node()
	if caster != null:
		caster._gcd = [float(caster._gcd[0]) - dt, float(caster._gcd[1]) - dt]
		for key: String in caster._cooldowns:
			var window: Array = caster._cooldowns[key]
			caster._cooldowns[key] = [float(window[0]) - dt, float(window[1]) - dt]
		caster._main_at -= dt
		caster._off_at -= dt
		caster._ranged_at -= dt
		if not caster._cast.is_empty():
			for key: String in ["start", "end", "next_tick"]:
				caster._cast[key] = float(caster._cast[key]) - dt
	var combat := unit.get_combat()
	if combat != null:
		if combat._combat_until >= 0.0:
			combat._combat_until -= dt
		for inst in combat._auras:
			if inst.expires_at >= 0.0:
				inst.expires_at -= dt
			if inst.next_tick >= 0.0:
				inst.next_tick -= dt


func _areas() -> Array[WarningArea]:
	var result: Array[WarningArea] = []
	for node in _effects.get_children():
		if node is WarningArea and not node.is_queued_for_deletion():
			result.append(node)
	return result


func _casting_id(enemy: Enemy) -> StringName:
	var info := enemy.get_caster_node().get_cast_info()
	return (info["ability"] as AbilityData).id if not info.is_empty() else &""


func _set_health_percent(enemy: Enemy, percent: float) -> void:
	var stats := enemy.get_stats()
	stats.set_health(stats.max_health * percent / 100.0)


func _refill(players: Array) -> void:
	for player: Unit in players:
		if is_instance_valid(player) and not player.is_dead():
			player.get_stats().refill()


## Gültige Helfer, die noch nicht entfernt werden (lebend oder tot).
func _helpers(boss: Enemy) -> Array[Enemy]:
	return boss.get_boss().get_helpers()


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- Daten -------------------------------------------------------------------

func test_daten_helfer_und_rundumschlag() -> void:
	check(Data.is_valid(), "Datentabellen gültig")
	var rufen := GameData.get_ability(RUFEN)
	check(rufen != null, "gegner_helfer_rufen vorhanden")
	if rufen == null:
		return
	check(rufen.ignores_gcd and rufen.dev_only, "ohne globalen Cooldown, nur für Entwickler sichtbar")
	check_near(rufen.get_cast_time(), 0.0, 0.001, "Sofortfähigkeit")
	var summons := EnemyDataCheck.summon_effects(rufen)
	check_equal(summons.size(), 1, "ein SummonEffect")
	if summons.size() == 1:
		var effect := summons[0]
		check_equal(effect.enemy_id, &"bandit", "ruft Banditen")
		check_equal(effect.count, 2, "zwei Stück")
		check_equal(effect.level_offset, -2, "Stufe Boss − 2")
		check_near(effect.abstand, 3.0, 0.001, "3 m Abstand")
		check_equal(effect.target_mode, EffectData.TargetMode.SELF, "Zielmodus SELF")
	var rundum := GameData.get_ability(RUNDUM)
	check(rundum != null and rundum.warning != null, "Rundumschlag mit Warnfläche")
	if rundum == null:
		return
	check(not rundum.interruptible, "nicht unterbrechbar")
	check_near(rundum.get_cast_time(), 2.0, 0.001, "zauberzeit 2 s")
	check_near(rundum.get_cooldown(), 18.0, 0.001, "abklingzeit 18 s")
	check_near(rundum.get_cast_time() + rundum.get_cooldown(), 20.0, 0.001, "Takt 20 s")
	var shape := rundum.get_warning_shape(null)
	check_equal(int(shape.get("shape", -1)), WarningData.Shape.CIRCLE, "Kreis")
	check_near(float(shape.get("radius", 0.0)), 7.0, 0.001, "7 m")
	check(WarningData.validate(rundum, Data.faehigkeitswerte(RUNDUM)).is_empty(), "Warnfläche gültig")
	check_near(float(Data.faehigkeitswerte(RUNDUM).get_value("faktor", 0.0)), 2.0, 0.001, "2 × Waffe")
	var phase := AiProfileData.get_profile(PROFILE).phasen[1]
	check_equal(phase.beim_start, [RUFEN] as Array[StringName], "Phase 2 ruft beim Start Helfer")
	var found := false
	for use in phase.einsatz:
		if use.faehigkeit == RUNDUM:
			found = true
			check_equal(use.prioritaet, 5, "Rundumschlag Priorität 5")
			check_equal(use.bedingungen, "phasenzeit_min:20", "erster Rundumschlag nach 20 s")
	check(found, "Rundumschlag in der Liste der Phase 2")
	for use in AiProfileData.get_profile(PROFILE).phasen[0].einsatz:
		check(use.faehigkeit != RUNDUM, "Phase 1 ohne Rundumschlag")
	check(AiProfileData.get_profile(PROFILE).phasen[0].beim_start.is_empty(), "Phase 1 ohne beim_start")
	check_near(Data.konstante(&"boss_beim_start_wiederholung_s", -1.0), 5.0, 0.001, "Wiederholung 5 s")


func test_ring_der_plaetze() -> void:
	var places := SummonEffect.placements(Transform3D(Basis.IDENTITY, Vector3(1, 0, 1)), 2, 3.0)
	check_equal(places.size(), 2, "zwei Plätze")
	check(places[0].origin.distance_to(Vector3(1, 0, -2)) < 0.01, "erster in Blickrichtung (−Z) (%s)" % places[0].origin)
	check(places[1].origin.distance_to(Vector3(1, 0, 4)) < 0.01, "zweiter gegenüber (%s)" % places[1].origin)
	places = SummonEffect.placements(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO), 4, 2.0)
	check(places[0].origin.distance_to(Vector3(-2, 0, 0)) < 0.01, "gedreht: erster in Blickrichtung (%s)" % places[0].origin)
	for place in places:
		check_near(place.origin.length(), 2.0, 0.001, "Abstand 2 m")
	check(places[1].origin.distance_to(places[3].origin) > 3.99, "gleichmäßig verteilt")


# --- Helfer ------------------------------------------------------------------

func test_phase_2_ruft_zwei_banditen() -> void:
	var boss := _boss()
	var a := _player(Vector3(0, 0, -2))
	var b := _player(Vector3(1, 0, -2))
	var outsider := _player(Vector3(15, 0, 0))
	_engage(boss, [a, b])
	_tick(0.5)
	check(_helpers(boss).is_empty(), "Phase 1: keine Helfer")
	_set_health_percent(boss, 49.0)
	_tick(DT)
	var encounter := boss.get_boss()
	check_equal(encounter.phase, 1, "Phase 2")
	var helpers := _helpers(boss)
	check_equal(helpers.size(), 2, "zwei Helfer")
	check_equal(encounter.get_helper_count(), 2, "get_helper_count")
	for helper in helpers:
		check_equal(helper.enemy_id, &"bandit", "Bandit")
		check_equal(helper.get_level(), 8, "Stufe Boss − 2")
		check(helper.get_parent() == _root, "unter %Units (UnitSpawner überträgt ihn)")
		check(helper.get_node_or_null(^"ServerSync") is MultiplayerSynchronizer, "ServerSync wie jeder Gegner")
		check_near(_flat(helper.global_position, boss.global_position), 3.0, 0.3,
				"3 m vom Boss (%.2f m)" % _flat(helper.global_position, boss.global_position))
		check_equal(helper.get_ai().state, EnemyAi.State.COMBAT, "greift sofort an")
		check(helper.get_combat().is_on_threat_list(a) and helper.get_combat().is_on_threat_list(b),
				"beide Spieler des Bosses auf der Liste")
		check(not helper.get_combat().is_on_threat_list(outsider), "fremder Spieler nicht")
		check(_flat(helper.get_ai().home, boss.get_ai().home) < 0.01, "Ausgangspunkt des Bosses")
		check_equal(helper.get_ai().group_id, boss.get_ai().group_id, "Gruppe des Bosses")
		check(not helper.is_boss_encounter(), "Helfer ohne Phasen")
	check(EnemyAiOverlay.describe_boss(boss).has("Helfer: 2"), "Overlay: %s" % str(EnemyAiOverlay.describe_boss(boss)))
	# Weiter in Phase 2: kein zweites Rufen.
	_tick(3.0, func(_e: float) -> void: _refill([a, b]))
	check_equal(_helpers(boss).size(), 2, "beim_start nur einmal")
	_clear()


func test_rundumschlag_alle_20_s_hieb_alle_12_s() -> void:
	var boss := _boss()
	var tank := _player(Vector3(0, 0, -2))
	var inside := _player(Vector3(0, 0, 6.0))
	var outside := _player(Vector3(0, 0, 9.5))
	_engage(boss, [tank])
	_set_health_percent(boss, 49.0)
	_tick(DT)
	check_equal(boss.get_boss().phase, 1, "Phase 2")
	# Ohne Helfer: Ihre Schläge würden den Zufall der Treffer verschieben.
	check_equal(boss.get_boss().clear_helpers(), 2, "zwei Helfer entfernt")
	var starts := {HIEB: [], RUNDUM: []}
	var shapes: Array[int] = []
	var was := [&""]
	var hits := {"inside": 0.0, "outside": 0.0}
	var before := {}
	_tick(42.0, func(elapsed: float) -> void:
		var current := _casting_id(boss)
		if current != was[0]:
			if was[0] == RUNDUM:
				hits["inside"] += float(before["inside"]) - inside.get_stats().health
				hits["outside"] += float(before["outside"]) - outside.get_stats().health
			if starts.has(current):
				(starts[current] as Array).append(elapsed)
			if current == RUNDUM:
				var areas := _areas()
				shapes.append(areas[0].shape if not areas.is_empty() else -1)
				_refill([inside, outside])
				before["inside"] = inside.get_stats().health
				before["outside"] = outside.get_stats().health
				# Fester Zufall ab Zauberbeginn (siehe test_boss_encounter.gd).
				Combat._random.seed = 95 + shapes.size()
		was[0] = current
		if int(elapsed / DT) % 15 == 0:
			_refill([tank]))
	var rundum: Array = starts[RUNDUM]
	var hieb: Array = starts[HIEB]
	check_equal(rundum.size(), 2, "in 42 s zweimal Rundumschlag (%s)" % str(rundum))
	if rundum.size() >= 2:
		check(float(rundum[0]) >= 20.0 - 0.001 and float(rundum[0]) < 20.5, "erster nach 20 s (%.2f)" % rundum[0])
		check_near(float(rundum[1]) - float(rundum[0]), 20.0, 0.4, "alle 20 s (%.2f)" % (float(rundum[1]) - float(rundum[0])))
	check_equal(hieb.size(), 3, "dreimal Hieb (%s)" % str(hieb))
	if hieb.size() >= 3:
		check_near(float(hieb[1]) - float(hieb[0]), 12.0, 0.4, "Hieb alle 12 s (%.2f)" % (float(hieb[1]) - float(hieb[0])))
		check_near(float(hieb[2]) - float(hieb[1]), 12.0, 0.4, "Hieb alle 12 s (%.2f)" % (float(hieb[2]) - float(hieb[1])))
	check_equal(shapes, [WarningData.Shape.CIRCLE, WarningData.Shape.CIRCLE] as Array[int], "Kreis-Warnfläche")
	check(float(hits["inside"]) > 0.0, "innerhalb 7 m getroffen (%d)" % int(hits["inside"]))
	check_equal(float(hits["outside"]), 0.0, "außerhalb 7 m nicht getroffen")
	_clear()


func test_wipe_entfernt_helfer_ohne_beute_und_ruft_neu() -> void:
	var boss := _boss()
	var ai := boss.get_ai()
	var a := _player(Vector3(0, 0, -2))
	var b := _player(Vector3(1, 0, -2))
	_engage(boss, [a, b])
	_set_health_percent(boss, 49.0)
	_tick(DT)
	var helpers := _helpers(boss)
	check_equal(helpers.size(), 2, "zwei Helfer")
	if helpers.size() < 2:
		_clear()
		return
	# Ein Helfer wird getötet: stirbt normal (died mit Töter: Beute und Erfahrung).
	var deaths := {}
	for helper in helpers:
		helper.died.connect(func(killer: Unit) -> void: deaths[helper] = killer)
	var victim := helpers[0]
	var survivor := helpers[1]
	Combat.deal_damage(a, victim, victim.get_stats().health + 1000.0, &"physisch")
	victim.get_combat().check_death()
	check(victim.is_dead(), "Helfer getötet")
	check(deaths.get(victim, null) == a, "died mit Töter (Beute und Erfahrung wie ein Bandit)")
	check_equal(boss.get_boss().get_helper_count(), 1, "noch ein lebender Helfer")
	# Wipe: A stirbt, B verlässt den Raum.
	boss.global_position = Vector3(0, 0, -10)
	a.get_stats().set_health(0.0)
	a.get_combat().check_death()
	b.global_position = Vector3(0, 0, 35)
	for i in 20:
		_tick(DT)
		if ai.state == EnemyAi.State.RETURN:
			break
	check_equal(ai.state, EnemyAi.State.RETURN, "Zurücklaufen")
	check(not is_instance_valid(survivor) or survivor.is_queued_for_deletion(),
			"lebender Helfer sofort beim Zurücklaufen entfernt")
	check(not deaths.has(survivor), "ohne died (keine Beute, keine Erfahrung)")
	check(is_instance_valid(victim) and not victim.is_queued_for_deletion(), "Leiche des getöteten Helfers bleibt")
	check_equal(boss.get_boss().get_helper_count(), 0, "keine Helfer mehr")
	_tick(4.0)
	check_equal(ai.state, EnemyAi.State.IDLE, "zurückgesetzt")
	check_equal(boss.get_boss().phase, 0, "Phase 1")
	# Neuer Kampf: Phase 2 ruft erneut.
	b.global_position = Vector3(0, 0, -2)
	_refill([b])
	_engage(boss, [b])
	_tick(0.2)
	check_equal(boss.get_boss().phase, 0, "neuer Kampf in Phase 1")
	_set_health_percent(boss, 40.0)
	_tick(DT)
	check_equal(boss.get_boss().phase, 1, "wieder Phase 2")
	check_equal(boss.get_boss().get_helper_count(), 2, "Phase 2 ruft erneut zwei Helfer")
	_clear()


func test_tod_des_bosses_entfernt_helfer() -> void:
	var boss := _boss()
	var a := _player(Vector3(0, 0, -2))
	_engage(boss, [a])
	_set_health_percent(boss, 49.0)
	_tick(DT)
	var helpers := _helpers(boss)
	check_equal(helpers.size(), 2, "zwei Helfer")
	var deaths := [0]
	for helper in helpers:
		helper.died.connect(func(_killer: Unit) -> void: deaths[0] += 1)
	var boss_killer: Array = [null]
	boss.died.connect(func(killer: Unit) -> void: boss_killer[0] = killer)
	Combat.deal_damage(a, boss, boss.get_stats().health + 100000.0, &"physisch")
	boss.get_combat().check_death()
	check(boss.is_dead(), "Boss tot")
	check(boss_killer[0] == a, "Boss stirbt normal (Beute und Erfahrung wie in #82)")
	for helper in helpers:
		check(not is_instance_valid(helper) or helper.is_queued_for_deletion(), "Helfer entfernt")
	check_equal(deaths[0], 0, "ohne died (keine Beute, keine Erfahrung)")
	_clear()


func test_helfer_mit_eigener_leine_verschwindet() -> void:
	var boss := _boss()
	var a := _player(Vector3(0, 0, -2))
	_engage(boss, [a])
	_set_health_percent(boss, 49.0)
	_tick(DT)
	var helpers := _helpers(boss)
	check_equal(helpers.size(), 2, "zwei Helfer")
	if helpers.is_empty():
		_clear()
		return
	var runner := helpers[0]
	var died := [false]
	runner.died.connect(func(_killer: Unit) -> void: died[0] = true)
	runner.get_ai().start_return()
	for i in 300:
		_tick(DT, func(_e: float) -> void: _refill([a]))
		if not is_instance_valid(runner) or runner.is_queued_for_deletion():
			break
	check(not is_instance_valid(runner) or runner.is_queued_for_deletion(), "nach dem Zurücksetzen still entfernt")
	check(not died[0], "ohne died")
	check_equal(boss.get_boss().get_helper_count(), 1, "der andere kämpft weiter")
	check_equal(boss.get_ai().state, EnemyAi.State.COMBAT, "Boss kämpft weiter")
	_clear()


# --- beim_start --------------------------------------------------------------

func test_phasenwechsel_im_zauber_bricht_ab() -> void:
	var boss := _boss()
	var tank := _player(Vector3(0, 0, -2))
	_engage(boss, [tank])
	var caster := boss.get_caster_node()
	var ends: Array = []
	caster.cast_ended.connect(func(result: int, id: StringName) -> void: ends.append([result, id]))
	for i in 600:
		_tick(DT, func(_e: float) -> void: _refill([tank]))
		if _casting_id(boss) == HIEB:
			break
	check_equal(_casting_id(boss), HIEB, "Hieb läuft (Phase 1)")
	check_equal(_areas().size(), 1, "Warnfläche des Hiebs")
	_set_health_percent(boss, 49.0)
	_tick(DT)
	check_equal(boss.get_boss().phase, 1, "Phase 2")
	check(_casting_id(boss) != HIEB, "Hieb abgebrochen")
	check(ends.has([UnitCaster.Result.INTERRUPTED, HIEB]), "Ergebnis INTERRUPTED (%s)" % str(ends))
	check_near(caster.get_cooldown(GameData.get_ability(HIEB)).x, 0.0, 0.001, "abgebrochener Hieb ohne Abklingzeit")
	check(_areas().is_empty(), "Warnfläche entfernt")
	check_equal(boss.get_boss().get_helper_count(), 2, "Helfer erscheinen trotzdem")
	check(boss.get_boss().get_pending_start().is_empty(), "nichts wartet")
	_clear()


func test_beim_start_wiederholung_bei_cannot_act() -> void:
	var boss := _boss()
	var tank := _player(Vector3(0, 0, -2))
	_engage(boss, [tank])
	_tick(0.2)
	boss.get_combat().apply_aura(KNOCKDOWN, tank)
	check(not boss.get_combat().can_act(), "Boss umgeworfen")
	_set_health_percent(boss, 49.0)
	_tick(DT)
	check_equal(boss.get_boss().phase, 1, "Phase 2")
	check_equal(boss.get_boss().get_helper_count(), 0, "umgeworfen: noch keine Helfer")
	check_equal(boss.get_boss().get_pending_start(), [RUFEN] as Array[StringName], "Helfer rufen wartet")
	for i in 120:
		_tick(DT, func(_e: float) -> void: _refill([tank]))
		if boss.get_boss().get_helper_count() > 0:
			break
	check(boss.get_combat().can_act(), "wieder handlungsfähig")
	check_equal(boss.get_boss().get_helper_count(), 2, "dann Helfer gerufen")
	check(boss.get_boss().get_pending_start().is_empty(), "nichts wartet mehr")
	_clear()
	# Dauerhaft handlungsunfähig: nach 5 s verworfen.
	boss = _boss()
	tank = _player(Vector3(0, 0, -2))
	_engage(boss, [tank])
	_tick(0.2)
	var dropped: Array[StringName] = []
	boss.get_boss().start_dropped.connect(func(id: StringName) -> void: dropped.append(id))
	boss.get_combat().apply_aura(KNOCKDOWN, tank)
	_set_health_percent(boss, 49.0)
	_tick(DT)
	_tick(4.5, func(_e: float) -> void:
		boss.get_combat().apply_aura(KNOCKDOWN, tank)
		_refill([tank]))
	check_equal(boss.get_boss().get_pending_start(), [RUFEN] as Array[StringName], "nach 4,5 s wartet es noch")
	check(dropped.is_empty(), "noch nicht verworfen")
	_tick(1.0, func(_e: float) -> void:
		boss.get_combat().apply_aura(KNOCKDOWN, tank)
		_refill([tank]))
	check_equal(dropped, [RUFEN] as Array[StringName], "nach 5 s verworfen")
	check(boss.get_boss().get_pending_start().is_empty(), "Liste leer")
	boss.get_combat().remove_aura(KNOCKDOWN.id)
	_tick(1.0, func(_e: float) -> void: _refill([tank]))
	check_equal(boss.get_boss().get_helper_count(), 0, "verworfen: keine Helfer mehr")
	_clear()


# --- Datenprüfung, Overlay, Entwickler-Panel -----------------------------------

func test_datenpruefung_summon() -> void:
	var enemies := {}
	for row in Data.alle_gegner():
		enemies[row.id()] = row
	var make := func(enemy_id: StringName, count: int, abstand: float) -> AbilityData:
		var ability := AbilityData.new()
		ability.id = &"test_rufen"
		var effect := SummonEffect.new()
		effect.enemy_id = enemy_id
		effect.count = count
		effect.abstand = abstand
		ability.effects = [effect] as Array[EffectData]
		return ability
	var summoners := {"test_rufen": true, String(RUFEN): true}
	check(EnemyDataCheck.summon_errors(make.call(&"bandit", 2, 3.0), enemies, [], summoners).is_empty(), "gültig")
	check(not EnemyDataCheck.summon_errors(make.call(&"gibt_es_nicht", 2, 3.0), enemies, [], summoners).is_empty(),
			"unbekannte enemy_id")
	check(not EnemyDataCheck.summon_errors(make.call(&"bandit", 0, 3.0), enemies, [], summoners).is_empty(), "count 0")
	check(not EnemyDataCheck.summon_errors(make.call(&"bandit", 9, 3.0), enemies, [], summoners).is_empty(), "count 9")
	check(EnemyDataCheck.summon_errors(make.call(&"bandit", 8, 0.0), enemies, [], summoners).is_empty(),
			"count 8 und abstand 0 gültig")
	check(not EnemyDataCheck.summon_errors(make.call(&"bandit", 2, -1.0), enemies, [], summoners).is_empty(),
			"negativer abstand")
	check(not EnemyDataCheck.summon_errors(make.call(BOSS, 1, 3.0), enemies, [], summoners).is_empty(),
			"Boss rufen verboten (Rang boss, ruft selbst Helfer)")
	# Gerufener Gegner ruft selbst Helfer: über faehigkeiten oder einen Pool.
	var fake := TableRow.new()
	fake.table = "gegner"
	fake.values = {"id": "rufer", "rang": "normal", "familie": "humanoid", "klasse": "krieger",
			"faehigkeiten": ["test_rufen"]}
	var with_fake := enemies.duplicate()
	with_fake["rufer"] = fake
	check(not EnemyDataCheck.summon_errors(make.call(&"rufer", 1, 3.0), with_fake, [], summoners).is_empty(),
			"Helfer von Helfern (feste Fähigkeit)")
	fake.values["faehigkeiten"] = []
	check(EnemyDataCheck.summon_errors(make.call(&"rufer", 1, 3.0), with_fake, [], summoners).is_empty(),
			"ohne eigene Summon-Fähigkeit gültig")
	check(not EnemyDataCheck.summon_errors(make.call(&"rufer", 1, 3.0), with_fake, [["klasse", "krieger", "test_rufen"]],
			summoners).is_empty(), "Helfer von Helfern (Pool der Klasse)")
	# Echte Daten: Hauptmann ruft Banditen, fehlerfrei.
	var real_pools: Array = []
	for row: TableRow in Data.rows("faehigkeitspools"):
		real_pools.append([str(row.get_value("art", "")), str(row.get_value("schluessel", "")),
				str(row.get_value("faehigkeit", ""))])
	check(EnemyDataCheck.summon_errors(GameData.get_ability(RUFEN), enemies, real_pools, summoners).is_empty(),
			"gegner_helfer_rufen ohne Fehler")


func test_overlay_client_und_entwickler_aktion() -> void:
	var boss := _boss()
	var a := _player(Vector3(0, 0, -2))
	_engage(boss, [a])
	_tick(0.2)
	check(EnemyAiOverlay.describe_boss(boss).has("Helfer: 0"), "Overlay Phase 1: Helfer: 0")
	# Entwickler-Aktion: Leben auf 51 % (knapp vor Phase 2).
	check_equal(_manager.set_boss_health(51.0), 1, "ein Boss betroffen")
	check_near(boss.get_stats().health / boss.get_stats().max_health * 100.0, 51.0, 0.01, "51 % Leben")
	check_equal(boss.get_boss().phase, 0, "noch Phase 1")
	_manager.request_dev("boss_health", 51.0)
	check_near(boss.get_stats().health / boss.get_stats().max_health * 100.0, 51.0, 0.01, "senkt nur, heilt nicht")
	_set_health_percent(boss, 49.5)
	_tick(DT)
	check(EnemyAiOverlay.describe_boss(boss).has("Helfer: 2"), "Overlay Phase 2: Helfer: 2")
	_clear()
