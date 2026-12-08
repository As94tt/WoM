class_name EnemyPatrol
extends RefCounted
## Patrouille als Gruppe in Formation (Ticket #148, 80d). Nur auf dem Host.
## Der EnemySpawnManager legt je Spawnbereich mit Route und
## gemeinsamer_angriff = ja eine an (EnemySpawnArea.is_column) und meldet
## jeden erscheinenden Gegner mit add_member an (auch beim Respawn); er ruft
## step in jedem Physikbild (Tests direkt).
##
## Mitglieder stehen in einer geordneten Liste. Zur Kolonne gehört, wer lebt
## und ruht (EnemyAi.State.IDLE); wer kämpft, flieht oder zurückläuft, löst
## sich und hängt sich danach hinten an (wieder in Ruhe am nächsten
## Wegpunkt). Tote fallen heraus, ein Respawn hängt sich hinten an.
##
## Anführer ist das erste Mitglied der Kolonne. Er wechselt nur, wenn er
## stirbt oder sich löst (Kampf, Flucht, Rückkehr); der nächste übernimmt
## dann Zielwegpunkt und Richtung des alten (EnemyAi.take_lead). Gab es
## keinen Anführer (alle im Kampf), führt der Erste, der wieder ruht, in
## seiner bisherigen Richtung. Nur der Anführer läuft die Route ab und
## pausiert an den Wegpunkten.
##
## Folger haben keine eigene Route: Die Patrouille merkt sich die Spur des
## Anführers (alle TRAIL_STEP Meter ein Punkt, höchstens TRAIL_MAX Meter).
## Folger Nr. k zielt auf den Spurpunkt k × patrouille_abstand hinter dem
## Anführer, seitlich um patrouille_versatz versetzt (ungerade k links,
## gerade rechts). Der Punkt kommt auf das NavMesh; liegt der versetzte Punkt
## danach weiter als OFFSET_SNAP_MAX vom Spurpunkt, gilt der Spurpunkt ohne
## Versatz. Ist die Spur noch zu kurz, geht sie hinter dem ältesten Punkt
## gerade weiter (Richtung der letzten Strecke bzw. gegen die Blickrichtung
## des Anführers). Ein Folger, der näher als k × patrouille_abstand am
## Anführer ist, bleibt stehen (kein Rückwärtslaufen). Tempo und Aufholen
## regelt EnemyAi._step_follow.
##
## Netzwerk: nichts Neues. Position, Zustand und Laufweg der Gegner
## überträgt wie bisher der ServerSync jedes Gegners.

## Abstand der Spurpunkte in Metern.
const TRAIL_STEP := 0.5
## Längste gemerkte Spur in Metern.
const TRAIL_MAX := 150.0
## Liegt der versetzte Platz (nach dem NavMesh) weiter als so viele Meter vom
## Spurpunkt, gilt der Spurpunkt ohne Versatz.
const OFFSET_SNAP_MAX := 1.5

## Mitglieder in Reihenfolge (lebend; Kolonne = die ruhenden davon).
var _members: Array[Enemy] = []
## Mitglieder, die gerade zur Kolonne gehören (ruhen).
var _in_column: Dictionary = {}
var _leader: Enemy = null
## Es gab im letzten Schritt einen Anführer (auch wenn er inzwischen
## entfernt ist): Der nächste übernimmt dann Wegpunkt und Richtung.
var _has_leader := false
## Zuletzt bekannter Wegpunkt und Richtung des Anführers.
var _lead_index := 0
var _lead_dir := 1
## Spur des Anführers, vom ältesten zum neuesten Punkt.
var _trail := PackedVector3Array()


## Host: Gegner anmelden (beim Erscheinen, auch Respawn). Hängt sich hinten
## an; führt nur, wenn sonst niemand in der Kolonne ist.
func add_member(enemy: Enemy) -> void:
	if enemy == null or enemy in _members:
		return
	_members.append(enemy)


## Host: alles vergessen (Entwickler „Zurücksetzen“).
func clear() -> void:
	for enemy in _members:
		if _valid(enemy):
			enemy.get_ai().set_follow_target(null)
			enemy.get_ai().column_role = -1
	_members.clear()
	_in_column.clear()
	_leader = null
	_has_leader = false
	_trail.clear()


## Lebende Mitglieder in Reihenfolge.
func get_members() -> Array[Enemy]:
	return _members.duplicate()


## Mitglieder der Kolonne in Reihenfolge (Anführer zuerst).
func get_column() -> Array[Enemy]:
	var result: Array[Enemy] = []
	for enemy in _members:
		if _in_column.has(enemy):
			result.append(enemy)
	return result


## Aktueller Anführer oder null (niemand ruht).
func get_leader() -> Enemy:
	return _leader if _valid(_leader) else null


## Gemerkte Spur (Tests, Overlay).
func get_trail() -> PackedVector3Array:
	return _trail


## Host: ein Schritt (Physikbild bzw. Tests).
func step(_delta: float) -> void:
	_update_members()
	_update_leader()
	var leader := get_leader()
	if leader == null:
		return
	_record_trail(leader.global_position)
	var column := get_column()
	var spacing := Data.konstante(&"patrouille_abstand", 1.5)
	var offset := Data.konstante(&"patrouille_versatz", 1.0)
	var leader_ai := leader.get_ai()
	for k in range(1, column.size()):
		var follower := column[k]
		var ai := follower.get_ai()
		ai.column_role = k
		# Folger übernehmen Wegpunkt und Richtung des Anführers: So weiß ein
		# späterer Anführer, wohin es geht.
		ai.route_index = leader_ai.route_index
		ai.route_dir = leader_ai.route_dir
		var distance := spacing * k
		if _flat(follower.global_position, leader.global_position) < distance:
			# Zu nah am Anführer: stehen bleiben (kein Rückwärtslaufen).
			ai.set_follow_target(follower.global_position)
			continue
		var side := 1.0 if k % 2 == 1 else -1.0
		ai.set_follow_target(slot_point(distance, side * offset, Callable(ai, &"snap_to_navigation")))


## Platz auf der Spur distance Meter hinter dem Anführer, seitlich um
## lateral Meter versetzt (positiv = links in Laufrichtung). snap setzt
## einen Punkt auf das NavMesh (Vector3 → Vector3).
func slot_point(distance: float, lateral: float, snap: Callable) -> Vector3:
	var sample := sample_trail(distance)
	var point: Vector3 = sample[0]
	var forward: Vector3 = sample[1]
	var left := Vector3(-forward.z, 0.0, forward.x)
	if left.length() < 0.001 or is_zero_approx(lateral):
		return snap.call(point)
	return formation_point(point, point + left.normalized() * lateral, snap)


## Versetzter Platz auf dem NavMesh; weicht er dadurch weiter als
## OFFSET_SNAP_MAX vom Spurpunkt ab, der Spurpunkt ohne Versatz.
static func formation_point(trail_point: Vector3, offset_point: Vector3, snap: Callable) -> Vector3:
	var snapped: Vector3 = snap.call(offset_point)
	if _flat(snapped, trail_point) > OFFSET_SNAP_MAX:
		return snap.call(trail_point)
	return snapped


## Punkt und Laufrichtung (waagerecht, Länge 1) distance Meter hinter dem
## Anführer entlang seiner Spur: [Vector3, Vector3]. Ist die Spur kürzer,
## geht sie hinter dem ältesten Punkt gerade weiter.
func sample_trail(distance: float) -> Array:
	var leader := get_leader()
	if leader == null:
		return [Vector3.ZERO, Vector3.FORWARD]
	var head := leader.global_position
	var remaining := distance
	var newer := head
	var direction := Vector3.ZERO
	for i in range(_trail.size() - 1, -1, -1):
		var older := _trail[i]
		var length := _flat(newer, older)
		if length < 0.001:
			continue
		direction = _flat_dir(older, newer)
		if remaining <= length:
			return [newer - direction * remaining, direction]
		remaining -= length
		newer = older
	if direction == Vector3.ZERO:
		# Keine Spur: gegen die Blickrichtung des Anführers.
		var facing := leader.get_facing()
		direction = Vector3(facing.x, 0.0, facing.z)
		direction = direction.normalized() if direction.length() > 0.001 else Vector3.FORWARD
	return [newer - direction * remaining, direction]


# --- Intern ------------------------------------------------------------------

## Tote und verschwundene Mitglieder entfernen; wer sich löst, verlässt die
## Kolonne, wer wieder ruht, hängt sich hinten an.
func _update_members() -> void:
	var alive: Array[Enemy] = []
	for enemy in _members:
		if _valid(enemy) and not enemy.is_dead():
			alive.append(enemy)
		elif is_instance_valid(enemy):
			_in_column.erase(enemy)
			if enemy.get_ai() != null:
				enemy.get_ai().column_role = -1
		else:
			_in_column.erase(enemy)
	_members = alive
	var rejoined: Array[Enemy] = []
	for enemy in _members:
		var resting := enemy.get_ai().state == EnemyAi.State.IDLE
		if resting and not _in_column.has(enemy):
			rejoined.append(enemy)
		elif not resting and _in_column.has(enemy):
			_in_column.erase(enemy)
			enemy.get_ai().column_role = -1
	for enemy in rejoined:
		# Neu (Erscheinen) oder wieder in Ruhe (nach dem Kampf): hinten an.
		_members.erase(enemy)
		_members.append(enemy)
		_in_column[enemy] = true


## Anführer prüfen: bleibt, solange er ruht; sonst der erste der Kolonne.
func _update_leader() -> void:
	if _has_leader and _valid(_leader) and _in_column.has(_leader):
		return
	var column := get_column()
	var next: Enemy = column[0] if not column.is_empty() else null
	_trail.clear()
	var handover := _has_leader
	_leader = next
	_has_leader = next != null
	if next == null:
		return
	var ai := next.get_ai()
	ai.set_follow_target(null)
	ai.column_role = 0
	if handover:
		# Übergabe: Zielwegpunkt und Richtung des bisherigen Anführers.
		ai.take_lead(_lead_index, _lead_dir)
	_lead_index = ai.route_index
	_lead_dir = ai.route_dir


## Neue Spurpunkte des Anführers (alle TRAIL_STEP Meter), Länge begrenzt.
func _record_trail(position: Vector3) -> void:
	var leader_ai := _leader.get_ai()
	_lead_index = leader_ai.route_index
	_lead_dir = leader_ai.route_dir
	if _trail.is_empty() or _flat(_trail[_trail.size() - 1], position) >= TRAIL_STEP:
		_trail.append(position)
	var total := 0.0
	for i in range(_trail.size() - 1, 0, -1):
		total += _flat(_trail[i], _trail[i - 1])
		if total > TRAIL_MAX:
			_trail = _trail.slice(i)
			break


static func _valid(enemy: Enemy) -> bool:
	return enemy != null and is_instance_valid(enemy) and not enemy.is_queued_for_deletion() \
			and enemy.get_ai() != null


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Waagerechte Richtung von a nach b (Länge 1).
static func _flat_dir(a: Vector3, b: Vector3) -> Vector3:
	var offset := Vector3(b.x - a.x, 0.0, b.z - a.z)
	return offset.normalized() if offset.length() > 0.0001 else Vector3.ZERO
