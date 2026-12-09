extends TestSuite
## „Bearbeiten“ des Asset-Managers (#167, W7b-2): Werte einer Wrapper-Szene
## lesen, Standardform erkennen, Kollision Kiste ↔ keine, Boden-Andocken,
## Anzeigename (Prüfungen, doppelte Namen, Name aus asset_katalog.tres),
## Sicherung vor dem Schreiben, Wiederherstellen bei fehlgeschlagener Probe,
## Sperrgründe (Handszene, Handeintrag, Handänderung, ungespeichert, nichts
## geändert), Wirkung auf gesetzte Exemplare nach dem Neuladen und der
## Bereich im Panel.
## Seit #168 auch die Kollision „Genau“ (konvexe Hülle): Standardform,
## Punkte bleiben bei Name/Boden, Wechsel zu und von Kiste/keine, Exemplare.
##
## Die Testwrapper entstehen aus training_dummy.glb (nur gelesen) unter
## user://test_asset_edit/ und werden danach entfernt. assets/welt/, die
## Gebiets-Szenen, asset_katalog.tres und die .glb bleiben unverändert
## (Prüfsummen).

const DIR := "user://test_asset_edit"
const DUMMY := "res://assets/models/training_dummy/training_dummy.glb"
const ZAUN := "res://assets/welt/zaeune/zaun.tscn"
const HOUSE := "res://scenes/world/props/house.tscn"
const REAL_ROOT := "res://assets/welt"
const REAL_ZONES := "res://scenes/world/zones"
const CATALOG_DATA := "res://data/world/asset_katalog.tres"

var _hashes_before: Dictionary = {}


func before_all() -> void:
	_hashes_before = _protected_hashes()
	_remove_dir(DIR)


func after_all() -> void:
	_remove_dir(DIR)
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


## Zielordner mit einer Kopie des Zauns (Handszene) und einem Testwrapper
## „Übungspuppe“ aus training_dummy.glb unter puppen/.
func _root(sub: String, collision := AssetWrapper.COLLISION_BOX, snap := true) -> String:
	_remove_dir(DIR.path_join(sub))
	var root := DIR.path_join(sub).path_join("welt")
	_write(root.path_join("zaeune/zaun.tscn"), FileAccess.get_file_as_string(ZAUN))
	var created := AssetWrapper.create({"model": DUMMY, "name": "Übungspuppe", "category": "puppen",
			"category_name": "Puppen", "collision": collision, "ground_snap": snap}, root)
	check(created["ok"], "Testwrapper angelegt: %s" % created["error"])
	return root


func _puppet(root: String) -> String:
	return root.path_join("puppen/uebungspuppe.tscn")


func _saver(sub: String) -> BuildSaver:
	var saver := BuildSaver.new()
	saver.backup_dir = DIR.path_join(sub).path_join("sicherung")
	return saver


func _catalog(root: String, entries: Array[AssetCatalogEntry] = []) -> AssetCatalog:
	var data := AssetCatalogData.new()
	data.root_dir = root
	data.entries = entries
	return AssetCatalog.scan(data)


func _form(name: String, collision: StringName, snap: bool) -> Dictionary:
	return {"name": name, "collision": collision, "ground_snap": snap}


func test_werte_lesen() -> void:
	var root := _root("lesen")
	var path := _puppet(root)
	var info := AssetWrapper.read_wrapper(path)
	var measured := AssetWrapper.measure(DUMMY)
	check_equal(info.get("name"), "Übungspuppe", "Anzeigename")
	check_equal(info.get("category_name"), "Puppen", "Kategoriename")
	check_equal(info.get("model"), DUMMY, "Modell")
	check_equal(info.get("node_name"), "Uebungspuppe", "Knotenname")
	check_near(float(info.get("model_offset", 0.0)), AssetWrapper.ground_offset(measured), 0.0011, "Modellversatz")
	check_equal(info.get("collision"), AssetWrapper.COLLISION_BOX, "Kiste")
	check(info.get("ground_snap", false), "Boden-Andocken")
	check_near((info["box"] as AABB).size.y, measured.size.y, 0.002, "Größe der Kiste aus der Datei")
	check_equal(AssetWrapper.standard_form_error(path), "", "Standardform")
	check_equal(AssetWrapper.read_wrapper(root.path_join("zaeune/zaun.tscn")), {}, "Handszene: keine Werte")
	check_equal(AssetWrapper.edit_lock(path, root), "", "bearbeitbar")
	check_equal(AssetWrapper.edit_error(path, _form("Übungspuppe", AssetWrapper.COLLISION_BOX, true), root,
			_catalog(root), false), AssetWrapper.NOTHING_CHANGED, "nichts geändert")


## AK 1 und 5: Kiste → keine, Rest unverändert, Sicherung vorher, atomar.
func test_kiste_zu_keine() -> void:
	var root := _root("keine")
	var path := _puppet(root)
	var before := AssetWrapper.read_wrapper(path)
	var old_text := FileAccess.get_file_as_string(path)
	var saver := _saver("keine")
	var result := AssetWrapper.edit(path, _form("Übungspuppe", AssetWrapper.COLLISION_NONE, true), root,
			_catalog(root), false, saver)
	check(result["ok"], "bearbeitet: %s" % result["error"])
	var text := FileAccess.get_file_as_string(path)
	check(not text.contains("StaticBody3D") and not text.contains("BoxShape3D"), "Kollision/Form entfernt")
	check(not FileAccess.file_exists(path + ".tmp"), "keine .tmp übrig")
	var after := AssetWrapper.read_wrapper(path)
	for key in ["name", "category_name", "model", "model_uid", "node_name", "model_offset", "ground_snap"]:
		check_equal(after.get(key), before.get(key), "%s unverändert" % key)
	check_equal(after.get("collision"), AssetWrapper.COLLISION_NONE, "keine Kollision")
	var backups := saver.list_backups("uebungspuppe")
	check_equal(backups.size(), 1, "eine Sicherung")
	if backups.size() == 1:
		check_equal(saver.backup_dir.path_join(backups[0]), result["backup"], "Pfad der Sicherung im Ergebnis")
		check_equal(FileAccess.get_file_as_string(result["backup"]), old_text, "Sicherung = alte Fassung")
	var scene := ResourceLoader.load(path, "PackedScene") as PackedScene
	var node := scene.instantiate()
	check(not AssetCatalog.has_world_collision(node), "geladene Szene ohne Kollision (Zwischenspeicher ersetzt)")
	node.free()


## AK 2: keine → Kiste aus den Mesh-Grenzen mit dem Versatz aus der Datei.
func test_keine_zu_kiste() -> void:
	var root := _root("kiste", AssetWrapper.COLLISION_NONE, false)
	var path := _puppet(root)
	var offset := float(AssetWrapper.read_wrapper(path)["model_offset"])
	var result := AssetWrapper.edit(path, _form("Übungspuppe", AssetWrapper.COLLISION_BOX, false), root,
			_catalog(root), false, _saver("kiste"))
	check(result["ok"], "bearbeitet: %s" % result["error"])
	var measured := AssetWrapper.measure(DUMMY)
	var expected := AssetWrapper.collision_box(AABB(measured.position + Vector3(0, offset, 0), measured.size))
	var node := (ResourceLoader.load(path, "PackedScene") as PackedScene).instantiate() as Node3D
	var body := node.get_node_or_null(^"Kollision") as StaticBody3D
	check(body != null and body.collision_layer == 1 and body.collision_mask == 0, "StaticBody3D Ebene 1, Maske 0")
	var shape := node.get_node_or_null(^"Kollision/Form") as CollisionShape3D
	var box := shape.shape as BoxShape3D if shape != null else null
	check(box != null, "BoxShape3D")
	if box != null:
		check(box.size.is_equal_approx(expected.size), "Größe aus den Mesh-Grenzen (%s)" % box.size)
		check(shape.position.is_equal_approx(expected.get_center()), "Mitte samt Versatz (%s)" % shape.position)
	check_near((node.get_node(^"Modell") as Node3D).position.y, offset, 0.0001, "Versatz unverändert")
	check(node.get_script() == null, "Boden-Andocken bleibt aus")
	node.free()
	check_equal(AssetWrapper.standard_form_error(path), "", "danach wieder Standardform")


## AK 3: Boden an/aus, Versatz bleibt.
func test_boden() -> void:
	var root := _root("boden")
	var path := _puppet(root)
	var offset := float(AssetWrapper.read_wrapper(path)["model_offset"])
	var box: AABB = AssetWrapper.read_wrapper(path)["box"]
	var catalog := _catalog(root)
	var off := AssetWrapper.edit(path, _form("Übungspuppe", AssetWrapper.COLLISION_BOX, false), root, catalog, false,
			_saver("boden"))
	check(off["ok"], "Boden aus: %s" % off["error"])
	check(not FileAccess.get_file_as_string(path).contains("ground_snap"), "ground_snap.gd entfernt")
	var info := AssetWrapper.read_wrapper(path)
	check(not info["ground_snap"], "ohne Boden-Andocken")
	check_near(float(info["model_offset"]), offset, 0.0001, "Versatz unverändert")
	check((info["box"] as AABB).is_equal_approx(box), "Kiste nicht neu vermessen")
	var on := AssetWrapper.edit(path, _form("Übungspuppe", AssetWrapper.COLLISION_BOX, true), root, catalog, false,
			_saver("boden"))
	check(on["ok"], "Boden an: %s" % on["error"])
	var node := (ResourceLoader.load(path, "PackedScene") as PackedScene).instantiate() as Node3D
	check(node.get_script() != null and node.get_script().resource_path == AssetWrapper.GROUND_SNAP_SCRIPT,
			"ground_snap.gd wieder an der Wurzel")
	check_near((node.get_node(^"Modell") as Node3D).position.y, offset, 0.0001, "Versatz weiter unverändert")
	node.free()


## AK 4: Name ändert nur das Metadatum; leer, ohne ID und doppelt gesperrt.
func test_name() -> void:
	var root := _root("name")
	var path := _puppet(root)
	var catalog := _catalog(root)
	var box := AssetWrapper.COLLISION_BOX
	check_equal(AssetWrapper.edit_error(path, _form("  ", box, true), root, catalog, false), AssetWrapper.NO_NAME,
			"leerer Name")
	check_equal(AssetWrapper.edit_error(path, _form("!!!", box, true), root, catalog, false), AssetWrapper.BAD_NAME,
			"Name ohne ID")
	check_equal(AssetWrapper.edit_error(path, _form("zAUN", box, true), root, catalog, false),
			AssetWrapper.NAME_TAKEN % ["zAUN", root.path_join("zaeune/zaun.tscn")], "doppelter Name (Groß/klein egal)")
	var before := FileAccess.get_md5(path)
	var refused := AssetWrapper.edit(path, _form("Zaun", box, true), root, catalog, false, _saver("name"))
	check(not refused["ok"] and FileAccess.get_md5(path) == before, "doppelt: nichts geschrieben")
	check(not DirAccess.dir_exists_absolute(_saver("name").backup_dir), "doppelt: keine Sicherung")
	var info := AssetWrapper.read_wrapper(path)
	var result := AssetWrapper.edit(path, _form(" Strohpuppe ", box, true), root, catalog, false, _saver("name"))
	check(result["ok"], "umbenannt: %s" % result["error"])
	check(FileAccess.file_exists(path), "Datei bleibt")
	var after := AssetWrapper.read_wrapper(path)
	check_equal(after["name"], "Strohpuppe", "neuer Anzeigename (ohne Leerzeichen am Rand)")
	for key in ["node_name", "category_name", "model", "model_offset", "collision", "ground_snap"]:
		check_equal(after.get(key), info.get(key), "%s unverändert" % key)
	var item := _catalog(root).find(path)
	check_equal(item.get("name"), "Strohpuppe", "Katalog zeigt den neuen Namen")
	check_equal(item.get("node_name"), "Uebungspuppe", "Knotenname beim Setzen unverändert")
	check_equal(item.get("category"), &"puppen", "Kategorie unverändert")


## AK 6: Sperrgründe, nichts geschrieben.
func test_gesperrt() -> void:
	var root := _root("gesperrt")
	var path := _puppet(root)
	var catalog := _catalog(root)
	var none := _form("Übungspuppe", AssetWrapper.COLLISION_NONE, true)
	var zaun := root.path_join("zaeune/zaun.tscn")
	check_equal(AssetWrapper.edit_error(zaun, none, root, catalog, false), AssetWrapper.HAND_SCENE_NOT_EDITABLE,
			"Handszene")
	check_equal(AssetWrapper.edit_error(HOUSE, none, root, catalog, false), AssetWrapper.HAND_SCENE_NOT_EDITABLE,
			"Handeintrag außerhalb des Zielordners")
	check_equal(AssetWrapper.edit_error(path, none, root, catalog, true), AssetWrapper.EDIT_SAVE_FIRST,
			"ungespeicherte Änderungen")
	check_equal(AssetWrapper.edit_error(path, _form("Übungspuppe", AssetWrapper.COLLISION_BOX, true), root, catalog,
			false), AssetWrapper.NOTHING_CHANGED, "nichts geändert")
	var text := FileAccess.get_file_as_string(path)
	# Handänderungen (je eine Kopie unter neuem Namen, damit der
	# Zwischenspeicher nicht stört).
	var variants := {
		"drehung": [text.replace("instance=ExtResource(\"1_modell\")]\n",
				"instance=ExtResource(\"1_modell\")]\nrotation = Vector3(0, 1, 0)\n"), "Modell: rotation"],
		"maske": [text.replace("collision_mask = 0", "collision_mask = 3"), "Kollision: collision_mask"],
		"form": [text.replace("[sub_resource type=\"BoxShape3D\" id=\"BoxShape3D_kiste\"]",
				"[sub_resource type=\"SphereShape3D\" id=\"BoxShape3D_kiste\"]"), "Form: shape"],
		"gruppe": [text.replace("[node name=\"Kollision\" type=\"StaticBody3D\" parent=\".\"]",
				"[node name=\"Kollision\" type=\"StaticBody3D\" parent=\".\" groups=[\"wand\"]]"), "Kollision: Gruppe"],
	}
	for key: String in variants:
		var variant_path := root.path_join("puppen/puppe_%s.tscn" % key)
		_write(variant_path, String(variants[key][0]))
		check(AssetWrapper.is_wrapper(variant_path), "%s: noch als Wrapper erkannt" % key)
		var error := AssetWrapper.edit_error(variant_path, none, root, catalog, false)
		check(error.begins_with("Nicht bearbeitbar: Hand angepasst (") and error.contains(String(variants[key][1])),
				"%s gesperrt: %s" % [key, error])
		var md5 := FileAccess.get_md5(variant_path)
		var result := AssetWrapper.edit(variant_path, none, root, catalog, false, _saver("gesperrt"))
		check(not result["ok"] and FileAccess.get_md5(variant_path) == md5, "%s: nichts geschrieben" % key)
	var md5 := FileAccess.get_md5(path)
	for unsaved: bool in [true, false]:
		var result := AssetWrapper.edit(path, _form("Übungspuppe", AssetWrapper.COLLISION_BOX, true), root, catalog,
				unsaved, _saver("gesperrt"))
		check(not result["ok"], "gesperrt (ungespeichert %s): %s" % [unsaved, result["error"]])
	check_equal(FileAccess.get_md5(path), md5, "ungespeichert/nichts geändert: nichts geschrieben")
	check(not DirAccess.dir_exists_absolute(_saver("gesperrt").backup_dir), "keine Sicherung")


## AK 7: Name aus asset_katalog.tres geht vor; Kollision bleibt bearbeitbar.
func test_name_aus_katalog_eintrag() -> void:
	var root := _root("eintrag")
	var path := _puppet(root)
	var entry := AssetCatalogEntry.new()
	entry.scene = path
	entry.category = &"puppen"
	entry.display_name = "Strohmann"
	var catalog := _catalog(root, [entry])
	check_equal(catalog.find(path).get("name"), "Strohmann", "Katalog zeigt den Namen aus dem Eintrag")
	check(catalog.find(path).get("wrapper", false), "bleibt ein Wrapper")
	check_equal(AssetWrapper.entry_name(path, catalog), "Strohmann", "Name aus dem Eintrag")
	check_equal(AssetWrapper.edit_error(path, _form("Anders", AssetWrapper.COLLISION_BOX, true), root, catalog, false),
			AssetWrapper.NAME_IN_ENTRY, "Name gesperrt")
	var result := AssetWrapper.edit(path, _form("Strohmann", AssetWrapper.COLLISION_NONE, true), root, catalog, false,
			_saver("eintrag"))
	check(result["ok"], "Kollision trotzdem bearbeitbar: %s" % result["error"])
	var info := AssetWrapper.read_wrapper(path)
	check_equal(info["name"], "Übungspuppe", "Metadatum unverändert")
	check_equal(info["collision"], AssetWrapper.COLLISION_NONE, "Kollision geändert")


## AK 5: fehlgeschlagene Probe stellt die alte Fassung wieder her.
func test_probe_fehlgeschlagen() -> void:
	var root := _root("probe")
	var path := _puppet(root)
	var old_text := FileAccess.get_file_as_string(path)
	var saver := _saver("probe")
	var result := AssetWrapper.edit(path, _form("Übungspuppe", AssetWrapper.COLLISION_NONE, true), root,
			_catalog(root), false, saver, func(_p: String) -> bool: return false)
	check(not result["ok"], "Fehler gemeldet")
	check_equal(result["error"], AssetWrapper.RESTORED % path, "Grund")
	check_equal(FileAccess.get_file_as_string(path), old_text, "alte Fassung wieder da")
	check_equal(saver.list_backups("uebungspuppe").size(), 1, "Sicherung liegt trotzdem vor")
	check_equal(AssetWrapper.read_wrapper(path)["collision"], AssetWrapper.COLLISION_BOX, "Zwischenspeicher alt")


## Die uid einer im Editor gespeicherten Szene bleibt erhalten.
func test_szenen_uid_bleibt() -> void:
	var root := _root("uid")
	var path := _puppet(root)
	var text := FileAccess.get_file_as_string(path).replace("[gd_scene format=3]",
			"[gd_scene format=3 uid=\"uid://test167edit\"]")
	var copy := root.path_join("puppen/puppe_uid.tscn")
	_write(copy, text)
	var result := AssetWrapper.edit(copy, _form("Übungspuppe 2", AssetWrapper.COLLISION_BOX, true), root,
			_catalog(root), false, _saver("uid"))
	check(result["ok"], "bearbeitet: %s" % result["error"])
	check(FileAccess.get_file_as_string(copy).begins_with("[gd_scene format=3 uid=\"uid://test167edit\"]"),
			"uid in der Kopfzeile erhalten")


## AK 9: Gesetzte Exemplare sind Instanzen der Wrapper-Szene; nach dem
## Neuladen (Neustart) haben alle die neue Kollision.
func test_alle_exemplare_nach_neustart() -> void:
	var root := _root("exemplare")
	var path := _puppet(root)
	var zone := DIR.path_join("exemplare/gebiet.tscn")
	_write(zone, "\n".join([
		"[gd_scene format=3]",
		"",
		"[ext_resource type=\"PackedScene\" path=\"%s\" id=\"1_puppe\"]" % path,
		"",
		"[node name=\"Gebiet\" type=\"Node3D\"]",
		"",
		"[node name=\"Props\" type=\"Node3D\" parent=\".\"]",
		"",
		"[node name=\"Uebungspuppe\" parent=\"Props\" instance=ExtResource(\"1_puppe\")]",
		"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 2, 0, 0)",
		"",
		"[node name=\"Uebungspuppe2\" parent=\"Props\" instance=ExtResource(\"1_puppe\")]",
		"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 5, 0, 0)",
		""]))
	var before := (ResourceLoader.load(zone, "PackedScene", ResourceLoader.CACHE_MODE_REPLACE) as PackedScene).instantiate()
	check(AssetCatalog.has_world_collision(before.get_node(^"Props/Uebungspuppe2")), "vorher mit Kiste")
	before.free()
	var zone_md5 := FileAccess.get_md5(zone)
	var result := AssetWrapper.edit(path, _form("Übungspuppe", AssetWrapper.COLLISION_NONE, true), root,
			_catalog(root), false, _saver("exemplare"))
	check(result["ok"], "bearbeitet: %s" % result["error"])
	check_equal(FileAccess.get_md5(zone), zone_md5, "Gebiets-Szene nicht verändert")
	var after := (ResourceLoader.load(zone, "PackedScene", ResourceLoader.CACHE_MODE_REPLACE) as PackedScene).instantiate()
	for node_name in ["Uebungspuppe", "Uebungspuppe2"]:
		var node := after.get_node(NodePath("Props/" + node_name))
		check(node.get_node_or_null(^"Kollision") == null and not AssetCatalog.has_world_collision(node),
				"%s ohne Kollision" % node_name)
	after.free()


## Bau-Modus mit umgeleitetem Katalog und den Werkzeugen „Auswahl“,
## „Objekte“ und „Assets“.
func _mode(sub: String, root: String) -> BuildMode:
	var mode := BuildMode.new()
	mode.editor_check = func() -> bool: return true
	mode.online_check = func() -> bool: return false
	var data := AssetCatalogData.new()
	data.root_dir = root
	data.inbox_dir = DIR.path_join(sub).path_join("modelle")
	data.zones_dir = DIR.path_join(sub).path_join("zonen")
	data.preview_cache_dir = DIR.path_join("vorschau")
	var entry := AssetCatalogEntry.new()
	entry.scene = HOUSE
	entry.category = &"gebaeude"
	entry.display_name = "Haus"
	data.entries = [entry]
	mode.catalog_data = data
	mode.saver.backup_dir = DIR.path_join(sub).path_join("sicherung")
	tree.root.add_child(mode)
	mode.register_tool(BuildSelectTool.new())
	mode.register_tool(BuildPlaceTool.new())
	mode.register_tool(BuildAssetTool.new())
	mode.start()
	return mode


func test_werkzeug_und_panel() -> void:
	var root := _root("werkzeug")
	var path := _puppet(root)
	var mode := _mode("werkzeug", root)
	mode.select_tool(&"assets")
	var tool := mode.get_active_tool() as BuildAssetTool
	var panel := tool.get_panel()
	panel.set_view(BuildAssetPanel.VIEW_LIST)
	panel.choose_asset(path)
	# Vorbelegt mit dem Stand der Datei, nichts geändert.
	check_equal(panel.get_edit_form(), {"name": "Übungspuppe", "collision": AssetWrapper.COLLISION_BOX,
			"ground_snap": true}, "Felder vorbelegt")
	check(panel.get_edit_name_edit().editable, "Name bearbeitbar")
	check(panel.get_edit_apply_button().disabled, "Übernehmen gesperrt, solange nichts geändert ist")
	check_equal(panel.get_edit_error_text(), "", "ohne Meldung")
	for button in panel.get_edit_collision_buttons():
		check(button.theme_type_variation == &"ChoiceButton" and not button.disabled, "ChoiceButton frei")
	# Eingaben: Kollision keine, Name neu, Boden aus.
	panel.set_edit_collision(AssetWrapper.COLLISION_NONE)
	panel.set_edit_name("Strohpuppe")
	panel.set_edit_ground_snap(false)
	check(not panel.get_edit_apply_button().disabled, "Übernehmen frei")
	panel.set_edit_name("Zaun")
	check(panel.get_edit_apply_button().disabled, "doppelter Name sperrt")
	check(panel.get_edit_error_text().begins_with("Name „Zaun“ gibt es schon"), "Grund sichtbar")
	panel.set_edit_name("Strohpuppe")
	# Gesperrt, solange eine Sitzung läuft.
	mode.online_check = func() -> bool: return true
	check_equal(tool.edit_error(path, panel.get_edit_form()), BuildMode.BLOCKED_MESSAGE, "nur ohne Sitzung")
	mode.online_check = func() -> bool: return false
	panel.get_edit_apply_button().pressed.emit()
	var info := AssetWrapper.read_wrapper(path)
	check_equal(info.get("name"), "Strohpuppe", "Name geschrieben")
	check_equal(info.get("collision"), AssetWrapper.COLLISION_NONE, "Kollision geschrieben")
	check_equal(info.get("ground_snap"), false, "Boden geschrieben")
	check_equal(mode.get_catalog().find(path).get("name"), "Strohpuppe", "Katalog sofort mit neuem Namen")
	check(not mode.get_catalog().find(path).get("collision", true), "Katalog: ohne Kollision")
	check_equal(panel.get_chosen_asset(), path, "Asset bleibt gewählt")
	check_equal(panel.get_edit_form(), {"name": "Strohpuppe", "collision": AssetWrapper.COLLISION_NONE,
			"ground_snap": false}, "Felder neu aus der Datei")
	check(panel.get_edit_apply_button().disabled, "danach wieder nichts geändert")
	var notice := mode.get_toolbar().get_info()
	check(notice.contains("Gespeichert: %s (Sicherung: " % path) and notice.contains("nach Neustart"),
			"Hinweis im Infofeld: %s" % notice)
	check_equal(mode.saver.list_backups("uebungspuppe").size(), 1, "Sicherung unter backup_dir")
	check(not mode.has_unsaved(), "kein Schritt im Verlauf")
	# Frisch gesetzte Objekte nutzen die neu geladene Szene (Zwischenspeicher).
	var node := (ResourceLoader.load(path, "PackedScene") as PackedScene).instantiate()
	check(node.get_node_or_null(^"Kollision") == null, "neues Exemplar ohne Kollision")
	node.free()
	# Ungespeichert gesetzt (wie das Werkzeug „Objekte“): gesperrt.
	var zone := mode.catalog_data.zones_dir.path_join("gebiet.tscn")
	mode.changes.note_added(zone, "Props/Uebungspuppe", {"scene": path, "parent": "Props", "name": "Uebungspuppe",
			"transform": Transform3D.IDENTITY})
	panel.set_edit_ground_snap(true)
	check_equal(panel.get_edit_error_text(), AssetWrapper.EDIT_SAVE_FIRST, "ungespeichert: Erst speichern")
	check(panel.get_edit_apply_button().disabled, "ungespeichert: gesperrt")
	var refused := tool.edit(path, panel.get_edit_form())
	check(not refused["ok"] and refused["error"] == AssetWrapper.EDIT_SAVE_FIRST, "ungespeichert: nichts geschrieben")
	mode.changes.note_removed(zone, "Props/Uebungspuppe", {"scene": path})
	panel.update_detail()
	check(not panel.get_edit_apply_button().disabled, "danach wieder frei")
	# Handszene: Felder gesperrt, Hinweis.
	var zaun := root.path_join("zaeune/zaun.tscn")
	panel.choose_asset(zaun)
	check(not panel.get_edit_name_edit().editable, "Handszene: Name gesperrt")
	check(panel.get_edit_ground_check().disabled, "Handszene: Boden gesperrt")
	for button in panel.get_edit_collision_buttons():
		check(button.disabled, "Handszene: Kollision gesperrt")
	check_equal(panel.get_edit_error_text(), AssetWrapper.HAND_SCENE_NOT_EDITABLE, "Hinweis Handszene")
	check(panel.get_edit_apply_button().disabled, "Handszene: Übernehmen gesperrt")
	panel.choose_asset(HOUSE)
	check(not panel.get_edit_name_edit().editable and panel.get_edit_apply_button().disabled, "Handeintrag gesperrt")
	mode.stop()
	mode.changes.clear()
	mode.free()


## AK 7 im Panel: nur das Namensfeld gesperrt.
func test_panel_name_aus_eintrag() -> void:
	var root := _root("panel_eintrag")
	var path := _puppet(root)
	var mode := _mode("panel_eintrag", root)
	var entry := AssetCatalogEntry.new()
	entry.scene = path
	entry.category = &"puppen"
	entry.display_name = "Strohmann"
	mode.catalog_data.entries = [entry]
	mode.reload_catalog()
	mode.select_tool(&"assets")
	var panel := (mode.get_active_tool() as BuildAssetTool).get_panel()
	panel.set_view(BuildAssetPanel.VIEW_LIST)
	panel.choose_asset(path)
	check_equal(panel.get_edit_form()["name"], "Strohmann", "Name aus dem Eintrag")
	check(not panel.get_edit_name_edit().editable, "Namensfeld gesperrt")
	check_equal(panel.get_edit_error_text(), AssetWrapper.NAME_IN_ENTRY, "Hinweis")
	check(not panel.get_edit_ground_check().disabled, "Boden frei")
	panel.set_edit_collision(AssetWrapper.COLLISION_NONE)
	check(not panel.get_edit_apply_button().disabled, "Kollision änderbar")
	mode.stop()
	mode.changes.clear()
	mode.free()


## Text der eingebetteten Hülle („points = PackedVector3Array(…)“) oder "".
func _points_line(path: String) -> String:
	for line in FileAccess.get_file_as_string(path).split("\n"):
		if line.begins_with("points = PackedVector3Array("):
			return line
	return ""


## #168 AK 7: Hülle gilt als Standardform; Name und Boden ändern die Punkte
## nicht; Wechsel Hülle ↔ Kiste ↔ keine mit Sicherung und Probeladen.
func test_huelle_bearbeiten() -> void:
	var root := _root("huelle", AssetWrapper.COLLISION_HULL)
	var path := _puppet(root)
	var catalog := _catalog(root)
	var saver := _saver("huelle")
	var hull := AssetWrapper.COLLISION_HULL
	var info := AssetWrapper.read_wrapper(path)
	check_equal(info.get("collision"), hull, "Hülle gelesen")
	var count := (info["points"] as PackedVector3Array).size()
	check(count >= 4 and count <= AssetWrapper.MAX_HULL_POINTS, "Punkte aus der Datei (%d)" % count)
	check_equal(AssetWrapper.standard_form_error(path), "", "Hülle = Standardform")
	check_equal(AssetWrapper.edit_error(path, _form("Übungspuppe", hull, true), root, catalog, false),
			AssetWrapper.NOTHING_CHANGED, "nichts geändert")
	var line := _points_line(path)
	check(line != "", "Punkte in der Datei")
	# Name und Boden: Punkte unverändert zurückgeschrieben.
	var renamed := AssetWrapper.edit(path, _form("Strohpuppe", hull, false), root, catalog, false, saver)
	check(renamed["ok"], "umbenannt: %s" % renamed["error"])
	check_equal(_points_line(path), line, "Punkte nach Name/Boden unverändert")
	check_equal(AssetWrapper.read_wrapper(path)["name"], "Strohpuppe", "Name geschrieben")
	# Eine von Hand verschobene Form bleibt beim Neuschreiben an ihrem Ort.
	var moved := root.path_join("puppen/puppe_versetzt.tscn")
	_write(moved, FileAccess.get_file_as_string(path).replace(
			"[node name=\"Form\" type=\"CollisionShape3D\" parent=\"Kollision\"]\n",
			"[node name=\"Form\" type=\"CollisionShape3D\" parent=\"Kollision\"]\nposition = Vector3(0, 1, 0)\n"))
	check_equal(AssetWrapper.standard_form_error(moved), "", "Hülle mit position: Standardform")
	var lifted: PackedVector3Array = AssetWrapper.read_wrapper(moved)["points"]
	check_near(lifted[0].y - (AssetWrapper.read_wrapper(path)["points"] as PackedVector3Array)[0].y, 1.0, 0.002,
			"position in die Punkte eingerechnet")
	# Hülle → Kiste.
	var to_box := AssetWrapper.edit(path, _form("Strohpuppe", AssetWrapper.COLLISION_BOX, false), root, catalog, false,
			saver)
	check(to_box["ok"], "Hülle → Kiste: %s" % to_box["error"])
	check(not FileAccess.get_file_as_string(path).contains("ConvexPolygonShape3D"), "Hülle entfernt")
	check_equal(AssetWrapper.read_wrapper(path)["collision"], AssetWrapper.COLLISION_BOX, "Kiste")
	# Kiste → Hülle: neu aus dem Modell, gleiche Punkte wie beim Anlegen.
	var to_hull := AssetWrapper.edit(path, _form("Strohpuppe", hull, false), root, catalog, false, saver)
	check(to_hull["ok"], "Kiste → Hülle: %s" % to_hull["error"])
	check_equal(_points_line(path), line, "Hülle neu berechnet = wie beim Anlegen")
	var node := (ResourceLoader.load(path, "PackedScene") as PackedScene).instantiate()
	var shape := node.get_node_or_null(^"Kollision/Form") as CollisionShape3D
	check(shape != null and shape.shape is ConvexPolygonShape3D, "geladene Szene mit Hülle (Zwischenspeicher ersetzt)")
	node.free()
	# Hülle → keine → Hülle.
	var to_none := AssetWrapper.edit(path, _form("Strohpuppe", AssetWrapper.COLLISION_NONE, false), root, catalog,
			false, saver)
	check(to_none["ok"], "Hülle → keine: %s" % to_none["error"])
	check(not FileAccess.get_file_as_string(path).contains("StaticBody3D"), "Körper und Form entfallen")
	var back := AssetWrapper.edit(path, _form("Strohpuppe", hull, false), root, catalog, false, saver)
	check(back["ok"], "keine → Hülle: %s" % back["error"])
	check_equal(_points_line(path), line, "keine → Hülle: gleiche Punkte")
	check_equal(saver.list_backups("uebungspuppe").size(), 5, "vor jedem Schreiben eine Sicherung")
	check(not FileAccess.file_exists(path + ".tmp"), "keine .tmp übrig")
	# Andere Form bleibt gesperrt.
	var sphere := root.path_join("puppen/puppe_kugel.tscn")
	_write(sphere, FileAccess.get_file_as_string(path).replace(
			"[sub_resource type=\"ConvexPolygonShape3D\" id=\"ConvexPolygonShape3D_huelle\"]",
			"[sub_resource type=\"SphereShape3D\" id=\"ConvexPolygonShape3D_huelle\"]"))
	check(AssetWrapper.edit_error(sphere, _form("Strohpuppe", hull, false), root, catalog, false).contains("Form: shape"),
			"SphereShape3D gesperrt")


## #168 AK 7: fehlgeschlagene Probe beim Wechsel zu „Genau“ stellt die alte
## Fassung wieder her.
func test_huelle_probe_fehlgeschlagen() -> void:
	var root := _root("huelle_probe")
	var path := _puppet(root)
	var old_text := FileAccess.get_file_as_string(path)
	var result := AssetWrapper.edit(path, _form("Übungspuppe", AssetWrapper.COLLISION_HULL, true), root,
			_catalog(root), false, _saver("huelle_probe"), func(_p: String) -> bool: return false)
	check(not result["ok"] and FileAccess.get_file_as_string(path) == old_text, "alte Fassung wieder da")


## #168 AK 10: gesetzte Exemplare haben nach dem Neuladen die Hülle.
func test_exemplare_mit_huelle() -> void:
	var root := _root("exemplare_huelle", AssetWrapper.COLLISION_NONE)
	var path := _puppet(root)
	var zone := DIR.path_join("exemplare_huelle/gebiet.tscn")
	_write(zone, "\n".join([
		"[gd_scene format=3]",
		"",
		"[ext_resource type=\"PackedScene\" path=\"%s\" id=\"1_puppe\"]" % path,
		"",
		"[node name=\"Gebiet\" type=\"Node3D\"]",
		"",
		"[node name=\"Uebungspuppe\" parent=\".\" instance=ExtResource(\"1_puppe\")]",
		"",
		"[node name=\"Uebungspuppe2\" parent=\".\" instance=ExtResource(\"1_puppe\")]",
		"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 5, 0, 0)",
		""]))
	var before := (ResourceLoader.load(zone, "PackedScene", ResourceLoader.CACHE_MODE_REPLACE) as PackedScene).instantiate()
	check(not AssetCatalog.has_world_collision(before), "vorher ohne Kollision")
	before.free()
	var result := AssetWrapper.edit(path, _form("Übungspuppe", AssetWrapper.COLLISION_HULL, true), root,
			_catalog(root), false, _saver("exemplare_huelle"))
	check(result["ok"], "bearbeitet: %s" % result["error"])
	var after := (ResourceLoader.load(zone, "PackedScene", ResourceLoader.CACHE_MODE_REPLACE) as PackedScene).instantiate()
	for node_name in ["Uebungspuppe", "Uebungspuppe2"]:
		var node := after.get_node(NodePath(node_name))
		var shape := node.get_node_or_null(^"Kollision/Form") as CollisionShape3D
		check(shape != null and shape.shape is ConvexPolygonShape3D and AssetCatalog.has_world_collision(node),
				"%s mit Hülle" % node_name)
	after.free()


## #168 im Panel: „Genau“ wählbar, Hinweis mit Punktzahl, Tippen rechnet
## nicht neu, Punkte bleiben bei einer Namensänderung.
func test_panel_genau() -> void:
	var root := _root("panel_genau")
	var path := _puppet(root)
	var mode := _mode("panel_genau", root)
	mode.select_tool(&"assets")
	var tool := mode.get_active_tool() as BuildAssetTool
	var panel := tool.get_panel()
	panel.set_view(BuildAssetPanel.VIEW_LIST)
	panel.choose_asset(path)
	var buttons := panel.get_edit_collision_buttons()
	check_equal((buttons as Array).map(func(b: Button) -> String: return b.text), ["Kiste", "Genau", "keine"],
			"drei Kollisionsarten")
	check_equal(panel.get_edit_hull_text(), "", "Kiste: kein Hinweis")
	panel.set_edit_collision(AssetWrapper.COLLISION_HULL)
	check(panel.get_edit_hull_text().begins_with("Hülle: "), "Hinweis: %s" % panel.get_edit_hull_text())
	check_equal(panel.hull_computations, 1, "einmal berechnet")
	for text in ["S", "St", "Stroh", "Strohpuppe"]:
		panel.set_edit_name(text)
	check_equal(panel.hull_computations, 1, "Tippen rechnet nicht neu")
	check(not panel.get_edit_apply_button().disabled, "Übernehmen frei: %s" % panel.get_edit_error_text())
	panel.get_edit_apply_button().pressed.emit()
	check_equal(AssetWrapper.read_wrapper(path)["collision"], AssetWrapper.COLLISION_HULL, "Hülle geschrieben")
	var shown := panel.get_edit_hull_text()
	var line := _points_line(path)
	check(shown.begins_with("Hülle: "), "nach Übernehmen: Punkte aus der Datei (%s)" % shown)
	check_equal(panel.get_edit_form()["collision"], AssetWrapper.COLLISION_HULL, "Feld vorbelegt mit Genau")
	check(panel.get_edit_apply_button().disabled, "danach nichts geändert")
	panel.set_edit_name("Puppe Genau")
	panel.get_edit_apply_button().pressed.emit()
	check_equal(_points_line(path), line, "nur Name geändert: Punkte gleich")
	check_equal(panel.get_edit_hull_text(), shown, "Punktzahl gleich")
	mode.stop()
	mode.changes.clear()
	mode.free()
