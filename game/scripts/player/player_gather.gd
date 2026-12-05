class_name PlayerGather
extends Node
## Sammelobjekte einer Spielfigur (Ticket #125), Kindknoten „Gather“ der
## Spielfigur (player.tscn), aufgebaut nach dem Muster von PlayerLoot. Die
## Seite des Besitzers: welche Objekte (GatherNode) er gerade sammeln kann
## (Glitzern, anklickbar), welche für ihn gesperrt sind, Wunsch an den Host
## und das Gutschreiben im eigenen Inventar.
##
## Ablauf (Host entscheidet, GatherService):
## 1. Anzeige beim Besitzer: Sammelbar ist ein Objekt, wenn seine Quest aktiv
##    ist, vom Gegenstand noch etwas fehlt (PlayerQuests.get_progress) und es
##    nicht gesperrt ist. refresh_nodes setzt den Zustand aller Objekte
##    (GatherNode.set_local_state) nach Queständerungen, Inventaränderungen,
##    neuen und abgelaufenen Sperren.
## 2. Sammeln (Rechtsklick auf das Objekt: pick_at; Taste F: gather_nearest,
##    PlayerInput): request_gather prüft Leben, Reichweite, Sperre und dass
##    kein Wunsch offen ist, und schickt den Pfad an den Host (_rpc_gather).
##    Bis zur Antwort bleibt jeder weitere Wunsch gesperrt.
## 3. Der Host gewährt Gegenstand und Menge (host_send_grant → _rpc_grant). Der
##    Besitzer legt sie in sein Inventar (Inventory.add_item) und antwortet
##    ok, voll oder einzigartig (_rpc_grant_result). Bei ok sperrt der Host
##    das Objekt für ihn und meldet die Restzeit (host_send_lock → _rpc_lock);
##    der Besitzer blendet es bis dahin aus. Lehnt der Host ab, kommt
##    _rpc_rejected (ohne Meldung).
## Das Inventar liegt nur beim Besitzer (#18). Mitspieler erfahren nichts vom
## Sammeln. Sperren sind Laufzeitzustand und werden nicht gespeichert. Ohne
## Sitzung ist die eigene Instanz der Host, derselbe Weg läuft dann ohne
## Netzwerk.

## Nur beim Besitzer: Gegenstände ({"id", "count"}) gesammelt.
signal gather_received(items: Array)
## Nur beim Besitzer: Sammeln ging nicht, z. B. „Inventar ist voll.“
signal gather_failed(message: String)
## Nur beim Besitzer: Sperren oder Sammelbarkeit haben sich geändert.
signal state_changed

## Antwort an den Host.
enum Result { OK, FULL, UNIQUE, UNKNOWN }

## Klick-Strahl: Welt verdeckt, Ebene 4 „Sammelobjekte“ trifft.
const PICK_MASK := 1 | GatherNode.PHYSICS_LAYER
const PICK_RAY_LENGTH := 300.0
## Ohne Antwort des Hosts wird ein offener Wunsch nach so vielen Sekunden
## freigegeben.
const WAIT_TIMEOUT_S := 5.0

## Nur für Tests: Verschiebung der Uhr in Sekunden (Wiedererscheinen prüfen).
var time_offset := 0.0

var _player: PlayerCharacter = null
var _inventory: Inventory = null
var _quests: PlayerQuests = null
## Besitzer: Pfad des Objekts → Ablaufzeit der Sperre (now()).
var _locks: Dictionary = {}
## Besitzer: Pfad des offenen Wunsches (leer = keiner) und Startzeit.
var _waiting: NodePath = NodePath()
var _waiting_since := 0.0
## Besitzer: Anzahl gerade sammelbarer Objekte (Zeiger nur dann prüfen).
var _gatherable_count := 0


func _enter_tree() -> void:
	_player = get_parent() as PlayerCharacter


func _ready() -> void:
	if _player == null:
		return
	_quests = _player.get_quests()
	if _quests != null and not _quests.quests_changed.is_connected(refresh_nodes):
		_quests.quests_changed.connect(refresh_nodes)
	if _is_owner():
		refresh_nodes.call_deferred()


func _process(_delta: float) -> void:
	if _locks.is_empty() and _waiting.is_empty():
		return
	var t := now()
	if not _waiting.is_empty() and t - _waiting_since > WAIT_TIMEOUT_S:
		_waiting = NodePath()
	var expired := false
	for path: NodePath in _locks.keys():
		if float(_locks[path]) <= t:
			_locks.erase(path)
			expired = true
	if expired:
		refresh_nodes()


## Besitzer: Inventar, in das gesammelte Gegenstände kommen (GameWorld; Tests
## eigenes).
func attach_inventory(inventory: Inventory) -> void:
	if _inventory != null and _inventory.changed.is_connected(refresh_nodes):
		_inventory.changed.disconnect(refresh_nodes)
	_inventory = inventory
	if _inventory != null:
		_inventory.changed.connect(refresh_nodes)
	refresh_nodes()


func get_inventory() -> Inventory:
	return _inventory


## Uhr des Besitzers in Sekunden.
func now() -> float:
	return Time.get_ticks_msec() / 1000.0 + time_offset


# --- Lesen (Besitzer) --------------------------------------------------------

## Ist das Objekt für die eigene Figur gesperrt (gesammelt, respawn_s läuft)?
func is_locked(node: GatherNode) -> bool:
	return node != null and is_instance_valid(node) and node.is_inside_tree() \
			and float(_locks.get(node.get_path(), 0.0)) > now()


## Restzeit der eigenen Sperre in Sekunden (0 = frei).
func lock_time_left(node: GatherNode) -> float:
	if node == null or not node.is_inside_tree():
		return 0.0
	return maxf(0.0, float(_locks.get(node.get_path(), 0.0)) - now())


## Braucht die eigene Figur den Gegenstand des Objekts (Quest aktiv, Ziel
## unerfüllt)? Grundlage ist der bestätigte Questzustand und das Inventar.
func needs_item(node: GatherNode) -> bool:
	if node == null or _quests == null or node.get_row() == null:
		return false
	var quest_id := node.get_quest_id()
	if not _quests.is_active(quest_id):
		return false
	var item := node.get_item_id()
	var goals := Data.quest_ziele(quest_id)
	for i in goals.size():
		if QuestRules.is_collect(goals[i]) and StringName(str(goals[i].get_value("ziel", ""))) == item \
				and _quests.get_progress(quest_id, i) < int(goals[i].get_value("anzahl", 1)):
			return true
	return false


## Kann die eigene Figur das Objekt gerade sammeln (Quest, Ziel, nicht
## gesperrt)? Reichweite zählt hier nicht.
func can_gather(node: GatherNode) -> bool:
	return node != null and is_instance_valid(node) and node.is_inside_tree() \
			and not is_locked(node) and needs_item(node)


func is_in_range(node: GatherNode) -> bool:
	return _player != null and node != null and node.horizontal_distance_to(_player) <= node.get_gather_range()


## Gibt es gerade ein sammelbares Objekt (für den Mauszeiger)?
func has_any_gatherable() -> bool:
	return _gatherable_count > 0


## Wartet ein Wunsch auf die Antwort des Hosts?
func is_waiting() -> bool:
	return not _waiting.is_empty() and now() - _waiting_since <= WAIT_TIMEOUT_S


## Alle Sammelobjekte im Baum.
func get_nodes() -> Array[GatherNode]:
	var result: Array[GatherNode] = []
	if not is_inside_tree():
		return result
	for node in get_tree().get_nodes_in_group(GatherNode.GROUP):
		if node is GatherNode and not node.is_queued_for_deletion():
			result.append(node)
	return result


## Sammelbares Objekt unter der Bildschirmposition oder null. Der Strahl
## trifft die Welt (verdeckt) und Ebene 4; nicht sammelbare Objekte haben
## keine aktive Kollision und werden nicht getroffen.
func pick_at(screen_position: Vector2) -> GatherNode:
	if _player == null or not is_inside_tree() or _gatherable_count == 0:
		return null
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return null
	var from := camera.project_ray_origin(screen_position)
	var to := from + camera.project_ray_normal(screen_position) * PICK_RAY_LENGTH
	var query := PhysicsRayQueryParameters3D.create(from, to, PICK_MASK)
	var hit := _player.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return null
	var node := hit["collider"] as Node
	while node != null and not node is GatherNode:
		node = node.get_parent()
	var gather := node as GatherNode
	return gather if can_gather(gather) else null


## Nächstes sammelbares Objekt in Reichweite (ohne Blickwinkel) oder null.
func nearest_gatherable() -> GatherNode:
	var best: GatherNode = null
	var best_distance := INF
	for node in get_nodes():
		if not can_gather(node):
			continue
		var distance := node.horizontal_distance_to(_player)
		if distance <= node.get_gather_range() and distance < best_distance:
			best = node
			best_distance = distance
	return best


# --- Sammeln (Besitzer) ------------------------------------------------------

## Objekt sammeln. Gibt "" zurück, wenn der Wunsch gesendet wurde, sonst den
## Grund (Tod und Reichweite auch als gather_failed gemeldet; ohne passende
## Quest, gesperrt oder bei offenem Wunsch ohne Meldung).
func request_gather(node: GatherNode) -> String:
	if not _is_owner():
		return Inventory.MSG_INVALID
	if not can_gather(node):
		return "nicht sammelbar"
	if is_waiting():
		return "Wunsch steht noch aus"
	var reason := ""
	if _player.is_dead():
		reason = AbilityError.text(AbilityError.Code.DEAD)
	elif not is_in_range(node):
		reason = AbilityError.text(AbilityError.Code.OUT_OF_RANGE)
	if reason != "":
		gather_failed.emit(reason)
		return reason
	var path := node.get_path()
	_waiting = path
	_waiting_since = now()
	if Network.is_host():
		var service := GatherService.get_instance(get_tree())
		var host_reason := service.host_gather(_player, path) if service != null else "kein Dienst"
		if host_reason != "" and _waiting == path:
			_waiting = NodePath()
	else:
		_rpc_gather.rpc_id(1, str(path))
	return ""


## Taste F: nächstes sammelbares Objekt in Reichweite sammeln. false, wenn es
## keins gibt.
func gather_nearest() -> bool:
	var node := nearest_gatherable()
	if node == null:
		return false
	request_gather(node)
	return true


@rpc("any_peer", "call_remote", "reliable")
func _rpc_gather(node_path: String) -> void:
	if not _is_from_owner():
		return
	var service := GatherService.get_instance(get_tree())
	var reason := service.host_gather(_player, NodePath(node_path)) if service != null else "kein Dienst"
	if reason != "" and Network.is_peer_in_world(_player.peer_id):
		_rpc_rejected.rpc_id(_player.peer_id, node_path)


# --- Host → Besitzer ---------------------------------------------------------

## Host: dem Besitzer den Gegenstand gewähren.
func host_send_grant(node_path: NodePath, item_id: StringName, count: int) -> void:
	if not Network.is_host() or _player == null:
		return
	if _player.peer_id == multiplayer.get_unique_id():
		_apply_grant(node_path, item_id, count)
	elif Network.is_peer_in_world(_player.peer_id):
		_rpc_grant.rpc_id(_player.peer_id, str(node_path), String(item_id), count)


## Host: dem Besitzer die Sperre mit Restzeit melden.
func host_send_lock(node_path: NodePath, rest_s: float) -> void:
	if not Network.is_host() or _player == null:
		return
	if _player.peer_id == multiplayer.get_unique_id():
		_set_lock(node_path, rest_s)
	elif Network.is_peer_in_world(_player.peer_id):
		_rpc_lock.rpc_id(_player.peer_id, str(node_path), rest_s)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_grant(node_path: String, item_id: String, count: int) -> void:
	if _is_from_host():
		_apply_grant(NodePath(node_path), StringName(item_id), count)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_lock(node_path: String, rest_s: float) -> void:
	if _is_from_host():
		_set_lock(NodePath(node_path), rest_s)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_rejected(node_path: String) -> void:
	if _is_from_host() and _waiting == NodePath(node_path):
		_waiting = NodePath()


@rpc("any_peer", "call_remote", "reliable")
func _rpc_grant_result(node_path: String, result: int) -> void:
	if not _is_from_owner():
		return
	var service := GatherService.get_instance(get_tree())
	if service != null:
		service.host_grant_result(_player, NodePath(node_path), result)


# --- Intern ------------------------------------------------------------------

## Besitzer: Gewährtes ins Inventar legen und dem Host antworten.
func _apply_grant(node_path: NodePath, item_id: StringName, count: int) -> void:
	var result := Result.FULL
	if _inventory != null:
		match _inventory.add_item(item_id, count):
			Inventory.AddResult.ADDED:
				result = Result.OK
			Inventory.AddResult.UNIQUE:
				result = Result.UNIQUE
			Inventory.AddResult.UNKNOWN:
				result = Result.UNKNOWN
	if result == Result.OK:
		gather_received.emit([{"id": item_id, "count": count}])
	else:
		# Abgelehnt: das Objekt bleibt verfügbar, ein neuer Wunsch ist frei.
		if _waiting == node_path:
			_waiting = NodePath()
		gather_failed.emit(Inventory.MSG_UNIQUE if result == Result.UNIQUE else Inventory.MSG_FULL)
	if Network.is_host():
		var service := GatherService.get_instance(get_tree())
		if service != null:
			service.host_grant_result(_player, node_path, result)
	else:
		_rpc_grant_result.rpc_id(1, str(node_path), result)


## Besitzer: Sperre setzen (Restzeit vom Host) und die Anzeige erneuern.
func _set_lock(node_path: NodePath, rest_s: float) -> void:
	if rest_s > 0.0:
		_locks[node_path] = now() + rest_s
	if _waiting == node_path:
		_waiting = NodePath()
	refresh_nodes()


## Besitzer: Zustand aller Objekte für die eigene Figur setzen.
func refresh_nodes() -> void:
	if not _is_owner() or not is_inside_tree():
		return
	var count := 0
	for node in get_nodes():
		var locked := is_locked(node)
		var gatherable := not locked and needs_item(node)
		node.set_local_state(locked, gatherable)
		if gatherable:
			count += 1
	_gatherable_count = count
	state_changed.emit()


func _is_owner() -> bool:
	return _player != null and _player.is_local()


func _is_from_host() -> bool:
	return multiplayer.get_remote_sender_id() == 1 and _is_owner()


func _is_from_owner() -> bool:
	return Network.is_host() and _player != null \
			and multiplayer.get_remote_sender_id() == _player.get_controlling_peer()
