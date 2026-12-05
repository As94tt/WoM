extends TestSuite
## Tests für die Gruppe (Ticket #104: Sitzung = Gruppe), ohne Netzwerk (die
## eigene Instanz ist der Host). Die Spielerliste setzt der Test direkt in
## Network._players und stellt sie danach wieder her. Zufall mit festem Seed
## (Combat._random in before_all, LootService.set_seed).
## - Reihenfolge (Party.order_infos): Beitrittsreihenfolge, ohne eigene Figur,
##   ohne Spieler außerhalb der Welt, höchstens 4; join_order geht über die
##   Spielerliste
## - Figuren zur Liste (Party.match_figures), Reichweite (Party.is_in_range)
## - Zielwahl F2–F5 (Targeting.select_party_member und Tasten)
## - Gruppenrahmen (PartyFrames, UnitFrame im Modus PARTY): Reihenfolge,
##   Inhalt, Klick, Auren (Debuffs zuerst, höchstens 6), abgedunkelt außer
##   Reichweite, grau und „Tot“, feste Höhe, Platz im HUD, solo nichts
## - Log-Meldungen beim Beitreten und Verlassen
## - Verteilung: zwei Spieler im Umkreis bekommen Erfahrung mit Gruppenbonus,
##   eigene Beute und den Questkill, der entfernte nichts

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const PARTY_FRAMES_SCENE := preload("res://scenes/ui/hud/party_frames.tscn")
const HUD_SCENE := preload("res://scenes/ui/hud.tscn")
const KILL_QUEST := &"wolfsplage"

var _root: Node3D = null
var _ui: Control = null
var _saved_players: Dictionary[int, NetPlayerInfo] = {}


## Welt-Ersatz für ExperienceService, LootService und QuestService.
class FakeWorld:
	extends Node
	signal unit_died(unit: Unit, killer: Unit)
	var players: Array[PlayerCharacter] = []
	var experience: ExperienceService = null

	func get_all_players() -> Array[PlayerCharacter]:
		return players

	func get_player(peer_id: int) -> PlayerCharacter:
		for player in players:
			if player.peer_id == peer_id:
				return player
		return null

	func get_experience_service() -> ExperienceService:
		return experience


func before_all() -> void:
	Combat._random = RandomNumberGenerator.new()
	Combat._random.seed = 104
	_saved_players = Network._players
	_root = Node3D.new()
	_root.name = "PartyTest"
	tree.root.add_child(_root)
	_ui = Control.new()
	_ui.name = "PartyTestUi"
	tree.root.add_child(_ui)


func after_all() -> void:
	Combat._random = null
	Network._players = _saved_players
	if _ui != null:
		_ui.free()
	if _root != null:
		_root.free()


# --- Hilfen ------------------------------------------------------------------

func _info(peer_id: int, join_order: int, in_world := true, display := "") -> NetPlayerInfo:
	var info := NetPlayerInfo.new()
	info.peer_id = peer_id
	info.display_name = display if display != "" else "Spieler%d" % peer_id
	info.character_name = info.display_name
	info.join_order = join_order
	info.in_world = in_world
	return info


func _player(peer_name: String, at: Vector3, class_id := &"warrior", level := 3) -> PlayerCharacter:
	var player: PlayerCharacter = PLAYER_SCENE.instantiate()
	player.name = peer_name
	player.display_name = "Gruppe" + peer_name
	player.race_id = &"human"
	player.class_id = class_id
	var c := CharacterData.new()
	c.character_name = player.display_name
	c.race_id = &"human"
	c.class_id = class_id
	c.level = level
	player.setup_from_info(NetPlayerInfo.from_character(int(peer_name), c))
	player.position = at
	_root.add_child(player)
	return player


## Spielerliste der Sitzung setzen: Peer → Beitrittsnummer (alle in der Welt).
func _set_session(orders: Dictionary) -> void:
	var players: Dictionary[int, NetPlayerInfo] = {}
	for peer: int in orders:
		players[peer] = _info(peer, orders[peer])
	Network._players = players


func _names(units: Array) -> Array:
	var result := []
	for unit: Variant in units:
		result.append(String((unit as Node).name) if is_instance_valid(unit) else "?")
	return result


func _peers(infos: Array[NetPlayerInfo]) -> Array:
	var result := []
	for info in infos:
		result.append(info.peer_id)
	return result


## Übertragenen Stand sofort weitergeben (sonst erst im nächsten Bild).
func _sync(unit: Unit) -> void:
	unit.get_stats()._emit_resources_if_changed()
	unit.get_combat()._publish()


func _frame_text(frame: UnitFrame, node: NodePath) -> String:
	return (frame.get_node(node) as Label).text


# --- Reihenfolge und Reichweite ------------------------------------------------

func test_reihenfolge_der_gruppe() -> void:
	# Peer-IDs sind zufällig; es zählt die Beitrittsnummer des Hosts.
	var list: Array[NetPlayerInfo] = [_info(1, 0), _info(900, 3), _info(42, 1), _info(7777, 2),
			_info(55, 4, false), _info(3, 5)]
	check_equal(_peers(Party.order_infos(list, 1)), [42, 7777, 900, 3],
			"Host sieht die anderen in Beitrittsreihenfolge, ohne Spieler außerhalb der Welt")
	check_equal(_peers(Party.order_infos(list, 42)), [1, 7777, 900, 3], "Client sieht den Host zuerst, sich selbst nicht")
	list.append(_info(8, 6))
	check_equal(Party.order_infos(list, 1).size(), Party.MAX_SHOWN, "höchstens 4 Mitglieder")
	var same: Array[NetPlayerInfo] = [_info(20, 1), _info(10, 1)]
	check_equal(_peers(Party.order_infos(same, 1)), [10, 20], "gleiche Nummer: nach Peer-ID")
	check(Party.order_infos([_info(1, 0)] as Array[NetPlayerInfo], 1).is_empty(), "allein: keine Gruppe")
	var copy := NetPlayerInfo.from_dict(_info(5, 3).to_dict(false))
	check_equal(copy.join_order, 3, "Beitrittsnummer geht über die Spielerliste an alle")
	check_equal(NetPlayerInfo.from_dict({"peer_id": 9}).join_order, 0, "fehlende Nummer: 0")


func test_figuren_und_reichweite() -> void:
	var own := _player("1", Vector3.ZERO)
	var near := _player("5", Vector3(LevelRules.group_radius() - 1.0, 0, 0))
	var far := _player("6", Vector3(LevelRules.group_radius() + 1.0, 0, 0))
	var infos: Array[NetPlayerInfo] = [_info(6, 1), _info(77, 2), _info(5, 3)]
	check_equal(_names(Party.match_figures(infos, [own, near, far])), ["6", "5"],
			"Reihenfolge der Liste, Spieler ohne Figur übersprungen")
	check(Party.is_in_range(own, near), "knapp im Umkreis gruppe_erfahrung_radius")
	check(not Party.is_in_range(own, far), "knapp außerhalb")
	check(not Party.is_in_range(own, null), "ohne Figur: nicht in Reichweite")
	check_equal(LevelRules.group_radius(), Data.konstante(&"gruppe_erfahrung_radius", 0.0),
			"derselbe Radius wie für Erfahrung und Beute")
	own.free()
	near.free()
	far.free()


# --- Zielwahl F2–F5 --------------------------------------------------------------

func test_zielwahl_f2_bis_f5() -> void:
	var own := _player("1", Vector3.ZERO)
	var second := _player("5", Vector3(2, 0, 0))
	var first := _player("6", Vector3(-2, 0, 0))
	var targeting := own.get_targeting()
	check(targeting != null, "eigene Figur hat eine Zielauswahl")
	_set_session({1: 0, 6: 1, 5: 2})
	check_equal(_names(Party.get_members(tree)), ["6", "5"], "Mitglieder ohne eigene Figur in Beitrittsreihenfolge")
	check(targeting.select_party_member(1), "F2 wählt Mitglied 1")
	check(targeting.target == first, "Ziel ist das zuerst beigetretene Mitglied")
	check(targeting.select_party_member(2) and targeting.target == second, "F3 wählt Mitglied 2")
	check(not targeting.select_party_member(3), "F4 ohne drittes Mitglied: keine Wirkung")
	check(targeting.target == second, "Ziel bleibt unverändert")
	check(not targeting.select_party_member(0) and not targeting.select_party_member(5), "ungültige Nummern")
	# Über die Tasten (Input Map: target_party_1 = F2).
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F2
	key.pressed = true
	check(key.is_action_pressed(&"target_party_1"), "F2 ist target_party_1")
	targeting._unhandled_input(key)
	check(targeting.target == first, "Taste F2 wählt Mitglied 1")
	# Tote lassen sich auch wählen (für Wiederbelebung später).
	second.get_stats().set_health(0.0)
	check(targeting.select_party_member(2) and targeting.target == second, "totes Mitglied wählbar")
	targeting.select(null)
	# Solo: F2 tut nichts.
	_set_session({1: 0})
	check(not targeting.select_party_member(1) and targeting.target == null, "solo: keine Wirkung")
	Network._players = _saved_players
	own.free()
	first.free()
	second.free()


# --- Gruppenrahmen ----------------------------------------------------------------

func test_gruppenrahmen() -> void:
	var own := _player("1", Vector3.ZERO)
	var mage := _player("5", Vector3(3, 0, 0), &"mage", 4)
	var warrior := _player("6", Vector3(-3, 0, 0), &"warrior", 2)
	_set_session({1: 0, 6: 1, 5: 2})
	var frames: PartyFrames = PARTY_FRAMES_SCENE.instantiate()
	_ui.add_child(frames)
	var clicked: Array = []
	frames.member_clicked.connect(func(unit: Unit) -> void: clicked.append(unit))
	frames.setup(own)
	var list := frames.get_frames()
	check_equal(list.size(), 2, "ein Rahmen je anderem Spieler")
	check(frames.visible, "Gruppenrahmen sichtbar")
	check(list[0].get_unit() == warrior and list[1].get_unit() == mage, "Reihenfolge wie F2–F5")
	var frame := list[0]
	check_equal(frame.mode, UnitFrame.Mode.PARTY, "kompakter Modus")
	check_equal([_frame_text(frame, ^"%NameLabel"), _frame_text(frame, ^"%LevelLabel")], ["Gruppe6", "2"],
			"Name und Stufe")
	check_equal(_frame_text(frame, ^"%HealthText"), "100 %", "Leben in Prozent")
	warrior.get_stats().set_health(warrior.get_stats().max_health * 0.5)
	_sync(warrior)
	check_equal(_frame_text(frame, ^"%HealthText"), "50 %", "Leben aktualisiert sich sofort")
	var mage_bar := list[1].get_node(^"%ResourceBar") as ProgressBar
	check(mage_bar.visible and mage_bar.theme_type_variation == &"ManaSecondaryBar",
			"Ressource als schmale Leiste in Ressourcenfarbe")
	check(mage_bar.tooltip_text.begins_with(CharacterStats.RULES.get_resource_name(&"mana")), "Zahlen im Tooltip")
	check(not (frame.get_node(^"%ThreatLabel") as Control).visible and not (frame.get_node(^"%CastBar") as Control).visible,
			"ohne Bedrohungszeile und Zauberleiste")
	check(not (frame.get_node(^"%CombatBadge") as Control).visible, "ohne „Im Kampf“")
	# Feste Größe: 220 breit, Aurenzeile immer reserviert.
	(frame.get_node(^"Column") as Container).notification(Container.NOTIFICATION_SORT_CHILDREN)
	check_equal(frame.get_combined_minimum_size(), Vector2(UnitFrame.PARTY_FRAME_SIZE.x, UnitFrame.PARTY_HEIGHT),
			"Rahmen 220 × 80 auch ohne Auren")
	check_equal((frame.get_node(^"%Frame") as Control).theme_type_variation, UnitFrame.PARTY_THEME_TYPE,
			"Theme-Variation PartyFrame")
	# Klick wählt.
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	frame.gui_input.emit(click)
	check(clicked.size() == 1 and clicked[0] == warrior, "Linksklick meldet das Mitglied")
	# Auren: Debuffs zuerst, höchstens 6, ohne Restzeit.
	var combat := warrior.get_combat()
	for aura_id in [&"blutrausch", &"flammenschild", &"eisschild", &"berserkerzorn", &"eiseskaelte",
			&"gegner_verlangsamung", &"gegner_blutung"]:
		var data := load("res://data/auras/%s.tres" % aura_id) as AuraData
		if data != null:
			combat.apply_aura(data, null)
	_sync(warrior)
	var auras := frame.get_node(^"%AuraSlot") as AuraBar
	check(auras.visible, "Auren sichtbar")
	check(auras.get_child_count() <= UnitFrame.PARTY_AURA_MAX, "höchstens 6 Symbole (%d)" % auras.get_child_count())
	var first_icon := auras.get_child(0) as AuraIcon
	check(first_icon != null and first_icon.instance.data.is_debuff, "Debuffs zuerst")
	(frame.get_node(^"Column") as Container).notification(Container.NOTIFICATION_SORT_CHILDREN)
	check_equal(frame.get_combined_minimum_size().y, UnitFrame.PARTY_HEIGHT, "mit Auren dieselbe Höhe")
	# Außer Reichweite: abgedunkelt mit Tooltip.
	warrior.global_position = Vector3(LevelRules.group_radius() + 5.0, 0, 0)
	frame.refresh_party_state()
	check(not frame.is_party_in_range(), "außer Reichweite erkannt")
	check_equal(frame.modulate, frame.get_theme_color(&"out_of_range", UnitFrame.PARTY_THEME_TYPE),
			"abgedunkelt (Farbe aus dem Theme)")
	check(frame.tooltip_text.contains(UnitFrame.PARTY_RANGE_TEXT), "Tooltip nennt den Grund")
	warrior.global_position = Vector3(-3, 0, 0)
	frame.refresh_party_state()
	check(frame.is_party_in_range() and frame.modulate == Color.WHITE, "zurück in Reichweite: normal")
	# Tot: grau und „Tot“; Rahmen bleibt.
	warrior.get_stats().set_health(0.0)
	_sync(warrior)
	frame.refresh_party_state()
	check(frame.is_party_dead(), "Tod erkannt")
	check_equal(_frame_text(frame, ^"%HealthText"), UnitFrame.DEAD_TEXT, "„Tot“ statt Prozent")
	check_equal(frame.modulate, frame.get_theme_color(&"dead", UnitFrame.PARTY_THEME_TYPE), "grau (Farbe aus dem Theme)")
	frames.refresh()
	check_equal(frames.get_frames().size(), 2, "Rahmen eines Toten bleibt")
	warrior.global_position = Vector3(LevelRules.group_radius() + 5.0, 0, 0)
	frame.refresh_party_state()
	check_equal(frame.modulate, frame.get_theme_color(&"dead", UnitFrame.PARTY_THEME_TYPE)
			* frame.get_theme_color(&"out_of_range", UnitFrame.PARTY_THEME_TYPE), "tot und weit weg: beides")
	# Verlassen: Rahmen verschwindet; solo: nichts sichtbar.
	_set_session({1: 0, 5: 2})
	frames.refresh()
	check_equal(_names(frames.get_members()), ["5"], "wer die Sitzung verlässt, verschwindet")
	_set_session({1: 0})
	frames.refresh()
	check(frames.get_frames().is_empty() and not frames.visible, "solo: kein Gruppenrahmen")
	Network._players = _saved_players
	frames.free()
	own.free()
	mage.free()
	warrior.free()


## Vier Mitglieder passen links unter den Spielerrahmen, ohne Spieler- und
## Zielrahmen, Boss-Balken, eigene Auren, Zielverfolgung oder Log zu berühren.
func test_platz_im_hud() -> void:
	var own := _player("1", Vector3.ZERO)
	var mates: Array[PlayerCharacter] = []
	var orders := {1: 0}
	for i in 4:
		mates.append(_player(str(5 + i), Vector3(i + 1, 0, 0)))
		orders[5 + i] = i + 1
	_set_session(orders)
	var host := Control.new()
	host.size = Vector2(1920, 1080)
	_ui.add_child(host)
	var hud: Hud = HUD_SCENE.instantiate()
	host.add_child(hud)
	hud.setup_local_player(own)
	(hud.get_node(^"SafeArea") as Container).notification(Container.NOTIFICATION_SORT_CHILDREN)
	(hud.get_node(^"SafeArea/Layout/UnitFrames") as Container).notification(Container.NOTIFICATION_SORT_CHILDREN)
	var party := hud.get_party_frames()
	check_equal(party.get_frames().size(), 4, "vier Gruppenrahmen")
	# Layout rechnen (sonst erst im nächsten Bild).
	for frame in party.get_frames():
		(frame.get_node(^"Column") as Container).notification(Container.NOTIFICATION_SORT_CHILDREN)
	party.notification(Container.NOTIFICATION_SORT_CHILDREN)
	party.reset_size()
	var party_rect := party.get_global_rect()
	check(party_rect.size.y >= 4 * UnitFrame.PARTY_HEIGHT, "Höhe für vier Rahmen (%s)" % party_rect)
	var player_frame := hud.get_player_frame().get_global_rect()
	check(party_rect.position.y >= player_frame.end.y, "unter dem Spielerrahmen (%s / %s)" % [party_rect, player_frame])
	check(party_rect.position.x <= player_frame.position.x + 0.5, "linksbündig mit dem Spielerrahmen")
	var target_x := player_frame.end.x + 12.0
	check(party_rect.end.x < target_x, "links vom Zielrahmen und seinen Auren (bis %.0f)" % party_rect.end.x)
	for part: Control in [hud.get_node(^"%PlayerAuras"), hud.get_node(^"%BossBars"), hud.get_quest_tracker()]:
		check(part.get_global_rect().position.x > party_rect.end.x, "%s rechts davon" % part.name)
	var log_top := (hud.get_node(^"MessageLog") as Control).get_global_rect().end.y - 8 * 22.0 - 40.0
	check(party_rect.end.y < log_top, "über dem Log-Bereich (%.0f < %.0f)" % [party_rect.end.y, log_top])
	Network._players = _saved_players
	host.free()
	own.free()
	for mate in mates:
		mate.free()


# --- Log und Verteilung ------------------------------------------------------------

func test_log_meldungen() -> void:
	check_equal(GameWorld.join_message("Arthas"), "Arthas ist der Gruppe beigetreten.", "Beitritt")
	check_equal(GameWorld.leave_message("Arthas (2)"), "Arthas (2) hat die Gruppe verlassen.", "Verlassen")


func test_verteilung_in_der_gruppe() -> void:
	var host := _player("1", Vector3(0, 0, 0))
	var mate := _player("5", Vector3(3, 0, 0))
	var far := _player("6", Vector3(LevelRules.group_radius() + 20.0, 0, 0))
	var world := FakeWorld.new()
	world.name = "World"
	world.players = [host, mate, far]
	_root.add_child(world)
	var experience := ExperienceService.new()
	world.add_child(experience)
	experience.setup(world)
	world.experience = experience
	var loot := LootService.new()
	world.add_child(loot)
	loot.setup(world)
	loot.set_seed(104)
	var quests := QuestService.new()
	world.add_child(quests)
	quests.setup(world)
	var units := Node3D.new()
	units.name = "Units"
	world.add_child(units)
	var manager := EnemySpawnManager.new()
	world.add_child(manager)
	manager.setup(units)
	manager.set_seed(104)
	check_equal(experience.get_group_members(host), [host, mate, far] as Array[PlayerCharacter],
			"Gruppe = alle Spieler der Sitzung")
	for player: PlayerCharacter in [host, mate, far]:
		check_equal(player.get_quests().host_accept(KILL_QUEST, NodePath(), true), "", "%s nimmt an" % player.name)
	var wolf := manager.spawn_free(&"wolf_jung", 3, Transform3D(Basis.IDENTITY, Vector3(1, 0, 1)))
	wolf.died.connect(func(killer: Unit) -> void: world.unit_died.emit(wolf, killer))
	check_equal(experience.get_eligible(wolf, host), [host, mate] as Array[PlayerCharacter], "zwei im Umkreis berechtigt")
	check_equal(loot.get_eligible(wolf, host), [host, mate] as Array[PlayerCharacter], "Beute: dieselben")
	check_equal(quests.get_eligible(wolf, host), [host, mate] as Array[PlayerCharacter], "Questkill: dieselben")
	var levels: Array[int] = [3, 3]
	var shares := LevelRules.kill_shares(3, "normal", levels)
	var solo := LevelRules.kill_shares(3, "normal", [3] as Array[int])
	check(shares[0] * 2 > solo[0], "Gruppenbonus: zusammen mehr als allein (%s gegen %s)" % [shares, solo])
	Combat.deal_damage(host, wolf, wolf.get_stats().health + 1.0, &"physisch")
	check_equal([host.get_experience().experience, mate.get_experience().experience], [shares[0], shares[1]],
			"beide im Umkreis bekommen ihren Anteil")
	check_equal(far.get_experience().experience, 0, "der entfernte bekommt keine Erfahrung")
	var corpse := loot.get_corpse_loot(wolf.get_path())
	if corpse != null:
		for peer in corpse.get_peers():
			check(peer in [1, 5], "Beute nur für Berechtigte (Peer %d)" % peer)
		check(not corpse.has_loot_for(6), "der entfernte bekommt keine Beute")
	for player: PlayerCharacter in [host, mate]:
		check_equal(QuestRules.counters(player.get_quests().get_state(), KILL_QUEST), [1], "%s: Questkill zählt" % player.name)
	check_equal(QuestRules.counters(far.get_quests().get_state(), KILL_QUEST), [0], "entfernt: Questkill zählt nicht")
	world.free()
	host.free()
	mate.free()
	far.free()
