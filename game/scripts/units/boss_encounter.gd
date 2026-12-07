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
##   Phasenzeit 0, beim_start der neuen Phase wirken, spruch ins Log und
##   seit #80 als Sprechblase an alle (Enemy.say, auch Phase 1 beim
##   Kampfbeginn).
##   Zaubert der Boss gerade und hat die neue Phase beim_start, bricht der
##   Host den Zauber ab (Kosten und Abklingzeit entstehen erst am Ende, #95).
##   Schlägt eine Fähigkeit trotzdem fehl (z. B. CANNOT_ACT), versucht er sie
##   in jedem Takt erneut, höchstens boss_beim_start_wiederholung_s Sekunden.
## - Zurücksetzen (EnemyAi.reset_done, Wipe): Phase 1, Kampf- und Phasenzeit
##   0. Auren (auch der Wutanfall) entfernt schon EnemyAi.
## - Helfer (#95, SummonEffect): Der Host merkt sich gerufene Gegner
##   (register_helper) und entfernt lebende still mit queue_free (ohne
##   Schaden, also ohne died, Beute und Erfahrung), sobald der Boss
##   zurückläuft (Wipe beginnt), stirbt oder zurückgesetzt wird. Ein Helfer,
##   der selbst zurücksetzt (Leine), verschwindet ebenfalls. Getötete Helfer
##   geben Beute und Erfahrung wie jeder Gegner. Das gilt für jeden Wirker
##   mit SummonEffect, nicht nur für Bosse mit Phasen.
## Welche Fähigkeit der Boss einsetzt, entscheidet EnemyAbilityUse nach der
## Prioritätenliste der aktuellen Phase (get_use_rows); die Bedingungen
## phasenzeit_min und kampfzeit_min lesen get_phase_time und get_fight_time.
## Hier steht keine Fähigkeit eines bestimmten Bosses.
##
## Netzwerk: ServerSync des Gegners überträgt phase sowie fight_started_at
## und phase_started_at (Host-Zeit, Network.host_time; NO_FIGHT = kein Kampf).
## Clients berechnen nichts, sie zeigen Phase und Zeiten im F8-Overlay. Die
## Helfer sind normale Gegner (UnitSpawner); die Helferliste kennt nur der Host.

## Die Phase hat gewechselt (überall, auch durch Übertragung).
signal phase_changed(index: int)
## Host: Eine Fähigkeit aus beim_start wurde nach der Frist verworfen (#95).
signal start_dropped(ability_id: StringName)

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
## Host: gerufene Helfer (#95); ungültige werden beim Zugriff verworfen.
var _helpers: Array[Enemy] = []
## Host: Fähigkeiten aus beim_start, die noch nicht gewirkt werden konnten,
## je [ID, Frist in Kampfzeit].
var _pending_start: Array[Array] = []


func _ready() -> void:
	_enemy = get_parent() as Enemy
	# Eigene Abfrage statt Enemy.get_ai(): Die @onready-Werte des Gegners
	# sind beim _ready der Kinder noch nicht gesetzt.
	var ai := _enemy.get_node_or_null(^"Ai") as EnemyAi if _enemy != null else null
	if ai != null:
		ai.reset_done.connect(_on_reset_done)
		ai.state_changed.connect(_on_state_changed)
	if _enemy != null:
		_enemy.died.connect(_on_died)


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
		_enemy.say(data.spruch)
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
	_retry_pending()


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
	# Sprechblase (#80) an alle; der Text steht fest im KI-Profil.
	_enemy.say(data.spruch)
	var caster := _enemy.get_caster_node()
	if caster == null or data.beim_start.is_empty():
		return
	# Ein laufender Zauber (z. B. der Wuchtige Hieb) weicht dem Phasenbeginn
	# (#95). Kosten und Abklingzeit entstehen erst am Ende, er verliert nichts.
	if caster.is_casting():
		caster.host_cancel(UnitCaster.Result.INTERRUPTED)
	var window := Data.konstante(&"boss_beim_start_wiederholung_s", 5.0)
	for id in data.beim_start:
		var ability := GameData.get_ability(id)
		if ability == null:
			push_warning("BossEncounter: Fähigkeit „%s“ fehlt (beim_start von %s)." % [id, data.id])
			continue
		var result := caster.host_use(ability, null)
		if int(result[0]) != AbilityError.Code.OK:
			_pending_start.append([id, fight_time + window])


## Host: Fähigkeiten aus beim_start, die beim Phasenbeginn fehlschlugen, in
## jedem Takt erneut versuchen; nach der Frist Warnung und verwerfen.
func _retry_pending() -> void:
	if _pending_start.is_empty() or _enemy.is_dead():
		return
	var caster := _enemy.get_caster_node()
	if caster == null:
		return
	var left: Array[Array] = []
	for entry in _pending_start:
		var id: StringName = entry[0]
		var ability := GameData.get_ability(id)
		if ability == null:
			continue
		if caster.is_casting():
			caster.host_cancel(UnitCaster.Result.INTERRUPTED)
		var result := caster.host_use(ability, null)
		if int(result[0]) == AbilityError.Code.OK:
			continue
		if fight_time >= float(entry[1]):
			# Warnung ins Log (printerr statt push_warning: kein Datenfehler,
			# sondern ein Kampfverlauf, den die Tests absichtlich herbeiführen).
			printerr("Warnung: Boss %s: %s beim Phasenbeginn nicht gewirkt (%s), verworfen."
					% [_enemy.get_unit_name(), id, str(result)])
			start_dropped.emit(id)
			continue
		left.append(entry)
	_pending_start = left


## Host: Fähigkeiten, die noch auf einen neuen Versuch warten (IDs, für
## Tests und Overlay).
func get_pending_start() -> Array[StringName]:
	var result: Array[StringName] = []
	for entry in _pending_start:
		result.append(entry[0])
	return result


# --- Helfer (#95) --------------------------------------------------------------

## Host: einen gerufenen Helfer merken (SummonEffect). Setzt er selbst zurück
## (Leine), verschwindet er still.
func register_helper(helper: Enemy) -> void:
	if not Network.is_host() or helper == null or _helpers.has(helper):
		return
	_helpers.append(helper)
	var ai := helper.get_ai()
	if ai != null:
		ai.reset_done.connect(_on_helper_reset.bind(helper), CONNECT_ONE_SHOT)


## Host: gültige Helfer (lebend und tot, ohne entfernte).
func get_helpers() -> Array[Enemy]:
	var result: Array[Enemy] = []
	for helper in _helpers:
		if is_instance_valid(helper) and not helper.is_queued_for_deletion():
			result.append(helper)
	_helpers = result.duplicate()
	return result


## Host: Anzahl lebender Helfer.
func get_helper_count() -> int:
	var count := 0
	for helper in get_helpers():
		if not helper.is_dead():
			count += 1
	return count


## Host: lebende Helfer still entfernen (ohne Schaden, also ohne died, Beute
## und Erfahrung). Leichen getöteter Helfer bleiben liegen. Gibt die Anzahl
## entfernter Helfer zurück.
func clear_helpers() -> int:
	if not Network.is_host():
		return 0
	var removed := 0
	for helper in get_helpers():
		if not helper.is_dead():
			helper.queue_free()
			removed += 1
	_helpers.clear()
	if removed > 0:
		print("Boss %s: %d Helfer entfernt." % [_enemy.get_unit_name(), removed])
	return removed


func _on_helper_reset(helper: Enemy) -> void:
	if Network.is_host() and is_instance_valid(helper) and not helper.is_dead() and _helpers.has(helper):
		_helpers.erase(helper)
		helper.queue_free()


func _on_state_changed(new_state: int) -> void:
	# Wipe beginnt (Zurücklaufen), nicht erst am Ausgangspunkt: sonst kämpften
	# die Helfer noch gegen Überlebende.
	if new_state == EnemyAi.State.RETURN:
		clear_helpers()


func _on_died(_killer: Unit) -> void:
	clear_helpers()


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
	_pending_start.clear()


func _on_reset_done() -> void:
	clear_helpers()
	reset_encounter()


func _publish_times() -> void:
	var now := Network.host_time()
	fight_started_at = now - fight_time if fighting else NO_FIGHT
	phase_started_at = now - phase_time if fighting else NO_FIGHT
