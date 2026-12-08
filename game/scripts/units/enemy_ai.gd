class_name EnemyAi
extends Node
## Gegner-KI, Grundverhalten (Ticket #37). Kindknoten „Ai“ von enemy.tscn.
## Entscheidungen trifft nur der Host (Network.is_host(); offline ist die
## eigene Instanz der Host). Auf Clients bleibt der Knoten untätig und hält
## nur die übertragenen Werte für Anzeige und Entwickler-Overlay.
##
## Zustände (state, übertragen):
## - Ruhe: steht oder wandert im Radius um den Ausgangspunkt (Profil „ruhe“).
##   Wahrnehmung alle ki_wahrnehmung_takt Sekunden: Ein feindlicher Gegner
##   bemerkt den nächsten lebenden Spieler im Aggro-Radius mit Sichtlinie
##   (Unit.LINE_OF_SIGHT_MASK), der für ihn nicht grau ist. Aggro-Radius
##   clamp(aggro_radius_grund + aggro_radius_pro_stufe × Unterschied,
##   aggro_radius_min, aggro_radius_max), Unterschied = Gegnerstufe −
##   Spielerstufe; getarnte Spieler mit den tarnung_radius_*-Werten. Neutrale
##   Gegner bemerken niemanden, sie kämpfen erst, wenn man sie angreift. Der
##   Spieler kommt mit Bedrohung 0 auf die Liste (UnitCombat.add_threat).
## - Kampf: greift das Ziel mit der höchsten Bedrohung an (current_target
##   kommt aus UnitCombat). Die KI schaltet nur auto_attacking ein (nicht bei
##   Zauberwirkern, Enemy.uses_auto_attack, #86); Schläge, Würfel und Rüstung
##   bleiben in UnitCaster und Combat. Nahkämpfer laufen heran, Fernkämpfer
##   und Zauberwirker halten fernkampf_abstand mit Sichtlinie und wechseln in
##   Nahkampfreichweite in den Nahkampf (Profil „nahkampf_wechsel“, sonst
##   weichen sie zurück). Wegfindung über den NavigationAgent3D „Navigation“
##   (NavMesh der Welt); ohne NavMesh (Tests) gerade Linie. Verlangsamung,
##   Beschleunigung (Sprint) und Festhalten gelten wie bei Spielern
##   (UnitCombat.can_move, Wert „movement_speed“, speed_factor).
##   Fähigkeiten (#85): im Zielwahl-Takt höchstens eine nach der
##   Prioritätenliste (EnemyAbilityUse, gegner_einsatz.csv) über
##   UnitCaster.host_use; Begründung in last_use. Zauber und Kanäle (#86):
##   Beim Start hält der Gegner an (außer castable_while_moving) und läuft
##   bis zum Ende des Zaubers nicht, er dreht sich nur zum Ziel. Beim
##   Zurückweichen startet er keinen Zauber (nur Sofort-Fähigkeiten).
## - Zurücklaufen: wenn der Gegner waagerecht weiter als „leine“ (ohne
##   Boss-Raum, #82) vom
##   Ausgangspunkt (Patrouille, #145: vom Ort des Kampfbeginns) ist, sein Ziel zuruecklaufen_kein_weg_s Sekunden weder
##   erreichen noch angreifen kann oder seine Bedrohungsliste leer ist (Tote
##   entfernt UnitCombat, Geflohene – weiter als ki_aktiv_radius oder nicht
##   mehr in der Welt – entfernt die KI). Er bekommt die versteckte Aura
##   „gegner_zuruecklaufen“ (unverwundbar; Treffer zeigen „Ausgewichen“,
##   Unit.is_evading), vergisst seine Liste und nimmt keine neuen Einträge
##   an (Unit.accepts_threat). Am Ausgangspunkt (Patrouille, #145: am
##   nächsten Wegpunkt): Aura entfernen, alle Auren
##   entfernen, Liste leeren, Leben füllen, Ziel und automatischen Angriff
##   zurücksetzen, Kampf verlassen, Ruhe (reset_done; #74 hängt hier die
##   Markierung ein).
## - Tot: keine Aktionen.
## - Flucht (#80, Profil flucht_ab_leben > 0, nie bei Bossen): Fällt das
##   Leben im Kampf unter flucht_ab_leben, flieht der Gegner einmal je Kampf
##   flucht_dauer_min bis flucht_dauer_max Sekunden mit Sprechblase
##   (flucht_spruch). Fluchtpunkte liegen flucht_strecke Meter entfernt in
##   zufälliger Richtung, aber weg vom Ziel mit der höchsten Bedrohung, auf
##   dem NavMesh und innerhalb der Leine (choose_flee_point). Tempo
##   lauftempo_kampf, Verlangsamung und Festhalten gelten. Keine Angriffe und
##   Fähigkeiten, nicht unverwundbar, keine Heilung, die Liste bleibt. Danach
##   zurück in den Kampf; Liste leer oder Leine überschritten: Zurücklaufen.
##
## Boss-Raum (#82, Profil raum_radius > 0) statt Leine: Der Boss bemerkt nur
## Spieler im Raum, Spieler außerhalb kommen von der Bedrohungsliste
## (wie Geflohene), er läuft nie aus dem Raum (Laufziel und Schritt am Rand
## begrenzt) und wird nie wegen der Leine zurückgesetzt. Wipe = Liste leer
## (alle tot oder draußen): Zurücklaufen und Zurücksetzen wie oben.
## Bosskampf (#82, Profil mit Phasen): Kampfbeginn und Kampfzeit gehen an
## BossEncounter (Kindknoten „Boss“, start_fight, advance), das beim
## Zurücksetzen (reset_done) Phase 1 setzt. Die Prioritätenliste der
## aktuellen Phase wählt EnemyAbilityUse.
##
## Patrouille (#145): Hat der Spawnbereich eine Route (set_route), läuft der
## Gegner in Ruhe ihre Wegpunkte mit lauftempo_wandern ab (Profil „ruhe“
## gilt dann nicht) und wartet an jedem patrouille_pause_min bis _max
## Sekunden; „hin und zurück“ kehrt am Ende um, „Rundlauf“ läuft vom letzten
## zum ersten. Er bemerkt Spieler unterwegs wie jeder ruhende Gegner und folgt
## Hilferufen (Zustand Ruhe). Die Leine misst vom Ort des Kampfbeginns
## (leash_center), auch für Fluchtpunkte; ohne Route ist das der
## Ausgangspunkt, das Verhalten also wie zuvor. Zurücklaufen führt zum
## nächsten Wegpunkt (return_point); danach setzt er die Route dort in der
## bisherigen Richtung fort. Außerhalb von ki_aktiv_radius ruht auch die
## Patrouille.
##
## Kolonne (#148): Hat die Spawngruppe gemeinsamer_angriff = ja, führt
## EnemyPatrol (Host) die Gegner des Bereichs als Kolonne. Nur der Anführer
## läuft die Route ab und pausiert; Folger bekommen von außen einen Platz
## (set_follow_target) und laufen in Ruhe dorthin (_step_follow) statt
## selbst die Route abzulaufen: mit lauftempo_wandern, weiter als
## FOLLOW_CATCH_UP vom Platz mit lauftempo_wandern × patrouille_aufholfaktor.
## Wahrnehmung, Hilferuf, Kampf, Leine und Rückkehr bleiben unverändert.
##
## Gemeinsames Angreifen: Gegner desselben Spawnbereichs, dessen Spawngruppe
## gemeinsamer_angriff = ja hat, teilen eine group_id (Host, nicht
## übertragen). Gerät einer in den Kampf, setzen alle ruhenden Mitglieder im
## Umkreis von gruppe_angriff_radius seine Gegner auf ihre Liste.
##
## Hilferuf (#80, Profil hilferuf): Fällt das Leben im Kampf unter
## hilferuf_ab_leben, ruft der Gegner einmal je Kampf mit Sprechblase
## (hilferuf_spruch) um Hilfe (call_for_help). Ruhende Gegner derselben
## Familie im Umkreis von hilferuf_radius, auch aus anderen Spawngruppen und
## Spawnbereichen, setzen seine Angreifer auf ihre Liste (join_fight, ohne
## selbst weiterzurufen); neutrale Gegner und Bosse kommen nie
## (answers_help). Getrennt vom gemeinsamen Angreifen: Das bleibt still,
## sofort beim Kampfbeginn und nur in der eigenen Spawngruppe.
##
## Leistung: Die KI arbeitet nur, wenn ein lebender Spieler näher als
## ki_aktiv_radius ist oder der Gegner kämpft bzw. zurückläuft (geprüft alle
## ACTIVITY_INTERVAL Sekunden). Wahrnehmung, Zielwahl und Wegsuche laufen in
## eigenen Takten mit zufälligem Startversatz je Gegner; nur die Bewegung
## läuft jedes Physikbild.
##
## Netzwerk: ServerSync des Gegners überträgt state, path (Laufweg), home
## (Ausgangspunkt) und last_use (zuletzt eingesetzte Fähigkeit). Wirkung,
## Effekte und Abklingzeiten der Fähigkeiten laufen über CastSync. Einziges
## Ereignis ist die Sprechblase (#80): Den Text würfelt der Host, das RPC
## Enemy.speak bringt ihn zu allen.

## Nach dem Zurücksetzen am Ausgangspunkt (Host). Haken für #74 (Markierung).
signal reset_done
## Der Zustand hat sich geändert (überall, auch durch Übertragung).
signal state_changed(new_state: int)

## FLEE (#80) steht hinten, damit die übertragenen Zahlen der übrigen
## Zustände gleich bleiben.
enum State { IDLE, COMBAT, RETURN, DEAD, FLEE }

const STATE_NAMES := {State.IDLE: "Ruhe", State.COMBAT: "Kampf", State.RETURN: "Zurücklaufen",
		State.DEAD: "Tot", State.FLEE: "Flucht"}
## Flucht (#80): so viele Würfe für einen Fluchtpunkt, danach flieht er nicht.
const FLEE_TRIES := 8
## Flucht: Ein Fluchtpunkt muss mindestens so viele Meter entfernt sein.
const FLEE_MIN_STEP := 2.0
## Flucht: Fluchtpunkte liegen so viele Meter innerhalb der Leine.
const FLEE_LEASH_MARGIN := 1.0
const RETURN_AURA: AuraData = preload("res://data/auras/gegner_zuruecklaufen.tres")
## Sekunden zwischen zwei Prüfungen, ob die KI aktiv ist.
const ACTIVITY_INTERVAL := 0.5
## Waagerechter Abstand in Metern, ab dem ein Ziel als erreicht gilt.
const ARRIVE_DISTANCE := 0.5
## Nahkampf: Der Gegner bleibt bei diesem Abstand (Rand zu Rand) stehen und
## läuft erst wieder los, wenn das Ziel weiter als CHASE_RESUME weg ist.
const CHASE_STOP := 1.0
const CHASE_RESUME := 2.5
## Fernkampf: so viele Meter innerhalb von fernkampf_abstand bleibt er stehen;
## erst außerhalb von fernkampf_abstand − RANGED_RESUME läuft er nach.
const RANGED_STOP := 2.0
const RANGED_RESUME := 0.5
## Fernkämpfer ohne Nahkampfwechsel weichen so weit über die
## Nahkampfreichweite hinaus zurück.
const BACK_OFF := 4.0
## Ziel-Änderung in Metern, ab der der Weg neu gesucht wird.
const REPATH_DISTANCE := 0.75
## Endet der Weg zum Ziel weiter als so viele Meter (waagerecht) vom Ziel
## entfernt, gilt es als nicht erreichbar („kein Weg“).
const REACH_TOLERANCE := 1.5
## Zurücklaufen: Endet der Weg so nah am Ausgangspunkt, gilt er als erreicht.
const HOME_TOLERANCE := 2.0
## Drehgeschwindigkeit in Grad pro Sekunde.
const TURN_SPEED_DEG := 720.0
## Zurücklaufen: Ist der Gegner nach (Weg / Tempo) × RETURN_TIMEOUT_FACTOR +
## RETURN_TIMEOUT_EXTRA Sekunden nicht angekommen, wird er zurückgesetzt.
const RETURN_TIMEOUT_FACTOR := 2.0
const RETURN_TIMEOUT_EXTRA := 5.0
## Kolonne (#148): Weiter als so viele Meter vom Platz holt ein Folger mit
## patrouille_aufholfaktor auf.
const FOLLOW_CATCH_UP := 1.5
## Kolonne (#148): Ziel-Änderung in Metern, ab der ein Folger neu losläuft.
const FOLLOW_REPATH := 0.25

## Übertragen: Zustand (State).
@export var state: int = State.IDLE:
	set(value):
		if value == state:
			return
		state = value
		state_changed.emit(value)
## Übertragen: aktueller Laufweg (leer = steht).
@export var path := PackedVector3Array()
## Übertragen: Ausgangspunkt (Erscheinungsort).
@export var home := Vector3.ZERO
## Übertragen: zuletzt eingesetzte Fähigkeit mit Begründung (#85, Overlay),
## z. B. „Anspringen: ziel_abstand_min 8 ≤ 12,4“; leer = noch keine.
@export var last_use := ""

## Host: Gruppe für gemeinsames Angreifen (0 = keine).
var group_id := 0
## Host (#80): In diesem Kampf schon um Hilfe gerufen bzw. geflohen (je
## einmal je Kampf; zurückgesetzt beim Kampfbeginn).
var help_called := false
var has_fled := false
## Host: Blickrichtung am Ausgangspunkt.
var home_yaw := 0.0
## Host: KI arbeitet gerade (Spieler in der Nähe, Kampf oder Zurücklaufen).
var active := false
## Host (#145): Route der Patrouille (Wegpunkte in Weltkoordinaten; leer =
## keine Patrouille), Laufweise und aktueller Wegpunkt (erreicht bzw. Start).
var route := PackedVector3Array()
var route_loop := false
var route_index := 0
## Host (#145): Laufrichtung auf der Route (+1 vorwärts, −1 rückwärts).
var route_dir := 1
## Host (#145): Mitte der Leine = Ort bei Kampfbeginn (ohne Route der
## Ausgangspunkt).
var leash_center := Vector3.ZERO
## Host (#148): Rolle in der Kolonne (EnemyPatrol): −1 = keine, 0 = Anführer,
## k = Folger Nr. k. Nur für Anzeigen (Overlay F8), nicht übertragen.
var column_role := -1
## Nur für Tests: Erreichbarkeit des Ziels erzwingen (1 = ja, 0 = nein,
## −1 = NavigationAgent fragen).
var reachable_override := -1

var _enemy: Enemy = null
var _agent: NavigationAgent3D = null
var _rng := RandomNumberGenerator.new()
var _home_set := false
var _activity_timer := 0.0
var _perception_timer := 0.0
var _decision_timer := 0.0
var _path_timer := 0.0
var _nav_ready := false
## Bewegung: Ziel (Punkt), Tempo, Verlangsamung beachten.
var _moving := false
var _move_target := Vector3.ZERO
var _move_speed := 0.0
var _ignore_slow := false
## Verfolgung im Kampf: Ziel-Einheit und Abstand, bei dem angehalten wird.
var _chase: Unit = null
var _chase_stop := 0.0
var _wander_wait := 0.0
var _no_path_time := 0.0
var _reachable := true
var _return_time := 0.0
var _return_limit := 0.0
## Zurücklaufen (#145): Ziel (Ausgangspunkt bzw. Wegpunkt) und Index des
## Wegpunkts (−1 = Ausgangspunkt).
var _return_target := Vector3.ZERO
var _return_index := -1
## Kolonne (#148): Platz des Folgers (Vector3) oder null (kein Folger).
var _follow_target: Variant = null
## Patrouille (#145): läuft gerade zum Wegpunkt _patrol_target.
var _patrol_walking := false
var _patrol_target := 0
## Fernkämpfer ohne Nahkampfwechsel weicht gerade zurück (#86: kein Zauber).
var _backing_off := false
## Flucht (#80): vergangene und geplante Dauer in Sekunden.
var _flee_time := 0.0
var _flee_limit := 0.0


func _ready() -> void:
	_enemy = get_parent() as Enemy
	_agent = _enemy.get_node_or_null(^"Navigation") as NavigationAgent3D if _enemy != null else null
	_rng.randomize()
	# Zufälliger Startversatz, damit nicht alle Gegner im selben Bild denken.
	_activity_timer = _rng.randf() * ACTIVITY_INTERVAL
	_perception_timer = _rng.randf() * Data.konstante(&"ki_wahrnehmung_takt", 0.25)
	_decision_timer = _rng.randf() * Data.konstante(&"ki_ziel_takt", 0.2)
	set_physics_process(Network.is_host())
	if Network.is_host() and _enemy != null and not _home_set:
		set_home(_enemy.global_transform)
	if _enemy != null and _enemy.get_ai_profile().ruhe == AiProfileData.Rest.WANDER:
		_wander_wait = _enemy.get_ai_profile().wander_pause(_rng)


func _physics_process(delta: float) -> void:
	step(delta)


# --- Öffentlich --------------------------------------------------------------

## Host: Ausgangspunkt und Blickrichtung setzen (Spawn-Manager beim Erscheinen).
func set_home(at: Transform3D) -> void:
	home = at.origin
	leash_center = home
	var forward := -at.basis.z
	home_yaw = atan2(-forward.x, -forward.z) if Vector2(forward.x, forward.z).length() > 0.001 else 0.0
	_home_set = true


## Host (#145): Route setzen (Spawn-Manager). points in Weltkoordinaten
## (mindestens 2, sonst keine Patrouille), loop = Rundlauf, start = Wegpunkt,
## an dem der Gegner steht. Richtung vorwärts; am letzten Punkt bei „hin und
## zurück“ rückwärts.
func set_route(points: PackedVector3Array, loop: bool, start: int) -> void:
	route = points if points.size() >= 2 else PackedVector3Array()
	route_loop = loop
	route_index = posmod(start, route.size()) if not route.is_empty() else 0
	route_dir = -1 if not loop and not route.is_empty() and route_index == route.size() - 1 else 1
	_patrol_walking = false
	if _enemy != null and not route.is_empty():
		# Zufällige Startpause: zwei Gegner derselben Route laufen versetzt.
		_wander_wait = _enemy.get_ai_profile().patrol_pause(_rng)


## Host (#145): Ist der Gegner eine Patrouille (Route mit Wegpunkten)?
func has_route() -> bool:
	return not route.is_empty()


## Host (#145): Ziel des Zurücklaufens: der nächste Wegpunkt der Route
## (waagerecht gemessen), ohne Route der Ausgangspunkt.
func return_point() -> Vector3:
	var index := nearest_route_index(_enemy.global_position) if _enemy != null else -1
	return route[index] if index >= 0 else home


## Index des Wegpunkts, der point waagerecht am nächsten liegt (−1 = keine
## Route).
func nearest_route_index(point: Vector3) -> int:
	var best := -1
	var best_distance := INF
	for i in route.size():
		var distance := _horizontal_distance(point, route[i])
		if distance < best_distance:
			best = i
			best_distance = distance
	return best


## Nächster Wegpunkt ab route_index in Richtung route_dir (#145). „Hin und
## zurück“ dreht am Ende die Richtung um (route_dir ändert sich dabei),
## „Rundlauf“ springt vom letzten zum ersten.
func advance_route() -> int:
	var count := route.size()
	if count == 0:
		return 0
	if route_loop:
		return posmod(route_index + route_dir, count)
	var next := route_index + route_dir
	if next < 0 or next >= count:
		route_dir = -route_dir
		next = route_index + route_dir
	return clampi(next, 0, count - 1)


## Host (#145): Läuft der Gegner gerade als Patrouille zu einem Wegpunkt?
func is_patrolling() -> bool:
	return state == State.IDLE and _patrol_walking and _moving


## Host (#148): Platz in der Kolonne setzen (EnemyPatrol). point = Vector3:
## Der Gegner folgt in Ruhe diesem Punkt statt die Route abzulaufen (steht
## er schon dort, bleibt er stehen); null = kein Folger (Anführer bzw. allein,
## läuft die eigene Route ab).
func set_follow_target(point: Variant) -> void:
	if point == null:
		if _follow_target != null:
			_follow_target = null
			_patrol_walking = false
			if state == State.IDLE:
				_stop()
		return
	_follow_target = point as Vector3


## Host (#148): Ist der Gegner Folger in einer Kolonne?
func is_following() -> bool:
	return _follow_target != null


## Host (#148): Platz des Folgers oder null.
func get_follow_target() -> Variant:
	return _follow_target


## Host (#148): Führung übernehmen: Wegpunkt index (zuletzt erreicht) und
## Richtung dir des bisherigen Anführers, ohne Pause weiter zum nächsten.
func take_lead(index: int, dir: int) -> void:
	_follow_target = null
	if route.is_empty():
		return
	route_index = clampi(index, 0, route.size() - 1)
	route_dir = -1 if dir < 0 else 1
	_patrol_walking = false
	_wander_wait = 0.0
	if state == State.IDLE:
		_stop()


## Host (#148): point auf das NavMesh setzen (ohne NavMesh unverändert).
func snap_to_navigation(point: Vector3) -> Vector3:
	return _snap_to_navigation(point)


## Host (#145): Mitte der Leine für Anzeigen: im Kampf, auf der Flucht und
## beim Zurücklaufen leash_center; in Ruhe bei einer Patrouille die eigene
## Stelle (dort begänne der Kampf), sonst der Ausgangspunkt.
func get_leash_center() -> Vector3:
	if has_route() and state == State.IDLE and _enemy != null:
		return _enemy.global_position
	return leash_center


## Für Tests: Zufall mit festem Startwert.
func set_seed(value: int) -> void:
	_rng.seed = value


## Name des Zustands für Anzeigen („Ruhe“, „Kampf“ …).
func get_state_name() -> String:
	return STATE_NAMES.get(state, "?")


## Host: Sekunden, die das Ziel schon nicht erreichbar ist.
func get_no_path_time() -> float:
	return _no_path_time


## Host: Läuft der Gegner gerade (Weg, Wandern, Zurücklaufen)?
func is_moving() -> bool:
	return _moving


## Host: Ein Schritt der KI (Physikbild bzw. Tests).
func step(delta: float) -> void:
	if not Network.is_host() or _enemy == null or not _enemy.is_inside_tree():
		return
	if _enemy.is_dead():
		if state != State.DEAD:
			state = State.DEAD
			_stop()
		return
	if state == State.DEAD:
		state = State.IDLE
	_activity_timer -= delta
	if _activity_timer <= 0.0:
		_activity_timer += ACTIVITY_INTERVAL
		active = _compute_active()
		_nav_ready = _navigation_available()
	if not active:
		return
	match state:
		State.IDLE:
			_step_idle(delta)
		State.COMBAT:
			_step_combat(delta)
		State.RETURN:
			_step_return(delta)
		State.FLEE:
			_step_flee(delta)
	_move(delta)
	_path_timer -= delta
	if _path_timer <= 0.0:
		_path_timer += Data.konstante(&"ki_ziel_takt", 0.2)
		_update_path()


## Host: Aktivität sofort neu prüfen (Tests, Spawn).
func refresh_activity() -> void:
	active = _compute_active()
	_nav_ready = _navigation_available()
	_activity_timer = ACTIVITY_INTERVAL


## Host: von außen in den Kampf ziehen (gemeinsames Angreifen), ohne selbst
## weitere Gruppenmitglieder zu rufen.
func join_fight(attackers: Array[Unit]) -> void:
	if not Network.is_host() or state != State.IDLE or _enemy.is_dead():
		return
	var combat := _enemy.get_combat()
	for attacker in attackers:
		combat.add_threat(attacker, 0.0)
	if not combat.get_threat().is_empty():
		_enter_combat(false)


## Host (#80): Hilferuf mit Sprechblase (hilferuf_spruch). Ruhende Gegner,
## die dem Ruf folgen (answers_help), setzen die Angreifer dieses Gegners auf
## ihre Liste. Gibt diese Gegner zurück. Zählt als „gerufen“ für diesen
## Kampf, auch wenn niemand kommt.
func call_for_help() -> Array[Enemy]:
	var joined: Array[Enemy] = []
	if not Network.is_host() or _enemy == null or _enemy.is_dead():
		return joined
	help_called = true
	var profile := _enemy.get_ai_profile()
	_enemy.say_line(profile.hilferuf_spruch, _rng)
	var attackers := _threat_units()
	if attackers.is_empty():
		return joined
	for unit in Unit.all_units(get_tree()):
		var other := unit as Enemy
		if other == null or not answers_help(_enemy, other, profile.hilferuf_radius):
			continue
		other.get_ai().join_fight(attackers)
		if other.get_ai().state == State.COMBAT:
			joined.append(other)
	return joined


## Folgt other dem Hilferuf von caller (#80)? Nur ruhende, lebende Gegner mit
## KI derselben Familie (gegner.csv), die feindlich sind (nicht neutral) und
## keine Bosse, im Umkreis von radius Metern (ohne Sichtlinie). Die
## Spawngruppe spielt keine Rolle.
static func answers_help(caller: Enemy, other: Enemy, radius: float) -> bool:
	if other == null or caller == null or other == caller or other.is_dead() or other.get_ai() == null:
		return false
	if other.get_ai().state != State.IDLE:
		return false
	if other.get_base_reaction() != Unit.Reaction.HOSTILE:
		return false
	if other.get_rank() == Unit.Rank.BOSS or other.is_boss_encounter():
		return false
	if caller.get_family() == &"" or other.get_family() != caller.get_family():
		return false
	return other.global_position.distance_to(caller.global_position) <= radius


## Liegt point im Boss-Raum (#82)? Ohne Raum immer ja. Waagerecht gemessen
## vom Ausgangspunkt.
func is_in_room(point: Vector3) -> bool:
	var profile := _enemy.get_ai_profile() if _enemy != null else null
	if profile == null or not profile.has_room():
		return true
	return _horizontal_distance(point, home) <= profile.raum_radius


## point auf den Boss-Raum begrenzen (#82): Liegt er draußen, der Punkt am
## Rand in seiner Richtung (abzüglich Körperradius). Ohne Raum unverändert.
func clamp_to_room(point: Vector3) -> Vector3:
	var profile := _enemy.get_ai_profile() if _enemy != null else null
	if profile == null or not profile.has_room():
		return point
	var offset := Vector2(point.x - home.x, point.z - home.z)
	var limit := maxf(0.0, profile.raum_radius - _enemy.get_body_radius())
	if offset.length() <= limit:
		return point
	offset = offset.normalized() * limit
	return Vector3(home.x + offset.x, point.y, home.z + offset.y)


## Host: sofort zurücklaufen (Tests, Entwickler).
func start_return() -> void:
	if Network.is_host() and state != State.DEAD and state != State.RETURN:
		_start_return()


# --- Regeln (rein, für Tests und Overlay) ------------------------------------

## Aggro-Radius für einen Spieler: clamp(Grund + pro Stufe × Unterschied,
## min, max), Unterschied = Gegnerstufe − Spielerstufe.
static func aggro_radius(enemy_level: int, player_level: int) -> float:
	var diff := float(enemy_level - player_level)
	return clampf(Data.konstante(&"aggro_radius_grund", 20.0) + Data.konstante(&"aggro_radius_pro_stufe", 1.0) * diff,
			Data.konstante(&"aggro_radius_min", 5.0), Data.konstante(&"aggro_radius_max", 40.0))


## Entdeckungsradius für getarnte Spieler (tarnung_radius_*).
static func stealth_radius(enemy_level: int, player_level: int) -> float:
	var diff := float(enemy_level - player_level)
	return clampf(Data.konstante(&"tarnung_radius_grund", 5.0) + Data.konstante(&"tarnung_radius_pro_stufe", 0.5) * diff,
			Data.konstante(&"tarnung_radius_min", 1.0), Data.konstante(&"tarnung_radius_max", 10.0))


## Radius, in dem ein Gegner den Spieler bemerkt (getarnt oder nicht).
static func detection_radius(enemy_level: int, player_level: int, stealthed: bool) -> float:
	return stealth_radius(enemy_level, player_level) if stealthed else aggro_radius(enemy_level, player_level)


## Faktor auf das Lauftempo (#85): Wert „movement_speed“ / 100. Er enthält
## Verlangsamung (UnitCombat legt sie als Modifikator darauf) und
## Beschleunigung (z. B. Aura „gegner_sprint“ +50). Ohne Werte 1.
static func speed_factor(unit: Unit) -> float:
	var stats := unit.get_stats() if unit != null else null
	if stats == null:
		return 1.0
	return maxf(0.0, stats.get_value(&"movement_speed") / 100.0)


## Grau für den Spieler (stufe_grau_bis, wie Farbe und Erfahrung): greift
## nicht von selbst an.
static func is_grey(enemy_level: int, player_level: int) -> bool:
	return LevelRules.is_trivial(enemy_level, player_level)


## Host: Spieler, den der Gegner gerade bemerkt (nächster im Radius mit
## Sichtlinie), oder null. Neutrale und freundliche Gegner bemerken niemanden.
func find_aggro_target() -> Unit:
	if _enemy == null or _enemy.get_base_reaction() != Unit.Reaction.HOSTILE:
		return null
	var best: Unit = null
	var best_distance := INF
	for unit in Unit.all_units(get_tree()):
		if not unit.is_player_unit() or unit.is_dead():
			continue
		if is_grey(_enemy.get_level(), unit.get_level()):
			continue
		if not is_in_room(unit.global_position):
			continue
		var distance := _enemy.global_position.distance_to(unit.global_position)
		if distance >= best_distance:
			continue
		if distance > detection_radius(_enemy.get_level(), unit.get_level(), unit.is_stealthed()):
			continue
		if not _enemy.has_line_of_sight_to(unit):
			continue
		best = unit
		best_distance = distance
	return best


# --- Zustände ----------------------------------------------------------------

func _step_idle(delta: float) -> void:
	var combat := _enemy.get_combat()
	# Angegriffen (Schaden, Aura, Spott …): Kampf.
	if not combat.get_threat().is_empty():
		_enter_combat(true)
		return
	_perception_timer -= delta
	if _perception_timer <= 0.0:
		_perception_timer += Data.konstante(&"ki_wahrnehmung_takt", 0.25)
		var noticed := find_aggro_target()
		if noticed != null:
			combat.add_threat(noticed, 0.0)
			if not combat.get_threat().is_empty():
				_enter_combat(true)
				return
	if _follow_target != null:
		_step_follow(delta)
		return
	if has_route():
		_step_patrol(delta)
		return
	if _enemy.get_ai_profile().ruhe == AiProfileData.Rest.WANDER and not _moving:
		_wander_wait -= delta
		if _wander_wait <= 0.0:
			_start_wander()


func _step_combat(delta: float) -> void:
	var combat := _enemy.get_combat()
	_perception_timer -= delta
	if _perception_timer <= 0.0:
		_perception_timer += Data.konstante(&"ki_wahrnehmung_takt", 0.25)
		_drop_fled()
	if combat.get_threat().is_empty():
		_start_return()
		return
	var profile := _enemy.get_ai_profile()
	if not profile.has_room() and _horizontal_distance(_enemy.global_position, leash_center) > profile.leine:
		_start_return()
		return
	_check_health_events()
	if state != State.COMBAT:
		return
	var boss := _boss()
	if boss != null:
		boss.advance(delta)
	var target := _enemy.current_target
	if target == null or target.is_dead():
		return
	_decision_timer -= delta
	if _decision_timer <= 0.0:
		_decision_timer += Data.konstante(&"ki_ziel_takt", 0.2)
		if _is_casting_still():
			# Zauber läuft (#86): stehen bleiben, nur zum Ziel drehen (nicht bei
			# einer Warnfläche, #90).
			_stop()
		else:
			_decide(target)
			_use_abilities(target)
	_update_no_path(delta, target)
	if _no_path_time >= Data.konstante(&"zuruecklaufen_kein_weg_s", 10.0):
		_start_return()
		return
	if not _moving:
		_turn_towards(target.global_position, delta)


func _step_return(delta: float) -> void:
	_return_time += delta
	var distance := _horizontal_distance(_enemy.global_position, _return_target)
	# Am Ende des Weges (NavMesh) knapp neben dem Ziel zählt auch.
	var arrived := distance <= ARRIVE_DISTANCE or (not _moving and distance <= HOME_TOLERANCE)
	if arrived or _return_time > _return_limit:
		if not arrived:
			# Kein Weg zurück: an den Ausgangspunkt (Patrouille: Wegpunkt) setzen.
			var yaw := home_yaw if _return_index < 0 else _enemy.rotation.y
			_enemy.host_move_to(Transform3D(Basis(Vector3.UP, yaw), _return_target))
		_reset()
	elif not _moving:
		_set_move(_return_target, _enemy.get_ai_profile().lauftempo_zurueck, true)


func _enter_combat(alert_group: bool) -> void:
	state = State.COMBAT
	active = true
	# Leine ab hier (#145); ohne Route bleibt sie am Ausgangspunkt.
	leash_center = _enemy.global_position if has_route() else home
	_patrol_walking = false
	# Kolonne (#148): Wer kämpft, löst sich; EnemyPatrol reiht ihn später ein.
	_follow_target = null
	help_called = false
	has_fled = false
	_no_path_time = 0.0
	_reachable = true
	_decision_timer = 0.0
	_stop()
	_enemy.auto_attacking = _enemy.uses_auto_attack()
	var boss := _boss()
	if boss != null:
		boss.start_fight()
	if alert_group:
		_alert_group()


## Gemeinsames Angreifen: ruhende Mitglieder derselben Gruppe im Umkreis
## setzen die Gegner dieses Gegners auf ihre Liste.
func _alert_group() -> void:
	if group_id == 0:
		return
	var attackers := _threat_units()
	if attackers.is_empty():
		return
	var radius := Data.konstante(&"gruppe_angriff_radius", 10.0)
	for unit in Unit.all_units(get_tree()):
		var other := unit as Enemy
		if other == null or other == _enemy or other.is_dead() or other.get_ai() == null:
			continue
		if other.get_ai().group_id != group_id:
			continue
		if other.global_position.distance_to(_enemy.global_position) > radius:
			continue
		other.get_ai().join_fight(attackers)


## Einheiten auf der Bedrohungsliste (Angreifer).
func _threat_units() -> Array[Unit]:
	var attackers: Array[Unit] = []
	for key: String in _enemy.get_combat().get_threat():
		var unit := Unit.from_path(get_tree(), NodePath(key))
		if unit != null:
			attackers.append(unit)
	return attackers


## Lebensanteil in Prozent (0 bis 100).
func _health_percent() -> float:
	var stats := _enemy.get_stats()
	if stats == null or stats.max_health <= 0.0:
		return 100.0
	return stats.health / stats.max_health * 100.0


## Hilferuf und Flucht (#80) nach dem Leben, je einmal je Kampf.
func _check_health_events() -> void:
	var profile := _enemy.get_ai_profile()
	var percent := _health_percent()
	if profile.hilferuf and not help_called and percent < profile.hilferuf_ab_leben:
		call_for_help()
	if not has_fled and percent < profile.flucht_ab_leben and can_flee():
		# Fliehende rufen auch, wenn sie es noch nicht getan haben.
		if profile.hilferuf and not help_called:
			call_for_help()
		start_flee()


# --- Flucht (#80) ------------------------------------------------------------

## Flieht dieser Gegner überhaupt? Profil mit flucht_ab_leben > 0 und kein
## Boss (Rang boss oder Bosskampf mit Phasen), egal was im Profil steht.
func can_flee() -> bool:
	if _enemy == null or _enemy.get_rank() == Unit.Rank.BOSS or _enemy.is_boss_encounter():
		return false
	return _enemy.get_ai_profile().has_flight()


## Host: Flucht beginnen (Kampf → Flucht), einmal je Kampf. Bricht einen
## Zauber ab, schaltet den automatischen Angriff aus, sagt flucht_spruch und
## läuft zu einem Fluchtpunkt (choose_flee_point). Findet sich keiner, flieht
## der Gegner in diesem Kampf nicht. Gibt zurück, ob er flieht.
func start_flee() -> bool:
	if not Network.is_host() or state != State.COMBAT or not can_flee() or _enemy.is_dead():
		return false
	has_fled = true
	var point: Variant = choose_flee_point()
	if point == null:
		return false
	var profile := _enemy.get_ai_profile()
	var caster := _enemy.get_caster_node()
	if caster != null and caster.is_casting():
		caster.host_cancel(UnitCaster.Result.INTERRUPTED)
	state = State.FLEE
	_flee_time = 0.0
	_flee_limit = profile.flight_duration(_rng)
	_enemy.auto_attacking = false
	_backing_off = false
	_stop()
	_set_move(point, profile.lauftempo_kampf, false)
	_enemy.say_line(profile.flucht_spruch, _rng)
	return true


## Host: geplante Dauer der laufenden Flucht in Sekunden (0 = keine).
func get_flee_limit() -> float:
	return _flee_limit if state == State.FLEE else 0.0


## Richtung weg vom Ziel mit der höchsten Bedrohung (waagerecht, x/z als
## Vector2, Länge 1). Ohne Ziel: entgegen der Blickrichtung.
func flee_direction() -> Vector2:
	var combat := _enemy.get_combat()
	var target := combat.get_threat_target() if combat != null else null
	if target == null:
		target = _enemy.current_target
	var away := Vector2.ZERO
	if target != null:
		away = Vector2(_enemy.global_position.x - target.global_position.x,
				_enemy.global_position.z - target.global_position.z)
	if away.length() < 0.01:
		var facing := _enemy.get_facing()
		away = Vector2(-facing.x, -facing.z)
	return away.normalized() if away.length() > 0.0001 else Vector2(0, 1)


## Host: zufälliger Fluchtpunkt flucht_strecke Meter entfernt, aus der
## Hälfte weg vom Ziel mit der höchsten Bedrohung (±90 Grad um
## flee_direction), auf das NavMesh gesetzt und auf die Leine (abzüglich
## FLEE_LEASH_MARGIN) begrenzt. Bis zu FLEE_TRIES Würfe; ein Punkt zählt nur,
## wenn er mindestens FLEE_MIN_STEP entfernt ist und weiter weg vom Ziel
## führt. Gibt den Punkt oder null zurück.
func choose_flee_point() -> Variant:
	var profile := _enemy.get_ai_profile()
	var position := _enemy.global_position
	var away := flee_direction()
	var base := atan2(away.y, away.x)
	for i in FLEE_TRIES:
		var angle := base + _rng.randf_range(-PI / 2.0, PI / 2.0)
		var point := position + Vector3(cos(angle), 0.0, sin(angle)) * profile.flucht_strecke
		point = _clamp_to_leash(point)
		point = clamp_to_room(_snap_to_navigation(point))
		var offset := Vector2(point.x - position.x, point.z - position.z)
		if offset.length() < FLEE_MIN_STEP or offset.normalized().dot(away) <= 0.0:
			continue
		if _horizontal_distance(point, leash_center) > profile.leine:
			continue
		return point
	return null


## point waagerecht auf die Leine um leash_center (Ausgangspunkt bzw. Ort des
## Kampfbeginns, #145) begrenzen (abzüglich FLEE_LEASH_MARGIN).
func _clamp_to_leash(point: Vector3) -> Vector3:
	var offset := Vector2(point.x - leash_center.x, point.z - leash_center.z)
	var limit := maxf(0.0, _enemy.get_ai_profile().leine - FLEE_LEASH_MARGIN)
	if offset.length() <= limit:
		return point
	offset = offset.normalized() * limit
	return Vector3(leash_center.x + offset.x, point.y, leash_center.z + offset.y)


## Flucht: laufen, bis die Dauer um ist, dann zurück in den Kampf. Kommt er
## vorher an, läuft er den nächsten Fluchtweg. Liste leer oder Leine
## überschritten: Zurücklaufen wie im Kampf. Nicht unverwundbar, keine
## Heilung, keine Angriffe und Fähigkeiten.
func _step_flee(delta: float) -> void:
	_flee_time += delta
	_perception_timer -= delta
	if _perception_timer <= 0.0:
		_perception_timer += Data.konstante(&"ki_wahrnehmung_takt", 0.25)
		_drop_fled()
	var combat := _enemy.get_combat()
	if combat.get_threat().is_empty():
		_start_return()
		return
	var profile := _enemy.get_ai_profile()
	if _horizontal_distance(_enemy.global_position, leash_center) > profile.leine:
		_start_return()
		return
	if _flee_time >= _flee_limit:
		_end_flee()
		return
	if not _moving:
		_decision_timer -= delta
		if _decision_timer <= 0.0:
			_decision_timer += Data.konstante(&"ki_ziel_takt", 0.2)
			var point: Variant = choose_flee_point()
			if point != null:
				_set_move(point, profile.lauftempo_kampf, false)


## Ende der Flucht: zurück in den Kampf (Ziel nach Bedrohung).
func _end_flee() -> void:
	_stop()
	state = State.COMBAT
	_flee_limit = 0.0
	_decision_timer = 0.0
	_no_path_time = 0.0
	_reachable = true
	_enemy.auto_attacking = _enemy.uses_auto_attack()


func _start_return() -> void:
	state = State.RETURN
	var combat := _enemy.get_combat()
	_enemy.auto_attacking = false
	_enemy.current_target = null
	var caster := _enemy.get_caster_node()
	if caster != null:
		caster.host_cancel(UnitCaster.Result.INTERRUPTED)
	# Liste vergessen (die Spieler verlassen den Kampf), Schwächungen weg,
	# dann unverwundbar.
	combat.clear_threat()
	combat.remove_all_auras()
	combat.apply_aura(RETURN_AURA, _enemy)
	_no_path_time = 0.0
	_return_time = 0.0
	_patrol_walking = false
	# Keine Verfolgung mehr: Sonst bliebe er am Ende des Rückwegs stehen (beim
	# Verfolgen hält _move dort nicht an) und würde erst nach _return_limit
	# an das Ziel gesetzt.
	_chase = null
	# Ziel (#145): nächster Wegpunkt der Route, sonst der Ausgangspunkt.
	_return_index = nearest_route_index(_enemy.global_position)
	_return_target = route[_return_index] if _return_index >= 0 else home
	var speed := maxf(0.1, _enemy.get_ai_profile().lauftempo_zurueck)
	_return_limit = _horizontal_distance(_enemy.global_position, _return_target) / speed * RETURN_TIMEOUT_FACTOR \
			+ RETURN_TIMEOUT_EXTRA
	_set_move(_return_target, speed, true)


## Am Ausgangspunkt (Patrouille: Wegpunkt): alles zurücksetzen, Ruhe.
func _reset() -> void:
	_stop()
	var combat := _enemy.get_combat()
	combat.remove_aura(RETURN_AURA.id)
	combat.remove_all_auras()
	# Besonderheiten des Rangs (#79) bleiben dauerhaft.
	_enemy.apply_rank_auras()
	combat.leave_combat()
	var stats := _enemy.get_stats()
	if stats != null:
		stats.refill()
	_enemy.current_target = null
	_enemy.auto_attacking = false
	_no_path_time = 0.0
	state = State.IDLE
	if has_route():
		# Patrouille (#145): am erreichten Wegpunkt in der bisherigen Richtung
		# weiter, nach der üblichen Pause.
		if _return_index >= 0:
			route_index = _return_index
		_patrol_walking = false
		_wander_wait = _enemy.get_ai_profile().patrol_pause(_rng)
	else:
		_enemy.rotation.y = home_yaw
		_wander_wait = _enemy.get_ai_profile().wander_pause(_rng)
	_return_index = -1
	reset_done.emit()


# --- Kampf -------------------------------------------------------------------

## Zielwahl und Weg: heranlaufen, Abstand halten oder stehen bleiben.
func _decide(target: Unit) -> void:
	var profile := _enemy.get_ai_profile()
	var melee := Data.konstante(&"nahkampf_reichweite", 5.0)
	var distance := _enemy.distance_to_unit(target)
	_enemy.auto_attacking = _enemy.uses_auto_attack()
	_backing_off = false
	_reachable = _compute_reachable(target)
	if _enemy.is_ranged_attacker():
		if distance <= melee:
			if profile.nahkampf_wechsel:
				_chase_melee(target, distance)
			else:
				# Zurückweichen auf Schussabstand, solange nicht schießen
				# und nicht zaubern (#86).
				_enemy.auto_attacking = false
				_backing_off = true
				var away := _enemy.global_position - target.global_position
				away.y = 0.0
				away = away.normalized() if away.length() > 0.01 else -_enemy.get_facing()
				_set_move(target.global_position + away * (melee + BACK_OFF + _enemy.get_body_radius()
						+ target.get_body_radius()), profile.lauftempo_kampf, false)
			return
		var in_range := distance <= profile.fernkampf_abstand - (RANGED_STOP if _moving else RANGED_RESUME)
		if in_range and _enemy.has_line_of_sight_to(target):
			_stop()
		else:
			_set_chase(target, profile.fernkampf_abstand - RANGED_STOP)
		return
	_chase_melee(target, distance)


## Fähigkeiten (#85): höchstens eine je Zielwahl-Takt nach der
## Prioritätenliste (EnemyAbilityUse). Nicht bei Betäubung/Umwerfen
## (can_act) und nicht während eines Zaubers. Der globale Cooldown und die
## Abklingzeiten prüft UnitCaster.check, ebenso gesperrte Schulen und Stille;
## dazwischen läuft der automatische Angriff weiter (Zauberwirker warten).
## Zauber und Kanäle (#86): nicht beim Zurückweichen; beim Start anhalten.
func _use_abilities(target: Unit) -> void:
	if not Network.is_host() or state != State.COMBAT:
		return
	var combat := _enemy.get_combat()
	var caster := _enemy.get_caster_node()
	if caster == null or combat == null or not combat.can_act() or caster.is_casting():
		return
	if caster.get_gcd().x > 0.0:
		return
	var choice := EnemyAbilityUse.choose(_enemy, target, [], not _backing_off)
	if choice.is_empty():
		return
	var result := caster.host_use(choice["ability"], choice["target"])
	if int(result[0]) == AbilityError.Code.OK:
		last_use = str(choice["reason"])
		if _is_casting_still():
			_stop()


## Läuft ein Zauber oder Kanal, bei dem der Gegner stehen muss (#86)?
func _is_casting_still() -> bool:
	var caster := _enemy.get_caster_node()
	if caster == null or not caster.is_casting():
		return false
	var info := caster.get_cast_info()
	var ability: AbilityData = info.get("ability", null)
	return ability == null or not ability.castable_while_moving


## Läuft eine Zauberzeit mit Warnfläche (#90)? Dann dreht sich der Gegner nicht.
func _is_casting_warning() -> bool:
	if not _is_casting_still():
		return false
	var ability: AbilityData = _enemy.get_caster_node().get_cast_info().get("ability", null)
	return ability != null and ability.warning != null


func _chase_melee(target: Unit, distance: float) -> void:
	if distance <= (CHASE_STOP if _moving else CHASE_RESUME):
		_stop()
	else:
		_set_chase(target, CHASE_STOP)


func _set_chase(target: Unit, stop_distance: float) -> void:
	_chase = target
	_chase_stop = stop_distance
	_set_move(target.global_position, _enemy.get_ai_profile().lauftempo_kampf, false)


## „Kein Weg“: Zähler läuft, solange das Ziel über das NavMesh nicht
## erreichbar ist (Weg endet nicht beim Ziel, geprüft im Zielwahl-Takt) und
## der Gegner es nicht angreifen kann.
func _update_no_path(delta: float, target: Unit) -> void:
	if _can_attack(target) or _is_reachable():
		_no_path_time = 0.0
	else:
		_no_path_time += delta


## Kann der automatische Angriff das Ziel gerade treffen (Reichweite,
## Sichtlinie beim Schuss)?
func _can_attack(target: Unit) -> bool:
	var melee := Data.konstante(&"nahkampf_reichweite", 5.0)
	var distance := _enemy.distance_to_unit(target)
	if distance <= melee:
		return true
	if _enemy.is_ranged_attacker():
		return distance <= _enemy.get_ai_profile().fernkampf_abstand and _enemy.has_line_of_sight_to(target)
	return false


func _is_reachable() -> bool:
	if reachable_override >= 0:
		return reachable_override == 1
	return _reachable


## Endet der Weg über das NavMesh beim Ziel? (Zielwahl-Takt; ohne NavMesh ja.)
func _compute_reachable(target: Unit) -> bool:
	if not _nav_ready or _agent == null:
		return true
	var route := NavigationServer3D.map_get_path(_agent.get_navigation_map(), _enemy.global_position,
			target.global_position, true)
	if route.is_empty():
		return false
	return _horizontal_distance(route[route.size() - 1], target.global_position) 			<= REACH_TOLERANCE + target.get_body_radius()


## Spieler, die zu weit weg sind (ki_aktiv_radius) oder außerhalb des
## Boss-Raums stehen (#82), von der Liste nehmen.
func _drop_fled() -> void:
	var combat := _enemy.get_combat()
	var radius := Data.konstante(&"ki_aktiv_radius", 100.0)
	for key: String in combat.get_threat():
		var unit := Unit.from_path(get_tree(), NodePath(key))
		if unit == null:
			continue
		if unit.global_position.distance_to(_enemy.global_position) > radius or not is_in_room(unit.global_position):
			combat.remove_threat_source(unit)


# --- Ruhe --------------------------------------------------------------------

## Patrouille (#145): am Wegpunkt warten, dann zum nächsten laufen.
func _step_patrol(delta: float) -> void:
	if _moving:
		return
	if _patrol_walking:
		# Angekommen (bzw. Ende des Weges auf dem NavMesh).
		_patrol_walking = false
		route_index = _patrol_target
		_wander_wait = _enemy.get_ai_profile().patrol_pause(_rng)
	_wander_wait -= delta
	if _wander_wait <= 0.0:
		_patrol_target = advance_route()
		_patrol_walking = true
		_set_move(_snap_to_navigation(route[_patrol_target]), _enemy.get_ai_profile().lauftempo_wandern, false)


## Kolonne (#148): zum Platz _follow_target laufen. Tempo lauftempo_wandern,
## weiter als FOLLOW_CATCH_UP mit patrouille_aufholfaktor; am Platz stehen
## bleiben. Keine Pause, keine eigene Route.
func _step_follow(_delta: float) -> void:
	var target: Vector3 = _follow_target
	var distance := _horizontal_distance(_enemy.global_position, target)
	if distance <= ARRIVE_DISTANCE:
		if _moving:
			_stop()
		return
	var speed := _enemy.get_ai_profile().lauftempo_wandern
	if distance > FOLLOW_CATCH_UP:
		speed *= Data.konstante(&"patrouille_aufholfaktor", 1.2)
	if not _moving or target.distance_to(_move_target) > FOLLOW_REPATH or not is_equal_approx(speed, _move_speed):
		_set_move_now(target, speed)


## Wie _set_move, aber das Ziel gilt sofort (auch bei kleiner Änderung).
func _set_move_now(point: Vector3, speed: float) -> void:
	_move_target = clamp_to_room(point)
	if _nav_ready and _agent != null:
		_agent.target_position = _move_target
	_moving = true
	_move_speed = speed
	_ignore_slow = false


func _start_wander() -> void:
	var profile := _enemy.get_ai_profile()
	var angle := _rng.randf() * TAU
	var distance := sqrt(_rng.randf()) * profile.wander_radius
	var point := home + Vector3(cos(angle), 0.0, sin(angle)) * distance
	point = _snap_to_navigation(point)
	_wander_wait = profile.wander_pause(_rng)
	_set_move(point, profile.lauftempo_wandern, false)


# --- Bewegung ----------------------------------------------------------------

func _set_move(point: Vector3, speed: float, ignore_slow: bool) -> void:
	point = clamp_to_room(point)
	if not _moving or point.distance_to(_move_target) > REPATH_DISTANCE:
		_move_target = point
		if _nav_ready and _agent != null:
			_agent.target_position = point
	_moving = true
	_move_speed = speed
	_ignore_slow = ignore_slow
	_update_path()


func _stop() -> void:
	_moving = false
	_chase = null
	if not path.is_empty():
		path = PackedVector3Array()


## Ein Bewegungsschritt zum nächsten Wegpunkt.
func _move(delta: float) -> void:
	if not _moving:
		return
	var combat := _enemy.get_combat()
	if not _ignore_slow and not combat.can_move():
		return
	if _chase != null:
		if not is_instance_valid(_chase) or _chase.is_dead():
			_stop()
			return
		var distance := _enemy.distance_to_unit(_chase)
		if distance <= _chase_stop and (not _enemy.is_ranged_attacker()
				or distance <= Data.konstante(&"nahkampf_reichweite", 5.0) or _enemy.has_line_of_sight_to(_chase)):
			_stop()
			return
	var position := _enemy.global_position
	if _horizontal_distance(position, _move_target) <= ARRIVE_DISTANCE:
		_stop()
		return
	if _nav_ready and _agent != null and _agent.is_navigation_finished():
		# Ende des Weges: so nah wie das NavMesh erlaubt. Beim Verfolgen
		# stehen bleiben (der Zähler „kein Weg“ entscheidet), sonst angekommen.
		if _chase == null:
			_stop()
		return
	var next := _next_point()
	var offset := next - position
	if not _nav_ready:
		offset.y = 0.0
	if offset.length() < 0.001:
		return
	var speed := _move_speed
	if not _ignore_slow:
		speed *= speed_factor(_enemy)
	var step_length := minf(speed * delta, offset.length())
	# Boss-Raum (#82): auch ein Weg über das NavMesh führt nicht hinaus.
	_enemy.global_position = clamp_to_room(position + offset.normalized() * step_length)
	if combat.can_turn() or _ignore_slow:
		_turn_towards(next, delta)


func _next_point() -> Vector3:
	if _nav_ready and _agent != null:
		return _agent.get_next_path_position()
	return _move_target


## Laufweg für Overlay und Übertragung.
func _update_path() -> void:
	var new_path := PackedVector3Array()
	if _moving:
		if _nav_ready and _agent != null:
			_agent.get_next_path_position()
			var full := _agent.get_current_navigation_path()
			var index := _agent.get_current_navigation_path_index()
			new_path.append(_enemy.global_position)
			for i in range(index, full.size()):
				new_path.append(full[i])
		else:
			new_path.append(_enemy.global_position)
			new_path.append(_move_target)
	if new_path != path:
		path = new_path


func _turn_towards(point: Vector3, delta: float) -> void:
	var offset := point - _enemy.global_position
	if Vector2(offset.x, offset.z).length() < 0.01:
		return
	# Zauberzeit mit Warnfläche (#90): Richtung bleibt fest, sonst wanderten
	# Kegel und Linie mit.
	if _is_casting_warning():
		return
	var combat := _enemy.get_combat()
	if state != State.RETURN and not combat.can_turn():
		return
	var wanted := atan2(-offset.x, -offset.z)
	_enemy.rotation.y = rotate_toward(_enemy.rotation.y, wanted, deg_to_rad(TURN_SPEED_DEG) * delta)


# --- Hilfen ------------------------------------------------------------------

func _compute_active() -> bool:
	if state == State.COMBAT or state == State.RETURN or state == State.FLEE:
		return true
	var combat := _enemy.get_combat()
	if combat != null and not combat.get_threat().is_empty():
		return true
	var radius := Data.konstante(&"ki_aktiv_radius", 100.0)
	for unit in Unit.all_units(get_tree()):
		if unit.is_player_unit() and not unit.is_dead() \
				and unit.global_position.distance_to(_enemy.global_position) < radius:
			return true
	return false


func _navigation_available() -> bool:
	if _agent == null or not _enemy.is_inside_tree():
		return false
	var map := _agent.get_navigation_map()
	return map.is_valid() and NavigationServer3D.map_get_iteration_id(map) > 0 \
			and not NavigationServer3D.map_get_regions(map).is_empty()


func _snap_to_navigation(point: Vector3) -> Vector3:
	if not _nav_ready or _agent == null:
		return point
	return NavigationServer3D.map_get_closest_point(_agent.get_navigation_map(), point)


## Ablauf des Bosskampfs (#82) oder null (kein Boss-Profil).
func _boss() -> BossEncounter:
	if _enemy == null or not _enemy.is_boss_encounter():
		return null
	return _enemy.get_boss()


static func _horizontal_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
