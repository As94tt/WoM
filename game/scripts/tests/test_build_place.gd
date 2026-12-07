extends TestSuite
## Weltenbauer W2a (#106): Objekte setzen, löschen und kopieren mit
## Rückgängig/Wiederholen, BuildChanges (gesetzt/gelöscht heben sich auf),
## Namen mit Zahl, Strahl aufs Gelände, Werkzeug „Objekte“, Tasten Entf und
## Strg+D, und Ende-zu-Ende auf einer Kopie der Vorlage vorlagen/wolfswiese.tscn
## (Wolfswiese vor #140) unter user://:
## Zaun und drei Bäume setzen, drehen, speichern, neu laden – die Objekte
## sind da, haben Kollision, der Diff enthält nur die neuen Blöcke. Die
## echten Gebiets-Szenen werden nur gelesen (Prüfsumme vorher/nachher).

const SOURCE := "res://scripts/tests/vorlagen/wolfswiese.tscn"
const ZONE_DIR := "res://scenes/world/zones"
const DIR := "user://test_bau_setzen"
const ZAUN := "res://assets/welt/zaeune/zaun.tscn"
const BAUM := "res://assets/welt/baeume/baum_klein.tscn"
const BIG_TREE := "res://scenes/world/props/big_tree.tscn"

var _real_hashes: Dictionary = {}
var _zone: WorldZone = null
var _mode: BuildMode = null
var _copy := ""


func before_all() -> void:
	for f in DirAccess.get_files_at(ZONE_DIR):
		if f.ends_with(".tscn"):
			_real_hashes[f] = FileAccess.get_md5(ZONE_DIR.path_join(f))
	_remove_dir(DIR)


func after_all() -> void:
	_remove_dir(DIR)
	_check_real_files_unchanged()


func _remove_dir(path: String) -> void:
	if not path.begins_with("user://test_") or not DirAccess.dir_exists_absolute(path):
		return
	for sub in DirAccess.get_directories_at(path):
		_remove_dir(path.path_join(sub))
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)


func _check_real_files_unchanged() -> void:
	for f: String in _real_hashes:
		check_equal(FileAccess.get_md5(ZONE_DIR.path_join(f)), _real_hashes[f], "echte Datei %s unverändert" % f)


## Kopie der Wolfswiese unter DIR/sub, als Gebiet im Baum, und ein
## Bau-Modus, der in die Kopie speichert (Schlüssel = Pfad der Kopie).
func _setup(sub: String) -> void:
	var dir := DIR.path_join(sub)
	_remove_dir(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	_copy = dir.path_join("wolfswiese.tscn")
	var f := FileAccess.open(_copy, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(SOURCE))
	f.close()
	var scene := ResourceLoader.load(_copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	_zone = scene.instantiate() as WorldZone
	_zone.scene_file_path = _copy
	tree.root.add_child(_zone)
	_mode = BuildMode.new()
	_mode.editor_check = func() -> bool: return true
	_mode.online_check = func() -> bool: return false
	_mode.saver.backup_dir = dir.path_join("sicherung")
	_mode.saver.check_dir = dir.path_join("pruefung")
	_mode.saver.editor_layout_path = dir.path_join("editor_layout.cfg")
	_mode.saver.refresh_cache = false
	tree.root.add_child(_mode)
	_mode.register_tool(BuildSelectTool.new())
	_mode.register_tool(BuildPlaceTool.new())
	_mode.start()


func _teardown() -> void:
	if is_instance_valid(_mode):
		_mode.stop()
		_mode.free()
	if is_instance_valid(_zone):
		_zone.free()
	_mode = null
	_zone = null
	tree.paused = false


## Gebiets-XZ → Welt-XZ (das Testgebiet liegt im Ursprung).
func _world(x: float, z: float) -> Vector2:
	var p := _zone.global_transform * Vector3(x, 0, z)
	return Vector2(p.x, p.z)


func _node(path: String) -> Node3D:
	return _zone.get_node_or_null(NodePath(path)) as Node3D


func _key(label: int, ctrl := false) -> InputEventKey:
	var event := InputEventKey.new()
	event.pressed = true
	event.ctrl_pressed = ctrl
	if label == KEY_DELETE:
		event.physical_keycode = KEY_DELETE
		event.keycode = KEY_DELETE
	else:
		event.keycode = label
		event.key_label = label
		event.physical_keycode = label
	return event


func test_strahl_aufs_gelaende() -> void:
	var flat := func(_x: float, _z: float) -> float: return 0.0
	var hit: Variant = BuildMode.ray_ground(Vector3(0, 10, 0), Vector3(1, -1, 0), flat)
	check(hit is Vector3 and (hit as Vector3).distance_to(Vector3(10, 0, 0)) < 0.01, "flach: Treffer bei x = 10")
	var raised := func(_x: float, _z: float) -> float: return 2.0
	hit = BuildMode.ray_ground(Vector3(0, 10, 0), Vector3(1, -1, 0), raised)
	check(hit is Vector3 and (hit as Vector3).distance_to(Vector3(8, 2, 0)) < 0.01, "Höhe 2: Treffer früher")
	var hill := func(x: float, _z: float) -> float: return maxf(0.0, 5.0 - absf(x - 20.0))
	hit = BuildMode.ray_ground(Vector3(0, 4, 0), Vector3(1, 0, 0), hill)
	check(hit is Vector3 and absf((hit as Vector3).x - 19.0) < 0.01, "waagerecht in den Hügel")
	check(BuildMode.ray_ground(Vector3(0, 10, 0), Vector3(0, 1, 0), flat) == null, "nach oben: kein Treffer")


func test_setzen_loeschen_kopieren_rueckgaengig() -> void:
	_setup("verlauf")
	var key := _copy
	# Setzen: Props entsteht, Name wie die Szene, ausgewählt, ungespeichert.
	var zaun := _mode.place_scene(ZAUN, _world(-40, 10), deg_to_rad(30))
	check(zaun != null, "Zaun gesetzt")
	check_equal(BuildSelection.node_path_of(zaun), "Props/Zaun", "unter Props, Name wie die Szene")
	check(zaun.owner == _zone, "owner = Gebietswurzel")
	check(BuildSelection.is_selectable(zaun), "auswählbar")
	check(BuildSelection.can_delete(zaun), "löschbar")
	check(_mode.get_selected() == zaun, "danach ausgewählt")
	check_near(zaun.position.x, -40.0, 0.001, "X")
	check_near(BuildSelection.yaw_of(zaun.transform.basis), deg_to_rad(30), 0.001, "Drehung")
	check(_mode.changes.is_added(key, "Props/Zaun"), "als gesetzt gemerkt")
	check_equal(_mode.changes.dirty_node_count(), 1, "1 Objekt ungespeichert")
	check(_mode.history.get_undo_name() == "Zaun setzen", "Verlaufsschritt „Zaun setzen“")
	# Rückgängig / Wiederholen.
	check(_mode.undo(), "Rückgängig")
	check(_node("Props/Zaun") == null, "Zaun weg")
	check(not _mode.changes.has_dirty(), "nichts mehr ungespeichert")
	check(_mode.redo(), "Wiederholen")
	check(_node("Props/Zaun") != null, "Zaun wieder da, gleicher Name")
	check(_mode.changes.is_added(key, "Props/Zaun"), "wieder gesetzt")
	# Drei Bäume: Namen mit Zahl.
	var names: Array[String] = []
	for i in 3:
		var baum := _mode.place_scene(BAUM, _world(-30 + i * 5, 10), 0.0)
		names.append(String(baum.name))
	check_equal(names, ["BaumKlein", "BaumKlein2", "BaumKlein3"] as Array[String], "Namen mit Zahl bei Doppelten")
	check_equal(_mode.changes.dirty_node_count(), 4, "4 Objekte ungespeichert")
	# Gesetztes Objekt löschen: hebt sich auf.
	_mode.select_node(_node("Props/BaumKlein2"))
	check(_mode.delete_selected(), "BaumKlein2 gelöscht")
	check(_node("Props/BaumKlein2") == null, "weg")
	check(not _mode.changes.is_added(key, "Props/BaumKlein2"), "gesetzt und gelöscht heben sich auf")
	check(not _mode.changes.is_removed(key, "Props/BaumKlein2"), "nicht als gelöscht gemerkt")
	check(_mode.get_selected() == null, "Auswahl aufgehoben")
	check(_mode.undo(), "Löschen rückgängig")
	check(_node("Props/BaumKlein2") != null and _mode.changes.is_added(key, "Props/BaumKlein2"), "wieder da und gesetzt")
	# Vorhandenes Objekt aus der Datei löschen.
	_mode.select_node(_node("Buildings/BigTree"))
	check(_mode.delete_selected(), "BigTree gelöscht")
	check(_mode.changes.is_removed(key, "Buildings/BigTree"), "als gelöscht gemerkt")
	check_equal(_mode.unique_name(_zone, "Buildings", BIG_TREE), "BigTree2", "Name des gelöschten bleibt belegt")
	check(_mode.undo(), "Löschen rückgängig")
	var big := _node("Buildings/BigTree")
	check(big != null and not _mode.changes.is_removed(key, "Buildings/BigTree"), "BigTree wieder da")
	check_near(big.position.x, 10.0, 0.001, "an der alten Stelle")
	# Kopieren: 2 m nach Kamera-rechts, gleicher Sammelknoten.
	_mode.get_camera().set_pose(Vector3(10, 30, 30), 0.0, -0.6)
	_mode.select_node(big)
	var copy := _mode.duplicate_selected()
	check(copy != null, "kopiert")
	check_equal(BuildSelection.node_path_of(copy), "Buildings/BigTree2", "Kopie im selben Sammelknoten, Name mit Zahl")
	check_near(copy.global_position.x - big.global_position.x, 2.0, 0.001, "2 m nach Kamera-rechts")
	check_near(copy.global_position.z, big.global_position.z, 0.001, "Z gleich")
	check_equal(copy.scene_file_path, BIG_TREE, "gleiche Szene")
	check(_mode.get_selected() == copy, "Kopie ausgewählt")
	check(_mode.history.get_undo_name() == "BigTree kopieren", "Schritt „BigTree kopieren“")
	check(_mode.undo(), "Kopieren rückgängig")
	check(_node("Buildings/BigTree2") == null, "Kopie weg")
	# Spawns, Punkte, Sammelobjekte: nicht löschbar.
	_mode.select_node(_node("Placeholders/Spawn"))
	check(not _mode.delete_selected(), "Spawn nicht löschbar")
	check(_mode.duplicate_selected() == null, "Spawn nicht kopierbar")
	check(_mode.info_text().contains(BuildMode.NOT_DELETABLE), "Hinweis im Infofeld")
	check(_node("Placeholders/Spawn") != null, "Spawn bleibt")
	# Außerhalb aller Gebiete.
	var messages: Array[String] = []
	_mode.message_shown.connect(func(m: String) -> void: messages.append(m))
	check(_mode.place_scene(ZAUN, Vector2(5000, 5000), 0.0) == null, "außerhalb: nichts gesetzt")
	check(_mode.info_text().contains(BuildMode.OUTSIDE_ZONES), "Hinweis im Infofeld")
	check_equal(messages, [BuildMode.OUTSIDE_ZONES] as Array[String], "Meldung")
	# Alles zurück: sauber.
	while _mode.undo():
		pass
	check(not _mode.changes.has_dirty(), "alles rückgängig: nichts ungespeichert")
	check(_node("Props/Zaun") == null and _node("Buildings/BigTree") != null, "Ausgangszustand")
	_teardown()


func test_tasten_entf_und_strg_d() -> void:
	check(InputMap.has_action(BuildMode.DELETE_ACTION) and InputMap.has_action(BuildMode.DUPLICATE_ACTION),
			"Aktionen build_delete und build_duplicate")
	check_equal(InputLabels.shortcut_for_action(BuildMode.DELETE_ACTION), "Entf", "Beschriftung „Entf“")
	check_equal(InputLabels.shortcut_for_action(BuildMode.DUPLICATE_ACTION), "Strg+D", "Beschriftung „Strg+D“")
	_setup("tasten")
	_mode.select_node(_node("Buildings/BigTree"))
	check(_mode.info_text().contains("Entf löscht · Strg+D kopiert"), "Infofeld nennt die Tasten")
	_mode._unhandled_input(_key(KEY_D, true))
	check(_node("Buildings/BigTree2") != null, "Strg+D kopiert")
	check(_mode.get_camera().is_action_blocked(BuildCamera.ACTION_RIGHT), "D fliegt nicht nach rechts")
	_mode._unhandled_input(_key(KEY_DELETE))
	check(_node("Buildings/BigTree2") == null, "Entf löscht die Kopie")
	_teardown()


func test_werkzeug_objekte() -> void:
	_setup("werkzeug")
	_mode.select_tool(&"objekte")
	var tool := _mode.get_active_tool() as BuildPlaceTool
	check(tool != null, "Werkzeug „Objekte“ gewählt")
	check(tool.get_panel().visible, "Katalog sichtbar")
	check(tool.get_info_text().contains("Objekt im Katalog wählen"), "Infozeile ohne Wahl")
	tool.choose(ZAUN)
	check_equal(tool.get_panel().get_chosen(), ZAUN, "Katalog zeigt die Wahl")
	tool.rotate_preview(1)
	check_near(tool.get_yaw(), -deg_to_rad(15), 0.001, "R dreht die Vorschau 15° nach rechts")
	# Kamera blickt senkrecht auf einen Punkt im Gebiet; Klick in die Mitte.
	var target := _zone.global_transform * Vector3(-60, 0, 20)
	var camera := _mode.get_camera()
	camera.set_pose(target + Vector3(0, 40, 0.01), 0.0, -PI / 2.0 + 0.01)
	var center := camera.unproject_position(target)
	tool.update_mouse(center)
	check(_mode.get_overlay().is_placement_visible(), "Hüllbox-Vorschau sichtbar")
	check(tool.get_target_zone() == _zone, "Ziel: Wolfswiese")
	check(tool.get_info_text().contains("Setzen: Zaun"), "Infozeile mit Objekt")
	var node := tool.click(center)
	check(node != null, "Klick setzt")
	if node != null:
		check(Vector2(node.global_position.x, node.global_position.z).distance_to(Vector2(target.x, target.z)) < 0.5,
				"an der Stelle unter dem Mauszeiger")
		check_near(BuildSelection.yaw_of(node.transform.basis), -deg_to_rad(15), 0.001, "mit der Drehung der Vorschau")
	check_equal(tool.get_chosen(), ZAUN, "Eintrag bleibt gewählt")
	check(tool.handle_cancel(), "Esc hebt die Wahl auf")
	check_equal(tool.get_chosen(), "", "keine Wahl")
	check(not _mode.get_overlay().is_placement_visible(), "Vorschau weg")
	check(tool.handle_cancel(), "Esc hebt dann die Auswahl auf")
	check(not tool.handle_cancel(), "danach beendet Esc den Bau-Modus")
	_mode.select_tool(&"auswahl")
	check(not tool.get_panel().visible, "Katalog nur beim Werkzeug „Objekte“")
	_teardown()


## Zeilen des alten Texts stehen in derselben Reihenfolge im neuen; die
## übrigen neuen Zeilen gibt das Ergebnis zurück.
func _extra_lines(old_text: String, new_text: String) -> Variant:
	var old_lines := old_text.split("\n")
	var extra := PackedStringArray()
	var i := 0
	for line in new_text.split("\n"):
		if i < old_lines.size() and line == old_lines[i]:
			i += 1
		else:
			extra.append(line)
	return extra if i == old_lines.size() else null


func test_ende_zu_ende_zaun_und_drei_baeume() -> void:
	_setup("e2e")
	var old_text := FileAccess.get_file_as_string(_copy)
	var zaun := _mode.place_scene(ZAUN, _world(-45, 30), 0.0)
	_mode.rotate_selected(2)
	var trees: Array[Node3D] = []
	for i in 3:
		trees.append(_mode.place_scene(BAUM, _world(-35 + i * 6, 32), 0.0))
	_mode.select_node(trees[1])
	_mode.rotate_selected(-1)
	var expected := {}
	for node: Node3D in [zaun] + trees:
		expected[BuildSelection.node_path_of(node)] = {"pos": node.position, "yaw": BuildSelection.yaw_of(node.transform.basis)}
	check_near(float(expected["Props/Zaun"]["yaw"]), -deg_to_rad(30), 0.001, "Zaun gedreht")
	var report := _mode.save()
	check(report["ok"] and report["saved"] == 1, "gespeichert: %s" % [report["lines"]])
	check(not _mode.changes.has_dirty(), "danach sauber")
	var new_text := FileAccess.get_file_as_string(_copy)
	var extra: Variant = _extra_lines(old_text, new_text)
	check(extra != null, "alle alten Zeilen unverändert und in derselben Reihenfolge")
	if extra != null:
		for line: String in extra:
			check(line == "" or line.begins_with("[ext_resource type=\"PackedScene\"") \
					or line.begins_with("[node name=") or line.begins_with("transform = Transform3D("),
					"nur neue Blöcke: „%s“" % line)
		check_equal((extra as PackedStringArray).size(), 2 + 2 + 4 * 3, "2 ext_resources, Props, 4 Blöcke")
	check(new_text.contains("[node name=\"Props\" type=\"Node3D\" parent=\".\"]"), "Props angelegt")
	check(new_text.contains("[node name=\"BaumKlein3\" parent=\"Props\" instance=ExtResource("), "dritter Baum")
	# Neu laden: Objekte da, an der Stelle, mit Kollision.
	var scene := ResourceLoader.load(_copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var reloaded := scene.instantiate()
	for node_path: String in expected:
		var node := reloaded.get_node_or_null(NodePath(node_path)) as Node3D
		check(node != null, "%s nach dem Laden da" % node_path)
		if node == null:
			continue
		var want: Dictionary = expected[node_path]
		check(Vector2(node.position.x, node.position.z).distance_to(Vector2(want["pos"].x, want["pos"].z)) < 0.01,
				"%s an der Stelle" % node_path)
		check_near(angle_difference(BuildSelection.yaw_of(node.transform.basis), want["yaw"]), 0.0, 0.001,
				"%s Drehung" % node_path)
		check(AssetCatalog.has_world_collision(node), "%s hat Kollision auf „Welt“ (blockiert das NavMesh)" % node_path)
	check_equal(String(reloaded.get_node(^"Props/Zaun").scene_file_path), ZAUN, "Instanz von zaun.tscn")
	reloaded.free()
	_teardown()
	_check_real_files_unchanged()


func test_loeschen_und_kopieren_speichern() -> void:
	_setup("loeschen")
	var old_text := FileAccess.get_file_as_string(_copy)
	var big := _node("Buildings/BigTree")
	_mode.get_camera().set_pose(Vector3(10, 30, 30), 0.0, -0.6)
	_mode.select_node(big)
	var copy := _mode.duplicate_selected()
	check(copy != null, "kopiert")
	_mode.select_node(big)
	_mode.delete_selected()
	var report := _mode.save()
	check(report["ok"], "gespeichert: %s" % [report["lines"]])
	var text := FileAccess.get_file_as_string(_copy)
	check(not text.contains("[node name=\"BigTree\" "), "BigTree aus der Datei entfernt")
	check(text.contains("[node name=\"BigTree2\" parent=\"Buildings\" instance=ExtResource(\"1_big_tree\")]"),
			"Kopie mit vorhandener ext_resource")
	check(text.contains("id=\"1_big_tree\"]"), "ext_resource bleibt (von der Kopie benutzt)")
	check_equal(text.split("\n").size(), old_text.split("\n").size(), "3 Zeilen weg, 3 dazu")
	# Nach dem Speichern rückgängig: gelöschtes Objekt kommt als neues zurück.
	check(_mode.undo(), "Löschen rückgängig")
	check(_mode.changes.is_added(_copy, "Buildings/BigTree"), "nach dem Speichern: wieder gesetzt")
	check(_mode.undo(), "Kopieren rückgängig")
	check(_mode.changes.is_removed(_copy, "Buildings/BigTree2"), "nach dem Speichern: Kopie wird gelöscht")
	report = _mode.save()
	check(report["ok"], "zweites Speichern: %s" % [report["lines"]])
	text = FileAccess.get_file_as_string(_copy)
	check(text.contains("[node name=\"BigTree\" parent=\"Buildings\""), "BigTree wieder in der Datei")
	check(not text.contains("BigTree2"), "Kopie wieder weg")
	_teardown()
	_check_real_files_unchanged()
