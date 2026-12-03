class_name SummonEffect
extends EffectData
## Effekt „Helfer herbeirufen“ (Ticket #95): erzeugt Gegner über den
## vorhandenen Spawn-Manager (EnemySpawnManager.spawn_free), die sofort in den
## Kampf des Wirkers eingreifen. Zielmodus SELF (der Wirker); läuft wie jeder
## Effekt nur auf dem Host (Combat.execute). Typ, Anzahl, Stufe und Abstand
## sind Daten (z. B. data/abilities/gegner_helfer_rufen.tres).
##
## Ablauf je Helfer:
## - Platz auf einem Ring mit abstand um den Wirker, gleichmäßig verteilt, der
##   erste in Blickrichtung; spawn_free rastet ihn aufs NavMesh ein, im
##   Boss-Raum (#82) zieht EnemyAi.clamp_to_room des Wirkers ihn hinein.
## - Stufe = Stufe des Wirkers + level_offset (der Spawn-Manager begrenzt auf
##   1 bis höchste Stufe).
## - Ausgangspunkt und Gruppe des Wirkers (EnemyAi.set_home, group_id), dann
##   join_fight mit allen Einheiten auf der Bedrohungsliste des Wirkers
##   (Start-Bedrohung 0, danach normal nach Schaden, Heilung und Spott).
## - Der Wirker merkt sich den Helfer (BossEncounter.register_helper) und
##   entfernt ihn still beim Zurücksetzen und bei seinem Tod.
## Helfer sind ganz normale Gegner (enemy.tscn unter %Units): UnitSpawner und
## ServerSync übertragen sie, Fähigkeits-Pools und Beute gelten wie immer.
##
## Fehlt der Spawn-Manager oder gibt es die Gegner-ID nicht: Warnung, nichts
## passiert. Gültige Werte prüft --daten-pruefen (EnemyDataCheck).

## Höchstzahl Helfer je Wirken (Datenprüfung).
const MAX_COUNT := 8

## Gegner-ID aus gegner.csv.
@export var enemy_id: StringName = &""
## Anzahl Helfer (1 bis MAX_COUNT).
@export_range(1, 8) var count := 1
## Stufe relativ zum Wirker (z. B. −2).
@export var level_offset := 0
## Abstand der Helfer vom Wirker in Metern (Ring).
@export var abstand := 3.0


func _init() -> void:
	target_mode = TargetMode.SELF


func _apply(_ctx: EffectContext, target: Unit) -> void:
	summon(target)


## Host: Helfer um caster erzeugen. Gibt die erzeugten Gegner zurück (auch
## für Tests).
func summon(caster: Unit) -> Array[Enemy]:
	var result: Array[Enemy] = []
	if not Network.is_host() or caster == null or not is_instance_valid(caster) or not caster.is_inside_tree():
		return result
	var manager := EnemySpawnManager.get_instance(caster.get_tree())
	if manager == null:
		push_warning("SummonEffect: kein Spawn-Manager, %s ruft keine Helfer." % caster.get_unit_name())
		return result
	if Data.gegner(enemy_id) == null:
		push_warning("SummonEffect: Gegner „%s“ gibt es nicht (gegner.csv)." % enemy_id)
		return result
	var boss := caster as Enemy
	var caster_ai := boss.get_ai() if boss != null else null
	var attackers: Array[Unit] = []
	if caster.get_combat() != null:
		for key: String in caster.get_combat().get_threat():
			var unit := Unit.from_path(caster.get_tree(), NodePath(key))
			if unit != null and not unit.is_dead():
				attackers.append(unit)
	for at in placements(caster.global_transform, clampi(count, 1, MAX_COUNT), abstand):
		var point := at.origin
		if caster_ai != null:
			point = caster_ai.clamp_to_room(point)
		var helper := manager.spawn_free(enemy_id, caster.get_level() + level_offset, Transform3D(at.basis, point))
		if helper == null:
			continue
		var ai := helper.get_ai()
		if ai != null:
			if caster_ai != null:
				ai.set_home(Transform3D(Basis(Vector3.UP, caster_ai.home_yaw), caster_ai.home))
				ai.group_id = caster_ai.group_id
			ai.refresh_activity()
			ai.join_fight(attackers)
		if boss != null and boss.get_boss() != null:
			boss.get_boss().register_helper(helper)
		result.append(helper)
	return result


## Plätze auf dem Ring um origin (rein, für Tests): n Stück gleichmäßig
## verteilt, der erste in Blickrichtung (−Z der Basis), alle mit derselben
## Blickrichtung wie der Wirker.
static func placements(origin: Transform3D, n: int, distance: float) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	var forward := -origin.basis.z
	forward.y = 0.0
	forward = forward.normalized() if forward.length_squared() > 0.0001 else Vector3.FORWARD
	var yaw := atan2(-forward.x, -forward.z)
	for i in n:
		var direction := forward.rotated(Vector3.UP, TAU * float(i) / float(maxi(1, n)))
		result.append(Transform3D(Basis(Vector3.UP, yaw), origin.origin + direction * maxf(0.0, distance)))
	return result


func describe() -> String:
	return "Helfer rufen (%d × %s, Stufe %+d)" % [count, enemy_id, level_offset]
