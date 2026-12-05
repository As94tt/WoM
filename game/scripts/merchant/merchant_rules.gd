class_name MerchantRules
extends RefCounted
## Regeln der Händler (Ticket #116), rein aus den Daten und ohne Zustand.
##
## - Waren eines Händlers: Zeilen aus haendler.csv (Data.haendler) in
##   Tabellenreihenfolge; die Reihenfolge ist auch die des Vorrats
##   (MerchantStock).
## - Kaufpreis je Stück: Spalte „preis“, sonst Verkaufswert ×
##   haendler_preisfaktor (gerundet, mindestens 1 Kupfer).
## - Verkauf und Rückkauf: Verkaufswert × Anzahl (gegenstaende.csv).
## - Verkäuflich ist, was kein Questgegenstand ist (ItemInfo.is_sellable) und
##   einen Verkaufswert über 0 hat. „Plunder verkaufen“ nimmt davon nur
##   Minderwertiges (Seltenheit JUNK_RARITY).
## Genutzt vom Host (Prüfen, Preise) und vom Besitzer (Anzeige, Vorprüfung);
## Preise kommen nie aus einem Wunsch.

## Seltenheit, die „Plunder verkaufen“ verkauft (seltenheiten.csv).
const JUNK_RARITY := &"minderwertig"
## Rollen-ID der Händler in npc_rollen.csv (NpcRoles).
const ROLE_ID := &"haendler"

const MSG_NO_MONEY := "Nicht genug Geld."
const MSG_SOLD_OUT := "Ausverkauft."
const MSG_NOT_SELLABLE := "Das kann nicht verkauft werden."
const MSG_NO_JUNK := "Ihr habt keinen Plunder."
const MSG_FULL := Inventory.MSG_FULL
const MSG_UNIQUE := Inventory.MSG_UNIQUE


## Waren des Händlers in Tabellenreihenfolge.
static func wares(merchant_id: StringName) -> Array[TableRow]:
	if merchant_id == &"":
		var none: Array[TableRow] = []
		return none
	return Data.haendler(merchant_id)


## Gegenstand einer Warenzeile.
static func ware_item(row: TableRow) -> StringName:
	return StringName(str(row.get_value("gegenstand", ""))) if row != null else &""


## Index der Ware im Sortiment (-1 = nicht im Sortiment).
static func ware_index(merchant_id: StringName, item_id: StringName) -> int:
	var rows := wares(merchant_id)
	for i in rows.size():
		if ware_item(rows[i]) == item_id:
			return i
	return -1


## Höchstvorrat einer Ware (-1 = unbegrenzt).
static func max_stock(row: TableRow) -> int:
	if row == null or row.is_blank("vorrat"):
		return -1
	return maxi(0, int(row.get_value("vorrat", 0)))


## Sekunden für +1 Stück (0 = Einmalvorrat bzw. unbegrenzt).
static func refill_seconds(row: TableRow) -> float:
	if row == null or row.is_blank("auffuellen_s"):
		return 0.0
	return maxf(0.0, float(row.get_value("auffuellen_s", 0.0)))


## Kaufpreis eines Stücks in Kupfer.
static func buy_price(row: TableRow) -> int:
	if row == null:
		return 0
	if not row.is_blank("preis"):
		return maxi(0, int(row.get_value("preis", 0)))
	return default_price(ware_item(row))


## Standardpreis: Verkaufswert × haendler_preisfaktor, mindestens 1 Kupfer.
static func default_price(item_id: StringName) -> int:
	var factor := Data.konstante(&"haendler_preisfaktor", 4.0)
	return maxi(1, roundi(ItemInfo.sell_value(item_id) * factor))


## Verkaufs- bzw. Rückkaufpreis eines Stapels.
static func sell_price(item_id: StringName, count: int) -> int:
	return ItemInfo.sell_value(item_id) * maxi(0, count)


## Darf beim Händler verkauft werden (kein Questgegenstand, Verkaufswert > 0)?
static func can_sell(item_id: StringName) -> bool:
	return ItemInfo.is_sellable(item_id) and ItemInfo.sell_value(item_id) > 0


## Verkauft „Plunder verkaufen“ diesen Gegenstand?
static func is_junk(item_id: StringName) -> bool:
	return can_sell(item_id) and ItemInfo.rarity_id(item_id) == JUNK_RARITY


## Plätze der Rückkaufliste je Spieler.
static func buyback_slots() -> int:
	return maxi(1, int(Data.konstante(&"haendler_rueckkauf_plaetze", 12.0)))


## Sekunden, nach denen der Host eine unbeantwortete Reservierung zurückgibt.
static func reservation_seconds() -> float:
	return maxf(0.1, Data.konstante(&"haendler_reservierung_s", 10.0))


## „Hartes Brot ×5“ bzw. „Hartes Brot“ bei einem Stück.
static func item_text(item_id: StringName, count: int) -> String:
	return ItemInfo.display_name(item_id) + (" ×%d" % count if count > 1 else "")


## Log-Zeile nach einem Kauf: „Ihr kauft: Hartes Brot ×5 für 20 Kupfer.“
static func buy_text(item_id: StringName, count: int, price: int) -> String:
	return "Ihr kauft: %s für %s." % [item_text(item_id, count), ItemInfo.money_text(price)]


## Log-Zeile nach einem Verkauf: „Ihr verkauft: Wolfsfell ×3 für 15 Kupfer.“
static func sell_text(item_id: StringName, count: int, price: int) -> String:
	return "Ihr verkauft: %s für %s." % [item_text(item_id, count), ItemInfo.money_text(price)]


## Log-Zeile nach einem Rückkauf.
static func buyback_text(item_id: StringName, count: int, price: int) -> String:
	return "Ihr kauft zurück: %s für %s." % [item_text(item_id, count), ItemInfo.money_text(price)]
