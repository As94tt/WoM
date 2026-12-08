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
const DUMMY := "res://assets/models/training_dummy/training_dummy.glb"
const REAL_ROOT := "res://assets/welt"

var _zone_hashes: Dictionary = {}
var _asset_hashes: Dictionary = {}


func before_all() -> void:
	_zone_hashes = _hashes(REAL_ZONES)
	_asset_hashes = _asset_hashes_now()
	_remove_dir(DIR)


func after_all() -> void:
	_remove_dir(DIR)
	check_equal(_hashes(REAL_ZONES), _zone_hashes, "echte Gebiets-Szenen unverändert")
	check_equal(_asset_hashes_now(), _asset_hashes, "assets/welt/ unverändert")


func _asset_hashes_now() -> Dictionary:
	var result := {}
	for scene in AssetWrapper.scenes_in(REAL_ROOT):
		result[scene] = FileAccess.get_md5(scene)
	return result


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
## Wolfswiese (2); extra: Dateiname → [Szene, Anzahl] weitere Exemplare.
func _zones(sub: String, extra := {}) -> String:
	var dir := DIR.path_join(sub)
	_remove_dir(dir)
	for f in DirAccess.get_files_at(REAL_ZONES):
		var text := FileAccess.get_file_as_string(REAL_ZONES.path_join(f))
		if f == "dorf.tscn":
			text = with_instances(text, ZAUN, 3)
		elif f == "wolfswiese.tscn":
			text = with_instances(text, ZAUN, 2)
		elif extra.has(f):
			text = with_instances(text, extra[f][0], extra[f][1], "98_extra")
		_write(dir.path_join(f), text)
	return dir


## Wrapper-Szene wie aus dem Asset-Manager (Modell: training_dummy.glb).
static func wrapper_text(node_name: String, display_name: String, ground_snap := true) -> String:
	var box := AssetWrapper.collision_box(AABB(Vector3(-0.5, 0, -0.5), Vector3.ONE))
	return AssetWrapper.scene_text(DUMMY, "", node_name, AssetWrapper.COLLISION_BOX, box, ground_snap, 0.5, display_name)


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


func test_wrapper_erkennen() -> void:
	var dir := DIR.path_join("erkennen")
	_remove_dir(dir)
	var ok := dir.path_join("puppe.tscn")
	_write(ok, wrapper_text("Puppe", "Puppe"))
	check(AssetWrapper.is_wrapper(ok), "Wrapper mit Boden-Andocken und Kiste")
	check_equal(AssetWrapper.wrapper_model(ok), DUMMY, "Modell des Wrappers")
	var plain := dir.path_join("schlicht.tscn")
	_write(plain, AssetWrapper.scene_text(DUMMY, "", "Schlicht", AssetWrapper.COLLISION_NONE, AABB(), false, 0.0,
			"Schlicht", "Neue Kategorie"))
	check(AssetWrapper.is_wrapper(plain), "ohne Skript und Kollision, mit Kategoriename")
	var unnamed := dir.path_join("ohne_name.tscn")
	_write(unnamed, AssetWrapper.scene_text(DUMMY, "", "OhneName", AssetWrapper.COLLISION_NONE, AABB(), false))
	check(not AssetWrapper.is_wrapper(unnamed), "ohne Metadatum anzeigename: Handszene")
	var extra := dir.path_join("extra.tscn")
	_write(extra, wrapper_text("Extra", "Extra") + "\n[node name=\"Licht\" type=\"OmniLight3D\" parent=\".\"]\n")
	check(not AssetWrapper.is_wrapper(extra), "weiterer Knoten: Handszene")
	var other_script := dir.path_join("skript.tscn")
	_write(other_script, wrapper_text("Skript", "Skript").replace(AssetWrapper.GROUND_SNAP_SCRIPT,
			"res://scripts/world/world_zone.gd"))
	check(not AssetWrapper.is_wrapper(other_script), "anderes Skript an der Wurzel: Handszene")
	check(not AssetWrapper.is_wrapper(ZAUN), "Zaun (CSG, von Hand): Handszene")
	check(not AssetWrapper.is_wrapper(HOUSE), "Haus (Prop): Handszene")
	check(not AssetWrapper.is_wrapper(dir.path_join("gibt_es_nicht.tscn")), "fehlende Datei")


## Zielordner unter DIR/sub/welt: Kopie des Zauns (Handszene), zwei Wrapper
## „Puppe“ (puppen/puppe.tscn) und „Holzkiste“ (puppen/holzkiste.tscn).
func _root(sub: String) -> String:
	var root := DIR.path_join(sub).path_join("welt")
	_write(root.path_join("zaeune/zaun.tscn"), FileAccess.get_file_as_string(ZAUN))
	_write(root.path_join("puppen/puppe.tscn"), wrapper_text("Puppe", "Puppe"))
	_write(root.path_join("puppen/holzkiste.tscn"), wrapper_text("Holzkiste", "Holzkiste"))
	return root


## Bau-Modus mit umgeleitetem Katalog (Zielordner, Eingangsordner und
## Gebiets-Szenen unter DIR/sub) und den Werkzeugen „Auswahl“, „Objekte“ und
## „Assets“. Die Gebiets-Kopien enthalten den echten Zaun und die Puppe
## (1× im Trainingsgelände).
func _mode(sub: String) -> BuildMode:
	_remove_dir(DIR.path_join(sub))
	var root := _root(sub)
	var mode := BuildMode.new()
	mode.editor_check = func() -> bool: return true
	mode.online_check = func() -> bool: return false
	var data := AssetCatalogData.new()
	data.root_dir = root
	data.inbox_dir = DIR.path_join(sub).path_join("modelle")
	data.zones_dir = _zones(sub + "/zonen", {"training.tscn": [root.path_join("puppen/puppe.tscn"), 1]})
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


func test_werkzeug_liste_und_wo_benutzt() -> void:
	var mode := _mode("liste")
	var root := mode.catalog_data.root_dir
	var zaun := root.path_join("zaeune/zaun.tscn")
	var puppe := root.path_join("puppen/puppe.tscn")
	var kiste := root.path_join("puppen/holzkiste.tscn")
	# Der Zaun der Kopie heißt anders als in den Gebieten: für „Wo benutzt?“
	# zählt der echte Pfad, die Kopie ist nirgends gesetzt.
	mode.select_tool(&"assets")
	var tool := mode.get_active_tool() as BuildAssetTool
	var panel := tool.get_panel()
	check_equal(panel.get_view(), BuildAssetPanel.VIEW_NEW, "Start in „Neues Asset“")
	panel.get_view_button(BuildAssetPanel.VIEW_LIST).pressed.emit()
	check_equal(panel.get_view(), BuildAssetPanel.VIEW_LIST, "Ansicht „Vorhandene“")
	check(panel.get_hint_text() == BuildAssetPanel.LIST_HINT, "Bedienzeile der Liste")
	var listed := panel.get_listed_assets()
	check_equal(listed, PackedStringArray([HOUSE, kiste, puppe, zaun]), "alle Katalog-Assets nach Name")
	var item := mode.get_catalog().find(puppe)
	check(item.get("wrapper", false) and not item.get("entry", true), "Puppe: Wrapper")
	check(not mode.get_catalog().find(zaun).get("wrapper", true), "Zaun: Handszene")
	check(mode.get_catalog().find(HOUSE).get("entry", false), "Haus: Handeintrag")
	check_equal(BuildAssetPanel.asset_info_text(item, 1), "Wrapper · 1× gesetzt", "zweite Zeile Wrapper")
	check_equal(BuildAssetPanel.asset_info_text(mode.get_catalog().find(zaun), 0), "Handszene · nirgends gesetzt",
			"zweite Zeile Handszene")
	var button := panel.get_asset_button(HOUSE)
	check(button.theme_type_variation == &"ListEntryButton" and button.focus_mode == Control.FOCUS_NONE,
			"ListEntryButton ohne Fokus")
	# Haus: 6× im Startdorf, Handeintrag.
	button.button_pressed = true
	check_equal(panel.get_chosen_asset(), HOUSE, "Haus gewählt")
	check_equal(panel.get_usage_text(), "Startdorf: 6", "Wo benutzt: je Gebiet")
	check_equal(panel.get_usage_sum_text(), "Zusammen 6 in 1 Gebiet (gespeicherter Stand).", "Summe")
	check(panel.get_detail_kind_text().begins_with("Handszene · scenes/world/props/house.tscn · Katalog-Eintrag · von Hand gebaut"),
			"Art: %s" % panel.get_detail_kind_text())
	check_equal(tool.get_info_text(), "Handszene: Haus · 6× in 1 Gebiet", "Infofeld")
	# Puppe: Wrapper, 1× im Trainingsgelände.
	panel.choose_asset(puppe)
	check_equal(panel.get_usage_text(), "Trainingsgelände: 1", "Puppe im Trainingsgelände")
	check_equal(panel.get_detail_kind_text(), "Wrapper · %s · Modell %s" % [puppe, BuildSaver.display_path(DUMMY)],
			"Art und Modell des Wrappers")
	# Holzkiste: nirgends.
	panel.choose_asset(kiste)
	check_equal(panel.get_usage_text(), BuildAssetPanel.NOT_USED, "Holzkiste nirgends gesetzt")
	check_equal(panel.get_usage_sum_text(), "", "keine Summe")
	check_equal(tool.get_info_text(), "Wrapper: Holzkiste · nirgends gesetzt", "Infofeld ohne Verwendung")
	# Ungespeichert gesetzt (wie das Werkzeug „Objekte“): +1 / −0.
	var dorf := mode.catalog_data.zones_dir.path_join("dorf.tscn")
	mode.changes.note_added(dorf, "Props/Holzkiste", {"scene": kiste, "parent": "Props", "name": "Holzkiste",
			"transform": Transform3D.IDENTITY})
	check_equal(panel.get_unsaved_usage_text(), "Ungespeichert: +1 / −0", "ungespeicherte Exemplare")
	check_equal(panel.get_usage_text(), BuildAssetPanel.NOT_USED, "gezählt wird der gespeicherte Stand")
	mode.changes.note_removed(dorf, "Props/Holzkiste", {"scene": kiste})
	check_equal(panel.get_unsaved_usage_text(), "", "wieder weg")
	# Zaun in den Gebieten (echter Pfad): 3 + 2.
	check_equal(BuildAssetPanel.usage_lines(mode.get_asset_usage(), ZAUN), "Startdorf: 3\nWolfswiese: 2", "Zaun je Gebiet")
	check_equal(BuildAssetPanel.usage_sum_text(mode.get_asset_usage(), ZAUN),
			"Zusammen 5 in 2 Gebieten (gespeicherter Stand).", "Zaun: Summe")
	# Neu zählen beim Öffnen des Werkzeugs: Holzkiste jetzt 2× in einer Kopie.
	var training := mode.catalog_data.zones_dir.path_join("training.tscn")
	_write(training, with_instances(FileAccess.get_file_as_string(training), kiste, 2, "97_kiste"))
	check_equal(mode.get_asset_usage().total(kiste), 0, "Index zwischengespeichert")
	mode.select_tool(&"auswahl")
	mode.select_tool(&"assets")
	check_equal(panel.get_view(), BuildAssetPanel.VIEW_LIST, "Ansicht bleibt")
	check_equal(panel.get_chosen_asset(), kiste, "Wahl bleibt")
	check_equal(panel.get_usage_text(), "Trainingsgelände: 2", "nach dem Öffnen neu gezählt")
	check_equal(BuildAssetPanel.asset_info_text(mode.get_catalog().find(kiste), 2), "Wrapper · 2× gesetzt", "Liste")
	# Esc hebt erst die Wahl auf.
	check(tool.handle_cancel(), "Esc: Wahl aufheben")
	check_equal(panel.get_chosen_asset(), "", "keine Wahl")
	check(not tool.handle_cancel(), "zweites Esc: Bau-Modus endet")
	mode.stop()
	mode.free()

func test_loeschen() -> void:
	var mode := _mode("loeschen")
	var root := mode.catalog_data.root_dir
	var zaun := root.path_join("zaeune/zaun.tscn")
	var puppe := root.path_join("puppen/puppe.tscn")
	var kiste := root.path_join("puppen/holzkiste.tscn")
	# Einzelner Wrapper in eigener Kategorie mit eigener .glb (Kopie mit
	# .import ohne uid) im Eingangsordner.
	var inbox := mode.catalog_data.inbox_dir
	var glb := inbox.path_join("einzel.glb")
	_write(glb, "")
	var f := FileAccess.open(glb, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(DUMMY))
	f.close()
	var import_lines := PackedStringArray()
	for line in FileAccess.get_file_as_string(DUMMY + ".import").split("\n"):
		if not line.begins_with("uid="):
			import_lines.append(line)
	_write(glb + ".import", "\n".join(import_lines))
	var einzel := root.path_join("einzeln/einzel.tscn")
	_write(einzel, AssetWrapper.scene_text(glb, "", "Einzel", AssetWrapper.COLLISION_NONE, AABB(), true, 0.0, "Einzel",
			"Einzeln"))
	mode.reload_catalog()
	mode.select_tool(&"assets")
	var tool := mode.get_active_tool() as BuildAssetTool
	var panel := tool.get_panel()
	panel.set_view(BuildAssetPanel.VIEW_LIST)
	check(AssetWrapper.is_wrapper(einzel), "Einzel ist ein Wrapper")
	check(AssetWrapper.list_models(inbox, root).is_empty(), "eingebundene .glb nicht unter „Neues Asset“")
	# Gesperrt: Handszene, Handeintrag, benutzt.
	panel.choose_asset(zaun)
	check_equal(panel.get_delete_error_text(), AssetWrapper.HAND_SCENE_NOT_DELETABLE, "Handszene: gesperrt")
	check(panel.get_delete_button().disabled, "Löschen aus")
	panel.choose_asset(HOUSE)
	check_equal(panel.get_delete_error_text(), AssetWrapper.HAND_SCENE_NOT_DELETABLE, "Handeintrag: gesperrt")
	panel.choose_asset(puppe)
	check_equal(panel.get_delete_error_text(), "Gesetzt in Trainingsgelände (1): Löschen gesperrt.", "benutzt: gesperrt")
	var used := tool.delete(puppe)
	check(not used["ok"] and FileAccess.file_exists(puppe), "benutzter Wrapper bleibt")
	# Frei: ungenutzter Wrapper.
	panel.choose_asset(kiste)
	check_equal(panel.get_delete_error_text(), "", "Holzkiste: kein Sperrgrund")
	check(not panel.get_delete_button().disabled, "Löschen frei")
	# Ungespeicherte Änderungen sperren.
	var dorf := mode.catalog_data.zones_dir.path_join("dorf.tscn")
	mode.changes.note_added(dorf, "Props/Zaun", {"scene": ZAUN, "parent": "Props", "name": "Zaun",
			"transform": Transform3D.IDENTITY})
	check_equal(panel.get_delete_error_text(), AssetWrapper.SAVE_FIRST, "erst speichern")
	check(panel.get_delete_button().disabled, "Löschen aus, solange ungespeichert")
	var unsaved := tool.delete(kiste)
	check(not unsaved["ok"] and unsaved["error"] == AssetWrapper.SAVE_FIRST and FileAccess.file_exists(kiste),
			"nichts gelöscht")
	mode.changes.note_removed(dorf, "Props/Zaun", {"scene": ZAUN})
	check_equal(panel.get_delete_error_text(), "", "wieder frei")
	# Sitzung sperrt.
	mode.online_check = func() -> bool: return true
	panel.update_detail()
	check_equal(panel.get_delete_error_text(), BuildMode.BLOCKED_MESSAGE, "nur ohne Sitzung")
	mode.online_check = func() -> bool: return false
	# Verweis aus einer anderen Szene sperrt (Textsuche).
	var group := root.path_join("gruppen/gruppe.tscn")
	_write(group, "[gd_scene format=3]\n\n[ext_resource type=\"PackedScene\" path=\"%s\" id=\"1\"]\n\n[node name=\"Gruppe\" type=\"Node3D\"]\n" % kiste)
	mode.select_tool(&"auswahl")
	mode.select_tool(&"assets")
	panel.choose_asset(kiste)
	check_equal(panel.get_delete_error_text(), AssetWrapper.REFERENCED % group, "Verweis in anderer Szene")
	DirAccess.remove_absolute(group)
	DirAccess.remove_absolute(group.get_base_dir())
	mode.select_tool(&"auswahl")
	mode.select_tool(&"assets")
	panel.choose_asset(kiste)
	check_equal(panel.get_delete_error_text(), "", "Verweis entfernt: frei")
	# Löschen mit Rückfrage: Abbrechen lässt die Datei stehen.
	var text := FileAccess.get_file_as_string(kiste)
	panel.get_delete_button().pressed.emit()
	var dialog := tool.get_delete_dialog()
	check(dialog != null and dialog.visible, "Rückfrage offen")
	var message := (dialog.get_node(^"%MessageLabel") as Label).text
	check(message.begins_with("„Holzkiste“ löschen?") and message.contains("training_dummy.glb bleibt"),
			"Frage nennt Asset und .glb: %s" % message)
	(dialog.get_node(^"%CancelButton") as Button).pressed.emit()
	check(FileAccess.file_exists(kiste) and not dialog.visible, "Abbrechen: nichts gelöscht")
	panel.get_delete_button().pressed.emit()
	(dialog.get_node(^"%ConfirmButton") as Button).pressed.emit()
	check(not FileAccess.file_exists(kiste), "Wrapper-.tscn gelöscht")
	check(FileAccess.file_exists(DUMMY), ".glb bleibt")
	check(DirAccess.dir_exists_absolute(root.path_join("puppen")), "Kategorie mit Puppe bleibt")
	var backups := mode.saver.list_backups("holzkiste")
	check_equal(backups.size(), 1, "eine Sicherung")
	if backups.size() == 1:
		check_equal(FileAccess.get_file_as_string(mode.saver.backup_dir.path_join(backups[0])), text, "Sicherung = alte Fassung")
	check(not panel.get_listed_assets().has(kiste), "nicht mehr in der Liste")
	check(mode.get_catalog().find(kiste).is_empty(), "nicht mehr im Katalog")
	check_equal(panel.get_chosen_asset(), "", "Wahl aufgehoben")
	check(mode.get_toolbar().get_info().contains("Gelöscht: %s" % kiste), "Hinweis im Infofeld")
	# Letzter Wrapper einer Kategorie: Ordner weg, .glb wieder unter „Neues Asset“.
	panel.choose_asset(einzel)
	check_equal(panel.get_delete_error_text(), "", "Einzel frei")
	var result := tool.delete(einzel)
	check(result["ok"] and result["model"] == glb, "gelöscht, Modell %s" % result.get("model"))
	check(not DirAccess.dir_exists_absolute(root.path_join("einzeln")), "leerer Kategorie-Ordner entfernt")
	check(FileAccess.file_exists(glb), "eigene .glb bleibt im Eingangsordner")
	check(panel.get_listed_models().has(glb), ".glb wieder unter „Neues Asset“")
	check_equal(mode.get_catalog().category_name(&"einzeln"), "einzeln", "Kategorie verschwunden")
	mode.stop()
	mode.free()