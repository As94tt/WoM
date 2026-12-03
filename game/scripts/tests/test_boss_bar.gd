extends TestSuite
## Tests für den Boss-Lebensbalken (Ticket #75), ohne Netzwerk (die eigene
## Instanz ist der Host), nach Muster von test_boss_encounter.gd. Die Liste
## der Bedrohung setzt der Test direkt (add_threat), Zeit läuft keine; der
## Stapel wird mit refresh() sofort neu abgefragt statt alle 0,2 s.
## - Erscheinen bei Kampfbeginn mit Name und Prozent (aufgerundet)
## - Verschwinden bei Tod des Bosses, Wipe (letzter Spieler stirbt) und wenn
##   der letzte Spieler die Liste verlässt
## - Elite-Gegner ohne Balken
## - höchstens 3, Reihenfolge des Kampfbeginns, ein vierter rückt nach
## - Linksklick wählt den Boss als Ziel, Rechtsklick nicht
## - Tooltip, Zauberleiste und Auren (Wutanfall) im Balken
## - Breite bei wenig Platz (mindestens 280 px) und Fehlermeldungen unter dem
##   Stapel
## - has_threat_entries auf dem Host

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const ENEMY_SCENE := preload("res://scenes/units/enemy.tscn")
const HUD_SCENE := preload("res://scenes/ui/hud.tscn")
const BOSS := &"banditenhauptmann"
const ELITE := &"grizzly_alt"
const WUT := &"boss_wutanfall"

var _root: Node3D = null
var _hud: Hud = null
## Eigene Figur (Peer 1, mit Zielauswahl).
var _own: PlayerCharacter = null
var _counter := 0


func before_all() -> void:
	_root = Node3D.new()
	_root.name = "BossBarTest"
	tree.root.add_child(_root)
	Combat._random = RandomNumberGenerator.new()
	Combat._random.seed = 75
	_own = _player("1")
	_hud = HUD_SCENE.instantiate()
	tree.root.add_child(_hud)
	_hud.setup_local_player(_own)


func after_all() -> void:
	Combat._random = null
	if _hud != null:
		_hud.free()
	if _root != null:
		_root.free()


# --- Hilfen ------------------------------------------------------------------

func _player(peer_name := "") -> PlayerCharacter:
	_counter += 1
	if peer_name == "":
		peer_name = str(7500 + _counter)
	var player: PlayerCharacter = PLAYER_SCENE.instantiate()
	player.name = peer_name
	player.display_name = "Balken%d" % _counter
	player.race_id = &"human"
	player.class_id = &"warrior"
	var c := CharacterData.new()
	c.character_name = player.display_name
	c.race_id = &"human"
	c.class_id = &"warrior"
	c.level = 10
	player.setup_from_info(NetPlayerInfo.from_character(int(peer_name), c))
	player.position = Vector3(_counter, 0, -2)
	_root.add_child(player)
	return player


func _enemy(enemy_id: StringName, at := Vector3.ZERO) -> Enemy:
	_counter += 1
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	enemy.name = "Gegner%d" % _counter
	enemy.enemy_id = enemy_id
	enemy.level = 10
	enemy.position = at
	_root.add_child(enemy)
	var ai := enemy.get_ai()
	ai.set_seed(75 + _counter)
	ai.set_home(enemy.global_transform)
	return enemy


func _engage(enemy: Enemy, players: Array) -> void:
	for player: Unit in players:
		enemy.get_combat().add_threat(player, 1.0)


func _stack() -> BossBarStack:
	return _hud.get_boss_bar_stack()


func _bar_units() -> Array[Unit]:
	_stack().refresh()
	var result: Array[Unit] = []
	for bar in _hud.get_boss_bars():
		result.append(bar.get_unit())
	return result


## Werte und Auren melden, wie es sonst _process im nächsten Bild tut.
func _sync(unit: Unit) -> void:
	unit.get_stats()._emit_resources_if_changed()
	unit.get_combat()._publish()


func _kill(unit: Unit) -> void:
	unit.get_stats().set_health(0.0)
	unit.get_combat().check_death()


## Layout von HUD und Stapel sofort rechnen (sonst erst im nächsten Bild)
## und die Fehlermeldungen neu setzen.
func _layout() -> void:
	_hud.get_node(^"SafeArea").notification(Container.NOTIFICATION_SORT_CHILDREN)
	for bar in _hud.get_boss_bars():
		bar.get_node(^"Column").notification(Container.NOTIFICATION_SORT_CHILDREN)
		(bar.get_node(^"%AuraBar") as Container).notification(Container.NOTIFICATION_SORT_CHILDREN)
		bar.reset_size()
	_stack().reset_size()
	_stack().notification(Container.NOTIFICATION_SORT_CHILDREN)
	_hud._place_error_messages()


func _clear() -> void:
	_own.get_targeting().select(null)
	for child in _root.get_children():
		if child != _own:
			child.free()
	_own.get_stats().refill()
	_stack().refresh()


# --- Tests -------------------------------------------------------------------

func test_has_threat_entries() -> void:
	var boss := _enemy(BOSS)
	var a := _player()
	check(not boss.get_combat().has_threat_entries(), "ohne Kampf leer")
	_engage(boss, [a])
	check(boss.get_combat().has_threat_entries(), "Spieler auf der Liste")
	boss.get_combat().remove_threat_source(a)
	check(not boss.get_combat().has_threat_entries(), "wieder leer")
	_clear()


func test_erscheint_bei_kampfbeginn_mit_name_und_prozent() -> void:
	var boss := _enemy(BOSS)
	var a := _player()
	check(_bar_units().is_empty(), "kein Balken ohne Kampf")
	check(not _stack().visible, "Stapel unsichtbar")
	# Ein beliebiger Spieler genügt, die eigene Figur muss nicht kämpfen.
	_engage(boss, [a])
	check_equal(_bar_units(), [boss] as Array[Unit], "Balken für den Boss")
	check(_stack().visible, "Stapel sichtbar")
	var bar := _hud.get_boss_bars()[0]
	check_equal(bar.get_name_text(), "Banditenhauptmann", "Name")
	check_equal(bar.get_percent_text(), "100 %", "volles Leben")
	var stats := boss.get_stats()
	stats.set_health(stats.max_health * 0.723)
	_sync(boss)
	check_equal(bar.get_percent_text(), "73 %", "aufgerundet")
	stats.set_health(stats.max_health * 0.995)
	_sync(boss)
	check_equal(bar.get_percent_text(), "100 %", "99,5 % aufgerundet")
	stats.set_health(stats.max_health - 1.0)
	_sync(boss)
	check_equal(bar.get_percent_text(), "100 %", "fast voll")
	check(bar.tooltip_text.begins_with("Banditenhauptmann · Stufe 10 · Boss"), "Tooltip Name, Stufe, Rang")
	check_equal(bar.get_node("%HealthBar").theme_type_variation, &"BossHealthBar", "Theme-Variante Leiste")
	check_equal(bar.get_node("%NameLabel").theme_type_variation, &"BossBarText", "Theme-Variante Text")
	_clear()


func test_verschwindet_bei_tod() -> void:
	var boss := _enemy(BOSS)
	var a := _player()
	_engage(boss, [a])
	check_equal(_bar_units().size(), 1, "Balken im Kampf")
	_kill(boss)
	check(_bar_units().is_empty(), "nach dem Tod weg")
	check(not _stack().visible, "Stapel unsichtbar")
	_clear()


func test_verschwindet_bei_wipe_und_verlassen() -> void:
	var boss := _enemy(BOSS)
	var a := _player()
	var b := _player()
	_engage(boss, [a, b])
	check_equal(_bar_units().size(), 1, "Balken im Kampf")
	# Ein Spieler stirbt: der andere kämpft weiter, der Balken bleibt.
	_kill(a)
	check_equal(_bar_units().size(), 1, "Balken bleibt, solange einer kämpft")
	# Der letzte verlässt die Liste (Raum verlassen, Welt verlassen).
	boss.get_combat().remove_threat_source(b)
	check(_bar_units().is_empty(), "Liste leer: weg")
	# Neuer Versuch, Wipe: alle sterben.
	b.get_stats().refill()
	_engage(boss, [b])
	check_equal(_bar_units().size(), 1, "neuer Kampf: Balken")
	_kill(b)
	check(_bar_units().is_empty(), "Wipe: weg")
	_clear()


func test_elite_ohne_balken() -> void:
	var elite := _enemy(ELITE)
	var a := _player()
	check_equal(elite.get_rank(), Unit.Rank.ELITE, "Rang Elite")
	_engage(elite, [a])
	check(elite.get_combat().has_threat_entries(), "Elite kämpft")
	check(_bar_units().is_empty(), "kein Balken für Elite")
	_clear()


func test_hoechstens_drei_in_reihenfolge_des_kampfbeginns() -> void:
	var a := _player()
	var bosses: Array[Enemy] = []
	for i in 4:
		bosses.append(_enemy(BOSS, Vector3(i * 5.0, 0, 0)))
	# Reihenfolge des Kampfbeginns: 2, 0, 3, 1.
	for index: int in [2, 0, 3, 1]:
		_engage(bosses[index], [a])
		_stack().refresh()
	check_equal(_bar_units(), [bosses[2], bosses[0], bosses[3]] as Array[Unit], "erste drei nach Kampfbeginn")
	check_equal(_stack().get_order().size(), 4, "vierter wartet")
	# Der erste stirbt: der vierte rückt unten nach.
	_kill(bosses[2])
	check_equal(_bar_units(), [bosses[0], bosses[3], bosses[1]] as Array[Unit], "vierter rückt nach")
	# Ein neuer Kampf mit dem toten Boss ist unmöglich; einer verlässt den Kampf
	# und kommt wieder: dann steht er hinten.
	bosses[0].get_combat().remove_threat_source(a)
	_stack().refresh()
	_engage(bosses[0], [a])
	check_equal(_bar_units(), [bosses[3], bosses[1], bosses[0]] as Array[Unit], "Wiedereinstieg hinten")
	_clear()


func test_klick_waehlt_den_boss() -> void:
	var boss := _enemy(BOSS)
	var a := _player()
	_engage(boss, [a])
	_stack().refresh()
	var bar := _hud.get_boss_bars()[0]
	var targeting := _own.get_targeting()
	targeting.select(null)
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.pressed = true
	bar.gui_input.emit(right)
	check(targeting.target == null, "Rechtsklick tut nichts")
	var left := InputEventMouseButton.new()
	left.button_index = MOUSE_BUTTON_LEFT
	left.pressed = true
	bar.gui_input.emit(left)
	check(targeting.target == boss, "Linksklick wählt den Boss")
	check(_hud.get_target_frame().get_unit() == boss, "Zielrahmen zeigt den Boss")
	_clear()


func test_zauberleiste_und_auren() -> void:
	var boss := _enemy(BOSS)
	var a := _player()
	_engage(boss, [a])
	_stack().refresh()
	var bar := _hud.get_boss_bars()[0]
	var cast_bar: CastBar = bar.get_node("%CastBar")
	var auras: AuraBar = bar.get_node("%AuraBar")
	check(not cast_bar.visible, "Zauberleiste nur beim Zaubern")
	check_equal(cast_bar.bar_height, 14.0, "Zauberleiste 14 px")
	check(auras.get_unit() == boss, "Auren des Bosses")
	check_equal(auras.max_icons, 6, "höchstens 6 Auren")
	boss.get_combat().apply_aura(GameData.get_aura(WUT), boss)
	_sync(boss)
	check(auras.visible, "Wutanfall sichtbar")
	check_equal(auras.get_child_count(), 1, "ein Symbol")
	_clear()


func test_breite_bei_wenig_platz() -> void:
	check_equal(BossBarStack.width_for(960.0, 724.0, 1328.0), 440.0, "1920 px: volle Breite")
	check_equal(BossBarStack.width_for(700.0, 400.0, 1000.0), 440.0, "viel Platz: höchstens 440")
	check_equal(BossBarStack.width_for(800.0, 620.0, 1100.0), 328.0, "schmaler mit 16 px Abstand")
	check_equal(BossBarStack.width_for(640.0, 724.0, 688.0), 280.0, "nie unter 280")
	check_equal(BossBarStack.width_for(960.0, -INF, INF), 440.0, "ohne Nachbarn")


func test_fehlermeldungen_unter_dem_stapel() -> void:
	var errors := _hud.get_error_messages()
	_hud._place_error_messages()
	check_equal(errors.offset_top, Hud.ERROR_MESSAGES_TOP, "ohne Boss an der alten Stelle")
	var boss := _enemy(BOSS)
	var a := _player()
	_engage(boss, [a])
	_stack().refresh()
	# Nur die Leiste: der Stapel endet über den Meldungen, sie bleiben stehen.
	_layout()
	var bottom: float = _stack().get_global_rect().end.y
	check(bottom <= Hud.ERROR_MESSAGES_TOP - Hud.ERROR_MESSAGES_GAP, "nur Leiste: Stapel endet darüber (%s)" % bottom)
	check_equal(errors.offset_top, Hud.ERROR_MESSAGES_TOP, "nur Leiste: Meldungen bleiben")
	# Mit Aura-Symbol (Wutanfall) wird der Stapel höher.
	boss.get_combat().apply_aura(GameData.get_aura(WUT), boss)
	_sync(boss)
	_layout()
	var with_auras: float = _stack().get_global_rect().end.y
	check(with_auras > bottom, "mit Auren höher (%s)" % with_auras)
	check_equal(errors.offset_top, maxf(Hud.ERROR_MESSAGES_TOP, with_auras + Hud.ERROR_MESSAGES_GAP),
			"Meldungen nie über dem Stapel")
	bottom = with_auras
	# Zwei Bosse: der Stapel reicht über die alte Stelle, Meldungen rücken darunter.
	var second := _enemy(BOSS, Vector3(5, 0, 0))
	_engage(second, [a])
	_stack().refresh()
	_layout()
	var lower: float = _stack().get_global_rect().end.y
	check(lower > Hud.ERROR_MESSAGES_TOP, "zwei Balken: Stapel reicht über die alte Stelle (%s)" % lower)
	check_equal(errors.offset_top, lower + Hud.ERROR_MESSAGES_GAP, "Meldungen unter zwei Balken")
	_clear()
	_hud._place_error_messages()
	check_equal(errors.offset_top, Hud.ERROR_MESSAGES_TOP, "ohne Boss wieder oben")
