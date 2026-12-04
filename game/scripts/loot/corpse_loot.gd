class_name CorpseLoot
extends RefCounted
## Beute einer Leiche (Ticket #38), nur auf dem Host (LootService). Je
## berechtigtem Peer getrennt: Geld in Kupfer und Einträge
## {"uid": int, "id": StringName, "count": int}. uid ist je Leiche eindeutig,
## damit Antworten der Clients (ok, voll, einzigartig) den richtigen Eintrag
## treffen.
##
## Gewährt der Host einem Peer seine Beute (Plündern), stehen die Einträge
## bis zur Antwort als „ausstehend“ (pending); ein zweiter Wunsch in der
## Zwischenzeit gibt nichts doppelt. Erst bei „ok“ verschwindet ein Eintrag,
## sonst bleibt er in der Leiche.

## Peer → {"money": int, "items": Array[Dictionary]}
var _loot: Dictionary = {}
## Peer → true, solange eine Gewährung auf Antwort wartet.
var _pending: Dictionary = {}
var _next_uid := 1
## true, sobald irgendwann Beute auf der Leiche lag (für die Leichenzeit).
var had_loot := false


## Beute eines Peers festlegen (items: {"id", "count"}). Leere Beute legt
## keinen Eintrag an (der Peer ist dann nicht „mit Beute“ berechtigt).
func set_loot(peer: int, money: int, items: Array[Dictionary]) -> void:
	var entries: Array[Dictionary] = []
	for item in items:
		if int(item["count"]) <= 0:
			continue
		entries.append({"uid": _next_uid, "id": StringName(item["id"]), "count": int(item["count"])})
		_next_uid += 1
	if money <= 0 and entries.is_empty():
		_loot.erase(peer)
		return
	_loot[peer] = {"money": maxi(0, money), "items": entries}
	had_loot = true


## Peers, für die (noch) ein Eintrag existiert.
func get_peers() -> Array[int]:
	var result: Array[int] = []
	result.assign(_loot.keys())
	return result


## Hat dieser Peer hier noch etwas (Geld oder Gegenstände)?
func has_loot_for(peer: int) -> bool:
	return _loot.has(peer)


func is_empty_for(peer: int) -> bool:
	return not has_loot_for(peer)


## Niemand hat hier noch etwas.
func is_empty() -> bool:
	return _loot.is_empty()


func get_money(peer: int) -> int:
	return int(_loot[peer]["money"]) if _loot.has(peer) else 0


## Einträge eines Peers (Kopie).
func get_items(peer: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if _loot.has(peer):
		for entry: Dictionary in _loot[peer]["items"]:
			result.append(entry.duplicate())
	return result


func is_pending(peer: int) -> bool:
	return _pending.has(peer)


func set_pending(peer: int, value: bool) -> void:
	if value:
		_pending[peer] = true
	else:
		_pending.erase(peer)


## Geld des Peers herausnehmen (wird sofort gutgeschrieben, braucht keinen
## Platz). Gibt den Betrag zurück.
func take_money(peer: int) -> int:
	if not _loot.has(peer):
		return 0
	var money := int(_loot[peer]["money"])
	_loot[peer]["money"] = 0
	_drop_if_empty(peer)
	return money


## Einen Eintrag entfernen (Antwort „ok“). false, wenn es ihn nicht (mehr) gibt.
func remove_item(peer: int, uid: int) -> bool:
	if not _loot.has(peer):
		return false
	var items: Array = _loot[peer]["items"]
	for i in items.size():
		if int(items[i]["uid"]) == uid:
			items.remove_at(i)
			_drop_if_empty(peer)
			return true
	return false


## Alles eines Peers verwerfen (z. B. hat die Sitzung verlassen).
func drop_peer(peer: int) -> void:
	_loot.erase(peer)
	_pending.erase(peer)


func _drop_if_empty(peer: int) -> void:
	if _loot.has(peer) and int(_loot[peer]["money"]) <= 0 and (_loot[peer]["items"] as Array).is_empty():
		_loot.erase(peer)
