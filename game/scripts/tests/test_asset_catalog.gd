extends TestSuite
## Asset-Katalog des Bau-Modus (#106, W2a): Einlesen des Ordners
## assets/welt/<kategorie>/ und der Liste in asset_katalog.tres, Namen,
## Kategorien in der Reihenfolge der Daten, Suche, Hinweis „ohne
## Kollision“, nur .tscn (keine .glb), Vorschaubilder (Schlüssel,
## gleichnamige .png, Zwischenspeicher) und die Katalog-Leiste.

const DATA: AssetCatalogData = preload("res://data/world/asset_katalog.tres")
const ZAUN := "res://assets/welt/zaeune/zaun.tscn"
const BAUM := "res://assets/welt/baeume/baum_klein.tscn"
const STEIN := "res://assets/welt/steine/stein.tscn"
const DIR := "user://test_katalog"

const EMPTY_SCENE := """[gd_scene format=3]

[node name="Kiste" type="Node3D"]
"""


func before_all() -> void:
	_remove_dir(DIR)


func after_all() -> void:
	_remove_dir(DIR)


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


func _paths(items: Array[Dictionary]) -> PackedStringArray:
	var result := PackedStringArray()
	for item in items:
		result.append(item["path"])
	return result


func test_katalog_einlesen() -> void:
	var catalog := AssetCatalog.scan(DATA)
	var all := _paths(catalog.get_items())
	for path in [ZAUN, BAUM, STEIN, "res://scenes/world/props/house.tscn", "res://scenes/world/props/tent.tscn",
			"res://scenes/world/props/tower.tscn", "res://scenes/world/props/watchtower.tscn",
			"res://scenes/world/props/big_tree.tscn"]:
		check(all.has(path), "%s im Katalog" % path)
	check(not all.has("res://scenes/world/props/placeholder_post.tscn"), "Platzhalter-Pfahl nicht im Katalog")
	check(not all.has("res://scenes/world/props/gather_node.tscn"), "Sammelobjekt nicht im Katalog")
	var names: Array = []
	for category in catalog.get_categories():
		names.append(category["name"])
	check_equal(names, ["Bäume", "Steine", "Zäune", "Gebäude"], "Kategorien in der Reihenfolge der Daten")
	var baum := catalog.find(BAUM)
	check_equal(baum["name"], "Baum klein", "Anzeigename aus dem Dateinamen")
	check_equal(baum["node_name"], "BaumKlein", "Knotenname in PascalCase")
	check_equal(baum["category"], &"baeume", "Kategorie = Ordner")
	check_equal(catalog.find("res://scenes/world/props/big_tree.tscn")["name"], "Großer Baum", "Anzeigename aus den Daten")
	check_equal(catalog.find("res://scenes/world/props/big_tree.tscn")["node_name"], "BigTree", "Knotenname wie die Szenen")
	for item in catalog.get_items():
		check(item["collision"], "%s hat Kollision auf „Welt“" % item["path"])
	check_equal(_paths(catalog.get_items(&"zaeune")), PackedStringArray([ZAUN]), "Kategorie Zäune")
	check_equal(_paths(catalog.get_items(&"baeume")), PackedStringArray([BAUM, "res://scenes/world/props/big_tree.tscn"]),
			"Bäume nach Namen sortiert")
	check_equal(_paths(catalog.get_items(&"", "ZAUN")), PackedStringArray([ZAUN]), "Suche ohne Groß-/Kleinschreibung")
	check_equal(catalog.get_items(&"", "props/").size(), 5, "Suche auch im Pfad")
	check(catalog.get_items(&"", "gibtsnicht").is_empty(), "Suche ohne Treffer")


func test_neue_assets_ohne_code() -> void:
	_write(DIR.path_join("kisten/holz/kiste.tscn"), EMPTY_SCENE)
	_write(DIR.path_join("kisten/modell.glb"), "kein echtes Modell")
	_write(DIR.path_join("zaeune/zaun_lang.tscn"), FileAccess.get_file_as_string(ZAUN))
	var data := AssetCatalogData.new()
	data.root_dir = DIR
	data.category_names = {"zaeune": "Zäune"}
	var missing := AssetCatalogEntry.new()
	missing.scene = "res://gibt/es/nicht.tscn"
	missing.category = &"zaeune"
	data.entries = [missing]
	var catalog := AssetCatalog.scan(data)
	var paths := _paths(catalog.get_items())
	check_equal(paths, PackedStringArray([DIR.path_join("kisten/holz/kiste.tscn"), DIR.path_join("zaeune/zaun_lang.tscn")]),
			"rekursiv, nur .tscn, fehlende Einträge übersprungen")
	var kiste := catalog.find(DIR.path_join("kisten/holz/kiste.tscn"))
	check_equal(kiste["category"], &"kisten", "Kategorie = erster Ordner")
	check(not kiste["collision"], "Kiste ohne Kollision erkannt")
	check_equal(catalog.get_categories()[0]["name"], "Zäune", "Kategorie aus den Daten zuerst")
	check_equal(catalog.get_categories()[1]["name"], "kisten", "Ordner ohne Eintrag: Ordnername")
	check_equal(catalog.find(DIR.path_join("zaeune/zaun_lang.tscn"))["name"], "Zaun lang", "Name aus Datei")


func test_vorschaubilder() -> void:
	var thumbs := AssetThumbnails.new()
	thumbs.cache_dir = DIR.path_join("vorschau")
	tree.root.add_child(thumbs)
	var scene := DIR.path_join("bilder/kiste.tscn")
	_write(scene, EMPTY_SCENE)
	var key := AssetThumbnails.cache_key(scene)
	check_equal(key, AssetThumbnails.cache_key(scene), "Schlüssel bleibt gleich")
	check(thumbs.cache_path(scene).begins_with(DIR.path_join("vorschau")), "Zwischenspeicher unter user://")
	check(thumbs.get_thumbnail(scene) == null, "ohne Bild (headless kein Rendern): null")
	# Bild im Zwischenspeicher.
	DirAccess.make_dir_recursive_absolute(thumbs.cache_dir)
	var image := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	image.save_png(thumbs.cache_path(scene))
	var other := AssetThumbnails.new()
	other.cache_dir = thumbs.cache_dir
	check(other.get_thumbnail(scene) != null, "Bild aus dem Zwischenspeicher")
	# Gleichnamige .png neben der Szene hat Vorrang.
	var sidecar_scene := DIR.path_join("bilder/stein.tscn")
	_write(sidecar_scene, EMPTY_SCENE)
	Image.create(4, 4, false, Image.FORMAT_RGBA8).save_png(sidecar_scene.get_basename() + ".png")
	var tex := other.get_thumbnail(sidecar_scene)
	check(tex != null and tex.get_width() == 4, "gleichnamige .png neben der Szene")
	other.free()
	thumbs.free()


func test_katalog_leiste() -> void:
	var catalog := AssetCatalog.scan(DATA)
	var panel: BuildCatalogPanel = BuildPlaceTool.PANEL_SCENE.instantiate()
	tree.root.add_child(panel)
	panel.setup(catalog, null)
	check(panel.get_category_button(&"") != null and panel.get_category_button(&"").text == "Alle (8)",
			"Kategorie „Alle (8)“")
	check(panel.get_category_button(&"zaeune").text == "Zäune (1)", "Kategorie mit Anzahl")
	check_equal(panel.get_visible_items().size(), 8, "alle Einträge")
	panel.select_category(&"zaeune")
	check_equal(panel.get_visible_items(), PackedStringArray([ZAUN]), "nur Zäune")
	check(panel.get_category_button(&"zaeune").button_pressed, "Kategorie markiert")
	panel.select_category(&"")
	panel.set_search("baum")
	check_equal(panel.get_visible_items(), PackedStringArray([BAUM, "res://scenes/world/props/big_tree.tscn"]), "Suche „baum“")
	panel.set_search("xyz")
	check(panel.get_node(^"%EmptyLabel").visible, "„Nichts gefunden.“")
	panel.set_search("")
	var chosen: Array[String] = []
	panel.item_chosen.connect(func(path: String) -> void: chosen.append(path))
	var cleared: Array[int] = [0]
	panel.item_cleared.connect(func() -> void: cleared[0] += 1)
	var button := panel.get_item_button(ZAUN)
	check_equal(button.theme_type_variation, &"ListEntryButton", "Eintrag als ListEntryButton")
	button.button_pressed = true
	check_equal(chosen, [ZAUN] as Array[String], "Klick wählt den Zaun")
	check_equal(panel.get_chosen(), ZAUN, "gewählt")
	button.button_pressed = false
	check_equal(cleared[0], 1, "zweiter Klick hebt die Wahl auf")
	check_equal(panel.item_info_text(catalog.find(ZAUN)), "Zäune", "Zeile mit Kategorie")
	check_equal(panel.item_info_text({"category": &"kisten", "collision": false}), "kisten · ohne Kollision",
			"Hinweis „ohne Kollision“")
	panel.free()
