extends TestSuite
## Tests für Questlog und Zielverfolgung (Ticket #121, Quests Teil 1c), ohne
## Netzwerk (die eigene Instanz ist der Host; Peer 1 ist die eigene Figur).
## Kein Zufall. Aufruf: godot --headless --path game -- --tests=quest_log
## - Questlog: zwei aktive Quests in Annahmereihenfolge, Details (Text mit
##   Platzhaltern, Ziele, Belohnung wie im Questgeber-Dialog), Auswahl bleibt
##   bei Fortschritt, Sammelziel folgt dem Inventar, leer mit Hinweis
## - Abbrechen: ohne Rückfrage-Handler und mit „Abbrechen“ im Dialog ändert
##   sich nichts; nach Bestätigung ist die Quest weg und neu annehmbar
## - Zielverfolgung: Titel und Zielzeilen, unsichtbar ohne Quest, höchstens
##   MAX_QUESTS (die zuletzt angenommenen) und „+N weitere im Questlog (L)“
## - HUD: Taste L öffnet und schließt, Esc schließt, Menüleisten-Button mit
##   Tooltip „Questlog (L)“, Questlog und Talente schließen einander

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const HUD_SCENE := preload("res://scenes/ui/hud.tscn")
const LOG_SCENE := preload("res://scenes/ui/hud/quest_log.tscn")
const TRACKER_SCENE := preload("res://scenes/ui/hud/quest_tracker.tscn")
const KILL_QUEST := &"wolfsplage"
const COLLECT_QUEST := &"zaehne_fuers_dorf"

var _root: Node = null


func before_all() -> void:
	_root = Node.new()
	_root.name = "QuestLogTest"
	tree.root.add_child(_root)


func after_all() -> void:
	if _root != null:
		_root.free()


## Eigene Figur (Peer 1) mit mitgebrachten Quests und eigenem Inventar.
func _player(active: Array = []) -> PlayerCharacter:
	var player: PlayerCharacter = PLAYER_SCENE.instantiate()
	player.name = "1"
	player.display_name = "Testheld"
	player.race_id = &"human"
	player.class_id = &"warrior"
	var c := CharacterData.new()
	c.character_name = player.display_name
	c.race_id = &"human"
	c.class_id = &"warrior"
	var state := QuestRules.empty_state()
	for quest_id: StringName in active:
		state[QuestRules.ACTIVE][String(quest_id)] = [0]
	c.quests = state
	player.setup_from_info(NetPlayerInfo.from_character(1, c))
	_root.add_child(player)
	player.get_quests().attach_inventory(Inventory.new())
	return player


func _quest_log(player: PlayerCharacter) -> QuestLog:
	var quest_log: QuestLog = LOG_SCENE.instantiate()
	_root.add_child(quest_log)
	quest_log.setup(player.get_quests(), player)
	return quest_log


func _tracker(player: PlayerCharacter) -> QuestTracker:
	var tracker: QuestTracker = TRACKER_SCENE.instantiate()
	_root.add_child(tracker)
	tracker.setup(player.get_quests())
	return tracker


func _key_event(action: StringName) -> InputEventKey:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			var key := (event as InputEventKey).duplicate() as InputEventKey
			key.pressed = true
			return key
	return null


# --- Questlog ----------------------------------------------------------------------

func test_liste_und_details() -> void:
	var player := _player([KILL_QUEST, COLLECT_QUEST])
	var quests := player.get_quests()
	check(quests.is_confirmed(), "Stand bestätigt (eigene Instanz ist Host)")
	var quest_log := _quest_log(player)
	check_equal(quest_log.get_list_texts(), PackedStringArray(["Wolfsplage (gewählt)", "Zähne fürs Dorf"]),
			"Zwei aktive Quests in Annahmereihenfolge, die erste gewählt")
	check_equal(quest_log.get_selected_id(), KILL_QUEST, "Anfangs die erste gewählt")
	var detail := quest_log.get_detail_text()
	check(detail.begins_with("Wolfsplage\n\n"), "Name oben: %s" % detail)
	check(detail.contains("frecher, Testheld."), "Platzhalter {name} ersetzt")
	check(detail.contains("Ziele:\n– Junge Wölfe: 0/6"), "Ziele mit Fortschritt")
	check(detail.contains(QuestRules.rewards_text(KILL_QUEST)), "Belohnung wie im Dialog")
	check(detail.contains("– 250 Erfahrung") and detail.contains("Eine Belohnung zur Wahl: "),
			"Erfahrung und Auswahlbelohnung")
	check_equal(quest_log.get_count_text(), "Quests: 2 / %d" % QuestRules.max_active(), "Zähler")
	check(not quest_log.get_abandon_button().disabled, "„Quest abbrechen“ möglich")
	check(not quest_log.is_empty_shown(), "kein Leer-Hinweis")
	# Zweite Quest wählen: Platzhalter {klasse}, Sammelziel.
	quest_log.select(COLLECT_QUEST)
	check_equal(quest_log.get_list_texts(), PackedStringArray(["Wolfsplage", "Zähne fürs Dorf (gewählt)"]),
			"Auswahl wechselt")
	check(quest_log.get_detail_text().contains("Stück, Krieger."), "Platzhalter {klasse} ersetzt")
	check_equal(quest_log.get_goals_text(), "Ziele:\n– Wolfszahn: 0/4", "Sammelziel")
	quest_log.free()
	player.free()


func test_gleicher_text_wie_im_dialog() -> void:
	var lines := PackedStringArray(["Junge Wölfe: 3/6", "Wolfszahn: 4/4 (erfüllt)"])
	check_equal(QuestRules.goals_text(lines), "Ziele:\n– Junge Wölfe: 3/6\n– Wolfszahn: 4/4 (erfüllt)", "Zieltext")
	check_equal(QuestRules.goals_text(PackedStringArray()), "", "ohne Ziele leer")
	var rewards := QuestRules.rewards_text(COLLECT_QUEST)
	check(rewards.begins_with("Belohnung:\n– 200 Erfahrung\n– "), "Belohnungstext: %s" % rewards)
	check(rewards.contains("– " + ItemInfo.display_name(&"umhang_wolle")), "fester Gegenstand")
	# Der Questgeber nutzt denselben Text.
	var player := _player([KILL_QUEST])
	var role_row: TableRow = null
	for row in Data.npc_rollen(&"dorfbewohnerin"):
		if str(row.get_value("rolle", "")) == "questgeber":
			role_row = row
	var role := NpcRoles.create(role_row) if role_row != null else null
	check(role != null, "Rolle „questgeber“ bei Alma")
	if role != null:
		var page := role.get_page_text(player, &"quest_arbeit:wolfsplage")
		check(page.contains(QuestRules.goals_text(player.get_quests().get_goal_lines(KILL_QUEST))),
				"In-Arbeit-Seite mit gleichem Zieltext: %s" % page)
		page = role.get_page_text(player, &"quest_abgabe:wolfsplage")
		check(page.ends_with(QuestRules.rewards_text(KILL_QUEST)), "Abgabeseite mit gleichem Belohnungstext")
	player.free()


func test_auswahl_bleibt_bei_fortschritt() -> void:
	var player := _player([KILL_QUEST, COLLECT_QUEST])
	var quests := player.get_quests()
	var quest_log := _quest_log(player)
	quest_log.select(COLLECT_QUEST)
	check(quests.host_add_kill(&"wolf_jung", &"tier"), "Kill zählt")
	check_equal(quest_log.get_selected_id(), COLLECT_QUEST, "Auswahl bleibt bei Fortschritt")
	quest_log.select(KILL_QUEST)
	check(quest_log.get_goals_text().contains("Junge Wölfe: 1/6"), "Fortschritt im Questlog: %s" % quest_log.get_goals_text())
	quests.request_dev("fill", String(KILL_QUEST))
	check(quest_log.get_goals_text().contains("Junge Wölfe: 6/6 (erfüllt)"), "erfüllt als Text")
	quest_log.free()
	player.free()


func test_sammelziel_folgt_dem_inventar() -> void:
	var player := _player([COLLECT_QUEST])
	var quests := player.get_quests()
	var quest_log := _quest_log(player)
	var tracker := _tracker(player)
	quests.get_inventory().add_item(&"wolfszahn", 2)
	check_equal(quest_log.get_goals_text(), "Ziele:\n– Wolfszahn: 2/4", "Questlog folgt dem Inventar")
	check(tracker.get_lines().has("Wolfszahn: 2/4"), "Zielverfolgung folgt dem Inventar")
	quests.get_inventory().add_item(&"wolfszahn", 2)
	check(tracker.get_lines().has("Wolfszahn: 4/4 (erfüllt)"), "erfüllt in der Zielverfolgung")
	quests.get_inventory().remove_item(&"wolfszahn", 1)
	check(tracker.get_lines().has("Wolfszahn: 3/4"), "weggeworfen: zählt zurück")
	quest_log.free()
	tracker.free()
	player.free()


func test_leer() -> void:
	var player := _player()
	var quest_log := _quest_log(player)
	check(quest_log.is_empty_shown(), "„Keine aktiven Quests.“")
	check(quest_log.get_list_texts().is_empty(), "Liste leer")
	check(quest_log.get_abandon_button().disabled, "Abbrechen deaktiviert")
	check_equal(quest_log.get_detail_text(), "", "keine Details")
	check_equal(quest_log.get_count_text(), "Quests: 0 / %d" % QuestRules.max_active(), "Zähler 0")
	var asked: Array = []
	quest_log.confirm_handler = func(_t: String, _m: String, _o: String, _c: String, action: Callable) -> void:
		asked.append(action)
	quest_log.press_abandon()
	check(asked.is_empty(), "ohne Quest keine Rückfrage")
	quest_log.free()
	player.free()


# --- Abbrechen ---------------------------------------------------------------------

func test_abbrechen_mit_bestaetigung() -> void:
	var player := _player([KILL_QUEST, COLLECT_QUEST])
	var quests := player.get_quests()
	var quest_log := _quest_log(player)
	var tracker := _tracker(player)
	var abandoned: Array[StringName] = []
	quests.quest_abandoned.connect(func(id: StringName) -> void: abandoned.append(id))
	# Ohne Rückfrage-Handler (Tests) passiert nichts.
	quest_log.press_abandon()
	check(quests.is_active(KILL_QUEST), "ohne Handler nichts abgebrochen")
	# Rückfrage wie Hud.ask; „Abbrechen“ im Dialog ruft die Aktion nicht.
	var asked: Array = []
	quest_log.confirm_handler = func(title: String, message: String, ok: String, cancel: String, action: Callable) -> void:
		asked.append([title, message, ok, cancel, action])
	quest_log.press_abandon()
	check_equal(asked.size(), 1, "fragt nach")
	check_equal(asked[0][0], "Quest abbrechen", "Titel")
	check_equal(asked[0][1], "„Wolfsplage“ wirklich abbrechen? Der Fortschritt geht verloren.", "Text")
	check_equal(asked[0][2], "Quest abbrechen", "Bestätigen")
	check_equal(asked[0][3], "Abbrechen", "Abbrechen")
	check(quests.is_active(KILL_QUEST), "vor der Bestätigung unverändert")
	check_equal(quest_log.get_list_texts().size(), 2, "Liste unverändert")
	# Bestätigen: Wunsch an den Host, der neue Stand entfernt die Quest.
	(asked[0][4] as Callable).call()
	check(not quests.is_active(KILL_QUEST), "nach Bestätigung abgebrochen")
	check_equal(abandoned, [KILL_QUEST] as Array[StringName], "Meldung quest_abandoned")
	check_equal(quest_log.get_list_texts(), PackedStringArray(["Zähne fürs Dorf (gewählt)"]),
			"verschwindet aus der Liste, die nächste rückt nach")
	check(not tracker.get_lines().has("Wolfsplage"), "verschwindet aus der Zielverfolgung")
	check_equal(quests.get_status(KILL_QUEST), QuestRules.Status.AVAILABLE, "am Questgeber neu annehmbar")
	# Eine veraltete Bestätigung bricht nichts zweimal ab.
	(asked[0][4] as Callable).call()
	check_equal(abandoned.size(), 1, "zweite Bestätigung ohne Wirkung")
	quest_log.free()
	tracker.free()
	player.free()


# --- Zielverfolgung ----------------------------------------------------------------

func test_zielverfolgung() -> void:
	var player := _player([KILL_QUEST, COLLECT_QUEST])
	var quests := player.get_quests()
	var tracker := _tracker(player)
	check(tracker.visible, "mit Quests sichtbar")
	check_equal(tracker.get_lines(), PackedStringArray(["Wolfsplage", "Junge Wölfe: 0/6", "Zähne fürs Dorf",
			"Wolfszahn: 0/4"]), "Titel und Zielzeilen")
	quests.host_add_kill(&"wolf_jung", &"tier")
	check(tracker.get_lines().has("Junge Wölfe: 1/6"), "zählt bei Kills mit")
	quests.request_dev("fill", String(KILL_QUEST))
	check(tracker.get_lines().has("Junge Wölfe: 6/6 (erfüllt)"), "erfülltes Ziel als Text")
	quests.request_dev("reset", "")
	check(not tracker.visible, "ohne Quest unsichtbar")
	check(tracker.mouse_filter == Control.MOUSE_FILTER_IGNORE, "fängt keine Mausklicks ab")
	tracker.free()
	player.free()


func test_zielverfolgung_hoechstens_fuenf() -> void:
	check_equal(QuestTracker.MAX_QUESTS, 5, "höchstens 5 Quests")
	var ids: Array[StringName] = [&"a", &"b", &"c", &"d", &"e", &"f", &"g"]
	var split := QuestTracker.split_ids(ids, QuestTracker.MAX_QUESTS)
	check_equal(split[0], [&"c", &"d", &"e", &"f", &"g"] as Array[StringName], "die zuletzt angenommenen")
	check_equal(split[1], 2, "zwei weitere")
	var few: Array[StringName] = [&"a", &"b"]
	check_equal(QuestTracker.split_ids(few, 5)[1], 0, "unter der Grenze keine weiteren")
	# Anzeige mit kleinerer Grenze (nur drei Test-Quests in den Daten).
	var player := _player([KILL_QUEST, COLLECT_QUEST])
	var tracker := _tracker(player)
	tracker.limit = 1
	tracker.refresh()
	var lines := tracker.get_lines()
	check_equal(lines[0], "Zähne fürs Dorf", "die zuletzt angenommene bleibt")
	check(not lines.has("Wolfsplage"), "die ältere fehlt")
	var key := InputLabels.for_action(&"toggle_quest_log")
	check_equal(lines[lines.size() - 1], "+1 weitere im Questlog (%s)" % key, "Hinweis auf das Questlog")
	tracker.free()
	player.free()


# --- HUD -----------------------------------------------------------------------------

func test_hud_taste_menue_und_platz() -> void:
	check(InputMap.has_action(&"toggle_quest_log"), "Eingabeaktion toggle_quest_log")
	var key := _key_event(&"toggle_quest_log")
	check(key != null and key.physical_keycode == KEY_L, "Taste L")
	var hud: Hud = HUD_SCENE.instantiate()
	_root.add_child(hud)
	var window := hud.get_hud_window(&"questlog")
	check(window != null and window.title == "Questlog", "Fenster „Questlog“")
	check(hud.get_quest_log() != null and hud.get_quest_log().get_parent() == window.get_content_area(),
			"Inhalt QuestLog")
	check(hud.get_quest_tracker() != null and hud.get_quest_tracker().get_parent() == hud.get_node("%PlayerAuras"),
			"Zielverfolgung unter den eigenen Auren")
	var button := hud.get_node("%MicroMenu/QuestLogButton") as Button
	check_equal(button.tooltip_text, "Questlog (%s)" % InputLabels.for_action(&"toggle_quest_log"), "Tooltip")
	var names: PackedStringArray = []
	for child in hud.get_node("%MicroMenu").get_children():
		names.append(child.name)
	check_equal(names, PackedStringArray(["CharacterButton", "SpellbookButton", "TalentsButton", "QuestLogButton",
			"MapButton", "GameMenuButton"]), "zwischen Talente und Karte")
	# Taste L öffnet und schließt, Esc schließt.
	hud._unhandled_input(key)
	check(hud.is_window_open(&"questlog"), "L öffnet")
	hud._unhandled_input(key)
	check(not hud.is_window_open(&"questlog"), "L schließt")
	button.pressed.emit()
	check(hud.is_window_open(&"questlog"), "Menüleisten-Button öffnet")
	hud._unhandled_input(_key_event(&"game_menu"))
	check(not hud.is_window_open(&"questlog"), "Esc schließt")
	# Kein Hotkey, solange gesperrt (z. B. Textfeld mit Fokus).
	hud.hotkeys_enabled = false
	hud._unhandled_input(key)
	check(not hud.is_window_open(&"questlog"), "gesperrte Tasten öffnen nichts")
	hud.hotkeys_enabled = true
	# Questlog und Talente teilen sich den Platz.
	hud.open_window(&"talents")
	hud.open_window(&"questlog")
	check(hud.is_window_open(&"questlog") and not hud.is_window_open(&"talents"), "Questlog schließt Talente")
	hud.open_window(&"talents")
	check(hud.is_window_open(&"talents") and not hud.is_window_open(&"questlog"), "Talente schließen das Questlog")
	hud.open_window(&"character")
	check(hud.is_window_open(&"character") and hud.is_window_open(&"talents"), "andere Fenster bleiben offen")
	hud.free()


func test_hud_setup_und_abbrechen_mit_dialog() -> void:
	var player := _player([KILL_QUEST, COLLECT_QUEST])
	var quests := player.get_quests()
	var hud: Hud = HUD_SCENE.instantiate()
	_root.add_child(hud)
	hud.setup_quests(quests, player)
	var tracker := hud.get_quest_tracker()
	check(tracker.visible and tracker.get_lines().has("Junge Wölfe: 0/6"), "Zielverfolgung nach setup_quests")
	hud.open_window(&"questlog")
	var quest_log := hud.get_quest_log()
	check_equal(quest_log.get_list_texts().size(), 2, "Questlog beim Öffnen gefüllt")
	# Geschlossen: Änderungen erst beim Öffnen zeichnen.
	hud.close_window(&"questlog")
	quests.host_add_kill(&"wolf_jung", &"tier")
	hud.open_window(&"questlog")
	check(quest_log.get_goals_text().contains("Junge Wölfe: 1/6"), "beim Öffnen aktuell")
	# Abbrechen über den echten Dialog (Hud.ask): erst „Abbrechen“, dann bestätigen.
	quest_log.press_abandon()
	var dialog := _find_dialog(hud)
	check(dialog != null, "Bestätigungsdialog offen")
	if dialog != null:
		(dialog.get_node("%CancelButton") as Button).pressed.emit()
		check(quests.is_active(KILL_QUEST), "„Abbrechen“ im Dialog ändert nichts")
	quest_log.press_abandon()
	dialog = _find_dialog(hud)
	if dialog != null:
		(dialog.get_node("%ConfirmButton") as Button).pressed.emit()
	check(not quests.is_active(KILL_QUEST), "„Quest abbrechen“ bricht ab")
	check(not tracker.get_lines().has("Wolfsplage"), "Zielverfolgung ohne die Quest")
	hud.free()
	player.free()


func _find_dialog(hud: Hud) -> MessageDialog:
	for child in hud.get_children():
		if child is MessageDialog and not child.is_queued_for_deletion():
			return child
	return null
