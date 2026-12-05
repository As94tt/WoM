extends TestSuite
## Tests für Sammelobjekte (Ticket #125), ohne Netzwerk (die eigene Instanz
## ist der Host; Peer 1 ist die eigene Figur, Peer 5 ein Mitspieler ohne
## eigenes Inventar auf dem Host, dessen Antwort der Test selbst gibt).
## - Daten: Test-Quest, Questgegenstand, Sammelobjekt, Konstante, vier Büsche
##   in der Wolfswiese; Datenprüfung (GatherDataCheck) mit Fehlerfällen
## - Szene: Physikebene 4, nicht sichtbar für Figuren, Zielwahl und NavMesh
## - Host-Prüfungen (GatherService): keine Quest, Ziel erfüllt, zu weit, tot,
##   gesperrt, Gewährung offen, unbekanntes Objekt
## - Sammeln beim Besitzer: Inventar, Meldung, ausgeblendet, Wiedererscheinen
##   nach respawn_s, volles Inventar bleibt verfügbar
## - Sperre je Peer unabhängig, Verlassen löscht Sperren
## - Mengenwurf, Sammelbarkeit (Glitzern bei Annahme, Bestand, Abgabe,
##   Abbruch), Taste F (Plündern vor Sammeln), Zeiger

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const NODE_SCENE := preload("res://scenes/world/props/gather_node.tscn")
const QUEST := &"kraeuter_fuer_alma"
const HERB := &"wiesenkraut"
const OBJECT := &"wiesenkraut_busch"

var _root: Node3D = null


## Welt-Ersatz für GatherService und LootService.
class FakeWorld:
	extends Node
	signal unit_died(unit: Unit, killer: Unit)
	var players: Array[PlayerCharacter] = []

	func get_all_players() -> Array[PlayerCharacter]:
		return players

	func get_player(peer_id: int) -> PlayerCharacter:
		for player in players:
			if player.peer_id == peer_id:
				return player
		return null


func before_all() -> void:
	_root = Node3D.new()
	_root.name = "GatherTest"
	tree.root.add_child(_root)


func after_all() -> void:
	if _root != null:
		_root.free()


func _row(table: String, line: int, values: Dictionary) -> TableRow:
	var row := TableRow.new()
	row.table = table
	row.line = line
	row.values = values
	return row


func _texts(entries: Array) -> String:
	var lines: PackedStringArray = []
	for entry: DataError in entries:
		lines.append(entry.to_text())
	return "\n".join(lines)


func _player(peer_name: String, at: Vector3) -> PlayerCharacter:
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
	return player


func _node(node_name: String, at: Vector3, object_id := OBJECT) -> GatherNode:
	var node: GatherNode = NODE_SCENE.instantiate()
	node.name = node_name
	node.object_id = object_id
	node.position = at
	_root.add_child(node)
	return node


## Welt-Ersatz mit Sammeldienst. Gibt [world, service] zurück.
func _world(players: Array[PlayerCharacter]) -> Array:
	var world := FakeWorld.new()
	world.name = "World"
	world.players = players
	_root.add_child(world)
	var service := GatherService.new()
	world.add_child(service)
	service.setup(world)
	service.set_seed(125)
	return [world, service]


## Eigene Figur mit Inventar und angenommener Quest.
func _owner(player: PlayerCharacter, accept := true) -> Inventory:
	var inventory := Inventory.new()
	player.get_quests().attach_inventory(inventory)
	player.get_gather().attach_inventory(inventory)
	if accept:
		player.get_quests().request_dev("accept", String(QUEST))
	return inventory


func _advance(service: GatherService, gather: PlayerGather, seconds: float) -> void:
	service.time_offset += seconds
	gather.time_offset += seconds
	gather._process(0.0)


# --- Daten -------------------------------------------------------------------------

func test_daten() -> void:
	check(Data.is_valid(), "Daten fehlerfrei (--daten-pruefen)")
	var row := Data.sammelobjekt(OBJECT)
	check(row != null, "Sammelobjekt in sammelobjekte.csv")
	if row == null:
		return
	check_equal([str(row.get_value("gegenstand")), str(row.get_value("quest")), int(row.get_value("anzahl_min")),
			int(row.get_value("anzahl_max")), float(row.get_value("respawn_s"))],
			[String(HERB), String(QUEST), 1, 1, 120.0], "Wiesenkraut 1–1, 120 s, Quest Kräuter für Alma")
	check(row.is_blank("reichweite"), "Reichweite leer = Konstante")
	check_equal(Data.konstante(&"sammel_reichweite"), 3.0, "sammel_reichweite 3 m")
	check(ItemInfo.is_quest_item(HERB), "Wiesenkraut ist Questgegenstand")
	var quest := Data.quest(QUEST)
	check(quest != null and str(quest.get_value("geber")) == "dorfbewohnerin", "Quest bei Alma Birkhain")
	check(quest != null and str(quest.get_value("vorgaenger", "")) == "", "kein Vorgänger")
	var goals := Data.quest_ziele(QUEST)
	check(goals.size() == 1 and str(goals[0].get_value("art")) == "sammeln"
			and str(goals[0].get_value("ziel")) == String(HERB) and int(goals[0].get_value("anzahl")) == 3,
			"Ziel: 3 × Wiesenkraut sammeln")
	var warnings := _texts(Data._data.warnings.filter(func(w: DataError) -> bool: return w.file == "sammelobjekte.csv"))
	check(warnings == "", "keine Warnung zu Sammelobjekten: %s" % warnings)
	# Vier Büsche in der Wolfswiese.
	var zone: Node = (load("res://scenes/world/zones/wolfswiese.tscn") as PackedScene).instantiate()
	var bushes := zone.find_children("*", "GatherNode", true, false)
	check_equal(bushes.size(), 4, "vier Sammelobjekte in der Wolfswiese")
	for bush: GatherNode in bushes:
		check_equal(bush.object_id, OBJECT, "%s ist ein Wiesenkrautbusch" % bush.name)
	zone.free()


func test_datenpruefung() -> void:
	var data_set := DataSet.new()
	data_set.tables["quests"] = [_row("quests", 3, {"id": "q"})]
	data_set.tables["quest_ziele"] = [_row("quest_ziele", 3, {"quest": "q", "art": "sammeln", "ziel": "kraut"}),
			_row("quest_ziele", 4, {"quest": "q", "art": "toeten_gegner", "ziel": "stein"})]
	data_set.tables["gegenstaende"] = [_row("gegenstaende", 3, {"id": "kraut", "typ": "questgegenstand"}),
			_row("gegenstaende", 4, {"id": "stein", "typ": "material"})]
	data_set.tables["sammelobjekte"] = [
		_row("sammelobjekte", 3, {"id": "gut", "gegenstand": "kraut", "quest": "q", "anzahl_min": 1, "anzahl_max": 2}),
		_row("sammelobjekte", 4, {"id": "a", "gegenstand": "kraut", "quest": "gibtsnicht", "anzahl_min": 1, "anzahl_max": 1}),
		_row("sammelobjekte", 5, {"id": "b", "gegenstand": "fehlt", "quest": "q", "anzahl_min": 1, "anzahl_max": 1}),
		_row("sammelobjekte", 6, {"id": "c", "gegenstand": "kraut", "quest": "q", "anzahl_min": 3, "anzahl_max": 2}),
		_row("sammelobjekte", 7, {"id": "d", "gegenstand": "stein", "quest": "q", "anzahl_min": 1, "anzahl_max": 1}),
	]
	data_set._index["quests"] = {"q": data_set.tables["quests"][0]}
	data_set._index["gegenstaende"] = {"kraut": data_set.tables["gegenstaende"][0],
			"stein": data_set.tables["gegenstaende"][1]}
	GatherDataCheck.check(data_set)
	var errors := _texts(data_set.errors)
	var warnings := _texts(data_set.warnings)
	check(not errors.contains("Zeile 3") and not warnings.contains("Zeile 3"), "gültiges Objekt ohne Meldung")
	check(errors.contains("Quest ‚gibtsnicht‘ gibt es nicht"), "unbekannte Quest ist ein Fehler: %s" % errors)
	check(errors.contains("Gegenstand ‚fehlt‘ gibt es nicht"), "unbekannter Gegenstand ist ein Fehler")
	check(errors.contains("anzahl_min (3) ist größer als anzahl_max (2)"), "Anzahl vertauscht ist ein Fehler")
	check(errors.contains("kein Sammelziel für ‚stein‘"), "Quest ohne Sammelziel für den Gegenstand ist ein Fehler")
	check(errors.contains("kein Sammelziel für ‚fehlt‘"), "auch für unbekannte Gegenstände")
	check(warnings.contains("‚stein‘ ist kein Questgegenstand"), "kein Questgegenstand: Warnung: %s" % warnings)
	check_equal(data_set.errors.size(), 5, "genau fünf Fehler")
	check_equal(data_set.warnings.size(), 1, "genau eine Warnung")


func test_szene_und_physikebene() -> void:
	check_equal(str(ProjectSettings.get_setting("layer_names/3d_physics/layer_4", "")), "Sammelobjekte",
			"Physikebene 4 heißt „Sammelobjekte“")
	var node := _node("Ebene", Vector3(500, 0, 500))
	var body := node.get_node(^"PickBody") as StaticBody3D
	check_equal(body.collision_layer, GatherNode.PHYSICS_LAYER, "nur Ebene 4")
	check_equal(body.collision_mask, 0, "prüft selbst nichts")
	check(PlayerGather.PICK_MASK & GatherNode.PHYSICS_LAYER != 0 and PlayerGather.PICK_MASK & 1 != 0,
			"Sammel-Strahl trifft Welt und Ebene 4")
	check(Targeting.CLICK_MASK & GatherNode.PHYSICS_LAYER == 0, "Zielwahl (Linksklick, Tab) trifft keine Sammelobjekte")
	var player := _player("1", Vector3(900, 0, 900))
	check(player.collision_mask & GatherNode.PHYSICS_LAYER == 0, "Spielfigur kollidiert nicht mit Sammelobjekten")
	var world := load("res://scenes/world/world.tscn") as PackedScene
	var state := world.get_state()
	var nav_mask := -1
	for i in state.get_node_count():
		for p in state.get_node_property_count(i):
			var value: Variant = state.get_node_property_value(i, p)
			if value is NavigationMesh:
				nav_mask = (value as NavigationMesh).geometry_collision_mask
	check(nav_mask >= 0 and nav_mask & GatherNode.PHYSICS_LAYER == 0, "NavMesh backt Ebene 4 nicht mit")
	# Ohne Quest: sichtbar, kein Glitzern, nicht anklickbar.
	check(node.is_mesh_visible() and not node.has_sparkle(), "ohne Spieler sichtbar, ohne Glitzern")
	check((node.get_node(^"PickBody/Shape") as CollisionShape3D).disabled, "ohne passende Quest nicht anklickbar")
	check_equal(node.get_gather_range(), 3.0, "Reichweite aus der Konstante")
	node.free()
	player.free()


# --- Host-Prüfungen -----------------------------------------------------------------

func test_host_pruefungen() -> void:
	var host := _player("1", Vector3(0, 0, 0))
	var parts := _world([host] as Array[PlayerCharacter])
	var world: FakeWorld = parts[0]
	var service: GatherService = parts[1]
	var node := _node("Busch", Vector3(2, 0, 0))
	var path := node.get_path()
	var inventory := _owner(host, false)
	check_equal(service.host_gather(host, path), "keine passende Quest", "ohne Quest abgelehnt")
	check(not host.get_gather().can_gather(node), "Besitzer: ohne Quest nicht sammelbar")
	host.get_quests().request_dev("accept", String(QUEST))
	check(host.get_gather().can_gather(node), "mit Quest sammelbar")
	check_equal(service.host_gather(host, NodePath("/root/GatherTest/Gibtsnicht")), "kein Sammelobjekt",
			"unbekannter Pfad abgelehnt")
	var unknown := _node("Unbekannt", Vector3(1, 0, 0), &"gibtsnicht")
	check_equal(service.host_gather(host, unknown.get_path()), "kein Sammelobjekt", "unbekannte object_id abgelehnt")
	unknown.free()
	# Reichweite: waagerecht, Konstante 3 m + Toleranz 1 m.
	host.global_position = Vector3(2, 0, 4.5)
	check_equal(service.host_gather(host, path), "zu weit entfernt", "4,5 m: zu weit")
	host.global_position = Vector3(2, 10, 3.8)
	check(not host.get_gather().is_in_range(node), "Besitzer: 3,8 m außer Reichweite")
	check(host.get_gather().request_gather(node) == AbilityError.text(AbilityError.Code.OUT_OF_RANGE),
			"Besitzer meldet „Außer Reichweite.“")
	host.global_position = Vector3(2, 0, 2.5)
	# Tot: abgelehnt.
	host.get_stats().set_health(0.0)
	host.get_combat().check_death()
	check(host.is_dead(), "Figur tot")
	check_equal(service.host_gather(host, path), "Sammler ist tot", "Tote sammeln nicht")
	host.get_stats().revive(1.0, 1.0)
	check(not host.is_dead(), "wieder lebendig")
	# Gewährung offen: kein zweites Mal.
	service._pending[1] = [path, HERB, 1, service.now()]
	check_equal(service.host_gather(host, path), "Gewährung steht noch aus", "nichts doppelt")
	service.time_offset += GatherService.PENDING_TIMEOUT_S + 1.0
	check(not service.is_pending(1), "unbeantwortete Gewährung verfällt")
	# Ziel erfüllt (Bestand gemeldet): abgelehnt, nicht mehr sammelbar.
	inventory.add_item(HERB, 3)
	check_equal(service.host_gather(host, path), "keine passende Quest", "Ziel erfüllt: abgelehnt")
	check(not host.get_gather().can_gather(node), "Ziel erfüllt: nicht sammelbar")
	check(not node.has_sparkle(), "Ziel erfüllt: kein Glitzern")
	inventory.remove_item(HERB, 3)
	check(node.has_sparkle(), "wieder unerfüllt: Glitzern")
	# Gesperrt.
	check_equal(service.host_gather(host, path), "", "gewährt")
	check(service.is_locked(1, path), "danach gesperrt")
	check_equal(service.host_gather(host, path), "gesperrt", "gesperrt: abgelehnt")
	world.free()
	node.free()
	host.free()


# --- Sammeln, Sperre und Wiedererscheinen --------------------------------------------

func test_sammeln_und_wiedererscheinen() -> void:
	var host := _player("1", Vector3(0, 0, 0))
	var parts := _world([host] as Array[PlayerCharacter])
	var world: FakeWorld = parts[0]
	var service: GatherService = parts[1]
	var node := _node("Busch", Vector3(1.5, 0, 1.5))
	var other := _node("Busch2", Vector3(-1.5, 0, -1.5))
	var inventory := _owner(host)
	var gather := host.get_gather()
	var received: Array = []
	var failures: Array = []
	gather.gather_received.connect(func(items: Array) -> void: received.append_array(items))
	gather.gather_failed.connect(func(message: String) -> void: failures.append(message))
	var gathered: Array = []
	service.gathered.connect(func(p: PlayerCharacter, path: NodePath, item: StringName, count: int) -> void:
		gathered.append([p.peer_id, path, item, count]))
	check(node.has_sparkle() and node.is_locally_gatherable(), "mit Quest: Glitzern, anklickbar")
	check(not (node.get_node(^"PickBody/Shape") as CollisionShape3D).disabled, "Kollision aktiv")
	check(gather.has_any_gatherable(), "Zeiger prüft Sammelobjekte")
	check_equal(gather.request_gather(node), "", "Wunsch gesendet")
	check_equal(inventory.count_item(HERB), 1, "Wiesenkraut im Inventar")
	check_equal(received, [{"id": HERB, "count": 1}], "gather_received gemeldet")
	check_equal(GameWorld.gather_messages(received), PackedStringArray(["Ihr sammelt: Wiesenkraut"]),
			"Log „Ihr sammelt: Wiesenkraut“")
	check_equal(GameWorld.gather_messages([{"id": HERB, "count": 2}]),
			PackedStringArray(["Ihr sammelt: Wiesenkraut ×2"]), "×N ab 2 Stück")
	check(failures.is_empty(), "keine Fehlermeldung")
	check_equal(gathered.size(), 1, "Host meldet das Sammeln")
	check(gather.is_locked(node) and node.is_locally_locked(), "für den Sammler gesperrt")
	check(not node.is_mesh_visible() and not node.has_sparkle(), "ausgeblendet, kein Glitzern")
	check((node.get_node(^"PickBody/Shape") as CollisionShape3D).disabled, "nicht anklickbar")
	check(other.has_sparkle(), "anderer Busch glitzert weiter (Ziel noch offen)")
	check_near(service.lock_time_left(1, node.get_path()), 120.0, 0.5, "Host: Sperre 120 s")
	check_near(gather.lock_time_left(node), 120.0, 0.5, "Besitzer: Restzeit vom Host")
	check(not gather.is_waiting(), "kein Wunsch mehr offen")
	check(gather.request_gather(node) != "", "gesperrt: kein neuer Wunsch")
	check(gather.nearest_gatherable() == other, "Taste F nimmt das nächste freie Objekt")
	# Nach 119 s noch gesperrt, nach 120 s wieder da.
	_advance(service, gather, 119.0)
	check(gather.is_locked(node) and service.is_locked(1, node.get_path()), "nach 119 s noch gesperrt")
	_advance(service, gather, 1.5)
	check(not gather.is_locked(node) and not service.is_locked(1, node.get_path()), "nach 120 s frei")
	check(node.is_mesh_visible() and node.has_sparkle(), "wieder sichtbar und glitzert")
	check_equal(gather.request_gather(node), "", "wieder sammelbar")
	check_equal(inventory.count_item(HERB), 2, "zweites Kraut")
	# Ziel erfüllen: danach glitzert nichts mehr.
	_advance(service, gather, 121.0)
	gather.request_gather(other)
	check_equal(inventory.count_item(HERB), 3, "drei Kräuter")
	check(not node.has_sparkle() and node.is_mesh_visible(), "Ziel erfüllt: sichtbar ohne Glitzern")
	check(not gather.has_any_gatherable(), "nichts mehr sammelbar")
	check(gather.nearest_gatherable() == null, "Taste F findet nichts")
	world.free()
	node.free()
	other.free()
	host.free()


func test_inventar_voll_bleibt_verfuegbar() -> void:
	var host := _player("1", Vector3(0, 0, 0))
	var parts := _world([host] as Array[PlayerCharacter])
	var world: FakeWorld = parts[0]
	var service: GatherService = parts[1]
	var node := _node("Busch", Vector3(1, 0, 0))
	var inventory := _owner(host)
	var gather := host.get_gather()
	var failures: Array = []
	gather.gather_failed.connect(func(message: String) -> void: failures.append(message))
	while inventory.get_free_slots() > 0:
		inventory.add_item(&"zahn_zerbrochen", ItemInfo.stack_size(&"zahn_zerbrochen"))
	check_equal(gather.request_gather(node), "", "Wunsch gesendet")
	check(failures.has(Inventory.MSG_FULL), "Meldung „Inventar ist voll.“")
	check_equal(inventory.count_item(HERB), 0, "nichts im Inventar")
	check(not service.is_locked(1, node.get_path()) and not gather.is_locked(node), "nicht gesperrt")
	check(node.is_mesh_visible() and node.has_sparkle(), "bleibt sichtbar und sammelbar")
	check(not service.is_pending(1) and not gather.is_waiting(), "Gewährung beantwortet")
	inventory.clear()
	check_equal(gather.request_gather(node), "", "nach Platz erneut")
	check_equal(inventory.count_item(HERB), 1, "jetzt gesammelt")
	world.free()
	node.free()
	host.free()


func test_sperre_je_spieler() -> void:
	var host := _player("1", Vector3(0, 0, 0))
	var mate := _player("5", Vector3(0.5, 0, 0.5))
	var parts := _world([host, mate] as Array[PlayerCharacter])
	var world: FakeWorld = parts[0]
	var service: GatherService = parts[1]
	var node := _node("Busch", Vector3(1, 0, 1))
	var path := node.get_path()
	var inventory := _owner(host)
	# Mitspieler ohne Quest: abgelehnt.
	check_equal(service.host_gather(mate, path), "keine passende Quest", "Mitspieler ohne Quest abgelehnt")
	check(not mate.get_gather().can_gather(node) or not mate.is_local(), "Mitspieler-Figur zeigt hier nichts")
	# Host sammelt: gesperrt nur für ihn.
	host.get_gather().request_gather(node)
	check_equal(inventory.count_item(HERB), 1, "Host hat gesammelt")
	check(service.is_locked(1, path), "für den Host gesperrt")
	check(not service.is_locked(5, path), "für den Mitspieler nicht gesperrt")
	# Mitspieler mit Quest (Stand auf dem Host, Bestand unbekannt = 0).
	check_equal(mate.get_quests().host_dev("accept", String(QUEST)), "", "Mitspieler nimmt die Quest an")
	check_equal(service.host_gather(mate, path), "", "Mitspieler sammelt dasselbe Objekt unabhängig")
	check(service.is_pending(5), "Gewährung für den Mitspieler offen")
	check_equal(service.host_gather(mate, path), "Gewährung steht noch aus", "bis zur Antwort kein zweiter Wunsch")
	# Antwort „voll“: bleibt verfügbar; dann „ok“: gesperrt.
	service.host_grant_result(mate, path, PlayerGather.Result.FULL)
	check(not service.is_locked(5, path) and not service.is_pending(5), "voll: verfügbar")
	service.host_gather(mate, path)
	service.host_grant_result(mate, NodePath("/root/Falsch"), PlayerGather.Result.OK)
	check(service.is_pending(5), "Antwort zu einem anderen Objekt zählt nicht")
	service.host_grant_result(mate, path, PlayerGather.Result.OK)
	check(service.is_locked(5, path) and service.is_locked(1, path), "jetzt für beide gesperrt")
	# Verschiedene Restzeiten je Peer.
	service.time_offset += 60.0
	host.get_gather().time_offset += 60.0
	check(service.is_locked(5, path), "Mitspieler noch gesperrt")
	# Verlassen: Sperren des Peers verfallen.
	service._on_player_left_world(5, "Test5")
	check(not service.is_locked(5, path) and service.get_locks(5).is_empty(), "Verlassen löscht die Sperren")
	check(service.is_locked(1, path), "Sperre des Hosts bleibt")
	# Fremde Wünsche über das Netz (offline Absender 0) werden abgelehnt.
	mate.get_gather()._rpc_gather(str(path))
	check(not service.is_pending(5), "Wunsch nicht vom Besitzer: ignoriert")
	world.free()
	node.free()
	host.free()
	mate.free()


func test_mengenwurf() -> void:
	var node := _node("Menge", Vector3(300, 0, 300))
	var row := Data.sammelobjekt(OBJECT)
	var before := [row.values.get("anzahl_min"), row.values.get("anzahl_max")]
	row.values["anzahl_min"] = 2
	row.values["anzahl_max"] = 4
	var rng := RandomNumberGenerator.new()
	rng.seed = 125
	var seen := {}
	for i in 200:
		var count := node.roll_count(rng)
		seen[count] = true
		check(count >= 2 and count <= 4, "Menge im Bereich (%d)" % count)
	check(seen.has(2) and seen.has(4), "beide Enden kommen vor")
	row.values["anzahl_min"] = before[0]
	row.values["anzahl_max"] = before[1]
	check_equal(node.roll_count(rng), 1, "Testdaten: genau 1")
	node.free()


func test_menge_nicht_gekappt() -> void:
	var host := _player("1", Vector3(0, 0, 0))
	var parts := _world([host] as Array[PlayerCharacter])
	var world: FakeWorld = parts[0]
	var node := _node("Busch", Vector3(1, 0, 0))
	var inventory := _owner(host)
	inventory.add_item(HERB, 2)
	var row := Data.sammelobjekt(OBJECT)
	row.values["anzahl_min"] = 3
	row.values["anzahl_max"] = 3
	host.get_gather().request_gather(node)
	row.values["anzahl_min"] = 1
	row.values["anzahl_max"] = 1
	check_equal(inventory.count_item(HERB), 5, "1 fehlte, 3 gesammelt (nicht auf den Rest gekappt)")
	world.free()
	node.free()
	host.free()


# --- Sammelbarkeit beim Besitzer ------------------------------------------------------

func test_glitzern_folgt_der_quest() -> void:
	var host := _player("1", Vector3(0, 0, 0))
	var parts := _world([host] as Array[PlayerCharacter])
	var world: FakeWorld = parts[0]
	var node := _node("Busch", Vector3(1, 0, 0))
	var inventory := _owner(host, false)
	var quests := host.get_quests()
	check(not node.has_sparkle() and node.is_mesh_visible(), "ohne Quest: sichtbar, kein Glitzern")
	quests.request_dev("accept", String(QUEST))
	check(node.has_sparkle(), "Annahme: Glitzern an")
	inventory.add_item(HERB, 3)
	check(not node.has_sparkle(), "Bestand erfüllt: Glitzern aus")
	quests.request_dev("turn_in", String(QUEST))
	check(quests.is_done(QUEST), "abgegeben")
	check_equal(inventory.count_item(HERB), 0, "Abgabe entfernt die Kräuter")
	check(not node.has_sparkle(), "abgeschlossen: kein Glitzern")
	quests.request_dev("reset", "")
	quests.request_dev("accept", String(QUEST))
	check(node.has_sparkle(), "neu angenommen: Glitzern an")
	quests.request_dev("abandon", String(QUEST))
	check(not node.has_sparkle(), "abgebrochen: Glitzern aus")
	world.free()
	node.free()
	host.free()


func test_taste_f_und_zeiger() -> void:
	var host := _player("1", Vector3(0, 0, 0))
	var parts := _world([host] as Array[PlayerCharacter])
	var world: FakeWorld = parts[0]
	var node := _node("Busch", Vector3(1, 0, -1))
	var inventory := _owner(host)
	host.get_loot().attach_inventory(inventory)
	var input := host.get_node(^"PlayerInput") as PlayerInput
	# Leiche mit eigener Beute daneben: F plündert zuerst.
	var loot_service := LootService.new()
	world.add_child(loot_service)
	loot_service.setup(world)
	var units := Node3D.new()
	units.name = "Units"
	world.add_child(units)
	var enemies := EnemySpawnManager.new()
	world.add_child(enemies)
	enemies.setup(units)
	var wolf := enemies.spawn_free(&"wolf_jung", 2, Transform3D(Basis.IDENTITY, Vector3(-1, 0, -1)))
	Combat.deal_damage(null, wolf, wolf.get_stats().health + 1.0, &"physisch")
	var loot := CorpseLoot.new()
	loot.set_loot(1, 0, [{"id": &"wolfszahn", "count": 1}] as Array[Dictionary])
	loot_service._corpses[wolf.get_path()] = loot
	host.get_loot()._set_state(wolf.get_path(), true)
	input._interact()
	check_equal(inventory.count_item(&"wolfszahn"), 1, "F plündert zuerst")
	check_equal(inventory.count_item(HERB), 0, "noch nicht gesammelt")
	input._interact()
	check_equal(inventory.count_item(HERB), 1, "danach sammelt F")
	check(node.is_locally_locked(), "Busch ausgeblendet")
	# Ohne Kamera trifft kein Strahl: Standard; ohne Sammelbares wird nicht geprüft.
	check_equal(input.cursor_at(Vector2(10, 10)), &"standard", "Zeiger Standard ohne Treffer")
	check(host.get_gather().pick_at(Vector2(10, 10)) == null, "kein Treffer ohne Kamera")
	world.free()
	node.free()
	host.free()
