class_name Enemy
extends Unit
## Gegner (Ticket #36). Vollständig aus Daten erzeugt: Typ aus gegner.csv
## (enemy_id), Stufe vom Spawn (level, in der Spawngruppe gewürfelt).
##
## Werte (values_for): Grundwerte der Stufe aus gegner_stufenwerte.csv
## (fehlt die Stufe, gilt die höchste darunter) × Faktoren des Rangs aus
## gegner_raenge.csv × Modifikatoren des Gegnertyps (leben_mod, schaden_mod,
## ruestung_mod, zauberschutz_mod). Ausweichen, Parieren und Blocken kommen
## direkt aus gegner.csv (leere Zelle = Wertesystem). Sie gehen als feste
## Grundwerte in CharacterStats (get_stat_base_overrides), wie bei den
## Übungspuppen.
##
## Gesinnung, Rang, Immunitäten, Name und Titel kommen aus gegner.csv. Der
## Gegner gibt beim Tod Erfahrung (#27, ExperienceService; Gruppe bis #74 wie
## dort beschrieben).
##
## KI (#37): Kindknoten „Ai“ (EnemyAi, nur auf dem Host aktiv) mit dem
## Verhaltensprofil aus ki_profil (AiProfileData) und „Navigation“
## (NavigationAgent3D). Der automatische Angriff nutzt die eigene Waffe des
## Gegners (get_natural_weapon_row): Schaden aus get_damage_range (Stufe ×
## Rang × schaden_mod), Tempo aus angriffstempo, Schule aus schule,
## Schussweite der Fernkämpfer aus dem Profil. Nur kampfart „fernkampf“
## schießt automatisch; „zauberwirker“ (#86) hat keinen automatischen Angriff,
## sondern wirkt Zauber (EnemyAbilityUse) und hält dafür Abstand wie ein
## Fernkämpfer (is_ranged_attacker).
##
## Fähigkeiten (#79): Rasse = Familie, Klasse = Spalte klasse. Der Host zieht
## bei jedem Erscheinen (auch Respawn, dann ist es ein neuer Gegner) aus den
## Pools der Rasse, Klasse und des Rangs (EnemyAbilityPool,
## faehigkeitspools.csv) plus den festen faehigkeiten und legt die Auren des
## Rangs an (gegner_raenge.csv, Spalte auren). ability_ids geht über
## ServerSync an alle. Eingesetzt werden sie nach Prioritätenliste (#85,
## Zauber und Kanäle seit #86; EnemyAi, EnemyAbilityUse).
##
## Bosskampf (#82): Kindknoten „Boss“ (BossEncounter). Hat das KI-Profil
## Phasen, führt er Phase, Phasen- und Kampfzeit (nur Host entscheidet;
## ServerSync überträgt Boss:phase und die Startzeiten).
##
## Graubox: Kapsel mit kleiner „Nase“ in Blickrichtung, Farbe der Familie
## (familien.csv) bzw. Spalte „farbe“, Größe = Spalte „groesse“ (Modell und
## Kollision). Tod: Das Modell kippt um (Unit.on_death_changed); die Leiche
## entfernt UnitCombat nach leiche_dauer Sekunden.
##
## Netzwerk: Der Host erzeugt Gegner (EnemySpawnManager, Entwickler-Panel)
## unter %Units; der UnitSpawner überträgt sie. „ServerSync“ überträgt
## enemy_id, level, Position und Drehung, „StatsSync“ Leben, Werte, Auren
## und Bedrohung, „CastSync“ Zauber (alle Authority Host). Clients leiten
## Name, Farbe und Größe aus denselben Tabellen ab.
## Seit #37 überträgt ServerSync außerdem KI-Zustand, Laufweg und
## Ausgangspunkt (Ai:state, Ai:path, Ai:home) sowie net_motion (Host-Zeit,
## Position, Drehung, höchstens sync_rate_hz-mal pro Sekunde). Clients zeigen
## das Modell daraus leicht verzögert und weich interpoliert (wie fremde
## Spieler, NetworkSettings.interpolation_delay_ms); die Kollision bleibt an
## der vom Host übertragenen Position.
## Sprechblasen (#80): Der Host würfelt den Text (say_line) und schickt ihn
## per RPC speak an alle Peers in der Welt (say); flüchtig, nicht im Sync.

## Spalte in gegner.csv → Wert im Wertesystem (Prozentwerte, leer = Formel).
const AVOIDANCE_COLUMNS := {"ausweichen": &"dodge", "parieren": &"parry", "blocken": &"block"}
## Graubox: Maße der Kapsel bei groesse 1 (wie die Kollision in enemy.tscn).
const BODY_RADIUS := 0.4
const BODY_HEIGHT := 1.8
## Kampfarten, die auf Abstand kämpfen (Positionierung der KI, Waffe mit
## Fernkampf-Zustand; Schlagschaden der Zauber, faktor_quelle waffe).
const RANGED_KINDS: Array[String] = ["fernkampf", "zauberwirker"]
const NETWORK_SETTINGS: NetworkSettings = preload("res://data/network/network_settings.tres")
## Springt ein Gegner weiter als so viele Meter (Zurücksetzen, Teleport),
## wird nicht interpoliert.
const SNAP_DISTANCE := 8.0

## Host → Clients (ServerSync): [Host-Zeit in s, Position, Drehung um Y].
## Clients puffern die Werte und interpolieren das Modell.
var net_motion: Array = []:
	set(value):
		net_motion = value
		if not Network.is_host():
			_push_motion(value)

## Zeile in gegner.csv. Beim Erzeugen gesetzt (Host) und übertragen.
@export var enemy_id: StringName = &"":
	set(value):
		enemy_id = value
		if is_node_ready():
			_apply_data()

## Stufe (vom Spawn gewürfelt bzw. Entwickler-Panel). Übertragen.
@export var level: int = 1:
	set(value):
		level = maxi(1, value)
		if is_node_ready():
			_apply_data()

## Fähigkeiten (#79): IDs der Fähigkeits-.tres, vom Host beim Erscheinen aus
## den Pools gezogen (EnemyAbilityPool) und über ServerSync an alle
## übertragen (auch an später Beitretende). Clients ziehen nie selbst. Bis
## #85 setzt niemand sie ein.
var ability_ids := PackedStringArray()

## Host (#38): Gebiet, in dem der Gegner erschienen ist (Spalte gebiet der
## Spawngruppe), für die Gebietsbeute. Leer bei frei erzeugten Gegnern.
var zone_id: StringName = &""
## Host (#103): Spawngruppe, aus der der Gegner erschienen ist (Spalte
## beutetabelle der Spawngruppe, z. B. Questbeute). Leer bei frei erzeugten.
var spawn_group_id: StringName = &""

var _row: TableRow = null
## Host: Zufall für das Ziehen der Fähigkeiten (#79).
var _ability_rng := RandomNumberGenerator.new()
## Eigene Waffe (#37): [Nahkampf, Fernkampf], beim Ändern der Daten neu.
var _weapons: Array = [null, null]
## Host: zuletzt übertragene Bewegung und Zeitpunkt (net_motion).
var _sent_position := Vector3.INF
var _sent_yaw := INF
var _sent_at := -INF
## Client: empfangene Bewegungen [Zeit, Position, Drehung], älteste zuerst.
var _motion: Array[Array] = []

@onready var _stats: CharacterStats = $Stats
@onready var _server_sync: MultiplayerSynchronizer = $ServerSync
@onready var _stats_sync: MultiplayerSynchronizer = $StatsSync
@onready var _ai: EnemyAi = get_node_or_null(^"Ai") as EnemyAi
@onready var _boss: BossEncounter = get_node_or_null(^"Boss") as BossEncounter


func _enter_tree() -> void:
	# Die Synchronizer gehören immer dem Host.
	$ServerSync.set_multiplayer_authority(1)
	$StatsSync.set_multiplayer_authority(1)
	$CastSync.set_multiplayer_authority(1)


func _ready() -> void:
	for sync in [_server_sync, _stats_sync, $CastSync]:
		sync.add_visibility_filter(Network.is_peer_in_world)
	_ability_rng.randomize()
	_apply_data()


## Sendet den Gegner auch an Peers, die inzwischen die Welt geladen haben.
func refresh_visibility() -> void:
	for sync in [_server_sync, _stats_sync, $CastSync]:
		sync.update_visibility()


func _process(_delta: float) -> void:
	if Network.is_host():
		_publish_motion()
	else:
		_interpolate_model()


# --- KI (#37) ----------------------------------------------------------------

## KI-Knoten (EnemyAi) oder null.
func get_ai() -> EnemyAi:
	return _ai


## Ablauf des Bosskampfs (#82, Kindknoten „Boss“) oder null. Er ist nur
## tätig, wenn das KI-Profil Phasen hat (is_boss_encounter).
func get_boss() -> BossEncounter:
	return _boss


## Bosskampf mit Phasen (#82)?
func is_boss_encounter() -> bool:
	return _boss != null and get_ai_profile().has_phases()


## Verhaltensprofil aus der Spalte ki_profil (leer = „standard“).
func get_ai_profile() -> AiProfileData:
	var id := StringName(str(_row.get_value("ki_profil", ""))) if _row != null else &""
	return AiProfileData.get_profile(id)


## Kampfart aus gegner.csv („nahkampf“, „fernkampf“, „zauberwirker“).
func get_attack_kind() -> String:
	return String(_row.get_value("kampfart", "nahkampf")) if _row != null else "nahkampf"


## Kämpft der Gegner auf Abstand (Fernkämpfer und Zauberwirker)?
func is_ranged_attacker() -> bool:
	return RANGED_KINDS.has(get_attack_kind())


## Hat der Gegner einen automatischen Angriff (Schlag bzw. Schuss)?
## Zauberwirker nicht (#86): Ist kein Zauber einsetzbar, warten sie.
func uses_auto_attack() -> bool:
	return get_attack_kind() != "zauberwirker"


## Eigene Waffe aus den Daten (Combat.weapon_row): Schaden aus
## get_damage_range, Tempo aus angriffstempo, Schule aus schule; Fernkämpfer
## schießen bis fernkampf_abstand des KI-Profils.
func get_natural_weapon_row(ranged: bool) -> TableRow:
	if _row == null:
		return null
	var index := 1 if ranged and is_ranged_attacker() else 0
	if _weapons[index] == null:
		var damage := get_damage_range()
		var row := TableRow.new()
		row.table = "gegner"
		row.values = {
			"id": String(enemy_id),
			"name": get_unit_name(),
			"tempo": maxf(0.1, float(_row.get_value("angriffstempo", 2.0))),
			"schaden_min": damage.x,
			"schaden_max": maxf(damage.x, damage.y),
			"reichweite": get_ai_profile().fernkampf_abstand if index == 1 else 0.0,
			"schule": String(_row.get_value("schule", "physisch")),
		}
		_weapons[index] = row
	return _weapons[index]


## Host: Neue Einträge auf der Bedrohungsliste nur, solange der Gegner nicht
## zurückläuft.
func accepts_threat() -> bool:
	return _ai == null or _ai.state != EnemyAi.State.RETURN


## Host (#80): Sprechblase mit fertigem Text an alle (auch an sich selbst).
## Clients würfeln nie selbst, sie zeigen nur, was der Host schickt. Peers,
## die die Welt noch nicht geladen haben, bekommen nichts; die Blase wird
## auch später Beitretenden nicht nachgereicht.
func say(text: String) -> void:
	if not Network.is_host() or text == "" or not is_inside_tree():
		return
	speak(text)
	for peer in multiplayer.get_peers():
		if Network.is_peer_in_world(peer):
			speak.rpc_id(peer, text)


## Host (#80): Text zur Spruch-ID aus sprueche.csv würfeln und sagen.
## Gibt den gewürfelten Text zurück (leer = keiner).
func say_line(line_id: StringName, rng: RandomNumberGenerator) -> String:
	if not Network.is_host():
		return ""
	var text := SpeechLines.pick(line_id, rng)
	say(text)
	return text


## Sprechblase (#80), Ereignis vom Host an alle: zeigt den Text über dem
## Gegner (Unit.show_speech, NameplateLayer).
@rpc("authority", "call_local", "reliable")
func speak(text: String) -> void:
	show_speech(text)


## Beim Zurücklaufen weicht der Gegner allem aus („Ausgewichen“).
func is_evading() -> bool:
	return _ai != null and _ai.state == EnemyAi.State.RETURN


## Mit KI endet der Kampf erst beim Zurücksetzen (EnemyAi).
func keeps_combat_with_threat() -> bool:
	return _ai != null


# --- Daten -------------------------------------------------------------------

## Zeile in gegner.csv oder null.
func get_row() -> TableRow:
	return _row


## Grundwerte einer Stufe aus gegner_stufenwerte.csv. Fehlt die Stufe, gilt
## die höchste vorhandene darunter (darüber: die kleinste vorhandene).
static func level_row(p_level: int) -> TableRow:
	var exact := Data.gegner_stufenwerte(p_level)
	if exact != null:
		return exact
	var below: TableRow = null
	var lowest: TableRow = null
	for candidate: TableRow in Data.rows("gegner_stufenwerte"):
		var s := int(candidate.get_value("stufe", 0))
		if s <= p_level and (below == null or s > int(below.get_value("stufe", 0))):
			below = candidate
		if lowest == null or s < int(lowest.get_value("stufe", 0)):
			lowest = candidate
	return below if below != null else lowest


## Werte eines Gegnertyps auf einer Stufe: Stufe × Rang × Modifikatoren.
## Schlüssel: max_health, armor, spell_ward, damage_min, damage_max,
## experience (Grundwert × Rang, ohne Stufenunterschied) und die
## Ausweich-/Parier-/Blockchance, sofern in gegner.csv gesetzt. Leer, wenn
## Typ oder Stufenwerte fehlen.
static func values_for(id: StringName, p_level: int) -> Dictionary:
	var row := Data.gegner(id)
	var base := level_row(p_level)
	if row == null or base == null:
		return {}
	var rank := Data.gegner_rang(String(row.get_value("rang", "normal")))
	var health_factor := float(rank.get_value("leben_faktor", 1.0)) if rank != null else 1.0
	var damage_factor := float(rank.get_value("schaden_faktor", 1.0)) if rank != null else 1.0
	var xp_factor := float(rank.get_value("erfahrung_faktor", 1.0)) if rank != null else 1.0
	var damage_mod := float(row.get_value("schaden_mod", 1.0))
	var result := {
		&"max_health": roundf(float(base.get_value("leben", 1)) * health_factor
				* float(row.get_value("leben_mod", 1.0))),
		&"armor": roundf(float(base.get_value("ruestung", 0)) * float(row.get_value("ruestung_mod", 1.0))),
		&"spell_ward": roundf(float(base.get_value("zauberschutz", 0))
				* float(row.get_value("zauberschutz_mod", 1.0))),
		&"damage_min": float(base.get_value("schaden_min", 0)) * damage_factor * damage_mod,
		&"damage_max": float(base.get_value("schaden_max", 0)) * damage_factor * damage_mod,
		&"experience": roundi(float(base.get_value("erfahrung", 0)) * xp_factor),
	}
	result[&"max_health"] = maxf(1.0, result[&"max_health"])
	for column: String in AVOIDANCE_COLUMNS:
		if not row.is_blank(column):
			result[AVOIDANCE_COLUMNS[column]] = float(row.get_value(column, 0.0))
	return result


## Platzhalterfarbe: Spalte „farbe“ in gegner.csv, sonst die der Familie
## (familien.csv), sonst Weiß.
static func placeholder_color(id: StringName) -> Color:
	var row := Data.gegner(id)
	if row == null:
		return Color.WHITE
	if not row.is_blank("farbe"):
		return row.get_value("farbe", Color.WHITE)
	var family := Data.familie(StringName(str(row.get_value("familie", ""))))
	return family.get_value("farbe", Color.WHITE) if family != null else Color.WHITE


## Schaden eines Schlags vor Rüstung [min, max] (Stufe × Rang × schaden_mod),
## für den automatischen Angriff der KI (#37).
func get_damage_range() -> Vector2:
	var values := values_for(enemy_id, level)
	return Vector2(values.get(&"damage_min", 0.0), values.get(&"damage_max", 0.0))


## Familie (ID aus familien.csv), z. B. „tier“. Das ist die Rasse (#79).
func get_family() -> StringName:
	return StringName(str(_row.get_value("familie", ""))) if _row != null else &""


## Gegnerklasse (ID aus gegnerklassen.csv, #79), z. B. „wolf“.
func get_enemy_class() -> StringName:
	return StringName(str(_row.get_value("klasse", ""))) if _row != null else &""


# --- Fähigkeiten und Rang-Besonderheiten (#79) --------------------------------

## Gezogene Fähigkeiten (IDs), auf allen Instanzen gleich.
func get_ability_ids() -> PackedStringArray:
	return ability_ids


## Gezogene Fähigkeiten als AbilityData (fehlende IDs fallen weg).
func get_abilities() -> Array[AbilityData]:
	var result: Array[AbilityData] = []
	for id in ability_ids:
		var ability := GameData.get_ability(StringName(id))
		if ability != null:
			result.append(ability)
	return result


## Host: Fähigkeiten neu aus den Pools ziehen (beim Erscheinen und Respawn).
func draw_abilities() -> void:
	if not multiplayer.is_server():
		return
	ability_ids = EnemyAbilityPool.draw_for(enemy_id, level, _ability_rng)


## Host: fester Startwert für das Ziehen (Tests); danach neu ziehen.
func set_ability_seed(value: int) -> void:
	_ability_rng.seed = value
	draw_abilities()


## Auren des Rangs (Spalte auren in gegner_raenge.csv) als IDs.
func get_rank_aura_ids() -> PackedStringArray:
	return EnemyAbilityPool.rank_auras_for(enemy_id)


## Host: Rang-Auren dauerhaft auf den Gegner legen (beim Erscheinen und nach
## dem Zurücksetzen der KI, das alle Auren entfernt).
func apply_rank_auras() -> void:
	var combat := get_combat()
	if not multiplayer.is_server() or combat == null or is_dead():
		return
	for id in get_rank_aura_ids():
		var aura := GameData.get_aura(StringName(id))
		if aura != null and combat.get_stacks(aura.id) <= 0:
			combat.apply_aura(aura, self)


# --- Einheit -----------------------------------------------------------------

func get_unit_name() -> String:
	return String(_row.get_value("name", enemy_id)) if _row != null else String(enemy_id)


func get_unit_title() -> String:
	return String(_row.get_value("titel", "")) if _row != null else ""


func get_stats() -> CharacterStats:
	return _stats


func get_base_level() -> int:
	return level


func get_base_reaction() -> Unit.Reaction:
	return Unit.reaction_from_id(String(_row.get_value("gesinnung", "feindlich"))) if _row != null \
			else Unit.Reaction.HOSTILE


func get_rank() -> Unit.Rank:
	return Unit.rank_from_id(String(_row.get_value("rang", "normal"))) if _row != null else Unit.Rank.NORMAL


## Gegner geben beim Tod Erfahrung (#27, ExperienceService).
func gives_experience() -> bool:
	return true


func get_stat_base_overrides() -> Dictionary:
	var values := values_for(enemy_id, level)
	var result := {}
	for stat: StringName in [&"max_health", &"armor", &"spell_ward", &"dodge", &"parry", &"block"]:
		if values.has(stat):
			result[stat] = values[stat]
	return result


func get_base_immunities() -> PackedStringArray:
	var result := PackedStringArray()
	if _row != null:
		for id: Variant in _row.get_value("immunitaeten", []):
			result.append(str(id))
	return result


# --- Intern ------------------------------------------------------------------

func _apply_data() -> void:
	_row = Data.gegner(enemy_id)
	_weapons = [null, null]
	if _row == null and enemy_id != &"":
		push_warning("Enemy: Gegner „%s“ fehlt in gegner.csv." % enemy_id)
	_apply_placeholder()
	if multiplayer.is_server() and _row != null:
		# Waffen-Zustände (#37): Nahkampfwaffe erlaubt Parieren, Fernkampf
		# lässt UnitCaster außerhalb der Nahkampfreichweite schießen.
		var kind := get_attack_kind()
		_stats.set_flag(StatBlock.FLAG_MELEE_WEAPON, kind == "nahkampf")
		_stats.set_flag(StatBlock.FLAG_RANGED_WEAPON, RANGED_KINDS.has(kind))
	_stats.refresh_from_unit()
	_stats.reapply()
	if multiplayer.is_server() and not is_dead():
		_stats.refill()
	# Fähigkeiten und Rang-Besonderheiten (#79): nur der Host zieht.
	if multiplayer.is_server():
		draw_abilities()
		apply_rank_auras()
	unit_changed.emit()


## Graubox: Farbe und Größe aus den Daten.
func _apply_placeholder() -> void:
	var size := float(_row.get_value("groesse", 1.0)) if _row != null else 1.0
	var model := $Model as Node3D
	model.scale = Vector3.ONE * size
	var collision := $Collision as CollisionShape3D
	collision.scale = Vector3.ONE * size
	collision.position.y = BODY_HEIGHT / 2.0 * size
	var material := StandardMaterial3D.new()
	material.albedo_color = placeholder_color(enemy_id)
	for node in model.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_override = material


# --- Bewegung im Netzwerk (#37) -----------------------------------------------

## Host: Position und Drehung übertragen, wenn sie sich geändert haben
## (höchstens sync_rate_hz-mal pro Sekunde; die letzte Änderung immer).
func _publish_motion() -> void:
	if not is_inside_tree():
		return
	var position_now := global_position
	var yaw := rotation.y
	if position_now == _sent_position and is_equal_approx(yaw, _sent_yaw):
		return
	var now := Network.host_time()
	if now - _sent_at < 1.0 / maxf(1.0, NETWORK_SETTINGS.sync_rate_hz):
		return
	_sent_position = position_now
	_sent_yaw = yaw
	_sent_at = now
	net_motion = [now, position_now, yaw]


## Client: empfangene Bewegung puffern (Sprünge leeren den Puffer).
func _push_motion(value: Array) -> void:
	if value.size() < 3:
		return
	var entry: Array = [float(value[0]), value[1] as Vector3, float(value[2])]
	if not _motion.is_empty():
		var last: Array = _motion[-1]
		if entry[0] <= last[0]:
			return
		if (entry[1] as Vector3).distance_to(last[1]) > SNAP_DISTANCE:
			_motion.clear()
	_motion.append(entry)
	while _motion.size() > int(NETWORK_SETTINGS.sync_rate_hz) + 2:
		_motion.pop_front()


## Client: Modell weich zwischen zwei empfangenen Ständen zeigen, so weit in
## der Vergangenheit wie fremde Spieler (interpolation_delay_ms). Der Körper
## (Kollision, Namensplakette) bleibt an der übertragenen Position.
func _interpolate_model() -> void:
	var model := get_node_or_null(^"Model") as Node3D
	if model == null:
		return
	if _motion.is_empty() or is_dead() or not is_inside_tree():
		model.position = Vector3.ZERO
		model.rotation.y = 0.0
		return
	var render_time := Network.host_time() - NETWORK_SETTINGS.interpolation_delay_ms / 1000.0
	var sample := sample_motion(_motion, render_time)
	# Weit weg vom Körper (z. B. verpasste Stände): nicht interpolieren.
	if (sample[0] as Vector3).distance_to(global_position) > SNAP_DISTANCE:
		model.position = Vector3.ZERO
		model.rotation.y = 0.0
		return
	model.position = global_basis.inverse() * ((sample[0] as Vector3) - global_position)
	model.rotation.y = wrapf(float(sample[1]) - rotation.y, -PI, PI)


## Position und Drehung zur Zeit time aus Ständen [Zeit, Position, Drehung]
## (älteste zuerst): zwischen zwei Ständen linear, davor bzw. danach der
## erste bzw. letzte. Gibt [Position, Drehung] zurück.
static func sample_motion(entries: Array, time: float) -> Array:
	var older: Array = entries[0]
	if time <= float(older[0]):
		return [older[1], older[2]]
	for entry: Array in entries:
		if float(entry[0]) <= time:
			older = entry
			continue
		var span := float(entry[0]) - float(older[0])
		var t := clampf((time - float(older[0])) / span, 0.0, 1.0) if span > 0.0 else 1.0
		return [(older[1] as Vector3).lerp(entry[1], t), lerp_angle(float(older[2]), float(entry[2]), t)]
	return [older[1], older[2]]
