extends TestSuite
## Weltenbauer W3c (#142): Spawner-Vorschau im Bau-Modus.
## - Absicherung: Das Spiel würfelt nach dem Herausziehen der Würfel-Logik
##   (SpawnRoll) mit festem Startwert genau wie vorher (Gegnerart, Stufe,
##   selten, Stelle; Ergebnisse festgeschrieben).
## - Vorschau im Bau-Modus (Trainingsgelände): Kreis, feste Punkte, Route
##   und Kolonne (Anzahl, Stellen, Label „Name, Stufe“), Selten per Chance
##   und per Zeit, ungespeicherte Werte wirken auf die nächste Vorschau,
##   Verschwinden bei Änderung, Abwahl, Speichern, Rückgängig und Löschen,
##   Button bei Eingabe- und Prüffehlern deaktiviert, Meldung ohne Gegner.
## Arbeitet mit Kopien von spawngruppen.csv und training.tscn unter user://
## (eigene Testzeilen); die echten Dateien werden nur gelesen (Prüfsumme
## vorher/nachher).

const SOURCE := "res://scenes/world/zones/training.tscn"
const SPAWN := "res://data/tables/spawngruppen.csv"
const ZONE_DIR := "res://scenes/world/zones"
const TABLE_DIR := "res://data/tables"
const DIR := "user://test_bau_spawner_vorschau"
const TABLE := "spawngruppen"
const EPS := 0.001
## Testzeilen (an die Kopie angehängt): Gewichte, Selten per Chance (mit
## und ohne eigene Stufe), Selten per Zeit.
const TEST_ROWS := [
	"pv_gewichte;trainingsgelaende;bandit:2|banditenschuetze:1|banditenhexer:1;4;6;3;300;ja;;0;0;0;0;;",
	"pv_chance;trainingsgelaende;wolf_jung:1;1;3;4;180;ja;grauschnauze;6;40;0;0;;",
	"pv_chance_ohne_stufe;trainingsgelaende;wolf_jung:1|waldwolf:3;2;2;3;180;nein;grauschnauze;0;50;0;0;;",
	"pv_zeit;trainingsgelaende;waldwolf:1;5;6;2;180;ja;grauschnauze;6;0;1200;2400;;",
]
## Folge von EnemySpawnManager.choose und get_spawn_point mit Startwert 142,
## festgeschrieben gegen den Stand vor #142.
const EXPECTED_ROLLS: Array[String] = [
	"bandit 5 false 40.329 -17.562",
	"bandit 6 false 36.921 -15.348",
	"banditenhexer 6 false 36.116 -18.944",
	"banditenhexer 6 false 35.320 -25.503",
	"banditenhexer 6 false 35.998 -20.312",
	"bandit 5 false 36.390 -24.731",
	"grauschnauze 6 true 44.546 -23.749",
	"wolf_jung 1 false 37.296 -19.021",
	"grauschnauze 6 true 40.082 -23.927",
	"wolf_jung 1 false 43.550 -20.573",
	"wolf_jung 1 false 32.555 -22.060",
	"wolf_jung 3 false 42.188 -21.330",
	"grauschnauze 2 true 33.001 -20.029",
	"grauschnauze 2 true 37.313 -16.276",
	"waldwolf 2 false 34.518 -24.496",
	"waldwolf 2 false 44.261 -20.050",
	"grauschnauze 2 true 47.672 -18.107",
	"waldwolf 2 false 41.437 -27.605",
	"waldwolf 6 false 34.838 -15.636",
	"waldwolf 5 false 33.415 -17.250",
	"waldwolf 6 false 36.135 -26.375",
	"waldwolf 6 false 37.478 -27.341",
	"waldwolf 6 false 35.579 -22.588",
	"grauschnauze 6 true 46.131 -22.659",
]
## Start eines Managers mit Startwert 1421 (Kreis und feste Punkte); im
## Kreis höchstens ein seltener Gegner gleichzeitig.
const EXPECTED_MANAGER: Array[String] = [
	"Kreis wolf_jung 3 false 5.786 2.120",
	"Kreis grauschnauze 6 true 19.049 11.724",
	"Kreis wolf_jung 3 false 16.452 17.323",
	"Kreis wolf_jung 1 false 10.321 3.241",
	"Punkte banditenschuetze 6 false -30.000 5.000",
	"Punkte banditenhexer 6 false -28.000 5.000",
	"Punkte bandit 4 false -26.000 5.000",
]

var _real_hashes: Dictionary = {}
var _table_copy := ""
var _real_data: DataSet = null
var _root: Node3D = null
var _zone: WorldZone = null
var _mode: BuildMode = null


func before_all() -> void:
	for dir: String in [ZONE_DIR, TABLE_DIR]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".tscn") or f.ends_with(".csv"):
				_real_hashes[dir.path_join(f)] = FileAccess.get_md5(dir.path_join(f))
	_remove_dir(DIR)
	DirAccess.make_dir_recursive_absolute(DIR)
	_table_copy = DIR.path_join("spawngruppen.csv")
	var text := FileAccess.get_file_as_string(SPAWN)
	if not text.ends_with("\n"):
		text += "\n"
	text += "\n".join(TEST_ROWS) + "\n"
	var f := FileAccess.open(_table_copy, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	var data := DataSet.load_all(Data.SCHEMA_DIR, Data.TABLE_DIR, {TABLE: _table_copy})
	check(data.is_valid(), "Kopie mit Testzeilen besteht die Datenprüfung")
	_real_data = Data._data
	Data._data = data
	_root = Node3D.new()
	_root.name = "SpawnerPreviewTest"
	tree.root.add_child(_root)


func after_all() -> void:
	_teardown()
	if _real_data != null:
		Data._data = _real_data
	if is_instance_valid(_root):
		_root.free()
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


func _circle_area(group: StringName, radius: float) -> EnemySpawnArea:
	var area := EnemySpawnArea.new()
	area.name = "Bereich"
	area.spawn_group = group
	area.radius = radius
	area.position = Vector3(40, 0, -20)
	_root.add_child(area, true)
	return area


# --- Absicherung: das Spiel würfelt unverändert --------------------------------

## Folge wie im Spiel (choose, dann get_spawn_point) mit festem Startwert.
func _roll_sequence() -> Array[String]:
	var result: Array[String] = []
	var manager := EnemySpawnManager.new()
	manager.set_seed(142)
	for group: StringName in [&"pv_gewichte", &"pv_chance", &"pv_chance_ohne_stufe", &"pv_zeit"]:
		var area := _circle_area(group, 8.0)
		var slot := EnemySpawnManager.Slot.new()
		slot.area = area
		for i in 6:
			slot.rare_timer = group == &"pv_zeit" and i == 5
			var pick := manager.choose(slot)
			var at := area.get_spawn_point(i, manager._rng)
			result.append("%s %d %s %.3f %.3f" % [pick[0], pick[1], pick[2], at.origin.x, at.origin.z])
		area.free()
	manager.free()
	return result


func test_spiel_wuerfelt_unveraendert() -> void:
	var rolls := _roll_sequence()
	check_equal(rolls.size(), EXPECTED_ROLLS.size(), "Anzahl Würfe")
	for i in mini(rolls.size(), EXPECTED_ROLLS.size()):
		check_equal(rolls[i], EXPECTED_ROLLS[i], "Wurf %d" % i)


## SpawnRoll direkt mit Spaltenwerten: dieselben Würfe wie der Manager;
## gesperrter Seltener würfelt keine Chance; Zeit-Platz immer selten.
func test_spawn_roll_mit_spaltenwerten() -> void:
	var values: Dictionary = Data.spawngruppe(&"pv_chance").values
	var manager := EnemySpawnManager.new()
	manager.set_seed(7)
	var area := _circle_area(&"pv_chance", 5.0)
	var slot := EnemySpawnManager.Slot.new()
	slot.area = area
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 20:
		check_equal(SpawnRoll.choose(values, rng, false, false), manager.choose(slot), "Wurf %d wie der Manager" % i)
	area.free()
	manager.free()
	rng.seed = 3
	for i in 30:
		var pick := SpawnRoll.choose(values, rng, true, false)
		check(pick[0] == &"wolf_jung" and not pick[2], "gesperrt: kein Seltener (%s)" % [pick])
	var timer := SpawnRoll.choose(Data.spawngruppe(&"pv_zeit").values, rng, true, true)
	check_equal(timer, [&"grauschnauze", 6, true], "Zeit-Platz: Grauschnauze Stufe 6")
	check(SpawnRoll.has_rare_timer(Data.spawngruppe(&"pv_zeit").values), "pv_zeit hat Zeit-Seltenen")
	check(not SpawnRoll.has_rare_timer(values), "pv_chance nicht")
	check_equal(SpawnRoll.choose({}, rng, false, false), [&"", 1, false], "ohne Werte nichts")
	check_equal(SpawnRoll.pick_weighted({"a": 0, "b": 0}, 0.5), &"", "kein Gewicht über 0")
	check_equal(EnemySpawnManager.pick_weighted({"a": 1, "b": 3}, 0.5), &"b", "Manager reicht weiter")


## Manager im Baum: Start füllt zwei Bereiche (Kreis, feste Punkte) mit
## festem Startwert; Gegner, Stufen und Stellen wie vor #142.
func test_manager_fuellt_unveraendert() -> void:
	var holder := Node3D.new()
	holder.name = "Holder"
	_root.add_child(holder, true)
	var circle := EnemySpawnArea.new()
	circle.name = "Kreis"
	circle.spawn_group = &"pv_chance"
	circle.radius = 10.0
	circle.position = Vector3(10, 0, 10)
	holder.add_child(circle)
	var fixed := EnemySpawnArea.new()
	fixed.name = "Punkte"
	fixed.spawn_group = &"pv_gewichte"
	fixed.radius = 0.0
	fixed.position = Vector3(-30, 0, 5)
	for i in 3:
		var marker := Marker3D.new()
		marker.name = "Punkt%d" % i
		marker.position = Vector3(i * 2.0, 0, 0)
		fixed.add_child(marker)
	holder.add_child(fixed)
	var units := Node3D.new()
	units.name = "Units"
	holder.add_child(units)
	var manager := EnemySpawnManager.new()
	holder.add_child(manager)
	manager.setup(units)
	manager.set_seed(1421)
	manager.start()
	var result: Array[String] = []
	for slot in manager.get_slots():
		var enemy := slot.get_enemy()
		if enemy != null:
			result.append("%s %s %d %s %.3f %.3f" % [slot.area.name, enemy.enemy_id, enemy.level, slot.rare,
					enemy.position.x, enemy.position.z])
	check_equal(result.size(), EXPECTED_MANAGER.size(), "Anzahl Gegner")
	for i in mini(result.size(), EXPECTED_MANAGER.size()):
		check_equal(result[i], EXPECTED_MANAGER[i], "Gegner %d" % i)
	holder.free()


# --- Vorschau im Bau-Modus -----------------------------------------------------

## Kopien unter DIR/sub (Trainingsgelände, spawngruppen.csv), Gebiet im
## Baum, Bau-Modus, der in die Kopien schreibt.
func _setup(sub: String) -> void:
	_teardown()
	var dir := DIR.path_join(sub)
	_remove_dir(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	var scene_copy := dir.path_join("training.tscn")
	var table_copy := dir.path_join("spawngruppen.csv")
	for pair: Array in [[SOURCE, scene_copy], [SPAWN, table_copy]]:
		var f := FileAccess.open(pair[1], FileAccess.WRITE)
		f.store_buffer(FileAccess.get_file_as_bytes(pair[0]))
		f.close()
	var scene := ResourceLoader.load(scene_copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	_zone = scene.instantiate() as WorldZone
	_zone.scene_file_path = scene_copy
	tree.root.add_child(_zone)
	_mode = BuildMode.new()
	_mode.editor_check = func() -> bool: return true
	_mode.online_check = func() -> bool: return false
	_mode.saver.backup_dir = dir.path_join("sicherung")
	_mode.saver.check_dir = dir.path_join("pruefung")
	_mode.saver.editor_layout_path = dir.path_join("editor_layout.cfg")
	_mode.saver.refresh_cache = false
	_mode.table_saver.path_resolver = func(_file: String) -> String: return table_copy
	_mode.table_saver.backup_dir = dir.path_join("sicherung")
	_mode.table_saver.check_dir = dir.path_join("pruefung")
	_mode.table_saver.reload_after_save = false
	tree.root.add_child(_mode)
	_mode.register_tool(BuildSelectTool.new())
	_mode.start()
	_preview().set_seed(142)


func _teardown() -> void:
	if is_instance_valid(_mode):
		_mode.stop()
		_mode.free()
	if is_instance_valid(_zone):
		_zone.free()
	_mode = null
	_zone = null
	tree.paused = false


func _area(area_name: String) -> EnemySpawnArea:
	return _zone.get_node(NodePath("Enemies/" + area_name)) as EnemySpawnArea


func _panel() -> BuildSpawnerPanel:
	return _mode.get_spawner_editor().get_panel()


func _preview() -> BuildSpawnerPreview:
	return _mode.get_spawner_editor().get_preview()


## „Vorschau“ drücken wie mit der Maus.
func _press_preview() -> int:
	var button := _panel().get_preview_button()
	if button.disabled:
		return -1
	button.pressed.emit()
	return _preview().get_capsule_count()


## Anzeigename eines Gegners aus gegner.csv.
func _name(enemy_id: StringName) -> String:
	return str(Data.gegner(enemy_id).get_value("name"))


## Route mit Wegpunkten (lokal zum Bereich) zur Laufzeit anlegen (nicht im
## Verlauf, nur für die Vorschau).
func _add_route(area: EnemySpawnArea, points: Array[Vector3]) -> void:
	var route := Node3D.new()
	route.name = EnemySpawnArea.ROUTE_NODE
	area.add_child(route)
	for i in points.size():
		var marker := Marker3D.new()
		marker.name = "Wegpunkt%d" % (i + 1)
		marker.position = points[i]
		route.add_child(marker)


func test_vorschau_kreis() -> void:
	_setup("kreis")
	var area := _area("Woelfe")
	_mode.select_node(area)
	var button := _panel().get_preview_button()
	check(button.visible and not button.disabled, "Button „Vorschau“ sichtbar und bedienbar")
	check_equal(button.text, "Vorschau", "Beschriftung")
	check_equal(button.tooltip_text, BuildSpawnerPanel.PREVIEW_TIP, "Tooltip")
	check_equal(button.focus_mode, Control.FOCUS_NONE, "kein Fokus")
	check_equal(_panel().get_preview_hint(), "", "vor dem ersten Klick kein Hinweis")
	check_equal(_press_preview(), 4, "Anzahl 4 aus training_woelfe: vier Kapseln")
	var rare := 0
	var wolf := _name(&"wolf_jung")
	var center := Vector2(area.global_position.x, area.global_position.z)
	for entry in _preview().get_entries():
		var at: Transform3D = entry["transform"]
		check(Vector2(at.origin.x, at.origin.z).distance_to(center) <= area.radius + EPS,
				"im Kreis (Radius %s): %s" % [area.radius, at.origin])
		if entry["rare"]:
			rare += 1
			check_equal(entry["text"], "%s, Stufe 6 (selten)" % _name(&"grauschnauze"), "Seltener mit Zusatz")
		else:
			check(entry["text"] in ["%s, Stufe 1" % wolf, "%s, Stufe 2" % wolf, "%s, Stufe 3" % wolf],
					"Label „Name, Stufe“: %s" % entry["text"])
	check(rare <= 1, "höchstens ein Seltener")
	check(_panel().get_preview_hint().begins_with("Vorschau zeigt den ungespeicherten Stand"), "Hinweis nach dem Klick")
	check_equal(_panel().get_preview_rare_text(), "", "kein Zeit-Seltener")
	# Kapseln: Graubox auf Sichtebene 2 mit Label darüber.
	var capsule := _preview().get_child(0)
	var body := capsule.get_node("Koerper") as MeshInstance3D
	var label := capsule.get_node("Name") as Label3D
	check(body.mesh is CapsuleMesh and is_equal_approx((body.mesh as CapsuleMesh).height, 2.0), "Kapsel 2 m")
	check_equal(body.layers, 1 << (WorldZone.DEV_RENDER_LAYER - 1), "Sichtebene 2")
	check_equal(((body.mesh as CapsuleMesh).material as StandardMaterial3D).albedo_color,
			EnemySpawnArea.SPAWN_KIND.color, "Farbe aus spawn.tres")
	check(label.no_depth_test and label.layers == 1 << (WorldZone.DEV_RENDER_LAYER - 1), "Label wie das Debug-Label")
	check(capsule.get_node_or_null("Blick") != null, "Strich in Blickrichtung")
	# Jeder Klick würfelt neu.
	var first := str(_preview().get_entries().map(func(e: Dictionary) -> Vector3: return e["transform"].origin))
	check_equal(_press_preview(), 4, "erneut vier")
	var second := str(_preview().get_entries().map(func(e: Dictionary) -> Vector3: return e["transform"].origin))
	check(first != second, "neu gewürfelt")
	check_equal(_preview().get_child_count(), 4, "alte Kapseln ersetzt")
	check(not _mode.changes.has_dirty(), "nichts ungespeichert")
	_teardown()


func test_vorschau_feste_punkte() -> void:
	_setup("punkte")
	_mode.select_node(_area("Hauptmann"))
	check_equal(_press_preview(), 1, "ein fester Punkt: eine Kapsel")
	var entry: Dictionary = _preview().get_entries()[0]
	var throne := _area("Hauptmann").get_node("Thron") as Marker3D
	check((entry["transform"] as Transform3D).origin.distance_to(throne.global_position) < EPS, "am Thron")
	check_equal(entry["text"], "%s, Stufe 10" % _name(&"banditenhauptmann"), "Name und Stufe")
	_teardown()


func test_vorschau_route_und_kolonne() -> void:
	_setup("route")
	var area := _area("Hexer")
	_add_route(area, [Vector3(0, 0, 6), Vector3(0, 0, -6)])
	_mode.select_node(area)
	# Ungespeichert: Anzahl 3 (gespeichert 1).
	check((_panel().get_field("anzahl") as TableTextField).enter_text("3"), "Anzahl 3")
	check_equal(_press_preview(), 3, "Route: drei Kapseln (ungespeicherte Anzahl)")
	var points := area.get_route_positions()
	var entries := _preview().get_entries()
	for i in entries.size():
		var expected := points[i % points.size()]
		check((entries[i]["transform"] as Transform3D).origin.distance_to(expected) < EPS,
				"Platz %d am Wegpunkt %d" % [i, i % points.size() + 1])
	# Kolonne: gemeinsamer Angriff (ungespeichert) = alle am ersten Wegpunkt, seitlich versetzt.
	_mode.commit_row(TABLE, "training_hexer", {"gemeinsamer_angriff": "ja"})
	check_equal(_preview().get_capsule_count(), 0, "Änderung: Vorschau weg")
	check_equal(_press_preview(), 3, "Kolonne: drei Kapseln")
	for entry in _preview().get_entries():
		var origin := (entry["transform"] as Transform3D).origin
		check(absf(origin.z - points[0].z) < EPS and absf(origin.x - points[0].x) <= EnemySpawnArea.COLUMN_SPAWN_SPREAD + EPS,
				"am ersten Wegpunkt, seitlich versetzt: %s" % origin)
	_teardown()


func test_vorschau_selten_per_zeit() -> void:
	_setup("zeit")
	_mode.select_node(_area("Woelfe"))
	_mode.commit_row(TABLE, "training_woelfe", {"selten_chance": "0", "selten_zeit_min_s": "1200",
			"selten_zeit_max_s": "2400"})
	check_equal(_press_preview(), 4, "vier normale Kapseln")
	for entry in _preview().get_entries():
		check(not entry["rare"], "kein Seltener als Kapsel")
	check_equal(_panel().get_preview_rare_text(), "Selten nach 20–40 min: %s, Stufe 6" % _name(&"grauschnauze"),
			"Zeile des Zeit-Seltenen")
	check_equal(_preview().get_rare_line(), _panel().get_preview_rare_text(), "Zeile aus der Vorschau")
	# Ohne eigene Stufe: Bereich der Gruppe.
	check_equal(BuildSpawnerPreview.rare_timer_text({"selten_gegner": "grauschnauze", "selten_stufe": 0,
			"stufe_min": 1, "stufe_max": 3, "selten_zeit_min_s": 90.0, "selten_zeit_max_s": 90.0}),
			"Selten nach 1,5 min: %s, Stufe 1–3" % _name(&"grauschnauze"), "ohne Stufe, feste Zeit")
	_mode.clear_selection()
	check_equal(_panel().get_preview_rare_text(), "", "Abwahl: Zeile weg")
	_teardown()


func test_ungespeicherte_werte_und_verschwinden() -> void:
	_setup("verschwinden")
	var area := _area("Woelfe")
	_mode.select_node(area)
	check_equal(_press_preview(), 4, "gespeichert: Anzahl 4")
	# Änderung im Panel blendet aus, die neue Vorschau zeigt den neuen Wert.
	check((_panel().get_field("anzahl") as TableTextField).enter_text("2"), "Anzahl 2")
	check_equal(_preview().get_capsule_count(), 0, "Änderung: Vorschau weg")
	check_equal(_panel().get_preview_hint(), "", "Änderung: Hinweis weg")
	check_equal(_press_preview(), 2, "neue Vorschau: zwei Kapseln")
	check_equal(int(Data.spawngruppe(&"training_woelfe").get_value("anzahl")), 4, "Daten unverändert (nicht gespeichert)")
	# Rückgängig.
	_mode.undo()
	check_equal(_preview().get_capsule_count(), 0, "Rückgängig: Vorschau weg")
	check_equal(_press_preview(), 4, "wieder vier")
	# Radius über das Panel.
	check(_panel().get_radius_field().enter_text("3"), "Radius 3")
	check_equal(_preview().get_capsule_count(), 0, "Radius: Vorschau weg")
	_press_preview()
	for entry in _preview().get_entries():
		var at: Transform3D = entry["transform"]
		check(Vector2(at.origin.x - area.global_position.x, at.origin.z - area.global_position.z).length() <= 3.0 + EPS,
				"im neuen Radius")
	# Verschieben.
	var before := BuildSelection.get_value(area)
	_mode.commit_value(area, before, BuildChanges.make_value(float(before["x"]) + 2.0, float(before["z"]), before["yaw"]))
	check_equal(_preview().get_capsule_count(), 0, "Verschieben: Vorschau weg")
	# Abwahl und anderer Bereich.
	_press_preview()
	_mode.clear_selection()
	check_equal(_preview().get_capsule_count(), 0, "Abwahl: Vorschau weg")
	_mode.select_node(area)
	_press_preview()
	_mode.select_node(_area("Hauptmann"))
	check_equal(_preview().get_capsule_count(), 0, "anderer Bereich: Vorschau weg")
	# Speichern.
	_mode.select_node(area)
	_press_preview()
	var report := _mode.save()
	check(report["ok"], "gespeichert: %s" % [report["lines"]])
	check_equal(_preview().get_capsule_count(), 0, "Speichern: Vorschau weg")
	# Löschen.
	_mode.select_node(area)
	_press_preview()
	check(_mode.delete_selected(), "gelöscht")
	check_equal(_preview().get_capsule_count(), 0, "Löschen: Vorschau weg")
	# Ende des Bau-Modus.
	_mode.undo()
	_mode.select_node(_area("Hauptmann"))
	_press_preview()
	_mode.stop()
	check_equal(_preview().get_capsule_count(), 0, "Bau-Modus aus: Vorschau weg")
	_teardown()


func test_button_bei_fehlern_deaktiviert() -> void:
	_setup("fehler")
	_mode.select_node(_area("Woelfe"))
	var button := _panel().get_preview_button()
	var stufe := _panel().get_field("stufe_min") as TableTextField
	check(not stufe.enter_text("abc"), "Eingabefehler")
	check(button.disabled, "Eingabefehler: deaktiviert")
	check_equal(button.tooltip_text, BuildSpawnerPanel.PREVIEW_DISABLED_TIP, "Tooltip nennt den Grund")
	check_equal(_press_preview(), -1, "Klick ohne Wirkung")
	check(stufe.enter_text("2"), "behoben")
	check(not button.disabled, "wieder bedienbar")
	check_equal(button.tooltip_text, BuildSpawnerPanel.PREVIEW_TIP, "normaler Tooltip")
	# Prüffehler: Stufe min 5 > max 3.
	check(stufe.enter_text("5"), "Stufe min 5")
	check(button.disabled, "Prüffehler: deaktiviert")
	check_equal(_mode.get_spawner_editor().show_preview(), 0, "auch direkt keine Vorschau")
	check_equal(_preview().get_capsule_count(), 0, "keine Kapseln")
	check((_panel().get_field("stufe_max") as TableTextField).enter_text("6"), "Stufe max 6")
	check(not button.disabled, "behoben: bedienbar")
	check_equal(_press_preview(), 4, "Vorschau mit Stufe 5–6")
	for entry in _preview().get_entries():
		check(entry["rare"] or int(entry["level"]) in [5, 6], "Stufe 5–6 (ungespeichert): %s" % entry["text"])
	_teardown()


func test_meldung_ohne_gegner() -> void:
	_setup("leer")
	_mode.select_node(_area("Woelfe"))
	# Fehlende IDs lässt die Datenprüfung nicht zu: hier nachgestellt.
	_preview().enemy_row = func(_id: StringName) -> TableRow: return null
	check_equal(_press_preview(), 0, "keine Kapsel")
	check(_mode.info_text().contains(BuildSpawnerEditor.NO_PREVIEW_ENEMIES), "Meldung im Infofeld: %s" % _mode.info_text())
	check(not _panel().get_preview_button().disabled, "Button bleibt aktiv")
	# Ohne Gewicht über 0 bzw. ohne Werte.
	check_equal(_preview().show_for(_area("Woelfe"), {"gegner": {"wolf_jung": 0}, "anzahl": 3}), 0,
			"kein Gewicht über 0: nichts")
	check_equal(_preview().show_for(_area("Woelfe"), {}), 0, "ohne Werte: nichts")
	_teardown()


func test_hoechstens_50_kapseln() -> void:
	_setup("grenze")
	_mode.select_node(_area("Woelfe"))
	check((_panel().get_field("anzahl") as TableTextField).enter_text("80"), "Anzahl 80")
	check_equal(_press_preview(), _mode.settings.spawn_preview_max, "gekappt auf spawn_preview_max")
	check_equal(_mode.settings.spawn_preview_max, 50, "Platzhalter 50 (build_edit.tres)")
	_teardown()
