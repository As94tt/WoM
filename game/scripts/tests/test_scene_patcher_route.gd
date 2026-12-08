extends TestSuite
## Szenen-Patcher, Wegpunkte an gespeicherten Spawnbereichen (#146): neue
## Art Änderung „routes“ auf dem Text von banditenlager.tscn (Patrouille mit
## Route Sued/Nord, Gruppe1 mit Radius). Geprüft: Anhängen, Verschieben,
## Löschen, Route anlegen und entfernen, veraltete Datei, Reihenfolge,
## Zeilenprüfung und Speichern mit Probeladen auf einer Kopie unter user://.
## Die echte Datei wird nur gelesen (Prüfsumme vorher/nachher).

const CAMP := "res://scenes/world/zones/banditenlager.tscn"
const DIR := "user://test_patcher_route"
const PATROL := "Enemies/Patrouille"
const GROUP1 := "Enemies/Gruppe1"

var _hash := ""


func before_all() -> void:
	_hash = FileAccess.get_md5(CAMP)


func after_all() -> void:
	if DirAccess.dir_exists_absolute(DIR):
		for sub in DirAccess.get_directories_at(DIR):
			for f in DirAccess.get_files_at(DIR.path_join(sub)):
				DirAccess.remove_absolute(DIR.path_join(sub).path_join(f))
			DirAccess.remove_absolute(DIR.path_join(sub))
		for f in DirAccess.get_files_at(DIR):
			DirAccess.remove_absolute(DIR.path_join(f))
		DirAccess.remove_absolute(DIR)
	check_equal(FileAccess.get_md5(CAMP), _hash, "echte Datei unverändert")


static func _point(point_name: String, x: float, z: float) -> Dictionary:
	return {"name": point_name, "transform": Transform3D(Basis.IDENTITY, Vector3(x, 0, z))}


## Stand der Route der Patrouille in der Datei.
static func _patrol_base() -> Dictionary:
	return {"transform": Transform3D.IDENTITY, "points": [_point("Sued", 0, 35), _point("Nord", 0, -35)]}


static func _route(points: Array) -> Dictionary:
	return {"transform": Transform3D.IDENTITY, "points": points}


func _check_lines(old_text: String, result: Dictionary, what: String) -> void:
	check_equal(SceneTextPatcher.verify_lines(old_text, result["text"], result["changed_lines"],
			result["inserted_lines"], result["removed_lines"]), "", "Zeilenprüfung: %s" % what)


func test_anhaengen_an_vorhandene_route() -> void:
	var text := FileAccess.get_file_as_string(CAMP)
	var value := _route([_point("Sued", 0, 35), _point("Nord", 0, -35), _point("Wegpunkt1", 12, -35),
			_point("Wegpunkt2", 12.25, 0)])
	var result := SceneTextPatcher.patch(text, [], [], [], [],
			[{"node_path": PATROL, "base": _patrol_base(), "value": value}])
	check(result["ok"], "gepatcht: %s" % result["error"])
	var out := String(result["text"])
	check(out.contains("[node name=\"Nord\" type=\"Marker3D\" parent=\"Enemies/Patrouille/Route\"]\n"
			+ "transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, -35)\n\n"
			+ "[node name=\"Wegpunkt1\" type=\"Marker3D\" parent=\"Enemies/Patrouille/Route\"]\n"
			+ "transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 12, 0, -35)\n\n"
			+ "[node name=\"Wegpunkt2\" type=\"Marker3D\" parent=\"Enemies/Patrouille/Route\"]\n"
			+ "transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 12.25, 0, 0)\n"), "neue Wegpunkte hinter Nord")
	check_equal(result["node_delta"], 2, "zwei neue Knoten")
	check_equal((result["changed_lines"] as PackedInt32Array).size(), 0, "keine Zeile geändert")
	check((result["expected"] as Dictionary).has(PATROL + "/Route/Wegpunkt2"), "Soll-Wert des neuen Wegpunkts")
	_check_lines(text, result, "Anhängen")


func test_verschieben_und_loeschen() -> void:
	var text := FileAccess.get_file_as_string(CAMP)
	# Nord nach X 5 verschieben: nur diese Zeile.
	var moved := SceneTextPatcher.patch(text, [], [], [], [],
			[{"node_path": PATROL, "base": _patrol_base(), "value": _route([_point("Sued", 0, 35), _point("Nord", 5, -35)])}])
	check(moved["ok"], "verschoben: %s" % moved["error"])
	check(String(moved["text"]).contains("transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 5, 0, -35)"), "neue Zeile")
	check_equal((moved["changed_lines"] as PackedInt32Array).size(), 1, "eine Zeile geändert")
	check_equal(moved["node_delta"], 0, "Knotenzahl gleich")
	_check_lines(text, moved, "Verschieben")
	# Sued löschen, einen neuen anhängen.
	var swapped := SceneTextPatcher.patch(text, [], [], [], [],
			[{"node_path": PATROL, "base": _patrol_base(), "value": _route([_point("Nord", 0, -35), _point("Wegpunkt1", 0, 10)])}])
	check(swapped["ok"], "gelöscht und angehängt: %s" % swapped["error"])
	check(not String(swapped["text"]).contains("name=\"Sued\""), "Sued weg")
	check(String(swapped["text"]).contains("name=\"Wegpunkt1\""), "Wegpunkt1 da")
	check_equal(swapped["node_delta"], 0, "einer weg, einer dazu")
	check((swapped["removed_nodes"] as PackedStringArray).has(PATROL + "/Route/Sued"), "Sued in removed_nodes")
	_check_lines(text, swapped, "Löschen und Anhängen")


func test_route_entfernen() -> void:
	var text := FileAccess.get_file_as_string(CAMP)
	var result := SceneTextPatcher.patch(text, [], [], [], [],
			[{"node_path": PATROL, "base": _patrol_base(), "value": _route([])}])
	check(result["ok"], "entfernt: %s" % result["error"])
	var out := String(result["text"])
	check(not out.contains("Enemies/Patrouille/Route") and not out.contains("name=\"Route\""), "Route samt Wegpunkten weg")
	check(out.contains("[node name=\"Patrouille\""), "Bereich bleibt")
	check_equal(result["node_delta"], -3, "Route und zwei Wegpunkte")
	_check_lines(text, result, "Route entfernen")


func test_route_anlegen() -> void:
	var text := FileAccess.get_file_as_string(CAMP)
	var result := SceneTextPatcher.patch(text, [], [], [], [], [{"node_path": GROUP1,
			"base": _route([]), "value": _route([_point("Wegpunkt1", -5, 0), _point("Wegpunkt2", 5, 0)])}])
	check(result["ok"], "angelegt: %s" % result["error"])
	var out := String(result["text"])
	check(out.contains("radius = 7.0\n\n[node name=\"Route\" type=\"Node3D\" parent=\"Enemies/Gruppe1\"]\n\n"
			+ "[node name=\"Wegpunkt1\" type=\"Marker3D\" parent=\"Enemies/Gruppe1/Route\"]\n"
			+ "transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -5, 0, 0)\n\n"
			+ "[node name=\"Wegpunkt2\" type=\"Marker3D\" parent=\"Enemies/Gruppe1/Route\"]\n"), "Route hinter Gruppe1")
	check_equal(result["node_delta"], 3, "Route und zwei Wegpunkte")
	_check_lines(text, result, "Route anlegen")


func test_veraltet_und_reihenfolge() -> void:
	var text := FileAccess.get_file_as_string(CAMP)
	var stale_base := _route([_point("Sued", 0, 30), _point("Nord", 0, -35)])
	var stale := SceneTextPatcher.patch(text, [], [], [], [],
			[{"node_path": PATROL, "base": stale_base, "value": _route([_point("Sued", 0, 20), _point("Nord", 0, -35)])}])
	check(not stale["ok"] and stale["stale"], "abweichende Stelle: veraltet")
	var missing := SceneTextPatcher.patch(text, [], [], [], [],
			[{"node_path": PATROL, "base": _route([_point("Sued", 0, 35)]), "value": _route([])}])
	check(not missing["ok"] and missing["stale"], "andere Anzahl: veraltet")
	var order := SceneTextPatcher.patch(text, [], [], [], [],
			[{"node_path": PATROL, "base": _patrol_base(), "value": _route([_point("Nord", 0, -35), _point("Sued", 0, 35)])}])
	check(not order["ok"] and not order["stale"], "umsortiert: abgelehnt (#151)")
	check(String(order["error"]).contains("#151"), "Grund nennt #151: %s" % order["error"])
	check_equal(order["text"], text, "Text unverändert")
	var removed := SceneTextPatcher.patch(text, [], [], [{"node_path": PATROL}], [],
			[{"node_path": PATROL, "base": _patrol_base(), "value": _route([])}])
	check(not removed["ok"], "zugleich gelöscht: abgelehnt")


func test_speichern_und_laden() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var copy := DIR.path_join("banditenlager.tscn")
	var f := FileAccess.open(copy, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(CAMP))
	f.close()
	var saver := BuildSaver.new()
	saver.backup_dir = DIR.path_join("sicherung")
	saver.check_dir = DIR.path_join("pruefung")
	saver.editor_layout_path = ""
	saver.refresh_cache = false
	var routes := [{"node_path": PATROL, "base": _patrol_base(),
			"value": _route([_point("Sued", 0, 30), _point("Nord", 0, -35), _point("Wegpunkt1", 14, -35)])},
			{"node_path": GROUP1, "base": _route([]),
			"value": _route([_point("Wegpunkt1", -6, -6), _point("Wegpunkt2", 6, -6), _point("Wegpunkt3", 6, 6)])}]
	var result := saver.save_zone(copy, [], [], [], [], false, routes)
	check(result["ok"], "gespeichert (Prüfungen bestanden): %s" % result["error"])
	check_equal(result["count"], 2, "zwei Bereiche")
	var zone := (ResourceLoader.load(copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate()
	var patrol := zone.get_node_or_null(NodePath(PATROL)) as EnemySpawnArea
	check(patrol != null and patrol.get_route_points().size() == 3, "Patrouille: drei Wegpunkte")
	if patrol != null and patrol.get_route_points().size() == 3:
		check_near(patrol.get_route_points()[0].position.z, 30.0, 0.001, "Sued verschoben")
		check_equal(String(patrol.get_route_points()[2].name), "Wegpunkt1", "neuer Wegpunkt hinten")
	var group := zone.get_node_or_null(NodePath(GROUP1)) as EnemySpawnArea
	check(group != null and group.has_route() and group.get_route_points().size() == 3, "Gruppe1: neue Route")
	zone.free()
	# Erneut mit veraltetem Stand: nichts geschrieben.
	var before := FileAccess.get_md5(copy)
	var again := saver.save_zone(copy, [], [], [], [], false, [routes[0]])
	check(not again["ok"] and again["stale"], "zweites Speichern mit alter Basis: veraltet")
	check_equal(FileAccess.get_md5(copy), before, "Datei unverändert")
