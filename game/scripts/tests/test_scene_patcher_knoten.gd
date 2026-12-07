extends TestSuite
## Text-Patcher, Teil W2a (#106): neue Instanzen einfügen (mit und ohne
## Sammelknoten Props, vorhandene oder neue ext_resource), Knoten entfernen
## (samt Unterknoten, unbenutzter ext_resource, am Dateiende), Konflikte
## ([connection], veraltete Datei, doppelter Name), load_steps, eine Fassung
## „vom Editor gespeichert“ (uid=, unique_id=, CRLF) und alle echten
## Gebiets-Szenen (nur gelesen, Ergebnis lädt als Szene).

const ZONE_DIR := "res://scenes/world/zones"
const TENT := "res://scenes/world/props/tent.tscn"
const TREE := "res://scenes/world/props/big_tree.tscn"
const HOUSE := "res://scenes/world/props/house.tscn"
const CHECK_DIR := "user://test_patcher_knoten"

## Ausschnitt aus wolfswiese.tscn (ohne Props, BigTree einzige Instanz von
## big_tree.tscn, letzter Block am Dateiende).
const MEADOW := """[gd_scene format=3]

[ext_resource type="PackedScene" path="res://scenes/world/props/big_tree.tscn" id="1_big_tree"]
[ext_resource type="Script" path="res://scripts/world/terrain_hill.gd" id="2_terrain_hill"]
[ext_resource type="Script" path="res://scripts/world/world_zone.gd" id="6_world_zone"]

[node name="Wolfswiese" type="Node3D"]
script = ExtResource("6_world_zone")

[node name="Buildings" type="Node3D" parent="."]

[node name="Hills" type="Node3D" parent="."]

[node name="BigTree" parent="Buildings" instance=ExtResource("1_big_tree")]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 10, 0, -15)

[node name="Hill" type="Marker3D" parent="Hills"]
position = Vector3(-70, 0, 25)
script = ExtResource("2_terrain_hill")
height = 5
"""

## Wie der Godot-Editor speichert: load_steps, uid=, unique_id=, Props mit
## einem Kind, Kinder einer Instanz (editable), CRLF kommt im Test dazu.
const EDITOR := """[gd_scene load_steps=4 format=3 uid="uid://c8k2v5xq1abcd"]

[ext_resource type="Script" uid="uid://dz0nescr1pt0" path="res://scripts/world/world_zone.gd" id="1_ab3cd"]
[ext_resource type="PackedScene" uid="uid://b3x4hous3abc" path="res://scenes/world/props/house.tscn" id="2_x8k1p"]
[ext_resource type="PackedScene" uid="uid://b3x4tent3abc" path="res://scenes/world/props/tent.tscn" id="3_q0w2e"]

[node name="Startdorf" type="Node3D" unique_id=1904387522]
script = ExtResource("1_ab3cd")

[node name="Buildings" type="Node3D" parent="." unique_id=11]

[node name="House" parent="Buildings" unique_id=12 instance=ExtResource("2_x8k1p")]
position = Vector3(-55, 0, -40)

[node name="Props" type="Node3D" parent="." unique_id=20]

[node name="Tent" parent="Props" unique_id=21 instance=ExtResource("3_q0w2e")]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 5, 0.5, 6)

[node name="Marker" type="Marker3D" parent="Props/Tent" unique_id=22]
position = Vector3(0, 2, 0)

[node name="Points" type="Node3D" parent="." unique_id=30]

[connection signal="tree_entered" from="Points" to="." method="queue_redraw"]
"""


func before_all() -> void:
	_remove_dir(CHECK_DIR)
	DirAccess.make_dir_recursive_absolute(CHECK_DIR)


func after_all() -> void:
	_remove_dir(CHECK_DIR)


func _remove_dir(path: String) -> void:
	if not path.begins_with("user://test_") or not DirAccess.dir_exists_absolute(path):
		return
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)


func _t(x: float, y: float, z: float, yaw_deg := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)), Vector3(x, y, z))


func _verify(old_text: String, result: Dictionary) -> String:
	return SceneTextPatcher.verify_lines(old_text, result["text"], result["changed_lines"],
			result["inserted_lines"], result["removed_lines"])


## Text als Szene laden (Kopie unter user://): PackedScene oder null.
func _load(text: String, file_name: String) -> PackedScene:
	var path := CHECK_DIR.path_join(file_name)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	var scene := ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	DirAccess.remove_absolute(path)
	return scene


func test_einfuegen_mit_neuem_sammelknoten() -> void:
	var result := SceneTextPatcher.patch(MEADOW, [], [
			{"node_path": "Props/Tent", "scene": TENT, "transform": _t(12.346, 1.2, -3, 15)},
			{"node_path": "Props/Tent2", "scene": TENT, "transform": _t(20, 0, -3)}])
	check(result["ok"], "eingefügt: %s" % result["error"])
	check_equal(_verify(MEADOW, result), "", "Zeilenprüfung")
	var expected := MEADOW.replace("""id="6_world_zone"]
""", """id="6_world_zone"]
[ext_resource type="PackedScene" path="res://scenes/world/props/tent.tscn" id="7_tent"]
""") + """
[node name="Props" type="Node3D" parent="."]

[node name="Tent" parent="Props" instance=ExtResource("7_tent")]
transform = Transform3D(0.9659, 0, 0.2588, 0, 1, 0, -0.2588, 0, 0.9659, 12.35, 1.2, -3)

[node name="Tent2" parent="Props" instance=ExtResource("7_tent")]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 20, 0, -3)
"""
	check_equal(result["text"], expected, "neuer Sammelknoten am Ende, eine ext_resource für beide")
	check_equal(result["node_delta"], 3, "drei Knoten mehr (Props und zwei Zelte)")
	check_near(float(result["expected"]["Props/Tent"]["x"]), 12.35, 0.0001, "Soll-Wert gerundet")
	check_near(float(result["expected"]["Props/Tent"]["yaw"]), deg_to_rad(15), 0.001, "Soll-Drehung")
	var scene := _load(result["text"], "einfuegen.tscn")
	check(scene != null and scene.can_instantiate(), "lädt als Szene")
	check_equal(BuildSaver.scene_state_instance(scene.get_state(), "Props/Tent2"), TENT, "Instanz von tent.tscn")


func test_einfuegen_vorhandene_szene_und_sammelknoten() -> void:
	var result := SceneTextPatcher.patch(MEADOW, [], [
			{"node_path": "Buildings/BigTree2", "scene": TREE, "transform": _t(30, 0, 5)}])
	check(result["ok"], "eingefügt: %s" % result["error"])
	check_equal(_verify(MEADOW, result), "", "Zeilenprüfung")
	check(not String(result["text"]).contains("2_big_tree"), "ext_resource wiederverwendet")
	check_equal(String(result["text"]).count("[ext_resource"), 3, "keine neue ext_resource")
	check(String(result["text"]).contains("""transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 10, 0, -15)

[node name="BigTree2" parent="Buildings" instance=ExtResource("1_big_tree")]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 30, 0, 5)

[node name="Hill" """), "hinter dem letzten Kind von Buildings")
	check_equal(result["node_delta"], 1, "ein Knoten mehr")
	check_equal((result["inserted_lines"] as PackedInt32Array).size(), 3, "genau drei neue Zeilen")
	# Sammelknoten ohne Kinder: direkt dahinter.
	var empty := SceneTextPatcher.patch(MEADOW, [], [
			{"node_path": "Hills/Neu", "scene": TENT, "transform": _t(1, 0, 1)}])
	check(String(empty["text"]).contains("""[node name="Hill" type="Marker3D" parent="Hills"]"""), "Hill bleibt")
	check_equal(_verify(MEADOW, empty), "", "Zeilenprüfung (Hills)")
	check(String(empty["text"]).ends_with("""height = 5

[node name="Neu" parent="Hills" instance=ExtResource("7_tent")]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 1, 0, 1)
"""), "am Dateiende hinter dem letzten Nachfahren, Zeilenende bleibt")


func test_entfernen_mit_ext_resource() -> void:
	var result := SceneTextPatcher.patch(MEADOW, [], [],
			[{"node_path": "Buildings/BigTree", "base": BuildChanges.make_value(10, -15, 0)}])
	check(result["ok"], "entfernt: %s" % result["error"])
	check_equal(_verify(MEADOW, result), "", "Zeilenprüfung")
	var expected := MEADOW.replace("""[ext_resource type="PackedScene" path="res://scenes/world/props/big_tree.tscn" id="1_big_tree"]
""", "").replace("""[node name="BigTree" parent="Buildings" instance=ExtResource("1_big_tree")]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 10, 0, -15)

""", "")
	check_equal(result["text"], expected, "Block, Leerzeile und unbenutzte ext_resource weg")
	check_equal(result["node_delta"], -1, "ein Knoten weniger")
	check_equal(result["removed_nodes"], PackedStringArray(["Buildings/BigTree"]), "entfernte Knoten")
	# Letzter Block am Dateiende: Zeilenende bleibt, keine doppelte Leerzeile.
	var last := SceneTextPatcher.patch(MEADOW, [], [], [{"node_path": "Hills/Hill"}])
	check(last["ok"], "letzter Block entfernt")
	check_equal(_verify(MEADOW, last), "", "Zeilenprüfung (Dateiende)")
	check(String(last["text"]).ends_with("1, 10, 0, -15)\n"), "Datei endet mit einem Zeilenende")
	check(not String(last["text"]).contains("2_terrain_hill"), "Skript-ext_resource ebenfalls weg")
	# Gelöscht und wieder eingefügt (anderer Name): ext_resource bleibt.
	var both := SceneTextPatcher.patch(MEADOW, [], [{"node_path": "Props/BigTree", "scene": TREE,
			"transform": _t(0, 0, 0)}], [{"node_path": "Buildings/BigTree"}])
	check(both["ok"], "löschen und einfügen: %s" % both["error"])
	check_equal(_verify(MEADOW, both), "", "Zeilenprüfung (beides)")
	check(String(both["text"]).contains("id=\"1_big_tree\"]"), "ext_resource bleibt, wenn wieder benutzt")
	check_equal(both["node_delta"], 1, "−1 + Props + Baum")


func test_entfernen_behaelt_benutzte_ext_resource() -> void:
	var text := MEADOW.replace("""[node name="Hills" """, """[node name="BigTree2" parent="Buildings" instance=ExtResource("1_big_tree")]
position = Vector3(1, 0, 1)

[node name="Hills" """)
	var result := SceneTextPatcher.patch(text, [], [], [{"node_path": "Buildings/BigTree"}])
	check(result["ok"], "entfernt")
	check(String(result["text"]).contains("id=\"1_big_tree\"]"), "ext_resource noch von BigTree2 benutzt")
	check_equal((result["removed_lines"] as PackedInt32Array).size(), 3, "nur der Block (3 Zeilen)")


func test_konflikte() -> void:
	var stale := SceneTextPatcher.patch(MEADOW, [], [],
			[{"node_path": "Buildings/BigTree", "base": BuildChanges.make_value(12, -15, 0)}])
	check(not stale["ok"] and stale["stale"], "veraltete Datei beim Löschen")
	check_equal(stale["text"], MEADOW, "Text unverändert")
	var missing := SceneTextPatcher.patch(MEADOW, [], [], [{"node_path": "Buildings/Gibtsnicht"}])
	check(not missing["ok"] and String(missing["error"]).contains("nicht gefunden"), "fehlender Knoten")
	var twice := SceneTextPatcher.patch(MEADOW, [], [{"node_path": "Buildings/BigTree", "scene": TREE,
			"transform": _t(0, 0, 0)}])
	check(not twice["ok"] and String(twice["error"]).contains("gibt es schon"), "Name schon vergeben")
	var deep := SceneTextPatcher.patch(MEADOW, [], [{"node_path": "Props/A/B", "scene": TENT}])
	check(not deep["ok"], "nur direkt unter einem Sammelknoten")
	var both := SceneTextPatcher.patch(MEADOW, [{"node_path": "Buildings/BigTree",
			"base": BuildChanges.make_value(10, -15, 0), "value": BuildChanges.make_value(11, -15, 0)}], [],
			[{"node_path": "Buildings/BigTree"}])
	check(not both["ok"], "verschoben und gelöscht zugleich: Fehler")
	var connected := SceneTextPatcher.patch(EDITOR, [], [], [{"node_path": "Points"}])
	check(not connected["ok"] and String(connected["error"]).contains("[connection"), "Verbindung verweist darauf")


func test_editor_fassung() -> void:
	for crlf in [false, true]:
		var text := EDITOR.replace("\n", "\r\n") if crlf else EDITOR
		var label := " (CRLF)" if crlf else ""
		var result := SceneTextPatcher.patch(text, [], [
				{"node_path": "Props/House", "scene": HOUSE, "transform": _t(1, 0, 2)},
				{"node_path": "Props/BigTree", "scene": TREE, "transform": _t(3, 0, 4)}],
				[{"node_path": "Props/Tent", "base": BuildChanges.make_value(5, 6, 0)}])
		check(result["ok"], "Editor-Fassung gepatcht%s: %s" % [label, result["error"]])
		check_equal(_verify(text, result), "", "Zeilenprüfung%s" % label)
		var out: String = result["text"]
		check(out.begins_with("[gd_scene load_steps=4 format=3 uid=\"uid://c8k2v5xq1abcd\"]"),
				"load_steps: +1 (big_tree) −1 (tent) = 4%s" % label)
		check(out.contains("id=\"4_big_tree\"]"), "neue Id mit laufender Nummer nach der höchsten%s" % label)
		check(out.contains("instance=ExtResource(\"2_x8k1p\")]" + ("\r" if crlf else "") + "\ntransform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 1, 0, 2)"),
				"vorhandene ext_resource (house) genutzt%s" % label)
		check(not out.contains("3_q0w2e"), "tent-ext_resource entfernt%s" % label)
		check(not out.contains("Marker"), "Unterknoten des gelöschten Zelts entfernt%s" % label)
		check(out.contains("unique_id=1904387522"), "unique_id bleibt%s" % label)
		check_equal(result["node_delta"], 0, "+2 −2 Knoten%s" % label)
		check(out.contains("[node name=\"BigTree\" parent=\"Props\" instance=ExtResource(\"4_big_tree\")]"),
				"Block mit neuer Id%s" % label)
		if crlf:
			check(not out.replace("\r\n", "").contains("\n"), "überall CRLF")
	# Neue Szene mit uid: bekommt uid=, wenn die Datei uid= schreibt.
	var uid := ResourceLoader.get_resource_uid(TREE)
	var result := SceneTextPatcher.patch(EDITOR, [], [{"node_path": "Props/Baum", "scene": TREE,
			"transform": _t(0, 0, 0)}])
	if uid != ResourceUID.INVALID_ID:
		check(String(result["text"]).contains("uid=\"%s\" path=\"%s\"" % [ResourceUID.id_to_text(uid), TREE]),
				"uid= wie in der Datei")
	else:
		check(String(result["text"]).contains("[ext_resource type=\"PackedScene\" path=\"%s\"" % TREE),
				"ohne bekannte uid nur path=")


func test_echte_gebietsszenen() -> void:
	var files := DirAccess.get_files_at(ZONE_DIR)
	check(files.size() >= 8, "mindestens 8 Gebiets-Szenen")
	for f in files:
		if not f.ends_with(".tscn"):
			continue
		var path := ZONE_DIR.path_join(f)
		var hash := FileAccess.get_md5(path)
		var text := FileAccess.get_file_as_string(path)
		var original := ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
		# Setzen: zwei Zelte in Props (Sammelknoten fehlt überall).
		var added := SceneTextPatcher.patch(text, [], [
				{"node_path": "Props/Tent", "scene": TENT, "transform": _t(1, 0, 2, 30)},
				{"node_path": "Props/Tent2", "scene": TENT, "transform": _t(4, 0, 2)}])
		check(added["ok"], "%s: setzen (%s)" % [f, added["error"]])
		check_equal(_verify(text, added), "", "%s: Zeilenprüfung setzen" % f)
		var scene := _load(added["text"], "echt_" + f)
		check(scene != null and scene.get_state().get_node_count() == original.get_state().get_node_count() + 3,
				"%s: lädt mit drei Knoten mehr" % f)
		# Löschen: jede Instanz unter Buildings.
		var removed: Array = []
		for node_path in SceneTextPatcher.selectable_paths(text):
			if node_path.begins_with("Buildings/"):
				removed.append({"node_path": node_path})
		if removed.is_empty():
			continue
		var gone := SceneTextPatcher.patch(text, [], [], removed)
		check(gone["ok"], "%s: löschen (%s)" % [f, gone["error"]])
		check_equal(_verify(text, gone), "", "%s: Zeilenprüfung löschen" % f)
		var scene2 := _load(gone["text"], "echt2_" + f)
		check(scene2 != null and scene2.get_state().get_node_count() == original.get_state().get_node_count() - removed.size(),
				"%s: lädt mit %d Knoten weniger" % [f, removed.size()])
		check(not String(gone["text"]).contains("\n\n\n"), "%s: keine doppelten Leerzeilen" % f)
		check_equal(FileAccess.get_md5(path), hash, "%s: echte Datei unverändert" % f)
