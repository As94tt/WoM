extends TestSuite
## Tests für die Kopfzeile und die Bedrohungszeile des Zielrahmens (Ticket
## #100), ohne Netzwerk (die eigene Instanz ist der Host). Die Liste der
## Bedrohung setzt der Test direkt (add_threat, taunt), die Anzeige wird mit
## _refresh_threat() sofort neu gerechnet statt im nächsten Bild.
## - Bedrohung steht in eigener Zeile unter der Rahmengrafik, nicht in der
##   Kopfzeile; im Spielerrahmen ausgeblendet
## - Name mindestens 96 px, Rang-Abzeichen und Stufe vollständig in der
##   Kopfzeile (Boss, Elite, Selten mit langem Namen)
## - voller Bedrohungstext passt in die 340 px Breite
## - Wechsel leer/grün/gelb/rot verschiebt Auren und Zauberleiste nicht
## - Spieler als Ziel (16 Zeichen) und Spielerrahmen lesbar

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const ENEMY_SCENE := preload("res://scenes/units/enemy.tscn")
const FRAME_SCENE := preload("res://scenes/ui/hud/unit_frame.tscn")
const AGGRO_TEXT := "Bedrohung 100 % · greift Euch an"
const LONG_NAME := "Morgensternwache"

var _root: Node3D = null
var _ui: Control = null
var _own: PlayerCharacter = null
var _target_frame: UnitFrame = null
var _player_frame: UnitFrame = null
var _counter := 0


func before_all() -> void:
	_root = Node3D.new()
	_root.name = "UnitFrameTest"
	tree.root.add_child(_root)
	_own = _player("1")
	_ui = Control.new()
	_ui.name = "UnitFrameTestUi"
	tree.root.add_child(_ui)
	_target_frame = FRAME_SCENE.instantiate()
	_target_frame.mode = UnitFrame.Mode.TARGET
	_ui.add_child(_target_frame)
	_target_frame.set_viewer(_own)
	_player_frame = FRAME_SCENE.instantiate()
	_player_frame.mode = UnitFrame.Mode.PLAYER
	_ui.add_child(_player_frame)
	_player_frame.set_viewer(_own)


func after_all() -> void:
	if _ui != null:
		_ui.free()
	if _root != null:
		_root.free()


# --- Hilfen ------------------------------------------------------------------

func _player(peer_name := "", display := "") -> PlayerCharacter:
	_counter += 1
	if peer_name == "":
		peer_name = str(10000 + _counter)
	var player: PlayerCharacter = PLAYER_SCENE.instantiate()
	player.name = peer_name
	player.display_name = display if display != "" else "Rahmen%d" % _counter
	player.race_id = &"human"
	player.class_id = &"warrior"
	var c := CharacterData.new()
	c.character_name = player.display_name
	c.race_id = &"human"
	c.class_id = &"warrior"
	c.level = 10
	player.setup_from_info(NetPlayerInfo.from_character(int(peer_name), c))
	player.position = Vector3(_counter * 0.5, 0, -1)
	_root.add_child(player)
	return player


func _enemy(enemy_id: StringName) -> Enemy:
	_counter += 1
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	enemy.name = "Gegner%d" % _counter
	enemy.enemy_id = enemy_id
	enemy.level = 10
	enemy.position = Vector3(0, 0, 1)
	_root.add_child(enemy)
	var ai := enemy.get_ai()
	ai.set_seed(100 + _counter)
	ai.set_home(enemy.global_transform)
	return enemy


## Layout des Rahmens sofort rechnen (sonst erst im nächsten Bild).
func _layout(frame: UnitFrame) -> void:
	(frame.get_node(^"%Header") as Container).notification(Container.NOTIFICATION_SORT_CHILDREN)
	(frame.get_node(^"Column") as Container).notification(Container.NOTIFICATION_SORT_CHILDREN)
	frame.reset_size()
	frame.notification(Container.NOTIFICATION_SORT_CHILDREN)
	(frame.get_node(^"Column") as Container).notification(Container.NOTIFICATION_SORT_CHILDREN)
	(frame.get_node(^"%Header") as Container).notification(Container.NOTIFICATION_SORT_CHILDREN)


func _threat_label(frame: UnitFrame) -> Label:
	return frame.get_node(^"%ThreatLabel")


## Oberkante von Auren und Zauberleiste in der Spalte (bzw. deren Mindesthöhe).
func _below_threat(frame: UnitFrame) -> Vector2:
	_layout(frame)
	var column := frame.get_node(^"Column") as Control
	return Vector2((frame.get_node(^"%AuraSlot") as Control).position.y, column.get_combined_minimum_size().y)


## Prüft, dass Name, Rang-Abzeichen und Stufe vollständig in der Kopfzeile stehen.
func _check_header(frame: UnitFrame, label: String) -> void:
	_layout(frame)
	var header := frame.get_node(^"%Header") as Control
	var name_label := frame.get_node(^"%NameLabel") as Label
	check(name_label.size.x >= 96.0, "%s: Name mindestens 96 px (%s)" % [label, name_label.size.x])
	for child in header.get_children():
		var part := child as Control
		if part == null or not part.visible:
			continue
		check(part.position.x >= 0.0 and part.position.x + part.size.x <= header.size.x + 0.5,
				"%s: %s in der Kopfzeile (%s bis %s von %s)" % [label, part.name, part.position.x,
				part.position.x + part.size.x, header.size.x])
		check(part.size.x + 0.5 >= part.get_combined_minimum_size().x,
				"%s: %s nicht gestaucht" % [label, part.name])
	var badge := frame.get_node(^"%RankBadge") as Control
	if badge.visible:
		check(badge.position.x >= name_label.position.x + name_label.size.x, "%s: Abzeichen überdeckt den Namen nicht" % label)


# --- Tests -------------------------------------------------------------------

func test_bedrohung_in_eigener_zeile() -> void:
	var label := _threat_label(_target_frame)
	check_equal(label.get_parent().name, &"Column", "Bedrohung in der Spalte, nicht in der Kopfzeile")
	var column := _target_frame.get_node(^"Column")
	check_equal(label.get_index(), _target_frame.get_node(^"%Frame").get_index() + 1, "direkt unter der Rahmengrafik")
	check(label.get_index() < column.get_node(^"%AuraSlot").get_index(), "vor den Auren")
	check(label.get_index() < column.get_node(^"%CastBar").get_index(), "vor der Zauberleiste")
	check(label.visible, "Zielrahmen: Zeile immer da")
	check(not _threat_label(_player_frame).visible, "Spielerrahmen: Zeile ausgeblendet")
	check_equal(label.mouse_filter, Control.MOUSE_FILTER_PASS, "Maus „Pass“ für den Tooltip")
	check_equal((_target_frame.get_node(^"%NameLabel") as Label).text_overrun_behavior,
			TextServer.OVERRUN_TRIM_ELLIPSIS, "Name mit „…“ gekürzt")


func test_voller_text_passt_in_den_rahmen() -> void:
	var label := _threat_label(_target_frame)
	var before := label.text
	label.text = AGGRO_TEXT
	label.theme_type_variation = &"ThreatAggro"
	var width := label.get_theme_font(&"font").get_string_size(AGGRO_TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1,
			label.get_theme_font_size(&"font_size")).x
	check(width <= UnitFrame.FRAME_WIDTH, "„%s“ passt in 340 px (%s)" % [AGGRO_TEXT, width])
	_layout(_target_frame)
	check(label.size.x <= UnitFrame.FRAME_WIDTH + 0.5, "Zeile nicht breiter als der Rahmen (%s)" % label.size.x)
	check(_target_frame.size.x <= UnitFrame.FRAME_WIDTH + 0.5, "Rahmen bleibt 340 px (%s)" % _target_frame.size.x)
	label.text = before


func test_boss_mit_aggro() -> void:
	var boss := _enemy(&"banditenhauptmann")
	_target_frame.set_unit(boss)
	check_equal((_target_frame.get_node(^"%NameLabel") as Label).text, "Banditenhauptmann", "Name")
	check((_target_frame.get_node(^"%RankBadge") as Control).visible, "Rang-Abzeichen sichtbar")
	check_equal((_target_frame.get_node(^"%RankLabel") as Label).text, "Boss", "Rang Boss")
	var combat := boss.get_combat()
	combat.add_threat(_own, 50.0)
	combat.taunt(_own, 10.0)
	_target_frame._refresh_threat()
	var label := _threat_label(_target_frame)
	check_equal(label.text, AGGRO_TEXT, "voller Text in Rot")
	check_equal(label.theme_type_variation, &"ThreatAggro", "Theme-Variante rot")
	check(label.tooltip_text.contains("Banditenhauptmann"), "Tooltip erklärt den Wert")
	check(_target_frame.tooltip_text.begins_with("Banditenhauptmann"), "Rahmen-Tooltip mit vollem Namen")
	_check_header(_target_frame, "Boss")
	_target_frame.set_unit(null)
	boss.free()


func test_elite_und_selten_mit_langem_namen() -> void:
	for entry: Array in [[&"grizzly_alt", "Elite"], [&"grauschnauze", "Selten"], [&"banditenschuetze", ""]]:
		var enemy := _enemy(entry[0])
		_target_frame.set_unit(enemy)
		enemy.get_combat().add_threat(_own, 10.0)
		enemy.get_combat().taunt(_own, 10.0)
		_target_frame._refresh_threat()
		check_equal(_threat_label(_target_frame).text, AGGRO_TEXT, "%s: Bedrohung in eigener Zeile" % entry[0])
		check_equal((_target_frame.get_node(^"%RankBadge") as Control).visible, entry[1] != "",
				"%s: Rang-Abzeichen" % entry[0])
		_check_header(_target_frame, String(entry[0]))
		_target_frame.set_unit(null)
		enemy.free()


func test_wechsel_der_anzeige_verschiebt_nichts() -> void:
	var boss := _enemy(&"banditenhauptmann")
	var other := _player()
	_target_frame.set_unit(boss)
	var label := _threat_label(_target_frame)
	# Leer: nicht auf der Liste.
	_target_frame._refresh_threat()
	check_equal(label.text, "", "ohne Bedrohung leer")
	check(label.visible, "Zeile bleibt stehen")
	var empty := _below_threat(_target_frame)
	check(label.size.y > 0.0, "Zeile belegt ihre Höhe (%s)" % label.size.y)
	var combat := boss.get_combat()
	# Grün: der andere hat die Aufmerksamkeit, man selbst wenig Bedrohung.
	combat.add_threat(other, 1000.0)
	combat.taunt(other, 30.0)
	combat.add_threat(_own, 10.0)
	_target_frame._refresh_threat()
	check_equal(label.theme_type_variation, &"ThreatSafe", "grün")
	check_equal(_below_threat(_target_frame), empty, "grün: nichts verschoben")
	# Gelb: knapp unter der Schwelle.
	combat.add_threat(_own, 920.0)
	_target_frame._refresh_threat()
	check_equal(label.theme_type_variation, &"ThreatWarning", "gelb (%s)" % label.text)
	check(label.text.ends_with(" !"), "gelb mit „!“")
	check_equal(_below_threat(_target_frame), empty, "gelb: nichts verschoben")
	# Rot: man selbst hat die Aufmerksamkeit.
	combat.taunt(_own, 30.0)
	_target_frame._refresh_threat()
	check_equal(label.text, AGGRO_TEXT, "rot")
	check_equal(_below_threat(_target_frame), empty, "rot: nichts verschoben")
	# Wieder leer: von der Liste genommen.
	combat.clear_threat()
	_target_frame._refresh_threat()
	check_equal(label.text, "", "wieder leer")
	check_equal(label.tooltip_text, "", "Tooltip leer")
	check_equal(_below_threat(_target_frame), empty, "leer: nichts verschoben")
	_target_frame.set_unit(null)
	boss.free()
	other.free()


func test_spieler_als_ziel_und_spielerrahmen() -> void:
	var hero := _player("", LONG_NAME)
	check_equal(LONG_NAME.length(), 16, "Name mit 16 Zeichen")
	_target_frame.set_unit(hero)
	_target_frame._refresh_threat()
	check_equal(_threat_label(_target_frame).text, "", "Spieler ohne Bedrohung")
	check(not (_target_frame.get_node(^"%RankBadge") as Control).visible, "kein Rang-Abzeichen")
	_check_header(_target_frame, "Spieler als Ziel")
	var name_label := _target_frame.get_node(^"%NameLabel") as Label
	var font := name_label.get_theme_font(&"font")
	var name_width := font.get_string_size(LONG_NAME, HORIZONTAL_ALIGNMENT_LEFT, -1,
			name_label.get_theme_font_size(&"font_size")).x
	check(name_label.size.x >= name_width, "Spielername ungekürzt (%s ≥ %s)" % [name_label.size.x, name_width])
	_target_frame.set_unit(null)
	# Spielerrahmen: Name, „Im Kampf“, Stufe.
	_player_frame.set_unit(hero)
	(_player_frame.get_node(^"%CombatBadge") as Control).visible = true
	_check_header(_player_frame, "Spielerrahmen")
	check(not _threat_label(_player_frame).visible, "Spielerrahmen ohne Bedrohungszeile")
	_player_frame.set_unit(null)
	hero.free()
