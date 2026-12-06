extends TestSuite
## Text-Patcher der Gebiets-Szenen (#132, W1c): echte Ausschnitte der
## Gebiets-Szenen in transform- und position-Form, Instanzen, eine Fassung
## „vom Editor gespeichert“ (uid=, unique_id=, position statt Einheitsmatrix,
## CRLF), veraltete Datei, Rundung, Fehlerfälle. Dazu alle 8 echten
## Gebiets-Szenen: unverändert durchlaufen und jeden auswählbaren Knoten
## verschieben und drehen. Die echten Dateien werden nur gelesen.

const ZONE_DIR := "res://scenes/world/zones"

## Ausschnitt aus dorf.tscn (Handpflege: transform auch bei Einheitsmatrix,
## position bei Pfosten, Matrix mit 3 Nachkommastellen).
const DORF := """[gd_scene format=3]

[ext_resource type="PackedScene" path="res://scenes/world/props/house.tscn" id="2_house"]
[ext_resource type="PackedScene" path="res://scenes/world/props/placeholder_post.tscn" id="5_placeholder_post"]
[ext_resource type="Resource" path="res://data/world/placeholders/npc.tres" id="6_npc"]
[ext_resource type="Script" path="res://scripts/world/world_zone.gd" id="9_world_zone"]

[sub_resource type="BoxShape3D" id="BoxShape_bounds"]
size = Vector3(200, 80, 170)

[node name="Startdorf" type="Node3D"]
script = ExtResource("9_world_zone")
flat_ground = true

[node name="Bounds" type="Area3D" parent="."]
collision_layer = 0

[node name="Shape" type="CollisionShape3D" parent="Bounds"]
position = Vector3(0, 20, 0)
shape = SubResource("BoxShape_bounds")

[node name="Buildings" type="Node3D" parent="."]

[node name="Points" type="Node3D" parent="."]

[node name="Placeholders" type="Node3D" parent="."]

[node name="Npcs" type="Node3D" parent="."]

[node name="House" parent="Buildings" instance=ExtResource("2_house")]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -55, 0, -40)

[node name="House3" parent="Buildings" instance=ExtResource("2_house")]
transform = Transform3D(0, 0, -1, 0, 1, 0, 1, 0, 0, -60, 0, 17)

[node name="Teleport" type="Marker3D" parent="Points"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, -5)
metadata/_edit_group_ = true

[node name="Dorfbewohnerin" type="Marker3D" parent="Npcs"]
transform = Transform3D(0.33, 0, 0.944, 0, 1, 0, -0.944, 0, 0.33, 20, 0, 7)

[node name="Npc3" parent="Placeholders" instance=ExtResource("5_placeholder_post")]
position = Vector3(-10, 0.5, -55)
config = ExtResource("6_npc")
label = "NPC"

[node name="Teleport" type="Marker3D" parent="Placeholders"]
position = Vector3(3, 0, 4)
"""

## Dieselbe Szene, wie der Godot-Editor sie speichert: uid= im Kopf und an
## den ext_resources, unique_id= an den Knoten (andere Reihenfolge der
## Attribute), position statt Einheits-transform, Gleitkomma-Rauschen.
const DORF_EDITOR := """[gd_scene format=3 uid="uid://c8k2v5xq1abcd"]

[ext_resource type="PackedScene" uid="uid://b3x4hous3abc" path="res://scenes/world/props/house.tscn" id="2_house"]
[ext_resource type="Script" uid="uid://dz0nescr1pt0" path="res://scripts/world/world_zone.gd" id="9_world_zone"]

[node name="Startdorf" type="Node3D" unique_id=1904387522]
script = ExtResource("9_world_zone")

[node name="Buildings" type="Node3D" parent="." unique_id=11]

[node name="House" parent="Buildings" unique_id=12 instance=ExtResource("2_house")]
position = Vector3(-55, 0, -40)

[node name="House3" parent="Buildings" unique_id=13 instance=ExtResource("2_house")]
transform = Transform3D(-4.371139e-08, 0, -1, 0, 1, 0, 1, 0, -4.371139e-08, -60, 0, 17)

[node name="Marker" type="Marker3D" parent="Buildings" unique_id=14]
"""


func _value(x: float, z: float, yaw_deg: float) -> Dictionary:
	return BuildChanges.make_value(x, z, deg_to_rad(yaw_deg))


func _change(node_path: String, base: Dictionary, value: Dictionary) -> Dictionary:
	return {"node_path": node_path, "base": base, "value": value}


## Zeilen, in denen sich zwei Texte unterscheiden (gleiche Zeilenzahl).
func _diff_lines(a: String, b: String) -> PackedInt32Array:
	var la := a.split("\n")
	var lb := b.split("\n")
	var result := PackedInt32Array()
	for i in mini(la.size(), lb.size()):
		if la[i] != lb[i]:
			result.append(i)
	return result


func _line_of(text: String, needle: String) -> int:
	var lines := text.split("\n")
	for i in lines.size():
		if lines[i].contains(needle):
			return i
	return -1


func test_zahlen_runden() -> void:
	check_equal(SceneTextPatcher.format_number(-8.0, 2), "-8", "ganze Zahl ohne Nachkommastellen")
	check_equal(SceneTextPatcher.format_number(-15.5, 2), "-15.5", "keine überflüssige Null")
	check_equal(SceneTextPatcher.format_number(12.3456, 2), "12.35", "Position auf 2 Stellen")
	check_equal(SceneTextPatcher.format_number(0.96592583, 4), "0.9659", "Matrix auf 4 Stellen")
	check_equal(SceneTextPatcher.format_number(-0.004, 2), "0", "kein „-0“")
	check_equal(SceneTextPatcher.format_number(-4.371139e-08, 4), "0", "Gleitkomma-Rauschen wird 0")
	check_equal(SceneTextPatcher.format_number(0.0, 2), "0", "Null")
	check_equal(SceneTextPatcher.format_number(41.999999, 2), "42", "fast ganze Zahl")
	check_equal(SceneTextPatcher.format_number(-0.25, 2), "-0.25", "negative Kommazahl")
	check_equal(SceneTextPatcher.format_number(160.0, 2), "160", "keine Null-Kürzung vor dem Komma")


func test_kopfzeile_lesen() -> void:
	var a := SceneTextPatcher.header_attributes('[node name="House" parent="Buildings" instance=ExtResource("2_house")]')
	check_equal(a.get("name"), "House", "name")
	check_equal(a.get("parent"), "Buildings", "parent")
	check_equal(a.get("instance"), 'ExtResource("2_house")', "instance")
	var b := SceneTextPatcher.header_attributes('[node name="House" parent="Buildings" unique_id=12 instance=ExtResource("2_house")]')
	check_equal(b.get("unique_id"), "12", "unique_id (Editor-Fassung)")
	check_equal(b.get("parent"), "Buildings", "parent mit unique_id")
	var c := SceneTextPatcher.header_attributes('[node parent="Points" type="Marker3D" name="Tor Ost" groups=["a b", "c"]]')
	check_equal(c.get("name"), "Tor Ost", "Name mit Leerzeichen, andere Reihenfolge")
	check_equal(c.get("parent"), "Points", "parent vor name")
	check_equal(c.get("groups"), '["a b", "c"]', "Gruppen mit Leerzeichen")
	var d := SceneTextPatcher.header_attributes('[node name="Sag \\"Hallo\\"" type="Node3D" parent="."]')
	check_equal(d.get("name"), 'Sag "Hallo"', "entschlüsselte Anführungszeichen")


func test_block_finden() -> void:
	var lines := DORF.split("\n")
	var block := SceneTextPatcher.find_block(lines, "Points/Teleport")
	check(not block.is_empty(), "Points/Teleport gefunden")
	check_equal(block.get("kind"), "transform", "Points/Teleport hat transform")
	check(String(lines[block["property_line"]]).contains("0, 0, -5"), "richtige Zeile")
	var other := SceneTextPatcher.find_block(lines, "Placeholders/Teleport")
	check_equal(other.get("kind"), "position", "gleicher Name unter anderem Elternknoten")
	check(String(lines[other["property_line"]]).contains("3, 0, 4"), "Zeile des anderen Teleport")
	check(SceneTextPatcher.find_block(lines, "Points/Gibtsnicht").is_empty(), "fehlender Knoten: {}")
	check(SceneTextPatcher.find_block(lines, "Bounds/Shape").get("kind") == "position", "auch tiefere Pfade")
	var root_child := SceneTextPatcher.find_block(lines, "Buildings")
	check_equal(root_child.get("property_line"), -1, "Sammelknoten ohne Zeile")


func test_unveraendert_durchlaufen() -> void:
	var result := SceneTextPatcher.patch(DORF, [])
	check(result["ok"], "ohne Änderungen ok")
	check_equal(result["text"], DORF, "ohne Änderungen identisch")
	var crlf := DORF.replace("\n", "\r\n")
	check_equal(SceneTextPatcher.patch(crlf, [])["text"], crlf, "CRLF identisch")


func test_transform_verschieben() -> void:
	var base := _value(-55, -40, 0)
	var result := SceneTextPatcher.patch(DORF, [_change("Buildings/House", base, _value(-53.5, -40, 0))])
	check(result["ok"], "verschieben ok: %s" % result["error"])
	var text: String = result["text"]
	var line := _line_of(DORF, "-55, 0, -40")
	check_equal(_diff_lines(DORF, text), PackedInt32Array([line]), "nur die eine Zeile")
	check_equal(text.split("\n")[line], "transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -53.5, 0, -40)",
			"transform bleibt transform, nur X ändert sich")
	check_equal(result["changed_lines"], PackedInt32Array([line]), "geänderte Zeile gemeldet")
	check_equal(SceneTextPatcher.verify_lines(DORF, text, result["changed_lines"], result["inserted_lines"]), "",
			"Zeilenprüfung ok")


func test_transform_drehen() -> void:
	var base := _value(-55, -40, 0)
	var result := SceneTextPatcher.patch(DORF, [_change("Buildings/House", base, _value(-55, -40, -15))])
	check(result["ok"], "drehen ok")
	var line := _line_of(DORF, "-55, 0, -40")
	check_equal(String(result["text"]).split("\n")[line],
			"transform = Transform3D(0.9659, 0, -0.2588, 0, 1, 0, 0.2588, 0, 0.9659, -55, 0, -40)",
			"15° nach rechts: Matrix mit 4 Stellen, Position als Text unverändert")
	# Drehen der 3-Stellen-Matrix (71°) um weitere 15°: Skalierung bleibt.
	var npc_line := SceneTextPatcher.find_block(DORF.split("\n"), "Npcs/Dorfbewohnerin")
	var parsed := SceneTextPatcher.read_block_value(DORF.split("\n"), npc_line)
	var yaw: float = parsed["value"]["yaw"]
	check_near(rad_to_deg(yaw), 70.73, 0.05, "Handmatrix 0.33/0.944 = 71°")
	var npc_base := BuildChanges.make_value(20, 7, yaw)
	var turned := SceneTextPatcher.patch(DORF, [_change("Npcs/Dorfbewohnerin", npc_base,
			BuildChanges.make_value(20, 7, yaw + deg_to_rad(15)))])
	var new_line := String(turned["text"]).split("\n")[npc_line["property_line"]]
	var t: Transform3D = str_to_var(new_line.trim_prefix("transform = "))
	check_near(rad_to_deg(BuildSelection.yaw_of(t.basis)), 85.73, 0.05, "um 15° weitergedreht")
	var old_t: Transform3D = parsed["transform"]
	check_near(t.basis.x.length(), old_t.basis.x.length(), 0.0002, "Skalierung bleibt")
	check(new_line.ends_with(", 20, 0, 7)"), "Position als Text unverändert")
	for number in SceneTextPatcher._numbers_of(new_line.trim_prefix("transform = ")):
		var decimals := number.get_slice(".", 1).length() if number.contains(".") else 0
		check(decimals <= 4, "höchstens 4 Nachkommastellen (%s)" % number)


func test_position_verschieben_und_drehen() -> void:
	var base := _value(-10, -55, 0)
	var moved := SceneTextPatcher.patch(DORF, [_change("Placeholders/Npc3", base, _value(-8.25, -54.996, 0))])
	var line := _line_of(DORF, "Vector3(-10, 0.5, -55)")
	check_equal(String(moved["text"]).split("\n")[line], "position = Vector3(-8.25, 0.5, -55)",
			"position bleibt position, Höhe bleibt als Text, Z gerundet gleich")
	check_equal(_diff_lines(DORF, moved["text"]), PackedInt32Array([line]), "nur die eine Zeile")
	var turned := SceneTextPatcher.patch(DORF, [_change("Placeholders/Npc3", base, _value(-10, -55, 90))])
	check_equal(String(turned["text"]).split("\n")[line],
			"transform = Transform3D(0, 0, 1, 0, 1, 0, -1, 0, 0, -10, 0.5, -55)",
			"gedreht wird position an derselben Stelle zu transform, ohne „-0“")
	check_equal(_diff_lines(DORF, turned["text"]), PackedInt32Array([line]), "Zeilenzahl gleich, nur diese Zeile")
	var expected: Dictionary = turned["expected"]["Placeholders/Npc3"]
	check_near(float(expected["yaw"]), PI / 2, 0.0001, "Soll-Drehung")


func test_instanz_und_mehrere_knoten() -> void:
	var result := SceneTextPatcher.patch(DORF, [
		_change("Buildings/House3", _value(-60, 17, -90), _value(-61, 18.5, -90)),
		_change("Points/Teleport", _value(0, -5, 0), _value(0.5, -5, 0)),
	])
	check(result["ok"], "zwei Knoten ok")
	var lines := String(result["text"]).split("\n")
	check_equal(_diff_lines(DORF, result["text"]).size(), 2, "genau zwei Zeilen")
	check_equal(lines[_line_of(DORF, "-60, 0, 17")], "transform = Transform3D(0, 0, -1, 0, 1, 0, 1, 0, 0, -61, 0, 18.5)",
			"Instanz: Matrix bleibt als Text")
	check_equal(lines[_line_of(DORF, "0, 0, -5")], "transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0.5, 0, -5)",
			"Punkt verschoben")
	check(String(result["text"]).contains('[node name="House3" parent="Buildings" instance=ExtResource("2_house")]'),
			"Instanz-Kopfzeile unverändert")
	check(String(result["text"]).contains("metadata/_edit_group_ = true"), "weitere Eigenschaften unverändert")


func test_fehlende_zeile_wird_eingefuegt() -> void:
	var lines := DORF_EDITOR.split("\n")
	var header := _line_of(DORF_EDITOR, 'name="Marker"')
	var result := SceneTextPatcher.patch(DORF_EDITOR, [_change("Buildings/Marker", _value(0, 0, 0), _value(2.5, -1, 0))])
	check(result["ok"], "Einfügen ok")
	var out := String(result["text"]).split("\n")
	check_equal(out.size(), lines.size() + 1, "eine Zeile mehr")
	check_equal(out[header + 1], "position = Vector3(2.5, 0, -1)", "direkt unter der Kopfzeile")
	check_equal(result["inserted_lines"], PackedInt32Array([header + 1]), "Einfügung gemeldet")
	check_equal(SceneTextPatcher.verify_lines(DORF_EDITOR, result["text"], result["changed_lines"],
			result["inserted_lines"]), "", "Zeilenprüfung mit Einfügung ok")
	var turned := SceneTextPatcher.patch(DORF_EDITOR, [_change("Buildings/Marker", _value(0, 0, 0), _value(0, 0, 180))])
	check_equal(String(turned["text"]).split("\n")[header + 1],
			"transform = Transform3D(-1, 0, 0, 0, 1, 0, 0, 0, -1, 0, 0, 0)", "gedreht ohne Zeile: transform")


func test_editor_fassung() -> void:
	check_equal(SceneTextPatcher.patch(DORF_EDITOR, [])["text"], DORF_EDITOR, "unverändert identisch")
	var house_line := _line_of(DORF_EDITOR, "Vector3(-55, 0, -40)")
	var moved := SceneTextPatcher.patch(DORF_EDITOR, [_change("Buildings/House", _value(-55, -40, 0), _value(-50, -40, 0))])
	check(moved["ok"], "Editor-Fassung: Knoten mit unique_id gefunden")
	check_equal(String(moved["text"]).split("\n")[house_line], "position = Vector3(-50, 0, -40)",
			"position-Form der Editor-Fassung bleibt")
	check(String(moved["text"]).begins_with('[gd_scene format=3 uid="uid://c8k2v5xq1abcd"]'), "uid im Kopf bleibt")
	check_equal(_diff_lines(DORF_EDITOR, moved["text"]).size(), 1, "nur eine Zeile")
	# Rauschen in der Matrix: beim Verschieben bleibt es als Text stehen.
	var noisy_line := _line_of(DORF_EDITOR, "-60, 0, 17")
	var base: Dictionary = SceneTextPatcher.read_block_value(DORF_EDITOR.split("\n"),
			SceneTextPatcher.find_block(DORF_EDITOR.split("\n"), "Buildings/House3"))["value"]
	var noisy := SceneTextPatcher.patch(DORF_EDITOR, [_change("Buildings/House3", base,
			BuildChanges.make_value(-60, 20, base["yaw"]))])
	check_equal(String(noisy["text"]).split("\n")[noisy_line],
			"transform = Transform3D(-4.371139e-08, 0, -1, 0, 1, 0, 1, 0, -4.371139e-08, -60, 0, 20)",
			"Matrix-Text bleibt beim Verschieben")
	# CRLF: Zeilenenden bleiben, auch in der geänderten Zeile.
	var crlf := DORF_EDITOR.replace("\n", "\r\n")
	var crlf_moved := SceneTextPatcher.patch(crlf, [_change("Buildings/House", _value(-55, -40, 0), _value(-50, -40, 0))])
	check_equal(crlf_moved["text"], String(moved["text"]).replace("\n", "\r\n"), "CRLF bleibt CRLF")
	var crlf_insert := SceneTextPatcher.patch(crlf, [_change("Buildings/Marker", _value(0, 0, 0), _value(1, 1, 0))])
	check(String(crlf_insert["text"]).contains('unique_id=14]\r\nposition = Vector3(1, 0, 1)\r\n'),
			"eingefügte Zeile mit CRLF")


func test_veraltete_datei() -> void:
	# Basiswert passt nicht zur Datei (z. B. Git-Wechsel seit dem Start).
	var result := SceneTextPatcher.patch(DORF, [_change("Buildings/House", _value(-50, -40, 0), _value(-48, -40, 0))])
	check(not result["ok"], "abweichender Basiswert: nicht gepatcht")
	check(result["stale"], "als veraltet gemeldet")
	check(String(result["error"]).contains("seit dem Start geändert"), "Grund im Text")
	check_equal(result["text"], DORF, "Text unverändert")
	var turned := SceneTextPatcher.patch(DORF, [_change("Buildings/House", _value(-55, -40, 10), _value(-55, -40, 25))])
	check(turned["stale"], "abweichende Drehung: veraltet")
	# Innerhalb der Toleranz (Handwerte mit 3 Stellen, ungerundeter Basiswert).
	var near := SceneTextPatcher.patch(DORF, [_change("Buildings/House", _value(-55.004, -39.996, 0.3), _value(-53, -40, 0.3))])
	check(near["ok"], "Abweichung unter 0,01: ok")
	check_equal(String(near["text"]).split("\n")[_line_of(DORF, "-55, 0, -40")],
			"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -53, 0, -40)",
			"Drehung unverändert (gleicher Basis- und Ist-Wert): Matrix bleibt Text")
	# Ein Konflikt in einem Gebiet verhindert das ganze Gebiet.
	var mixed := SceneTextPatcher.patch(DORF, [
		_change("Points/Teleport", _value(0, -5, 0), _value(1, -5, 0)),
		_change("Buildings/House", _value(-50, -40, 0), _value(-48, -40, 0)),
	])
	check(not mixed["ok"] and mixed["text"] == DORF, "ein Konflikt: ganzes Gebiet unverändert")


func test_fehlerfaelle() -> void:
	var missing := SceneTextPatcher.patch(DORF, [_change("Buildings/Gibtsnicht", _value(0, 0, 0), _value(1, 0, 0))])
	check(not missing["ok"] and String(missing["error"]).contains("nicht gefunden"), "fehlender Knoten")
	var broken := DORF.replace("Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -55, 0, -40)", "Transform3D(1, 0, 0, -55, 0, -40)")
	var short := SceneTextPatcher.patch(broken, [_change("Buildings/House", _value(-55, -40, 0), _value(-50, -40, 0))])
	check(not short["ok"] and String(short["error"]).contains("Zahlen"), "kaputte Zeile: Fehler")
	var twice := SceneTextPatcher.patch(DORF, [
		_change("Points/Teleport", _value(0, -5, 0), _value(1, -5, 0)),
		_change("Points/Teleport", _value(0, -5, 0), _value(2, -5, 0)),
	])
	check(not twice["ok"], "derselbe Knoten doppelt: Fehler")
	var not_a_number := DORF.replace("Vector3(-10, 0.5, -55)", "Vector3(-10, abc, -55)")
	var nan := SceneTextPatcher.patch(not_a_number, [_change("Placeholders/Npc3", _value(-10, -55, 0), _value(-9, -55, 0))])
	check(not nan["ok"] and String(nan["error"]).contains("keine Zahl"), "keine Zahl: Fehler")
	# Zeilenprüfung erkennt fremde Änderungen.
	var tampered := DORF.replace("flat_ground = true", "flat_ground = false")
	check(SceneTextPatcher.verify_lines(DORF, tampered, PackedInt32Array(), PackedInt32Array()) != "",
			"Zeilenprüfung: fremde Änderung erkannt")
	check(SceneTextPatcher.verify_lines(DORF, DORF + "\n", PackedInt32Array(), PackedInt32Array()) != "",
			"Zeilenprüfung: andere Zeilenzahl erkannt")


func test_echte_gebietsszenen() -> void:
	var files := DirAccess.get_files_at(ZONE_DIR)
	var scenes := 0
	var nodes := 0
	for file in files:
		if not file.ends_with(".tscn"):
			continue
		scenes += 1
		var path := ZONE_DIR.path_join(file)
		var text := FileAccess.get_file_as_string(path)
		check(text != "", "%s lesbar" % file)
		check_equal(SceneTextPatcher.patch(text, [])["text"], text, "%s: unverändert identisch" % file)
		var lines := text.split("\n")
		for node_path in SceneTextPatcher.selectable_paths(text):
			nodes += 1
			var block := SceneTextPatcher.find_block(lines, node_path)
			check(block.get("property_line", -1) >= 0, "%s %s hat eine position-/transform-Zeile" % [file, node_path])
			var parsed := SceneTextPatcher.read_block_value(lines, block)
			check(parsed["ok"], "%s %s lesbar" % [file, node_path])
			if not parsed["ok"]:
				continue
			var base: Dictionary = parsed["value"]
			var line_index: int = block["property_line"]
			var old_line := String(lines[line_index])
			# Verschieben: nur diese Zeile, Form gleich, nur X/Z anders.
			var moved_value := BuildChanges.make_value(float(base["x"]) + 1.25, float(base["z"]) - 0.5, base["yaw"])
			var moved := SceneTextPatcher.patch(text, [_change(node_path, base, moved_value)])
			check(moved["ok"], "%s %s verschieben" % [file, node_path])
			check_equal(_diff_lines(text, moved["text"]), PackedInt32Array([line_index]),
					"%s %s: nur die eigene Zeile" % [file, node_path])
			var new_line := String(moved["text"]).split("\n")[line_index]
			check(new_line.get_slice("(", 0) == old_line.get_slice("(", 0), "%s %s: Form bleibt" % [file, node_path])
			var old_tokens := SceneTextPatcher._numbers_of(old_line)
			var new_tokens := SceneTextPatcher._numbers_of(new_line)
			var ix := 0 if parsed["kind"] == "position" else 9
			for k in old_tokens.size():
				if k != ix and k != ix + 2:
					check_equal(new_tokens[k], old_tokens[k], "%s %s: Zahl %d bleibt als Text" % [file, node_path, k])
			var reread := SceneTextPatcher.parse_property_line(new_line, parsed["kind"])
			check_near(float(reread["value"]["x"]), float(moved_value["x"]), 0.005, "%s %s: X" % [file, node_path])
			check_near(float(reread["value"]["z"]), float(moved_value["z"]), 0.005, "%s %s: Z" % [file, node_path])
			# Drehen: nur diese Zeile, Drehung stimmt, Position bleibt.
			var turned_value := BuildChanges.make_value(base["x"], base["z"], float(base["yaw"]) - deg_to_rad(15))
			var turned := SceneTextPatcher.patch(text, [_change(node_path, base, turned_value)])
			check_equal(_diff_lines(text, turned["text"]), PackedInt32Array([line_index]),
					"%s %s: Drehen nur die eigene Zeile" % [file, node_path])
			var turned_line := String(turned["text"]).split("\n")[line_index]
			var t := SceneTextPatcher.parse_property_line(turned_line, "transform")
			check(t["ok"], "%s %s: gedreht als transform lesbar" % [file, node_path])
			if t["ok"]:
				check_near(angle_difference(float(t["value"]["yaw"]), float(turned_value["yaw"])), 0.0, 0.001,
						"%s %s: Drehung" % [file, node_path])
				check_near(float(t["value"]["x"]), float(base["x"]), 0.0001, "%s %s: X bleibt" % [file, node_path])
	check_equal(scenes, 8, "alle 8 Gebiets-Szenen geprüft")
	check(nodes >= 60, "genug auswählbare Knoten geprüft (%d)" % nodes)
