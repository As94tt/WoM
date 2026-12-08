extends TestSuite
## Asset-Manager des Bau-Modus (#162, W7a): ID aus dem Namen, Liste der
## noch nicht eingebundenen .glb, Hinweis „noch nicht importiert“,
## Wrapper-Szene mit Kiste bzw. ohne Kollision, Boden-Andocken, doppelte ID
## und bereits eingebundenes Modell blockieren, Katalog findet das neue
## Asset.
##
## Geschrieben wird nur unter user://test_asset_manager/ (umgeleiteter
## Zielordner statt assets/welt/). Als importiertes Modell dient die
## vorhandene training_dummy.glb (nur gelesen), als nicht importiertes eine
## Kopie davon unter user://. assets/welt/ bleibt unverändert (Prüfsummen).

const DIR := "user://test_asset_manager"
const DUMMY_DIR := "res://assets/models/training_dummy"
const DUMMY := "res://assets/models/training_dummy/training_dummy.glb"
const DUMMY_UID := "uid://8lrpyh05grce"
const ZAUN := "res://assets/welt/zaeune/zaun.tscn"
const REAL_ROOT := "res://assets/welt"

var _real_hashes: Dictionary = {}


func before_all() -> void:
	_real_hashes = _hashes(REAL_ROOT)
	_remove_dir(DIR)


func after_all() -> void:
	_remove_dir(DIR)
	check_equal(_hashes(REAL_ROOT), _real_hashes, "assets/welt/ unverändert")


func _hashes(root: String) -> Dictionary:
	var result := {}
	for scene in AssetWrapper.scenes_in(root):
		result[scene] = FileAccess.get_md5(scene)
	return result


func _remove_dir(path: String) -> void:
	if not path.begins_with("user://test_") or not DirAccess.dir_exists_absolute(path):
		return
	for sub in DirAccess.get_directories_at(path):
		_remove_dir(path.path_join(sub))
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)


func _copy(from: String, to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to.get_base_dir())
	var f := FileAccess.open(to, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(from))
	f.close()


## Zielordner mit einer vorhandenen Kategorie „zaeune“ (Kopie des Zauns).
func _root(sub: String) -> String:
	var root := DIR.path_join(sub).path_join("welt")
	_remove_dir(DIR.path_join(sub))
	_copy(ZAUN, root.path_join("zaeune/zaun.tscn"))
	return root


func _form(name: String, category: String, collision := AssetWrapper.COLLISION_BOX, snap := true) -> Dictionary:
	return {"model": DUMMY, "name": name, "category": category, "collision": collision, "ground_snap": snap}


func test_id_aus_name() -> void:
	check_equal(AssetWrapper.id_from_name("Großer Zaun"), "grosser_zaun", "ß→ss, Leerzeichen→_")
	check_equal(AssetWrapper.id_from_name("  Äpfel-Baum!! "), "aepfel_baum", "ä→ae, Sonderzeichen→_, Ränder")
	check_equal(AssetWrapper.id_from_name("Öl & Über  2"), "oel_ueber_2", "ö, ü, mehrfache _ zusammengefasst")
	check_equal(AssetWrapper.id_from_name("ZAUN"), "zaun", "klein")
	check_equal(AssetWrapper.id_from_name("###"), "", "nur Sonderzeichen: keine ID")
	check_equal(AssetWrapper.id_from_name(""), "", "leer")
	check_equal(AssetWrapper.node_name_for_id("grosser_zaun"), "GrosserZaun", "Knotenname in PascalCase")
	check_equal(AssetWrapper.scene_path_for("res://assets/welt", "zaeune", "grosser_zaun"),
			"res://assets/welt/zaeune/grosser_zaun.tscn", "Dateiname")


func test_liste_und_import() -> void:
	var inbox := DIR.path_join("liste/modelle")
	var root := _root("liste")
	_copy(DUMMY, inbox.path_join("puppe.glb"))
	_copy(DUMMY, inbox.path_join("unter/kiste_alt.glb"))
	_copy(ZAUN, inbox.path_join("kein_modell.tscn"))
	var models := AssetWrapper.list_models(inbox, root)
	var files: Array = models.map(func(m: Dictionary) -> String: return m["file"])
	check_equal(files, ["puppe.glb", "kiste_alt.glb"], "nur .glb, auch in Unterordnern")
	check(not models[0]["imported"], "Kopie ohne .glb.import: nicht importiert")
	check_equal(models[0]["name"], "Puppe", "Namensvorschlag aus dem Dateinamen")
	var form := _form("Puppe", "puppen")
	form["model"] = models[0]["path"]
	check_equal(AssetWrapper.validate(form, root), AssetWrapper.NOT_IMPORTED, "Anlegen gesperrt: nicht importiert")
	var result := AssetWrapper.create(form, root)
	check(not result["ok"] and result["error"] == AssetWrapper.NOT_IMPORTED, "nichts angelegt")
	check(not DirAccess.dir_exists_absolute(root.path_join("puppen")), "kein Ordner angelegt")
	# Das importierte Modell im Repo.
	check(AssetWrapper.is_imported(DUMMY), "training_dummy.glb ist importiert")
	check_equal(AssetWrapper.import_uid(DUMMY), DUMMY_UID, "uid aus der .glb.import")
	var real := AssetWrapper.list_models(DUMMY_DIR, root)
	check(real.size() == 1 and real[0]["imported"], "importiertes Modell in der Liste")
	check_equal(AssetWrapper.categories_in(root), PackedStringArray(["zaeune"]), "Kategorien = Ordner")
	check_equal(AssetWrapper.list_models("user://gibt_es_nicht", root).size(), 0, "fehlender Eingangsordner: leer")


func test_formular_pruefen() -> void:
	var root := _root("pruefen")
	var catalog_data := AssetCatalogData.new()
	catalog_data.root_dir = root
	var entry := AssetCatalogEntry.new()
	entry.scene = "res://scenes/world/props/big_tree.tscn"
	entry.category = &"baeume"
	catalog_data.entries = [entry]
	var catalog := AssetCatalog.scan(catalog_data)
	check_equal(AssetWrapper.validate(_form("Puppe", "puppen"), root, catalog), "", "gültig")
	var form := _form("Puppe", "puppen")
	form["model"] = ""
	check_equal(AssetWrapper.validate(form, root), AssetWrapper.NO_MODEL, "ohne Modell")
	check_equal(AssetWrapper.validate(_form("  ", "puppen"), root), AssetWrapper.NO_NAME, "ohne Name")
	check_equal(AssetWrapper.validate(_form("!!!", "puppen"), root), AssetWrapper.BAD_NAME, "Name ohne Buchstaben")
	check_equal(AssetWrapper.validate(_form("Puppe", " "), root), AssetWrapper.NO_CATEGORY, "ohne Kategorie")
	check_equal(AssetWrapper.validate(_form("Zaun", "steine"), root, catalog),
			AssetWrapper.ID_TAKEN % ["zaun", root.path_join("zaeune/zaun.tscn")], "ID in anderer Kategorie belegt")
	check_equal(AssetWrapper.validate(_form("Big Tree", "baeume"), root, catalog),
			AssetWrapper.ID_TAKEN % ["big_tree", "scenes/world/props/big_tree.tscn"], "ID eines Katalog-Eintrags belegt")


func test_anlegen_mit_kiste() -> void:
	var root := _root("kiste")
	var result := AssetWrapper.create(_form("Übungspuppe groß", "Puppen & Ziele"), root)
	check(result["ok"], "angelegt: %s" % result["error"])
	var path := root.path_join("puppen_ziele/uebungspuppe_gross.tscn")
	check_equal(result["path"], path, "Datei <kategorie>/<id>.tscn, neue Kategorie als Ordner")
	check(not FileAccess.file_exists(path + ".tmp"), "keine .tmp übrig")
	var text := FileAccess.get_file_as_string(path)
	check(text.contains("uid=\"%s\" path=\"%s\"" % [DUMMY_UID, DUMMY]), "Verweis auf die .glb mit uid")
	check(text.contains("[sub_resource type=\"BoxShape3D\""), "Kiste als sub_resource")
	check(not text.contains("training_dummy_texture"), "nur die .glb, keine Texturen")
	var scene := ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	check(scene != null and scene.can_instantiate(), "Szene lädt")
	var root_node := scene.instantiate() as Node3D
	check_equal(String(root_node.name), "UebungspuppeGross", "Wurzel Node3D mit Knotennamen")
	check(root_node.get_script() != null and root_node.get_script().resource_path == AssetWrapper.GROUND_SNAP_SCRIPT,
			"Boden-Andocken an der Wurzel")
	var model := root_node.get_node_or_null(^"Modell")
	check(model != null and model.scene_file_path == DUMMY, "Kind „Modell“ = Instanz der .glb")
	var body := root_node.get_node_or_null(^"Kollision") as StaticBody3D
	check(body != null and body.collision_layer == 1 and body.collision_mask == 0, "StaticBody3D auf Ebene 1, Maske 0")
	var shape_node := root_node.get_node_or_null(^"Kollision/Form") as CollisionShape3D
	var box := shape_node.shape as BoxShape3D if shape_node != null else null
	check(box != null, "CollisionShape3D mit BoxShape3D")
	var measured := AssetWrapper.measure(DUMMY)
	check(measured.size.y > 0.5, "Modell vermessen: %s" % measured)
	if box != null:
		check_near(box.size.x, measured.size.x, 0.002, "Breite aus den Mesh-Grenzen")
		check_near(box.size.y, measured.size.y, 0.002, "Höhe aus den Mesh-Grenzen")
		check_near(shape_node.position.y, measured.get_center().y, 0.002, "Kiste mittig auf dem Modell")
	check(AssetCatalog.has_world_collision(root_node), "Katalog erkennt die Kollision")
	root_node.free()
	# Doppelt: gleiche ID und dasselbe Modell blockieren, nichts überschrieben.
	var before := FileAccess.get_md5(path)
	var again := AssetWrapper.create(_form("Übungspuppe groß", "andere"), root)
	check(not again["ok"] and again["error"].begins_with("Modell ist bereits eingebunden"), "Modell schon eingebunden")
	check_equal(AssetWrapper.list_models(DUMMY_DIR, root).size(), 0, "eingebundenes Modell nicht mehr in der Liste")
	check_equal(FileAccess.get_md5(path), before, "nichts überschrieben")
	check(not DirAccess.dir_exists_absolute(root.path_join("andere")), "kein Ordner für den Fehlversuch")
	# Katalog liest den Zielordner neu ein: neues Asset mit Kollision.
	var data := AssetCatalogData.new()
	data.root_dir = root
	var catalog := AssetCatalog.scan(data)
	var item := catalog.find(path)
	check(not item.is_empty(), "neues Asset im Katalog")
	check_equal(item.get("category"), &"puppen_ziele", "Kategorie = Ordner")
	check_equal(catalog.category_name(&"puppen_ziele"), "puppen_ziele", "Anzeigename = Ordnername")
	check_equal(item.get("node_name"), "UebungspuppeGross", "Knotenname beim Setzen")
	check(item.get("collision", false), "mit Kollision")


func test_anlegen_ohne_kollision() -> void:
	var root := _root("ohne")
	var result := AssetWrapper.create(_form("Puppe", "zaeune", AssetWrapper.COLLISION_NONE, false), root)
	check(result["ok"], "angelegt: %s" % result["error"])
	var text := FileAccess.get_file_as_string(result["path"])
	check(not text.contains("StaticBody3D") and not text.contains("BoxShape3D"), "keine Kollision")
	check(not text.contains("ground_snap"), "ohne Boden-Andocken")
	var scene := ResourceLoader.load(result["path"], "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var node := scene.instantiate() as Node3D
	check(node.get_script() == null, "Wurzel ohne Skript")
	check_equal(node.get_child_count(), 1, "nur das Modell")
	check(not AssetCatalog.has_world_collision(node), "Katalog: ohne Kollision")
	node.free()


func test_text_der_wrapper_szene() -> void:
	var box := AssetWrapper.collision_box(AABB(Vector3(-0.5, 0, -0.25), Vector3(1, 2.00049, 0.5)))
	check_equal(box.size, Vector3(1, 2, 0.5), "auf Millimeter gerundet")
	check_near(AssetWrapper.collision_box(AABB(Vector3.ZERO, Vector3(2, 0, 2))).size.y, AssetWrapper.MIN_BOX_SIZE,
			0.0001, "flaches Modell: Mindestdicke")
	var text := AssetWrapper.scene_text("res://assets/modelle/zaun.glb", "", "Zaun", AssetWrapper.COLLISION_BOX, box, true)
	var expected := "\n".join([
		"[gd_scene format=3]",
		"",
		"[ext_resource type=\"PackedScene\" path=\"res://assets/modelle/zaun.glb\" id=\"1_modell\"]",
		"[ext_resource type=\"Script\" path=\"res://scripts/world/ground_snap.gd\" id=\"2_snap\"]",
		"",
		"[sub_resource type=\"BoxShape3D\" id=\"BoxShape3D_kiste\"]",
		"size = Vector3(1, 2, 0.5)",
		"",
		"[node name=\"Zaun\" type=\"Node3D\"]",
		"script = ExtResource(\"2_snap\")",
		"",
		"[node name=\"Modell\" parent=\".\" instance=ExtResource(\"1_modell\")]",
		"",
		"[node name=\"Kollision\" type=\"StaticBody3D\" parent=\".\"]",
		"collision_layer = 1",
		"collision_mask = 0",
		"",
		"[node name=\"Form\" type=\"CollisionShape3D\" parent=\"Kollision\"]",
		"position = Vector3(0, 1, 0)",
		"shape = SubResource(\"BoxShape3D_kiste\")",
		""])
	check_equal(text, expected, "Text der Wrapper-Szene ohne uid")
