extends TestSuite
## Tests für den Hilferuf der Gegner-KI (Ticket #80), ohne Netzwerk (die
## eigene Instanz ist der Host) und ohne NavMesh. Die Zeit wird von Hand
## vorgespult (_tick: UnitCombat und EnemyAi je Bild):
## - Profilwerte (an bei humanoid_*, zauberwirker; aus bei tier_wolf,
##   boss_hauptmann, standard)
## - Schwelle 70 %, einmal je Kampf, nach dem Zurücksetzen wieder möglich
## - Wer kommt: ruhende Gegner derselben Familie im Radius, auch aus anderen
##   Spawngruppen; nicht andere Familien, Neutrale, Bosse, Kämpfende oder
##   Gegner außerhalb des Radius
## - Sprechblase mit einem Text aus sprueche.csv
## - getrennt vom gemeinsamen Angreifen (Spawngruppe)
## - Abstände der Spawnbereiche im Banditenlager

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const ENEMY_SCENE := preload("res://scenes/units/enemy.tscn")
const CAMP_SCENE := "res://scenes/world/zones/banditenlager.tscn"
const DT := 1.0 / 30.0

var _root: Node3D = null
var _counter := 0


func before_all() -> void:
	_root = Node3D.new()
	_root.name = "EnemyHelpTest"
	tree.root.add_child(_root)


func after_all() -> void:
	if _root != null:
		_root.free()


# --- Hilfen ------------------------------------------------------------------

func _player(at: Vector3, level := 20) -> PlayerCharacter:
	_counter += 1
	var player: PlayerCharacter = PLAYER_SCENE.instantiate()
	player.name = str(700 + _counter)
	player.display_name = "Helfer%d" % _counter
	player.race_id = &"human"
	player.class_id = &"warrior"
	var c := CharacterData.new()
	c.character_name = player.display_name
	c.race_id = &"human"
	c.class_id = &"warrior"
	c.level = level
	player.setup_from_info(NetPlayerInfo.from_character(700 + _counter, c))
	player.position = at
	_root.add_child(player)
	return player


func _enemy(id: StringName, at: Vector3, group := 0, level := 5) -> Enemy:
	_counter += 1
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	enemy.name = "HilfeGegner%d" % _counter
	enemy.enemy_id = id
	enemy.level = level
	enemy.position = at
	_root.add_child(enemy)
	enemy.ability_ids = PackedStringArray()
	var ai := enemy.get_ai()
	ai.set_seed(80 + _counter)
	ai.set_home(enemy.global_transform)
	ai.group_id = group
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


func _refresh(enemies: Array) -> void:
	for enemy: Enemy in enemies:
		enemy.get_ai().refresh_activity()


## Gegner in den Kampf mit player bringen (Bedrohung) und Leben setzen.
func _engage(enemy: Enemy, player: Unit, health_percent := 100.0) -> void:
	enemy.get_combat().add_threat(player, 10.0)
	enemy.get_stats().set_health(enemy.get_stats().max_health * health_percent / 100.0)


static func _set_health(enemy: Enemy, percent: float) -> void:
	enemy.get_stats().set_health(enemy.get_stats().max_health * percent / 100.0)


static func _texts(id: StringName) -> PackedStringArray:
	var result := PackedStringArray()
	for row: TableRow in Data.sprueche(id):
		result.append(str(row.get_value("text", "")))
	return result


# --- Daten -------------------------------------------------------------------

func test_profile_hilferuf() -> void:
	for id: StringName in [&"humanoid_nahkampf", &"humanoid_fernkampf", &"zauberwirker"]:
		var profile := AiProfileData.get_profile(id)
		check(profile.hilferuf, "%s ruft um Hilfe" % id)
		check_equal(profile.hilferuf_radius, 12.0, "%s: Radius 12 m" % id)
		check_equal(profile.hilferuf_ab_leben, 70.0, "%s: unter 70 %%" % id)
		check_equal(profile.hilferuf_spruch, &"humanoid_hilferuf", "%s: Spruch" % id)
	for id: StringName in [&"tier_wolf", &"boss_hauptmann", &"standard"]:
		check(not AiProfileData.get_profile(id).hilferuf, "%s ruft nicht" % id)


# --- Schwelle und einmal je Kampf --------------------------------------------

func test_schwelle_70_prozent() -> void:
	var player := _player(Vector3(0, 0, 3))
	var caller := _enemy(&"bandit", Vector3.ZERO)
	var helper := _enemy(&"bandit", Vector3(8, 0, 0))
	_refresh([caller, helper])
	_engage(caller, player, 75.0)
	_tick(0.3)
	check_equal(caller.get_ai().state, EnemyAi.State.COMBAT, "Rufer kämpft")
	check(not caller.get_ai().help_called, "75 %: noch kein Hilferuf")
	check_equal(helper.get_ai().state, EnemyAi.State.IDLE, "Nachbar ruht")
	check_equal(caller.get_speech(), "", "keine Sprechblase")
	_set_health(caller, 70.0)
	_tick(0.1)
	check(not caller.get_ai().help_called, "genau 70 %: noch nicht (unter 70)")
	_set_health(caller, 69.0)
	_tick(0.1)
	check(caller.get_ai().help_called, "69 %: Hilferuf")
	check(_texts(&"humanoid_hilferuf").has(caller.get_speech()), "Sprechblase „%s“ aus sprueche.csv" % caller.get_speech())
	check_equal(helper.get_ai().state, EnemyAi.State.COMBAT, "Nachbar kommt zu Hilfe")
	check(helper.get_combat().is_on_threat_list(player), "Nachbar hat den Angreifer auf der Liste")
	_clear()


func test_nur_einmal_je_kampf() -> void:
	var player := _player(Vector3(0, 0, 3))
	var caller := _enemy(&"bandit", Vector3.ZERO)
	_refresh([caller])
	_engage(caller, player, 60.0)
	_tick(0.2)
	check(caller.get_ai().help_called, "erster Hilferuf")
	var first := caller.get_speech()
	# Ein neuer, ruhender Bandit in Hörweite wird nicht mehr gerufen.
	var late := _enemy(&"bandit", Vector3(6, 0, 0))
	_refresh([late])
	caller._speech_text = ""
	_set_health(caller, 40.0)
	_tick(0.5)
	check_equal(late.get_ai().state, EnemyAi.State.IDLE, "kein zweiter Hilferuf im selben Kampf")
	check_equal(caller.get_speech(), "", "keine zweite Sprechblase")
	check(first != "", "erste Sprechblase war da")
	# Nach dem Zurücksetzen gilt ein neuer Kampf.
	caller.get_ai().start_return()
	_tick(0.1)
	caller.get_ai()._reset()
	check_equal(caller.get_ai().state, EnemyAi.State.IDLE, "zurückgesetzt")
	_engage(caller, player, 50.0)
	_tick(0.2)
	check(caller.get_ai().help_called, "neuer Kampf: wieder ein Hilferuf")
	check_equal(late.get_ai().state, EnemyAi.State.COMBAT, "jetzt kommt der Nachbar")
	_clear()


# --- Wer kommt ---------------------------------------------------------------

func test_wer_gerufen_wird() -> void:
	var player := _player(Vector3(0, 0, 3))
	var caller := _enemy(&"bandit", Vector3.ZERO, 1)
	var same_group := _enemy(&"bandit", Vector3(-11, 0, 0), 1)
	var other_group := _enemy(&"banditenschuetze", Vector3(8, 0, 0), 2)
	var caster := _enemy(&"banditenhexer", Vector3(0, 0, -11.5), 0)
	var too_far := _enemy(&"bandit", Vector3(12.5, 0, 0), 3)
	var wolf := _enemy(&"wolf_jung", Vector3(-4, 0, 0), 0)
	var boss := _enemy(&"banditenhauptmann", Vector3(0, 0, -6), 0, 10)
	var neutral := _enemy(&"bandit", Vector3(5, 0, 5), 0)
	# Ein neutraler Bandit (Gesinnung aus einer geänderten Zeile).
	var row := TableRow.new()
	row.table = "gegner"
	row.values = neutral.get_row().values.duplicate()
	row.values["gesinnung"] = "neutral"
	neutral._row = row
	var fighting := _enemy(&"bandit", Vector3(0, 0, 9), 4)
	var all := [caller, same_group, other_group, caster, too_far, wolf, boss, neutral, fighting]
	_refresh(all)
	# Ein Gegner, der schon gegen jemand anderen kämpft, bleibt bei seinem Ziel.
	var other_player := _player(Vector3(0, 0, 40))
	fighting.get_ai().join_fight([other_player] as Array[Unit])
	check_equal(fighting.get_ai().state, EnemyAi.State.COMBAT, "Vorbedingung: kämpft schon")
	caller.get_combat().add_threat(player, 10.0)
	check(EnemyAi.answers_help(caller, other_group, 12.0), "andere Spawngruppe derselben Familie: ja")
	check(not EnemyAi.answers_help(caller, too_far, 12.0), "12,5 m: zu weit")
	check(not EnemyAi.answers_help(caller, wolf, 12.0), "andere Familie: nein")
	check(not EnemyAi.answers_help(caller, boss, 12.0), "Boss: nein")
	check(not EnemyAi.answers_help(caller, neutral, 12.0), "neutral: nein")
	check(not EnemyAi.answers_help(caller, fighting, 12.0), "kämpft schon: nein")
	check(not EnemyAi.answers_help(caller, caller, 12.0), "nicht sich selbst")
	var joined := caller.get_ai().call_for_help()
	check(joined.has(same_group), "gleiche Gruppe in 11 m kommt")
	check(joined.has(other_group), "andere Gruppe (Schütze) kommt")
	check(joined.has(caster), "Hexer kommt")
	check_equal(joined.size(), 3, "genau drei kommen")
	for helper: Enemy in [same_group, other_group, caster]:
		check(helper.get_combat().is_on_threat_list(player), "%s hat den Angreifer auf der Liste" % helper.name)
		check(not helper.get_ai().help_called, "%s ruft nicht gleich weiter" % helper.name)
	for idle: Enemy in [too_far, wolf, boss, neutral]:
		check_equal(idle.get_ai().state, EnemyAi.State.IDLE, "%s bleibt in Ruhe" % idle.name)
	check(not fighting.get_combat().is_on_threat_list(player), "Kämpfender bekommt keinen neuen Angreifer")
	_clear()


func test_tiere_und_bosse_rufen_nicht() -> void:
	var player := _player(Vector3(0, 0, 3))
	var wolf := _enemy(&"wolf_jung", Vector3.ZERO, 0, 2)
	var wolf2 := _enemy(&"wolf_jung", Vector3(6, 0, 0), 0, 2)
	_refresh([wolf, wolf2])
	_engage(wolf, player, 30.0)
	_tick(0.3)
	check(not wolf.get_ai().help_called, "Wolf ruft nicht (tier_wolf)")
	check_equal(wolf.get_speech(), "", "keine Sprechblase beim Wolf")
	check_equal(wolf2.get_ai().state, EnemyAi.State.IDLE, "anderer Wolf ohne Gruppe bleibt in Ruhe")
	_clear()
	var boss_player := _player(Vector3(0, 0, 3))
	var boss := _enemy(&"banditenhauptmann", Vector3.ZERO, 0, 10)
	var bandit := _enemy(&"bandit", Vector3(6, 0, 0))
	_refresh([boss, bandit])
	_engage(boss, boss_player, 60.0)
	_tick(0.3)
	check(not boss.get_ai().help_called, "Boss ruft nicht (boss_hauptmann)")
	check_equal(bandit.get_ai().state, EnemyAi.State.IDLE, "Bandit neben dem Boss bleibt in Ruhe")
	_clear()


func test_getrennt_vom_gemeinsamen_angriff() -> void:
	# Gemeinsamer Angriff: sofort beim Kampfbeginn, nur die Gruppe, ohne Blase.
	var player := _player(Vector3(0, 0, 3))
	var a := _enemy(&"bandit", Vector3.ZERO, 7)
	var b := _enemy(&"bandit", Vector3(5, 0, 0), 7)
	var c := _enemy(&"bandit", Vector3(-5, 0, 0), 8)
	_refresh([a, b, c])
	_engage(a, player, 100.0)
	_tick(0.2)
	check_equal(b.get_ai().state, EnemyAi.State.COMBAT, "gleiche Gruppe greift sofort mit an")
	check_equal(c.get_ai().state, EnemyAi.State.IDLE, "andere Gruppe erst beim Hilferuf")
	check(not a.get_ai().help_called, "volles Leben: kein Hilferuf")
	check_equal(a.get_speech(), "", "gemeinsamer Angriff ohne Sprechblase")
	_set_health(a, 65.0)
	_tick(0.1)
	check_equal(c.get_ai().state, EnemyAi.State.COMBAT, "Hilferuf holt die andere Gruppe")
	_clear()


# --- Startzone ---------------------------------------------------------------

## Banditenlager: Kein Hilferuf vom Rand eines Spawnbereichs erreicht den Rand
## eines anderen (Abstand der Mitten − beide Radien > Hilferuf-Radius), damit
## ein Ruf nicht alle Lagergruppen auf einmal zieht. Bereiche mit Route
## (#145, Patrouille): kürzester Abstand der Route (Strecken zwischen den
## Wegpunkten) zum Kreisrand des anderen Bereichs; läuft sie als Kolonne
## (#148), abzüglich des Seitenversatzes patrouille_versatz.
func test_banditenlager_abstaende() -> void:
	var camp := (load(CAMP_SCENE) as PackedScene).instantiate() as Node3D
	var areas: Array[EnemySpawnArea] = []
	for child in camp.get_node(^"Enemies").get_children():
		if child is EnemySpawnArea:
			areas.append(child)
	check(areas.size() >= 4, "drei Lagergruppen und die Patrouille")
	var radius := 0.0
	for id: StringName in [&"humanoid_nahkampf", &"humanoid_fernkampf", &"zauberwirker"]:
		radius = maxf(radius, AiProfileData.get_profile(id).hilferuf_radius)
	var routes := 0
	for i in areas.size():
		for j in range(i + 1, areas.size()):
			var a := areas[i]
			var b := areas[j]
			if b.has_route() and not a.has_route():
				var swap := a
				a = b
				b = swap
			var gap := 0.0
			if a.has_route():
				check(not b.has_route(), "höchstens eine Route je Paar")
				routes += 1
				gap = _route_distance(a, Vector2(b.position.x, b.position.z)) - b.radius
				if a.is_column():
					gap -= Data.konstante(&"patrouille_versatz", 1.0)
			else:
				gap = Vector2(a.position.x - b.position.x, a.position.z - b.position.z).length() - a.radius - b.radius
			check(gap > radius, "%s – %s: %.1f m Abstand von Rand zu Rand > %.0f m" % [a.name, b.name, gap, radius])
	check_equal(routes, 3, "Patrouille gegen alle drei Lagergruppen geprüft")
	camp.free()


## Kürzester waagerechter Abstand der Route von area (Strecken zwischen den
## Wegpunkten, lokale Gebietskoordinaten) zu point.
static func _route_distance(area: EnemySpawnArea, point: Vector2) -> float:
	var points: Array[Vector2] = []
	for marker in area.get_route_points():
		var local := area.transform * (marker.get_parent() as Node3D).transform * marker.position
		points.append(Vector2(local.x, local.z))
	var segments := points.size() if area.route_modus == EnemySpawnArea.RouteMode.RUNDLAUF else points.size() - 1
	var best := INF
	for i in segments:
		var closest := Geometry2D.get_closest_point_to_segment(point, points[i], points[(i + 1) % points.size()])
		best = minf(best, closest.distance_to(point))
	return best
