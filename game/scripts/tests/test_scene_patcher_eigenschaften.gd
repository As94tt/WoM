extends TestSuite
## Szenen-Patcher W3a (#107): Eigenschaftszeilen (radius der Spawnbereiche
## in training.tscn) ändern bzw. einfügen, Schutz vor veralteter Datei,
## zusammen mit Verschieben, und BuildSaver mit Eigenschaften, Trockenlauf
## und Zurückspielen auf einer Kopie unter user://. Die echten
## Gebiets-Szenen werden nur gelesen (Prüfsumme vorher/nachher).

const SOURCE := "res://scenes/world/zones/training.tscn"
const ZONE_DIR := "res://scenes/world/zones"
const DIR := "user://test_bau_eigenschaften"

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


func _radius(node_path: String, base: float, value: float) -> Dictionary:
	return {"node_path": node_path, "property": "radius", "base": base, "value": value, "default": 6.0}


func _line_of(text: String, needle: String, from := 0) -> int:
	var lines := text.split("\n")
	for i in range(from, lines.size()):
		if lines[i].contains(needle):
			return i
	return -1


func _diff_lines(a: String, b: String) -> PackedInt32Array:
	var la := a.split("\n")
	var lb := b.split("\n")
	var result := PackedInt32Array()
	for i in mini(la.size(), lb.size()):
		if la[i] != lb[i]:
			result.append(i)
	return result


func test_radius_zeile_ersetzen() -> void:
	var text := FileAccess.get_file_as_string(SOURCE)
	var result := SceneTextPatcher.patch(text, [], [], [], [_radius("Enemies/Banditen", 3.0, 4.5)])
	check(result["ok"], "gepatcht: %s" % result["error"])
	var line := _line_of(text, "radius = 3.0", _line_of(text, "[node name=\"Banditen\""))
	check_equal(_diff_lines(text, result["text"]), PackedInt32Array([line]), "nur die Radius-Zeile")
	check_equal(String(result["text"]).split("\n")[line], "radius = 4.5", "neuer Radius")
	check_equal(SceneTextPatcher.verify_lines(text, result["text"], result["changed_lines"], result["inserted_lines"]),
			"", "Zeilenprüfung")
	check_near(float(result["expected_properties"]["Enemies/Banditen"]["radius"]), 4.5, 0.001, "Soll-Wert")
	var whole := SceneTextPatcher.patch(text, [], [], [], [_radius("Enemies/Banditen", 3.0, 5.0)])
	check_equal(String(whole["text"]).split("\n")[line], "radius = 5.0", "ganze Zahl wie Godot mit .0")
	var rounded := SceneTextPatcher.patch(text, [], [], [], [_radius("Enemies/Banditen", 3.0, 4.3333)])
	check_equal(String(rounded["text"]).split("\n")[line], "radius = 4.33", "auf 2 Stellen gerundet")


func test_radius_zeile_einfuegen() -> void:
	var text := FileAccess.get_file_as_string(SOURCE)
	# Woelfe hat keine Radius-Zeile (Standard 6).
	var header := _line_of(text, "[node name=\"Woelfe\"")
	check(_line_of(text, "radius", header) > _line_of(text, "[node name=\"Banditen\""), "Woelfe ohne Radius-Zeile")
	var result := SceneTextPatcher.patch(text, [], [], [], [_radius("Enemies/Woelfe", 6.0, 8.0)])
	check(result["ok"], "gepatcht: %s" % result["error"])
	var lines := String(result["text"]).split("\n")
	check_equal(lines[header + 3], "spawn_group = &\"training_woelfe\"", "spawn_group bleibt")
	check_equal(lines[header + 4], "radius = 8.0", "Radius-Zeile dahinter eingefügt")
	check_equal(lines[header + 5], "", "Leerzeile danach")
	check_equal(lines.size(), text.split("\n").size() + 1, "eine Zeile mehr")
	check_equal(SceneTextPatcher.verify_lines(text, result["text"], result["changed_lines"], result["inserted_lines"]),
			"", "Zeilenprüfung")
	# Standardwert ohne Zeile: nichts zu tun.
	check_equal(SceneTextPatcher.patch(text, [], [], [], [_radius("Enemies/Woelfe", 6.0, 6.0)])["text"], text,
			"Standardwert bleibt ohne Zeile")
	# Zusammen mit Verschieben.
	var move := {"node_path": "Enemies/Woelfe", "base": BuildChanges.make_value(56, -16, 0),
			"value": BuildChanges.make_value(50, -12, 0)}
	var both := SceneTextPatcher.patch(text, [move], [], [], [_radius("Enemies/Woelfe", 6.0, 9.5)])
	check(both["ok"], "verschoben und Radius: %s" % both["error"])
	var both_lines := String(both["text"]).split("\n")
	check_equal(both_lines[header + 1], "transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 50, 0, -12)", "verschoben")
	check_equal(both_lines[header + 4], "radius = 9.5", "Radius eingefügt")
	# CRLF bleibt.
	var crlf := text.replace("\n", "\r\n")
	var crlf_result := SceneTextPatcher.patch(crlf, [], [], [], [_radius("Enemies/Woelfe", 6.0, 7.0)])
	check_equal(String(crlf_result["text"]).count("\n"), String(crlf_result["text"]).count("\r\n"), "nur CRLF")


func test_radius_veraltet_und_fehler() -> void:
	var text := FileAccess.get_file_as_string(SOURCE)
	var stale := SceneTextPatcher.patch(text, [], [], [], [_radius("Enemies/Banditen", 2.0, 4.0)])
	check(not stale["ok"] and stale["stale"], "Datei hat 3, Basis 2: veraltet")
	var stale_default := SceneTextPatcher.patch(text, [], [], [], [_radius("Enemies/Woelfe", 4.0, 5.0)])
	check(not stale_default["ok"] and stale_default["stale"], "ohne Zeile gilt der Standard 6: veraltet")
	var missing := SceneTextPatcher.patch(text, [], [], [], [_radius("Enemies/Gibtsnicht", 3.0, 4.0)])
	check(not missing["ok"] and String(missing["error"]).contains("nicht gefunden"), "Knoten fehlt")
	check_equal(SceneTextPatcher.format_property(2.5), "2.5", "Kommazahl wie Godot")
	check_equal(SceneTextPatcher.format_property(3.0), "3.0", "ganze Kommazahl wie Godot")


func _copy(sub: String) -> String:
	var dir := DIR.path_join(sub)
	_remove_dir(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	var copy := dir.path_join("training.tscn")
	var f := FileAccess.open(copy, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(SOURCE))
	f.close()
	return copy


func _saver(copy: String) -> BuildSaver:
	var saver := BuildSaver.new()
	var dir := copy.get_base_dir()
	saver.path_resolver = func(_zone_path: String) -> String: return copy
	saver.backup_dir = dir.path_join("sicherung")
	saver.check_dir = dir.path_join("pruefung")
	saver.editor_layout_path = dir.path_join("editor_layout.cfg")
	saver.refresh_cache = false
	return saver


func test_speichern_mit_radius_trockenlauf_und_zurueckspielen() -> void:
	var copy := _copy("speichern")
	var saver := _saver(copy)
	var old_text := FileAccess.get_file_as_string(copy)
	var properties := [_radius("Enemies/Woelfe", 6.0, 10.0), _radius("Enemies/Grizzly", 2.0, 3.5)]
	var dry := saver.save_zone(SOURCE, [], [], [], properties, true)
	check(dry["ok"], "Trockenlauf ok: %s" % dry["error"])
	check_equal(dry["count"], 2, "zwei Objekte")
	check_equal(FileAccess.get_file_as_string(copy), old_text, "Trockenlauf schreibt nichts")
	var result := saver.save_zone(SOURCE, [], [], [], properties)
	check(result["ok"], "gespeichert: %s" % result["error"])
	var scene := ResourceLoader.load(copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var zone := scene.instantiate()
	check_near((zone.get_node(^"Enemies/Woelfe") as EnemySpawnArea).radius, 10.0, 0.001, "Woelfe: Radius 10")
	check_near((zone.get_node(^"Enemies/Grizzly") as EnemySpawnArea).radius, 3.5, 0.001, "Grizzly: Radius 3,5")
	check_near((zone.get_node(^"Enemies/Banditen") as EnemySpawnArea).radius, 3.0, 0.001, "Banditen unverändert")
	zone.free()
	check_equal(saver.restore(copy, result["backup"]), "", "zurückgespielt")
	check_equal(FileAccess.get_file_as_string(copy), old_text, "wieder die alte Fassung")
