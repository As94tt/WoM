extends TestSuite
## Weltenbauer W3c (#142): Spawner-Vorschau im Bau-Modus.
## - Absicherung: Das Spiel würfelt nach dem Herausziehen der Würfel-Logik
##   (SpawnRoll) mit festem Startwert genau wie vorher (Gegnerart, Stufe,
##   selten, Stelle; Ergebnisse festgeschrieben).
## Arbeitet mit einer Kopie von spawngruppen.csv unter user:// (eigene
## Testzeilen); die echten Dateien werden nur gelesen (Prüfsumme
## vorher/nachher).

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
