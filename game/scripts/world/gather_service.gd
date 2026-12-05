class_name GatherService
extends Node
## Sammelobjekte in der Welt (Ticket #125), Kindknoten „Gather“ der Welt
## (GameWorld legt ihn an, wie LootService). Entscheidet ausschließlich auf
## dem Host; Clients schicken über PlayerGather nur Wünsche.
##
## Sammeln (host_gather, Wunsch über PlayerGather): geprüft werden
## - Peer mit Spielfigur, die lebt (im Kampf ist Sammeln erlaubt),
## - Objekt (GatherNode) mit gültiger object_id,
## - Quest des Objekts aktiv und vom Gegenstand fehlt noch etwas
##   (PlayerQuests.host_loot_context, Bestand laut Meldung des Besitzers,
##   unbekannt = 0, #103),
## - waagerechter Abstand Figurmitte–Objektmitte höchstens reichweite
##   (Spalte bzw. sammel_reichweite) + reichweite_toleranz,
## - keine Sperre für (Objekt, Peer) und keine ausstehende Gewährung.
## Dann würfelt der Host die Menge (anzahl_min bis anzahl_max, nicht auf den
## fehlenden Rest gekappt, wie die Questbeute) und schickt dem Besitzer die
## Gewährung (PlayerGather.host_send_grant). Der Besitzer legt den Gegenstand
## in sein Inventar und antwortet ok, voll oder einzigartig
## (host_grant_result). Erst bei ok setzt der Host die Sperre (Ablaufzeit je
## Objekt und Peer nach respawn_s, Zeit des Hosts) und meldet sie dem
## Besitzer mit der Restzeit (PlayerGather.host_send_lock); bei voll oder
## einzigartig bleibt das Objekt verfügbar.
##
## Zustand je Spieler: Sperren gelten nur für den Sammler; Mitspieler
## erfahren nichts. Verlässt ein Peer die Sitzung, verfallen seine Sperren und
## eine ausstehende Gewährung. Sperren sind reiner Laufzeitzustand und werden
## nicht gespeichert. Offline ist die eigene Instanz der Host.

## Host: Ein Spieler hat gesammelt (nach der Antwort ok des Besitzers).
signal gathered(player: PlayerCharacter, node_path: NodePath, item_id: StringName, count: int)

const NODE_NAME := "Gather"
const GROUP := &"gather_service"
## Antwortet der Besitzer so viele Sekunden nicht auf eine Gewährung, gilt sie
## als verfallen (z. B. verlorene Verbindung ohne Verlassen-Meldung).
const PENDING_TIMEOUT_S := 10.0

## Nur für Tests: Verschiebung der Uhr in Sekunden (Wiedererscheinen prüfen).
var time_offset := 0.0

var _world: Node = null
var _rng := RandomNumberGenerator.new()
## Peer → {Pfad des Objekts: Ablaufzeit in Sekunden (now())}.
var _locks: Dictionary = {}
## Peer → [Pfad, Gegenstand, Menge, Zeit] der ausstehenden Gewährung.
var _pending: Dictionary = {}


func _init() -> void:
	name = NODE_NAME
	add_to_group(GROUP)
	_rng.randomize()


## Der Dienst der laufenden Welt oder null.
static func get_instance(tree: SceneTree) -> GatherService:
	return tree.get_first_node_in_group(GROUP) as GatherService if tree != null else null


func setup(world: Node) -> void:
	_world = world
	if not Network.player_left_world.is_connected(_on_player_left_world):
		Network.player_left_world.connect(_on_player_left_world)


## Fester Zufall (Tests).
func set_seed(value: int) -> void:
	_rng.seed = value


## Uhr des Hosts in Sekunden.
func now() -> float:
	return Time.get_ticks_msec() / 1000.0 + time_offset


## Objekt zum Pfad oder null.
func get_node_at(node_path: NodePath) -> GatherNode:
	if node_path.is_empty() or not is_inside_tree():
		return null
	return get_tree().root.get_node_or_null(node_path) as GatherNode


# --- Lesen (Host) --------------------------------------------------------------

## Ist das Objekt für diesen Peer gerade gesperrt (gesammelt, wartet auf
## respawn_s)? Abgelaufene Sperren werden dabei entfernt.
func is_locked(peer: int, node_path: NodePath) -> bool:
	return lock_time_left(peer, node_path) > 0.0


## Restzeit der Sperre in Sekunden (0 = frei).
func lock_time_left(peer: int, node_path: NodePath) -> float:
	var locks: Dictionary = _locks.get(peer, {})
	if not locks.has(node_path):
		return 0.0
	var left := float(locks[node_path]) - now()
	if left <= 0.0:
		locks.erase(node_path)
		if locks.is_empty():
			_locks.erase(peer)
		return 0.0
	return left


## Gesperrte Objekte eines Peers (Pfad → Restzeit), abgelaufene ohne.
func get_locks(peer: int) -> Dictionary:
	var result: Dictionary = {}
	for path: NodePath in (_locks.get(peer, {}) as Dictionary).keys():
		var left := lock_time_left(peer, path)
		if left > 0.0:
			result[path] = left
	return result


func is_pending(peer: int) -> bool:
	if not _pending.has(peer):
		return false
	if now() - float((_pending[peer] as Array)[3]) > PENDING_TIMEOUT_S:
		_pending.erase(peer)
		return false
	return true


## Kann player das Objekt laut Quest gerade sammeln (Quest aktiv, vom
## Gegenstand fehlt noch etwas, Bestand laut Meldung)?
static func host_needs_item(player: PlayerCharacter, node: GatherNode) -> bool:
	var quests := player.get_quests() if player != null else null
	if quests == null or node == null:
		return false
	var context := quests.host_loot_context()
	var quest_id := node.get_quest_id()
	if not context.has(quest_id):
		return false
	var missing: Dictionary = context[quest_id]
	return int(missing.get(node.get_item_id(), 0)) > 0


# --- Sammeln (Host) ------------------------------------------------------------

## Host: Sammelwunsch von player. Gibt "" zurück, wenn die Gewährung
## geschickt wurde, sonst den Grund (für Tests und Log; der Besitzer bekommt
## nur die Ablehnung ohne Text, PlayerGather).
func host_gather(player: PlayerCharacter, node_path: NodePath) -> String:
	if not Network.is_host() or player == null:
		return "kein Host"
	var peer := player.peer_id
	if player.is_dead():
		return "Sammler ist tot"
	var node := get_node_at(node_path)
	if node == null or node.get_row() == null:
		return "kein Sammelobjekt"
	if not host_needs_item(player, node):
		return "keine passende Quest"
	var reach := node.get_gather_range() + Data.konstante(&"reichweite_toleranz", 1.0)
	if node.horizontal_distance_to(player) > reach:
		return "zu weit entfernt"
	if is_locked(peer, node_path):
		return "gesperrt"
	if is_pending(peer):
		return "Gewährung steht noch aus"
	var gather := _player_gather(peer)
	if gather == null:
		return "Spielfigur fehlt"
	var item := node.get_item_id()
	var count := node.roll_count(_rng)
	_pending[peer] = [node_path, item, count, now()]
	gather.host_send_grant(node_path, item, count)
	return ""


## Host: Antwort des Besitzers auf die Gewährung (PlayerGather.Result).
func host_grant_result(player: PlayerCharacter, node_path: NodePath, result: int) -> void:
	if not Network.is_host() or player == null:
		return
	var peer := player.peer_id
	var pending: Variant = _pending.get(peer)
	if not pending is Array or (pending as Array)[0] != node_path:
		return
	_pending.erase(peer)
	if result != PlayerGather.Result.OK:
		return
	var node := get_node_at(node_path)
	var respawn := node.get_respawn_s() if node != null else 60.0
	if not _locks.has(peer):
		_locks[peer] = {}
	(_locks[peer] as Dictionary)[node_path] = now() + respawn
	var gather := _player_gather(peer)
	if gather != null:
		gather.host_send_lock(node_path, respawn)
	gathered.emit(player, node_path, StringName(pending[1]), int(pending[2]))


## Verlässt ein Peer die Sitzung, verfallen seine Sperren und Gewährungen.
func _on_player_left_world(peer_id: int, _display_name := "") -> void:
	if not Network.is_host():
		return
	_locks.erase(peer_id)
	_pending.erase(peer_id)


func _player_gather(peer: int) -> PlayerGather:
	var player: PlayerCharacter = null
	if _world != null and _world.has_method(&"get_player"):
		player = _world.get_player(peer)
	if player == null and _world != null and _world.has_method(&"get_all_players"):
		for candidate: PlayerCharacter in _world.get_all_players():
			if candidate.peer_id == peer:
				player = candidate
	return player.get_gather() if player != null else null
