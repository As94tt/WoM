extends TestSuite
## „Wo benutzt?“ des Asset-Managers (#163, W7b-1): Index über die
## Gebiets-Szenen aus den ext_resource-Pfaden, Anzahl je Gebiet,
## Gebietsnamen aus den Gebietsdaten, Umleitung über den resolver,
## ungespeicherte Exemplare aus BuildChanges, Verweise in anderen Dateien.
##
## Gelesen werden Kopien der echten Gebiets-Szenen unter
## user://test_asset_usage/; die echten Gebiets-Szenen bleiben unverändert
## (Prüfsummen).

const DIR := "user://test_asset_usage"
const REAL_ZONES := "res://scenes/world/zones"
const ZAUN := "res://assets/welt/zaeune/zaun.tscn"
const HOUSE := "res://scenes/world/props/house.tscn"
const POST := "res://scenes/world/props/placeholder_post.tscn"

var _zone_hashes: Dictionary = {}


func before_all() -> void:
	_zone_hashes = _hashes(REAL_ZONES)
	_remove_dir(DIR)


func after_all() -> void:
	_remove_dir(DIR)
	check_equal(_hashes(REAL_ZONES), _zone_hashes, "echte Gebiets-Szenen unverändert")


func _hashes(dir: String) -> Dictionary:
	var result := {}
	for f in DirAccess.get_files_at(dir):
		result[f] = FileAccess.get_md5(dir.path_join(f))
	return result


func _remove_dir(path: String) -> void:
	if not path.begins_with("user://test_") or not DirAccess.dir_exists_absolute(path):
		return
	for sub in DirAccess.get_directories_at(path):
		_remove_dir(path.path_join(sub))
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)


func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


## Text einer Gebiets-Szene mit count zusätzlichen Exemplaren von scene
## unter „Props“ (neue ext_resource-Zeile nach der letzten).
static func with_instances(text: String, scene: String, count: int, id := "99_extra") -> String:
	var lines := text.split("\n")
	var last := -1
	for i in lines.size():
		if lines[i].begins_with("[ext_resource "):
			last = i
	lines.insert(last + 1, "[ext_resource type=\"PackedScene\" path=\"%s\" id=\"%s\"]" % [scene, id])
	var result := "\n".join(lines).strip_edges(false, true) + "\n\n[node name=\"Props\" type=\"Node3D\" parent=\".\"]\n"
	for i in count:
		result += "\n[node name=\"Extra%d\" parent=\"Props\" instance=ExtResource(\"%s\")]\n" % [i + 1, id]
		result += "transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %d, 0, 0)\n" % i
	return result


## Kopien aller Gebiets-Szenen unter DIR/sub, Zäune in Dorf (3) und
## Wolfswiese (2).
func _zones(sub: String) -> String:
	var dir := DIR.path_join(sub)
	_remove_dir(dir)
	for f in DirAccess.get_files_at(REAL_ZONES):
		var text := FileAccess.get_file_as_string(REAL_ZONES.path_join(f))
		if f == "dorf.tscn":
			text = with_instances(text, ZAUN, 3)
		elif f == "wolfswiese.tscn":
			text = with_instances(text, ZAUN, 2)
		_write(dir.path_join(f), text)
	return dir


func test_zaehlen_im_text() -> void:
	var text := "\n".join([
		"[gd_scene format=3]",
		"",
		"[ext_resource type=\"PackedScene\" uid=\"uid://abc\" path=\"res://a.tscn\" id=\"1_a\"]",
		"[ext_resource type=\"Script\" path=\"res://s.gd\" id=\"2_s\"]",
		"[ext_resource id=\"3_b\" type=\"PackedScene\" path=\"res://b b.tscn\"]",
		"",
		"[node name=\"Wurzel\" type=\"Node3D\"]",
		"script = ExtResource(\"2_s\")",
		"",
		"[node name=\"A1\" parent=\".\" instance=ExtResource(\"1_a\")]",
		"[node name=\"A2\" parent=\"Props\" instance=ExtResource( \"1_a\" )]\r",
		"[node name=\"B\" parent=\".\" instance=ExtResource(\"3_b\")]",
		"[node name=\"Nur Skript\" type=\"Node3D\" parent=\".\"]",
		"script = ExtResource(\"1_a\")",
		""])
	check_equal(AssetUsage.ext_resource_paths(text), {"1_a": "res://a.tscn", "2_s": "res://s.gd", "3_b": "res://b b.tscn"},
			"ext_resource: id → Pfad, Reihenfolge der Attribute egal")
	check_equal(AssetUsage.count_instances(text), {"res://a.tscn": 2, "res://b b.tscn": 1},
			"nur Knotenzeilen mit instance= zählen (nicht script = ExtResource)")
	check_equal(AssetUsage.count_instances(""), {}, "leerer Text")


func test_index_ueber_gebiete() -> void:
	var dir := _zones("index")
	var usage := AssetUsage.scan(dir)
	check_equal(usage.get_zones().size(), DirAccess.get_files_at(REAL_ZONES).size(), "jede Gebiets-Szene gelesen")
	var dorf := dir.path_join("dorf.tscn")
	var wiese := dir.path_join("wolfswiese.tscn")
	check_equal(usage.zones_of(ZAUN), {dorf: 3, wiese: 2}, "Zaun: Anzahl je Gebiet")
	check_equal(usage.total(ZAUN), 5, "Zaun: 5 insgesamt")
	check(usage.is_used(ZAUN), "Zaun benutzt")
	check_equal(usage.zones_of(HOUSE), {dorf: 6}, "Haus: 6 im Startdorf")
	check(usage.total(POST) >= 3, "Platzhalter-Pfosten in mehreren Gebieten: %d" % usage.total(POST))
	check(usage.zones_of(POST).size() >= 3, "Pfosten in mindestens drei Gebieten")
	check_equal(usage.total("res://assets/welt/steine/stein.tscn"), 0, "Stein nirgends gesetzt")
	check(not usage.is_used("res://assets/welt/steine/stein.tscn"), "Stein unbenutzt")
	check_equal(usage.zones_of("res://gibt/es/nicht.tscn"), {}, "unbekannte Szene: leer")
	check_equal(usage.zone_name(dorf), "Startdorf", "Gebietsname aus den Gebietsdaten")
	check_equal(usage.zone_name(wiese), "Wolfswiese", "Gebietsname Wolfswiese")
	check(not usage.get_scenes().has("res://scripts/world/world_zone.gd"), "Skripte zählen nicht")
	check_equal(AssetUsage.scan("user://gibt_es_nicht").get_zones().size(), 0, "fehlender Ordner: leer")


func test_umleitung_ueber_resolver() -> void:
	var dir := _zones("umleitung")
	var real_dorf := REAL_ZONES.path_join("dorf.tscn")
	var usage := AssetUsage.scan(REAL_ZONES, func(zone_path: String) -> String:
		return dir.path_join(zone_path.get_file()))
	check_equal(usage.zones_of(ZAUN).get(real_dorf, 0), 3, "Schlüssel bleibt die echte Gebiets-Szene, gelesen wird die Kopie")
	check_equal(usage.zone_name(real_dorf), "Startdorf", "Gebietsname")
	var real := AssetUsage.scan(REAL_ZONES)
	check_equal(real.zones_of(HOUSE), {real_dorf: 6}, "ohne resolver: echte Dateien")


func test_ungespeicherte_exemplare() -> void:
	var changes := BuildChanges.new()
	var dorf := REAL_ZONES.path_join("dorf.tscn")
	var wiese := REAL_ZONES.path_join("wolfswiese.tscn")
	var t := Transform3D.IDENTITY
	changes.note_added(dorf, "Props/Zaun", {"scene": ZAUN, "parent": "Props", "name": "Zaun", "transform": t})
	changes.note_added(dorf, "Props/Zaun2", {"scene": ZAUN, "parent": "Props", "name": "Zaun2", "transform": t})
	changes.note_removed(wiese, "Props/Zaun", {"scene": ZAUN, "parent": "Props", "name": "Zaun", "transform": t,
			"base": BuildChanges.make_value(0, 0, 0)})
	changes.note_added(dorf, "Props/Haus", {"scene": HOUSE, "parent": "Props", "name": "Haus", "transform": t})
	check_equal(changes.unsaved_scene_counts(ZAUN), {dorf: {"added": 2, "removed": 0}, wiese: {"added": 0, "removed": 1}},
			"Zaun: +2 im Dorf, −1 auf der Wiese")
	check_equal(changes.unsaved_scene_counts(HOUSE), {dorf: {"added": 1, "removed": 0}}, "Haus: +1")
	changes.note_removed(dorf, "Props/Zaun2", {"scene": ZAUN})
	check_equal(changes.unsaved_scene_counts(ZAUN).get(dorf), {"added": 1, "removed": 0},
			"gesetzt und wieder gelöscht hebt sich auf")
	check_equal(changes.unsaved_scene_counts(POST), {}, "unberührt: leer")


func test_verweise_in_anderen_dateien() -> void:
	var dir := DIR.path_join("verweise")
	_remove_dir(dir)
	var target := dir.path_join("welt/zaeune/puppe.tscn")
	_write(target, "[gd_scene format=3]\n\n[node name=\"Puppe\" type=\"Node3D\"]\n")
	_write(dir.path_join("welt/zaeune/gruppe.tscn"), "[gd_scene format=3]\n\n[ext_resource type=\"PackedScene\" path=\"%s\" id=\"1\"]\n" % target)
	_write(dir.path_join("daten/katalog.tres"), "[resource]\nscene = \"%s\"\n" % target)
	_write(dir.path_join("daten/aehnlich.tres"), "[resource]\nscene = \"%s2\"\n" % target)
	_write(dir.path_join("daten/notiz.txt"), "\"%s\"" % target)
	_write(dir.path_join(".versteckt/x.tscn"), "path=\"%s\"" % target)
	var found := AssetUsage.find_references(target, PackedStringArray([dir]))
	check_equal(found, PackedStringArray([dir.path_join("daten/katalog.tres"), dir.path_join("welt/zaeune/gruppe.tscn")]),
			"Szene und Katalog-Eintrag gefunden; nicht die Datei selbst, kein ähnlicher Pfad, keine .txt, kein versteckter Ordner")
	var without := AssetUsage.find_references(target, PackedStringArray([dir, dir]),
			PackedStringArray([dir.path_join("daten/katalog.tres")]))
	check_equal(without, PackedStringArray([dir.path_join("welt/zaeune/gruppe.tscn")]), "ausgenommene Datei, doppelte Wurzel")
