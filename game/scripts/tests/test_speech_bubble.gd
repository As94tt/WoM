extends TestSuite
## Tests für die Sprechblasen (Ticket #80), ohne Netzwerk (die eigene Instanz
## ist der Host):
## - Daten: sprueche.csv, Konstante sprechblase_dauer_s, Datenprüfung der
##   Spruch-Verweise in den KI-Profilen
## - Zufallsauswahl nach Gewicht (SpeechLines)
## - Der Host würfelt (Enemy.say_line), das RPC speak trägt nur den fertigen
##   Text (Authority Host, auch lokal); jeder Empfänger zeigt genau diesen Text
## - Dauer der Blase, neue Blase ersetzt die alte
## - SpeechBubble (Breite höchstens 220 px, Umbruch, Theme-Typen) und
##   NameplateLayer (über der Plakette, auch bei ausgeblendeten Plaketten)

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const ENEMY_SCENE := preload("res://scenes/units/enemy.tscn")
const BUBBLE_SCENE := preload("res://scenes/ui/speech_bubble.tscn")

var _root: Node3D = null
var _counter := 0


func before_all() -> void:
	_root = Node3D.new()
	_root.name = "SpeechBubbleTest"
	tree.root.add_child(_root)


func after_all() -> void:
	if _root != null:
		_root.free()


func _enemy(id: StringName, at: Vector3) -> Enemy:
	_counter += 1
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	enemy.name = "SprechGegner%d" % _counter
	enemy.enemy_id = id
	enemy.level = 5
	enemy.position = at
	_root.add_child(enemy)
	return enemy


func _player(at: Vector3) -> PlayerCharacter:
	_counter += 1
	var player: PlayerCharacter = PLAYER_SCENE.instantiate()
	player.name = str(800 + _counter)
	player.display_name = "Sprecher%d" % _counter
	player.race_id = &"human"
	player.class_id = &"warrior"
	var c := CharacterData.new()
	c.character_name = player.display_name
	c.race_id = &"human"
	c.class_id = &"warrior"
	c.level = 5
	player.setup_from_info(NetPlayerInfo.from_character(800 + _counter, c))
	player.position = at
	_root.add_child(player)
	return player


func _clear() -> void:
	for child in _root.get_children():
		child.free()


static func _row(text: String, weight: float) -> TableRow:
	var row := TableRow.new()
	row.table = "sprueche"
	row.values = {"id": "test", "text": text, "gewicht": weight}
	return row


static func _texts(id: StringName) -> PackedStringArray:
	var result := PackedStringArray()
	for row: TableRow in Data.sprueche(id):
		result.append(str(row.get_value("text", "")))
	return result


# --- Daten -------------------------------------------------------------------

func test_sprueche_aus_daten() -> void:
	check_equal(Data.konstante(&"sprechblase_dauer_s"), 3.0, "Sprechblase 3 s")
	check_equal(_texts(&"humanoid_hilferuf"), PackedStringArray(["Zu mir!", "Hilfe, Männer!"]),
			"Hilferuf: zwei Texte zur Auswahl")
	check_equal(_texts(&"humanoid_flucht"), PackedStringArray(["Ich bin raus!", "Rückzug!"]),
			"Flucht: zwei Texte zur Auswahl")
	for row: TableRow in Data.sprueche(&"humanoid_flucht"):
		check_equal(float(row.get_value("gewicht", 0.0)), 1.0, "Gewicht Standard 1")
	check(Data.sprueche(&"gibt_es_nicht").is_empty(), "unbekannte ID: keine Zeilen")
	var schema := load("res://data/schemas/sprueche.tres") as TableSchema
	check(schema != null and schema.key_columns.is_empty(), "IDs dürfen mehrfach vorkommen")
	check(schema.get_column("gewicht") != null and schema.get_column("gewicht").has_min, "Gewicht mit Untergrenze")


func test_datenpruefung_spruch_verweise() -> void:
	var lines := {"humanoid_hilferuf": true, "humanoid_flucht": true}
	for id: StringName in [&"standard", &"tier_wolf", &"humanoid_nahkampf", &"humanoid_fernkampf", &"zauberwirker",
			&"boss_hauptmann"]:
		var profile := AiProfileData.get_profile(id)
		check(EnemyDataCheck.help_flight_errors(profile, lines).is_empty(), "Profil %s ohne Fehler" % id)
	var broken := AiProfileData.new()
	broken.hilferuf = true
	broken.hilferuf_spruch = &"fehlt"
	broken.flucht_ab_leben = 15.0
	broken.flucht_spruch = &"fehlt_auch"
	check_equal(EnemyDataCheck.help_flight_errors(broken, lines).size(), 2, "zwei fehlende Sprüche gemeldet")
	var bad := AiProfileData.new()
	bad.hilferuf = true
	bad.hilferuf_radius = 0.0
	bad.flucht_ab_leben = 15.0
	bad.flucht_dauer_min = 6.0
	bad.flucht_dauer_max = 4.0
	bad.flucht_strecke = 0.0
	check_equal(EnemyDataCheck.help_flight_errors(bad, lines).size(), 3, "Radius, Dauer und Strecke ungültig")
	check(Data.is_valid(), "Datenstand mit sprueche.csv gültig")
	check(Data.get_errors().is_empty(), "keine Datenfehler")


# --- Auswahl -----------------------------------------------------------------

func test_zufallsauswahl_nach_gewicht() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 80
	var rows := [_row("selten", 1.0), _row("oft", 3.0)]
	var often := 0
	for i in 4000:
		var text := SpeechLines.pick_from(rows, rng)
		if text != "selten" and text != "oft":
			check(false, "nur Texte der Auswahl („%s“)" % text)
		if text == "oft":
			often += 1
	check_near(often / 4000.0, 0.75, 0.03, "Gewicht 3 : 1 ≈ 75 %")
	check_equal(SpeechLines.pick_from([_row("einzig", 1.0)], rng), "einzig", "eine Zeile: immer sie")
	check_equal(SpeechLines.pick_from([], rng), "", "keine Zeile: leer")
	check_equal(SpeechLines.pick(&"", rng), "", "leere ID: leer")
	check_equal(SpeechLines.pick(&"gibt_es_nicht", rng), "", "unbekannte ID: leer")
	var seen := {}
	for i in 200:
		seen[SpeechLines.pick(&"humanoid_flucht", rng)] = true
	check_equal(seen.size(), 2, "beide Fluchtsprüche kommen vor")


# --- Host und RPC --------------------------------------------------------------

func test_host_wuerfelt_rpc_traegt_text() -> void:
	var enemy := _enemy(&"bandit", Vector3(600, 0, 600))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var said := enemy.say_line(&"humanoid_hilferuf", rng)
	check(_texts(&"humanoid_hilferuf").has(said), "Host würfelt einen Text der Auswahl („%s“)" % said)
	check_equal(enemy.get_speech(), said, "Host zeigt den gewürfelten Text")
	# Das RPC hat genau einen Parameter, den fertigen Text, und darf nur vom
	# Host (Authority) kommen; call_local zeigt ihn auch beim Host.
	var all_config: Variant = (enemy.get_script() as Script).get_rpc_config()
	var config: Dictionary = (all_config as Dictionary).get(&"speak", (all_config as Dictionary).get("speak", {})) \
			if all_config is Dictionary else {}
	check(not config.is_empty(), "RPC speak vorhanden")
	check_equal(int(config.get("rpc_mode", -1)), MultiplayerAPI.RPC_MODE_AUTHORITY, "nur der Host sendet")
	check(bool(config.get("call_local", false)), "auch lokal beim Host")
	check_equal(int(config.get("transfer_mode", -1)), MultiplayerPeer.TRANSFER_MODE_RELIABLE, "zuverlässig")
	# Ein zweiter Empfänger (wie ein Client) bekommt denselben Text und zeigt ihn
	# unverändert; er würfelt nicht selbst.
	var other := _enemy(&"bandit", Vector3(605, 0, 600))
	other.speak(said)
	check_equal(other.get_speech(), enemy.get_speech(), "Empfänger zeigt denselben Text wie der Host")
	enemy.say("")
	check_equal(enemy.get_speech(), said, "leerer Text: keine neue Blase")
	_clear()


func test_dauer_und_ersetzen() -> void:
	var enemy := _enemy(&"bandit", Vector3(600, 0, 600))
	var shown: Array[String] = []
	enemy.speech_shown.connect(func(text: String) -> void: shown.append(text))
	enemy.say("Zu mir!")
	check_equal(enemy.get_speech(), "Zu mir!", "sofort sichtbar")
	enemy.say("Rückzug!")
	check_equal(enemy.get_speech(), "Rückzug!", "neue Blase ersetzt die alte")
	check_equal(shown, ["Zu mir!", "Rückzug!"] as Array[String], "Signal je Spruch")
	enemy._speech_at = Time.get_ticks_msec() - 2900
	check_equal(enemy.get_speech(), "Rückzug!", "nach 2,9 s noch sichtbar")
	enemy._speech_at = Time.get_ticks_msec() - 3100
	check_equal(enemy.get_speech(), "", "nach 3 s ausgeblendet")
	_clear()


# --- Anzeige -----------------------------------------------------------------

func test_blase_breite_und_theme() -> void:
	var holder := Control.new()
	tree.root.add_child(holder)
	var bubble: SpeechBubble = BUBBLE_SCENE.instantiate()
	holder.add_child(bubble)
	check_equal(bubble.theme_type_variation, &"SpeechBubblePanel", "Fläche aus dem Theme")
	check_equal((bubble.get_node(^"%Text") as Label).theme_type_variation, &"SpeechBubbleText", "Text aus dem Theme")
	check(bubble.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Klicks gehen durch")
	bubble.set_text("Zu mir!")
	var short_size := bubble.get_combined_minimum_size()
	check(short_size.x < SpeechBubble.MAX_WIDTH, "kurzer Text: schmale Blase (%s)" % short_size.x)
	bubble.set_text("Ihr wagt es, mein Lager zu betreten? Dafür werdet Ihr teuer bezahlen, Fremde!")
	var long_size := bubble.get_combined_minimum_size()
	var label := bubble.get_node(^"%Text") as Label
	check(label.custom_minimum_size.x <= SpeechBubble.MAX_WIDTH, "Text höchstens 220 px breit")
	check(long_size.y > short_size.y, "langer Text bricht um (%s > %s)" % [long_size.y, short_size.y])
	check_equal(bubble.get_text(), label.text, "Text gesetzt")
	bubble.place_above(Vector2(400, 300))
	check_near(bubble.position.y + bubble.size.y + SpeechBubble.GAP, 300.0, 0.5, "Unterkante über dem Punkt")
	check_near(bubble.position.x + bubble.size.x / 2.0, 400.0, 0.5, "mittig")
	holder.free()


func test_namensplaketten_schicht_zeigt_blase() -> void:
	var player := _player(Vector3(700, 0, 700))
	var enemy := _enemy(&"bandit", Vector3(700, 0, 690))
	var camera := Camera3D.new()
	_root.add_child(camera)
	camera.global_position = Vector3(700, 3, 706)
	camera.look_at(Vector3(700, 1.5, 690), Vector3.UP)
	camera.make_current()
	var holder := Control.new()
	holder.size = Vector2(1280, 720)
	tree.root.add_child(holder)
	var layer := NameplateLayer.new()
	holder.add_child(layer)
	layer.setup(player)
	layer._process(0.0)
	check(layer.get_bubble(enemy) == null or not layer.get_bubble(enemy).visible, "ohne Spruch keine Blase")
	enemy.say("Hilfe, Männer!")
	layer._process(0.0)
	var bubble := layer.get_bubble(enemy)
	check(bubble != null and bubble.visible, "Blase sichtbar")
	if bubble != null:
		check_equal(bubble.get_text(), "Hilfe, Männer!", "Text des Hosts")
		var anchor := camera.unproject_position(enemy.get_nameplate_position())
		check(bubble.position.y + bubble.size.y < anchor.y, "Blase über dem Kopf bzw. der Plakette")
	# V blendet Gegner-Plaketten aus, die Blase bleibt.
	layer.show_enemies = false
	layer._process(0.0)
	check(bubble != null and bubble.visible, "Blase auch bei ausgeblendeten Plaketten")
	# Zu weit weg: keine Blase.
	enemy.global_position = Vector3(700, 0, 600)
	layer._process(0.0)
	check(bubble != null and not bubble.visible, "außerhalb plaketten_reichweite keine Blase")
	enemy.global_position = Vector3(700, 0, 690)
	enemy._speech_at = Time.get_ticks_msec() - 4000
	layer._process(0.0)
	check(bubble != null and not bubble.visible, "nach Ablauf ausgeblendet")
	holder.free()
	_clear()
