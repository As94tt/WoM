class_name Npc
extends Unit
## Freundlicher NPC (Ticket #28), z. B. die Dorfbewohnerin im Startdorf. Werte
## aus npcs.csv (npc_id), Rollen aus npc_rollen.csv (NpcRole, registriert in
## NpcRoles), Gespräche aus npc_gespraeche.csv (Rolle „einfach“).
##
## - Freundlich gegenüber Spielern: nicht angreifbar, kein Tab-Ziel (Targeting
##   nimmt nur angreifbare Einheiten), grüne Namensplakette mit Titel
##   („<Dorfbewohnerin>“). Linksklick wählt ihn als Ziel; Rechtsklick und
##   Taste F sprechen ihn an (PlayerInput, PlayerInteraction).
## - Graubox: Kapsel mit Nase in der Farbe aus npcs.csv, Größe „groesse“.
##   Über dem Kopf liegt der Anker „MarkerAnchor“ mit dem Zeichen der Rollen
##   (NpcMarker, Questgeber „!“/„?“, #120; NpcRole.get_marker), nur für die
##   eigene Figur und aus ihrem eigenen Stand.
## - Keine KI. Solange mindestens ein Spieler mit ihm spricht, ist er „im
##   Gespräch“ (busy, Haken für Umherwandern und Wegpunkte aus #118) und dreht
##   sich zum zuletzt ansprechenden Spieler; danach dreht er sich in seine
##   Ausgangsrichtung zurück.
##
## Netzwerk: Der Host erzeugt NPCs aus den NpcSpawnPoints (NpcSpawnManager,
## UnitSpawner der Welt). „ServerSync“ überträgt Kennung, Position und
## Drehung, „StatsSync“ Leben und Auren (wie bei Übungspuppen). Wer gerade mit
## dem NPC spricht, weiß nur der Host (host_begin_talk/host_end_talk); er
## entfernt Spieler, die gestorben, zu weit weg oder nicht mehr in der Welt
## sind. Gesprächsseiten liest jeder Spieler lokal aus den Daten.

## Host: Der NPC ist (nicht mehr) im Gespräch.
signal busy_changed(busy: bool)

## Graubox: Maße der Kapsel bei groesse 1 (wie die Kollision in npc.tscn).
const BODY_HEIGHT := 1.8
## Abstand des Symbol-Ankers über dem Kopf in Metern: auf Höhe des Fußpunkts
## der Namensplakette (Unit.NAMEPLATE_OFFSET). Das Zeichen (NpcMarker) hat eine
## feste Bildschirmgröße und sitzt per Versatz in Pixeln über der Plakette.
const MARKER_OFFSET := Unit.NAMEPLATE_OFFSET
## Drehgeschwindigkeit zum Spieler bzw. zurück, Grad pro Sekunde.
const TURN_SPEED_DEG := 540.0

## Zeile in npcs.csv. Beim Erzeugen gesetzt (Host) und übertragen.
@export var npc_id: StringName = &"":
	set(value):
		npc_id = value
		if is_node_ready():
			_apply_data()

## Host: Im Gespräch mit mindestens einem Spieler.
var busy := false

var _row: TableRow = null
var _roles: Array[NpcRole] = []
var _roles_for: StringName = &""
## Host: Peer-ID → true für alle Spieler im Gespräch.
var _talkers: Dictionary = {}
## Host: zuletzt ansprechender Spieler (0 = keiner).
var _face_peer := 0
## Host: Blickrichtung beim Erscheinen (Drehung um die Hochachse).
var _home_yaw := 0.0

@onready var _stats: CharacterStats = $Stats
@onready var _server_sync: MultiplayerSynchronizer = $ServerSync
@onready var _stats_sync: MultiplayerSynchronizer = $StatsSync


func _enter_tree() -> void:
	# Die Synchronizer gehören immer dem Host.
	$ServerSync.set_multiplayer_authority(1)
	$StatsSync.set_multiplayer_authority(1)
	$CastSync.set_multiplayer_authority(1)


func _ready() -> void:
	for sync in [_server_sync, _stats_sync, $CastSync]:
		sync.add_visibility_filter(Network.is_peer_in_world)
	_stats.regeneration_enabled = false
	_home_yaw = rotation.y
	_apply_data()


## Sendet den NPC auch an Peers, die inzwischen die Welt geladen haben.
func refresh_visibility() -> void:
	for sync in [_server_sync, _stats_sync, $CastSync]:
		sync.update_visibility()
	var stock := get_stock()
	if stock != null:
		stock.refresh_visibility()


func _physics_process(delta: float) -> void:
	if not Network.is_host():
		return
	if not _talkers.is_empty():
		_host_check_talkers()
	_host_turn(delta)


# --- Einheit -----------------------------------------------------------------

func get_unit_name() -> String:
	return str(_row.get_value("name", npc_id)) if _row != null else String(npc_id)


func get_unit_title() -> String:
	var title := str(_row.get_value("titel", "")) if _row != null else ""
	return "<%s>" % title if title != "" else ""


func get_stats() -> CharacterStats:
	return _stats


func get_base_reaction() -> Unit.Reaction:
	return Unit.reaction_from_id(str(_row.get_value("gesinnung", "freundlich"))) if _row != null \
			else Unit.Reaction.FRIENDLY


## Feste Grundwerte: Leben aus npc_leben (Platzhalter).
func get_stat_base_overrides() -> Dictionary:
	return {&"max_health": Data.konstante(&"npc_leben", 100.0)}


## NPCs stehen fest (Rückstoß, Heranziehen wirken nicht).
func can_be_moved() -> bool:
	return false


# --- Rollen und Ansprechen -----------------------------------------------------

## Rollen in der Reihenfolge aus npc_rollen.csv (lokal aus den Daten).
func get_roles() -> Array[NpcRole]:
	if _roles_for != npc_id:
		_roles.clear()
		for row: TableRow in Data.npc_rollen(npc_id):
			var role := NpcRoles.create(row)
			if role != null:
				role.set_npc(self)
				_roles.append(role)
		_roles_for = npc_id
	return _roles


## Hauptrolle (erste Rolle) oder null.
func get_main_role() -> NpcRole:
	var roles := get_roles()
	return roles[0] if not roles.is_empty() else null


## Rolle „haendler“ (#116) oder null; parameter = Händler-ID in haendler.csv.
func get_merchant_role() -> NpcRole:
	for role in get_roles():
		if role.role_id == MerchantRules.ROLE_ID:
			return role
	return null


func is_merchant() -> bool:
	return get_merchant_role() != null


## Vorrat des Händlers (#116, Kindknoten „Stock“) oder null.
func get_stock() -> MerchantStock:
	return get_node_or_null(^"Stock") as MerchantStock


## Mauszeiger über dem NPC (Hauptrolle; ohne Rolle „Sprechen“).
func get_cursor() -> StringName:
	var role := get_main_role()
	return role.get_cursor() if role != null else &"talk"


## Ansprechreichweite in Metern (Rand zu Rand): Spalte „reichweite“, sonst
## npc_reichweite.
func get_interact_range() -> float:
	if _row != null and not _row.is_blank("reichweite"):
		return float(_row.get_value("reichweite", 5.0))
	return Data.konstante(&"npc_reichweite", 5.0)


## Ab dieser Entfernung schließt sich der Dialog (Reichweite + npc_schliessen_zusatz).
func get_close_range() -> float:
	return get_interact_range() + Data.konstante(&"npc_schliessen_zusatz", 3.0)


## Begrüßungen aus npcs.csv (ohne ersetzte Platzhalter).
func get_greetings() -> PackedStringArray:
	var result: PackedStringArray = []
	if _row != null:
		for text: Variant in _row.get_value("begruessungen", []):
			result.append(str(text))
	return result


## Eine zufällige Begrüßung (rng für feste Werte in Tests); ohne Begrüßungen
## der Text der Startseite.
func pick_greeting(rng: RandomNumberGenerator = null) -> String:
	var greetings := get_greetings()
	if greetings.is_empty():
		return NpcConversation.for_npc(npc_id).get_text(NpcConversation.START)
	if rng == null:
		return greetings[randi() % greetings.size()]
	return greetings[rng.randi_range(0, greetings.size() - 1)]


## Anker über dem Kopf für das Rollensymbol (NpcMarker, #120).
func get_marker_anchor() -> Node3D:
	return get_node_or_null(^"MarkerAnchor") as Node3D


## Zeichen über dem Kopf für player: das wichtigste Zeichen aller Rollen
## (NpcRole.MARKER_PRIORITY: abgebbar vor verfügbar vor in Arbeit), sonst
## NpcRole.MARKER_NONE. Rein lokal aus dem eigenen Stand.
func get_marker(player: Unit) -> StringName:
	var best := NpcRole.MARKER_NONE
	for role in get_roles():
		var marker := role.get_marker(player)
		if int(NpcRole.MARKER_PRIORITY.get(marker, 0)) > int(NpcRole.MARKER_PRIORITY.get(best, 0)):
			best = marker
	return best


## Anzeige über dem Kopf (NpcMarker) oder null.
func get_marker_label() -> NpcMarker:
	var anchor := get_marker_anchor()
	return anchor.get_node_or_null(^"Marker") as NpcMarker if anchor != null else null


# --- Gespräch (Host) -----------------------------------------------------------

## Host: player spricht jetzt mit dem NPC; er dreht sich zu ihm.
func host_begin_talk(player: Unit) -> void:
	if not Network.is_host() or player == null:
		return
	var peer := player.get_controlling_peer()
	_talkers[peer] = true
	_face_peer = peer
	_set_busy(true)


## Host: Der Spieler mit dieser Peer-ID spricht nicht mehr mit dem NPC.
func host_end_talk(peer: int) -> void:
	if not Network.is_host() or not _talkers.has(peer):
		return
	_talkers.erase(peer)
	if _face_peer == peer:
		_face_peer = int(_talkers.keys().back()) if not _talkers.is_empty() else 0
	if _talkers.is_empty():
		_set_busy(false)


## Host: Peer-IDs der Spieler im Gespräch.
func get_talker_peers() -> Array[int]:
	var result: Array[int] = []
	for peer: int in _talkers:
		result.append(peer)
	return result


func is_talking_with(peer: int) -> bool:
	return _talkers.has(peer)


## Host: Peer, zu dem sich der NPC dreht (0 = keiner).
func get_face_peer() -> int:
	return _face_peer


## Host: Spieler entfernen, die nicht mehr da, tot oder zu weit weg sind.
func _host_check_talkers() -> void:
	var reach := get_close_range() + Data.konstante(&"reichweite_toleranz", 1.0)
	for peer: int in _talkers.keys():
		var player := _player_for(peer)
		if player == null or player.is_dead() or distance_to_unit(player) > reach:
			host_end_talk(peer)


## Host: zum zuletzt ansprechenden Spieler drehen, ohne Gespräch zurück in
## die Ausgangsrichtung.
func _host_turn(delta: float) -> void:
	var target_yaw := _home_yaw
	var player := _player_for(_face_peer) if _face_peer != 0 else null
	if player != null:
		var to := player.global_position - global_position
		to.y = 0.0
		if to.length_squared() > 0.0001:
			target_yaw = atan2(-to.x, -to.z)
	var diff := wrapf(target_yaw - rotation.y, -PI, PI)
	if absf(diff) < 0.001:
		return
	var step := deg_to_rad(TURN_SPEED_DEG) * delta
	rotation.y = wrapf(rotation.y + clampf(diff, -step, step), -PI, PI)


## Host: Blick sofort auf den Zielspieler bzw. die Ausgangsrichtung (Tests).
func host_turn_now() -> void:
	_host_turn(INF)


func _player_for(peer: int) -> Unit:
	if not is_inside_tree():
		return null
	for unit in Unit.all_units(get_tree()):
		if unit.is_player_unit() and unit.get_controlling_peer() == peer:
			return unit
	return null


func _set_busy(value: bool) -> void:
	if busy == value:
		return
	busy = value
	busy_changed.emit(value)


# --- Intern ------------------------------------------------------------------

func _apply_data() -> void:
	_row = Data.npc(npc_id)
	if _row == null and npc_id != &"":
		push_warning("Npc: NPC „%s“ fehlt in npcs.csv." % npc_id)
	_roles_for = &""
	_apply_placeholder()
	var stock := get_stock()
	if stock != null:
		var role := get_merchant_role()
		stock.setup(StringName(role.parameter) if role != null else &"")
	var marker := get_marker_label()
	if marker != null:
		marker.refresh()
	_stats.refresh_from_unit()
	_stats.reapply()
	if Network.is_host():
		_stats.refill()
	unit_changed.emit()


## Graubox: Farbe und Größe aus den Daten, Anker über dem Kopf.
func _apply_placeholder() -> void:
	var size := float(_row.get_value("groesse", 1.0)) if _row != null else 1.0
	var model := $Model as Node3D
	model.scale = Vector3.ONE * size
	var collision := $Collision as CollisionShape3D
	collision.scale = Vector3.ONE * size
	collision.position.y = BODY_HEIGHT / 2.0 * size
	var anchor := get_marker_anchor()
	if anchor != null:
		anchor.position.y = BODY_HEIGHT * size + MARKER_OFFSET
	var material := StandardMaterial3D.new()
	material.albedo_color = _row.get_value("farbe", Color.WHITE) if _row != null else Color.WHITE
	for node in model.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_override = material
