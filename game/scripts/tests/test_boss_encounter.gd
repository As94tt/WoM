extends TestSuite
## Tests für Bosskämpfe mit Phasen (Ticket #82, PR A), ohne Netzwerk (die
## eigene Instanz ist der Host) und ohne NavMesh. Die Zeit wird von Hand
## vorgespult wie in test_enemy_warning.gd (_tick: alle gespeicherten
## Zeitpunkte der Host-Zeit um DT zurück). Fester Zufall für Treffer und
## Schaden (Combat._random), damit „trifft“ nicht wackelt.
## - Daten: Profil boss_hauptmann (Raum 30 m, zwei Phasen mit eigener
##   Prioritätenliste), Wuchtiger Hieb (Kegel 90 Grad, 6 m, 1,5 s Zauberzeit,
##   10,5 s Abklingzeit, Takt 12 s; #95),
##   Wutanfall (dauerhaft, nicht abbrechbar, +100 %), Hauptmann in gegner.csv
## - Datenprüfung: Reihenfolge der Phasen, erste Phase 100, Bedingungen,
##   unbekannte Fähigkeit/Aura, raum_radius, Phasen nur bei Rang boss,
##   Fähigkeit der Phase fehlt in faehigkeiten bzw. feste Fähigkeit in keiner Phase
## - Bedingungen phasenzeit_min und kampfzeit_min
## - Phasenwechsel: bei 50 %, nur vorwärts (Heilen führt nicht zurück),
##   Überspringen (nur beim_start der neuen Phase), Liste der Phase gilt
## - Wuchtiger Hieb: erster frühestens 12 s nach Phasenbeginn, dann alle 12 s
##   von Start zu Start (Zauberzeit + Abklingzeit),
##   Kegel-Warnfläche, Treffer im Kegel, keiner dahinter
## - Wutanfall nach 240 s Kampfzeit genau einmal, bleibt über den Phasenwechsel
## - Raum: Spieler draußen von der Liste, nicht bemerkt, Boss bleibt drin,
##   keine Leine
## - Wipe: Zurücklaufen (unverwundbar), volles Leben, Phase 1, Kampfzeit 0,
##   keine Auren
## - Übertragung (ServerSync) und Overlay-Text
## Helfer und Rundumschlag der Phase 2 (#95) testet test_boss_helfer.gd; hier
## steht ein Spawn-Manager bereit, damit Phase 2 ihre Helfer rufen kann.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const ENEMY_SCENE := preload("res://scenes/units/enemy.tscn")
const DT := 1.0 / 30.0
const BOSS := &"banditenhauptmann"
const PROFILE := &"boss_hauptmann"
const HIEB := &"gegner_wuchtiger_hieb"
const WUT := &"boss_wutanfall"

var _root: Node3D = null
var _effects: Node3D = null
var _manager: EnemySpawnManager = null
var _counter := 0


func before_all() -> void:
	_root = Node3D.new()
	_root.name = "BossEncounterTest"
	tree.root.add_child(_root)
	_effects = Node3D.new()
	_effects.name = "Effects"
	_effects.add_to_group(GroundArea.CONTAINER_GROUP)
	_root.add_child(_effects)
	# Phase 2 ruft Helfer (#95) über den Spawn-Manager; sie entstehen unter _root.
	_manager = EnemySpawnManager.new()
	tree.root.add_child(_manager)
	_manager.setup(_root)
	Combat._random = RandomNumberGenerator.new()
	Combat._random.seed = 82


func after_all() -> void:
	Combat._random = null
	AiProfileData._cache.erase(PROFILE)
	if _manager != null:
		_manager.free()
	if _root != null:
		_root.free()


# --- Hilfen ------------------------------------------------------------------

func _player(at: Vector3, level := 10) -> PlayerCharacter:
	_counter += 1
	var player: PlayerCharacter = PLAYER_SCENE.instantiate()
	player.name = str(8200 + _counter)
	player.display_name = "Boss%d" % _counter
	player.race_id = &"human"
	player.class_id = &"warrior"
	var c := CharacterData.new()
	c.character_name = player.display_name
	c.race_id = &"human"
	c.class_id = &"warrior"
	c.level = level
	player.setup_from_info(NetPlayerInfo.from_character(8200 + _counter, c))
	player.position = at
	_root.add_child(player)
	return player


## Hauptmann am Ursprung, Blick nach −Z (vorne).
func _boss(at := Vector3.ZERO) -> Enemy:
	_counter += 1
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	enemy.name = "Hauptmann%d" % _counter
	enemy.enemy_id = BOSS
	enemy.level = 10
	enemy.position = at
	_root.add_child(enemy)
	var ai := enemy.get_ai()
	ai.set_seed(82 + _counter)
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


## Zeit vorspulen (wie test_enemy_warning.gd). on_step wird nach jedem Bild
## mit der vergangenen Zeit aufgerufen.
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


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Test-Profil mit drei Phasen (100 / 60 / 30): Phase 2 wirkt beim Start den
## Wutanfall, Phase 3 hat eine eigene, leere Liste. Wird als boss_hauptmann
## in den Zwischenspeicher gelegt; _restore_profile nimmt es wieder heraus.
func _test_profile() -> AiProfileData:
	var real := AiProfileData.get_profile(PROFILE)
	var profile := real.duplicate() as AiProfileData
	var phases: Array[BossPhaseData] = []
	for entry: Array in [[&"p1", 100.0, [] as Array[StringName]], [&"p2", 60.0, [WUT] as Array[StringName]],
			[&"p3", 30.0, [] as Array[StringName]]]:
		var phase := BossPhaseData.new()
		phase.id = entry[0]
		phase.leben_unter = entry[1]
		phase.beim_start = entry[2]
		phases.append(phase)
	var use := BossUseData.new()
	use.faehigkeit = HIEB
	use.prioritaet = 10
	use.bedingungen = "phasenzeit_min:12"
	phases[0].einsatz = [use] as Array[BossUseData]
	profile.phasen = phases
	AiProfileData._cache[PROFILE] = profile
	return profile


func _restore_profile() -> void:
	AiProfileData._cache.erase(PROFILE)


# --- Daten -------------------------------------------------------------------

func test_daten_profil_und_faehigkeiten() -> void:
	check(Data.is_valid(), "Datentabellen gültig")
	var row := Data.gegner(BOSS)
	check_equal(str(row.get_value("ki_profil", "")), String(PROFILE), "Hauptmann: KI-Profil boss_hauptmann")
	check_equal(str(row.get_value("rang", "")), "boss", "Rang boss")
	var fixed: Array = row.get_value("faehigkeiten", [])
	check(fixed.has(String(HIEB)) and fixed.has(String(WUT)), "feste Fähigkeiten Hieb und Wutanfall (%s)" % str(fixed))
	check(fixed.has("gegner_helfer_rufen") and fixed.has("gegner_rundumschlag"),
			"feste Fähigkeiten der Phase 2 (#95): Helfer rufen und Rundumschlag (%s)" % str(fixed))
	var profile := AiProfileData.get_profile(PROFILE)
	check_near(profile.raum_radius, 30.0, 0.001, "Raum 30 m")
	check(profile.has_room() and profile.has_phases(), "Raum und Phasen")
	check_equal(profile.phasen.size(), 2, "zwei Phasen")
	check_near(profile.phasen[0].leben_unter, 100.0, 0.001, "Phase 1 ab 100 %")
	check_near(profile.phasen[1].leben_unter, 50.0, 0.001, "Phase 2 unter 50 %")
	check(profile.phasen[0] != profile.phasen[1] and profile.phasen[0].einsatz != profile.phasen[1].einsatz,
			"jede Phase hat ihre eigene Liste")
	for phase in profile.phasen:
		var rows := phase.get_rows()
		# Phase 2 hat zusätzlich den Rundumschlag (#95, Priorität 5).
		check_equal(rows.size(), 2 if phase == profile.phasen[0] else 3, "%s: Zeilen" % phase.id)
		check_equal(str(rows[0].get_value("faehigkeit", "")), String(WUT), "%s: Wutanfall zuerst (Prio 1)" % phase.id)
		check_equal(str(rows[0].get_value("bedingungen", "")), "kampfzeit_min:240|selbst_ohne_aura:boss_wutanfall",
				"%s: Wutanfall nach 240 s, einmal" % phase.id)
		var last := rows[rows.size() - 1]
		check_equal(str(last.get_value("faehigkeit", "")), String(HIEB), "%s: zuletzt Wuchtiger Hieb" % phase.id)
		check_equal(str(last.get_value("bedingungen", "")), "phasenzeit_min:12", "%s: Hieb nach 12 s" % phase.id)
	check(EnemyDataCheck.profile_errors(profile, {}, {}).is_empty(), "Profil ohne Fehler")
	check(EnemyDataCheck.enemy_boss_errors(row, profile).is_empty(), "Hauptmann ohne Fehler")
	# Wuchtiger Hieb: Kegel mit Warnfläche.
	var hieb := GameData.get_ability(HIEB)
	check(hieb.warning != null, "Hieb hat eine Warnfläche")
	check(not hieb.interruptible, "Hieb nicht unterbrechbar")
	check_near(hieb.get_cast_time(), 1.5, 0.001, "Hieb: zauberzeit 1,5 s")
	check_near(hieb.get_cooldown(), 10.5, 0.001, "Hieb: abklingzeit 10,5 s (#95)")
	check_near(hieb.get_cast_time() + hieb.get_cooldown(), 12.0, 0.001, "Hieb: Takt 12 s (Zauberzeit + Abklingzeit)")
	var shape := hieb.get_warning_shape(null)
	check_equal(int(shape.get("shape", -1)), WarningData.Shape.CONE, "Hieb: Kegel")
	check_near(float(shape.get("radius", 0.0)), 6.0, 0.001, "Hieb: 6 m")
	check_near(float(shape.get("cone_angle", 0.0)), 90.0, 0.001, "Hieb: 90 Grad")
	check(WarningData.validate(hieb, Data.faehigkeitswerte(HIEB)).is_empty(), "Hieb: Warnfläche gültig")
	check_near(float(Data.faehigkeitswerte(HIEB).get_value("faktor", 0.0)), 2.5, 0.001, "Hieb: 2,5 × Waffe")
	# Wutanfall: Fähigkeit und dauerhafte Aura.
	var wut := GameData.get_ability(WUT)
	check(wut.ignores_gcd, "Wutanfall ohne globalen Cooldown")
	var aura := GameData.get_aura(WUT)
	check_near(aura.get_duration(), 0.0, 0.001, "Aura dauerhaft")
	check(not aura.cancelable, "Aura nicht abbrechbar")
	check_equal(aura.amount_modifiers.size(), 1, "ein Schadensmodifikator")
	check_equal(int(aura.amount_modifiers[0].kind), 0, "verursachter Schaden")
	check_near(aura.amount_modifiers[0].percent, 100.0, 0.001, "+100 %")
	check_near(GameData.get_aura(&"gegner_wutanfall").get_duration(), 10.0, 0.001,
			"gegner_wutanfall (Elite) unverändert 10 s")


func test_datenpruefung_profile() -> void:
	var abilities := {"gegner_wuchtiger_hieb": true, "boss_wutanfall": true}
	var auras := {"boss_wutanfall": true}
	var make := func(values: Array) -> AiProfileData:
		var profile := AiProfileData.new()
		profile.id = &"test_boss"
		var phases: Array[BossPhaseData] = []
		for value: float in values:
			var phase := BossPhaseData.new()
			phase.id = StringName("p%d" % (phases.size() + 1))
			phase.leben_unter = value
			phases.append(phase)
		profile.phasen = phases
		return profile
	check(EnemyDataCheck.profile_errors(make.call([100.0, 50.0, 20.0]), abilities, auras).is_empty(), "100/50/20 gültig")
	check(not EnemyDataCheck.profile_errors(make.call([90.0, 50.0]), abilities, auras).is_empty(), "erste Phase nicht 100")
	check(not EnemyDataCheck.profile_errors(make.call([100.0, 50.0, 50.0]), abilities, auras).is_empty(),
			"nicht streng absteigend")
	check(not EnemyDataCheck.profile_errors(make.call([100.0, 30.0, 60.0]), abilities, auras).is_empty(),
			"aufsteigend")
	var room: AiProfileData = make.call([100.0])
	room.raum_radius = -1.0
	check(not EnemyDataCheck.profile_errors(room, abilities, auras).is_empty(), "negativer raum_radius")
	var bad: AiProfileData = make.call([100.0])
	var use := BossUseData.new()
	use.faehigkeit = &"gibt_es_nicht"
	bad.phasen[0].einsatz = [use] as Array[BossUseData]
	check(not EnemyDataCheck.profile_errors(bad, abilities, auras).is_empty(), "unbekannte Fähigkeit")
	use.faehigkeit = HIEB
	use.bedingungen = "phasenzeit_min:-3"
	check(not EnemyDataCheck.profile_errors(bad, abilities, auras).is_empty(), "negative Phasenzeit")
	use.bedingungen = "kampfzeit_min:abc"
	check(not EnemyDataCheck.profile_errors(bad, abilities, auras).is_empty(), "Kampfzeit keine Zahl")
	use.bedingungen = "selbst_ohne_aura:keine_aura"
	check(not EnemyDataCheck.profile_errors(bad, abilities, auras).is_empty(), "unbekannte Aura")
	use.bedingungen = "phasenzeit_min:12|kampfzeit_min:240"
	check(EnemyDataCheck.profile_errors(bad, abilities, auras).is_empty(), "Zeitbedingungen gültig")
	bad.phasen[0].beim_start = [&"gibt_es_nicht"] as Array[StringName]
	check(not EnemyDataCheck.profile_errors(bad, abilities, auras).is_empty(), "unbekannte Fähigkeit in beim_start")
	# Zum Gegner: Rang boss, Fähigkeiten in beiden Richtungen.
	var profile := AiProfileData.get_profile(PROFILE)
	var row := TableRow.new()
	row.table = "gegner"
	var all := [String(HIEB), String(WUT), "gegner_helfer_rufen", "gegner_rundumschlag"]
	row.values = {"id": "test", "rang": "boss", "faehigkeiten": all}
	check(EnemyDataCheck.enemy_boss_errors(row, profile).is_empty(), "Boss mit allen Fähigkeiten der Phasen gültig")
	row.values["rang"] = "elite"
	check(not EnemyDataCheck.enemy_boss_errors(row, profile).is_empty(), "Phasen nur bei Rang boss")
	row.values["rang"] = "boss"
	row.values["faehigkeiten"] = [String(HIEB), String(WUT), "gegner_rundumschlag"]
	check(not EnemyDataCheck.enemy_boss_errors(row, profile).is_empty(),
			"Fähigkeit aus beim_start (gegner_helfer_rufen) fehlt in faehigkeiten")
	row.values["faehigkeiten"] = [String(HIEB)]
	check(not EnemyDataCheck.enemy_boss_errors(row, profile).is_empty(), "Fähigkeit der Phase fehlt in faehigkeiten")
	row.values["faehigkeiten"] = all + ["gegner_pranke"]
	check(not EnemyDataCheck.enemy_boss_errors(row, profile).is_empty(), "feste Fähigkeit in keiner Phase")
	check(EnemyDataCheck.enemy_boss_errors(row, AiProfileData.get_profile(&"humanoid_nahkampf")).is_empty(),
			"ohne Phasen keine Bossregeln")


# --- Bedingungen ---------------------------------------------------------------

func test_bedingungen_phasenzeit_und_kampfzeit() -> void:
	var parsed := EnemyAbilityUse.parse("phasenzeit_min:12|kampfzeit_min:240")
	check_near(float(parsed.get("phasenzeit_min", -1.0)), 12.0, 0.001, "phasenzeit_min als Zahl")
	check_near(float(parsed.get("kampfzeit_min", -1.0)), 240.0, 0.001, "kampfzeit_min als Zahl")
	check(EnemyAbilityUse.validate("phasenzeit_min:0|kampfzeit_min:12,5").is_empty(), "0 und Komma gültig")
	check(not EnemyAbilityUse.validate("phasenzeit_min:-1").is_empty(), "negativ ungültig")
	var boss := _boss()
	var player := _player(Vector3(0, 0, -2))
	_engage(boss, [player])
	var encounter := boss.get_boss()
	check(encounter.fighting, "Kampf hat begonnen")
	encounter.phase_time = 11.9
	encounter.fight_time = 239.0
	var result := EnemyAbilityUse.check_conditions(boss, player, EnemyAbilityUse.parse("phasenzeit_min:12"))
	check(not result[0], "11,9 s < 12 s: nein (%s)" % result[1])
	encounter.phase_time = 12.0
	result = EnemyAbilityUse.check_conditions(boss, player, EnemyAbilityUse.parse("phasenzeit_min:12"))
	check(result[0], "12 s: ja (%s)" % result[1])
	check(not EnemyAbilityUse.check_conditions(boss, player, EnemyAbilityUse.parse("kampfzeit_min:240"))[0],
			"239 s Kampfzeit: noch kein Wutanfall")
	encounter.fight_time = 240.0
	check(EnemyAbilityUse.check_conditions(boss, player, EnemyAbilityUse.parse("kampfzeit_min:240"))[0],
			"240 s Kampfzeit: ja")
	# Ohne Bosskampf zählt keine Zeit (0 s).
	var bandit: Enemy = ENEMY_SCENE.instantiate()
	bandit.enemy_id = &"bandit"
	bandit.position = Vector3(10, 0, 10)
	_root.add_child(bandit)
	check(not bandit.is_boss_encounter(), "Bandit ohne Phasen")
	check(not EnemyAbilityUse.check_conditions(bandit, player, EnemyAbilityUse.parse("kampfzeit_min:1"))[0],
			"ohne Bosskampf: Kampfzeit 0")
	check(EnemyAbilityUse.check_conditions(bandit, player, EnemyAbilityUse.parse("kampfzeit_min:0"))[0],
			"kampfzeit_min:0 stimmt immer")
	_clear()


# --- Phasen ------------------------------------------------------------------

func test_phase_for_nur_vorwaerts_und_ueberspringen() -> void:
	var phases: Array[BossPhaseData] = []
	for value: float in [100.0, 50.0, 20.0]:
		var phase := BossPhaseData.new()
		phase.leben_unter = value
		phases.append(phase)
	check_equal(BossEncounter.phase_for(phases, 0, 100.0), 0, "volles Leben: Phase 1")
	check_equal(BossEncounter.phase_for(phases, 0, 50.0), 0, "genau 50 %: noch Phase 1")
	check_equal(BossEncounter.phase_for(phases, 0, 49.9), 1, "unter 50 %: Phase 2")
	check_equal(BossEncounter.phase_for(phases, 0, 10.0), 2, "von 1 direkt nach 3")
	check_equal(BossEncounter.phase_for(phases, 1, 90.0), 1, "geheilt: bleibt in Phase 2")
	check_equal(BossEncounter.phase_for(phases, 2, 100.0), 2, "nie zurück")


func test_phasenwechsel_bei_50_prozent() -> void:
	var boss := _boss()
	var player := _player(Vector3(0, 0, -2))
	var encounter := boss.get_boss()
	var changes: Array[int] = []
	encounter.phase_changed.connect(func(index: int) -> void: changes.append(index))
	check(boss.is_boss_encounter(), "Hauptmann ist ein Bosskampf")
	check_equal(encounter.phase, 0, "vor dem Kampf Phase 1")
	_engage(boss, [player])
	_tick(DT)
	# Sprechblase (#80): Spruch der Phase 1 beim Kampfbeginn.
	check_equal(boss.get_speech(), AiProfileData.get_profile(PROFILE).phasen[0].spruch, "Sprechblase Phase 1")
	check(encounter.get_use_rows() == AiProfileData.get_profile(PROFILE).phasen[0].get_rows(), "Liste der Phase 1")
	check(EnemyAbilityUse.list_for(boss) == encounter.get_use_rows(), "KI nutzt die Liste der Phase")
	_tick(2.0)
	check_near(encounter.get_fight_time(), 2.0, 0.1, "Kampfzeit läuft")
	_set_health_percent(boss, 51.0)
	_tick(0.1)
	check_equal(encounter.phase, 0, "51 %: Phase 1")
	_set_health_percent(boss, 49.0)
	_tick(0.1)
	check_equal(encounter.phase, 1, "49 %: Phase 2")
	check_equal(boss.get_speech(), "Genug gespielt!", "Sprechblase Phase 2 ersetzt Phase 1")
	check(encounter.get_phase_time() < 0.2, "Phasenzeit beginnt neu (%.2f s)" % encounter.get_phase_time())
	check(encounter.get_fight_time() > 2.0, "Kampfzeit läuft weiter")
	check(encounter.get_use_rows() == AiProfileData.get_profile(PROFILE).phasen[1].get_rows(), "Liste der Phase 2")
	check(EnemyAbilityUse.list_for(boss) != AiProfileData.get_profile(PROFILE).phasen[0].get_rows(),
			"nicht mehr die Liste der Phase 1")
	# Heilen führt nicht zurück.
	boss.get_stats().refill()
	_tick(0.5)
	check_equal(encounter.phase, 1, "geheilt: bleibt in Phase 2")
	_set_health_percent(boss, 10.0)
	_tick(0.1)
	check_equal(changes, [1] as Array[int], "genau ein Wechsel")
	check(EnemyAiOverlay.describe_boss(boss)[0].begins_with("Phase: 2/2 (phase_2)"),
			"Overlay: %s" % EnemyAiOverlay.describe_boss(boss)[0])
	check(EnemyAiOverlay.describe_boss(boss)[1].contains("Genug gespielt"), "Overlay: Spruch der Phase 2")
	_clear()


func test_ueberspringen_und_beim_start() -> void:
	_test_profile()
	var boss := _boss()
	var player := _player(Vector3(0, 0, -2))
	var encounter := boss.get_boss()
	check_equal(encounter.get_phases().size(), 3, "Test-Profil mit drei Phasen")
	_engage(boss, [player])
	# Direkt von 100 % auf 20 %: Phase 3, beim_start der Phase 2 entfällt.
	_set_health_percent(boss, 20.0)
	_tick(0.1)
	check_equal(encounter.phase, 2, "Phase 3 übersprungen")
	check_equal(boss.get_combat().get_stacks(WUT), 0, "beim_start der übersprungenen Phase läuft nicht")
	check(encounter.get_use_rows().is_empty(), "Phase 3 hat eine eigene, leere Liste")
	check(EnemyAbilityUse.choose(boss, player).is_empty(), "leere Liste: keine Fähigkeit (nicht gegner_einsatz.csv)")
	_clear()
	# Neuer Boss: 100 % → 55 %: Phase 2 wirkt beim Start den Wutanfall.
	boss = _boss()
	player = _player(Vector3(0, 0, -2))
	encounter = boss.get_boss()
	_engage(boss, [player])
	_set_health_percent(boss, 55.0)
	_tick(0.1)
	check_equal(encounter.phase, 1, "Phase 2")
	check_equal(boss.get_combat().get_stacks(WUT), 1, "beim_start: Wutanfall sofort")
	_restore_profile()
	_clear()


# --- Wuchtiger Hieb ------------------------------------------------------------

func test_wuchtiger_hieb_alle_12_sekunden_als_kegel() -> void:
	var boss := _boss()
	var tank := _player(Vector3(0, 0, -2))
	var cone := _player(Vector3(1.0, 0, -4.5))
	var behind := _player(Vector3(0, 0, 3.5))
	var players := [tank, cone, behind]
	_engage(boss, [tank])
	var starts: Array[float] = []
	var shapes: Array[int] = []
	var was_casting := [false]
	var hits := {"cone": 0.0, "behind": 0.0}
	var before := {}
	_tick(26.0, func(elapsed: float) -> void:
		var casting := _casting_id(boss) == HIEB
		if casting and not was_casting[0]:
			starts.append(elapsed)
			var areas := _areas()
			shapes.append(areas[0].shape if not areas.is_empty() else -1)
			_refill(players)
			before["cone"] = cone.get_stats().health
			before["behind"] = behind.get_stats().health
			# Fester Zufall ab Zauberbeginn (#95): Wie viele Schläge vorher
			# gewürfelt wurden, hängt sonst an der echten Laufzeit (Host-Zeit).
			Combat._random.seed = 82 + starts.size()
		if not casting and was_casting[0]:
			hits["cone"] += float(before["cone"]) - cone.get_stats().health
			hits["behind"] += float(before["behind"]) - behind.get_stats().health
		was_casting[0] = casting
		if int(elapsed / DT) % 30 == 0:
			_refill([tank]))
	check_equal(starts.size(), 2, "in 26 s zweimal (Starts %s)" % str(starts))
	if starts.size() >= 1:
		check(starts[0] >= 12.0 - 0.001, "erster Hieb frühestens 12 s nach Phasenbeginn (%.2f s)" % starts[0])
		check(starts[0] < 12.5, "erster Hieb kurz nach 12 s (%.2f s)" % starts[0])
	if starts.size() >= 2:
		# Die Abklingzeit (10,5 s) beginnt mit dem Ende der Zauberzeit (1,5 s):
		# Takt 12 s von Start zu Start (#95).
		check_near(starts[1] - starts[0], 12.0, 0.4,
				"dann alle 12 s von Start zu Start (%.2f s)" % (starts[1] - starts[0]))
	check_equal(shapes, [WarningData.Shape.CONE, WarningData.Shape.CONE] as Array[int], "Kegel-Warnfläche")
	check(float(hits["cone"]) > 0.0, "Spieler im Kegel getroffen (%d)" % int(hits["cone"]))
	check_equal(float(hits["behind"]), 0.0, "Spieler hinter dem Boss nicht getroffen")
	check(boss.get_ai().last_use.begins_with("Wuchtiger Hieb: phasenzeit_min 12"),
			"Begründung im Overlay (%s)" % boss.get_ai().last_use)
	_clear()


# --- Wutanfall -----------------------------------------------------------------

func test_wutanfall_nach_240_sekunden_bleibt_ueber_phasenwechsel() -> void:
	var boss := _boss()
	var player := _player(Vector3(0, 0, -2))
	_engage(boss, [player])
	var encounter := boss.get_boss()
	encounter.skip_time(239.0)
	_tick(0.5)
	_refill([player])
	check_equal(boss.get_combat().get_stacks(WUT), 0, "nach 239,5 s noch kein Wutanfall")
	# Läuft gerade ein Wuchtiger Hieb (Phasenzeit ist mitgelaufen), folgt
	# der Wutanfall direkt nach dessen Zauberzeit.
	for i in 20:
		_tick(0.1)
		if boss.get_combat().get_stacks(WUT) > 0:
			break
	_refill([player])
	check(encounter.get_fight_time() < 240.0 + 1.5 + 0.2, "Wutanfall spätestens nach dem laufenden Hieb (%.1f s)"
			% encounter.get_fight_time())
	check_equal(boss.get_combat().get_stacks(WUT), 1, "nach 240 s Wutanfall")
	check(boss.get_ai().last_use.begins_with("Wutanfall: kampfzeit_min 240"), "Begründung (%s)" % boss.get_ai().last_use)
	var aura: AuraInstance = null
	for inst in boss.get_combat().get_auras():
		if inst.data.id == WUT:
			aura = inst
	check(aura != null and aura.expires_at < 0.0, "dauerhaft (kein Ablauf)")
	_refill([player])
	_tick(3.0)
	_refill([player])
	check_equal(boss.get_combat().get_stacks(WUT), 1, "genau einmal (selbst_ohne_aura)")
	_set_health_percent(boss, 40.0)
	_tick(0.2)
	check_equal(encounter.phase, 1, "Phase 2")
	check_equal(boss.get_combat().get_stacks(WUT), 1, "Wutanfall bleibt über den Phasenwechsel")
	_tick(1.0)
	check_equal(boss.get_combat().get_stacks(WUT), 1, "auch in Phase 2 nur einmal")
	_clear()


# --- Raum und Wipe -------------------------------------------------------------

func test_raum_statt_leine() -> void:
	var boss := _boss()
	var ai := boss.get_ai()
	var inside := _player(Vector3(0, 0, -3))
	var runner := _player(Vector3(2, 0, -3))
	_engage(boss, [inside, runner])
	check(ai.is_in_room(Vector3(29, 0, 0)) and not ai.is_in_room(Vector3(31, 0, 0)), "Raum 30 m um den Ausgangspunkt")
	# Spieler verlässt den Raum: von der Liste, der Boss kämpft weiter.
	runner.global_position = Vector3(32, 0, 0)
	_tick(0.5)
	_refill([inside, runner])
	check(not boss.get_combat().is_on_threat_list(runner), "draußen: von der Bedrohungsliste")
	check(boss.get_combat().is_on_threat_list(inside), "drinnen: bleibt auf der Liste")
	check_equal(ai.state, EnemyAi.State.COMBAT, "Boss kämpft weiter")
	# Spieler am Rand: Der Boss läuft hinterher, aber nicht hinaus.
	inside.global_position = Vector3(0, 0, -29.8)
	for i in 10:
		_tick(0.5)
		_refill([inside])
	check(_flat(boss.global_position, ai.home) <= 30.0 + 0.001,
			"Boss bleibt im Raum (%.2f m)" % _flat(boss.global_position, ai.home))
	check(_flat(boss.global_position, ai.home) > 25.0, "läuft bis an den Rand (%.2f m)" % _flat(boss.global_position, ai.home))
	check_equal(ai.state, EnemyAi.State.COMBAT, "keine Leine: weiter im Kampf")
	check(ai.clamp_to_room(Vector3(50, 0, 0)).distance_to(Vector3(30.0 - boss.get_body_radius(), 0, 0)) < 0.01,
			"Laufziel am Rand begrenzt")
	_clear()
	# Ein Spieler außerhalb des Raums wird nicht bemerkt, auch wenn er nah ist.
	boss = _boss()
	ai = boss.get_ai()
	boss.global_position = Vector3(25, 0, 0)
	var outside := _player(Vector3(33, 0, 0))
	check(ai.find_aggro_target() == null, "Spieler außerhalb des Raums wird nicht bemerkt")
	outside.global_position = Vector3(28, 0, 0)
	check(ai.find_aggro_target() == outside, "im Raum: bemerkt")
	_clear()


func test_wipe_setzt_alles_zurueck() -> void:
	var boss := _boss()
	var ai := boss.get_ai()
	var a := _player(Vector3(0, 0, -2))
	var b := _player(Vector3(1, 0, -2))
	var encounter := boss.get_boss()
	var resets := [0]
	ai.reset_done.connect(func() -> void: resets[0] += 1)
	_engage(boss, [a, b])
	encounter.skip_time(240.0)
	_tick(0.5)
	_set_health_percent(boss, 30.0)
	_tick(0.2)
	check_equal(encounter.phase, 1, "Phase 2")
	check_equal(boss.get_combat().get_stacks(WUT), 1, "Wutanfall aktiv")
	# Wipe: A stirbt, B verlässt den Raum. Der Boss steht 10 m vom
	# Ausgangspunkt, damit das Zurücklaufen etwas dauert.
	boss.global_position = Vector3(0, 0, -10)
	a.get_stats().set_health(0.0)
	a.get_combat().check_death()
	b.global_position = Vector3(0, 0, 35)
	_tick(0.3)
	check_equal(ai.state, EnemyAi.State.RETURN, "Liste leer: Zurücklaufen")
	check(boss.get_combat().has_state(Combat.STATE_INVULNERABLE), "unverwundbar")
	check_equal(boss.get_combat().get_stacks(WUT), 0, "Wutanfall entfernt")
	check_equal(encounter.phase, 1, "Phase bleibt bis zum Zurücksetzen")
	_tick(4.0)
	check_equal(resets[0], 1, "zurückgesetzt")
	check_equal(ai.state, EnemyAi.State.IDLE, "Ruhe")
	check_equal(boss.get_stats().health, boss.get_stats().max_health, "volles Leben")
	check_equal(encounter.phase, 0, "Phase 1")
	check_near(encounter.get_fight_time(), 0.0, 0.001, "Kampfzeit 0")
	check(not encounter.fighting, "kein Kampf")
	check(boss.get_combat().get_auras().is_empty(), "keine Auren")
	check(not is_finite(encounter.fight_started_at), "übertragene Startzeit gelöscht")
	# Neuer Kampf beginnt wieder in Phase 1 mit Kampfzeit 0.
	b.global_position = Vector3(0, 0, -2)
	_refill([b])
	_engage(boss, [b])
	_tick(1.0)
	check_equal(encounter.phase, 0, "neuer Kampf in Phase 1")
	check_near(encounter.get_fight_time(), 1.0, 0.1, "Kampfzeit von vorn")
	_clear()


# --- Übertragung und Overlay ---------------------------------------------------

func test_uebertragung_und_overlay() -> void:
	var boss := _boss()
	var config := (boss.get_node(^"ServerSync") as MultiplayerSynchronizer).replication_config
	for path: String in ["Boss:phase", "Boss:fight_started_at", "Boss:phase_started_at"]:
		check(config.has_property(NodePath(path)), "ServerSync überträgt %s" % path)
	check(boss.get_boss() is BossEncounter, "Kindknoten Boss")
	var player := _player(Vector3(0, 0, -2))
	_engage(boss, [player])
	_tick(1.0)
	var lines := EnemyAiOverlay.describe_boss(boss)
	check(lines[0].begins_with("Phase: 1/2 (phase_1)"), "Overlay Phase 1 (%s)" % lines[0])
	check(lines[0].contains("Kampfzeit 1 s"), "Overlay Kampfzeit (%s)" % lines[0])
	check(lines[1].contains("Ihr wagt es"), "Overlay Spruch (%s)" % lines[1])
	check(EnemyAiOverlay.describe(boss, null).contains("Raum: 30 m"), "Overlay Raum")
	check(is_finite(boss.get_boss().fight_started_at), "Startzeit für Clients gesetzt")
	# Vorgespult (Entwickler-Panel): Die Startzeit darf vor dem Sitzungsbeginn
	# liegen, Clients rechnen trotzdem die volle Kampfzeit.
	boss.get_boss().skip_time(10000.0)
	check(boss.get_boss().fight_started_at < 0.0, "Startzeit vor Sitzungsbeginn")
	check_near(Network.host_time() - boss.get_boss().fight_started_at, boss.get_boss().get_fight_time(), 0.5,
			"Clients rechnen dieselbe Kampfzeit")
	var bandit: Enemy = ENEMY_SCENE.instantiate()
	bandit.enemy_id = &"bandit"
	_root.add_child(bandit)
	check(EnemyAiOverlay.describe_boss(bandit).is_empty(), "normale Gegner ohne Boss-Zeilen")
	_clear()
