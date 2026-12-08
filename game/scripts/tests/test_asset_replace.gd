extends TestSuite
## „Austauschen“ des Asset-Managers (#170, W7b-5): Prüfung der Exemplare aus
## dem Text (nur direkt unter Buildings/Props, ohne Zusatzeigenschaften,
## Unterknoten, [connection]/[editable]), Vorschau und Sperrgründe (Ziel im
## Katalog und ≠ Quelle, ungespeicherte Änderungen, Gebiet nicht geladen,
## Sitzung), Tausch als ein Schritt mit Rückgängig/Wiederholen, Transform aus
## der Datei, frische Namen, Speichern über save/_save_all samt Neuladen und
## neuem Index, „Ein Gebiet“ und der Bereich im Panel.
##
## Alles auf kleinen Gebiets-Szenen und Asset-Kopien unter
## user://test_asset_replace/; die echten Gebiets-Szenen und assets/welt/
## bleiben unverändert (Prüfsummen).

const DIR := "user://test_asset_replace"
const REAL_ZONES := "res://scenes/world/zones"
const REAL_ZAUN := "res://assets/welt/zaeune/zaun.tscn"
const HOUSE := "res://scenes/world/props/house.tscn"
const DUMMY := "res://assets/models/training_dummy/training_dummy.glb"
const REAL_ROOT := "res://assets/welt"
const ZONE_SCRIPT := "res://scripts/world/world_zone.gd"
const DORF_DATA := "res://data/zones/startdorf.tres"
const WIESE_DATA := "res://data/zones/wolfswiese.tres"
const EPS := 0.0001

var _zone_hashes: Dictionary = {}
var _asset_hashes: Dictionary = {}
var _mode: BuildMode = null
var _zones: Array[Node] = []


func before_all() -> void:
	_zone_hashes = _hashes(REAL_ZONES)
	_asset_hashes = _asset_hashes_now()
	_remove_dir(DIR)


func after_all() -> void:
	_teardown()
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


static func _t(x: float, y: float, z: float, scale := 1.0) -> String:
	return "Transform3D(%s, 0, 0, 0, %s, 0, 0, 0, %s, %s, %s, %s)" % [scale, scale, scale, x, y, z]


## Kleine Gebiets-Szene: WorldZone mit Gebietsdaten, Grenze, Buildings und
## Props; scenes: {id → Szenenpfad}; nodes: [[Name, Sammelknoten, id,
## transform-Text oder "", weitere Zeilen]].
static func zone_text(root_name: String, data: String, scenes: Dictionary, nodes: Array) -> String:
	var lines := PackedStringArray(["[gd_scene format=3]", "",
		"[ext_resource type=\"Script\" path=\"%s\" id=\"1_zone\"]" % ZONE_SCRIPT,
		"[ext_resource type=\"Resource\" path=\"%s\" id=\"2_data\"]" % data])
	for id: String in scenes:
		lines.append("[ext_resource type=\"PackedScene\" path=\"%s\" id=\"%s\"]" % [scenes[id], id])
	lines.append_array(["", "[sub_resource type=\"BoxShape3D\" id=\"BoxShape_bounds\"]", "size = Vector3(200, 80, 200)", "",
		"[node name=\"%s\" type=\"Node3D\"]" % root_name, "script = ExtResource(\"1_zone\")", "data = ExtResource(\"2_data\")", "",
		"[node name=\"Bounds\" type=\"Area3D\" parent=\".\"]", "",
		"[node name=\"Shape\" type=\"CollisionShape3D\" parent=\"Bounds\"]", "shape = SubResource(\"BoxShape_bounds\")", "",
		"[node name=\"Buildings\" type=\"Node3D\" parent=\".\"]", "",
		"[node name=\"Props\" type=\"Node3D\" parent=\".\"]", ""])
	for node: Array in nodes:
		lines.append("[node name=\"%s\" parent=\"%s\" instance=ExtResource(\"%s\")]" % [node[0], node[1], node[2]])
		if String(node[3]) != "":
			lines.append("transform = %s" % node[3])
		for extra: String in (node[4] if node.size() > 4 else []):
			lines.append(extra)
		lines.append("")
	return "\n".join(lines)


## Wrapper-Szene wie aus dem Asset-Manager (Modell: training_dummy.glb).
static func wrapper_text(node_name: String, display_name: String) -> String:
	var box := AssetWrapper.collision_box(AABB(Vector3(-0.5, 0, -0.5), Vector3.ONE))
	return AssetWrapper.scene_text(DUMMY, "", node_name, AssetWrapper.COLLISION_BOX, box, true, 0.5, display_name)


## Bau-Modus mit umgeleitetem Katalog unter DIR/sub: Zaun (Kopie der
## Handszene), Puppe und Holzkiste (Wrapper), Haus (Handeintrag). Gebiete
## (geladen, in der Welt): Startdorf mit 3 Zäunen unter Props und 1 unter
## Buildings, Wolfswiese mit 2 Zäunen und einer Puppe unter Props.
func _setup(sub: String) -> void:
	_teardown()
	var dir := DIR.path_join(sub)
	_remove_dir(dir)
	var root := dir.path_join("welt")
	var zaun := root.path_join("zaeune/zaun.tscn")
	var puppe := root.path_join("puppen/puppe.tscn")
	_write(zaun, FileAccess.get_file_as_string(REAL_ZAUN))
	_write(puppe, wrapper_text("Puppe", "Puppe"))
	_write(root.path_join("puppen/holzkiste.tscn"), wrapper_text("Holzkiste", "Holzkiste"))
	var zones := dir.path_join("zonen")
	_write(zones.path_join("dorf.tscn"), zone_text("Startdorf", DORF_DATA, {"3_zaun": zaun, "4_house": HOUSE}, [
		["House", "Buildings", "4_house", _t(0, 0, 0)],
		["Zaun", "Props", "3_zaun", _t(5, 0.5, 3)],
		["Zaun2", "Props", "3_zaun", "Transform3D(0, 0, -2, 0, 2, 0, 2, 0, 0, 7, 1.25, 3)"],
		["Zaun3", "Props", "3_zaun", _t(9, 0, 3, 1.5)],
		["Wachzaun", "Buildings", "3_zaun", ""]]))
	_write(zones.path_join("wiese.tscn"), zone_text("Wolfswiese", WIESE_DATA, {"3_zaun": zaun, "5_puppe": puppe}, [
		["Puppe", "Props", "5_puppe", _t(-3, 0, 0)],
		["Zaun", "Props", "3_zaun", _t(-5, 0, 2)],
		["Zaun2", "Props", "3_zaun", _t(-7, 0, 2)]]))
	_mode = BuildMode.new()
	_mode.editor_check = func() -> bool: return true
	_mode.online_check = func() -> bool: return false
	var data := AssetCatalogData.new()
	data.root_dir = root
	data.inbox_dir = dir.path_join("modelle")
	data.zones_dir = zones
	data.preview_cache_dir = DIR.path_join("vorschau")
	var entry := AssetCatalogEntry.new()
	entry.scene = HOUSE
	entry.category = &"gebaeude"
	entry.display_name = "Haus"
	data.entries = [entry]
	_mode.catalog_data = data
	_mode.saver.backup_dir = dir.path_join("sicherung")
	_mode.saver.check_dir = dir.path_join("pruefung")
	_mode.saver.editor_layout_path = dir.path_join("editor_layout.cfg")
	_mode.saver.refresh_cache = false
	for f in ["dorf.tscn", "wiese.tscn"]:
		_load_zone(zones.path_join(f))
	tree.root.add_child(_mode)
	_mode.register_tool(BuildSelectTool.new())
	_mode.register_tool(BuildPlaceTool.new())
	_mode.register_tool(BuildAssetTool.new())
	_mode.start()


func _load_zone(path: String) -> Node:
	var scene := ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var zone := scene.instantiate()
	zone.scene_file_path = path
	tree.root.add_child(zone)
	_zones.append(zone)
	return zone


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


func _zone_path(file: String) -> String:
	return _mode.catalog_data.zones_dir.path_join(file)


func _asset(rel: String) -> String:
	return _mode.catalog_data.root_dir.path_join(rel)


## {Name → Szenenpfad} der Kinder eines Sammelknotens in der Welt.
func _children(file: String, parent: String) -> Dictionary:
	var result := {}
	var holder := _mode.find_zone_node(_zone_path(file), parent)
	if holder != null:
		for child in holder.get_children():
			if not child.is_queued_for_deletion():
				result[String(child.name)] = child.scene_file_path
	return result


func _transforms_near(a: Transform3D, b: Transform3D) -> bool:
	return a.origin.distance_to(b.origin) < EPS and (a.basis.x - b.basis.x).length() < EPS \
			and (a.basis.y - b.basis.y).length() < EPS and (a.basis.z - b.basis.z).length() < EPS


# --- Prüfung aus dem Text ---------------------------------------------------------------

func test_pruefung_im_text() -> void:
	var zaun := "res://welt/zaun.tscn"
	var text := zone_text("Gebiet", DORF_DATA, {"3_zaun": zaun, "4_house": HOUSE, "5_zaun_doppelt": zaun}, [
		["Gut", "Props", "3_zaun", _t(1, 2, 3)],
		["OhneTransform", "Buildings", "5_zaun_doppelt", ""],
		["MitId", "Props", "3_zaun", "", []],
		["Haus", "Buildings", "4_house", ""],
		["Tief", "Placeholders", "3_zaun", ""],
		["Eigen", "Props", "3_zaun", _t(0, 0, 0), ["visible = false", "metadata/notiz = \"x\""]],
		["Gruppe", "Props", "3_zaun", ""],
		["Eltern", "Props", "3_zaun", ""],
		["Verbunden", "Props", "3_zaun", ""],
		["Offen", "Props", "3_zaun", ""]])
	text = text.replace("[node name=\"MitId\" parent=\"Props\"", "[node name=\"MitId\" parent=\"Props\" unique_id=12345")
	text = text.replace("[node name=\"Gruppe\" parent=\"Props\"", "[node name=\"Gruppe\" parent=\"Props\" groups=[\"x\"]")
	text += "\n[node name=\"Licht\" type=\"OmniLight3D\" parent=\"Props/Eltern\"]\n"
	text += "\n[node name=\"Root\" parent=\".\" instance=ExtResource(\"3_zaun\")]\n"
	text += "\n[connection signal=\"ready\" from=\"Props/Verbunden\" to=\".\" method=\"x\"]\n"
	text += "\n[editable path=\"Props/Offen\"]\n"
	var scanned := AssetReplace.scan_text(text, zaun)
	var found := {}
	for entry: Dictionary in scanned["found"]:
		found[entry["node_path"]] = entry
	check_equal(found.keys(), ["Props/Gut", "Buildings/OhneTransform", "Props/MitId"],
			"austauschbar: unter Props/Buildings, auch über eine zweite ext_resource-Id und mit unique_id")
	check(_transforms_near(found["Props/Gut"]["transform"], Transform3D(Basis(), Vector3(1, 2, 3))),
			"Transform aus der Datei samt Höhe")
	check_equal(found["Buildings/OhneTransform"]["transform"], Transform3D.IDENTITY, "ohne Zeile: Einheitsmatrix")
	check_equal(found["Buildings/OhneTransform"]["parent"], "Buildings", "Sammelknoten")
	check_equal(found["Props/Gut"]["name"], "Gut", "Name")
	var blocked := {}
	for entry: Dictionary in scanned["blocked"]:
		blocked[entry["node_path"]] = entry["reason"]
	check_equal(blocked.get("Placeholders/Tief"), AssetReplace.REASON_COLLECTION, "anderer Sammelknoten")
	check_equal(blocked.get("Root"), AssetReplace.REASON_COLLECTION, "direkt unter der Wurzel")
	check_equal(blocked.get("Props/Eigen"), AssetReplace.REASON_PROPERTIES % "visible, metadata/notiz",
			"Zusatzeigenschaften")
	check_equal(blocked.get("Props/Gruppe"), AssetReplace.REASON_HEADER % "groups", "Gruppe im Knotenkopf")
	check_equal(blocked.get("Props/Eltern"), AssetReplace.REASON_CHILDREN, "Unterknoten")
	check_equal(blocked.get("Props/Verbunden"), AssetReplace.REASON_CONNECTION, "Signalverbindung")
	check_equal(blocked.get("Props/Offen"), AssetReplace.REASON_EDITABLE, "editable")
	check(not found.has("Buildings/Haus") and not blocked.has("Buildings/Haus"), "anderes Asset zählt nicht")
	check_equal(AssetReplace.preview_text(1, 1), "1 Exemplar in 1 Gebiet wird ersetzt.", "Vorschau Einzahl")
	check_equal(AssetReplace.preview_text(5, 2), "5 Exemplare in 2 Gebieten werden ersetzt.", "Vorschau Mehrzahl")


# --- Vorschau und Sperrgründe -------------------------------------------------------------

func test_vorschau_und_sperren() -> void:
	_setup("vorschau")
	var zaun := _asset("zaeune/zaun.tscn")
	var puppe := _asset("puppen/puppe.tscn")
	var plan := _mode.replace_plan(zaun, puppe)
	check(plan["ok"], "Zaun → Puppe möglich: %s" % [plan["errors"]])
	check_equal(plan["count"], 6, "4 im Startdorf, 2 auf der Wolfswiese")
	check_equal(plan["text"], "6 Exemplare in 2 Gebieten werden ersetzt.", "Vorschau")
	var one := _mode.replace_plan(zaun, puppe, _zone_path("wiese.tscn"))
	check_equal(one["text"], "2 Exemplare in 1 Gebiet werden ersetzt.", "nur Wolfswiese")
	check_equal(_mode.replace_plan(zaun, HOUSE)["count"], 6, "Handeintrag als Ziel erlaubt")
	check(_mode.replace_plan(puppe, zaun)["ok"], "Wrapper → Handszene erlaubt")
	check_equal(_mode.replace_plan(zaun, "")["errors"], PackedStringArray([AssetReplace.NO_TARGET]), "ohne Ziel")
	check_equal(_mode.replace_plan(zaun, zaun)["errors"], PackedStringArray([AssetReplace.SAME_ASSET]), "Ziel = Quelle")
	check_equal(_mode.replace_plan(zaun, REAL_ZAUN)["errors"],
			PackedStringArray([AssetReplace.NOT_IN_CATALOG % BuildSaver.display_path(REAL_ZAUN)]), "Ziel nicht im Katalog")
	check_equal(_mode.replace_plan(_asset("puppen/holzkiste.tscn"), puppe)["errors"],
			PackedStringArray([AssetReplace.NOT_USED]), "Quelle nirgends gesetzt")
	check_equal(_mode.replace_plan(puppe, zaun, _zone_path("dorf.tscn"))["errors"],
			PackedStringArray([AssetReplace.NOT_USED_IN_ZONE % "Startdorf"]), "im gewählten Gebiet nicht gesetzt")
	# Ungespeicherte Änderung sperrt.
	_mode.place_scene(puppe, Vector2(20, 20), 0.0)
	check_equal(_mode.replace_plan(zaun, puppe)["errors"], PackedStringArray([AssetReplace.SAVE_FIRST]), "erst speichern")
	var refused := _mode.replace_asset(zaun, puppe)
	check(not refused["ok"] and _children("dorf.tscn", "Props").get("Zaun") == zaun, "nichts ausgetauscht")
	_mode.undo()
	check(_mode.replace_plan(zaun, puppe)["ok"], "nach Rückgängig wieder frei")
	# Sitzung sperrt.
	_mode.online_check = func() -> bool: return true
	check_equal(_mode.replace_plan(zaun, puppe)["errors"], PackedStringArray([BuildMode.BLOCKED_MESSAGE]), "nur ohne Sitzung")
	_mode.online_check = func() -> bool: return false
	# Exemplar mit Zusatzeigenschaft: Abbruch mit Fundstelle, nichts geändert.
	var wiese := _zone_path("wiese.tscn")
	var text := FileAccess.get_file_as_string(wiese)
	_write(wiese, text.replace("transform = %s" % _t(-7, 0, 2), "transform = %s\nvisible = false" % _t(-7, 0, 2)))
	_mode.rebuild_asset_usage()
	var blocked := _mode.replace_plan(zaun, puppe)
	check_equal(blocked["errors"], PackedStringArray(["Nicht austauschbar, nichts geändert (1 Fundstelle):",
			"Wolfswiese: Props/Zaun2 – eigene Eigenschaften (visible)"]), "Liste der Fundstellen")
	check(_mode.replace_plan(zaun, puppe, _zone_path("dorf.tscn"))["ok"], "nur Startdorf bleibt möglich")
	var history_before := _mode.history.can_redo()
	var aborted := _mode.replace_asset(zaun, puppe)
	check(not aborted["ok"], "Tausch abgebrochen")
	check_equal(_children("wiese.tscn", "Props"), {"Puppe": puppe, "Zaun": zaun, "Zaun2": zaun}, "Welt unverändert")
	check(not _mode.has_unsaved(), "keine Änderung")
	check(_mode.history.can_redo() == history_before, "kein neuer Schritt")
	_write(wiese, text)
	# Gebiet mit Treffern, aber nicht geladen: Abbruch.
	_write(_zone_path("fern.tscn"), zone_text("Fern", "res://data/zones/gibt_es_nicht.tres", {"3_zaun": zaun}, [["Zaun", "Props", "3_zaun", ""]]))
	_mode.rebuild_asset_usage()
	check_equal(_mode.replace_plan(zaun, puppe)["errors"], PackedStringArray([AssetReplace.ZONE_NOT_LOADED % "fern"]),
			"Gebiet nicht geladen")
	check(_mode.replace_plan(zaun, puppe, _zone_path("dorf.tscn"))["ok"], "ein geladenes Gebiet geht")
	DirAccess.remove_absolute(_zone_path("fern.tscn"))
	_mode.rebuild_asset_usage()
	check(_mode.replace_plan(zaun, puppe)["ok"], "wieder frei")
	_teardown()


# --- Tauschen, Rückgängig, Speichern --------------------------------------------------------

func test_austauschen_rueckgaengig_speichern() -> void:
	_setup("tauschen")
	var zaun := _asset("zaeune/zaun.tscn")
	var puppe := _asset("puppen/puppe.tscn")
	var dorf := _zone_path("dorf.tscn")
	var wiese := _zone_path("wiese.tscn")
	var file_transforms := {}
	for zone_path in [dorf, wiese]:
		for entry: Dictionary in AssetReplace.scan_text(FileAccess.get_file_as_string(zone_path), zaun)["found"]:
			file_transforms["%s|%s" % [zone_path.get_file(), entry["node_path"]]] = entry["transform"]
	var result := _mode.replace_asset(zaun, puppe)
	check(result["ok"], "ausgetauscht: %s" % [result["errors"]])
	check_equal(result.get("step"), "Zaun → Puppe (6 Objekte in 2 Gebieten)", "Name des Schritts")
	check_equal(_children("dorf.tscn", "Props"), {"Puppe": puppe, "Puppe2": puppe, "Puppe3": puppe},
			"Startdorf/Props: frische Namen aus dem Ziel")
	check_equal(_children("dorf.tscn", "Buildings"), {"House": HOUSE, "Puppe": puppe}, "Startdorf/Buildings: eigener Zähler")
	check_equal(_children("wiese.tscn", "Props"), {"Puppe": puppe, "Puppe2": puppe, "Puppe3": puppe},
			"Wolfswiese: vorhandene Puppe bleibt, neue zählen weiter")
	var pairs := {"dorf.tscn|Props/Zaun": "Props/Puppe", "dorf.tscn|Props/Zaun2": "Props/Puppe2",
			"dorf.tscn|Props/Zaun3": "Props/Puppe3", "dorf.tscn|Buildings/Wachzaun": "Buildings/Puppe",
			"wiese.tscn|Props/Zaun": "Props/Puppe2", "wiese.tscn|Props/Zaun2": "Props/Puppe3"}
	for key: String in pairs:
		var node := _mode.find_zone_node(_zone_path(key.get_slice("|", 0)), pairs[key])
		check(node != null and _transforms_near(node.transform, file_transforms[key]),
				"%s → %s: Position samt Höhe, Drehung und Größe" % [key, pairs[key]])
	check_equal(_mode.get_selection().size(), 6, "die neuen Exemplare sind gewählt")
	check(_mode.has_unsaved(), "ungespeichert")
	check_equal(_mode.replace_plan(puppe, zaun)["errors"], PackedStringArray([AssetReplace.SAVE_FIRST]),
			"nach dem Tausch gesperrt bis zum Speichern")
	check(_mode.get_toolbar().get_info().contains("Höhe prüfen"), "Hinweis: Höhe prüfen")
	# Rückgängig: alte Namen, Asset und Transform.
	check(_mode.undo(), "Rückgängig")
	check_equal(_children("dorf.tscn", "Props"), {"Zaun": zaun, "Zaun2": zaun, "Zaun3": zaun}, "Zäune zurück")
	check_equal(_children("dorf.tscn", "Buildings"), {"House": HOUSE, "Wachzaun": zaun}, "Wachzaun zurück")
	check_equal(_children("wiese.tscn", "Props"), {"Puppe": puppe, "Zaun": zaun, "Zaun2": zaun}, "Wiese zurück")
	var back := _mode.find_zone_node(dorf, "Props/Zaun2")
	check(back != null and _transforms_near(back.transform, file_transforms["dorf.tscn|Props/Zaun2"]), "Transform zurück")
	check(not _mode.has_unsaved(), "nach Rückgängig nichts ungespeichert")
	check(_mode.redo(), "Wiederholen")
	check_equal(_children("dorf.tscn", "Props"), {"Puppe": puppe, "Puppe2": puppe, "Puppe3": puppe}, "wieder getauscht")
	# Speichern über save/_save_all.
	var report := _mode.save()
	check(report["ok"] and report["saved"] == 2, "gespeichert: %s" % " | ".join(report["lines"]))
	check(not _mode.has_unsaved(), "danach sauber")
	for zone_path in [dorf, wiese]:
		var text := FileAccess.get_file_as_string(zone_path)
		check(not text.contains(zaun), "%s: kein Zaun mehr (auch keine ext_resource-Zeile)" % zone_path.get_file())
		check_equal(AssetUsage.count_instances(text).get(puppe, 0), 4 if zone_path == dorf else 3,
				"%s: Puppen in der Datei" % zone_path.get_file())
	var saved_transforms := {}
	for zone_path in [dorf, wiese]:
		for entry: Dictionary in AssetReplace.scan_text(FileAccess.get_file_as_string(zone_path), puppe)["found"]:
			saved_transforms["%s|%s" % [zone_path.get_file(), entry["node_path"]]] = entry["transform"]
	for key: String in pairs:
		var saved_key := "%s|%s" % [key.get_slice("|", 0), pairs[key]]
		check(saved_transforms.has(saved_key) and _transforms_near(saved_transforms[saved_key], file_transforms[key]),
				"%s in der Datei mit altem Transform" % saved_key)
	# Index neu: Zaun nirgends, Puppe 7×.
	var usage := _mode.get_asset_usage()
	check_equal(usage.total(zaun), 0, "Index: Zaun nirgends")
	check_equal(usage.total(puppe), 7, "Index: Puppe 4 + 3")
	# „Neustart“: Datei frisch laden.
	var fresh := (ResourceLoader.load(dorf, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate()
	var names := {}
	for child in fresh.get_node("Props").get_children():
		names[String(child.name)] = child.scene_file_path
	check_equal(names, {"Puppe": puppe, "Puppe2": puppe, "Puppe3": puppe}, "nach Neuladen überall die Puppe")
	fresh.free()
	# Zurücktauschen nach dem Speichern wieder möglich; Puppe → Zaun.
	var back_plan := _mode.replace_plan(puppe, zaun)
	check(back_plan["ok"] and back_plan["count"] == 7, "Rücktausch möglich: %s" % back_plan["text"])
	_teardown()


func test_ein_gebiet() -> void:
	_setup("ein_gebiet")
	var zaun := _asset("zaeune/zaun.tscn")
	var kiste := _asset("puppen/holzkiste.tscn")
	var result := _mode.replace_asset(zaun, kiste, _zone_path("wiese.tscn"))
	check(result["ok"], "nur Wolfswiese")
	check_equal(result.get("step"), "Zaun → Holzkiste (2 Objekte in 1 Gebiet)", "Schritt")
	check_equal(_children("wiese.tscn", "Props").values().count(kiste), 2, "Wiese: 2 Holzkisten")
	check_equal(_children("dorf.tscn", "Props"), {"Zaun": zaun, "Zaun2": zaun, "Zaun3": zaun}, "Startdorf unverändert")
	var report := _mode.save()
	check(report["ok"] and report["saved"] == 1, "nur die Wolfswiese gespeichert")
	check_equal(_mode.get_asset_usage().zones_of(zaun).keys(), [_zone_path("dorf.tscn")], "Zaun nur noch im Startdorf")
	_teardown()


# --- Panel ----------------------------------------------------------------------------------

func test_panel_austauschen() -> void:
	_setup("panel")
	var zaun := _asset("zaeune/zaun.tscn")
	var puppe := _asset("puppen/puppe.tscn")
	_mode.select_tool(&"assets")
	var tool := _mode.get_active_tool() as BuildAssetTool
	var panel := tool.get_panel()
	panel.set_view(BuildAssetPanel.VIEW_LIST)
	panel.choose_asset(zaun)
	check(not panel.get_replace_targets().has(zaun), "Quelle nicht als Ziel wählbar")
	check_equal(panel.get_replace_targets().size(), panel.get_listed_assets().size() - 1, "alle anderen Assets")
	check_equal(panel.get_replace_error_text(), AssetReplace.NO_TARGET, "erst Ziel wählen")
	check(panel.get_replace_button().disabled, "Austauschen aus")
	check(panel.get_replace_hint_text().contains("Höhe danach prüfen"), "Hinweis zur Höhe")
	check(panel.is_replace_all(), "Start: alle Gebiete")
	panel.set_replace_target(puppe)
	check_equal(panel.get_replace_preview_text(), "6 Exemplare in 2 Gebieten werden ersetzt.", "Vorschau")
	check_equal(panel.get_replace_error_text(), "", "kein Grund")
	check(not panel.get_replace_button().disabled, "Austauschen frei")
	# Ein Gebiet: Auswahl der Gebiete mit der Quelle.
	panel.set_replace_all(false)
	check_equal(panel.get_replace_zones(), PackedStringArray([_zone_path("dorf.tscn"), _zone_path("wiese.tscn")]),
			"Gebiete mit Zäunen")
	panel.set_replace_zone(_zone_path("wiese.tscn"))
	check_equal(panel.get_replace_preview_text(), "2 Exemplare in 1 Gebiet werden ersetzt.", "Vorschau ein Gebiet")
	panel.set_replace_all(true)
	# Hindernis: Gründe statt Vorschau, Button aus.
	var wiese := _zone_path("wiese.tscn")
	var text := FileAccess.get_file_as_string(wiese)
	_write(wiese, text.replace("[node name=\"Zaun\" parent=\"Props\"", "[node name=\"Zaun\" parent=\"Props\" groups=[\"wache\"]"))
	_mode.rebuild_asset_usage()
	panel.update_detail()
	check(panel.get_replace_error_text().contains("Wolfswiese: Props/Zaun – Zusatzangaben im Knotenkopf (groups)"),
			"Grund mit Fundstelle: %s" % panel.get_replace_error_text())
	check_equal(panel.get_replace_preview_text(), "", "keine Vorschau")
	check(panel.get_replace_button().disabled, "Austauschen aus")
	_write(wiese, text)
	_mode.rebuild_asset_usage()
	panel.update_detail()
	# Austauschen per Button (ohne Rückfrage).
	panel.get_replace_button().pressed.emit()
	check_equal(_children("dorf.tscn", "Props").values().count(puppe), 3, "ausgetauscht")
	check_equal(panel.get_replace_error_text(), AssetReplace.SAVE_FIRST, "danach gesperrt bis zum Speichern")
	check(panel.get_replace_button().disabled, "Austauschen aus")
	check_equal(panel.get_unsaved_usage_text(), "Ungespeichert: +0 / −6", "Zaun: 6 ungespeichert entfernt")
	_mode.undo()
	check_equal(panel.get_replace_preview_text(), "6 Exemplare in 2 Gebieten werden ersetzt.", "Rückgängig: wieder frei")
	panel.get_replace_button().pressed.emit()
	_mode.save()
	check_equal(panel.get_usage_text(), BuildAssetPanel.NOT_USED, "nach dem Speichern: Zaun nirgends gesetzt")
	check_equal(panel.get_replace_error_text(), AssetReplace.NOT_USED, "nichts mehr zu ersetzen")
	panel.choose_asset(puppe)
	check_equal(panel.get_usage_text(), "Startdorf: 4\nWolfswiese: 3", "Puppe je Gebiet")
	_teardown()
