class_name PlayerInteraction
extends Node
## Ansprechen von NPCs (Ticket #28), Kindknoten „Interaction“ der Spielfigur
## (player.tscn, wie „Loot“).
##
## Besitzerseite: request_interact(npc) prüft Leben und Reichweite (Rand zu
## Rand, Npc.get_interact_range, sonst Meldung „Außer Reichweite.“) und
## schickt den Wunsch an den Host. Erst seine Zusage öffnet den Dialog
## (dialog_opened). Solange er offen ist, schließt er sich, sobald die Figur
## stirbt, der NPC verschwindet oder die Figur weiter als
## Npc.get_close_range() entfernt ist (Reichweite + npc_schliessen_zusatz);
## close_dialog() schließt ihn (Esc, „Auf Wiedersehen.“, Fenster schließen)
## und meldet das dem Host. Taste F: interact_nearest() nimmt den nächsten NPC
## in Reichweite, der im Winkel npc_blickwinkel vor der Figur steht.
##
## Hostseite: host_interact prüft NPC, lebende Figur und Entfernung (mit
## reichweite_toleranz), trägt den Spieler beim NPC ein (Npc.host_begin_talk:
## der NPC dreht sich zu ihm) und sagt dem Besitzer zu. host_end trägt ihn
## wieder aus. Welche Gesprächsseite offen ist, bleibt beim Besitzer.
## Ohne Sitzung ist die eigene Instanz der Host; derselbe Weg läuft dann ohne
## Netzwerk.

## Besitzer: Der Dialog mit npc ist offen (Host hat zugestimmt).
signal dialog_opened(npc: Npc)
## Besitzer: Der Dialog ist geschlossen (npc kann schon verschwunden sein).
signal dialog_closed(npc: Npc)
## Besitzer: Ansprechen ging nicht, z. B. „Außer Reichweite.“
signal interact_failed(message: String)

var _player: PlayerCharacter = null
## Besitzer: NPC mit offenem Dialog oder null.
var _npc: Npc = null
## Besitzer: Pfad des NPCs, für den die Zusage des Hosts aussteht.
var _pending := NodePath()


func _enter_tree() -> void:
	_player = get_parent() as PlayerCharacter


func _process(_delta: float) -> void:
	if _npc == null:
		return
	if not is_instance_valid(_npc) or not _npc.is_inside_tree() or _npc.is_queued_for_deletion() \
			or _player == null or _player.is_dead() or _player.distance_to_unit(_npc) > _npc.get_close_range():
		close_dialog()


## Reichweite für das Ansprechen in Metern (Rand zu Rand).
static func interact_range(npc: Npc) -> float:
	return npc.get_interact_range() if npc != null else Data.konstante(&"npc_reichweite", 5.0)


# --- Lesen (Besitzer) --------------------------------------------------------

## NPC mit offenem Dialog oder null.
func get_npc() -> Npc:
	return _npc if _npc != null and is_instance_valid(_npc) else null


func is_talking() -> bool:
	return get_npc() != null


func is_in_range(npc: Npc) -> bool:
	return _player != null and npc != null and _player.distance_to_unit(npc) <= interact_range(npc)


## Nächster NPC in Reichweite vor der Figur (npc_blickwinkel) oder null.
func nearest_npc() -> Npc:
	if _player == null or not _player.is_inside_tree():
		return null
	var angle := Data.konstante(&"npc_blickwinkel", 120.0)
	var best: Npc = null
	var best_distance := INF
	for unit in Unit.all_units(get_tree()):
		var npc := unit as Npc
		if npc == null or npc.is_dead() or not npc.is_visible_to(_player):
			continue
		var distance := _player.distance_to_unit(npc)
		if distance <= interact_range(npc) and distance < best_distance and _player.is_in_front(npc, angle):
			best = npc
			best_distance = distance
	return best


# --- Ansprechen (Besitzer) -----------------------------------------------------

## NPC ansprechen. Gibt "" zurück, wenn der Wunsch gesendet wurde (oder der
## Dialog schon offen ist), sonst den Grund (auch als interact_failed).
func request_interact(npc: Npc) -> String:
	if _player == null or not _player.is_local() or npc == null:
		return "Das geht nicht."
	if npc == get_npc():
		return ""
	var reason := ""
	if _player.is_dead():
		reason = AbilityError.text(AbilityError.Code.DEAD)
	elif not is_in_range(npc):
		reason = AbilityError.text(AbilityError.Code.OUT_OF_RANGE)
	if reason != "":
		interact_failed.emit(reason)
		return reason
	if is_talking():
		close_dialog()
	var path := npc.get_path()
	_pending = path
	if Network.is_host():
		var answer := host_interact(path)
		if answer != "":
			_deny(path, answer)
	else:
		_rpc_interact.rpc_id(1, str(path))
	return ""


## Taste F: nächsten NPC vor der Figur ansprechen. false, wenn es keinen gibt.
func interact_nearest() -> bool:
	var npc := nearest_npc()
	if npc == null:
		return false
	request_interact(npc)
	return true


## Dialog schließen (Esc, „Auf Wiedersehen.“, Entfernung, Tod) und dem Host melden.
func close_dialog() -> void:
	_pending = NodePath()
	if _npc == null:
		return
	var npc := _npc
	_npc = null
	var alive := is_instance_valid(npc)
	if alive and npc.is_inside_tree():
		var path := npc.get_path()
		if Network.is_host():
			host_end(path)
		elif is_inside_tree():
			_rpc_end.rpc_id(1, str(path))
	dialog_closed.emit(npc if alive else null)


# --- Host --------------------------------------------------------------------

## Host: Wunsch, mit dem NPC unter npc_path zu sprechen. "" = zugesagt (der
## Besitzer erfährt es), sonst der Grund.
func host_interact(npc_path: NodePath) -> String:
	if not Network.is_host() or _player == null:
		return "kein Host"
	var npc := Unit.from_path(get_tree(), npc_path) as Npc
	if npc == null or npc.is_queued_for_deletion():
		return "kein NPC"
	if _player.is_dead():
		return AbilityError.text(AbilityError.Code.DEAD)
	var reach := interact_range(npc) + Data.konstante(&"reichweite_toleranz", 1.0)
	if _player.distance_to_unit(npc) > reach:
		return AbilityError.text(AbilityError.Code.OUT_OF_RANGE)
	npc.host_begin_talk(_player)
	if _player.peer_id == multiplayer.get_unique_id():
		_open(npc_path)
	elif Network.is_peer_in_world(_player.peer_id):
		_rpc_opened.rpc_id(_player.peer_id, str(npc_path))
	return ""


## Host: Der Spieler spricht nicht mehr mit dem NPC.
func host_end(npc_path: NodePath) -> void:
	if not Network.is_host() or _player == null:
		return
	var npc := Unit.from_path(get_tree(), npc_path) as Npc
	if npc != null:
		npc.host_end_talk(_player.peer_id)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_interact(npc_path: String) -> void:
	if not Network.is_host() or _player == null:
		return
	if multiplayer.get_remote_sender_id() != _player.get_controlling_peer():
		return
	var answer := host_interact(NodePath(npc_path))
	if answer != "" and Network.is_peer_in_world(_player.peer_id):
		_rpc_denied.rpc_id(_player.peer_id, npc_path, answer)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_end(npc_path: String) -> void:
	if not Network.is_host() or _player == null:
		return
	if multiplayer.get_remote_sender_id() != _player.get_controlling_peer():
		return
	host_end(NodePath(npc_path))


@rpc("any_peer", "call_remote", "reliable")
func _rpc_opened(npc_path: String) -> void:
	if multiplayer.get_remote_sender_id() == 1 and _player != null and _player.is_local():
		_open(NodePath(npc_path))


@rpc("any_peer", "call_remote", "reliable")
func _rpc_denied(npc_path: String, reason: String) -> void:
	if multiplayer.get_remote_sender_id() == 1 and _player != null and _player.is_local():
		_deny(NodePath(npc_path), reason)


# --- Intern ------------------------------------------------------------------

## Besitzer: Zusage des Hosts. Kam inzwischen ein anderer Wunsch (oder wurde
## abgebrochen), wird das Gespräch beim Host gleich wieder beendet.
func _open(npc_path: NodePath) -> void:
	var npc := Unit.from_path(get_tree(), npc_path) as Npc
	if npc_path != _pending or npc == null:
		if Network.is_host():
			host_end(npc_path)
		else:
			_rpc_end.rpc_id(1, str(npc_path))
		return
	_pending = NodePath()
	_npc = npc
	dialog_opened.emit(npc)


func _deny(npc_path: NodePath, reason: String) -> void:
	if npc_path == _pending:
		_pending = NodePath()
	if reason != "" and (reason == AbilityError.text(AbilityError.Code.OUT_OF_RANGE)
			or reason == AbilityError.text(AbilityError.Code.DEAD)):
		interact_failed.emit(reason)
