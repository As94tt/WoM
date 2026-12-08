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
