class_name MerchantStock
extends Node
## Vorrat eines Händlers (Ticket #116), Kindknoten „Stock“ jedes NPCs
## (npc.tscn). Ohne Rolle „haendler“ bleibt er leer und tut nichts.
##
## Der Vorrat gilt je NPC-Instanz für alle Spieler gemeinsam, liegt beim Host
## und wird nicht gespeichert (nach einem Neustart gilt wieder der
## Anfangsvorrat aus haendler.csv). „StockSync“ (MultiplayerSynchronizer,
## Authority Host) überträgt stock an alle Spieler in der Welt; Beitretende
## bekommen den Stand beim Erscheinen des NPCs, offene Fenster hören auf
## stock_changed.
##
## stock: ein Eintrag je Ware in der Reihenfolge von haendler.csv
## (MerchantRules.wares), -1 = unbegrenzt, sonst die Zahl, die man jetzt kaufen
## kann. Host:
## - reserve zieht die Menge sofort ab (Reservierung beim Kauf), release gibt
##   sie zurück (Buchung gescheitert, keine Antwort, Spieler weg), commit
##   schreibt sie fest (Kauf gelungen).
## - Nachfüllen: Ware mit vorrat und auffuellen_s bekommt alle X Sekunden +1,
##   solange festgeschriebener Vorrat (stock + reserviert) unter dem Höchstwert
##   liegt; je Ware ein eigener Zeitgeber. Ohne auffuellen_s ist es ein
##   Einmalvorrat, ohne vorrat ist die Ware unbegrenzt.

## Vorrat hat sich geändert (Host und Clients).
signal stock_changed

## Kaufbarer Vorrat je Ware (-1 = unbegrenzt). Vom Host übertragen.
@export var stock := PackedInt32Array():
	set(value):
		stock = value
		stock_changed.emit()

var _merchant_id: StringName = &""
var _rows: Array[TableRow] = []
## Host: reservierte Stück je Ware.
var _reserved := PackedInt32Array()
## Host: verbleibende Sekunden bis +1 je Ware (< 0 = Zeitgeber steht).
var _timers := PackedFloat32Array()

@onready var _sync: MultiplayerSynchronizer = $StockSync


func _enter_tree() -> void:
	$StockSync.set_multiplayer_authority(1)


func _ready() -> void:
	_sync.add_visibility_filter(Network.is_peer_in_world)


## Sendet den Vorrat auch an Peers, die inzwischen die Welt geladen haben.
func refresh_visibility() -> void:
	_sync.update_visibility()


func _process(delta: float) -> void:
	if Network.is_host() and not _rows.is_empty():
		host_advance(delta)


## Händler-ID aus der Rolle „haendler“ des NPCs übernehmen (Npc._apply_data).
## Der Host setzt den Anfangsvorrat; Clients warten auf den Stand des Hosts.
func setup(merchant_id: StringName) -> void:
	_merchant_id = merchant_id
	_rows = MerchantRules.wares(merchant_id)
	_reserved.resize(_rows.size())
	_reserved.fill(0)
	_timers.resize(_rows.size())
	_timers.fill(-1.0)
	if Network.is_host():
		var initial := PackedInt32Array()
		for row in _rows:
			initial.append(MerchantRules.max_stock(row))
		stock = initial


func get_merchant_id() -> StringName:
	return _merchant_id


func get_wares() -> Array[TableRow]:
	return _rows


func ware_count() -> int:
	return _rows.size()


## Warenzeile oder null.
func get_ware(index: int) -> TableRow:
	return _rows[index] if index >= 0 and index < _rows.size() else null


## Index der Ware mit diesem Gegenstand (-1 = nicht im Sortiment).
func index_of(item_id: StringName) -> int:
	for i in _rows.size():
		if MerchantRules.ware_item(_rows[i]) == item_id:
			return i
	return -1


## Kaufbarer Vorrat (-1 = unbegrenzt, 0 = ausverkauft). Ohne Stand vom
## Host gilt der Anfangsvorrat aus den Daten.
func get_amount(index: int) -> int:
	if index < 0 or index >= _rows.size():
		return 0
	if index < stock.size():
		return stock[index]
	return MerchantRules.max_stock(_rows[index])


func is_unlimited(index: int) -> bool:
	return get_amount(index) < 0


func is_sold_out(index: int) -> bool:
	return get_amount(index) == 0


## Host: reservierte Stück (für Tests und das Nachfüllen).
func get_reserved(index: int) -> int:
	return _reserved[index] if index >= 0 and index < _reserved.size() else 0


## Host: läuft der Nachfüll-Zeitgeber der Ware?
func is_refilling(index: int) -> bool:
	return index >= 0 and index < _timers.size() and _timers[index] >= 0.0


# --- Host ----------------------------------------------------------------------

## Host: count Stück reservieren. false = nicht genug da (dann ändert sich nichts).
func reserve(index: int, count: int) -> bool:
	if not Network.is_host() or index < 0 or index >= _rows.size() or count <= 0:
		return false
	var amount := get_amount(index)
	if amount < 0:
		return true
	if amount < count:
		return false
	var next := stock.duplicate()
	next[index] = amount - count
	_reserved[index] += count
	stock = next
	return true


## Host: Reservierung zurückgeben (Buchung gescheitert, keine Antwort).
func release(index: int, count: int) -> void:
	if not Network.is_host() or index < 0 or index >= _rows.size() or count <= 0 or is_unlimited(index):
		return
	var back := mini(count, _reserved[index])
	if back <= 0:
		return
	_reserved[index] -= back
	var next := stock.duplicate()
	next[index] = get_amount(index) + back
	stock = next
	_update_timer(index)


## Host: Reservierung festschreiben (Kauf gelungen); der Zeitgeber fürs
## Nachfüllen startet, falls er nicht schon läuft.
func commit(index: int, count: int) -> void:
	if not Network.is_host() or index < 0 or index >= _rows.size() or count <= 0 or is_unlimited(index):
		return
	_reserved[index] = maxi(0, _reserved[index] - count)
	_update_timer(index)


## Host: Zeit vergehen lassen (sonst _process; Tests rufen es direkt).
func host_advance(delta: float) -> void:
	if not Network.is_host():
		return
	for i in _timers.size():
		if _timers[i] < 0.0:
			continue
		_timers[i] -= delta
		while _timers[i] <= 0.0 and _timers[i] > -INF:
			if _committed(i) >= MerchantRules.max_stock(_rows[i]):
				_timers[i] = -1.0
				break
			var next := stock.duplicate()
			next[i] = get_amount(i) + 1
			stock = next
			if _committed(i) >= MerchantRules.max_stock(_rows[i]):
				_timers[i] = -1.0
				break
			_timers[i] += MerchantRules.refill_seconds(_rows[i])


## Vorrat ohne Reservierungen (das, was der Händler noch hätte).
func _committed(index: int) -> int:
	return get_amount(index) + _reserved[index]


## Zeitgeber starten, wenn unter dem Höchstwert und nachfüllbar; stoppen,
## wenn voll.
func _update_timer(index: int) -> void:
	var row := _rows[index]
	var seconds := MerchantRules.refill_seconds(row)
	var below := MerchantRules.max_stock(row) >= 0 and _committed(index) < MerchantRules.max_stock(row)
	if not below or seconds <= 0.0:
		_timers[index] = -1.0
	elif _timers[index] < 0.0:
		_timers[index] = seconds
