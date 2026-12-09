extends TestSuite
## „Kategorie wechseln“ des Asset-Managers (#169, W7b-4): Textarbeit
## (Kategoriename setzen/entfernen, Pfad umschreiben mit und ohne uid=,
## Kategorie im Katalog-Eintrag, Zeilenprüfung), Verschieben in eine
## bestehende und eine neue Kategorie, Übernahme des alten Kategorienamens,
## Aufräumen leerer Ordner, alle Abbruchgründe ohne Änderung, Zurückspielen
## bei einem Fehler mitten im Vorgang, die laufende Welt danach (Strg+D,
## Löschen, Speichern, Verlauf geleert, „Neustart“ lädt) und der Bereich im
## Panel.
##
## Alles auf Testwrappern aus training_dummy.glb (nur gelesen), kleinen
## Gebiets-Szenen und einem Katalog unter user://test_asset_category/; die
## echten Dateien unter assets/welt/, die Gebiets-Szenen und
## asset_katalog.tres bleiben unverändert (Prüfsummen). Pfade unter
## user:// stehen bewusst nicht als ganze Zeichenkette in dieser Datei (die
## Suche nach nicht umschreibbaren Verweisen liest auch Skripte).

const DIR := "user://test_asset_category"
const DUMMY := "res://assets/models/training_dummy/training_dummy.glb"
const REAL_ZAUN := "res://assets/welt/zaeune/zaun.tscn"
const REAL_ROOT := "res://assets/welt"
const REAL_ZONES := "res://scenes/world/zones"
const CATALOG_DATA := "res://data/world/asset_katalog.tres"
const ZONE_SCRIPT := "res://scripts/world/world_zone.gd"
const DORF_DATA := "res://data/zones/startdorf.tres"
const WIESE_DATA := "res://data/zones/wolfswiese.tres"

var _hashes_before: Dictionary = {}
## uid der Testpuppe (im laufenden Spiel registriert, danach entfernt).
var _uid := ""
var _mode: BuildMode = null
var _zones: Array[Node] = []


func before_all() -> void:
	_hashes_before = _protected_hashes()
	_remove_dir(DIR)
	_uid = ResourceUID.id_to_text(ResourceUID.create_id())


func after_all() -> void:
	_teardown()
	_remove_dir(DIR)
	if ResourceUID.has_id(ResourceUID.text_to_id(_uid)):
		ResourceUID.remove_id(ResourceUID.text_to_id(_uid))
	check_equal(_protected_hashes(), _hashes_before,
			"assets/welt/, Gebiets-Szenen, asset_katalog.tres und .glb unverändert")


func _protected_hashes() -> Dictionary:
	var result := {}
	for scene in AssetWrapper.scenes_in(REAL_ROOT):
		result[scene] = FileAccess.get_md5(scene)
	for f in DirAccess.get_files_at(REAL_ZONES):
		result[REAL_ZONES.path_join(f)] = FileAccess.get_md5(REAL_ZONES.path_join(f))
	result[CATALOG_DATA] = FileAccess.get_md5(CATALOG_DATA)
	result[DUMMY] = FileAccess.get_md5(DUMMY)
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


## Prüfsummen aller Dateien unter dir (ohne Sicherungen und Prüfkopien):
## {relativer Pfad → md5}.
func _tree_hashes(dir: String, prefix := "") -> Dictionary:
	var result := {}
	if not DirAccess.dir_exists_absolute(dir):
		return result
	for f in DirAccess.get_files_at(dir):
		result[prefix + f] = FileAccess.get_md5(dir.path_join(f))
	for sub in DirAccess.get_directories_at(dir):
		if sub != "sicherung" and sub != "pruefung":
			result.merge(_tree_hashes(dir.path_join(sub), prefix + sub + "/"))
	return result


static func _t(x: float, z: float) -> String:
	return "Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %s, 0, %s)" % [x, z]


## Wrapper-Szene wie aus dem Asset-Manager (Modell: training_dummy.glb).
static func wrapper_text(node_name: String, display_name: String, category_name := "") -> String:
	var box := AssetWrapper.collision_box(AABB(Vector3(-0.5, 0, -0.5), Vector3.ONE))
	return AssetWrapper.scene_text(DUMMY, "", node_name, AssetWrapper.COLLISION_BOX, box, true, 0.5, display_name,
			category_name)


## Gebiets-Szene (wie in test_asset_replace): scenes {id → [Pfad, uid oder
## ""]}, nodes [[Name, Sammelknoten, id, x, z]].
static func zone_text(root_name: String, data: String, scenes: Dictionary, nodes: Array) -> String:
	var lines := PackedStringArray(["[gd_scene format=3]", "",
		"[ext_resource type=\"Script\" path=\"%s\" id=\"1_zone\"]" % ZONE_SCRIPT,
		"[ext_resource type=\"Resource\" path=\"%s\" id=\"2_data\"]" % data])
	for id: String in scenes:
		var uid := String(scenes[id][1])
		lines.append("[ext_resource type=\"PackedScene\"%s path=\"%s\" id=\"%s\"]" % [
				" uid=\"%s\"" % uid if uid != "" else "", scenes[id][0], id])
	lines.append_array(["", "[sub_resource type=\"BoxShape3D\" id=\"BoxShape_bounds\"]", "size = Vector3(200, 80, 200)", "",
		"[node name=\"%s\" type=\"Node3D\"]" % root_name, "script = ExtResource(\"1_zone\")", "data = ExtResource(\"2_data\")", "",
		"[node name=\"Bounds\" type=\"Area3D\" parent=\".\"]", "",
		"[node name=\"Shape\" type=\"CollisionShape3D\" parent=\"Bounds\"]", "shape = SubResource(\"BoxShape_bounds\")", "",
		"[node name=\"Buildings\" type=\"Node3D\" parent=\".\"]", "",
		"[node name=\"Props\" type=\"Node3D\" parent=\".\"]", ""])
	for node: Array in nodes:
		lines.append("[node name=\"%s\" parent=\"%s\" instance=ExtResource(\"%s\")]" % [node[0], node[1], node[2]])
		lines.append("transform = %s" % _t(node[3], node[4]))
		lines.append("")
	return "\n".join(lines)


## Katalog-Daten als .tres mit einem Eintrag für scene (Name und Kategorie).
static func catalog_text(scene: String, category: String) -> String:
	return "\n".join(PackedStringArray(["[gd_resource type=\"Resource\" script_class=\"AssetCatalogData\" format=3]", "",
		"[ext_resource type=\"Script\" path=\"res://scripts/bau/asset_catalog_data.gd\" id=\"1_data\"]",
		"[ext_resource type=\"Script\" path=\"res://scripts/bau/asset_catalog_entry.gd\" id=\"2_entry\"]", "",
		"[sub_resource type=\"Resource\" id=\"Entry_puppe\"]", "script = ExtResource(\"2_entry\")",
		"scene = \"%s\"" % scene, "category = &\"%s\"" % category, "display_name = \"Puppe\"", "",
		"[resource]", "script = ExtResource(\"1_data\")",
		"entries = Array[ExtResource(\"2_entry\")]([SubResource(\"Entry_puppe\")])", ""]))


## Testordner DIR/sub: welt/puppen/puppe.tscn (Wrapper, trägt den
## Kategorienamen „Puppen“, uid im Kopf), welt/puppen/holzkiste.tscn
## (Wrapper), welt/zaeune/zaun.tscn (Kopie der Handszene), welt/gruppen/
## gruppe.tscn (Handszene mit der Puppe als Kind), zonen/dorf.tscn (2×
## Puppe, 1× Zaun) und zonen/wiese.tscn (1× Puppe, Verweis mit uid=),
## daten/katalog.tres (Eintrag der Puppe).
func _files(sub: String) -> Dictionary:
	var dir := DIR.path_join(sub)
	_remove_dir(dir)
	var root := dir.path_join("welt")
	var puppe := root.path_join("puppen/puppe.tscn")
	var kiste := root.path_join("puppen/holzkiste.tscn")
	var zaun := root.path_join("zaeune/zaun.tscn")
	_write(puppe, wrapper_text("Puppe", "Puppe", "Puppen").replace("[gd_scene format=3]",
			"[gd_scene format=3 uid=\"%s\"]" % _uid))
	_write(kiste, wrapper_text("Holzkiste", "Holzkiste"))
	var id := ResourceUID.text_to_id(_uid)
	if ResourceUID.has_id(id):
		ResourceUID.set_id(id, puppe)
	else:
		ResourceUID.add_id(id, puppe)
	_write(zaun, FileAccess.get_file_as_string(REAL_ZAUN))
	_write(root.path_join("gruppen/gruppe.tscn"), "\n".join(PackedStringArray(["[gd_scene format=3]", "",
		"[ext_resource type=\"PackedScene\" path=\"%s\" id=\"1_puppe\"]" % puppe, "",
		"[node name=\"Gruppe\" type=\"Node3D\"]", "",
		"[node name=\"Puppe\" parent=\".\" instance=ExtResource(\"1_puppe\")]", ""])))
	var zones := dir.path_join("zonen")
	_write(zones.path_join("dorf.tscn"), zone_text("Startdorf", DORF_DATA, {"3_puppe": [puppe, ""], "4_zaun": [zaun, ""]}, [
		["Puppe", "Props", "3_puppe", 2.0, 3.0], ["Puppe2", "Props", "3_puppe", 4.0, 3.0],
		["Zaun", "Props", "4_zaun", 6.0, 3.0]]))
	_write(zones.path_join("wiese.tscn"), zone_text("Wolfswiese", WIESE_DATA, {"3_puppe": [puppe, _uid]}, [
		["Puppe", "Props", "3_puppe", -3.0, 0.0]]))
	var data := dir.path_join("daten")
	_write(data.path_join("katalog.tres"), catalog_text(puppe, "puppen"))
	return {"dir": dir, "root": root, "zones": zones, "data": data, "puppe": puppe, "kiste": kiste, "zaun": zaun,
			"roots": PackedStringArray([root, zones, data])}


func _saver(files: Dictionary) -> BuildSaver:
	var saver := BuildSaver.new()
	saver.backup_dir = String(files["dir"]).path_join("sicherung")
	saver.check_dir = String(files["dir"]).path_join("pruefung")
	saver.refresh_cache = false
	return saver


func _catalog(root: String) -> AssetCatalog:
	var data := AssetCatalogData.new()
	data.root_dir = root
	return AssetCatalog.scan(data)


func _move(files: Dictionary, scene: String, category: String, category_name := "", unsaved := false,
		probe := Callable()) -> Dictionary:
	return AssetCategory.move(scene, category, category_name, files["root"], files["roots"], PackedStringArray(),
			_catalog(files["root"]), unsaved, _saver(files), "", probe)


func _plan(files: Dictionary, scene: String, category: String, category_name := "", unsaved := false,
		blocked := "") -> Dictionary:
	return AssetCategory.plan(scene, category, category_name, files["root"],
			AssetCategory.scan(scene, files["roots"]), _catalog(files["root"]), unsaved, blocked)


# --- Textarbeit -----------------------------------------------------------------------

func test_text() -> void:
	var text := wrapper_text("Puppe", "Puppe").replace("[gd_scene format=3]", "[gd_scene format=3 uid=\"%s\"]" % _uid)
	var with := AssetWrapper.with_category_name(text, "Kisten & Truhen")
	check(with.contains("metadata/anzeigename = \"Puppe\"\nmetadata/kategoriename = \"Kisten & Truhen\""),
			"Kategoriename nach dem Anzeigenamen eingefügt")
	check(with.begins_with("[gd_scene format=3 uid=\"%s\"]" % _uid), "Kopf samt uid unverändert")
	check_equal(AssetWrapper.with_category_name(with, ""), text, "Entfernen ergibt den alten Text")
	check(AssetWrapper.with_category_name(with, "Puppen").contains("metadata/kategoriename = \"Puppen\""), "ersetzt")
	check_equal(AssetWrapper.with_category_name(with, "Puppen").split("\n").size(), with.split("\n").size(),
			"Ersetzen ändert nur eine Zeile")
	var no_name := "[gd_scene format=3]\n\n[node name=\"X\" type=\"Node3D\"]\nscript = ExtResource(\"1\")\n\n[node name=\"Y\" type=\"Node3D\" parent=\".\"]\n"
	check(AssetWrapper.with_category_name(no_name, "A").contains("script = ExtResource(\"1\")\nmetadata/kategoriename = \"A\"\n\n[node name=\"Y\""),
			"ohne Anzeigenamen am Ende der Wurzel")
	# Pfad umschreiben: id= und uid= bleiben.
	var old_path := "res://welt/a/puppe.tscn"
	var new_path := "res://welt/b/puppe.tscn"
	var zone := "[ext_resource type=\"PackedScene\" uid=\"uid://x1\" path=\"%s\" id=\"3_p\"]\n[ext_resource type=\"PackedScene\" path=\"%s\" id=\"4_p\"]\n[ext_resource type=\"PackedScene\" path=\"%s2\" id=\"5_p\"]" % [old_path, old_path, old_path.get_basename()]
	var rewritten := AssetCategory.rewrite_text(zone, old_path, new_path, "b", false)
	check(rewritten.contains("uid=\"uid://x1\" path=\"%s\" id=\"3_p\"" % new_path), "mit uid=: nur der Pfad neu")
	check(rewritten.contains("path=\"%s\" id=\"4_p\"" % new_path), "ohne uid=")
	check(rewritten.contains("path=\"%s2\"" % old_path.get_basename()), "längerer Pfad bleibt")
	check_equal(AssetCategory.verify_rewrite(zone, rewritten, old_path, new_path), "", "Zeilenprüfung bestanden")
	check(AssetCategory.verify_rewrite(zone, rewritten.replace("id=\"4_p\"", "id=\"9_p\""), old_path, new_path) != "",
			"fremde Änderung erkannt")
	var catalog := catalog_text(old_path, "a")
	var catalog_new := AssetCategory.rewrite_text(catalog, old_path, new_path, "b", true)
	check(catalog_new.contains("scene = \"%s\"\ncategory = &\"b\"" % new_path), "Katalog-Eintrag: Szene und Kategorie")
	check_equal(AssetCategory.verify_rewrite(catalog, catalog_new, old_path, new_path), "", "Katalog: Zeilenprüfung")
	check(AssetUsage.contains_path("x = \"%s\"" % old_path, old_path), "Pfad in Anführungszeichen")
	check(AssetUsage.contains_path("id;%s;2" % old_path, old_path), "Pfad in einer CSV-Zelle")
	check(not AssetUsage.contains_path("%s.bak" % old_path, old_path), "längerer Pfad zählt nicht")
	check_equal(AssetCategory.preview_text(7, 3), "1 Datei wird verschoben, 7 Verweise in 3 Dateien werden umgeschrieben.",
			"Vorschau Mehrzahl")
	check_equal(AssetCategory.preview_text(1, 1), "1 Datei wird verschoben, 1 Verweis in 1 Datei wird umgeschrieben.",
			"Vorschau Einzahl")
	check_equal(AssetCategory.preview_text(0, 0), AssetCategory.PREVIEW_NONE, "Vorschau ohne Verweise")


# --- Verschieben ----------------------------------------------------------------------

## AK 1, 5: bestehende Kategorie; Verweise in Gebieten, anderer Szene und
## Katalog; uid bleibt; Kategoriename geht an den verbleibenden Wrapper.
func test_bestehende_kategorie() -> void:
	var files := _files("bestehend")
	var puppe := String(files["puppe"])
	var target := String(files["root"]).path_join("zaeune/puppe.tscn")
	var old_wrapper := FileAccess.get_file_as_string(puppe)
	var plan := _plan(files, puppe, "zaeune")
	check(plan["ok"], "möglich: %s" % plan["error"])
	check_equal(plan["count"], 4, "4 Verweise (dorf, wiese, gruppe, katalog)")
	check_equal((plan["files"] as Dictionary).size(), 4, "in 4 Dateien")
	check_equal(plan["heir"], files["kiste"], "Holzkiste übernimmt den Kategorienamen")
	check_equal(String(plan["text"]).split("\n")[0], "1 Datei wird verschoben, 4 Verweise in 4 Dateien werden umgeschrieben.",
			"Vorschau")
	var result := _move(files, puppe, "zaeune")
	check(result["ok"], "verschoben: %s" % result["error"])
	check(not FileAccess.file_exists(puppe) and FileAccess.file_exists(target), "Datei gewandert")
	var new_text := FileAccess.get_file_as_string(target)
	check_equal(new_text, AssetWrapper.with_category_name(old_wrapper, ""), "nur kategoriename entfernt")
	check(new_text.begins_with("[gd_scene format=3 uid=\"%s\"]" % _uid), "uid im Kopf bleibt")
	var dorf := FileAccess.get_file_as_string(String(files["zones"]).path_join("dorf.tscn"))
	var wiese := FileAccess.get_file_as_string(String(files["zones"]).path_join("wiese.tscn"))
	check(dorf.contains("path=\"%s\" id=\"3_puppe\"" % target) and not dorf.contains(puppe), "Startdorf zeigt auf neu")
	check(wiese.contains("uid=\"%s\" path=\"%s\" id=\"3_puppe\"" % [_uid, target]), "Wolfswiese: uid= bleibt")
	check_equal(ResourceUID.get_id_path(ResourceUID.text_to_id(_uid)), target, "uid zeigt im Spiel auf den neuen Pfad")
	check(FileAccess.get_file_as_string(String(files["root"]).path_join("gruppen/gruppe.tscn")).contains(target),
			"andere Szene umgeschrieben")
	var catalog := FileAccess.get_file_as_string(String(files["data"]).path_join("katalog.tres"))
	check(catalog.contains("scene = \"%s\"\ncategory = &\"zaeune\"" % target), "Katalog-Eintrag: Pfad und Kategorie")
	check_equal(AssetCatalog.scene_root_meta(files["kiste"], AssetWrapper.META_CATEGORY_NAME), "Puppen",
			"Kategoriename an der Holzkiste")
	check(DirAccess.dir_exists_absolute(String(files["root"]).path_join("puppen")), "nicht leerer Ordner bleibt")
	check_equal(_catalog(files["root"]).category_name(&"puppen"), "Puppen", "alte Kategorie behält ihren Namen")
	check_equal((result["backups"] as PackedStringArray).size(), 6, "Sicherung: Wrapper, 4 Verweise, Erbe")
	check(not FileAccess.file_exists(target + ".tmp"), "keine .tmp übrig")
	# „Neustart“: Gebiete laden mit den Exemplaren unter dem neuen Pfad.
	for zone_file in ["dorf.tscn", "wiese.tscn"]:
		var scene := ResourceLoader.load(String(files["zones"]).path_join(zone_file), "PackedScene",
				ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
		check(scene != null and scene.can_instantiate(), "%s lädt" % zone_file)
		if scene != null:
			var node := scene.instantiate()
			var props := node.get_node(^"Props")
			for child in props.get_children():
				if String(child.name).begins_with("Puppe"):
					check_equal(child.scene_file_path, target, "%s/%s ist Instanz des neuen Pfads" % [zone_file, child.name])
			node.free()
	# Rückweg: zurückwechseln ist immer möglich; der Ordner zaeune bleibt (Zaun).
	var back := _move(files, target, "puppen")
	check(back["ok"], "zurück: %s" % back["error"])
	check(FileAccess.file_exists(puppe), "wieder am alten Platz")


## AK 5: neue Kategorie (Ordner wie die ID, Name als Metadatum); letzter
## Wrapper verlässt den Ordner → Ordner weg; Name eines vorhandenen Ordners.
func test_neue_kategorie() -> void:
	var files := _files("neu")
	var kiste := String(files["kiste"])
	var plan := _plan(files, kiste, "", "Kisten & Truhen")
	check(plan["ok"] and plan["new_folder"], "neue Kategorie möglich: %s" % plan["error"])
	check_equal(plan["category"], "kisten_truhen", "Ordner wie die ID")
	check_equal(plan["text"], AssetCategory.PREVIEW_NONE, "ohne Verweise, ohne Erben")
	var result := _move(files, kiste, "", "Kisten & Truhen")
	check(result["ok"], "verschoben: %s" % result["error"])
	var target := String(files["root"]).path_join("kisten_truhen/holzkiste.tscn")
	check_equal(AssetCatalog.scene_root_meta(target, AssetWrapper.META_CATEGORY_NAME), "Kisten & Truhen",
			"Kategoriename gesetzt")
	check_equal(_catalog(files["root"]).category_name(&"kisten_truhen"), "Kisten & Truhen", "Katalog zeigt den Namen")
	# Name eines vorhandenen Ordners: der Ordner wird genutzt, kein Metadatum.
	var existing := _plan(files, files["puppe"], "", "Zäune")
	check(existing["ok"] and not existing["new_folder"], "vorhandener Ordner")
	check(String(existing["text"]).contains(AssetCategory.EXISTING_FOLDER % "zaeune"), "Hinweis in der Vorschau")
	check_equal(existing["category_name"], "", "eingetippter Name wird ignoriert")
	# Letzter Wrapper verlässt puppen/: Ordner weg, kein Erbe.
	var puppe := String(files["puppe"])
	var last := _plan(files, puppe, "kisten_truhen")
	check_equal(last["heir"], "", "kein verbleibender Wrapper")
	var moved := _move(files, puppe, "kisten_truhen")
	check(moved["ok"] and moved["removed_dir"], "verschoben, leerer Ordner entfernt: %s" % moved["error"])
	check(not DirAccess.dir_exists_absolute(String(files["root"]).path_join("puppen")), "puppen/ ist weg")
	check_equal(AssetCatalog.scene_root_meta(String(files["root"]).path_join("kisten_truhen/puppe.tscn"),
			AssetWrapper.META_CATEGORY_NAME), "", "Ziel bestehend: Kategoriename entfernt")


## AK 4: jeder Abbruchgrund ändert nichts.
func test_abbrueche() -> void:
	var files := _files("abbruch")
	var puppe := String(files["puppe"])
	var before := _tree_hashes(files["dir"])
	var cases := [
		[_plan(files, files["zaun"], "puppen"), AssetCategory.HAND_SCENE, "Handszene"],
		[_plan(files, "res://scenes/world/props/house.tscn", "puppen"), AssetCategory.HAND_SCENE, "Handeintrag"],
		[_plan(files, puppe, "zaeune", "", true), AssetCategory.SAVE_FIRST, "ungespeichert"],
		[_plan(files, puppe, "zaeune", "", false, BuildMode.BLOCKED_MESSAGE), BuildMode.BLOCKED_MESSAGE, "Sitzung"],
		[_plan(files, puppe, "puppen"), AssetCategory.NOTHING_CHANGED, "gleiche Kategorie"],
		[_plan(files, puppe, "", "  "), AssetCategory.NO_CATEGORY, "leerer Name"],
		[_plan(files, puppe, "", "Puppen"), AssetCategory.NOTHING_CHANGED, "neuer Name = aktueller Ordner"],
		[_plan(files, "", "zaeune"), AssetCategory.NO_ASSET, "nichts gewählt"]]
	for entry: Array in cases:
		check(not entry[0]["ok"], "%s gesperrt" % entry[2])
		check_equal(entry[0]["error"], entry[1], entry[2])
	# Datei im Ziel gibt es schon.
	var blocker := String(files["root"]).path_join("zaeune/puppe.tscn")
	_write(blocker, FileAccess.get_file_as_string(REAL_ZAUN))
	var exists := _move(files, puppe, "zaeune")
	check_equal(exists["error"], AssetCategory.TARGET_EXISTS % BuildSaver.display_path(blocker), "Datei im Ziel")
	DirAccess.remove_absolute(blocker)
	# Nicht umschreibbar: Skript, Tabelle, Vorschaubild.
	var script := String(files["data"]).path_join("hilfe.gd")
	_write(script, "const P := \"%s\"\n" % puppe)
	var csv := String(files["data"]).path_join("tabelle.csv")
	_write(csv, "id;szene\nx;%s\n" % puppe)
	var png := puppe.get_basename() + ".png"
	_write(png, "kein Bild")
	var fixed := _move(files, puppe, "zaeune")
	check_equal(fixed["error"], AssetCategory.FIXED_REFERENCES % ", ".join(PackedStringArray([
			BuildSaver.display_path(script), BuildSaver.display_path(csv), BuildSaver.display_path(png)])),
			"Fundstellen genannt")
	for f in [script, csv, png]:
		DirAccess.remove_absolute(f)
	check_equal(_tree_hashes(files["dir"]), before, "nach allen Abbrüchen nichts verändert")
	check(not DirAccess.dir_exists_absolute(String(files["dir"]).path_join("sicherung")), "keine Sicherung angelegt")


## AK 4: Fehler mitten im Vorgang (Probeladen einer Gebiets-Szene schlägt
## fehl): alles zurückgespielt, neuer Ordner wieder weg.
func test_zurueckspielen() -> void:
	var files := _files("rueckweg")
	var puppe := String(files["puppe"])
	var before := _tree_hashes(files["dir"])
	var wiese := String(files["zones"]).path_join("wiese.tscn")
	var result := _move(files, puppe, "", "Figuren", false, func(path: String) -> bool: return path != wiese)
	check(not result["ok"], "abgebrochen")
	check(String(result["error"]).ends_with("alles zurückgespielt."), "Meldung: %s" % result["error"])
	check(String(result["error"]).contains(BuildSaver.display_path(wiese)), "nennt die Datei")
	check_equal(_tree_hashes(files["dir"]), before, "alle Dateien wie vorher")
	check(not DirAccess.dir_exists_absolute(String(files["root"]).path_join("figuren")), "neuer Ordner entfernt")
	check(FileAccess.file_exists(puppe), "Wrapper am alten Platz")
	check_equal((result["backups"] as PackedStringArray).size(), 6, "Sicherungen angelegt")


# --- Laufende Welt ----------------------------------------------------------------------

func _setup(sub: String) -> Dictionary:
	_teardown()
	var files := _files(sub)
	_mode = BuildMode.new()
	_mode.editor_check = func() -> bool: return true
	_mode.online_check = func() -> bool: return false
	var data := AssetCatalogData.new()
	data.root_dir = files["root"]
	data.inbox_dir = String(files["dir"]).path_join("modelle")
	data.zones_dir = files["zones"]
	data.preview_cache_dir = DIR.path_join("vorschau")
	_mode.catalog_data = data
	_mode.saver.backup_dir = String(files["dir"]).path_join("sicherung")
	_mode.saver.check_dir = String(files["dir"]).path_join("pruefung")
	_mode.saver.editor_layout_path = String(files["dir"]).path_join("editor_layout.cfg")
	_mode.saver.refresh_cache = false
	for f in ["dorf.tscn", "wiese.tscn"]:
		var scene := ResourceLoader.load(String(files["zones"]).path_join(f), "PackedScene",
				ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
		var zone := scene.instantiate()
		zone.scene_file_path = String(files["zones"]).path_join(f)
		tree.root.add_child(zone)
		_zones.append(zone)
	tree.root.add_child(_mode)
	_mode.register_tool(BuildSelectTool.new())
	_mode.register_tool(BuildPlaceTool.new())
	_mode.register_tool(BuildAssetTool.new())
	_mode.start()
	return files


func _teardown() -> void:
	if is_instance_valid(_mode):
		_mode.stop()
		_mode.free()
	for zone in _zones:
		if is_instance_valid(zone):
			zone.free()
	_zones.clear()
	_mode = null
	tree.paused = false


## AK 2, 3: Exemplare zeigen auf den neuen Pfad, Verlauf geleert, Strg+D,
## Löschen und Speichern funktionieren, „Neustart“ lädt dieselben Objekte.
func test_laufende_welt() -> void:
	var files := _setup("welt")
	var puppe := String(files["puppe"])
	var target := String(files["root"]).path_join("zaeune/puppe.tscn")
	var dorf := _mode.find_zone_node(String(files["zones"]).path_join("dorf.tscn"), "Props/Puppe")
	var dorf_transform := dorf.transform
	# Ein gespeicherter Schritt im Verlauf (ein Zaun, die Puppen bleiben).
	_mode.place_scene(files["zaun"], Vector2(10, 10), 0.0)
	_mode.save()
	check(_mode.history.can_undo() and not _mode.has_unsaved(), "ein gespeicherter Schritt im Verlauf")
	var result := _mode.change_category(puppe, "zaeune")
	check(result["ok"], "gewechselt: %s" % result["error"])
	check_equal(result["instances"], 3, "3 Exemplare in der Welt umgesetzt")
	check(not _mode.history.can_undo() and not _mode.history.can_redo(), "Verlauf geleert")
	check_equal(dorf.scene_file_path, target, "Exemplar zeigt auf den neuen Pfad")
	check(dorf.transform.is_equal_approx(dorf_transform), "Exemplar bleibt, wo es war")
	var report := "\n".join(_mode.get_save_report())
	check_equal((result["files"] as PackedStringArray).size(), 3, "umgeschriebene Dateien im Ergebnis")
	check(report.contains("3 Verweise in 3 Dateien umgeschrieben"), "Zahl der Dateien in der Meldung")
	check(report.contains("Kategorie gewechselt: Puppe → zaeune") and report.contains("Verlauf geleert"),
			"Meldung im Infofeld: %s" % report)
	check(report.contains(BuildMode.CATEGORY_RELOAD_HINT), "Hinweis „Neu laden“")
	check(_mode.get_catalog().find(target).get("category") == &"zaeune", "Katalog: neue Kategorie")
	check(_mode.get_catalog().find(puppe).is_empty(), "alter Pfad nicht mehr im Katalog")
	check_equal(_mode.get_asset_usage().total(target), 3, "„Wo benutzt?“ zählt unter dem neuen Pfad")
	# Strg+D und Löschen, dann speichern: die Datei nennt nur den neuen Pfad.
	_mode.select_node(dorf)
	var copy := _mode.duplicate_selected()
	check(copy != null and copy.scene_file_path == target, "Kopie ist Instanz des neuen Pfads")
	var wiese := _mode.find_zone_node(String(files["zones"]).path_join("wiese.tscn"), "Props/Puppe")
	_mode.select_node(wiese)
	check(_mode.delete_selected(), "Löschen geht")
	_mode.undo()
	check(_mode.find_zone_node(String(files["zones"]).path_join("wiese.tscn"), "Props/Puppe") != null,
			"Rückgängig stellt mit dem neuen Pfad wieder her")
	var saved := _mode.save()
	check(saved["ok"], "gespeichert: %s" % " | ".join(saved["lines"]))
	var dorf_text := FileAccess.get_file_as_string(String(files["zones"]).path_join("dorf.tscn"))
	check(not dorf_text.contains(puppe) and dorf_text.contains(target), "Startdorf nennt nur den neuen Pfad")
	# Neustart: Gebiet frisch laden, gleiche Zahl, Namen und Transform.
	var scene := ResourceLoader.load(String(files["zones"]).path_join("dorf.tscn"), "PackedScene",
			ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var fresh := scene.instantiate()
	var names := PackedStringArray()
	for child in fresh.get_node(^"Props").get_children():
		if child.scene_file_path == target:
			names.append(String(child.name))
	check_equal(names.size(), 3, "drei Puppen nach dem Neuladen (%s)" % ", ".join(names))
	check(names.has("Puppe") and names.has("Puppe2"), "Namen bleiben")
	check((fresh.get_node(^"Props/Puppe") as Node3D).transform.is_equal_approx(dorf_transform), "Transform gleich")
	fresh.free()
	# Ungespeichert: Wechsel gesperrt; Sitzung: gesperrt.
	_mode.place_scene(files["zaun"], Vector2(12, 10), 0.0)
	check_equal(_mode.category_plan(target, "puppen")["error"], AssetCategory.SAVE_FIRST, "erst speichern")
	_mode.undo()
	_mode.online_check = func() -> bool: return true
	check_equal(_mode.category_plan(target, "puppen")["error"], BuildMode.BLOCKED_MESSAGE, "nur ohne Sitzung")
	_mode.online_check = func() -> bool: return false
	_teardown()


## Bereich „Kategorie“ im Panel: vorbelegt, Vorschau, Verschieben,
## Handszene gesperrt.
func test_panel() -> void:
	var files := _setup("panel")
	var puppe := String(files["puppe"])
	_mode.select_tool(&"assets")
	var tool := _mode.get_active_tool() as BuildAssetTool
	var panel := tool.get_panel()
	panel.set_view(BuildAssetPanel.VIEW_LIST)
	panel.choose_asset(puppe)
	check_equal(panel.get_move_category(), "puppen", "aktuelle Kategorie vorbelegt")
	check(panel.get_move_categories().has("zaeune"), "vorhandene Ordner in der Auswahl")
	check(panel.get_move_button().disabled and panel.get_move_error_text() == "", "gesperrt, ohne Meldung")
	panel.set_move_category("zaeune")
	check(not panel.get_move_button().disabled, "Verschieben frei")
	check(panel.get_move_preview_text().begins_with("1 Datei wird verschoben, 3 Verweise in 3 Dateien"),
			"Vorschau: %s" % panel.get_move_preview_text())
	panel.set_move_category_name("")
	check_equal(panel.get_move_error_text(), AssetCategory.NO_CATEGORY, "leerer Name")
	panel.set_move_category_name("Figuren")
	check(not panel.get_move_button().disabled, "neue Kategorie frei")
	panel.get_move_button().pressed.emit()
	var target := String(files["root"]).path_join("figuren/puppe.tscn")
	check(FileAccess.file_exists(target) and not FileAccess.file_exists(puppe), "verschoben")
	check_equal(panel.get_chosen_asset(), target, "neuer Pfad gewählt")
	check_equal(panel.get_move_category(), "figuren", "Auswahl zeigt die neue Kategorie")
	check_equal(_mode.get_catalog().category_name(&"figuren"), "Figuren", "Kategoriename im Katalog")
	panel.choose_asset(files["zaun"])
	check_equal(panel.get_move_error_text(), AssetCategory.HAND_SCENE, "Handszene gesperrt")
	check(panel.get_move_option().disabled, "Auswahl gesperrt")
	_teardown()
