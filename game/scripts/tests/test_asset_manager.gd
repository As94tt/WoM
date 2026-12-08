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


func _form(name: String, category: String, collision := AssetWrapper.COLLISION_BOX, snap := true,
		category_name := "") -> Dictionary:
	return {"model": DUMMY, "name": name, "category": category, "category_name": category_name,
			"collision": collision, "ground_snap": snap}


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
	var result := AssetWrapper.create(_form("Übungspuppe groß", "Puppen & Ziele", AssetWrapper.COLLISION_BOX, true,
			"Puppen & Ziele"), root)
	check(result["ok"], "angelegt: %s" % result["error"])
	var path := root.path_join("puppen_ziele/uebungspuppe_gross.tscn")
	check_equal(result["path"], path, "Datei <kategorie>/<id>.tscn, neue Kategorie als Ordner")
	check(not FileAccess.file_exists(path + ".tmp"), "keine .tmp übrig")
	var text := FileAccess.get_file_as_string(path)
	check(text.contains("uid=\"%s\" path=\"%s\"" % [DUMMY_UID, DUMMY]), "Verweis auf die .glb mit uid")
	check(text.contains("[sub_resource type=\"BoxShape3D\""), "Kiste als sub_resource")
	check(not text.contains("training_dummy_texture"), "nur die .glb, keine Texturen")
	check(text.contains("metadata/anzeigename = \"Übungspuppe groß\""), "eingetippter Name als Metadatum")
	check(text.contains("metadata/kategoriename = \"Puppen & Ziele\""), "Name der neuen Kategorie als Metadatum")
	var scene := ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	check(scene != null and scene.can_instantiate(), "Szene lädt")
	var root_node := scene.instantiate() as Node3D
	check_equal(String(root_node.name), "UebungspuppeGross", "Wurzel Node3D mit Knotennamen")
	check(root_node.get_script() != null and root_node.get_script().resource_path == AssetWrapper.GROUND_SNAP_SCRIPT,
			"Boden-Andocken an der Wurzel")
	check_equal(root_node.get_meta(AssetWrapper.META_DISPLAY_NAME, ""), "Übungspuppe groß", "Anzeigename an der Wurzel")
	var model := root_node.get_node_or_null(^"Modell") as Node3D
	check(model != null and model.scene_file_path == DUMMY, "Kind „Modell“ = Instanz der .glb")
	var body := root_node.get_node_or_null(^"Kollision") as StaticBody3D
	check(body != null and body.collision_layer == 1 and body.collision_mask == 0, "StaticBody3D auf Ebene 1, Maske 0")
	var shape_node := root_node.get_node_or_null(^"Kollision/Form") as CollisionShape3D
	var box := shape_node.shape as BoxShape3D if shape_node != null else null
	check(box != null, "CollisionShape3D mit BoxShape3D")
	var measured := AssetWrapper.measure(DUMMY)
	check(measured.size.y > 0.5, "Modell vermessen: %s" % measured)
	check(measured.position.y < -0.1, "Ursprung der Übungspuppe liegt in der Mitte (Testvoraussetzung)")
	check_near(model.position.y, -measured.position.y, 0.002, "Modell angehoben: Unterkante auf y = 0")
	check_near(AssetWrapper.local_mesh_aabb(root_node).position.y, 0.0, 0.002, "Unterkante im Wrapper bei y = 0")
	if box != null:
		check_near(box.size.x, measured.size.x, 0.002, "Breite aus den Mesh-Grenzen")
		check_near(box.size.y, measured.size.y, 0.002, "Höhe aus den Mesh-Grenzen")
		check_near(shape_node.position.y, measured.size.y * 0.5, 0.002, "Kiste mitangehoben, steht auf y = 0")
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
	check_equal(catalog.category_name(&"puppen_ziele"), "Puppen & Ziele", "Kategoriename aus dem Metadatum")
	check_equal(item.get("name"), "Übungspuppe groß", "Anzeigename aus dem Metadatum")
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
	check(not node.has_meta(AssetWrapper.META_CATEGORY_NAME), "vorhandene Kategorie: kein Kategoriename")
	check_near((node.get_child(0) as Node3D).position.y, -AssetWrapper.measure(DUMMY).position.y, 0.002,
			"auch ohne Kollision auf den Boden angehoben")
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
	check_near(AssetWrapper.ground_offset(AABB(Vector3(0, -0.5, 0), Vector3(1, 1, 1))), 0.5, 0.0001, "Versatz nach oben")
	check_equal(AssetWrapper.ground_offset(AABB()), 0.0, "ohne Meshes kein Versatz")
	var lifted := AssetWrapper.scene_text("res://m.glb", "", "Puppe", AssetWrapper.COLLISION_NONE, AABB(), false, 0.5,
			"Übungs\"puppe\"", "Puppen")
	check(lifted.contains("[node name=\"Puppe\" type=\"Node3D\"]
metadata/anzeigename = \"Übungs\\\"puppe\\\"\"
metadata/kategoriename = \"Puppen\"
"),
			"Metadaten an der Wurzel, Anführungszeichen maskiert")
	check(lifted.contains("instance=ExtResource(\"1_modell\")]
position = Vector3(0, 0.5, 0)
"), "Modell angehoben")


## Bau-Modus mit umgeleitetem Katalog (Zielordner unter DIR) und den
## Werkzeugen „Auswahl“, „Objekte“ und „Assets“.
func _mode(root: String, inbox: String) -> BuildMode:
	var mode := BuildMode.new()
	mode.editor_check = func() -> bool: return true
	mode.online_check = func() -> bool: return false
	var data := AssetCatalogData.new()
	data.root_dir = root
	data.inbox_dir = inbox
	data.preview_cache_dir = DIR.path_join("vorschau")
	mode.catalog_data = data
	tree.root.add_child(mode)
	mode.register_tool(BuildSelectTool.new())
	mode.register_tool(BuildPlaceTool.new())
	mode.register_tool(BuildAssetTool.new())
	mode.start()
	return mode


func test_werkzeug_assets() -> void:
	var root := _root("werkzeug")
	var inbox := DIR.path_join("werkzeug/modelle")
	_copy(DUMMY, inbox.path_join("neue_kiste.glb"))
	var mode := _mode(root, inbox)
	mode.select_tool(&"assets")
	var tool := mode.get_active_tool() as BuildAssetTool
	check(tool != null, "Werkzeug „Assets“ gewählt")
	var panel := tool.get_panel()
	check(panel != null and panel.visible, "Asset-Manager sichtbar")
	check(panel.is_in_group(&"blocks_game_input"), "sperrt die Tastatur der Figur")
	# Nicht importiert: Eintrag grau mit Hinweis, „Anlegen“ gesperrt.
	var copy := inbox.path_join("neue_kiste.glb")
	check_equal(panel.get_listed_models(), PackedStringArray([copy]), "Kopie in der Liste")
	var copy_button := panel.get_model_button(copy)
	check(copy_button.disabled, "nicht importiert: Eintrag deaktiviert")
	check_equal(BuildAssetPanel.model_info_text({"path": copy, "imported": false}), AssetWrapper.NOT_IMPORTED,
			"Hinweis „noch nicht importiert“")
	check(panel.get_create_button().disabled, "Anlegen gesperrt")
	check_equal(panel.get_error_text(), AssetWrapper.NO_MODEL, "Grund: erst ein Modell wählen")
	# Eingangsordner mit dem importierten Modell.
	mode.catalog_data.inbox_dir = DUMMY_DIR
	mode.reload_catalog()
	check_equal(panel.get_listed_models(), PackedStringArray([DUMMY]), "importiertes Modell in der Liste")
	var button := panel.get_model_button(DUMMY)
	check(not button.disabled and button.theme_type_variation == &"ListEntryButton", "wählbarer ListEntryButton")
	button.button_pressed = true
	check_equal(panel.get_chosen(), DUMMY, "Modell gewählt")
	check_equal(panel.get_form()["name"], "Training dummy", "Namensvorschlag")
	check_equal(panel.get_category(), "zaeune", "erste vorhandene Kategorie")
	check(not panel.get_create_button().disabled, "Anlegen frei")
	panel.set_model_name("Zaun")
	check(panel.get_create_button().disabled, "doppelte ID sperrt")
	check(panel.get_error_text().begins_with("ID „zaun“ gibt es schon"), "Grund: ID belegt")
	panel.set_model_name("Übungspuppe")
	panel.set_category("Puppen")
	check_equal(panel.get_category(), "puppen", "neue Kategorie als Ordnername")
	panel.set_collision(AssetWrapper.COLLISION_BOX)
	panel.set_ground_snap(true)
	check_equal(panel.get_file_text(), "Datei: %s" % root.path_join("puppen/uebungspuppe.tscn"), "Zieldatei")
	# Gesperrt, sobald eine Sitzung läuft.
	mode.online_check = func() -> bool: return true
	var blocked := tool.create()
	check(not blocked["ok"] and blocked["error"] == BuildMode.BLOCKED_MESSAGE, "nur ohne Sitzung")
	mode.online_check = func() -> bool: return false
	# Anlegen: Katalog neu, Werkzeug „Objekte“ mit dem neuen Asset.
	panel.get_create_button().pressed.emit()
	var path := root.path_join("puppen/uebungspuppe.tscn")
	check(FileAccess.file_exists(path), "Wrapper-Szene angelegt")
	check(not mode.get_catalog().find(path).is_empty(), "Katalog neu eingelesen")
	check_equal(mode.get_catalog().find(path).get("name"), "Übungspuppe", "Anzeigename mit Umlaut")
	check_equal(mode.get_catalog().category_name(&"puppen"), "Puppen", "eingetippter Kategoriename")
	check_equal(mode.get_active_tool().tool_id, &"objekte", "Werkzeug „Objekte“")
	var place := mode.get_active_tool() as BuildPlaceTool
	check_equal(place.get_chosen(), path, "neues Asset gewählt")
	check(place.get_panel().get_visible_items().has(path), "neues Asset in der Katalog-Leiste")
	var category_button := place.get_panel().get_category_button(&"puppen")
	check(category_button != null and category_button.text == "Puppen (1)", "neue Kategorie mit eingetipptem Namen")
	check(mode.get_toolbar().get_info().contains("Angelegt: %s" % path), "Hinweis „Angelegt“ im Infofeld")
	check(not panel.visible, "Asset-Manager ausgeblendet")
	# Zurück zu „Assets“: Modell ist eingebunden, Liste leer.
	mode.select_tool(&"assets")
	check(panel.get_listed_models().is_empty(), "eingebundenes Modell nicht mehr in der Liste")
	check_equal(panel.get_chosen(), "", "keine Wahl mehr")
	mode.stop()
	mode.free()
