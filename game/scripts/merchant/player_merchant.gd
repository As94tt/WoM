class_name PlayerMerchant
extends Node
## Handel einer Spielfigur mit Händlern (Ticket #116), Kindknoten „Merchant“
## der Spielfigur (player.tscn, wie „Loot“ und „Interaction“).
##
## Buchung nach dem Muster der Beute (PlayerLoot, #38): Geld und Inventar
## liegen nur beim Besitzer, der Host sieht fremde Taschen nicht. Der Host
## prüft jeden Wunsch (Absender = steuernder Peer der Figur, Figur lebt, NPC
## hat die Rolle „haendler“, Entfernung bis npc_reichweite +
## reichweite_toleranz, Ware im Sortiment, Menge 1 bis Stapelgröße), nimmt
## Preise nur aus den Daten (MerchantRules) und gewährt; der Besitzer prüft
## Geld und Platz, bucht und antwortet. Ein manipulierter Client kann so nur
## sein eigenes Geld verfälschen (wie bei #18).
##
## Ablauf:
## - Kaufen (request_buy): Host reserviert die Menge im Vorrat des NPCs
##   (MerchantStock.reserve) und gewährt den Preis (_rpc_grant_item). Der
##   Besitzer bucht Gegenstand und Geld und antwortet (_rpc_result). Bei ok
##   schreibt der Host den Vorrat fest, sonst gibt er ihn zurück, ebenso ohne
##   Antwort binnen haendler_reservierung_s und wenn der Spieler die Welt
##   verlässt (_exit_tree).
## - Verkaufen (request_sell: Rechtsklick in der Tasche, request_sell_junk:
##   „Plunder verkaufen“, ein Wunsch mit mehreren Stapeln): Host prüft die
##   Verkäuflichkeit und gewährt je Stapel den Preis (_rpc_grant_sell). Der
##   Besitzer entfernt genau diese Stapel, schreibt das Geld gut und antwortet
##   je Stapel. Je verkauftem Stapel legt der Host einen Rückkaufeintrag an.
## - Rückkauf (request_buyback): Host markiert den Eintrag und gewährt den
##   Preis; bei ok entfernt er ihn, sonst gibt er ihn frei.
## Die Rückkaufliste (höchstens haendler_rueckkauf_plaetze Einträge, der
## älteste fällt heraus) führt der Host je Spieler über alle Händler; der
## Besitzer bekommt eine Kopie (_rpc_buyback_list). Sie liegt an diesem
## Knoten und verfällt mit der Figur beim Verlassen der Welt.
## Ohne Sitzung ist die eigene Instanz der Host; derselbe Weg läuft dann ohne
## Netzwerk.
##
## Fenster: Die Rolle „haendler“ ruft open_for(npc) auf; window_requested
## öffnet das Händlerfenster im HUD. Es schließt mit dem Gespräch
## (PlayerInteraction.dialog_closed: Esc, X, Entfernung, Tod).

## Besitzer: Händlerfenster für npc öffnen (Rolle „haendler“).
signal window_requested(npc: Npc)
## Besitzer: Händlerfenster schließen (Gespräch beendet).
signal window_closed
## Besitzer: Handel ging nicht, z. B. „Nicht genug Geld.“
signal merchant_failed(message: String)
## Besitzer: Log-Zeile nach einem gelungenen Handel („Ihr kauft: …“).
signal trade_done(message: String)
## Besitzer: Rückkaufliste hat sich geändert.
signal buyback_changed

## Antwort des Besitzers an den Host.
enum Result { OK, NO_MONEY, FULL, UNIQUE, CHANGED, UNKNOWN }

const KIND_BUY := &"kaufen"
const KIND_SELL := &"verkaufen"
const KIND_BUYBACK := &"rueckkauf"
## Höchstzahl Stapel in einem Verkaufswunsch (Schutz vor übergroßen Wünschen).
const MAX_SELL_ENTRIES := 200

var _player: PlayerCharacter = null
var _inventory: Inventory = null
## Besitzer: NPC mit offenem Händlerfenster oder null.
var _npc: Npc = null
## Besitzer: Kopie der Rückkaufliste: {"uid", "id", "count", "price"}.
var _buyback: Array[Dictionary] = []

## Host: Rückkaufliste dieses Spielers: {"uid", "id", "count", "price", "busy"}.
var _host_buyback: Array[Dictionary] = []
## Host: offene Gewährungen, Kennung → {"kind", "path", "index", "count",
## "item", "price", "uid", "entries", "left"}.
var _pending: Dictionary = {}
## Host: verfallene Kaufgewährungen (Kennung → Daten) für späte Antworten.
var _expired: Dictionary = {}
var _next_token := 1
var _next_uid := 1


func _enter_tree() -> void:
	_player = get_parent() as PlayerCharacter


func _ready() -> void:
	var interaction := _interaction()
	if interaction != null:
		interaction.dialog_closed.connect(_on_dialog_closed)


func _process(delta: float) -> void:
	if not _pending.is_empty() and Network.is_host():
		host_advance(delta)


func _exit_tree() -> void:
	# Spieler verlässt die Welt (oder die Welt endet): offene Reservierungen
	# zurückgeben. Die Rückkaufliste verfällt mit diesem Knoten.
	if Network.is_host():
		for token: int in _pending.keys():
			_host_expire(token)


## Besitzer: Inventar, in das gekauft und aus dem verkauft wird.
func attach_inventory(inventory: Inventory) -> void:
	_inventory = inventory


func get_inventory() -> Inventory:
	return _inventory


# --- Fenster (Besitzer) --------------------------------------------------------

## Händlerfenster für npc öffnen (Rolle „haendler“). Das Gespräch mit npc
## muss offen sein (PlayerInteraction). false = geht nicht.
func open_for(npc: Npc) -> bool:
	if _player == null or not _player.is_local() or npc == null or not npc.is_merchant():
		return false
	var interaction := _interaction()
	if interaction != null and interaction.get_npc() != npc:
		return false
	_npc = npc
	window_requested.emit(npc)
	return true


## Händlerfenster schließen: beendet das Gespräch (X, Esc).
func close() -> void:
	var interaction := _interaction()
	if interaction != null and interaction.is_talking():
		interaction.close_dialog()
	elif _npc != null:
		_npc = null
		window_closed.emit()


func is_open() -> bool:
	return get_npc() != null


## NPC mit offenem Händlerfenster oder null.
func get_npc() -> Npc:
	return _npc if _npc != null and is_instance_valid(_npc) and _npc.is_inside_tree() else null


## Vorrat des offenen Händlers oder null.
func get_stock() -> MerchantStock:
	var npc := get_npc()
	return npc.get_stock() if npc != null else null


## Besitzer: Rückkaufliste (älteste zuerst): {"uid", "id", "count", "price"}.
func get_buyback() -> Array[Dictionary]:
	return _buyback


## Besitzer: Plätze (Behälter, Platz) mit Plunder in der eigenen Tasche.
func get_junk_slots() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if _inventory == null:
		return result
	for container in _inventory.get_container_count():
		for index in _inventory.get_container_size(container):
			var slot := _inventory.get_slot(container, index)
			if not slot.is_empty() and MerchantRules.is_junk(slot["id"]):
				result.append(Vector2i(container, index))
	return result


func _on_dialog_closed(_closed_npc: Npc) -> void:
	if _npc == null:
		return
	_npc = null
	window_closed.emit()


# --- Wünsche (Besitzer) --------------------------------------------------------

## count Stück der Ware kaufen. "" = Wunsch gesendet, sonst der Grund (auch
## als merchant_failed gemeldet). Ganz oder gar nicht.
func request_buy(item_id: StringName, count := 1) -> String:
	var reason := _precheck()
	var stock := get_stock()
	var index := stock.index_of(item_id) if stock != null else -1
	if reason == "" and (index < 0 or count < 1 or count > ItemInfo.stack_size(item_id)):
		reason = Inventory.MSG_INVALID
	if reason == "":
		var amount := stock.get_amount(index)
		var price := MerchantRules.buy_price(stock.get_ware(index)) * count
		if amount >= 0 and amount < count:
			reason = MerchantRules.MSG_SOLD_OUT
		elif _inventory.money < price:
			reason = MerchantRules.MSG_NO_MONEY
		else:
			reason = _room_reason(item_id, count)
	if reason != "":
		merchant_failed.emit(reason)
		return reason
	var path := get_npc().get_path()
	if Network.is_host():
		host_buy(path, item_id, count)
	else:
		_rpc_buy.rpc_id(1, str(path), String(item_id), count)
	return ""


## Den ganzen Stapel auf dem Platz verkaufen (Rechtsklick in der Tasche).
func request_sell(container: int, index: int) -> String:
	var reason := _precheck()
	var slot := _inventory.get_slot(container, index) if reason == "" else {}
	if reason == "" and slot.is_empty():
		return ""
	if reason == "" and not MerchantRules.can_sell(slot["id"]):
		reason = MerchantRules.MSG_NOT_SELLABLE
	if reason != "":
		merchant_failed.emit(reason)
		return reason
	_send_sell([[container, index, String(slot["id"]), int(slot["count"])]])
	return ""


## „Plunder verkaufen“: alle minderwertigen Stapel mit Verkaufswert in einem
## Wunsch. "" auch dann, wenn es keinen Plunder gibt (dann passiert nichts).
func request_sell_junk() -> String:
	var reason := _precheck()
	if reason != "":
		merchant_failed.emit(reason)
		return reason
	var entries: Array = []
	for place in get_junk_slots():
		var slot := _inventory.get_slot(place.x, place.y)
		entries.append([place.x, place.y, String(slot["id"]), int(slot["count"])])
	if not entries.is_empty():
		_send_sell(entries)
	return ""


## Eintrag der Rückkaufliste zurückkaufen.
func request_buyback(uid: int) -> String:
	var reason := _precheck()
	var entry := _find(_buyback, uid)
	if reason == "" and entry.is_empty():
		reason = Inventory.MSG_INVALID
	if reason == "":
		if _inventory.money < int(entry["price"]):
			reason = MerchantRules.MSG_NO_MONEY
		else:
			reason = _room_reason(entry["id"], int(entry["count"]))
	if reason != "":
		merchant_failed.emit(reason)
		return reason
	var path := get_npc().get_path()
	if Network.is_host():
		host_buyback(path, uid)
	else:
		_rpc_buyback.rpc_id(1, str(path), uid)
	return ""


## Gemeinsame Vorprüfung beim Besitzer: Fenster offen, lebt, in Reichweite.
func _precheck() -> String:
	if _player == null or not _player.is_local() or _inventory == null or get_npc() == null:
		return Inventory.MSG_INVALID
	if _player.is_dead():
		return AbilityError.text(AbilityError.Code.DEAD)
	if _player.distance_to_unit(get_npc()) > PlayerInteraction.interact_range(get_npc()):
		return AbilityError.text(AbilityError.Code.OUT_OF_RANGE)
	return ""


## „Inventar ist voll.“ / „Ihr besitzt diesen Gegenstand bereits.“ oder "".
func _room_reason(item_id: StringName, count: int) -> String:
	if ItemInfo.is_unique(item_id) and _inventory.count_owned(item_id) + count > 1:
		return MerchantRules.MSG_UNIQUE
	if not _inventory.can_add(item_id, count):
		return MerchantRules.MSG_FULL
	return ""


func _send_sell(entries: Array) -> void:
	var path := get_npc().get_path()
	if Network.is_host():
		host_sell(path, entries)
	else:
		_rpc_sell.rpc_id(1, str(path), entries)


# --- Host: Wünsche prüfen --------------------------------------------------------

## Host: Kaufwunsch. "" = gewährt (Vorrat reserviert), sonst der Grund (dem
## Besitzer gemeldet).
func host_buy(npc_path: NodePath, item_id: StringName, count: int) -> String:
	var npc := _host_merchant(npc_path)
	var reason := _host_reason(npc)
	var stock := npc.get_stock() if npc != null else null
	var index := stock.index_of(item_id) if stock != null else -1
	if reason == "" and (index < 0 or count < 1 or count > ItemInfo.stack_size(item_id)):
		reason = Inventory.MSG_INVALID
	if reason == "" and not stock.reserve(index, count):
		reason = MerchantRules.MSG_SOLD_OUT
	if reason != "":
		_host_fail(reason)
		return reason
	var price := MerchantRules.buy_price(stock.get_ware(index)) * count
	var token := _new_pending({"kind": KIND_BUY, "path": npc_path, "index": index, "count": count,
			"item": item_id, "price": price})
	_send_grant_item(token, item_id, count, price, false)
	return ""


## Host: Verkaufswunsch mit Stapeln [container, index, id, count]. "" =
## gewährt (mindestens ein Stapel verkäuflich).
func host_sell(npc_path: NodePath, entries: Array) -> String:
	var reason := _host_reason(_host_merchant(npc_path))
	var checked: Array = []
	var refused := false
	if reason == "":
		for entry: Variant in entries.slice(0, MAX_SELL_ENTRIES):
			if not entry is Array or (entry as Array).size() < 4:
				refused = true
				continue
			var item_id := StringName(str(entry[2]))
			var count := int(entry[3])
			if MerchantRules.can_sell(item_id) and count >= 1 and count <= ItemInfo.stack_size(item_id):
				checked.append([checked.size(), int(entry[0]), int(entry[1]), String(item_id), count,
						MerchantRules.sell_price(item_id, count)])
			else:
				refused = true
		if checked.is_empty():
			reason = MerchantRules.MSG_NOT_SELLABLE
	if reason != "":
		_host_fail(reason)
		return reason
	if refused:
		_host_fail(MerchantRules.MSG_NOT_SELLABLE)
	var token := _new_pending({"kind": KIND_SELL, "path": npc_path, "entries": checked})
	if _is_own():
		_apply_sell(token, checked)
	elif Network.is_peer_in_world(_player.peer_id):
		_rpc_grant_sell.rpc_id(_player.peer_id, token, checked)
	return ""


## Host: Rückkaufwunsch für den Eintrag uid. "" = gewährt.
func host_buyback(npc_path: NodePath, uid: int) -> String:
	var reason := _host_reason(_host_merchant(npc_path))
	var entry := _find(_host_buyback, uid)
	if reason == "" and (entry.is_empty() or bool(entry["busy"])):
		reason = Inventory.MSG_INVALID
	if reason != "":
		_host_fail(reason)
		return reason
	entry["busy"] = true
	var token := _new_pending({"kind": KIND_BUYBACK, "path": npc_path, "uid": uid, "item": entry["id"],
			"count": int(entry["count"]), "price": int(entry["price"])})
	_send_grant_item(token, entry["id"], int(entry["count"]), int(entry["price"]), true)
	return ""


## Host: Antwort des Besitzers (Kennung → Result je Eintrag).
func host_result(token: int, results: Dictionary) -> void:
	if not Network.is_host():
		return
	if not _pending.has(token):
		_host_late_result(token, results)
		return
	var pending: Dictionary = _pending[token]
	_pending.erase(token)
	match pending["kind"]:
		KIND_BUY:
			var stock := _stock_at(pending["path"])
			if stock == null:
				return
			if int(results.get(0, Result.UNKNOWN)) == Result.OK:
				stock.commit(int(pending["index"]), int(pending["count"]))
			else:
				stock.release(int(pending["index"]), int(pending["count"]))
		KIND_BUYBACK:
			var entry := _find(_host_buyback, int(pending["uid"]))
			if int(results.get(0, Result.UNKNOWN)) == Result.OK:
				_host_buyback.erase(entry)
			elif not entry.is_empty():
				entry["busy"] = false
			_send_buyback_list()
		KIND_SELL:
			for entry: Array in pending["entries"]:
				if int(results.get(int(entry[0]), Result.UNKNOWN)) == Result.OK:
					_host_add_buyback(StringName(str(entry[3])), int(entry[4]), int(entry[5]))
			_send_buyback_list()


## Host: Zeit vergehen lassen; unbeantwortete Gewährungen verfallen nach
## haendler_reservierung_s (sonst _process; Tests rufen es direkt).
func host_advance(delta: float) -> void:
	for token: int in _pending.keys():
		var pending: Dictionary = _pending[token]
		pending["left"] = float(pending["left"]) - delta
		if float(pending["left"]) <= 0.0:
			_host_expire(token)


## Host: Rückkaufliste dieses Spielers (für Tests): {"uid", "id", "count", "price", "busy"}.
func host_get_buyback() -> Array[Dictionary]:
	return _host_buyback


## Host: Zahl offener Gewährungen (für Tests).
func host_pending_count() -> int:
	return _pending.size()


## Host: Gewährung verfällt; reservierte Ware bzw. Eintrag wird frei.
func _host_expire(token: int) -> void:
	if not _pending.has(token):
		return
	var pending: Dictionary = _pending[token]
	_pending.erase(token)
	match pending["kind"]:
		KIND_BUY:
			var stock := _stock_at(pending["path"])
			if stock != null:
				stock.release(int(pending["index"]), int(pending["count"]))
			_expired[token] = pending
			while _expired.size() > 32:
				_expired.erase(_expired.keys()[0])
		KIND_BUYBACK:
			var entry := _find(_host_buyback, int(pending["uid"]))
			if not entry.is_empty():
				entry["busy"] = false


## Host: Antwort auf eine schon verfallene Kaufgewährung. Hat der Besitzer
## doch gebucht, wird die Menge nachträglich vom Vorrat abgezogen (soweit da).
func _host_late_result(token: int, results: Dictionary) -> void:
	var expired: Dictionary = _expired.get(token, {})
	_expired.erase(token)
	if expired.is_empty() or int(results.get(0, Result.UNKNOWN)) != Result.OK:
		return
	var stock := _stock_at(expired["path"])
	if stock != null and stock.reserve(int(expired["index"]), int(expired["count"])):
		stock.commit(int(expired["index"]), int(expired["count"]))


func _host_add_buyback(item_id: StringName, count: int, price: int) -> void:
	_host_buyback.append({"uid": _next_uid, "id": item_id, "count": count, "price": price, "busy": false})
	_next_uid += 1
	var limit := MerchantRules.buyback_slots()
	while _host_buyback.size() > limit:
		# Der älteste freie Eintrag fällt heraus (ein gerade gewährter bleibt).
		var drop := 0
		while drop < _host_buyback.size() - 1 and bool(_host_buyback[drop]["busy"]):
			drop += 1
		_host_buyback.remove_at(drop)


## Host: Händler-NPC unter dem Pfad oder null.
func _host_merchant(npc_path: NodePath) -> Npc:
	if not Network.is_host() or _player == null or not is_inside_tree():
		return null
	var npc := Unit.from_path(get_tree(), npc_path) as Npc
	if npc == null or npc.is_queued_for_deletion() or not npc.is_merchant() or npc.get_stock() == null:
		return null
	return npc


## Host: Grund, warum der Spieler mit npc nicht handeln darf, sonst "".
func _host_reason(npc: Npc) -> String:
	if npc == null:
		return Inventory.MSG_INVALID
	if _player.is_dead():
		return AbilityError.text(AbilityError.Code.DEAD)
	var reach := PlayerInteraction.interact_range(npc) + Data.konstante(&"reichweite_toleranz", 1.0)
	if _player.distance_to_unit(npc) > reach:
		return AbilityError.text(AbilityError.Code.OUT_OF_RANGE)
	return ""


func _stock_at(npc_path: NodePath) -> MerchantStock:
	if not is_inside_tree():
		return null
	var npc := Unit.from_path(get_tree(), npc_path) as Npc
	return npc.get_stock() if npc != null else null


func _new_pending(data: Dictionary) -> int:
	var token := _next_token
	_next_token += 1
	data["left"] = MerchantRules.reservation_seconds()
	_pending[token] = data
	return token


func _is_own() -> bool:
	return _player != null and _player.peer_id == multiplayer.get_unique_id()


# --- Host → Besitzer -----------------------------------------------------------

func _host_fail(reason: String) -> void:
	if _player == null:
		return
	if _is_own():
		merchant_failed.emit(reason)
	elif Network.is_peer_in_world(_player.peer_id):
		_rpc_failed.rpc_id(_player.peer_id, reason)


func _send_grant_item(token: int, item_id: StringName, count: int, price: int, buyback: bool) -> void:
	if _is_own():
		_apply_item(token, item_id, count, price, buyback)
	elif Network.is_peer_in_world(_player.peer_id):
		_rpc_grant_item.rpc_id(_player.peer_id, token, String(item_id), count, price, buyback)


func _send_buyback_list() -> void:
	var wire: Array = []
	for entry in _host_buyback:
		wire.append([int(entry["uid"]), String(entry["id"]), int(entry["count"]), int(entry["price"])])
	if _is_own():
		_set_buyback(wire)
	elif Network.is_peer_in_world(_player.peer_id):
		_rpc_buyback_list.rpc_id(_player.peer_id, wire)


# --- RPCs ------------------------------------------------------------------------

func _sender_is_owner() -> bool:
	return Network.is_host() and _player != null \
			and multiplayer.get_remote_sender_id() == _player.get_controlling_peer()


func _sender_is_host() -> bool:
	return multiplayer.get_remote_sender_id() == 1 and _player != null and _player.is_local()


@rpc("any_peer", "call_remote", "reliable")
func _rpc_buy(npc_path: String, item_id: String, count: int) -> void:
	if _sender_is_owner():
		host_buy(NodePath(npc_path), StringName(item_id), count)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_sell(npc_path: String, entries: Array) -> void:
	if _sender_is_owner():
		host_sell(NodePath(npc_path), entries)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_buyback(npc_path: String, uid: int) -> void:
	if _sender_is_owner():
		host_buyback(NodePath(npc_path), uid)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_result(token: int, results: Dictionary) -> void:
	if _sender_is_owner():
		host_result(token, results)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_grant_item(token: int, item_id: String, count: int, price: int, buyback: bool) -> void:
	if _sender_is_host():
		_apply_item(token, StringName(item_id), count, price, buyback)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_grant_sell(token: int, entries: Array) -> void:
	if _sender_is_host():
		_apply_sell(token, entries)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_failed(reason: String) -> void:
	if _sender_is_host():
		merchant_failed.emit(reason)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_buyback_list(entries: Array) -> void:
	if _sender_is_host():
		_set_buyback(entries)


# --- Buchen (Besitzer) -----------------------------------------------------------

## Gewährten Kauf bzw. Rückkauf buchen und dem Host antworten.
func _apply_item(token: int, item_id: StringName, count: int, price: int, buyback: bool) -> void:
	var result := Result.UNKNOWN
	if _inventory != null:
		if _inventory.money < price:
			result = Result.NO_MONEY
		else:
			match _inventory.add_item(item_id, count):
				Inventory.AddResult.ADDED:
					_inventory.add_money(-price)
					result = Result.OK
				Inventory.AddResult.FULL:
					result = Result.FULL
				Inventory.AddResult.UNIQUE:
					result = Result.UNIQUE
	match result:
		Result.OK:
			trade_done.emit(MerchantRules.buyback_text(item_id, count, price) if buyback
					else MerchantRules.buy_text(item_id, count, price))
		Result.NO_MONEY:
			merchant_failed.emit(MerchantRules.MSG_NO_MONEY)
		Result.FULL:
			merchant_failed.emit(MerchantRules.MSG_FULL)
		Result.UNIQUE:
			merchant_failed.emit(MerchantRules.MSG_UNIQUE)
		_:
			merchant_failed.emit(Inventory.MSG_INVALID)
	_reply(token, {0: result})


## Gewährten Verkauf buchen: entries [schlüssel, container, index, id, count,
## preis]. Nur Stapel, die noch genau so daliegen, werden entfernt.
func _apply_sell(token: int, entries: Array) -> void:
	var results: Dictionary = {}
	for entry: Variant in entries:
		if not entry is Array or (entry as Array).size() < 6:
			continue
		var key := int(entry[0])
		var container := int(entry[1])
		var index := int(entry[2])
		var item_id := StringName(str(entry[3]))
		var count := int(entry[4])
		var price := int(entry[5])
		var slot := _inventory.get_slot(container, index) if _inventory != null else {}
		if slot.get("id", &"") == item_id and int(slot.get("count", 0)) == count:
			_inventory.remove_at(container, index)
			_inventory.add_money(price)
			results[key] = Result.OK
			trade_done.emit(MerchantRules.sell_text(item_id, count, price))
		else:
			results[key] = Result.CHANGED
	_reply(token, results)


func _reply(token: int, results: Dictionary) -> void:
	if Network.is_host():
		host_result(token, results)
	else:
		_rpc_result.rpc_id(1, token, results)


func _set_buyback(entries: Array) -> void:
	_buyback.clear()
	for entry: Variant in entries:
		if entry is Array and (entry as Array).size() >= 4:
			_buyback.append({"uid": int(entry[0]), "id": StringName(str(entry[1])), "count": int(entry[2]),
					"price": int(entry[3])})
	buyback_changed.emit()


# --- Intern ------------------------------------------------------------------------

func _interaction() -> PlayerInteraction:
	return get_parent().get_node_or_null(^"Interaction") as PlayerInteraction if get_parent() != null else null


static func _find(list: Array[Dictionary], uid: int) -> Dictionary:
	for entry in list:
		if int(entry["uid"]) == uid:
			return entry
	return {}
