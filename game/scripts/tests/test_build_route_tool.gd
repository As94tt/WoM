extends TestSuite
## Werkzeug „Route“ im Bau-Modus (#146, 146a) auf Kopien von
## banditenlager.tscn und spawngruppen.csv unter user://:
## - vier Wegpunkte an Gruppe1 anlegen, speichern, neu laden, und ein
##   Bandit läuft die gespeicherte Route ab („Fertig, wenn“)
## - ein einzelner Wegpunkt sperrt das Speichern; der letzte gelöschte
##   nimmt „Route“ mit
## - Grenzen: höchstens route_max_points, Mindestabstand, Gebietsgrenze,
##   feste Punkte
## - vorhandene Route der Patrouille: verschieben, anhängen, löschen,
##   Rückgängig/Wiederholen, Speichern über den Patcher
## - Laufweise im Panel (route_modus über commit_property)
## - neuer Spawner mit Route
## - seit #151: Einfügen per Klick auf die Linie (Schlusslinie nur bei
##   Rundlauf, Grenzen), „Früher“/„Später“ und „Route entfernen“ im Panel
##   (je ein Schritt im Verlauf) und „Fertig, wenn“: umsortieren, einfügen,
##   speichern, neu laden, ablaufen; Route entfernen, speichern, neu laden
## Die echten Dateien werden nur gelesen (Prüfsumme vorher/nachher).

const CAMP := "res://scenes/world/zones/banditenlager.tscn"
const SPAWN := "res://data/tables/spawngruppen.csv"
const ZONE_DIR := "res://scenes/world/zones"
const TABLE_DIR := "res://data/tables"
const DIR := "user://test_bau_route_werkzeug"
const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const ENEMY_SCENE := preload("res://scenes/units/enemy.tscn")
const DT := 1.0 / 30.0

var _real_hashes: Dictionary = {}
var _zone: WorldZone = null
var _mode: BuildMode = null
var _tool: BuildRouteTool = null
var _scene_copy := ""
var _table_copy := ""
var _extra: Array[Node] = []
var _counter := 0


func before_all() -> void:
	for dir: String in [ZONE_DIR, TABLE_DIR]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".tscn") or f.ends_with(".csv"):
				_real_hashes[dir.path_join(f)] = FileAccess.get_md5(dir.path_join(f))
	_remove_dir(DIR)


func after_all() -> void:
	_teardown()
	_remove_dir(DIR)
	for path: String in _real_hashes:
		check_equal(FileAccess.get_md5(path), _real_hashes[path], "echte Datei %s unverändert" % path)


func _remove_dir(path: String) -> void:
	if not path.begins_with("user://test_") or not DirAccess.dir_exists_absolute(path):
		return
	for sub in DirAccess.get_directories_at(path):
		_remove_dir(path.path_join(sub))
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)


## Kopien unter DIR/sub, Banditenlager im Baum, Bau-Modus mit den Werkzeugen
## „Auswahl“ und „Route“ (gewählt), der in die Kopien schreibt.
func _setup(sub: String) -> void:
	_teardown()
	var dir := DIR.path_join(sub)
	_remove_dir(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	_scene_copy = dir.path_join("banditenlager.tscn")
	_table_copy = dir.path_join("spawngruppen.csv")
	var f := FileAccess.open(_scene_copy, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(CAMP))
	f.close()
	var t := FileAccess.open(_table_copy, FileAccess.WRITE)
	t.store_buffer(FileAccess.get_file_as_bytes(SPAWN))
	t.close()
	_start_on_copies()


## Bau-Modus auf den vorhandenen Kopien starten (auch nach einem Neustart,
## #151).
func _start_on_copies() -> void:
	var dir := _scene_copy.get_base_dir()
	_zone = _load_zone()
	tree.root.add_child(_zone)
	_mode = BuildMode.new()
	_mode.editor_check = func() -> bool: return true
	_mode.online_check = func() -> bool: return false
	_mode.saver.backup_dir = dir.path_join("sicherung")
	_mode.saver.check_dir = dir.path_join("pruefung")
	_mode.saver.editor_layout_path = dir.path_join("editor_layout.cfg")
	_mode.saver.refresh_cache = false
	var copy := _table_copy
	_mode.table_saver.path_resolver = func(_file: String) -> String: return copy
	_mode.table_saver.backup_dir = dir.path_join("sicherung")
	_mode.table_saver.check_dir = dir.path_join("pruefung")
	_mode.table_saver.reload_after_save = false
	tree.root.add_child(_mode)
	_mode.register_tool(BuildSelectTool.new())
	_tool = BuildRouteTool.new()
	_mode.register_tool(_tool)
	_mode.start()
	_mode.select_tool(&"route")


func _load_zone() -> WorldZone:
	var scene := ResourceLoader.load(_scene_copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var zone := scene.instantiate() as WorldZone
	zone.scene_file_path = _scene_copy
	return zone


func _teardown() -> void:
	for node in _extra:
		if is_instance_valid(node):
			node.free()
	_extra.clear()
	if is_instance_valid(_mode):
		_mode.stop()
		_mode.free()
	if is_instance_valid(_zone):
		_zone.free()
	_mode = null
	_zone = null
	_tool = null
	tree.paused = false


func _area(area_name: String) -> EnemySpawnArea:
	return _zone.get_node_or_null(NodePath("Enemies/" + area_name)) as EnemySpawnArea


## Welt-X/Z des Bereichs plus Versatz.
static func _at(area: EnemySpawnArea, dx: float, dz: float) -> Vector2:
	return Vector2(area.global_position.x + dx, area.global_position.z + dz)


static func _names(area: EnemySpawnArea) -> PackedStringArray:
	var result := PackedStringArray()
	for marker in BuildSelection.route_markers(area):
		result.append(String(marker.name))
	return result


# --- Hilfen fürs Ablaufen (wie test_enemy_patrol.gd) ------------------------------

func _player(at: Vector3) -> PlayerCharacter:
	_counter += 1
	var player: PlayerCharacter = PLAYER_SCENE.instantiate()
	player.name = str(1460 + _counter)
	player.display_name = "Routenwanderer%d" % _counter
	player.race_id = &"human"
	player.class_id = &"warrior"
	var c := CharacterData.new()
	c.character_name = player.display_name
	c.race_id = &"human"
	c.class_id = &"warrior"
	c.level = 20
	player.setup_from_info(NetPlayerInfo.from_character(1460 + _counter, c))
	player.position = at
	tree.root.add_child(player)
	_extra.append(player)
	return player


func _bandit(route: PackedVector3Array, loop: bool) -> Enemy:
	_counter += 1
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	enemy.name = "RoutenBandit%d" % _counter
	enemy.enemy_id = &"bandit"
	enemy.level = 5
	enemy.position = route[0]
	tree.root.add_child(enemy)
	_extra.append(enemy)
	enemy.ability_ids = PackedStringArray()
	var ai := enemy.get_ai()
	ai.set_seed(1460 + _counter)
	ai.set_home(enemy.global_transform)
	ai.set_route(route, loop, 0)
	ai.refresh_activity()
	return enemy


func _tick() -> void:
	for unit in Unit.all_units(tree):
		if unit.get_combat() != null:
			unit.get_combat()._process(DT)
	for unit in Unit.all_units(tree):
		if unit is Enemy and (unit as Enemy).get_ai() != null:
			(unit as Enemy).get_ai().step(DT)


# --- Tests -------------------------------------------------------------------------

func test_vier_wegpunkte_speichern_und_ablaufen() -> void:
	_setup("vier")
	var area := _area("Gruppe1")
	check(BuildSelection.has_radius_handle(area) and not area.has_route(), "Gruppe1 ist ein Kreis")
	check_equal(_tool.get_info_text(), BuildRouteTool.NO_SELECTION, "ohne Auswahl: Hinweis")
	_mode.select_node(area)
	var corners := [_at(area, -8, -8), _at(area, 8, -8), _at(area, 8, 8), _at(area, -8, 8)]
	for xz: Vector2 in corners:
		check(_tool.add_point_at(xz), "Wegpunkt bei %s gesetzt" % xz)
	check_equal(_names(area), PackedStringArray(["Wegpunkt1", "Wegpunkt2", "Wegpunkt3", "Wegpunkt4"]), "Namen")
	check(area.has_route(), "Route mit vier Wegpunkten")
	check_equal(_tool.get_active_point(), 3, "neuer Wegpunkt aktiv")
	check_equal(_mode.get_overlay().get_active_route_point(), 3, "aktiver Wegpunkt im Overlay")
	check_equal(_mode.get_overlay().get_route_label_texts(), PackedStringArray(["1", "2", "3", "4"]), "Nummern")
	check_equal(_mode.get_overlay().get_rings_for(area).size(), 4, "ein Kreis je Wegpunkt")
	check_equal(_mode.get_overlay().get_route_lines_for(area).size(), 3, "hin und zurück: drei Strecken")
	check(not BuildSelection.has_radius_handle(area), "kein Radius-Griff mehr")
	var panel := _mode.get_spawner_editor().get_panel()
	check(panel.get_radius_hint().begins_with("Route (4 Wegpunkte, hin und zurück): kein Radius, die Gegner beginnen"),
			"Panel-Hinweis: %s" % panel.get_radius_hint())
	check(panel.is_route_mode_visible(), "Laufweise sichtbar")
	check(_mode.info_text().contains("Route (4 Wegpunkte, hin und zurück)"), "Infofeld")
	var report := _mode.save()
	check(report["ok"], "gespeichert: %s" % [report["lines"]])
	var text := FileAccess.get_file_as_string(_scene_copy)
	check(text.contains("[node name=\"Route\" type=\"Node3D\" parent=\"Enemies/Gruppe1\"]"), "Route in der Datei")
	check(text.contains("[node name=\"Wegpunkt4\" type=\"Marker3D\" parent=\"Enemies/Gruppe1/Route\"]"), "Wegpunkt4")
	check(not _mode.has_unsaved(), "danach sauber")
	_teardown()
	# Neu laden (wie nach einem Neustart) und die Route ablaufen lassen.
	_zone = _load_zone()
	tree.root.add_child(_zone)
	var loaded := _area("Gruppe1")
	check(loaded != null and loaded.has_route(), "neu geladen: Route")
	if loaded == null or not loaded.has_route():
		_teardown()
		return
	var route := loaded.get_route_positions()
	check_equal(route.size(), 4, "vier Wegpunkte")
	check(Vector2(route[2].x, route[2].z).is_equal_approx(corners[2]), "Wegpunkt 3 an der gesetzten Stelle")
	# Kolonne (#148): seitlich bis COLUMN_SPAWN_SPREAD versetzt.
	check(loaded.get_spawn_point(0, RandomNumberGenerator.new()).origin.distance_to(route[0])
			<= EnemySpawnArea.COLUMN_SPAWN_SPREAD + 0.01, "Platz 0 erscheint am ersten Wegpunkt")
	var flat := PackedVector3Array()
	for p in route:
		flat.append(Vector3(p.x, 0.0, p.z))
	_player(flat[0] + Vector3(30, 0, 0))
	var bandit := _bandit(flat, loaded.route_modus == EnemySpawnArea.RouteMode.RUNDLAUF)
	var visits: Array[int] = [bandit.get_ai().route_index]
	for i in roundi(90.0 / DT):
		_tick()
		if bandit.get_ai().route_index != visits[visits.size() - 1]:
			visits.append(bandit.get_ai().route_index)
		if visits.size() >= 5:
			break
	check(visits.size() >= 5, "mindestens fünf Wegpunkte erreicht (%s)" % [visits])
	check_equal(visits.slice(0, 5), [0, 1, 2, 3, 2], "läuft die gespeicherte Route hin und zurück ab")
	_teardown()


func test_einzelner_wegpunkt_sperrt_speichern() -> void:
	_setup("einzeln")
	var area := _area("Gruppe2")
	_mode.select_node(area)
	check(_tool.add_point_at(_at(area, 5, 0)), "ein Wegpunkt")
	check(not area.has_route() and BuildSelection.has_radius_handle(area), "noch keine Route, Radius gilt")
	check(_mode.get_overlay().is_route_single_ring_visible(), "Kreis um den einzelnen Wegpunkt")
	check_equal(_mode.get_overlay().get_route_label_texts(), PackedStringArray(["1"]), "Nummer 1")
	var panel := _mode.get_spawner_editor().get_panel()
	check_equal(panel.get_radius_hint(), BuildSelection.ROUTE_INCOMPLETE, "Panel-Hinweis")
	check(panel.get_radius_field().visible, "Radius-Feld bleibt")
	check(not panel.is_route_mode_visible(), "keine Laufweise")
	check(panel.get_check_text().contains("Route unvollständig: Enemies/Gruppe2"), "Prüfzeile: %s" % panel.get_check_text())
	check(_mode.get_save_button().disabled, "Speichern gesperrt")
	var before := FileAccess.get_md5(_scene_copy)
	var report := _mode.save()
	check(not report["ok"], "nicht gespeichert")
	check(String(report["lines"][0]).begins_with("Nicht gespeichert: Route unvollständig"), "Grund: %s" % [report["lines"]])
	check_equal(FileAccess.get_md5(_scene_copy), before, "Datei unverändert")
	# Zweiter Wegpunkt: Route, Speichern frei.
	check(_tool.add_point_at(_at(area, -5, 0)), "zweiter Wegpunkt")
	check(area.has_route() and _mode.is_check_ok() and not _mode.get_save_button().disabled, "Speichern frei")
	# Beide löschen: der letzte nimmt „Route“ mit, nichts mehr ungespeichert.
	check(_tool.delete_active(), "Wegpunkt 2 gelöscht")
	check_equal(_tool.get_active_point(), -1, "kein aktiver Wegpunkt")
	check(_tool.handle_delete(), "Entf ohne aktiven Wegpunkt: verbraucht (Hinweis)")
	check(_area("Gruppe2") != null, "der Spawner bleibt")
	check(_mode.info_text().contains("Erst einen Wegpunkt anklicken"), "Hinweis im Infofeld")
	_tool._set_active(0)
	check(_tool.handle_delete(), "Wegpunkt 1 gelöscht")
	check(area.get_route_node() == null, "Route entfällt")
	check(not _mode.has_unsaved(), "wieder wie in der Datei")
	check(not _mode.get_overlay().is_route_single_ring_visible(), "kein Einzelkreis")
	# Esc: zuerst die Auswahl, dann nichts mehr (Bau-Modus endet).
	check(_tool.handle_cancel(), "Esc hebt die Auswahl auf")
	check(_mode.get_selected() == null, "keine Auswahl")
	check(not _tool.handle_cancel(), "Esc ohne Auswahl: nichts zu tun")
	_teardown()


func test_grenzen() -> void:
	_setup("grenzen")
	_mode.settings = _mode.settings.duplicate()
	_mode.settings.route_max_points = 5
	var area := _area("Gruppe3")
	_mode.select_node(area)
	for i in 5:
		check(_tool.add_point_at(_at(area, -8 + i * 2.0, 0)), "Wegpunkt %d" % (i + 1))
	check(not _tool.add_point_at(_at(area, 6, 6)), "sechster abgelehnt")
	check(_mode.info_text().contains("Höchstens 5 Wegpunkte je Route."), "Hinweis Höchstzahl")
	_tool._set_active(4)
	check(_tool.delete_active(), "einer weniger")
	# Mindestabstand 1 m zum letzten.
	check(not _tool.add_point_at(_at(area, -1.5, 0.3)), "zu nah am Nachbarn abgelehnt")
	check(_mode.info_text().contains("mindestens 1,0 m Abstand"), "Hinweis Abstand: %s" % _mode.info_text())
	check(not _tool.move_point_to(1, _at(area, -7.5, 0)), "Verschieben zu nah an Wegpunkt 1 abgelehnt")
	# Gebietsgrenze: weit draußen wird an den Rand geklemmt.
	check(_tool.add_point_at(Vector2(5000, area.global_position.z)), "draußen gesetzt (geklemmt)")
	var last := BuildSelection.route_markers(area)[4]
	check_near(last.global_position.x, _zone.get_rect().end.x, 0.01, "an der Gebietsgrenze")
	check_equal(last.position.y, 0.0, "Höhe 0")
	# Feste Punkte: keine Route.
	var fixed := _area("Gruppe2")
	var point := Marker3D.new()
	point.name = "Fest"
	fixed.add_child(point)
	_mode.select_node(fixed)
	check(not BuildSelection.can_have_route(fixed), "feste Punkte: keine Route")
	check_equal(_tool.get_info_text(), BuildSelection.ROUTE_FIXED_POINTS, "Infofeld")
	check(not _tool.add_point_at(_at(fixed, 5, 5)), "nicht gesetzt")
	check(fixed.get_route_node() == null, "keine Route entstanden")
	fixed.remove_child(point)
	point.free()
	_teardown()


func test_vorhandene_route_verschieben_loeschen_rueckgaengig() -> void:
	_setup("vorhanden")
	var area := _area("Patrouille")
	_mode.select_node(area)
	check_equal(_names(area), PackedStringArray(["Sued", "Nord"]), "Route aus der Datei")
	var north := BuildSelection.route_markers(area)[1].global_position
	check(_tool.move_point_to(1, Vector2(north.x + 5, north.z)), "Nord verschoben")
	check_near(BuildSelection.route_markers(area)[1].position.x, 5.0, 0.001, "Nord lokal X 5")
	check(_tool.add_point_at(_at(area, 14, -35)), "Wegpunkt angehängt")
	_tool._set_active(0)
	check(_tool.delete_active(), "Sued gelöscht")
	check_equal(_names(area), PackedStringArray(["Nord", "Wegpunkt1"]), "Nord, Wegpunkt1")
	check(_mode.has_unsaved(), "ungespeichert")
	# Rückgängig bis zum Dateistand, dann wiederholen.
	for i in 3:
		check(_mode.undo(), "Rückgängig %d" % (i + 1))
	check_equal(_names(area), PackedStringArray(["Sued", "Nord"]), "wieder Sued, Nord")
	check_near(BuildSelection.route_markers(area)[1].position.x, 0.0, 0.001, "Nord wieder an der alten Stelle")
	check(not _mode.has_unsaved(), "sauber nach Rückgängig")
	for i in 3:
		check(_mode.redo(), "Wiederholen %d" % (i + 1))
	check_equal(_names(area), PackedStringArray(["Nord", "Wegpunkt1"]), "wiederholt")
	var report := _mode.save()
	check(report["ok"], "gespeichert: %s" % [report["lines"]])
	var text := FileAccess.get_file_as_string(_scene_copy)
	check(not text.contains("name=\"Sued\""), "Sued aus der Datei")
	check(text.contains("transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 5, 0, -35)"), "Nord verschoben gespeichert")
	check(text.contains("[node name=\"Wegpunkt1\" type=\"Marker3D\" parent=\"Enemies/Patrouille/Route\"]"), "Wegpunkt1")
	# Nach dem Speichern: der nächste freie Name, dann erneut speichern.
	check(_tool.add_point_at(_at(area, 14, 0)), "noch einer")
	check_equal(_names(area)[2], "Wegpunkt2", "Name Wegpunkt2")
	check(_mode.save()["ok"], "erneut gespeichert")
	var zone := (ResourceLoader.load(_scene_copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate()
	var loaded := zone.get_node_or_null(^"Enemies/Patrouille") as EnemySpawnArea
	check(loaded != null and loaded.get_route_points().size() == 3, "neu geladen: drei Wegpunkte")
	zone.free()
	_teardown()


func test_laufweise_im_panel() -> void:
	_setup("laufweise")
	var area := _area("Patrouille")
	_mode.select_node(area)
	var panel := _mode.get_spawner_editor().get_panel()
	check(panel.is_route_mode_visible(), "Laufweise sichtbar")
	check_equal(panel.get_route_mode_field().get_text(), "0", "hin und zurück")
	check_equal(panel.get_route_mode_field().get_ids(), PackedStringArray(["0", "1"]), "zwei Einträge")
	check(panel.get_route_mode_field().choose("1"), "Rundlauf gewählt")
	check_equal(area.route_modus, EnemySpawnArea.RouteMode.RUNDLAUF, "Rundlauf gesetzt")
	check_equal(_mode.get_overlay().get_route_lines_for(area).size(), 2, "Rundlauf: zwei Strecken")
	check(panel.get_radius_hint().contains("Rundlauf"), "Hinweis nennt Rundlauf")
	var report := _mode.save()
	check(report["ok"], "gespeichert: %s" % [report["lines"]])
	check(FileAccess.get_file_as_string(_scene_copy).contains("radius = 4.0\nroute_modus = 1\n"), "route_modus in der Datei")
	_mode.undo()
	check_equal(area.route_modus, EnemySpawnArea.RouteMode.HIN_UND_ZURUECK, "Rückgängig")
	check_equal(panel.get_route_mode_field().get_text(), "0", "Panel zeigt wieder hin und zurück")
	_teardown()


func test_neuer_spawner_mit_route() -> void:
	_setup("neu")
	var area := _mode.place_spawner("bandit", Vector2(40, -40))
	check(area != null, "Spawner gesetzt")
	if area == null:
		_teardown()
		return
	check(_tool.add_point_at(_at(area, 0, -6)), "Wegpunkt 1")
	check(_tool.add_point_at(_at(area, 0, 6)), "Wegpunkt 2")
	var added := _mode.changes.get_added(_scene_copy)
	check(added.size() == 1 and (added[0].get("route", {}).get("points", []) as Array).size() == 2,
			"get_added mit Route")
	check(_mode.changes.get_route_changes(_scene_copy).is_empty(), "keine Patcher-Änderung für neue Bereiche")
	var report := _mode.save()
	check(report["ok"], "gespeichert: %s" % [report["lines"]])
	var node_path := BuildSelection.node_path_of(area)
	var zone := (ResourceLoader.load(_scene_copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate()
	var loaded := zone.get_node_or_null(NodePath(node_path)) as EnemySpawnArea
	check(loaded != null and loaded.has_route(), "neu geladen: neuer Spawner mit Route")
	zone.free()
	_teardown()


# --- Reihenfolge, Einfügen, Route entfernen (#151) ----------------------------------

## Verbindungslinie unter einem Strahl senkrecht von oben auf Welt-X/Z.
func _segment_at(area: EnemySpawnArea, world_xz: Vector2) -> Dictionary:
	return BuildSelection.route_segment_hit(area, Vector3(world_xz.x, 200.0, world_xz.y), Vector3.DOWN, _mode.settings)


func test_einfuegen_auf_der_linie() -> void:
	_setup("einfuegen")
	var area := _area("Patrouille")
	_mode.select_node(area)
	check(_tool.get_info_text().contains(BuildRouteTool.INSERT_HINT), "Infofeld nennt Einfügen: %s" % _tool.get_info_text())
	# Linie Sued (z 35) → Nord (z −35); Klick 0,3 m daneben.
	var hit := _segment_at(area, _at(area, 0.3, 0))
	check_equal(hit.get("index", -1), 1, "Linie 1 → 2 getroffen")
	check(not bool(hit.get("closing", true)), "keine Schlusslinie")
	check(_segment_at(area, _at(area, 3, 0)).is_empty(), "3 m daneben: keine Linie")
	check(_tool.insert_point_at(int(hit.get("index", 1)), _at(area, 0.3, 0), bool(hit.get("closing", false))), "eingefügt")
	check_equal(_names(area), PackedStringArray(["Sued", "Wegpunkt1", "Nord"]), "Wegpunkt1 an Stelle 2")
	check_equal(_tool.get_active_point(), 1, "eingefügter Wegpunkt aktiv")
	check_equal(_mode.get_overlay().get_route_label_texts(), PackedStringArray(["1", "2", "3"]), "Nummern")
	check(_mode.history.get_undo_name().contains("Wegpunkt1 einfügen"), "Verlauf: %s" % _mode.history.get_undo_name())
	# Mindestabstand zu beiden Nachbarn.
	check(not _tool.insert_point_at(1, _at(area, 0, 34.5)), "zu nah an Sued abgelehnt")
	check(not _tool.insert_point_at(2, _at(area, 0.3, 0.5)), "zu nah an Wegpunkt1 abgelehnt")
	check(_mode.info_text().contains("mindestens 1,0 m Abstand"), "Hinweis Abstand")
	# Hin und zurück: keine Schlusslinie.
	var outside := _at(area, -20, 0)
	check(_tool.add_point_at(outside), "vierter Wegpunkt außen")
	var closing_mid := (outside + _at(area, 0, 35)) * 0.5
	check(_segment_at(area, closing_mid).is_empty(), "hin und zurück: Schlusslinie zählt nicht")
	check(_mode.get_spawner_editor().get_panel().get_route_mode_field().choose("1"), "Rundlauf")
	var closing := _segment_at(area, closing_mid)
	check_equal(closing.get("index", -1), 4, "Rundlauf: Schlusslinie getroffen")
	check(bool(closing.get("closing", false)), "als Schlusslinie erkannt")
	check(_tool.insert_point_at(4, closing_mid, true), "auf der Schlusslinie eingefügt")
	check_equal(_names(area)[4], "Wegpunkt3", "hinten, nächste freie Zahl")
	check(not _tool.insert_point_at(5, _at(area, 0, 34.6), true), "Schlusslinie: zu nah am ersten abgelehnt")
	# Höchstzahl gilt auch beim Einfügen.
	_mode.settings = _mode.settings.duplicate()
	_mode.settings.route_max_points = 5
	check(not _tool.insert_point_at(1, _at(area, 0, 20)), "sechster abgelehnt")
	check(_mode.info_text().contains("Höchstens 5 Wegpunkte"), "Hinweis Höchstzahl")
	_teardown()


func test_frueher_spaeter_im_panel() -> void:
	_setup("reihenfolge")
	var area := _area("Patrouille")
	_mode.select_node(area)
	var panel := _mode.get_spawner_editor().get_panel()
	check(_tool.add_point_at(_at(area, 12, 0)), "dritter Wegpunkt")
	check(panel.is_route_edit_visible(), "Zeile Früher/Später/Route entfernen sichtbar")
	check(not panel.get_earlier_button().disabled, "Wegpunkt 3 aktiv: Früher geht")
	check(panel.get_later_button().disabled, "am Ende: Später ausgegraut")
	_tool._set_active(-1)
	check(panel.get_earlier_button().disabled and panel.get_later_button().disabled, "ohne aktiven: beide ausgegraut")
	_tool._set_active(0)
	check(panel.get_earlier_button().disabled and not panel.get_later_button().disabled, "erster: nur Später")
	panel.get_later_button().pressed.emit()
	check_equal(_names(area), PackedStringArray(["Nord", "Sued", "Wegpunkt1"]), "Sued eine Stelle später")
	check_equal(_tool.get_active_point(), 1, "Sued bleibt aktiv")
	check_equal(_mode.get_overlay().get_active_route_point(), 1, "Overlay: aktiver Wegpunkt 2")
	panel.get_later_button().pressed.emit()
	check_equal(_names(area), PackedStringArray(["Nord", "Wegpunkt1", "Sued"]), "noch eine Stelle später")
	check(panel.get_later_button().disabled, "jetzt am Ende")
	panel.get_earlier_button().pressed.emit()
	check_equal(_names(area), PackedStringArray(["Nord", "Sued", "Wegpunkt1"]), "eine Stelle früher")
	check(_mode.history.get_undo_name().contains("Sued früher"), "Verlauf: %s" % _mode.history.get_undo_name())
	# Jeder Klick ein eigener Schritt.
	check(_mode.undo(), "Rückgängig 1")
	check_equal(_names(area), PackedStringArray(["Nord", "Wegpunkt1", "Sued"]), "nach Rückgängig 1")
	check(_mode.undo() and _mode.undo(), "Rückgängig 2 und 3")
	check_equal(_names(area), PackedStringArray(["Sued", "Nord", "Wegpunkt1"]), "wieder die alte Reihenfolge")
	# Umsortieren prüft keinen Abstand: zwei nahe Punkte dürfen Nachbarn werden.
	check(_tool.add_point_at(_at(area, 12, 1.2)), "vierter, 1,2 m neben Wegpunkt1")
	_tool._set_active(3)
	check(_tool.move_active(-1) and _tool.move_active(-1), "zwei Stellen nach vorn")
	check_equal(_names(area), PackedStringArray(["Sued", "Wegpunkt2", "Nord", "Wegpunkt1"]), "umsortiert ohne Abstandsprüfung")
	# Außerhalb des Werkzeugs „Route“ kein aktiver Wegpunkt: beide aus.
	_mode.select_tool(&"auswahl")
	check(panel.get_earlier_button().disabled and panel.get_later_button().disabled, "anderes Werkzeug: ausgegraut")
	check(panel.is_route_edit_visible(), "Route entfernen bleibt sichtbar")
	_teardown()


func test_route_entfernen_im_panel() -> void:
	_setup("entfernen")
	var area := _area("Patrouille")
	_mode.select_node(area)
	var panel := _mode.get_spawner_editor().get_panel()
	check(panel.get_route_mode_field().choose("1"), "Rundlauf")
	_mode.select_tool(&"auswahl")
	check(panel.is_route_edit_visible(), "auch im Werkzeug „Auswahl“ sichtbar")
	panel.get_remove_route_button().pressed.emit()
	check(area.get_route_node() == null and not area.has_route(), "Route samt Wegpunkten weg")
	check(BuildSelection.has_radius_handle(area), "wieder ein Kreis")
	check_equal(area.route_modus, EnemySpawnArea.RouteMode.RUNDLAUF, "route_modus bleibt stehen")
	check(not panel.is_route_edit_visible(), "ohne Wegpunkt: Zeile weg")
	check(panel.get_radius_field().visible, "Radius-Feld wieder da")
	check_equal(_mode.history.get_undo_name(), "Patrouille: Route entfernen", "ein Schritt im Verlauf")
	check(_mode.undo(), "Rückgängig")
	check_equal(_names(area), PackedStringArray(["Sued", "Nord"]), "Route zurück")
	check(_mode.redo(), "Wiederholen")
	check(area.get_route_node() == null, "wieder entfernt")
	# Unvollständige Route (1 Wegpunkt) lässt sich auch entfernen.
	var group := _area("Gruppe2")
	_mode.select_node(group)
	_mode.select_tool(&"route")
	check(_tool.add_point_at(_at(group, 4, 0)), "ein Wegpunkt")
	check(panel.is_route_edit_visible(), "ab einem Wegpunkt sichtbar")
	panel.get_remove_route_button().pressed.emit()
	check(group.get_route_node() == null, "einzelner Wegpunkt entfernt")
	check(not "\n".join(_mode.get_check_lines()).contains("Gruppe2"), "keine Sperre wegen Gruppe2")
	var report := _mode.save()
	check(report["ok"], "gespeichert: %s" % [report["lines"]])
	var text := FileAccess.get_file_as_string(_scene_copy)
	check(not text.contains("Enemies/Patrouille/Route") and not text.contains("parent=\"Enemies/Patrouille\"]\n\n"),
			"Route der Patrouille aus der Datei")
	check(text.contains("route_modus = 1"), "route_modus steht weiter in der Datei")
	_teardown()


## „Fertig, wenn“ (#151): Reihenfolge ändern, einen Punkt dazwischen einfügen,
## speichern, neu laden (wie Neustart), der Gegner läuft die neue Route ab;
## danach die Route entfernen, speichern, neu laden: wieder ein Kreis.
func test_umsortieren_einfuegen_speichern_ablaufen_entfernen() -> void:
	_setup("fertig")
	var area := _area("Patrouille")
	_mode.select_node(area)
	_tool._set_active(1)
	check(_tool.move_active(-1), "Nord früher")
	var hit := _segment_at(area, _at(area, 0, 0))
	check_equal(hit.get("index", -1), 1, "Linie Nord → Sued getroffen")
	check(_tool.insert_point_at(int(hit.get("index", 1)), _at(area, 0.2, 0)), "Wegpunkt dazwischen")
	check(_tool.move_point_to(1, _at(area, 10, 0)), "eingefügten zur Seite gezogen")
	check_equal(_names(area), PackedStringArray(["Nord", "Wegpunkt1", "Sued"]), "Nord, Wegpunkt1, Sued")
	var report := _mode.save()
	check(report["ok"], "gespeichert: %s" % [report["lines"]])
	_teardown()
	_zone = _load_zone()
	tree.root.add_child(_zone)
	var loaded := _area("Patrouille")
	check(loaded != null and loaded.get_route_points().size() == 3, "neu geladen: drei Wegpunkte")
	if loaded == null or loaded.get_route_points().size() != 3:
		_teardown()
		return
	var names := PackedStringArray()
	for point in loaded.get_route_points():
		names.append(String(point.name))
	check_equal(names, PackedStringArray(["Nord", "Wegpunkt1", "Sued"]), "Reihenfolge aus der Datei")
	var route := loaded.get_route_positions()
	check(Vector2(route[1].x, route[1].z).is_equal_approx(_at(loaded, 10, 0)), "Wegpunkt1 an der gezogenen Stelle")
	var flat := PackedVector3Array()
	for p in route:
		flat.append(Vector3(p.x, 0.0, p.z))
	_player(flat[0] + Vector3(40, 0, 0))
	var bandit := _bandit(flat, false)
	var visits: Array[int] = [bandit.get_ai().route_index]
	for i in roundi(120.0 / DT):
		_tick()
		if bandit.get_ai().route_index != visits[visits.size() - 1]:
			visits.append(bandit.get_ai().route_index)
		if visits.size() >= 4:
			break
	check_equal(visits.slice(0, 4), [0, 1, 2, 1], "läuft Nord → Wegpunkt1 → Sued und zurück")
	_teardown()
	# Route entfernen, speichern, neu laden.
	_start_on_copies()
	var again := _area("Patrouille")
	_mode.select_node(again)
	check(_mode.remove_route(again), "Route entfernt")
	var removed := _mode.save()
	check(removed["ok"], "gespeichert: %s" % [removed["lines"]])
	_teardown()
	_zone = _load_zone()
	tree.root.add_child(_zone)
	var circle := _area("Patrouille")
	check(circle != null and circle.get_route_node() == null and not circle.has_route(), "neu geladen: keine Route")
	check(circle != null and BuildSelection.has_radius_handle(circle), "wieder ein Kreis")
	_teardown()
