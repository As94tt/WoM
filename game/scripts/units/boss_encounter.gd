class_name BossEncounter
extends Node
## Ablauf eines Bosskampfs (Ticket #82). Kindknoten „Boss“ von enemy.tscn.
## Untätig, solange das KI-Profil des Gegners keine Phasen hat
## (AiProfileData.phasen). Entscheidungen trifft nur der Host
## (Network.is_host(); offline ist die eigene Instanz der Host).
##
## Host:
## - Kampfzeit und Phasenzeit zählen, solange die KI kämpft (EnemyAi ruft
##   advance im Kampf-Zustand und start_fight beim Kampfbeginn).
## - Phasenwechsel: Fällt das Leben unter leben_unter einer späteren Phase,
##   wechselt der Boss dorthin (nur vorwärts, mehrere auf einmal möglich),
##   Phasenzeit 0, beim_start der neuen Phase wirken, spruch ins Log.
## - Zurücksetzen (EnemyAi.reset_done, Wipe): Phase 1, Kampf- und Phasenzeit
##   0. Auren (auch der Wutanfall) entfernt schon EnemyAi.
## Welche Fähigkeit der Boss einsetzt, entscheidet EnemyAbilityUse nach der
## Prioritätenliste der aktuellen Phase (get_use_rows); die Bedingungen
## phasenzeit_min und kampfzeit_min lesen get_phase_time und get_fight_time.
## Hier steht keine Fähigkeit eines bestimmten Bosses.
##
## Netzwerk: ServerSync des Gegners überträgt phase sowie fight_started_at
## und phase_started_at (Host-Zeit, Network.host_time; NO_FIGHT = kein Kampf).
## Clients berechnen nichts, sie zeigen Phase und Zeiten im F8-Overlay.

## Die Phase hat gewechselt (überall, auch durch Übertragung).
signal phase_changed(index: int)

## Übertragen: Index der aktuellen Phase in AiProfileData.phasen.
@export var phase := 0:
	set(value):
		if value == phase:
			return
		phase = value
		phase_changed.emit(value)
## Startzeit ohne Kampf (unendlich: Host-Zeit − Startzeit ist dann nie positiv;
## vorgespulte Startzeiten dürfen negativ sein).
const NO_FIGHT := INF

## Übertragen: Host-Zeit des Kampfbeginns bzw. des Phasenbeginns (NO_FIGHT = kein Kampf).
@export var fight_started_at := NO_FIGHT
@export var phase_started_at := NO_FIGHT

## Host: Sekunden seit Kampfbeginn bzw. seit Beginn der aktuellen Phase.
var fight_time := 0.0
var phase_time := 0.0
## Host: Kampf läuft (zwischen start_fight und Zurücksetzen bzw. Tod).
var fighting := false

var _enemy: Enemy = null


func _ready() -> void:
	_enemy = get_parent() as Enemy
	# Eigene Abfrage statt Enemy.get_ai(): Die @onready-Werte des Gegners
	# sind beim _ready der Kinder noch nicht gesetzt.
	var ai := _enemy.get_node_or_null(^"Ai") as EnemyAi if _enemy != null else null
	if ai != null:
		ai.reset_done.connect(_on_reset_done)


# --- Abfragen (überall) ------------------------------------------------------

## Profil mit Phasen (Bosskampf)?
func is_active() -> bool:
	return _enemy != null and _enemy.get_ai_profile().has_phases()


## Alle Phasen aus dem Profil (leer = kein Bosskampf).
func get_phases() -> Array[BossPhaseData]:
	return _enemy.get_ai_profile().phasen if _enemy != null else ([] as Array[BossPhaseData])


## Aktuelle Phase oder null.
func get_phase_data() -> BossPhaseData:
	var phases := get_phases()
	return phases[phase] if phase >= 0 and phase < phases.size() else null


## Prioritätenliste der aktuellen Phase als Tabellenzeilen. Leer, wenn der
## Gegner keine Phasen hat (dann gilt gegner_einsatz.csv).
func get_use_rows() -> Array[TableRow]:
	var data := get_phase_data()
	return data.get_rows() if data != null else ([] as Array[TableRow])


## Sekunden seit Kampfbeginn. Host: gezählt; Clients: aus der übertragenen
## Startzeit (0 ohne Kampf).
func get_fight_time() -> float:
	if Network.is_host():
		return fight_time
	return maxf(0.0, Network.host_time() - fight_started_at) if is_finite(fight_started_at) else 0.0


## Sekunden seit Beginn der aktuellen Phase (wie get_fight_time).
func get_phase_time() -> float:
	if Network.is_host():
		return phase_time
	return maxf(0.0, Network.host_time() - phase_started_at) if is_finite(phase_started_at) else 0.0


## Phase, in die der Boss bei health_percent Prozent Leben gehört, wenn er
## gerade in Phase current ist (nur vorwärts). Rein, für Tests.
static func phase_for(phases: Array[BossPhaseData], current: int, health_percent: float) -> int:
	var result := current
	for i in range(current + 1, phases.size()):
		if phases[i] != null and health_percent < phases[i].leben_unter:
			result = i
	return result


# --- Host --------------------------------------------------------------------

## Host: Kampfbeginn (EnemyAi._enter_combat). Kampfzeit und Phasenzeit 0.
func start_fight() -> void:
	if not Network.is_host() or not is_active() or fighting:
		return
	fighting = true
	fight_time = 0.0
	phase_time = 0.0
	_publish_times()
	var data := get_phase_data()
	if data != null and data.spruch != "":
		print("Boss %s: %s – „%s“" % [_enemy.get_unit_name(), data.id, data.spruch])
	check_phase()


## Host: Zeit vorspulen (EnemyAi im Kampf; Entwickler-Panel „Kampfzeit +60 s“).
func advance(delta: float) -> void:
	if not Network.is_host() or not is_active():
		return
	if not fighting:
		start_fight()
	fight_time += delta
	phase_time += delta
	check_phase()


## Host: Kampfzeit von außen vorspulen (Entwickler-Panel); verschiebt auch
## die übertragenen Startzeiten, damit Clients dasselbe sehen.
func skip_time(seconds: float) -> void:
	if not Network.is_host() or not fighting or seconds <= 0.0:
		return
	advance(seconds)
	_publish_times()


## Host: Phase nach dem Leben prüfen und bei Bedarf wechseln.
func check_phase() -> void:
	if not Network.is_host() or not is_active() or _enemy.is_dead():
		return
	var stats := _enemy.get_stats()
	if stats == null or stats.max_health <= 0.0:
		return
	var target := phase_for(get_phases(), phase, stats.health / stats.max_health * 100.0)
	if target != phase:
		_enter_phase(target)


## Host: in Phase index wechseln (Tests, Phasenwechsel).
func _enter_phase(index: int) -> void:
	phase = index
	phase_time = 0.0
	_publish_times()
	var data := get_phase_data()
	if data == null:
		return
	print("Boss %s: Phase %d (%s), Leben %d/%d%s" % [_enemy.get_unit_name(), index + 1, data.id,
			int(_enemy.get_stats().health), int(_enemy.get_stats().max_health),
			" – „%s“" % data.spruch if data.spruch != "" else ""])
	var caster := _enemy.get_caster_node()
	if caster == null:
		return
	for id in data.beim_start:
		var ability := GameData.get_ability(id)
		if ability == null:
			push_warning("BossEncounter: Fähigkeit „%s“ fehlt (beim_start von %s)." % [id, data.id])
			continue
		var result := caster.host_use(ability, null)
		if int(result[0]) != AbilityError.Code.OK:
			push_warning("BossEncounter: %s beim Phasenbeginn nicht gewirkt (%s)." % [id, str(result)])


## Host: Phase 1, Zeiten 0, kein Kampf.
func reset_encounter() -> void:
	if not Network.is_host():
		return
	fighting = false
	fight_time = 0.0
	phase_time = 0.0
	phase = 0
	fight_started_at = NO_FIGHT
	phase_started_at = NO_FIGHT


func _on_reset_done() -> void:
	reset_encounter()


func _publish_times() -> void:
	var now := Network.host_time()
	fight_started_at = now - fight_time if fighting else NO_FIGHT
	phase_started_at = now - phase_time if fighting else NO_FIGHT
