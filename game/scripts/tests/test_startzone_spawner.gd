extends TestSuite
## Gegner der Startzone (#140): In den Gebiets-Szenen stehen Spawnbereiche
## (Enemies, EnemySpawnArea) statt Platzhalter-Pfosten. Je Gebiet wird die
## echte Szene geladen und ein EnemySpawnManager gestartet wie beim Start der
## Welt (ohne Netzwerk ist die eigene Instanz der Host). Geprüft werden Art,
## Stufe und Anzahl der erzeugten Gegner je Bereich, dass kein Gegner-Pfosten
## (Spawn, Gegner, Boss) mehr übrig ist und dass die Wolfsquests weiter
## erfüllbar sind.

const ZONE_DIR := "res://scenes/world/zones"
const SPAWN_KIND := preload("res://data/world/placeholders/spawn.tres")
const ENEMY_KIND := preload("res://data/world/placeholders/enemy.tres")
const BOSS_KIND := preload("res://data/world/placeholders/boss.tres")

## Erwartung je Gebiets-Szene: Knotenpfad des Spawnbereichs →
## [Spawngruppe, Anzahl Gegner beim Start, erlaubte Gegner, Stufe min, Stufe max].
const EXPECTED := {
	"wolfswiese.tscn": {
		"Enemies/JungeWoelfe": [&"wolfswiese_junge_woelfe", 3, [&"wolf_jung"], 1, 3],
		"Enemies/JungeWoelfe2": [&"wolfswiese_junge_woelfe", 3, [&"wolf_jung"], 1, 3],
		"Enemies/JungeWoelfe3": [&"wolfswiese_junge_woelfe", 3, [&"wolf_jung"], 1, 3],
		"Enemies/JungeWoelfe4": [&"wolfswiese_junge_woelfe", 3, [&"wolf_jung"], 1, 3],
		"Enemies/JungeWoelfe5": [&"wolfswiese_junge_woelfe", 3, [&"wolf_jung"], 1, 3],
	},
	"dunkler_wald.tscn": {
		"Enemies/Grizzly": [&"dunkler_wald_grizzly", 1, [&"grizzly_alt"], 7, 7],
		# Grauschnauze (Stufe 6) erst nach 20–40 min zusätzlich.
		"Enemies/Grauschnauze": [&"dunkler_wald_grauschnauze", 2, [&"waldwolf"], 5, 6],
		"Enemies/Woelfe": [&"dunkler_wald_woelfe", 2, [&"waldwolf"], 5, 6],
		"Enemies/Woelfe2": [&"dunkler_wald_woelfe", 2, [&"waldwolf"], 5, 6],
		"Enemies/Woelfe3": [&"dunkler_wald_woelfe", 2, [&"waldwolf"], 5, 6],
		"Enemies/Woelfe4": [&"dunkler_wald_woelfe", 2, [&"waldwolf"], 5, 6],
		"Enemies/Woelfe5": [&"dunkler_wald_woelfe", 2, [&"waldwolf"], 5, 6],
	},
	"banditenstrasse.tscn": {
		"Enemies/Bandit": [&"banditenstrasse_bandit", 1, [&"bandit"], 3, 5],
		"Enemies/Schuetze": [&"banditenstrasse_schuetze", 1, [&"banditenschuetze"], 3, 5],
		"Enemies/Paar": [&"banditenstrasse_paar", 2, [&"bandit", &"banditenschuetze"], 3, 5],
		"Enemies/Paar2": [&"banditenstrasse_paar", 2, [&"bandit", &"banditenschuetze"], 3, 5],
	},
	"banditenlager.tscn": {
		"Enemies/Gruppe1": [&"banditenlager_gruppe_1", 3, [&"bandit", &"banditenschuetze", &"banditenhexer"], 4, 6],
		"Enemies/Gruppe2": [&"banditenlager_gruppe_2", 3, [&"bandit", &"banditenschuetze", &"banditenhexer"], 4, 6],
		"Enemies/Gruppe3": [&"banditenlager_gruppe_3", 3, [&"bandit", &"banditenschuetze", &"banditenhexer"], 4, 6],
		# Patrouille auf Route als Kolonne (#145, #148, test_patrouille_im_banditenlager).
		"Enemies/Patrouille": [&"banditenlager_patrouille", 3, [&"bandit", &"banditenschuetze"], 4, 6],
	},
	"boss_arena.tscn": {
		"Enemies/Hauptmann": [&"boss_arena_hauptmann", 1, [&"banditenhauptmann"], 10, 10],
	},
}

var _root: Node3D = null


func before_all() -> void:
	_root = Node3D.new()
	_root.name = "StartzoneTest"
	tree.root.add_child(_root)


func after_all() -> void:
	if _root != null:
		_root.free()


## Gebiet mit eigenem Units-Knoten und Manager in den Baum, Manager gestartet.
## Gibt [Gebiet, Manager] zurück.
func _start_zone(file: String) -> Array:
	var zone := (load(ZONE_DIR.path_join(file)) as PackedScene).instantiate() as Node3D
	_root.add_child(zone)
	var units := Node3D.new()
	units.name = "Units"
	_root.add_child(units)
	var manager := EnemySpawnManager.new()
	_root.add_child(manager)
	manager.setup(units)
	manager.set_seed(140)
	manager.start()
	return [zone, manager]


func _clear() -> void:
	for child in _root.get_children():
		_root.remove_child(child)
		child.free()


func test_gebiete_erzeugen_ihre_gegner() -> void:
	for file: String in EXPECTED:
		var parts := _start_zone(file)
		var zone: Node3D = parts[0]
		var manager: EnemySpawnManager = parts[1]
		var expected: Dictionary = EXPECTED[file]
		var areas := zone.find_children("*", "EnemySpawnArea", true, false)
		check_equal(areas.size(), expected.size(), "%s: Anzahl Spawnbereiche" % file)
		var counts: Dictionary = {}
		for slot in manager.get_slots():
			var path := String(zone.get_path_to(slot.area))
			if slot.enemy == null:
				check(slot.rare_timer, "%s/%s: Platz %d ohne Gegner" % [file, path, slot.index])
				continue
			counts[path] = int(counts.get(path, 0)) + 1
			if not expected.has(path):
				check(false, "%s: unerwarteter Spawnbereich %s" % [file, path])
				continue
			var want: Array = expected[path]
			var enemy := slot.enemy
			check(enemy.enemy_id in want[2], "%s/%s: Gegner %s erlaubt" % [file, path, enemy.enemy_id])
			check(enemy.level >= int(want[3]) and enemy.level <= int(want[4]),
					"%s/%s: Stufe %d in %d–%d" % [file, path, enemy.level, want[3], want[4]])
			check_equal(enemy.spawn_group_id, want[0], "%s/%s: Spawngruppe" % [file, path])
			check(enemy.zone_id != &"" and Data.gebiet(enemy.zone_id) != null,
					"%s/%s: Gebiet %s in gebiete.csv" % [file, path, enemy.zone_id])
		for path: String in expected:
			var area := zone.get_node_or_null(NodePath(path)) as EnemySpawnArea
			check(area != null, "%s: Spawnbereich %s vorhanden" % [file, path])
			if area != null:
				check_equal(area.spawn_group, (expected[path] as Array)[0], "%s/%s: Gruppe im Knoten" % [file, path])
			check_equal(int(counts.get(path, 0)), int((expected[path] as Array)[1]),
					"%s/%s: Anzahl Gegner beim Start" % [file, path])
		_clear()


func test_grauschnauze_im_dunklen_wald() -> void:
	var parts := _start_zone("dunkler_wald.tscn")
	var manager: EnemySpawnManager = parts[1]
	var timers := manager.get_slots().filter(func(s: EnemySpawnManager.Slot) -> bool: return s.rare_timer)
	check_equal(timers.size(), 1, "ein Zeit-Platz für die Grauschnauze")
	manager.advance(2401.0)
	var rare: Enemy = null
	for slot in manager.get_slots():
		if slot.enemy != null and slot.enemy.enemy_id == &"grauschnauze":
			rare = slot.enemy
	check(rare != null, "nach höchstens 40 min erscheint die Grauschnauze")
	if rare != null:
		check_equal(rare.level, 6, "Grauschnauze Stufe 6")
	_clear()


func test_boss_auf_dem_thron() -> void:
	var parts := _start_zone("boss_arena.tscn")
	var manager: EnemySpawnManager = parts[1]
	var boss: Enemy = manager.get_slots()[0].enemy if not manager.get_slots().is_empty() else null
	check(boss != null and boss.enemy_id == &"banditenhauptmann", "Hauptmann erscheint")
	if boss != null:
		check_near(boss.global_position.x, -10.0, 0.01, "Mitte der Arena (X)")
		check_near(boss.global_position.z, -10.0, 0.01, "Mitte der Arena (Z)")
		var facing := -boss.global_transform.basis.z
		check(facing.z > 0.99, "blickt zum Eingang (+Z): %s" % facing)
		var ai := boss.get_ai()
		check(ai != null and ai.is_in_room(Vector3(-10, 0, 15)) and not ai.is_in_room(Vector3(-10, 0, 25)),
				"Boss-Raum (30 m) um den Thron wie bisher")
	_clear()


## Banditenlager (#145): Die Patrouille läuft eine Route mit zwei Wegpunkten
## (hin und zurück) innerhalb des Gebiets vom Süd- zum Nordtor. Seit #148
## läuft sie als Kolonne aus drei Gegnern, die alle am ersten Wegpunkt
## (Südtor) beginnen; der Manager führt sie mit einer EnemyPatrol.
func test_patrouille_im_banditenlager() -> void:
	var parts := _start_zone("banditenlager.tscn")
	var zone: WorldZone = parts[0]
	var manager: EnemySpawnManager = parts[1]
	var area := zone.get_node(^"Enemies/Patrouille") as EnemySpawnArea
	check(area.has_route(), "Patrouille hat eine Route")
	check_equal(area.get_route_points().size(), 2, "zwei Wegpunkte")
	check_equal(area.route_modus, EnemySpawnArea.RouteMode.HIN_UND_ZURUECK, "hin und zurück")
	check_equal(area.get_slot_count(), 3, "anzahl 3 aus der Spawngruppe")
	check(area.is_column(), "Kolonne (gemeinsamer_angriff = ja)")
	check(area.position.is_equal_approx(Vector3(9, 0, 0)), "Bereich bei (9, 0, 0)")
	var rect := zone.get_rect()
	var positions := area.get_route_positions()
	for i in positions.size():
		check(rect.has_point(Vector2(positions[i].x, positions[i].z)), "Wegpunkt %d im Gebiet" % i)
	check_near(absf(area.get_route_points()[0].position.z), 35.0, 0.001, "Südende innerhalb des Südtors")
	check_near(absf(area.get_route_points()[1].position.z), 35.0, 0.001, "Nordende innerhalb des Nordtors")
	var count := 0
	for slot in manager.get_slots():
		if slot.area != area or slot.enemy == null:
			continue
		count += 1
		var ai := slot.enemy.get_ai()
		check(ai.has_route(), "Gegner %d patrouilliert" % slot.index)
		check_equal(ai.route_index, 0, "Gegner %d beginnt am ersten Wegpunkt" % slot.index)
		check(Vector2(slot.enemy.global_position.x - positions[0].x, slot.enemy.global_position.z - positions[0].z).length()
				<= EnemySpawnArea.COLUMN_SPAWN_SPREAD + 0.01, "Gegner %d steht am Südtor" % slot.index)
	check_equal(count, 3, "drei Gegner")
	var patrol := manager.get_patrol(area)
	check(patrol != null and patrol.get_members().size() == 3, "eine Kolonne mit drei Mitgliedern")
	if patrol != null:
		manager.step_patrols(1.0 / 30.0)
		check(patrol.get_leader() != null and patrol.get_column().size() == 3, "Anführer und zwei Folger")
	_clear()


## Alle Gebiets-Szenen: kein Pfosten für Gegner (Spawn, Gegner, Boss, mit
## Spawngruppe) mehr; Pfosten für NPCs und Flächen bleiben. Jeder
## Spawnbereich verweist auf eine Gruppe seines Gebiets.
func test_keine_gegner_pfosten() -> void:
	var files := Array(DirAccess.get_files_at(ZONE_DIR)).filter(func(f: String) -> bool: return f.ends_with(".tscn"))
	check(files.size() >= 8, "alle Gebiets-Szenen gefunden: %d" % files.size())
	for file: String in files:
		var zone := (load(ZONE_DIR.path_join(file)) as PackedScene).instantiate() as WorldZone
		for post: PlaceholderPost in zone.find_children("*", "PlaceholderPost", true, false):
			check(post.kind not in [SPAWN_KIND, ENEMY_KIND, BOSS_KIND] and post.spawn_group_id == &"",
					"%s: Gegner-Pfosten %s übrig" % [file, zone.get_path_to(post)])
		var placeholders := zone.get_node_or_null(^"Placeholders")
		check(placeholders == null or placeholders.get_child_count() > 0,
				"%s: kein leerer Sammelknoten Placeholders" % file)
		for area: EnemySpawnArea in zone.find_children("*", "EnemySpawnArea", true, false):
			var row := area.get_group_row()
			check(row != null, "%s/%s: Spawngruppe %s in spawngruppen.csv" % [file, area.name, area.spawn_group])
			if row != null:
				check_equal(StringName(str(row.get_value("gebiet", ""))), zone.data.id,
						"%s/%s: Gebiet der Spawngruppe" % [file, area.name])
		zone.free()


func test_wolfsquests_erfuellbar() -> void:
	var parts := _start_zone("wolfswiese.tscn")
	var manager: EnemySpawnManager = parts[1]
	var wolves := 0
	var families: Dictionary = {}
	for slot in manager.get_slots():
		if slot.enemy != null:
			if slot.enemy.enemy_id == &"wolf_jung":
				wolves += 1
			families[str(Data.gegner(slot.enemy.enemy_id).get_value("familie", ""))] = true
	_clear()
	# Wolfsplage: 6 Junge Wölfe töten.
	var plage := Data.quest_ziele(&"wolfsplage")
	check(plage.size() == 1 and str(plage[0].get_value("ziel")) == "wolf_jung", "Wolfsplage zielt auf wolf_jung")
	check(wolves >= int(plage[0].get_value("anzahl")), "genug Junge Wölfe auf der Wiese: %d" % wolves)
	# Zähne und Felle: Questbeute aus der Beutetabelle des Jungen Wolfs.
	var loot := str(Data.gegner(&"wolf_jung").get_value("beutetabelle", ""))
	for quest: StringName in [&"zaehne_fuers_dorf", &"felle_fuer_den_schmied"]:
		var goal: TableRow = Data.quest_ziele(quest)[0]
		var item := str(goal.get_value("ziel"))
		var found := false
		for row: TableRow in Data.beutetabelle(StringName(loot)):
			if str(row.get_value("eintrag")) == item and str(row.get_value("bedingung")) == "quest=%s" % quest:
				found = true
		check(found, "%s: %s fällt aus dem Jungen Wolf" % [quest, item])
	# Spuren im Gras: Tiere (Familie) auf der Wiese.
	var spuren: TableRow = Data.quest_ziele(&"spuren_im_gras")[0]
	check(families.has(str(spuren.get_value("ziel"))), "Spuren im Gras: Familie %s auf der Wiese" % spuren.get_value("ziel"))
	# Wald-Wölfe zählen nicht für die Wolfsplage und tragen keine Questbeute.
	var forest := Data.gegner(&"waldwolf")
	check(forest != null and str(forest.get_value("beutetabelle", "")) != loot, "Waldwolf mit eigener Beute")
