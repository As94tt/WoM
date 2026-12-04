class_name PlayerLoot
extends Node
## Beute einer Spielfigur (Ticket #38), Kindknoten „Loot“ der Spielfigur
## (player.tscn). Die Seite des Besitzers: welche Leichen für ihn noch Beute
## haben (Glitzern), Wunsch „alles nehmen“ an den Host und das Gutschreiben im
## eigenen Inventar.
##
## Ablauf (Host entscheidet, LootService):
## 1. Tod eines Gegners: Der Host würfelt für jeden Berechtigten getrennt und
##    meldet nur ihm, dass die Leiche für ihn Beute hat (host_send_state →
##    _rpc_state). Die Leiche glitzert dann nur bei ihm (LootSparkle).
## 2. Plündern (Rechtsklick auf die Leiche oder Taste F, PlayerInput):
##    request_take_all schickt den Wunsch an den Host (_rpc_take_all), der
##    Berechtigung, Leiche, Entfernung und Einträge prüft.
## 3. Der Host gewährt Geld und Einträge (host_send_grant → _rpc_grant). Der
##    Besitzer schreibt das Geld gut, legt die Gegenstände in sein Inventar
##    (Inventory.add_item) und antwortet je Eintrag mit ok, voll oder
##    einzigartig (_rpc_grant_result). Erst bei ok streicht der Host den
##    Eintrag; volle oder doppelte bleiben in der Leiche.
## Das Inventar liegt nur beim Besitzer (#18); der Host sieht fremde Taschen
## nicht. Ohne Sitzung ist die eigene Instanz der Host, derselbe Weg läuft
## dann ohne Netzwerk.

## Nur beim Besitzer: Leiche hat (keine) Beute mehr für ihn.
signal loot_state_changed(corpse_path: NodePath, has_loot: bool)
## Nur beim Besitzer: Gegenstände ({"id", "count"}) und Geld gutgeschrieben.
signal loot_received(items: Array, money: int)
## Nur beim Besitzer: Plündern ging (teilweise) nicht, z. B. „Inventar ist voll.“
signal loot_failed(message: String)

## Antwort je Eintrag an den Host.
enum Result { OK, FULL, UNIQUE, UNKNOWN }

const SPARKLE_SCENE := preload("res://scenes/world/loot_sparkle.tscn")

var _player: PlayerCharacter = null
var _inventory: Inventory = null
## Besitzer: Pfad der Leiche → true, solange sie Beute für ihn hat.
var _lootable: Dictionary = {}


func _enter_tree() -> void:
	_player = get_parent() as PlayerCharacter


## Besitzer: Inventar, in das Beute kommt (GameWorld; Tests eigenes).
func attach_inventory(inventory: Inventory) -> void:
	_inventory = inventory


func get_inventory() -> Inventory:
	return _inventory


## Reichweite zum Plündern in Metern (Rand zu Rand, pluender_reichweite).
static func loot_range() -> float:
	return Data.konstante(&"pluender_reichweite", 5.0)


# --- Lesen (Besitzer) --------------------------------------------------------

## Hat die Leiche noch Beute für diese Figur? (nur beim Besitzer bekannt)
func has_loot_on(unit: Unit) -> bool:
	return unit != null and is_instance_valid(unit) and unit.is_inside_tree() and unit.is_dead() \
			and _lootable.has(unit.get_path())


## Leichen mit eigener Beute, die es noch gibt. Einträge, deren Einheit
## verschwunden ist, werden entfernt. Ist die Einheit auf einem Client noch
## nicht als tot synchronisiert (die Nachricht des Hosts kann vor dem
## Lebenspunkte-Abgleich ankommen), bleibt der Eintrag stehen.
func get_lootable_corpses() -> Array[Unit]:
	var result: Array[Unit] = []
	if not is_inside_tree():
		return result
	for path: NodePath in _lootable.keys():
		var unit := Unit.from_path(get_tree(), path)
		if unit == null or not is_instance_valid(unit):
			_lootable.erase(path)
		elif has_loot_on(unit):
			result.append(unit)
	return result


func has_any_loot() -> bool:
	return not _lootable.is_empty()


## Nächste Leiche mit eigener Beute in Plünder-Reichweite oder null.
func nearest_lootable() -> Unit:
	var best: Unit = null
	for unit in get_lootable_corpses():
		var distance := _player.distance_to_unit(unit)
		if distance <= loot_range() and (best == null or distance < _player.distance_to_unit(best)):
			best = unit
	return best


func is_in_loot_range(unit: Unit) -> bool:
	return _player != null and unit != null and _player.distance_to_unit(unit) <= loot_range()


# --- Plündern (Besitzer) -----------------------------------------------------

## Alles von der Leiche nehmen. Gibt "" zurück, wenn der Wunsch gesendet
## wurde, sonst den Grund (auch als loot_failed gemeldet).
func request_take_all(corpse: Unit) -> String:
	if _player == null or not _player.is_local():
		return "Das geht nicht."
	if not has_loot_on(corpse):
		return ""
	var reason := ""
	if _player.is_dead():
		reason = AbilityError.text(AbilityError.Code.DEAD)
	elif not is_in_loot_range(corpse):
		reason = AbilityError.text(AbilityError.Code.OUT_OF_RANGE)
	if reason != "":
		loot_failed.emit(reason)
		return reason
	var path := corpse.get_path()
	if Network.is_host():
		var service := LootService.get_instance(get_tree())
		if service != null:
			service.host_take_all(_player, path)
	else:
		_rpc_take_all.rpc_id(1, str(path))
	return ""


## Taste F: nächste Leiche mit eigener Beute in Reichweite plündern. false,
## wenn es keine gibt.
func take_all_nearest() -> bool:
	var corpse := nearest_lootable()
	if corpse == null:
		return false
	request_take_all(corpse)
	return true


@rpc("any_peer", "call_remote", "reliable")
func _rpc_take_all(corpse_path: String) -> void:
	if not Network.is_host() or _player == null:
		return
	if multiplayer.get_remote_sender_id() != _player.get_controlling_peer():
		return
	var service := LootService.get_instance(get_tree())
	if service != null:
		service.host_take_all(_player, NodePath(corpse_path))


# --- Host → Besitzer ---------------------------------------------------------

## Host: dem Besitzer melden, ob die Leiche (noch) Beute für ihn hat.
func host_send_state(corpse_path: NodePath, has_loot: bool) -> void:
	if not Network.is_host() or _player == null:
		return
	if _player.peer_id == multiplayer.get_unique_id():
		_set_state(corpse_path, has_loot)
	elif Network.is_peer_in_world(_player.peer_id):
		_rpc_state.rpc_id(_player.peer_id, str(corpse_path), has_loot)


## Host: dem Besitzer Geld und Einträge ({"uid", "id", "count"}) gewähren.
func host_send_grant(corpse_path: NodePath, money: int, entries: Array[Dictionary]) -> void:
	if not Network.is_host() or _player == null:
		return
	var wire: Array = []
	for entry in entries:
		wire.append([int(entry["uid"]), String(entry["id"]), int(entry["count"])])
	if _player.peer_id == multiplayer.get_unique_id():
		_apply_grant(corpse_path, money, wire)
	elif Network.is_peer_in_world(_player.peer_id):
		_rpc_grant.rpc_id(_player.peer_id, str(corpse_path), money, wire)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_state(corpse_path: String, has_loot: bool) -> void:
	if multiplayer.get_remote_sender_id() == 1 and _player != null and _player.is_local():
		_set_state(NodePath(corpse_path), has_loot)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_grant(corpse_path: String, money: int, entries: Array) -> void:
	if multiplayer.get_remote_sender_id() == 1 and _player != null and _player.is_local():
		_apply_grant(NodePath(corpse_path), money, entries)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_grant_result(corpse_path: String, results: Dictionary) -> void:
	if not Network.is_host() or _player == null:
		return
	if multiplayer.get_remote_sender_id() != _player.get_controlling_peer():
		return
	var service := LootService.get_instance(get_tree())
	if service != null:
		service.host_grant_result(_player, NodePath(corpse_path), results)


# --- Intern ------------------------------------------------------------------

func _set_state(corpse_path: NodePath, has_loot: bool) -> void:
	if has_loot:
		_lootable[corpse_path] = true
	else:
		_lootable.erase(corpse_path)
	_update_sparkle(corpse_path, has_loot)
	loot_state_changed.emit(corpse_path, has_loot)


## Glitzern nur lokal: Kind der Leiche, verschwindet mit ihr.
func _update_sparkle(corpse_path: NodePath, has_loot: bool) -> void:
	var unit := Unit.from_path(get_tree(), corpse_path) if is_inside_tree() else null
	if unit == null:
		return
	var sparkle := unit.get_node_or_null(^"LootSparkle")
	if has_loot and sparkle == null:
		sparkle = SPARKLE_SCENE.instantiate()
		sparkle.name = "LootSparkle"
		unit.add_child(sparkle)
	elif not has_loot and sparkle != null:
		sparkle.queue_free()


## Besitzer: Gewährtes gutschreiben und dem Host je Eintrag antworten.
## entries: [uid, id, count].
func _apply_grant(corpse_path: NodePath, money: int, entries: Array) -> void:
	var results: Dictionary = {}
	var received: Array = []
	var failure := ""
	if money > 0 and _inventory != null:
		_inventory.add_money(money)
	for entry: Array in entries:
		var uid := int(entry[0])
		var id := StringName(str(entry[1]))
		var count := int(entry[2])
		var result := Result.FULL
		if _inventory != null:
			match _inventory.add_item(id, count):
				Inventory.AddResult.ADDED:
					result = Result.OK
				Inventory.AddResult.UNIQUE:
					result = Result.UNIQUE
				Inventory.AddResult.UNKNOWN:
					result = Result.UNKNOWN
		results[uid] = result
		if result == Result.OK:
			received.append({"id": id, "count": count})
		elif failure == "":
			failure = Inventory.MSG_UNIQUE if result == Result.UNIQUE else Inventory.MSG_FULL
	if not received.is_empty() or money > 0:
		loot_received.emit(received, money if _inventory != null else 0)
	if failure != "":
		loot_failed.emit(failure)
	if Network.is_host():
		var service := LootService.get_instance(get_tree())
		if service != null:
			service.host_grant_result(_player, corpse_path, results)
	else:
		_rpc_grant_result.rpc_id(1, str(corpse_path), results)
