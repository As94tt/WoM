extends TestSuite
## Szenen-Patcher W3b (#139): neue Spawnbereiche als Knoten mit Skript
## (Marker3D, enemy_spawn_area.gd, spawn_group, radius) einfügen, samt
## fehlendem Sammelknoten Enemies und fehlender Skript-ext_resource;
## Spawnbereiche (auch mit festen Punkten) entfernen; BuildSaver prüft und
## schreibt auf Kopien unter user://. Vorlage ohne Enemies ist
## vorlagen/wolfswiese.tscn (Wolfswiese vor #140). Die echten
## Gebiets-Szenen werden nur gelesen (Prüfsumme vorher/nachher).

const WIESE := "res://scripts/tests/vorlagen/wolfswiese.tscn"
const TRAINING := "res://scenes/world/zones/training.tscn"
const ZONE_DIR := "res://scenes/world/zones"
const SCRIPT := "res://scripts/world/enemy_spawn_area.gd"
const DIR := "user://test_bau_spawner_patcher"

var _real_hashes: Dictionary = {}


func before_all() -> void:
	for f in DirAccess.get_files_at(ZONE_DIR):
		if f.ends_with(".tscn"):
			_real_hashes[f] = FileAccess.get_md5(ZONE_DIR.path_join(f))
	_remove_dir(DIR)


func after_all() -> void:
	_remove_dir(DIR)
	for f: String in _real_hashes:
		check_equal(FileAccess.get_md5(ZONE_DIR.path_join(f)), _real_hashes[f], "echte Datei %s unverändert" % f)


func _remove_dir(path: String) -> void:
	if not path.begins_with("user://test_") or not DirAccess.dir_exists_absolute(path):
		return
	for sub in DirAccess.get_directories_at(path):
		_remove_dir(path.path_join(sub))
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)


## added-Eintrag für einen Spawnbereich an X/Z (Höhe y).
func _spawner(node_path: String, group: String, x: float, z: float, radius := 6.0, y := 0.0) -> Dictionary:
	return {"node_path": node_path, "type": "Marker3D", "script": SCRIPT,
			"properties": {"spawn_group": StringName(group), "radius": radius}, "defaults": {"radius": 6.0},
			"transform": Transform3D(Basis.IDENTITY, Vector3(x, y, z))}


func _line_of(text: String, needle: String, from := 0) -> int:
	var lines := text.split("\n")
	for i in range(from, lines.size()):
		if lines[i].contains(needle):
			return i
	return -1


func _check_lines(old_text: String, result: Dictionary, what: String) -> void:
	check_equal(SceneTextPatcher.verify_lines(old_text, result["text"], result["changed_lines"],
			result["inserted_lines"], result["removed_lines"]), "", "Zeilenprüfung: %s" % what)


func test_spawner_in_wolfswiese_ohne_enemies() -> void:
	var text := FileAccess.get_file_as_string(WIESE)
	check(not text.contains("enemy_spawn_area.gd") and not text.contains("name=\"Enemies\""),
			"Ausgangslage: kein Skript, kein Enemies")
	var result := SceneTextPatcher.patch(text, [], [_spawner("Enemies/WolfJung", "wolfswiese_wolf_jung", 180, 70,
			6.0, 1.234)])
	check(result["ok"], "gepatcht: %s" % result["error"])
	var new_text: String = result["text"]
	_check_lines(text, result, "Wolfswiese")
	# Skript-ext_resource hinter der letzten vorhandenen (8_gather_node).
	var ext := _line_of(new_text, "enemy_spawn_area.gd")
	check_equal(new_text.split("\n")[ext],
			"[ext_resource type=\"Script\" path=\"res://scripts/world/enemy_spawn_area.gd\" id=\"9_enemy_spawn_area\"]",
			"neue Skript-Zeile ohne uid (die Datei schreibt keine)")
	check(new_text.split("\n")[ext - 1].contains("8_gather_node"), "hinter der letzten ext_resource")
	# Sammelknoten und Block am Ende der Knoten.
	var lines := new_text.split("\n")
	var header := _line_of(new_text, "[node name=\"WolfJung\"")
	check_equal(lines[header - 2], "[node name=\"Enemies\" type=\"Node3D\" parent=\".\"]", "Enemies angelegt")
	check_equal(lines[header + 1], "transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 180, 1.23, 70)",
			"Stelle mit 2 Nachkommastellen")
	check_equal(lines[header + 2], "script = ExtResource(\"9_enemy_spawn_area\")", "Skript")
	check_equal(lines[header + 3], "spawn_group = &\"wolfswiese_wolf_jung\"", "Gruppe")
	check_equal(lines[header + 4], "", "Radius 6 (Standard) ohne Zeile, Block endet")
	check_equal(lines[lines.size() - 1], "", "Datei endet mit Zeilenende")
	check_equal(result["node_delta"], 2, "Enemies und Spawner")
	check_equal(result["added_scripts"], {"Enemies/WolfJung": SCRIPT}, "Skript gemeldet")
	check_equal(result["added_nodes"]["Enemies/WolfJung"], "", "keine Instanz")
	check_equal(result["expected_properties"]["Enemies/WolfJung"]["spawn_group"], &"wolfswiese_wolf_jung",
			"Soll-Wert Gruppe")


func test_spawner_in_training_mit_radius() -> void:
	var text := FileAccess.get_file_as_string(TRAINING)
	var result := SceneTextPatcher.patch(text, [], [_spawner("Enemies/Woelfe2", "training_woelfe_2", 40, -10, 8.5)])
	check(result["ok"], "gepatcht: %s" % result["error"])
	_check_lines(text, result, "Trainingsgelände")
	var new_text: String = result["text"]
	check_equal(new_text.count("enemy_spawn_area.gd"), 1, "vorhandene Skript-Zeile genutzt")
	var lines := new_text.split("\n")
	var header := _line_of(new_text, "[node name=\"Woelfe2\"")
	check(header > _line_of(new_text, "[node name=\"Thron\""), "hinter dem letzten Nachfahren von Enemies")
	check_equal(Array(lines.slice(header, header + 6)), ["[node name=\"Woelfe2\" type=\"Marker3D\" parent=\"Enemies\"]",
			"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 40, 0, -10)", "script = ExtResource(\"8_enemy_spawn\")",
			"spawn_group = &\"training_woelfe_2\"", "radius = 8.5", ""], "Block wie in training.tscn")
	check_equal(result["node_delta"], 1, "ein Knoten")


func test_zwei_spawner_eine_skript_zeile_und_uid() -> void:
	var text := FileAccess.get_file_as_string(WIESE)
	var result := SceneTextPatcher.patch(text, [], [_spawner("Enemies/WolfJung", "a", 10, 10),
			_spawner("Enemies/WolfJung2", "b", 20, 20)])
	check(result["ok"], "zwei gepatcht")
	check_equal(String(result["text"]).count("[ext_resource type=\"Script\" path=\"%s\"" % SCRIPT), 1,
			"eine neue Skript-Zeile für beide")
	_check_lines(text, result, "zwei")
	# Datei mit uid= und load_steps: neue Zeile mit uid, load_steps + 1.
	var with_uid := text.replace("[gd_scene format=3]", "[gd_scene load_steps=11 format=3]").replace(
			"[ext_resource type=\"PackedScene\" path=\"res://scenes/world/props/big_tree.tscn\"",
			"[ext_resource type=\"PackedScene\" uid=\"uid://abc\" path=\"res://scenes/world/props/big_tree.tscn\"")
	var uid := SceneTextPatcher.patch(with_uid, [], [_spawner("Enemies/WolfJung", "a", 10, 10)])
	var uid_line := String(uid["text"]).split("\n")[_line_of(uid["text"], "enemy_spawn_area.gd")]
	var script_uid := ResourceLoader.get_resource_uid(SCRIPT)
	check(script_uid != ResourceUID.INVALID_ID, "Skript hat eine uid")
	check(uid_line.contains("uid=\"%s\"" % ResourceUID.id_to_text(script_uid)), "uid geschrieben: %s" % uid_line)
	check(String(uid["text"]).begins_with("[gd_scene load_steps=12 format=3]"), "load_steps nachgeführt")
	# CRLF bleibt CRLF.
	var crlf := text.replace("\n", "\r\n")
	var crlf_result := SceneTextPatcher.patch(crlf, [], [_spawner("Enemies/WolfJung", "a", 10, 10, 9.0)])
	check(crlf_result["ok"], "CRLF gepatcht")
	check_equal(String(crlf_result["text"]).replace("\r\n", "").count("\n"), 0, "nur CRLF")
	_check_lines(crlf, crlf_result, "CRLF")
	# Ohne Skript und Szene: abgelehnt.
	var bad := SceneTextPatcher.patch(text, [], [{"node_path": "Enemies/X", "type": "Marker3D"}])
	check(not bad["ok"], "ohne Skript abgelehnt")


func test_spawner_entfernen_mit_festen_punkten_und_skript_zeile() -> void:
	var text := FileAccess.get_file_as_string(TRAINING)
	var boss := SceneTextPatcher.patch(text, [], [], [{"node_path": "Enemies/Hauptmann"}])
	check(boss["ok"], "Boss entfernt: %s" % boss["error"])
	check(not String(boss["text"]).contains("Thron") and not String(boss["text"]).contains("training_hauptmann"),
			"samt festem Punkt")
	check_equal(boss["node_delta"], -2, "Bereich und Punkt")
	check(String(boss["text"]).contains("8_enemy_spawn\"]"), "Skript-Zeile bleibt (noch benutzt)")
	_check_lines(text, boss, "Boss")
	var all: Array = []
	for name in ["Woelfe", "Banditen", "Schuetzen", "Hexer", "Grizzly", "Hauptmann"]:
		all.append({"node_path": "Enemies/" + name})
	var none := SceneTextPatcher.patch(text, [], [], all)
	check(none["ok"], "alle entfernt")
	check(not String(none["text"]).contains("enemy_spawn_area.gd"), "unbenutzte Skript-Zeile fällt weg")
	_check_lines(text, none, "alle")


func test_speichern_auf_kopie_und_laden() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var copy := DIR.path_join("wolfswiese.tscn")
	var f := FileAccess.open(copy, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(WIESE))
	f.close()
	var saver := BuildSaver.new()
	saver.backup_dir = DIR.path_join("sicherung")
	saver.check_dir = DIR.path_join("pruefung")
	saver.editor_layout_path = ""
	saver.refresh_cache = false
	var added := [_spawner("Enemies/WolfJung", "wolfswiese_wolf_jung", 180, 70, 7.5)]
	var dry := saver.save_zone(copy, [], added, [], [], true)
	check(dry["ok"], "Trockenlauf: %s" % dry["error"])
	var result := saver.save_zone(copy, [], added)
	check(result["ok"], "gespeichert: %s" % result["error"])
	var scene := ResourceLoader.load(copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var zone := scene.instantiate()
	var area := zone.get_node_or_null(^"Enemies/WolfJung") as EnemySpawnArea
	check(area != null, "neu geladen: Spawnbereich mit Skript")
	if area != null:
		check_equal(area.spawn_group, &"wolfswiese_wolf_jung", "Gruppe")
		check_near(area.radius, 7.5, 0.001, "Radius")
		check_near(area.position.x, 180.0, 0.001, "X")
		check_near(area.position.z, 70.0, 0.001, "Z")
	zone.free()
