extends TestSuite
## Tests für NPCs, Ansprechen und Dialog (Ticket #28), ohne Netzwerk (die
## eigene Instanz ist der Host; Peer 1 ist die eigene Figur). Zufall (Wahl
## der Begrüßung) immer mit festem Seed.
## - Daten: npcs.csv, npc_rollen.csv, npc_gespraeche.csv, Konstanten,
##   Gesprächsbaum der Dorfbewohnerin
## - Datenprüfung (NpcDataCheck): Rollen, Ziele, Texte, Erreichbarkeit,
##   Platzhalter
## - Platzhalter {name} und {klasse}
## - NPC als Einheit: freundlich, nicht angreifbar, kein Tab-Ziel, Titel,
##   Mauszeiger, Reichweiten, Anker für das Questsymbol, NpcSpawnPoint
## - Ansprechen (PlayerInteraction): Reichweite mit Meldung, Zusage des Hosts,
##   Drehen zum Spieler, mehrere Spieler, Schließen bei Entfernung und Tod,
##   Verlassen der Sitzung
## - Taste F: Vorrang von Plündern, NPC nur vor der Figur
## - Dialog (NpcDialog): Seiten, Optionen, Platzhalter, „Auf Wiedersehen.“,
##   Schließen über das HUD (Esc)
## - Zweite Rolle per Skript und Registrierung, ohne Dialog oder einfache
##   Rolle zu ändern

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const DIALOG_SCENE := preload("res://scenes/ui/hud/npc_dialog.tscn")
const HUD_SCENE := preload("res://scenes/ui/hud.tscn")
const NPC := &"dorfbewohnerin"

## Rolle nur für diesen Test: eine Option, die den Dialog schließt.
const TEST_ROLE_SOURCE := """extends NpcRole
var chosen := 0

func get_cursor() -> StringName:
	return &"merchant"

func get_options(_player: Unit, page: StringName) -> Array[NpcOption]:
	var result: Array[NpcOption] = []
	if page == NpcConversation.START:
		result.append(NpcOption.create("Testfunktion " + text, NpcOption.ICON_TALK, self, &"", &"test"))
	return result

func on_option(_player: Unit, _option: NpcOption) -> bool:
	chosen += 1
	return true
"""

var _root: Node3D = null


## Welt-Ersatz für LootService (Spielfigur zur Peer-ID).
class FakeWorld:
	extends Node
	var players: Array = []

	func get_player(peer_id: int) -> PlayerCharacter:
		for player: PlayerCharacter in players:
			if player.peer_id == peer_id:
				return player
		return null


func before_all() -> void:
	_root = Node3D.new()
	_root.name = "NpcTest"
	tree.root.add_child(_root)


func after_all() -> void:
	NpcRoles.unregister(&"test")
	if _root != null:
		_root.free()


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _player(peer_name: String, class_id: StringName, at: Vector3) -> PlayerCharacter:
	var player: PlayerCharacter = PLAYER_SCENE.instantiate()
	player.name = peer_name
	player.display_name = "Test" + peer_name
	player.race_id = &"human"
	player.class_id = class_id
	var c := CharacterData.new()
	c.character_name = player.display_name
	c.race_id = &"human"
	c.class_id = class_id
	c.level = 3
	player.setup_from_info(NetPlayerInfo.from_character(int(peer_name), c))
	player.position = at
	_root.add_child(player)
	return player


## Einheiten-Knoten mit NpcSpawnManager. Gibt [units, manager] zurück.
func _world() -> Array:
	var units := Node3D.new()
	units.name = "Units"
	_root.add_child(units)
	var manager := NpcSpawnManager.new()
	units.add_child(manager)
	manager.setup(units)
	return [units, manager]


## NPC bei at, Blick nach -Z.
func _npc(manager: NpcSpawnManager, at: Vector3) -> Npc:
	return manager.spawn(NPC, Transform3D(Basis.IDENTITY, at))


func _row(table: String, line: int, values: Dictionary) -> TableRow:
	var row := TableRow.new()
	row.table = table
	row.line = line
	row.values = values
	return row


## DataSet nur mit den NPC-Tabellen (für NpcDataCheck).
func _data_set(npcs: Array, roles: Array, pages: Array) -> DataSet:
	var data_set := DataSet.new()
	data_set.tables["npcs"] = npcs
	data_set.tables["npc_rollen"] = roles
	data_set.tables["npc_gespraeche"] = pages
	return data_set


func _errors(data_set: DataSet) -> String:
	var lines: PackedStringArray = []
	for e in data_set.errors:
		lines.append(e.to_text())
	return "\n".join(lines)


# --- Daten ---------------------------------------------------------------------

func test_daten() -> void:
	var row := Data.npc(NPC)
	check(row != null, "Dorfbewohnerin in npcs.csv")
	if row == null:
		return
	check_equal(str(row.get_value("titel", "")), "Dorfbewohnerin", "Titel")
	check_equal(str(row.get_value("gesinnung", "")), "freundlich", "freundlich")
	check((row.get_value("begruessungen", []) as Array).size() >= 2, "mehrere Begrüßungen")
	var roles := Data.npc_rollen(NPC)
	check_equal(roles.size(), 2, "zwei Rollen (Questgeberin seit #120)")
	check_equal(str(roles[0].get_value("rolle", "")), "einfach", "Hauptrolle „einfach“")
	check_equal(str(roles[1].get_value("rolle", "")), "questgeber", "zweite Rolle „questgeber“")
	check_near(Data.konstante(&"npc_reichweite"), 5.0, 0.001, "npc_reichweite 5 m")
	check_near(Data.konstante(&"npc_schliessen_zusatz"), 3.0, 0.001, "Schließen 3 m weiter")
	check_near(Data.konstante(&"npc_blickwinkel"), 120.0, 0.001, "±60° vor der Figur")
	var conversation := NpcConversation.for_npc(NPC)
	check_equal(conversation.get_options(NpcConversation.START).size(), 2, "zwei Optionen auf der Startseite")
	for page: StringName in [&"neuigkeiten", &"banditen", &"dorf"]:
		check(conversation.get_text(page) != "", "Seite %s hat Text" % page)
	check_equal(conversation.reachable_pages().size(), 4, "alle Seiten erreichbar")
	check(Data.get_warnings().filter(func(w: DataError) -> bool: return w.file.begins_with("npc")).is_empty(),
			"keine Warnungen zu NPCs")


func test_datenpruefung() -> void:
	var npc := _row("npcs", 3, {"id": "anna", "begruessungen": ["Hallo {name}!"]})
	var role := _row("npc_rollen", 3, {"npc": "anna", "rolle": "einfach", "text": ""})
	var good := [
		_row("npc_gespraeche", 3, {"npc": "anna", "seite": "start", "text": "", "option": "Mehr", "ziel_seite": "a"}),
		_row("npc_gespraeche", 4, {"npc": "anna", "seite": "a", "text": "Seite A, {klasse}.", "option": "Zurück", "ziel_seite": ""}),
	]
	var ok := _data_set([npc], [role], good)
	NpcDataCheck.check(ok)
	check(ok.errors.is_empty(), "gültiger Baum ohne Fehler: %s" % _errors(ok))
	# Unbekannte Rolle, unbekannter Platzhalter, fehlendes Ziel, Seite ohne
	# Text, unerreichbare Seite, Starttext trotz Begrüßungen.
	var bad_role := _row("npc_rollen", 4, {"npc": "anna", "rolle": "schmied", "text": "Hallo {volk}"})
	var bad_pages := [
		_row("npc_gespraeche", 3, {"npc": "anna", "seite": "start", "text": "Doppelt", "option": "Weiter", "ziel_seite": "fehlt"}),
		_row("npc_gespraeche", 4, {"npc": "anna", "seite": "a", "text": "", "option": "x", "ziel_seite": ""}),
		_row("npc_gespraeche", 5, {"npc": "anna", "seite": "b", "text": "Insel", "option": "", "ziel_seite": "a"}),
	]
	var bad := _data_set([npc], [role, bad_role], bad_pages)
	NpcDataCheck.check(bad)
	var text := _errors(bad)
	check(text.contains("Rolle ‚schmied‘"), "unbekannte Rolle gemeldet")
	check(text.contains("{volk}"), "unbekannter Platzhalter gemeldet")
	check(text.contains("‚fehlt‘ gibt es nicht"), "fehlendes Ziel gemeldet")
	check(text.contains("Seite ‚a‘ hat keinen Text"), "Seite ohne Text gemeldet")
	check(text.contains("Seite ‚b‘ ist von „start“ aus nicht erreichbar"), "unerreichbare Seite gemeldet")
	check(text.contains("ziel_seite ohne option"), "Ziel ohne Optionstext gemeldet")
	check(text.contains("Startseite nimmt die Begrüßungen"), "Starttext trotz Begrüßungen gemeldet")
	# Gesprächsseiten ohne Rolle „einfach“ und NPC ohne Rolle: nur Warnungen.
	var warn := _data_set([npc], [], good)
	NpcDataCheck.check(warn)
	check(warn.errors.is_empty(), "ohne Rolle kein Fehler")
	check_equal(warn.warnings.size(), 2, "zwei Warnungen (keine Rolle, Seiten ohne „einfach“)")


func test_platzhalter() -> void:
	var player := _player("1", &"warrior", Vector3.ZERO)
	check_equal(NpcText.fill("Hallo {name}, {klasse}!", player), "Hallo Test1, Krieger!", "ersetzt")
	check_equal(NpcText.fill("ohne", player), "ohne", "ohne Platzhalter unverändert")
	check_equal(NpcText.unknown_placeholders("{name} {klasse} {volk} {volk}"), PackedStringArray(["volk"]),
			"unbekannte Platzhalter")
	player.free()


# --- NPC als Einheit -------------------------------------------------------------

func test_npc_einheit() -> void:
	var parts := _world()
	var manager: NpcSpawnManager = parts[1]
	var player := _player("1", &"mage", Vector3(0, 0, 0))
	var npc := _npc(manager, Vector3(0, 0, -3))
	check(npc != null, "NPC erzeugt")
	if npc == null:
		(parts[0] as Node).free()
		player.free()
		return
	check_equal(String(npc.name), "Npc_dorfbewohnerin", "Knotenname aus der ID")
	check_equal(npc.get_unit_name(), "Alma Birkhain", "Name")
	check_equal(npc.get_unit_title(), "<Dorfbewohnerin>", "Titel in spitzen Klammern")
	check_equal(npc.get_reaction_to(player), Unit.Reaction.FRIENDLY, "freundlich")
	check(not npc.can_be_attacked_by(player), "nicht angreifbar")
	check(not Combat.is_hostile(player, npc), "nicht feindlich")
	check(not player.get_targeting().get_tab_candidates().has(npc), "kein Tab-Ziel")
	player.get_targeting().select(npc, true)
	check(player.get_targeting().target == npc and not player.get_targeting().auto_attack,
			"Rechtsklick-Auswahl wählt, greift aber nicht an")
	player.get_targeting().select(null)
	check_equal(npc.get_cursor(), &"talk", "Mauszeiger „Sprechen“")
	var input := player.get_node(^"PlayerInput") as PlayerInput
	check_equal(input.cursor_for(npc), &"talk", "PlayerInput zeigt über dem NPC „Sprechen“")
	check_equal(input.cursor_for(player), &"standard", "sonst Standard")
	check_near(npc.get_interact_range(), 5.0, 0.001, "Reichweite 5 m")
	check_near(npc.get_close_range(), 8.0, 0.001, "Schließen ab 8 m")
	check(npc.get_marker_anchor() != null and npc.get_marker_label() != null,
			"Anker mit dem Questzeichen (#120)")
	check(npc.get_marker_anchor().position.y > npc.get_body_height(), "Anker über dem Kopf")
	check_equal(npc.get_main_role().get_marker(player), &"", "einfache Rolle ohne Symbol")
	check(npc.get_stats().max_health > 0.0 and not npc.is_dead(), "lebt")
	# Aufstellpunkt: alle Punkte in der Gruppe erzeugen ihren NPC.
	var point := NpcSpawnPoint.new()
	point.name = "Punkt"
	point.npc_id = NPC
	point.position = Vector3(10, 0, 0)
	_root.add_child(point)
	var spawned := manager.spawn_all()
	check_equal(spawned.size(), 1, "ein NPC am Aufstellpunkt")
	if spawned.size() == 1:
		check_equal(String(spawned[0].name), "Npc_dorfbewohnerin_2", "zweiter Name mit Nummer")
		check_near(spawned[0].global_position.x, 10.0, 0.01, "an der Stelle des Punkts")
	check_equal(manager.get_npcs().size(), 2, "zwei NPCs")
	point.free()
	(parts[0] as Node).free()
	player.free()


func test_dorf_hat_spawnpunkt() -> void:
	var zone: Node = load("res://scenes/world/zones/dorf.tscn").instantiate()
	var found: NpcSpawnPoint = null
	for node in zone.find_children("*", "Marker3D", true, false):
		if node is NpcSpawnPoint and (node as NpcSpawnPoint).npc_id == NPC:
			found = node
	check(found != null, "Startdorf hat den NpcSpawnPoint der Dorfbewohnerin")
	zone.free()


# --- Ansprechen ------------------------------------------------------------------

func test_ansprechen_reichweite_und_drehen() -> void:
	var parts := _world()
	var manager: NpcSpawnManager = parts[1]
	var player := _player("1", &"mage", Vector3(8, 0, 0))
	var npc := _npc(manager, Vector3(0, 0, 0))
	var interaction := player.get_interaction()
	var opened: Array = []
	var closed: Array = []
	var failures: PackedStringArray = []
	interaction.dialog_opened.connect(func(n: Npc) -> void: opened.append(n))
	interaction.dialog_closed.connect(func(n: Npc) -> void: closed.append(n))
	interaction.interact_failed.connect(func(message: String) -> void: failures.append(message))
	# Zu weit weg (8 m Mitte zu Mitte = 7,2 m Rand zu Rand).
	check(interaction.request_interact(npc) != "", "außer Reichweite abgelehnt")
	check(failures.has("Außer Reichweite."), "Meldung „Außer Reichweite.“")
	check(opened.is_empty() and not npc.busy, "kein Dialog, NPC nicht im Gespräch")
	check(interaction.host_interact(npc.get_path()) != "", "Host lehnt ebenfalls ab")
	# Nah heran: Host sagt zu, NPC dreht sich zum Spieler.
	player.global_position = Vector3(4, 0, 0)
	check_equal(interaction.request_interact(npc), "", "in Reichweite gesendet")
	check_equal(opened, [npc], "Dialog offen")
	check(interaction.get_npc() == npc and npc.busy, "im Gespräch")
	check_equal(npc.get_talker_peers(), [1] as Array[int], "Host kennt den Spieler")
	npc.host_turn_now()
	check(npc.get_facing().dot((player.global_position - npc.global_position).normalized()) > 0.99,
			"NPC blickt zum Spieler")
	# Wackeln: bis 8 m (Rand zu Rand) bleibt er offen.
	player.global_position = Vector3(7.5, 0, 0)
	interaction._process(0.0)
	check(interaction.is_talking(), "6,7 m: Dialog bleibt offen")
	player.global_position = Vector3(9.5, 0, 0)
	interaction._process(0.0)
	check(not interaction.is_talking(), "8,7 m: Dialog schließt")
	check_equal(closed.size(), 1, "geschlossen gemeldet")
	check(not npc.busy, "NPC nimmt sein Verhalten wieder auf")
	npc.host_turn_now()
	check(npc.get_facing().dot(Vector3.FORWARD) > 0.99, "zurück in die Ausgangsrichtung")
	# Tod schließt den Dialog; Tote können nicht ansprechen.
	player.global_position = Vector3(2, 0, 0)
	interaction.request_interact(npc)
	check(interaction.is_talking(), "wieder offen")
	player.get_stats().set_health(0.0)
	check(player.is_dead(), "Spieler tot")
	interaction._process(0.0)
	check(not interaction.is_talking() and not npc.busy, "Tod schließt den Dialog")
	failures.clear()
	interaction.request_interact(npc)
	check(failures.has(AbilityError.text(AbilityError.Code.DEAD)), "tot: Meldung, kein Dialog")
	player.get_stats().refill()
	# NPC verschwindet: Dialog schließt.
	interaction.request_interact(npc)
	check(interaction.is_talking(), "offen vor dem Verschwinden")
	npc.free()
	interaction._process(0.0)
	check(not interaction.is_talking(), "NPC weg: Dialog geschlossen")
	(parts[0] as Node).free()
	player.free()


func test_mehrere_spieler() -> void:
	var parts := _world()
	var manager: NpcSpawnManager = parts[1]
	var host := _player("1", &"mage", Vector3(2, 0, 0))
	var other := _player("5", &"warrior", Vector3(0, 0, 2))
	var npc := _npc(manager, Vector3(0, 0, 0))
	host.get_interaction().request_interact(npc)
	npc.host_turn_now()
	check(npc.get_facing().dot(Vector3.RIGHT) > 0.99, "dreht sich zum Host")
	# Mitspieler (Wunsch über das Netz, hier direkt beim Host).
	check_equal(other.get_interaction().host_interact(npc.get_path()), "", "Host sagt dem Mitspieler zu")
	check_equal(npc.get_face_peer(), 5, "dreht sich zum zuletzt ansprechenden")
	npc.host_turn_now()
	check(npc.get_facing().dot(Vector3.BACK) > 0.99, "blickt zum Mitspieler")
	host.get_interaction().close_dialog()
	check(npc.busy and npc.is_talking_with(5) and not npc.is_talking_with(1), "Mitspieler spricht weiter")
	# Mitspieler verlässt die Sitzung: Host trägt ihn aus.
	manager._on_player_left_world(5, "Test5")
	check(not npc.busy and npc.get_talker_peers().is_empty(), "niemand mehr im Gespräch")
	# Host prüft selbst Entfernung und Tod fremder Spieler.
	other.get_interaction().host_interact(npc.get_path())
	other.global_position = Vector3(0, 0, 20)
	npc._physics_process(0.016)
	check(not npc.is_talking_with(5), "zu weit entfernter Mitspieler ausgetragen")
	(parts[0] as Node).free()
	host.free()
	other.free()


func test_taste_f() -> void:
	var parts := _world()
	var units: Node3D = parts[0]
	var manager: NpcSpawnManager = parts[1]
	var player := _player("1", &"mage", Vector3(0, 0, 0))
	var interaction := player.get_interaction()
	var input := player.get_node(^"PlayerInput") as PlayerInput
	# Figur blickt nach -Z. NPC hinter ihr: F findet ihn nicht.
	var npc := _npc(manager, Vector3(0, 0, 3))
	check(interaction.nearest_npc() == null, "NPC hinter der Figur zählt nicht")
	npc.global_position = Vector3(2, 0, -3)
	check(interaction.nearest_npc() == npc, "NPC vor der Figur (innerhalb ±60°)")
	npc.global_position = Vector3(3, 0, -0.5)
	check(interaction.nearest_npc() == null, "NPC seitlich (außerhalb ±60°)")
	npc.global_position = Vector3(0, 0, -3)
	# Leiche mit eigener Beute daneben: F plündert zuerst.
	var fake := FakeWorld.new()
	fake.players = [player]
	units.add_child(fake)
	var loot_service := LootService.new()
	units.add_child(loot_service)
	loot_service._world = fake
	var enemies := EnemySpawnManager.new()
	units.add_child(enemies)
	enemies.setup(units)
	var inventory := Inventory.new()
	player.get_loot().attach_inventory(inventory)
	var wolf := enemies.spawn_free(&"wolf_jung", 2, Transform3D(Basis.IDENTITY, Vector3(1, 0, -1)))
	Combat.deal_damage(null, wolf, wolf.get_stats().health + 1.0, &"physisch")
	var loot := CorpseLoot.new()
	loot.set_loot(1, 0, [{"id": &"wolfszahn", "count": 1}] as Array[Dictionary])
	loot_service._corpses[wolf.get_path()] = loot
	player.get_loot()._set_state(wolf.get_path(), true)
	input._interact()
	check_equal(inventory.count_item(&"wolfszahn"), 1, "F plündert zuerst")
	check(not interaction.is_talking(), "kein Dialog beim Plündern")
	input._interact()
	check(interaction.is_talking() and interaction.get_npc() == npc, "danach spricht F den NPC an")
	interaction.close_dialog()
	units.free()
	player.free()


# --- Dialog ----------------------------------------------------------------------

func test_dialog_gespraechsbaum() -> void:
	var parts := _world()
	var manager: NpcSpawnManager = parts[1]
	var player := _player("1", &"warrior", Vector3(2, 0, 0))
	var npc := _npc(manager, Vector3(0, 0, 0))
	var dialog: NpcDialog = DIALOG_SCENE.instantiate()
	_root.add_child(dialog)
	var closes := [0]
	dialog.close_requested.connect(func() -> void: closes[0] += 1)
	dialog.set_rng(_rng(28))
	dialog.show_npc(npc, player)
	check_equal(dialog.get_title_text(), "<Dorfbewohnerin>", "Titel unter dem Namen")
	check(not dialog.get_text().contains("{"), "Begrüßung ohne Platzhalter: %s" % dialog.get_text())
	check(npc.get_greetings().size() >= 2, "mehrere Begrüßungen")
	var greeting := dialog.get_text()
	var again: NpcDialog = DIALOG_SCENE.instantiate()
	_root.add_child(again)
	again.set_rng(_rng(28))
	again.show_npc(npc, player)
	check_equal(again.get_text(), greeting, "gleicher Seed, gleiche Begrüßung")
	again.free()
	check_equal(dialog.get_button_texts(), PackedStringArray(["Was gibt es Neues im Dorf?",
			"Erzählt mir von Eurem Dorf.", "Neue Quest: Wolfsplage", "Neue Quest: Zähne fürs Dorf", "Neue Quest: Kräuter für Alma",
			"Auf Wiedersehen."]), "Optionen beider Rollen (Gespräch, Quests #120), zuletzt „Auf Wiedersehen.“")
	check(dialog.choose_text("Was gibt es Neues im Dorf?"), "Option gewählt")
	check_equal(dialog.get_page(), &"neuigkeiten", "zweite Seite")
	check(dialog.get_text().contains("Test1"), "{name} ersetzt")
	check(dialog.choose_text("Und die Banditen?"), "weiter")
	check(dialog.get_text().contains("Ein Krieger wie Ihr"), "{klasse} ersetzt: %s" % dialog.get_text())
	check(dialog.choose_text("Ich werde aufpassen."), "zurück")
	check_equal(dialog.get_page(), NpcConversation.START, "leeres Ziel = Startseite")
	check_equal(dialog.get_text(), greeting, "Begrüßung bleibt dieselbe")
	check_equal(closes[0], 0, "noch offen")
	dialog.choose_text("Auf Wiedersehen.")
	check_equal(closes[0], 1, "„Auf Wiedersehen.“ schließt")
	dialog.free()
	(parts[0] as Node).free()
	player.free()


func test_hud_dialog_und_esc() -> void:
	var parts := _world()
	var manager: NpcSpawnManager = parts[1]
	var player := _player("1", &"mage", Vector3(2, 0, 0))
	var npc := _npc(manager, Vector3(0, 0, 0))
	var hud: Hud = HUD_SCENE.instantiate()
	_root.add_child(hud)
	var interaction := player.get_interaction()
	hud.setup_interaction(interaction, player)
	interaction.request_interact(npc)
	check(hud.is_window_open(&"npc_dialog"), "Fenster offen")
	check_equal(hud.get_hud_window(&"npc_dialog").title, "Alma Birkhain", "Fenstertitel = Name")
	check_equal(hud.get_npc_dialog().get_npc(), npc, "Dialog zeigt den NPC")
	hud.close_all_windows()
	check(not interaction.is_talking() and not npc.busy, "Esc (alle Fenster schließen) beendet das Gespräch")
	interaction.request_interact(npc)
	hud.get_npc_dialog().choose_text("Auf Wiedersehen.")
	check(not hud.is_window_open(&"npc_dialog") and not interaction.is_talking(), "„Auf Wiedersehen.“ schließt")
	interaction.request_interact(npc)
	player.global_position = Vector3(20, 0, 0)
	interaction._process(0.0)
	check(not hud.is_window_open(&"npc_dialog"), "Entfernung schließt das Fenster")
	hud.free()
	(parts[0] as Node).free()
	player.free()


func test_zweite_rolle() -> void:
	var script := GDScript.new()
	script.source_code = TEST_ROLE_SOURCE
	check_equal(script.reload(), OK, "Test-Rolle übersetzt")
	NpcRoles.register(&"test", script)
	check(NpcRoles.has_role(&"test"), "Test-Rolle registriert")
	var data_set := _data_set([_row("npcs", 3, {"id": "anna", "begruessungen": ["Hallo"]})],
			[_row("npc_rollen", 3, {"npc": "anna", "rolle": "test", "text": ""})], [])
	NpcDataCheck.check(data_set)
	check(data_set.errors.is_empty(), "Datenprüfung kennt die neue Rolle")
	var parts := _world()
	var manager: NpcSpawnManager = parts[1]
	var player := _player("1", &"mage", Vector3(2, 0, 0))
	var npc := _npc(manager, Vector3(0, 0, 0))
	var role := NpcRoles.create(_row("npc_rollen", 4, {"npc": "dorfbewohnerin", "rolle": "test",
			"parameter": "", "text": "A", "reihenfolge": 2}))
	check(role != null and role.role_id == &"test", "Rolle aus der Zeile erzeugt")
	npc.get_roles().append(role)
	check_equal(npc.get_cursor(), &"talk", "Hauptrolle bleibt die erste")
	var dialog: NpcDialog = DIALOG_SCENE.instantiate()
	_root.add_child(dialog)
	var closes := [0]
	dialog.close_requested.connect(func() -> void: closes[0] += 1)
	dialog.set_rng(_rng(1))
	dialog.show_npc(npc, player)
	check_equal(dialog.get_button_texts(), PackedStringArray(["Was gibt es Neues im Dorf?",
			"Erzählt mir von Eurem Dorf.", "Neue Quest: Wolfsplage", "Neue Quest: Zähne fürs Dorf", "Neue Quest: Kräuter für Alma",
			"Testfunktion A", "Auf Wiedersehen."]), "Optionen aller Rollen in ihrer Reihenfolge")
	dialog.choose_text("Testfunktion A")
	check_equal(role.get("chosen"), 1, "Rolle führt ihre Option aus")
	check_equal(closes[0], 1, "Rolle schließt den Dialog")
	dialog.free()
	NpcRoles.unregister(&"test")
	check(not NpcRoles.has_role(&"test"), "wieder abgemeldet")
	(parts[0] as Node).free()
	player.free()
