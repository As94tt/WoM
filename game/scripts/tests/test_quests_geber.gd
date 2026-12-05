extends TestSuite
## Tests für Questgeber (Ticket #120, Quests Teil 1b), ohne Netzwerk (die
## eigene Instanz ist der Host; Peer 1 ist die eigene Figur). Kein Zufall
## (Begrüßungen mit festem Seed). Läuft mit --tests=quests.
## - Rolle „questgeber“ registriert, Datenzeilen (Alma, Schmied), Abgabe der
##   Zähne beim Schmied, Datenprüfung ohne Fehler
## - Zeichen über dem Kopf je Status (verfügbar, in Arbeit, abgebbar) und
##   Vorrang (abgebbar > verfügbar > in Arbeit), Sammelziel folgt dem
##   Inventar, gesperrte Quests (Stufe, Vorgänger) ohne Zeichen, ohne
##   bestätigten Stand kein Zeichen; Anzeige NpcMarker mit Theme-Farben
## - Optionen je Status auf der Startseite (gesperrt und abgeschlossen: keine)
## - Annehmen, In-Arbeit-Seite, Abgabe mit Auswahlbelohnung über den Dialog an
##   einem echten Npc; volles Inventar scheitert ohne Verlust
## - Geber ungleich Abgabe-NPC (Zähne fürs Dorf beim Schmied)

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const DIALOG_SCENE := preload("res://scenes/ui/hud/npc_dialog.tscn")
const ALMA := &"dorfbewohnerin"
const SMITH := &"schmied"
const KILL_QUEST := &"wolfsplage"
const COLLECT_QUEST := &"zaehne_fuers_dorf"
const FAMILY_QUEST := &"spuren_im_gras"
const FILLER := &"zahn_zerbrochen"

const MARKER_ROLE_SOURCE := """extends NpcRole
var marker := &""

func get_marker(_player: Unit) -> StringName:
	return marker
"""

var _root: Node3D = null


func before_all() -> void:
	_root = Node3D.new()
	_root.name = "QuestGiverTest"
	tree.root.add_child(_root)


func after_all() -> void:
	if _root != null:
		_root.free()


func _player(peer_name: String, at: Vector3, level := 1, quests: Dictionary = {}) -> PlayerCharacter:
	var player: PlayerCharacter = PLAYER_SCENE.instantiate()
	player.name = peer_name
	player.display_name = "Test" + peer_name
	player.race_id = &"human"
	player.class_id = &"warrior"
	var c := CharacterData.new()
	c.character_name = player.display_name
	c.race_id = &"human"
	c.class_id = &"warrior"
	c.level = level
	c.quests = quests
	player.setup_from_info(NetPlayerInfo.from_character(int(peer_name), c))
	player.position = at
	_root.add_child(player)
	player.get_quests().attach_inventory(Inventory.new())
	return player


## Einheiten mit Alma (bei 0, 0, -2) und dem Schmied (bei 4, 0, -2). Gibt
## [units, alma, schmied] zurück.
func _npcs() -> Array:
	var units := Node3D.new()
	units.name = "Units"
	_root.add_child(units)
	var manager := NpcSpawnManager.new()
	units.add_child(manager)
	manager.setup(units)
	var alma := manager.spawn(ALMA, Transform3D(Basis.IDENTITY, Vector3(0, 0, -2)))
	var smith := manager.spawn(SMITH, Transform3D(Basis.IDENTITY, Vector3(4, 0, -2)))
	return [units, alma, smith]


func _dialog(npc: Npc, player: PlayerCharacter) -> NpcDialog:
	var dialog: NpcDialog = DIALOG_SCENE.instantiate()
	_root.add_child(dialog)
	var rng := RandomNumberGenerator.new()
	rng.seed = 120
	dialog.set_rng(rng)
	dialog.show_npc(npc, player)
	return dialog


## Optionen der Startseite ohne Gesprächsoptionen und „Auf Wiedersehen.“.
func _quest_options(npc: Npc, player: PlayerCharacter) -> PackedStringArray:
	var result: PackedStringArray = []
	for role in npc.get_roles():
		if role.role_id != &"questgeber":
			continue
		for option in role.get_options(player, NpcConversation.START):
			result.append(option.text)
	return result


func _fill(inventory: Inventory) -> void:
	var stack := ItemInfo.stack_size(FILLER)
	while inventory.get_free_slots() > 0:
		inventory.add_item(FILLER, stack)


# --- Rolle und Daten ---------------------------------------------------------------

func test_rolle_und_daten() -> void:
	check(NpcRoles.has_role(&"questgeber"), "Rolle „questgeber“ registriert")
	var alma_roles := Data.npc_rollen(ALMA)
	check_equal(str(alma_roles[0].get_value("rolle", "")), "einfach", "Alma: Hauptrolle bleibt „einfach“")
	check_equal(str(alma_roles[1].get_value("rolle", "")), "questgeber", "Alma: zweite Rolle „questgeber“")
	var smith := Data.npc(SMITH)
	check(smith != null, "Schmied in npcs.csv")
	check_equal(str(smith.get_value("titel", "")), "Schmied", "Titel „Schmied“")
	var smith_roles := Data.npc_rollen(SMITH)
	check_equal(smith_roles.size(), 1, "Schmied: eine Rolle")
	check_equal(str(smith_roles[0].get_value("rolle", "")), "questgeber", "Schmied: „questgeber“")
	check_equal(str(Data.quest(COLLECT_QUEST).get_value("abgabe", "")), "schmied", "Zähne: Abgabe beim Schmied")
	var smith_quests: PackedStringArray = []
	for row: TableRow in Data.quests_von_geber(SMITH):
		smith_quests.append(row.id())
	check_equal(smith_quests, PackedStringArray(["felle_fuer_den_schmied"]),
			"Schmied vergibt nur die Folgequest der Testkette (#103)")
	var errors: PackedStringArray = []
	for e in Data.get_errors():
		errors.append(e.to_text())
	check(errors.is_empty(), "Datenprüfung ohne Fehler: %s" % "\n".join(errors))
	# Die Rollen-Prüfung greift: ein Geber ohne Rolle wäre ein Fehler.
	var parts := _npcs()
	var npc: Npc = parts[1]
	check_equal(npc.get_main_role().role_id, &"einfach", "Hauptrolle des echten NPCs")
	check_equal(npc.get_cursor(), &"talk", "Zeiger „Sprechen“")
	check_equal(npc.get_roles()[1].get_npc(), npc, "Rolle kennt ihren NPC")
	var smith_npc: Npc = parts[2]
	check_equal(smith_npc.get_unit_title(), "<Schmied>", "Plakette „<Schmied>“")
	check(DorfCheck.has_smith(), "Spawnpunkt „Schmied“ im Dorf, Platzhalter-Pfahl entfernt")
	(parts[0] as Node).free()


## Prüft die Szene des Startdorfs (Schmied statt Platzhalter-Pfahl).
class DorfCheck:
	static func has_smith() -> bool:
		var scene: PackedScene = load("res://scenes/world/zones/dorf.tscn")
		var dorf := scene.instantiate()
		var point := dorf.get_node_or_null(^"Npcs/Schmied")
		var ok: bool = point != null and StringName(str(point.get("npc_id"))) == &"schmied" \
				and point.position.is_equal_approx(Vector3(0, 0, -20)) \
				and dorf.get_node_or_null(^"Placeholders/QuestGiver") == null
		dorf.free()
		return ok


# --- Zeichen über dem Kopf ------------------------------------------------------

func test_zeichen_je_status() -> void:
	# Kräuter für Alma (#125) gilt als erledigt, damit nur die bisherigen
	# Quests das Zeichen bestimmen.
	var player := _player("1", Vector3(2, 0, 0), 1, {"aktiv": {}, "abgeschlossen": ["kraeuter_fuer_alma"]})
	var parts := _npcs()
	var alma: Npc = parts[1]
	var smith: Npc = parts[2]
	var quests := player.get_quests()
	var inventory := quests.get_inventory()
	var label := alma.get_marker_label()
	var smith_label := smith.get_marker_label()
	label.set_player(player)
	smith_label.set_player(player)
	check_equal(alma.get_marker(player), NpcRole.MARKER_AVAILABLE, "Alma: „!“ (verfügbar)")
	check_equal(smith.get_marker(player), NpcRole.MARKER_NONE, "Schmied ohne Zeichen")
	check_equal(label.text, "!", "Anzeige „!“")
	check(label.visible and not smith_label.visible, "nur Alma zeigt ein Zeichen")
	check_equal(label.modulate, ThemeDB.get_project_theme().get_color(&"quest_available", &"UnitColors"),
			"Farbe aus dem Theme")
	# Wolfsplage angenommen: Zähne sind noch verfügbar, „!“ geht vor „in Arbeit“.
	quests.request_dev("accept", String(KILL_QUEST))
	check_equal(alma.get_marker(player), NpcRole.MARKER_AVAILABLE, "verfügbar geht vor in Arbeit")
	quests.request_dev("accept", String(COLLECT_QUEST))
	check_equal(alma.get_marker(player), NpcRole.MARKER_PROGRESS, "Alma: graues „?“ (Wolfsplage in Arbeit)")
	check_equal(label.get_marker(), NpcRole.MARKER_PROGRESS, "Anzeige folgt quests_changed")
	check_equal(label.text, "?", "Anzeige „?“")
	check(label.scale.x < 1.0, "in Arbeit kleiner (zweites Signal neben der Farbe)")
	check_equal(label.modulate, UnitColors.quest_marker_color(NpcRole.MARKER_PROGRESS), "gedämpfte Farbe")
	check_equal(smith.get_marker(player), NpcRole.MARKER_PROGRESS, "Schmied: graues „?“ (Zähne)")
	# Sammelziel folgt dem Inventar.
	inventory.add_item(&"wolfszahn", 4)
	check_equal(smith.get_marker(player), NpcRole.MARKER_COMPLETE, "4 Zähne: Schmied helles „?“")
	check_equal(smith_label.get_marker(), NpcRole.MARKER_COMPLETE, "Anzeige beim Inventarfortschritt")
	check_equal(smith_label.scale.x, 1.0, "abgebbar in voller Größe")
	check_equal(alma.get_marker(player), NpcRole.MARKER_PROGRESS, "Alma zeigt die Zähne nicht")
	inventory.remove_item(&"wolfszahn", 1)
	check_equal(smith_label.get_marker(), NpcRole.MARKER_PROGRESS, "unter 4 Zähnen wieder grau")
	# Wolfsplage erfüllt: helles „?“ bei Alma.
	quests.request_dev("fill", String(KILL_QUEST))
	check_equal(label.get_marker(), NpcRole.MARKER_COMPLETE, "6/6: Alma helles „?“")
	quests.request_dev("turn_in", String(KILL_QUEST))
	check(quests.is_done(KILL_QUEST), "abgegeben")
	check_equal(label.get_marker(), NpcRole.MARKER_NONE, "Stufe 1: Folgequest gesperrt, kein Zeichen")
	player.get_experience().request_dev("set_level", 2)
	check_equal(player.level, 2, "Stufe 2")
	check_equal(label.get_marker(), NpcRole.MARKER_AVAILABLE, "Stufenaufstieg: „!“ für Spuren im Gras")
	# Vorrang über alle Rollen: abgebbar > verfügbar > in Arbeit.
	var script := GDScript.new()
	script.source_code = MARKER_ROLE_SOURCE
	check_equal(script.reload(), OK, "Test-Rolle übersetzt")
	var extra := script.new() as NpcRole
	alma.get_roles().append(extra)
	extra.set("marker", NpcRole.MARKER_PROGRESS)
	check_equal(alma.get_marker(player), NpcRole.MARKER_AVAILABLE, "verfügbar vor in Arbeit")
	extra.set("marker", NpcRole.MARKER_COMPLETE)
	check_equal(alma.get_marker(player), NpcRole.MARKER_COMPLETE, "abgebbar vor verfügbar")
	alma.get_roles().erase(extra)
	# Ohne bestätigten Stand (Beitritt) weder Zeichen noch Optionen.
	quests._confirmed = false
	check_equal(alma.get_marker(player), NpcRole.MARKER_NONE, "unbestätigt: kein Zeichen")
	check(_quest_options(alma, player).is_empty(), "unbestätigt: keine Questoptionen")
	quests._confirmed = true
	(parts[0] as Node).free()
	player.free()


func test_zeichen_sucht_eigene_figur() -> void:
	var parts := _npcs()
	var alma: Npc = parts[1]
	var label := alma.get_marker_label()
	check(not label.visible, "ohne eigene Figur kein Zeichen")
	var player := _player("1", Vector3(2, 0, 0))
	label._process(1.0)
	check_equal(label.get_marker(), NpcRole.MARKER_AVAILABLE, "Figur später erzeugt: Marker findet sie")
	player.free()
	check(not label.visible, "Figur weg: Zeichen weg")
	(parts[0] as Node).free()


func test_gesperrte_quests() -> void:
	# Stufe 3, Vorgänger fehlt: Spuren im Gras weder angeboten noch markiert.
	var player := _player("1", Vector3(2, 0, 0), 3, {"aktiv": {}, "abgeschlossen": ["zaehne_fuers_dorf", "kraeuter_fuer_alma"]})
	var parts := _npcs()
	var alma: Npc = parts[1]
	check_equal(_quest_options(alma, player), PackedStringArray(["Neue Quest: Wolfsplage"]),
			"nur Wolfsplage (Zähne abgeschlossen, Spuren ohne Vorgänger)")
	player.free()
	# Stufe 1, Vorgänger erledigt: Mindeststufe fehlt.
	player = _player("1", Vector3(2, 0, 0), 1, {"aktiv": {}, "abgeschlossen": ["wolfsplage", "zaehne_fuers_dorf", "kraeuter_fuer_alma"]})
	check(_quest_options(alma, player).is_empty(), "unter der Mindeststufe: nichts")
	check_equal(alma.get_marker(player), NpcRole.MARKER_NONE, "und kein Zeichen")
	player.free()
	# Stufe 2 und Vorgänger: angeboten.
	player = _player("1", Vector3(2, 0, 0), 2, {"aktiv": {}, "abgeschlossen": ["wolfsplage", "zaehne_fuers_dorf", "kraeuter_fuer_alma"]})
	check_equal(_quest_options(alma, player), PackedStringArray(["Neue Quest: Spuren im Gras"]), "jetzt angeboten")
	player.free()
	# Alles abgeschlossen: weder Optionen noch Zeichen, auch beim Schmied.
	player = _player("1", Vector3(2, 0, 0), 2, {"aktiv": {},
			"abgeschlossen": ["wolfsplage", "zaehne_fuers_dorf", "spuren_im_gras", "felle_fuer_den_schmied",
			"kraeuter_fuer_alma"]})
	check(_quest_options(alma, player).is_empty() and _quest_options(parts[2], player).is_empty(),
			"abgeschlossen: keine Optionen")
	check_equal(alma.get_marker(player), NpcRole.MARKER_NONE, "abgeschlossen: kein Zeichen")
	player.free()
	(parts[0] as Node).free()


# --- Dialog ----------------------------------------------------------------------

func test_dialog_annehmen_und_abgeben() -> void:
	var player := _player("1", Vector3(1.5, 0, -2))
	var parts := _npcs()
	var alma: Npc = parts[1]
	var quests := player.get_quests()
	var inventory := quests.get_inventory()
	var failures: PackedStringArray = []
	quests.request_failed.connect(func(message: String) -> void: failures.append(message))
	var interaction := player.get_interaction()
	check_equal(interaction.request_interact(alma), "", "angesprochen")
	check(alma.is_talking_with(1), "Host weiß vom Gespräch")
	var dialog := _dialog(alma, player)
	var closes := [0]
	dialog.close_requested.connect(func() -> void: closes[0] += 1)
	check_equal(dialog.get_button_texts(), PackedStringArray(["Was gibt es Neues im Dorf?",
			"Erzählt mir von Eurem Dorf.", "Neue Quest: Wolfsplage", "Neue Quest: Zähne fürs Dorf",
			"Neue Quest: Kräuter für Alma", "Auf Wiedersehen."]), "Startseite: Gespräch, dann Quests in Tabellenreihenfolge")
	# Questseite.
	check(dialog.choose_text("Neue Quest: Wolfsplage"), "Questseite geöffnet")
	var text := dialog.get_text()
	check(text.begins_with("Wolfsplage\n\n"), "Titel oben: %s" % text)
	check(text.contains("frecher, Test1."), "Text mit {name}: %s" % text)
	check(text.contains("Ziele:\n– Junge Wölfe: 0/6"), "Ziele")
	check(text.contains("Belohnung:\n– 250 Erfahrung\n– %s\n– Hartes Brot ×5" % ItemInfo.money_text(150)),
			"Erfahrung, Geld, Gegenstände: %s" % text)
	check(text.contains("Eine Belohnung zur Wahl: Leinenschuhe, %s, %s" % [ItemInfo.display_name(&"wildleder_schuhe"),
			ItemInfo.display_name(&"eisen_schuhe")]), "Auswahlbelohnung")
	check_equal(dialog.get_button_texts(), PackedStringArray(["Annehmen", "Zurück", "Auf Wiedersehen."]),
			"Annehmen und Zurück")
	check(dialog.choose_text("Zurück"), "zurück")
	check_equal(dialog.get_page(), NpcConversation.START, "wieder auf der Startseite")
	dialog.choose_text("Neue Quest: Wolfsplage")
	check(dialog.choose_text("Annehmen"), "angenommen")
	check(quests.is_active(KILL_QUEST), "Quest aktiv (Wunsch an den Host)")
	check_equal(closes[0], 1, "Dialog schließt sich")
	check(failures.is_empty(), "keine Meldung: %s" % ", ".join(failures))
	# In Arbeit.
	dialog.show_npc(alma, player)
	check_equal(_quest_options(alma, player), PackedStringArray(["In Arbeit: Wolfsplage",
			"Neue Quest: Zähne fürs Dorf", "Neue Quest: Kräuter für Alma"]), "In Arbeit und weitere Quest")
	check(dialog.choose_text("In Arbeit: Wolfsplage"), "In-Arbeit-Seite")
	check_equal(dialog.get_text(), "Wolfsplage\n\nSind die Wölfe schon zurückgedrängt?\n\nZiele:\n– Junge Wölfe: 0/6",
			"Fortschrittstext und Ziele")
	check_equal(dialog.get_button_texts(), PackedStringArray(["Zurück", "Auf Wiedersehen."]), "nur Zurück")
	# Abgabe mit Auswahl, erst mit vollem Inventar.
	quests.request_dev("fill", String(KILL_QUEST))
	dialog.show_npc(alma, player)
	check(dialog.choose_text("Abgabe: Wolfsplage"), "Abgabeseite")
	check(dialog.get_text().contains("Das Dorf schläft heute ruhiger."), "Abschlusstext")
	check(dialog.get_text().contains("Belohnung:"), "Belohnungen auf der Abgabeseite")
	check_equal(dialog.get_button_texts(), PackedStringArray(["Wählen: Leinenschuhe",
			"Wählen: %s" % ItemInfo.display_name(&"wildleder_schuhe"),
			"Wählen: %s" % ItemInfo.display_name(&"eisen_schuhe"), "Zurück", "Auf Wiedersehen."]),
			"je Gegenstand „Wählen“ statt „Quest abschließen“")
	_fill(inventory)
	var snapshot := inventory.to_save()
	check(dialog.choose_text("Wählen: %s" % ItemInfo.display_name(&"eisen_schuhe")), "gewählt")
	check(quests.is_active(KILL_QUEST), "Inventar voll: Quest bleibt aktiv")
	check(failures.has(Inventory.MSG_FULL), "„Inventar ist voll.“")
	check_equal(inventory.to_save(), snapshot, "nichts verloren")
	check_equal(alma.get_marker(player), NpcRole.MARKER_COMPLETE, "Zeichen bleibt abgebbar")
	inventory.clear()
	dialog.show_npc(alma, player)
	dialog.choose_text("Abgabe: Wolfsplage")
	check(dialog.choose_text("Wählen: %s" % ItemInfo.display_name(&"eisen_schuhe")), "noch einmal gewählt")
	check(quests.is_done(KILL_QUEST), "abgeschlossen")
	check_equal(inventory.count_item(&"eisen_schuhe"), 1, "gewählter Schuh")
	check_equal(inventory.count_item(&"leinen_schuhe"), 0, "andere Schuhe nicht")
	check_equal(inventory.count_item(&"brot_hart"), 5, "Brot")
	check_equal(inventory.money, 150, "Geld")
	dialog.show_npc(alma, player)
	check_equal(_quest_options(alma, player), PackedStringArray(["Neue Quest: Zähne fürs Dorf",
			"Neue Quest: Kräuter für Alma"]), "abgeschlossene Quest erscheint nicht mehr")
	dialog.free()
	(parts[0] as Node).free()
	player.free()


func test_geber_ungleich_abgabe() -> void:
	var player := _player("1", Vector3(2, 0, -2))
	var parts := _npcs()
	var alma: Npc = parts[1]
	var smith: Npc = parts[2]
	var quests := player.get_quests()
	var inventory := quests.get_inventory()
	var interaction := player.get_interaction()
	interaction.request_interact(alma)
	var dialog := _dialog(alma, player)
	dialog.choose_text("Neue Quest: Zähne fürs Dorf")
	check(dialog.get_text().contains("Bringt ihm vier Stück, Krieger."), "Text mit {klasse}: %s" % dialog.get_text())
	check(dialog.get_text().contains("Ziele:\n– Wolfszahn: 0/4"), "Sammelziel aus dem Inventar")
	check(dialog.get_text().contains("– %s
" % ItemInfo.display_name(&"umhang_wolle"))
			or dialog.get_text().ends_with("– " + ItemInfo.display_name(&"umhang_wolle")), "Gegenstand ohne Anzahl")
	dialog.choose_text("Annehmen")
	check(quests.is_active(COLLECT_QUEST), "bei Alma angenommen")
	check(not _quest_options(alma, player).has("In Arbeit: Zähne fürs Dorf"), "Alma zeigt die Zähne nicht mehr")
	check_equal(_quest_options(smith, player), PackedStringArray(["In Arbeit: Zähne fürs Dorf"]), "Schmied: In Arbeit")
	inventory.add_item(&"wolfszahn", 5)
	check_equal(_quest_options(smith, player), PackedStringArray(["Abgabe: Zähne fürs Dorf"]), "Schmied: Abgabe")
	check(not _quest_options(alma, player).has("Abgabe: Zähne fürs Dorf"), "nicht bei Alma")
	# Der Host lehnt die Abgabe bei Alma ab, auch im Gespräch.
	check_equal(quests.host_turn_in(COLLECT_QUEST, alma.get_path(), &""), "Diese Quest gibt es hier nicht.",
			"Abgabe bei Alma abgelehnt")
	interaction.close_dialog()
	interaction.request_interact(smith)
	check(smith.is_talking_with(1), "im Gespräch mit dem Schmied")
	dialog.show_npc(smith, player)
	check_equal(dialog.get_title_text(), "<Schmied>", "Titel des Schmieds")
	dialog.choose_text("Abgabe: Zähne fürs Dorf")
	check(dialog.get_text().contains("Daraus wird eine feine Kette. Danke, Test1."), "Abschlusstext des Schmieds")
	check_equal(dialog.get_button_texts(), PackedStringArray(["Quest abschließen", "Zurück", "Auf Wiedersehen."]),
			"ohne Auswahl: „Quest abschließen“")
	check(dialog.choose_text("Quest abschließen"), "abgeschlossen gewählt")
	check(quests.is_done(COLLECT_QUEST), "beim Schmied abgegeben")
	check_equal(inventory.count_item(&"wolfszahn"), 1, "vier Zähne weg")
	check_equal(inventory.count_item(&"umhang_wolle"), 1, "Belohnung")
	check_equal(smith.get_marker(player), NpcRole.MARKER_AVAILABLE,
			"Schmied danach mit „!“: Folgequest Felle für den Schmied (#103)")
	check_equal(_quest_options(smith, player), PackedStringArray(["Neue Quest: Felle für den Schmied"]),
			"Folgequest beim Schmied angeboten")
	dialog.free()
	(parts[0] as Node).free()
	player.free()


func test_theme_farben() -> void:
	var theme := ThemeDB.get_project_theme()
	for marker: StringName in [NpcRole.MARKER_AVAILABLE, NpcRole.MARKER_COMPLETE, NpcRole.MARKER_PROGRESS]:
		var key: StringName = UnitColors.QUEST_MARKER_KEYS[marker]
		check(theme.has_color(key, &"UnitColors"), "Theme hat UnitColors/%s" % key)
		check_equal(UnitColors.quest_marker_color(marker), theme.get_color(key, &"UnitColors"), "Farbe %s aus dem Theme" % key)
	var bright := UnitColors.quest_marker_color(NpcRole.MARKER_COMPLETE)
	var dim := UnitColors.quest_marker_color(NpcRole.MARKER_PROGRESS)
	check(bright.get_luminance() > dim.get_luminance(), "in Arbeit dunkler als abgebbar (Helligkeit)")
