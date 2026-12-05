extends TestSuite
## Tests für Klassenlehrer (Ticket #117), ohne Netzwerk: Die eigene Instanz
## ist der Host, Peer 1 die eigene Figur; ein zweiter Spieler (Peer 5) spricht
## über Npc.host_begin_talk wie ein Client. Kein Zufall im Spiel (Begrüßungen
## mit festem Startwert).
## - Daten: NPCs, Rollen, Spielkonstante, Aufstellung im Dorf, ClassTrainerRow
## - Datenprüfung (NpcDataCheck): Lehrer ohne bzw. mit unbekannter Klasse,
##   ohne Ablehnungstext
## - Dialog: Zeiger, „Was werde ich noch lernen?“ (Icon-Zeilen mit Tooltip),
##   nichts mehr zu lernen, Ablehnung fremder Klassen, „Spezialisierung
##   wählen/wechseln“ öffnet das Talentfenster, Dialog bleibt offen
## - Spielkonstante spezialisierung_nur_beim_lehrer: Host lehnt „choose“ und
##   „clear“ ohne Gespräch mit dem eigenen Lehrer ab (auch für Peer 5),
##   Talentpunkte und Zurücksetzen bleiben überall; Klassen ohne Lehrer
## - Talentfenster: Wählen/Wechseln deaktiviert mit Tooltip und Hinweis,
##   folgt dem Gespräch

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const HUD_SCENE := preload("res://scenes/ui/hud.tscn")
const TALENT_PANEL_SCENE := preload("res://scenes/ui/hud/talent_panel.tscn")
const WARRIOR_TRAINER := &"kriegerlehrer"
const MAGE_TRAINER := &"magierlehrerin"
const TRAINER_ROLE := preload("res://scripts/npc/roles/trainer_role.gd")
const ONLY := "Nur beim Klassenlehrer."

var _root: Node3D = null


func before_all() -> void:
	_root = Node3D.new()
	_root.name = "TrainerTest"
	tree.root.add_child(_root)


func after_all() -> void:
	_set_constant(0.0)
	if _root != null:
		_root.free()


func _set_constant(value: float) -> void:
	var row := Data.row("spielkonstanten", TrainerRules.SPEC_ONLY_CONSTANT)
	if row != null:
		row.values["wert"] = value


func _player(peer_name: String, class_id: StringName, level: int, at: Vector3) -> PlayerCharacter:
	var player: PlayerCharacter = PLAYER_SCENE.instantiate()
	player.name = peer_name
	player.display_name = "Test" + peer_name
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
	player.get_stats().set_level_override(level)
	return player


## Einheiten-Knoten mit Kriegerlehrer bei (0, 0, 0) und Magierlehrerin bei (30, 0, 0).
func _world() -> Array:
	var units := Node3D.new()
	units.name = "Units"
	_root.add_child(units)
	var manager := NpcSpawnManager.new()
	units.add_child(manager)
	manager.setup(units)
	var warrior_trainer := manager.spawn(WARRIOR_TRAINER, Transform3D.IDENTITY)
	var mage_trainer := manager.spawn(MAGE_TRAINER, Transform3D(Basis.IDENTITY, Vector3(30, 0, 0)))
	return [units, warrior_trainer, mage_trainer]


func _hud(player: PlayerCharacter) -> Hud:
	var hud: Hud = HUD_SCENE.instantiate()
	_root.add_child(hud)
	var rng := RandomNumberGenerator.new()
	rng.seed = 117
	hud.get_npc_dialog().set_rng(rng)
	hud.setup_interaction(player.get_interaction(), player)
	player.get_talents().window_requested.connect(hud.open_window.bind(&"talents"))
	return hud


func _row(table: String, line: int, values: Dictionary) -> TableRow:
	var row := TableRow.new()
	row.table = table
	row.line = line
	row.values = values
	return row


func _texts(data_set: DataSet) -> String:
	var lines: PackedStringArray = []
	for e in data_set.errors:
		lines.append(e.to_text())
	return "\n".join(lines)


# --- Daten -------------------------------------------------------------------------

func test_daten() -> void:
	check(NpcRoles.has_role(&"lehrer"), "Rolle „lehrer“ registriert")
	for entry: Array in [[WARRIOR_TRAINER, "Brand Eisenfaust", "Kriegerlehrer", "warrior"],
			[MAGE_TRAINER, "Ilvana Sternwacht", "Magierlehrerin", "mage"]]:
		var row := Data.npc(entry[0])
		check(row != null, "%s in npcs.csv" % entry[0])
		if row != null:
			check_equal(str(row.get_value("name", "")), entry[1], "Name")
			check_equal(str(row.get_value("titel", "")), entry[2], "Titel")
			check_equal(str(row.get_value("gesinnung", "")), "freundlich", "freundlich")
			check(not (row.get_value("begruessungen", []) as Array).is_empty(), "mit Begrüßung")
		var roles := Data.npc_rollen(entry[0])
		check_equal(roles.size(), 1, "eine Rolle")
		check_equal(str(roles[0].get_value("rolle", "")), "lehrer", "Rolle lehrer")
		check_equal(str(roles[0].get_value("parameter", "")), entry[3], "Klassen-ID als parameter")
		check(str(roles[0].get_value("text", "")).contains("Ich kann Euch nichts beibringen"), "Ablehnungstext")
	check(Data.row("spielkonstanten", TrainerRules.SPEC_ONLY_CONSTANT) != null, "Spielkonstante vorhanden")
	check_near(Data.konstante(TrainerRules.SPEC_ONLY_CONSTANT, -1.0), 0.0, 0.001, "Standard 0")
	check(TrainerRules.has_trainer(&"warrior") and TrainerRules.has_trainer(&"mage"), "Magier und Krieger haben Lehrer")
	check(not TrainerRules.has_trainer(&"druid") and not TrainerRules.has_trainer(&"rogue")
			and not TrainerRules.has_trainer(&"monk"), "Druide, Schurke, Mönch ohne Lehrer")
	check_equal(TrainerRules.trainers_of(&"warrior"), [WARRIOR_TRAINER] as Array[StringName], "Lehrer der Krieger")
	check(Data.get_warnings().filter(func(w: DataError) -> bool: return w.file.begins_with("npc")).is_empty(),
			"keine Warnungen zu NPCs")


func test_dorf_und_pfaehle() -> void:
	var zone: Node = load("res://scenes/world/zones/dorf.tscn").instantiate()
	var points := {}
	for node in zone.find_children("*", "Marker3D", true, false):
		if node is NpcSpawnPoint:
			points[(node as NpcSpawnPoint).npc_id] = node
	check(points.has(MAGE_TRAINER) and points.has(WARRIOR_TRAINER), "Startdorf hat beide Lehrer")
	if points.has(MAGE_TRAINER) and points.has(WARRIOR_TRAINER):
		var mage: Node3D = points[MAGE_TRAINER]
		var warrior: Node3D = points[WARRIOR_TRAINER]
		check(mage.position.is_equal_approx(Vector3(-16, 0, 19)), "Magierlehrerin am ersten Lehrer-Pfahl")
		check(warrior.position.is_equal_approx(Vector3(-12, 0, 19)), "Kriegerlehrer am zweiten Lehrer-Pfahl")
		for marker: Node3D in [mage, warrior]:
			var forward := -marker.transform.basis.z
			var to_square := (Vector3.ZERO - marker.position).normalized()
			check(forward.dot(to_square) > 0.99, "%s blickt zum Dorfplatz" % marker.name)
	zone.free()
	var row := ClassTrainerRow.new()
	_root.add_child(row)
	var names: Array = []
	for child in row.get_children():
		names.append(String(child.name))
	check(not names.has("Lehrer_mage") and not names.has("Lehrer_warrior"), "keine Pfähle für Magier und Krieger")
	check(names.has("Lehrer_druid") and names.has("Lehrer_rogue") and names.has("Lehrer_monk"),
			"Pfähle der übrigen Klassen bleiben: %s" % [names])
	var druid := row.get_node_or_null(^"Lehrer_druid") as Node3D
	check(druid != null and is_equal_approx(druid.position.x, 8.0), "Druiden-Pfahl behält seinen Platz")
	row.free()


func test_datenpruefung() -> void:
	var npcs := [_row("npcs", 3, {"id": "lehrer", "begruessungen": ["Hallo"]})]
	var ok := DataSet.new()
	ok.tables["npcs"] = npcs
	ok.tables["npc_rollen"] = [_row("npc_rollen", 3,
			{"npc": "lehrer", "rolle": "lehrer", "parameter": "warrior", "text": "Nein, {name}."})]
	NpcDataCheck.check(ok)
	check(ok.errors.is_empty(), "gültiger Lehrer ohne Fehler: " + _texts(ok))
	check(ok.warnings.is_empty(), "ohne Warnungen")
	var no_param := DataSet.new()
	no_param.tables["npcs"] = npcs
	no_param.tables["npc_rollen"] = [_row("npc_rollen", 3, {"npc": "lehrer", "rolle": "lehrer", "parameter": "", "text": "x"})]
	NpcDataCheck.check(no_param)
	check_equal(no_param.errors.size(), 1, "Lehrer ohne Klasse ist ein Fehler")
	var unknown := DataSet.new()
	unknown.tables["npcs"] = npcs
	unknown.tables["npc_rollen"] = [_row("npc_rollen", 3, {"npc": "lehrer", "rolle": "lehrer", "parameter": "paladin", "text": "x"})]
	NpcDataCheck.check(unknown)
	check_equal(unknown.errors.size(), 1, "unbekannte Klasse ist ein Fehler")
	check(unknown.errors.size() == 1 and unknown.errors[0].column == "parameter", "Fehler in der Spalte parameter")
	var no_text := DataSet.new()
	no_text.tables["npcs"] = npcs
	no_text.tables["npc_rollen"] = [_row("npc_rollen", 3, {"npc": "lehrer", "rolle": "lehrer", "parameter": "mage", "text": ""})]
	NpcDataCheck.check(no_text)
	check(no_text.errors.is_empty(), "ohne Ablehnungstext kein Fehler")
	check_equal(no_text.warnings.size(), 1, "aber eine Warnung")
	var bad_placeholder := DataSet.new()
	bad_placeholder.tables["npcs"] = npcs
	bad_placeholder.tables["npc_rollen"] = [_row("npc_rollen", 3,
			{"npc": "lehrer", "rolle": "lehrer", "parameter": "mage", "text": "Nein, {volk}."})]
	NpcDataCheck.check(bad_placeholder)
	check_equal(bad_placeholder.errors.size(), 1, "unbekannter Platzhalter im Ablehnungstext")


# --- Regeln ------------------------------------------------------------------------

func test_kommende_faehigkeiten() -> void:
	var player := _player("1", &"warrior", 3, Vector3(2, 0, 0))
	var upcoming := TrainerRules.upcoming_abilities(player)
	var ids: Array = []
	for ability in upcoming:
		ids.append(String(ability.id))
	check_equal(ids, ["kampfschrei", "sturmangriff", "zerschmettern", "donnerknall", "letztes_gefecht"],
			"Stufe 3: Fähigkeiten ab Stufe 4, nach Stufe sortiert")
	for ability in upcoming:
		check(ability.required_level > 3 and not ability.dev_only, "%s noch nicht erlernt" % ability.id)
	player.get_stats().set_level_override(9)
	check(TrainerRules.upcoming_abilities(player).is_empty(), "Stufe 9: nichts mehr zu lernen")
	player.get_stats().set_level_override(1)
	player.get_abilities().learn_flags = PlayerAbilities.LEARN_ALL
	check(TrainerRules.upcoming_abilities(player).is_empty(), "„Alle erlernen“: nichts mehr zu lernen")
	player.get_abilities().learn_flags = 0
	var mage := _player("2", &"mage", 1, Vector3(4, 0, 0))
	for ability in TrainerRules.upcoming_abilities(mage):
		check(GameData.get_class_data(&"mage").abilities.has(ability), "%s ist eine Magierfähigkeit" % ability.id)
		check(not mage.get_talents().is_talent_ability(ability), "%s ohne Talentfähigkeiten" % ability.id)
	player.free()
	mage.free()


# --- Dialog ------------------------------------------------------------------------

func test_dialog_eigene_klasse() -> void:
	var parts := _world()
	var npc: Npc = parts[1]
	var player := _player("1", &"warrior", 3, Vector3(2, 0, 0))
	var hud := _hud(player)
	check_equal(npc.get_cursor(), &"trainer", "Mauszeiger trainer")
	player.get_interaction().request_interact(npc)
	var dialog := hud.get_npc_dialog()
	check(hud.is_window_open(&"npc_dialog"), "Dialog offen")
	check_equal(dialog.get_title_text(), "<Kriegerlehrer>", "Titel")
	check(npc.get_greetings().has(dialog.get_text().replace("Test1", "{name}").replace("Krieger", "{klasse}")),
			"Begrüßung aus npcs.csv: %s" % dialog.get_text())
	check_equal(dialog.get_button_texts(), PackedStringArray(["Was werde ich noch lernen?", "Auf Wiedersehen."]),
			"Stufe 3: keine Spezialisierungsoption")
	check(dialog.get_ability_entries().is_empty(), "Startseite ohne Icon-Zeilen")
	var learn: NpcOption = dialog.get_options()[0]
	check_equal(learn.icon_path, "res://assets/ui/icons/interface/dialog_train.png", "Symbol dialog_train")
	dialog.choose_text("Was werde ich noch lernen?")
	check_equal(dialog.get_page(), TRAINER_ROLE.PAGE_LEARN, "Seite „Was werde ich noch lernen?“")
	check_equal(dialog.get_text(), TRAINER_ROLE.TEXT_UPCOMING, "Einleitung")
	var entries := dialog.get_ability_entries()
	check_equal(entries.size(), 5, "fünf kommende Fähigkeiten")
	if entries.size() == 5:
		check_equal(entries[0].get_ability().id, &"kampfschrei", "erste: Kampfschrei (Stufe 4)")
		check(not entries[0].is_learned() and not entries[0].can_drag(), "nicht erlernt, nicht ziehbar")
		var info := entries[0].get_node("%InfoLabel") as Label
		check_equal(info.text, "Erfordert Stufe 4", "Stufe unter dem Namen")
		var tip := entries[0]._make_custom_tooltip("") as Control
		check(tip != null, "Tooltip wie im Zauberbuch")
		if tip != null:
			tip.free()
	check_equal(dialog.get_button_texts(), PackedStringArray(["Zurück", "Auf Wiedersehen."]), "Zurück")
	dialog.choose_text("Zurück")
	check_equal(dialog.get_page(), NpcConversation.START, "zurück zur Startseite")
	check(dialog.get_ability_entries().is_empty(), "Icon-Zeilen weg")
	# Nichts mehr zu lernen.
	player.get_stats().set_level_override(9)
	dialog.choose_text("Was werde ich noch lernen?")
	check_equal(dialog.get_text(), TRAINER_ROLE.TEXT_NOTHING, "Ihr beherrscht bereits alles")
	check(dialog.get_ability_entries().is_empty(), "keine Zeilen")
	hud.free()
	(parts[0] as Node).free()
	player.free()


func test_fremde_klasse_abgewiesen() -> void:
	var parts := _world()
	var npc: Npc = parts[1]
	var player := _player("1", &"mage", 12, Vector3(2, 0, 0))
	var hud := _hud(player)
	player.get_interaction().request_interact(npc)
	var dialog := hud.get_npc_dialog()
	check(hud.is_window_open(&"npc_dialog"), "Dialog offen")
	check_equal(dialog.get_text(),
			"Ich kann Euch nichts beibringen, Test1. Sucht einen Lehrer für Euer Handwerk als Magier.",
			"Ablehnung mit Name und Klasse")
	check_equal(dialog.get_button_texts(), PackedStringArray(["Auf Wiedersehen."]), "keine Lehrer-Optionen")
	check(not dialog.choose_text("Spezialisierung wählen"), "Spezialisierung nicht wählbar")
	check(not hud.is_window_open(&"talents"), "Talentfenster bleibt zu")
	# Bei der eigenen Lehrerin klappt es.
	player.global_position = Vector3(28, 0, 0)
	player.get_interaction().request_interact(parts[2])
	check_equal(dialog.get_button_texts(),
			PackedStringArray(["Was werde ich noch lernen?", "Spezialisierung wählen", "Auf Wiedersehen."]),
			"eigene Lehrerin: beide Optionen")
	hud.free()
	(parts[0] as Node).free()
	player.free()


func test_spezialisierung_am_lehrer() -> void:
	var parts := _world()
	var npc: Npc = parts[1]
	var player := _player("1", &"warrior", 12, Vector3(2, 0, 0))
	var hud := _hud(player)
	var talents := player.get_talents()
	var interaction := player.get_interaction()
	interaction.request_interact(npc)
	var dialog := hud.get_npc_dialog()
	check(dialog.get_button_texts().has("Spezialisierung wählen"), "ab Stufe 10: Spezialisierung wählen")
	dialog.choose_text("Spezialisierung wählen")
	check(hud.is_window_open(&"talents"), "öffnet das Talentfenster")
	check(hud.is_window_open(&"npc_dialog") and interaction.is_talking() and npc.is_talking_with(1),
			"Dialog und Gespräch bleiben offen")
	check_equal(talents.host_request("choose", "warrior_bollwerk"), "", "Wahl am Lehrer")
	dialog.show_page(NpcConversation.START)
	check(dialog.get_button_texts().has("Spezialisierung wechseln"), "mit Wahl: Spezialisierung wechseln")
	check_equal(talents.host_request("clear", null), "", "Wechseln am Lehrer")
	hud.free()
	(parts[0] as Node).free()
	player.free()


# --- Spielkonstante ------------------------------------------------------------------

func test_konstante_nur_beim_lehrer() -> void:
	var parts := _world()
	var warrior_trainer: Npc = parts[1]
	var mage_trainer: Npc = parts[2]
	var player := _player("1", &"warrior", 12, Vector3(2, 0, 0))
	var talents := player.get_talents()
	talents.host_load({})
	# Standard 0: überall.
	check(not TrainerRules.spec_only_at_trainer(&"warrior"), "Standard: Regel aus")
	check_equal(talents.host_request("choose", "warrior_bollwerk"), "", "Konstante 0: Wahl ohne Lehrer")
	check_equal(talents.host_request("clear", null), "", "Konstante 0: Wechseln ohne Lehrer")
	_set_constant(1.0)
	check(TrainerRules.spec_only_at_trainer(&"warrior"), "Konstante 1: Regel für Krieger")
	check(not TrainerRules.spec_only_at_trainer(&"druid"), "Druide ohne Lehrer: Regel gilt nicht")
	check_equal(talents.host_request("choose", "warrior_bollwerk"), ONLY, "ohne Gespräch abgelehnt")
	check_equal(talents.get_spec_id(), &"", "keine Wahl")
	# Gespräch mit dem eigenen Lehrer.
	player.get_interaction().request_interact(warrior_trainer)
	check(TrainerRules.host_is_at_trainer(player), "Host kennt das Gespräch")
	check_equal(talents.host_request("choose", "warrior_bollwerk"), "", "im Gespräch: Wahl")
	player.get_interaction().close_dialog()
	check(not TrainerRules.host_is_at_trainer(player), "Gespräch beendet")
	check_equal(talents.host_request("clear", null), ONLY, "Wechseln ohne Gespräch abgelehnt")
	check_equal(talents.get_spec_id(), &"warrior_bollwerk", "Wahl bleibt")
	check_equal(talents.host_request("reset", null), "", "Zurücksetzen bleibt überall möglich")
	player.get_stats().set_level_override(12)
	var tree_data := talents.get_tree_data()
	var first := tree_data.rows[0].talents[0]
	check_equal(talents.host_request("apply", {String(first.id): 1}), "", "Talentpunkte bleiben überall möglich")
	# Fremder Lehrer zählt nicht.
	player.global_position = Vector3(28, 0, 0)
	player.get_interaction().request_interact(mage_trainer)
	check(player.get_interaction().is_talking(), "spricht mit der Magierlehrerin")
	check_equal(talents.host_request("clear", null), ONLY, "fremder Lehrer zählt nicht")
	player.get_interaction().close_dialog()
	# Zu weit weg: Host beendet das Gespräch.
	player.global_position = Vector3(2, 0, 0)
	player.get_interaction().request_interact(warrior_trainer)
	player.global_position = Vector3(40, 0, 0)
	warrior_trainer._physics_process(0.016)
	check(not warrior_trainer.is_talking_with(1), "Host trägt den Spieler bei Entfernung aus")
	check_equal(talents.host_request("clear", null), ONLY, "Entfernung: abgelehnt")
	player.get_interaction().close_dialog()
	# Zweiter Spieler (wie ein Client, Peer 5).
	var other := _player("5", &"warrior", 12, Vector3(-2, 0, 0))
	other.get_talents().host_load({})
	check_equal(other.get_talents().host_request("choose", "warrior_berserker"), ONLY, "Peer 5 ohne Gespräch abgelehnt")
	warrior_trainer.host_begin_talk(other)
	check(TrainerRules.host_is_at_trainer(other), "Peer 5 im Gespräch (Npc.is_talking_with)")
	check(not TrainerRules.host_is_at_trainer(player), "Peer 1 nicht")
	check_equal(other.get_talents().host_request("choose", "warrior_berserker"), "", "Peer 5 wählt am Lehrer")
	warrior_trainer.host_end_talk(5)
	check_equal(other.get_talents().host_request("clear", null), ONLY, "Peer 5 nach dem Gespräch abgelehnt")
	_set_constant(0.0)
	other.free()
	(parts[0] as Node).free()
	player.free()


func test_talentfenster_folgt_dem_gespraech() -> void:
	var parts := _world()
	var npc: Npc = parts[1]
	var player := _player("1", &"warrior", 12, Vector3(2, 0, 0))
	player.get_talents().host_load({})
	var panel: TalentPanel = TALENT_PANEL_SCENE.instantiate()
	_root.add_child(panel)
	panel.setup(player)
	var choose: Button = panel.get_buttons()["choose"]
	check(not choose.disabled, "Konstante 0: Wählen ohne Lehrer möglich")
	check(not panel.get_status_text().contains(TrainerRules.HINT_ONLY_AT_TRAINER), "kein Hinweis")
	_set_constant(1.0)
	panel._refresh_state()
	check(choose.disabled, "Konstante 1: Wählen ohne Lehrer deaktiviert")
	check_equal(choose.tooltip_text, ONLY, "Tooltip „Nur beim Klassenlehrer.“")
	check(panel.get_status_text().contains(TrainerRules.HINT_ONLY_AT_TRAINER), "Hinweis als zweites Signal")
	var errors: Array = []
	panel.error.connect(func(text: String) -> void: errors.append(text))
	panel.press_choose()
	check(not errors.is_empty() and errors[-1] == ONLY, "Klick nennt den Grund")
	player.get_interaction().request_interact(npc)
	check(not choose.disabled, "Gespräch mit dem Lehrer: Wählen möglich")
	check(not panel.get_status_text().contains(TrainerRules.HINT_ONLY_AT_TRAINER), "Hinweis weg")
	panel.press_choose()
	check(player.get_talents().has_spec(), "Wahl im Talentfenster am Lehrer")
	var switch: Button = panel.get_buttons()["switch"]
	check(not switch.disabled, "Wechseln am Lehrer möglich")
	player.get_interaction().close_dialog()
	check(switch.disabled and switch.tooltip_text == ONLY, "nach dem Gespräch: Wechseln deaktiviert mit Tooltip")
	check(not panel.get_buttons()["apply"].visible or not panel.get_buttons()["apply"].tooltip_text.contains(ONLY),
			"Übernehmen ohne Lehrer-Hinweis")
	_set_constant(0.0)
	panel._refresh_state()
	check(not switch.disabled, "Konstante 0: Wechseln überall")
	panel.free()
	(parts[0] as Node).free()
	player.free()
