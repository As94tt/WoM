extends TestSuite
## Tests für Händler (Ticket #116), ohne Netzwerk: Die eigene Instanz ist der
## Host, Peer 1 ist die eigene Figur. Ein zweiter Spieler (Peer 5) ist auf
## diesem Weg nicht erreichbar; seine Gewährungen bleiben offen, damit lässt
## sich der Doppelkauf der letzten Ware und das Verfallen der Reservierung
## prüfen. Kein Zufall im Spiel.
## - Daten: NPC haendlerin, Rolle, Waren, Konstanten, Spawnpunkt im Dorf
## - Datenprüfung (NpcDataCheck): Händlerrolle, Preise, Nachfüllen
## - Preisregeln (MerchantRules), Verkäuflichkeit, Plunder
## - Vorrat (MerchantStock): Reservieren, Freigeben, Festschreiben, Nachfüllen
## - Kauf, Mengenkauf, Verkauf, „Plunder verkaufen“, Rückkauf (PlayerMerchant)
## - Meldungen: Geld, voll, ausverkauft, außer Reichweite, nicht verkäuflich
## - Doppelkauf der letzten Ware, Reservierung verfällt, Spieler verlässt die Welt
## - Händlerfenster im HUD: tauscht den Dialog, Taschen offen, Reiter, Schließen

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const HUD_SCENE := preload("res://scenes/ui/hud.tscn")
const NPC := &"haendlerin"
const MERCHANT := &"dorfhaendler"

var _root: Node3D = null


func before_all() -> void:
	_root = Node3D.new()
	_root.name = "MerchantTest"
	tree.root.add_child(_root)


func after_all() -> void:
	if _root != null:
		_root.free()


func _player(peer_name: String, at: Vector3, money := 1000) -> PlayerCharacter:
	var player: PlayerCharacter = PLAYER_SCENE.instantiate()
	player.name = peer_name
	player.display_name = "Test" + peer_name
	player.race_id = &"human"
	player.class_id = &"warrior"
	var c := CharacterData.new()
	c.character_name = player.display_name
	c.race_id = &"human"
	c.class_id = &"warrior"
	c.level = 3
	player.setup_from_info(NetPlayerInfo.from_character(int(peer_name), c))
	player.position = at
	_root.add_child(player)
	var inventory := Inventory.new()
	inventory.money = money
	player.get_merchant().attach_inventory(inventory)
	return player


## Einheiten-Knoten mit NpcSpawnManager und der Händlerin bei (0, 0, 0).
func _world() -> Array:
	var units := Node3D.new()
	units.name = "Units"
	_root.add_child(units)
	var manager := NpcSpawnManager.new()
	units.add_child(manager)
	manager.setup(units)
	var npc := manager.spawn(NPC, Transform3D.IDENTITY)
	return [units, npc]


## Spieler spricht die Händlerin an und öffnet das Händlerfenster.
func _open(player: PlayerCharacter, npc: Npc) -> PlayerMerchant:
	player.get_interaction().request_interact(npc)
	var merchant := player.get_merchant()
	merchant.open_for(npc)
	return merchant


func _row(table: String, line: int, values: Dictionary, blank: Array = []) -> TableRow:
	var row := TableRow.new()
	row.table = table
	row.line = line
	row.values = values
	for column: String in blank:
		row.blank_columns[column] = true
	return row


func _texts(data_set: DataSet) -> String:
	var lines: PackedStringArray = []
	for e in data_set.errors:
		lines.append(e.to_text())
	return "\n".join(lines)


# --- Daten -------------------------------------------------------------------------

func test_daten() -> void:
	var row := Data.npc(NPC)
	check(row != null, "Händlerin in npcs.csv")
	if row != null:
		check_equal(str(row.get_value("titel", "")), "Händlerin", "Titel")
		check_equal(str(row.get_value("gesinnung", "")), "freundlich", "freundlich")
	var roles := Data.npc_rollen(NPC)
	check_equal(roles.size(), 1, "eine Rolle")
	check_equal(str(roles[0].get_value("rolle", "")), "haendler", "Rolle „haendler“")
	check_equal(str(roles[0].get_value("parameter", "")), "dorfhaendler", "Händler-ID als parameter")
	check(NpcRoles.has_role(&"haendler"), "Rolle registriert")
	var wares := MerchantRules.wares(MERCHANT)
	check_equal(wares.size(), 3, "drei Testwaren")
	check_equal(MerchantRules.max_stock(wares[0]), -1, "Hartes Brot unbegrenzt")
	check_equal(MerchantRules.max_stock(wares[1]), 2, "Rostiges Schwert Vorrat 2")
	check_near(MerchantRules.refill_seconds(wares[1]), 30.0, 0.001, "+1 alle 30 s")
	check_near(Data.konstante(&"haendler_preisfaktor"), 4.0, 0.001, "Preisfaktor 4")
	check_near(Data.konstante(&"haendler_rueckkauf_plaetze"), 12.0, 0.001, "12 Rückkaufplätze")
	check_near(Data.konstante(&"haendler_reservierung_s"), 10.0, 0.001, "Reservierung 10 s")
	check(Data.get_warnings().filter(func(w: DataError) -> bool: return w.file.begins_with("haendler")).is_empty(),
			"keine Warnungen zu Händlern")


func test_dorf_hat_haendlerin() -> void:
	var zone: Node = load("res://scenes/world/zones/dorf.tscn").instantiate()
	var found: NpcSpawnPoint = null
	for node in zone.find_children("*", "Marker3D", true, false):
		if node is NpcSpawnPoint and (node as NpcSpawnPoint).npc_id == NPC:
			found = node
	check(found != null, "Startdorf hat den NpcSpawnPoint der Händlerin")
	if found != null:
		check(found.position.is_equal_approx(Vector3(15, 0, -17)), "am Platz des alten Pfahls")
	var post_left := false
	for node in zone.find_children("*", "", true, false):
		if node is PlaceholderPost and str(node.get("text")) == "Händlerin":
			post_left = true
	check(not post_left, "Platzhalter-Pfahl „Händlerin“ entfernt")
	zone.free()


func test_datenpruefung() -> void:
	var items := [_row("gegenstaende", 3, {"id": "brot", "verkaufswert": 1}),
			_row("gegenstaende", 4, {"id": "brief", "verkaufswert": 0})]
	var ok := DataSet.new()
	ok.tables["npcs"] = [_row("npcs", 3, {"id": "anna", "begruessungen": ["Hallo"]})]
	ok.tables["npc_rollen"] = [_row("npc_rollen", 3, {"npc": "anna", "rolle": "haendler", "parameter": "laden"})]
	ok.tables["haendler"] = [_row("haendler", 3, {"haendler": "laden", "gegenstand": "brot"}, ["preis", "vorrat", "auffuellen_s"])]
	ok.tables["gegenstaende"] = items
	NpcDataCheck.check(ok)
	check(ok.errors.is_empty(), "gültiger Händler ohne Fehler: " + _texts(ok))
	check(ok.warnings.is_empty(), "ohne Warnungen")
	var no_param := DataSet.new()
	no_param.tables["npcs"] = ok.tables["npcs"]
	no_param.tables["npc_rollen"] = [_row("npc_rollen", 3, {"npc": "anna", "rolle": "haendler", "parameter": ""})]
	NpcDataCheck.check(no_param)
	check_equal(no_param.errors.size(), 1, "Händlerrolle ohne parameter ist ein Fehler")
	var unknown := DataSet.new()
	unknown.tables["npcs"] = ok.tables["npcs"]
	unknown.tables["npc_rollen"] = [_row("npc_rollen", 3, {"npc": "anna", "rolle": "haendler", "parameter": "fehlt"})]
	unknown.tables["haendler"] = ok.tables["haendler"]
	NpcDataCheck.check(unknown)
	check_equal(unknown.errors.size(), 1, "Händler ohne Waren ist ein Fehler")
	var bad := DataSet.new()
	bad.tables["npcs"] = ok.tables["npcs"]
	bad.tables["npc_rollen"] = ok.tables["npc_rollen"]
	bad.tables["gegenstaende"] = items
	bad.tables["haendler"] = [
		_row("haendler", 3, {"haendler": "laden", "gegenstand": "brief"}, ["preis", "vorrat", "auffuellen_s"]),
		_row("haendler", 4, {"haendler": "laden", "gegenstand": "brot", "auffuellen_s": 30.0}, ["preis", "vorrat"]),
	]
	NpcDataCheck.check(bad)
	check_equal(bad.errors.size(), 1, "Ware ohne preis und ohne verkaufswert ist ein Fehler")
	check(bad.errors.size() == 1 and bad.errors[0].line == 3, "Fehler in der richtigen Zeile")
	check_equal(bad.warnings.size(), 1, "auffuellen_s ohne vorrat ist eine Warnung")


# --- Regeln ------------------------------------------------------------------------

func test_preisregeln() -> void:
	var wares := MerchantRules.wares(MERCHANT)
	check_equal(MerchantRules.buy_price(wares[0]), 4, "Hartes Brot: Standardpreis 1 × 4")
	check_equal(MerchantRules.buy_price(wares[1]), 48, "Rostiges Schwert: Standardpreis 12 × 4")
	check_equal(MerchantRules.buy_price(wares[2]), 40, "Lederkappe: fester Preis aus der Spalte")
	check_equal(MerchantRules.default_price(&"leinenstoff"), 12, "Standardpreis 3 × 4")
	check_equal(MerchantRules.sell_price(&"wolfsfell", 3), 15, "Verkauf zum Verkaufswert × Anzahl")
	check(MerchantRules.can_sell(&"schwert_rostig"), "Ausrüstung verkäuflich")
	check(not MerchantRules.can_sell(&"brief_versiegelt"), "Questgegenstand nicht verkäuflich")
	check(not MerchantRules.can_sell(&"wolfszahn"), "Questgegenstand mit Verkaufswert 0 nicht verkäuflich")
	check(MerchantRules.is_junk(&"zahn_zerbrochen"), "Minderwertiges ist Plunder")
	check(not MerchantRules.is_junk(&"wolfsfell"), "Gewöhnliches ist kein Plunder")
	check_equal(MerchantRules.buy_text(&"brot_hart", 5, 20), "Ihr kauft: Hartes Brot ×5 für 20 Kupfer.", "Log beim Kauf")
	check_equal(MerchantRules.sell_text(&"wolfsfell", 3, 15), "Ihr verkauft: Wolfsfell ×3 für 15 Kupfer.",
			"Log beim Verkauf")
	check_equal(MerchantRules.sell_text(&"schwert_rostig", 1, 12), "Ihr verkauft: Rostiges Schwert für 12 Kupfer.",
			"ein Stück ohne ×1")


# --- Vorrat ------------------------------------------------------------------------

func test_vorrat_reservieren_und_nachfuellen() -> void:
	var parts := _world()
	var npc: Npc = parts[1]
	var stock := npc.get_stock()
	check(stock != null and stock.get_merchant_id() == MERCHANT, "Vorrat gehört zum Händler")
	check_equal(Array(stock.stock), [-1, 2, 3], "Anfangsvorrat aus den Daten")
	var sword := stock.index_of(&"schwert_rostig")
	check(stock.reserve(0, 50), "unbegrenzt: Reservieren klappt immer")
	check_equal(stock.get_amount(0), -1, "unbegrenzt bleibt unbegrenzt")
	check(not stock.reserve(sword, 3), "mehr als der Vorrat: abgelehnt")
	check_equal(stock.get_amount(sword), 2, "dann unverändert")
	check(stock.reserve(sword, 1), "1 reserviert")
	check_equal(stock.get_amount(sword), 1, "Vorrat sofort abgezogen")
	check(not stock.is_refilling(sword), "Nachfüllen startet erst nach dem Kauf")
	stock.release(sword, 1)
	check_equal(stock.get_amount(sword), 2, "Freigeben gibt zurück")
	check(stock.reserve(sword, 2) and stock.is_sold_out(sword), "alles reserviert: ausverkauft")
	stock.commit(sword, 2)
	check(stock.is_refilling(sword), "nach dem Kauf läuft der Zeitgeber")
	stock.host_advance(29.0)
	check_equal(stock.get_amount(sword), 0, "nach 29 s noch nichts")
	stock.host_advance(1.0)
	check_equal(stock.get_amount(sword), 1, "nach 30 s +1")
	stock.host_advance(30.0)
	check_equal(stock.get_amount(sword), 2, "nach 60 s voll")
	check(not stock.is_refilling(sword), "voll: Zeitgeber steht")
	stock.host_advance(100.0)
	check_equal(stock.get_amount(sword), 2, "nie über den Höchstvorrat")
	# Lange Pause auf einmal: mehrere Stück, aber nicht über das Maximum.
	stock.reserve(sword, 2)
	stock.commit(sword, 2)
	stock.host_advance(500.0)
	check_equal(stock.get_amount(sword), 2, "lange Pause füllt bis zum Höchstvorrat")
	(parts[0] as Node).free()


# --- Kaufen ------------------------------------------------------------------------

func test_kaufen() -> void:
	var parts := _world()
	var npc: Npc = parts[1]
	var player := _player("1", Vector3(2, 0, 0), 100)
	var merchant := _open(player, npc)
	var inventory := merchant.get_inventory()
	var failures: PackedStringArray = []
	var logs: PackedStringArray = []
	merchant.merchant_failed.connect(func(message: String) -> void: failures.append(message))
	merchant.trade_done.connect(func(message: String) -> void: logs.append(message))
	check(merchant.is_open(), "Händlerfenster offen")
	check_equal(merchant.request_buy(&"brot_hart", 5), "", "Mengenkauf gesendet")
	check_equal(inventory.count_item(&"brot_hart"), 5, "5 Brot im Inventar")
	check_equal(inventory.money, 80, "20 Kupfer bezahlt")
	check_equal(logs, PackedStringArray(["Ihr kauft: Hartes Brot ×5 für 20 Kupfer."]), "Log-Zeile")
	check_equal(merchant.host_pending_count(), 0, "keine offene Gewährung")
	var stock := npc.get_stock()
	var sword := stock.index_of(&"schwert_rostig")
	check_equal(merchant.request_buy(&"schwert_rostig"), "", "Schwert gekauft")
	check_equal(stock.get_amount(sword), 1, "Vorrat sinkt")
	check(stock.is_refilling(sword), "Nachfüllen läuft")
	check_equal(inventory.money, 32, "48 Kupfer bezahlt")
	# Zu wenig Geld: Meldung, Geld und Vorrat unverändert.
	check_equal(merchant.request_buy(&"schwert_rostig"), MerchantRules.MSG_NO_MONEY, "zu wenig Geld")
	check(failures.has("Nicht genug Geld."), "Meldung „Nicht genug Geld.“")
	check_equal(stock.get_amount(sword), 1, "Vorrat unverändert")
	check_equal(inventory.money, 32, "Geld unverändert")
	# Auch wenn der Besitzer erst beim Buchen merkt, dass das Geld fehlt
	# (Wunsch kam vor einer Ausgabe an), gibt der Host den Vorrat zurück.
	merchant.host_buy(npc.get_path(), &"schwert_rostig", 1)
	check_equal(stock.get_amount(sword), 1, "Buchung gescheitert: Reservierung zurück")
	check_equal(inventory.count_item(&"schwert_rostig"), 1, "kein zweites Schwert")
	# Ausverkauft.
	inventory.money = 1000
	merchant.request_buy(&"schwert_rostig")
	check(stock.is_sold_out(sword), "letztes Schwert verkauft")
	failures.clear()
	check_equal(merchant.request_buy(&"schwert_rostig"), MerchantRules.MSG_SOLD_OUT, "ausverkauft")
	check(failures.has("Ausverkauft."), "Meldung „Ausverkauft.“")
	check_equal(merchant.host_buy(npc.get_path(), &"schwert_rostig", 1), MerchantRules.MSG_SOLD_OUT,
			"Host lehnt ebenfalls ab")
	# Mehr als ein Stapel und unbekannte Ware: abgelehnt.
	check(merchant.request_buy(&"brot_hart", 21) != "", "mehr als ein Stapel abgelehnt")
	check(merchant.host_buy(npc.get_path(), &"leuchtkristall", 1) != "", "Ware nicht im Sortiment")
	check(merchant.host_buy(npc.get_path(), &"brot_hart", 0) != "", "Menge 0 abgelehnt")
	# Volles Inventar: Meldung, Geld und Vorrat unverändert.
	var full := Inventory.new(1)
	full.money = 1000
	full.add_item(&"wolfsfell", 20)
	merchant.attach_inventory(full)
	failures.clear()
	var hat := stock.index_of(&"lederkappe")
	check_equal(merchant.request_buy(&"lederkappe"), MerchantRules.MSG_FULL, "voll")
	check(failures.has("Inventar ist voll."), "Meldung „Inventar ist voll.“")
	merchant.host_buy(npc.get_path(), &"lederkappe", 1)
	check_equal(stock.get_amount(hat), 3, "Vorrat nach gescheiterter Buchung unverändert")
	check_equal(full.money, 1000, "Geld unverändert")
	merchant.attach_inventory(inventory)
	# Außer Reichweite: Besitzer und Host lehnen ab.
	player.global_position = Vector3(7.5, 0, 0)
	failures.clear()
	check_equal(merchant.request_buy(&"brot_hart"), "Außer Reichweite.", "außer Reichweite")
	check_equal(merchant.host_buy(npc.get_path(), &"brot_hart", 1), "Außer Reichweite.", "Host prüft die Entfernung")
	player.global_position = Vector3(2, 0, 0)
	# Tot: kein Handel.
	player.get_stats().set_health(0.0)
	check_equal(merchant.host_buy(npc.get_path(), &"brot_hart", 1), AbilityError.text(AbilityError.Code.DEAD),
			"Tote kaufen nicht")
	player.get_stats().refill()
	(parts[0] as Node).free()
	player.free()


func test_letzte_ware_und_reservierung() -> void:
	var parts := _world()
	var npc: Npc = parts[1]
	var host := _player("1", Vector3(2, 0, 0))
	var other := _player("5", Vector3(0, 0, 2))
	var merchant := _open(host, npc)
	var stock := npc.get_stock()
	var sword := stock.index_of(&"schwert_rostig")
	merchant.request_buy(&"schwert_rostig")
	check_equal(stock.get_amount(sword), 1, "noch eins da")
	# Der andere Spieler wünscht das letzte zuerst: reserviert, Antwort steht aus.
	var remote := other.get_merchant()
	check_equal(remote.host_buy(npc.get_path(), &"schwert_rostig", 1), "", "Wunsch des Mitspielers gewährt")
	check_equal(remote.host_pending_count(), 1, "Antwort steht aus")
	check(stock.is_sold_out(sword), "letzte Ware reserviert")
	check_equal(merchant.request_buy(&"schwert_rostig"), MerchantRules.MSG_SOLD_OUT, "zweiter Wunsch: ausverkauft")
	# Keine Antwort binnen 10 s: Host gibt die Ware zurück.
	remote.host_advance(9.0)
	check(stock.is_sold_out(sword), "nach 9 s noch reserviert")
	remote.host_advance(1.0)
	check_equal(remote.host_pending_count(), 0, "Gewährung verfallen")
	check_equal(stock.get_amount(sword), 1, "Ware zurück im Vorrat")
	# Kommt die Antwort „ok“ doch noch, zieht der Host die Ware nachträglich ab.
	remote.host_result(1, {0: PlayerMerchant.Result.OK})
	check(stock.is_sold_out(sword), "späte Antwort ok: nachträglich abgezogen")
	stock.host_advance(30.0)
	check_equal(stock.get_amount(sword), 1, "nach 30 s wieder eins da")
	# Spieler verlässt die Welt mit offener Reservierung: Host gibt sie zurück.
	remote.host_buy(npc.get_path(), &"schwert_rostig", 1)
	check(stock.is_sold_out(sword), "erneut reserviert")
	other.free()
	check_equal(stock.get_amount(sword), 1, "Verlassen gibt die Reservierung zurück")
	# Späte Antwort auf eine verfallene Gewährung ändert nichts.
	merchant.host_result(999, {0: PlayerMerchant.Result.OK})
	check_equal(stock.get_amount(sword), 1, "unbekannte Antwort ignoriert")
	(parts[0] as Node).free()
	host.free()


# --- Verkaufen und Rückkauf ------------------------------------------------------------

func test_verkaufen_und_rueckkauf() -> void:
	var parts := _world()
	var npc: Npc = parts[1]
	var player := _player("1", Vector3(2, 0, 0), 0)
	var merchant := _open(player, npc)
	var inventory := merchant.get_inventory()
	var failures: PackedStringArray = []
	var logs: PackedStringArray = []
	merchant.merchant_failed.connect(func(message: String) -> void: failures.append(message))
	merchant.trade_done.connect(func(message: String) -> void: logs.append(message))
	inventory.add_item(&"wolfsfell", 3)
	inventory.add_item(&"brief_versiegelt", 1)
	inventory.add_item(&"wolfszahn", 2)
	var fur := inventory.find_item(&"wolfsfell")
	check_equal(merchant.request_sell(fur.x, fur.y), "", "Verkauf gesendet")
	check_equal(inventory.count_item(&"wolfsfell"), 0, "ganzer Stapel verkauft")
	check_equal(inventory.money, 15, "Verkaufswert × Anzahl gutgeschrieben")
	check(logs.has("Ihr verkauft: Wolfsfell ×3 für 15 Kupfer."), "Log-Zeile")
	check_equal(merchant.get_buyback().size(), 1, "Eintrag in der Rückkaufliste")
	check_equal(merchant.host_get_buyback().size(), 1, "Host führt die Liste")
	# Questgegenstände (auch mit Verkaufswert 0) lehnt der Händler ab.
	for item_id: StringName in [&"brief_versiegelt", &"wolfszahn"]:
		failures.clear()
		var place := inventory.find_item(item_id)
		check_equal(merchant.request_sell(place.x, place.y), MerchantRules.MSG_NOT_SELLABLE, "%s abgelehnt" % item_id)
		check(failures.has("Das kann nicht verkauft werden."), "Meldung bei %s" % item_id)
		check_equal(merchant.host_sell(npc.get_path(), [[place.x, place.y, String(item_id), 1]]),
				MerchantRules.MSG_NOT_SELLABLE, "Host lehnt %s ab" % item_id)
		check(inventory.count_item(item_id) > 0, "%s bleibt" % item_id)
	check_equal(inventory.money, 15, "Geld unverändert")
	# Rückkauf: zu wenig Geld, dann genug.
	var entry: Dictionary = merchant.get_buyback()[0]
	check_equal(int(entry["price"]), 15, "Rückkauf zum Verkaufswert")
	inventory.money = 10
	failures.clear()
	check_equal(merchant.request_buyback(int(entry["uid"])), MerchantRules.MSG_NO_MONEY, "Rückkauf: zu wenig Geld")
	check_equal(merchant.get_buyback().size(), 1, "Eintrag bleibt")
	inventory.money = 20
	check_equal(merchant.request_buyback(int(entry["uid"])), "", "Rückkauf gesendet")
	check_equal(inventory.count_item(&"wolfsfell"), 3, "Stapel zurück")
	check_equal(inventory.money, 5, "15 Kupfer bezahlt")
	check(merchant.get_buyback().is_empty() and merchant.host_get_buyback().is_empty(), "Eintrag entfernt")
	check(logs.has("Ihr kauft zurück: Wolfsfell ×3 für 15 Kupfer."), "Log-Zeile beim Rückkauf")
	check(merchant.host_buyback(npc.get_path(), int(entry["uid"])) != "", "zweimal zurückkaufen geht nicht")
	# Gewährter Verkauf, aber der Stapel wurde inzwischen verschoben: nichts passiert.
	fur = inventory.find_item(&"wolfsfell")
	inventory.split(fur.x, fur.y, 1)
	var before := inventory.money
	merchant.host_sell(npc.get_path(), [[fur.x, fur.y, "wolfsfell", 3]])
	check_equal(inventory.count_item(&"wolfsfell"), 3, "veränderter Stapel bleibt liegen")
	check_equal(inventory.money, before, "kein Geld")
	check(merchant.get_buyback().is_empty(), "kein Rückkaufeintrag")
	(parts[0] as Node).free()
	player.free()


func test_rueckkauf_hoechstens_12() -> void:
	var parts := _world()
	var npc: Npc = parts[1]
	var player := _player("1", Vector3(2, 0, 0), 0)
	var merchant := _open(player, npc)
	var inventory := merchant.get_inventory()
	for i in 13:
		inventory.add_item(&"leinenstoff", i + 1)
		var place := inventory.find_item(&"leinenstoff")
		merchant.request_sell(place.x, place.y)
	var list := merchant.get_buyback()
	check_equal(list.size(), 12, "höchstens 12 Einträge")
	check_equal(int(list[0]["count"]), 2, "der älteste (1 Stück) ist herausgefallen")
	check_equal(int(list[11]["count"]), 13, "der neueste steht hinten")
	check_equal(inventory.money, 3 * (13 * 14 / 2), "alle Verkäufe bezahlt")
	(parts[0] as Node).free()
	player.free()


func test_plunder_verkaufen() -> void:
	var parts := _world()
	var npc: Npc = parts[1]
	var player := _player("1", Vector3(2, 0, 0), 0)
	var merchant := _open(player, npc)
	var inventory := merchant.get_inventory()
	inventory.add_item(&"zahn_zerbrochen", 4)
	inventory.add_item(&"wolfspelz_zerrissen", 2)
	inventory.add_item(&"wolfsfell", 3)
	inventory.add_item(&"brief_versiegelt", 1)
	check_equal(merchant.get_junk_slots().size(), 2, "zwei Stapel Plunder")
	check_equal(merchant.request_sell_junk(), "", "ein Wunsch")
	check_equal(inventory.count_item(&"zahn_zerbrochen") + inventory.count_item(&"wolfspelz_zerrissen"), 0,
			"Plunder verkauft")
	check_equal(inventory.count_item(&"wolfsfell"), 3, "Gewöhnliches bleibt")
	check_equal(inventory.count_item(&"brief_versiegelt"), 1, "Questgegenstand bleibt")
	check_equal(inventory.money, 4 * 3 + 2 * 2, "Summe der Verkaufswerte")
	check_equal(merchant.get_buyback().size(), 2, "je Stapel ein Rückkaufeintrag")
	check_equal(merchant.request_sell_junk(), "", "ohne Plunder passiert nichts")
	check_equal(merchant.get_buyback().size(), 2, "keine neuen Einträge")
	(parts[0] as Node).free()
	player.free()


# --- Fenster -----------------------------------------------------------------------

func test_hud_haendlerfenster() -> void:
	var parts := _world()
	var npc: Npc = parts[1]
	var player := _player("1", Vector3(2, 0, 0), 100)
	var hud: Hud = HUD_SCENE.instantiate()
	_root.add_child(hud)
	var interaction := player.get_interaction()
	var merchant := player.get_merchant()
	hud.setup_interaction(interaction, player)
	hud.setup_merchant(merchant, merchant.get_inventory())
	check_equal(npc.get_cursor(), &"merchant", "Mauszeiger merchant")
	interaction.request_interact(npc)
	check(hud.is_window_open(&"npc_dialog"), "Dialog offen (Händlerin hat Begrüßungen)")
	check(hud.get_npc_dialog().get_button_texts().has("Zeigt mir Eure Waren."), "Option zum Handeln")
	hud.get_npc_dialog().choose_text("Zeigt mir Eure Waren.")
	check(hud.is_window_open(&"merchant"), "Händlerfenster offen")
	check(not hud.is_window_open(&"npc_dialog"), "Dialog weg")
	check(interaction.is_talking() and npc.busy, "Gespräch bleibt offen")
	check(hud.is_window_open(&"bags"), "Taschen öffnen sich mit")
	check_equal(hud.get_hud_window(&"merchant").title, "Marta Kesselbach", "Fenstertitel = Name")
	var panel := hud.get_merchant_panel()
	check_equal(panel.get_tab_texts(), PackedStringArray(["Kaufen (gewählt)", "Rückkauf"]), "Reiter")
	check_equal(panel.get_row_texts(), PackedStringArray(["Hartes Brot | 4 Kupfer | ",
			"Rostiges Schwert | 48 Kupfer | Vorrat: 2", "Lederkappe | 40 Kupfer | Vorrat: 3"]), "Warenzeilen")
	panel.click_row(1)
	check_equal(merchant.get_inventory().count_item(&"schwert_rostig"), 1, "Klick kauft 1 Stück")
	check(panel.get_row_texts()[1].ends_with("Vorrat: 1"), "Vorrat in der Zeile aktualisiert")
	panel.click_row(0, true)
	var dialog := panel.get_quantity_dialog()
	check(dialog != null, "Umschalt + Klick öffnet „Menge kaufen“")
	if dialog != null:
		check_equal(dialog.get_max_amount(), 20, "höchstens ein Stapel")
		dialog.set_amount(5)
		check_equal(dialog.get_total_text(), "Preis: 20 Kupfer", "Gesamtpreis")
		dialog._on_confirm()
		check_equal(merchant.get_inventory().count_item(&"brot_hart"), 5, "5 gekauft")
	panel.click_row(1, true)
	dialog = panel.get_quantity_dialog()
	check(dialog != null and dialog.get_max_amount() == 1, "Menge höchstens der Vorrat")
	if dialog != null:
		dialog._on_cancel()
	var place := merchant.get_inventory().find_item(&"brot_hart")
	merchant.request_sell(place.x, place.y)
	panel.show_tab(MerchantPanel.TAB_BUYBACK)
	check_equal(panel.get_tab_texts(), PackedStringArray(["Kaufen", "Rückkauf (gewählt)"]), "Reiter gewechselt")
	check_equal(panel.get_row_texts(), PackedStringArray(["Hartes Brot ×5 | 5 Kupfer | "]), "Rückkaufzeile")
	check(panel.get_junk_button().disabled, "kein Plunder: Button aus")
	hud.close_window(&"merchant")
	check(not interaction.is_talking() and not npc.busy, "X am Händlerfenster beendet das Gespräch")
	check(not merchant.is_open(), "Händler geschlossen")
	# Entfernung schließt das Fenster.
	interaction.request_interact(npc)
	hud.get_npc_dialog().choose_text("Zeigt mir Eure Waren.")
	check(hud.is_window_open(&"merchant"), "wieder offen")
	player.global_position = Vector3(20, 0, 0)
	interaction._process(0.0)
	check(not hud.is_window_open(&"merchant") and not merchant.is_open(), "Entfernung schließt das Händlerfenster")
	hud.free()
	(parts[0] as Node).free()
	player.free()


## Reiner Händler ohne Begrüßung öffnet das Fenster direkt.
func test_direkte_option() -> void:
	var parts := _world()
	var npc: Npc = parts[1]
	var player := _player("1", Vector3(2, 0, 0))
	var role := npc.get_merchant_role()
	check(role.get_direct_option(player) == null, "mit Begrüßung: kein direktes Fenster")
	var row := Data.npc(NPC)
	var greetings: Variant = row.values["begruessungen"]
	row.values["begruessungen"] = []
	var direct := role.get_direct_option(player)
	check(direct != null and direct.text == "Zeigt mir Eure Waren.", "ohne Begrüßung: direkte Option")
	var hud: Hud = HUD_SCENE.instantiate()
	_root.add_child(hud)
	hud.setup_interaction(player.get_interaction(), player)
	hud.setup_merchant(player.get_merchant(), player.get_merchant().get_inventory())
	player.get_interaction().request_interact(npc)
	check(hud.is_window_open(&"merchant") and not hud.is_window_open(&"npc_dialog"), "Händlerfenster direkt")
	row.values["begruessungen"] = greetings
	hud.free()
	(parts[0] as Node).free()
	player.free()
