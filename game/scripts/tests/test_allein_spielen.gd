extends TestSuite
## „Allein spielen“ im Hauptmenü (Ticket #183): erster Eintrag mit
## Startfokus, Modus GameSession.Mode.OFFLINE, Welt ohne Verbindungsdialog,
## keine Sitzung (die eigene Instanz ist der Host), Bau-Modus nicht gesperrt.

const MAIN_MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const CharacterSelect := preload("res://scripts/ui/character_select.gd")


func test_hauptmenue_reihenfolge() -> void:
	var menu := (load(MAIN_MENU_SCENE) as PackedScene).instantiate()
	var buttons := menu.get_node(^"MarginContainer/VBoxContainer/ButtonContainer")
	var names: Array[String] = []
	var texts: Array[String] = []
	for child in buttons.get_children():
		names.append(String(child.name))
		texts.append((child as Button).text)
	check_equal(names, ["OfflineButton", "HostButton", "JoinButton", "QuitButton"] as Array[String],
			"Reihenfolge der Hauptmenü-Buttons")
	check_equal(texts, ["Allein spielen", "Spiel hosten", "Spiel beitreten", "Beenden"] as Array[String],
			"Beschriftungen der Hauptmenü-Buttons")
	var offline := buttons.get_node(^"OfflineButton") as Button
	var host := buttons.get_node(^"HostButton") as Button
	check(offline.unique_name_in_owner, "OfflineButton ist über %OfflineButton erreichbar")
	check_equal(offline.custom_minimum_size, host.custom_minimum_size, "„Allein spielen“ so breit wie die anderen")
	check_equal(offline.size_flags_horizontal, host.size_flags_horizontal, "„Allein spielen“ wie die anderen ausgerichtet")
	check(offline.theme_type_variation == &"", "„Allein spielen“ ist ein Standard-Button (Theme)")
	menu.free()


func test_hauptmenue_startfokus_und_verbindung() -> void:
	var menu := (load(MAIN_MENU_SCENE) as PackedScene).instantiate()
	tree.root.add_child(menu)
	var offline := menu.get_node(^"%OfflineButton") as Button
	check(offline.has_focus(), "Startfokus liegt auf „Allein spielen“")
	check(offline.pressed.is_connected(Callable(menu, &"_on_offline_pressed")),
			"„Allein spielen“ ist mit _on_offline_pressed verbunden")
	tree.root.remove_child(menu)
	menu.free()


func test_modus_offline() -> void:
	check(GameSession.Mode.has("OFFLINE"), "GameSession.Mode.OFFLINE existiert")
	check(GameSession.Mode.OFFLINE != GameSession.Mode.NONE, "OFFLINE unterscheidet sich von NONE")
	var before := GameSession.mode
	GameSession.mode = GameSession.Mode.OFFLINE
	GameSession.reset()
	check_equal(GameSession.mode, GameSession.Mode.NONE, "reset() setzt den Modus zurück")
	GameSession.mode = before


func test_welt_ohne_verbindungsdialog() -> void:
	check(not CharacterSelect.needs_connect_dialog(GameSession.Mode.OFFLINE),
			"Allein spielen: Welt lädt direkt, ohne Port- oder IP-Dialog")
	check(not CharacterSelect.needs_connect_dialog(GameSession.Mode.NONE),
			"F6-Start (Mode.NONE): Welt lädt direkt wie bisher")
	check(CharacterSelect.needs_connect_dialog(GameSession.Mode.HOST), "Hosten: Port-Dialog")
	check(CharacterSelect.needs_connect_dialog(GameSession.Mode.JOIN), "Beitreten: IP/Port-Dialog")


func test_ohne_sitzung_host_und_bau_modus() -> void:
	# Ohne host_game/join_game bleibt Network offline; so läuft auch der Test.
	check_equal(Network.state, Network.State.OFFLINE, "Network bleibt im Zustand OFFLINE")
	check(not Network.is_online(), "Network.is_online() ist false")
	check(Network.is_host(), "Network.is_host() ist true (eigene Instanz ist Host)")
	check(BuildMode.is_available(true, Network.is_online()), "Bau-Modus im Editor-Start verfügbar")
	check(not BuildMode.is_available(false, Network.is_online()), "Bau-Modus im Export weiter gesperrt")
