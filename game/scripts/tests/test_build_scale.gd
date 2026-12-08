extends TestSuite
## Weltenbauer W2b-1 (#136): Skalieren. Größenfaktor im Wert (make_value,
## values_equal, get_value/apply_value), Patcher (transform-, position- und
## fehlende Zeile, ungleichmäßige Skalierung, veraltete Datei, alle
## Szenen-Instanzen unter Buildings/Props der echten Gebiets-Szenen, nur
## gelesen), Setzen mit Faktor, Kopieren übernimmt ihn, Speichern und neu
## Laden auf einer Kopie der Vorlage vorlagen/wolfswiese.tscn unter user://.
## Die echten Gebiets-Szenen werden nur gelesen (Prüfsumme vorher/nachher).

const SOURCE := "res://scripts/tests/vorlagen/wolfswiese.tscn"
const ZONE_DIR := "res://scenes/world/zones"
const DIR := "user://test_bau_skalieren"
const ZAUN := "res://assets/welt/zaeune/zaun.tscn"
const EPS := 0.0005

## Ausschnitt einer Gebiets-Szene: Instanz mit transform (gedreht), mit
## position, ohne Zeile, ungleichmäßig skaliert.
const SCENE := """[gd_scene format=3]

[ext_resource type="PackedScene" path="res://scenes/world/props/house.tscn" id="2_house"]
[ext_resource type="Script" path="res://scripts/world/world_zone.gd" id="9_world_zone"]

[node name="Startdorf" type="Node3D"]
script = ExtResource("9_world_zone")

[node name="Buildings" type="Node3D" parent="."]

[node name="Props" type="Node3D" parent="."]

[node name="House" parent="Buildings" instance=ExtResource("2_house")]
transform = Transform3D(0, 0, -1, 0, 1, 0, 1, 0, 0, -60, 0, 17)

[node name="House2" parent="Buildings" instance=ExtResource("2_house")]
position = Vector3(-10, 0.5, -55)

[node name="House3" parent="Props" instance=ExtResource("2_house")]

[node name="House4" parent="Props" instance=ExtResource("2_house")]
transform = Transform3D(2, 0, 0, 0, 1, 0, 0, 0, 1, 5, 0, 5)
"""

var _real_hashes: Dictionary = {}
var _zone: WorldZone = null
var _mode: BuildMode = null
var _copy := ""


func before_all() -> void:
	for f in DirAccess.get_files_at(ZONE_DIR):
		if f.ends_with(".tscn"):
			_real_hashes[f] = FileAccess.get_md5(ZONE_DIR.path_join(f))
	_remove_dir(DIR)


func after_all() -> void:
	_remove_dir(DIR)
	_check_real_files_unchanged()


func _remove_dir(path: String) -> void:
	if not path.begins_with("user://test_") or not DirAccess.dir_exists_absolute(path):
		return
	for sub in DirAccess.get_directories_at(path):
		_remove_dir(path.path_join(sub))
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)


func _check_real_files_unchanged() -> void:
	for f: String in _real_hashes:
		check_equal(FileAccess.get_md5(ZONE_DIR.path_join(f)), _real_hashes[f], "echte Datei %s unverändert" % f)


## Kopie der Wolfswiese unter DIR/sub, als Gebiet im Baum, und ein
## Bau-Modus, der in die Kopie speichert (Schlüssel = Pfad der Kopie).
func _setup(sub: String) -> void:
	var dir := DIR.path_join(sub)
	_remove_dir(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	_copy = dir.path_join("wolfswiese.tscn")
	var f := FileAccess.open(_copy, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(SOURCE))
	f.close()
	var scene := ResourceLoader.load(_copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	_zone = scene.instantiate() as WorldZone
	_zone.scene_file_path = _copy
	tree.root.add_child(_zone)
	_mode = BuildMode.new()
	_mode.editor_check = func() -> bool: return true
	_mode.online_check = func() -> bool: return false
	_mode.saver.backup_dir = dir.path_join("sicherung")
	_mode.saver.check_dir = dir.path_join("pruefung")
	_mode.saver.editor_layout_path = dir.path_join("editor_layout.cfg")
	_mode.saver.refresh_cache = false
	tree.root.add_child(_mode)
	_mode.register_tool(BuildSelectTool.new())
	_mode.start()


func _teardown() -> void:
	if is_instance_valid(_mode):
		_mode.stop()
		_mode.free()
	if is_instance_valid(_zone):
		_zone.free()
	_mode = null
	_zone = null
	tree.paused = false


func _node(path: String) -> Node3D:
	return _zone.get_node_or_null(NodePath(path)) as Node3D


## Gebiets-XZ → Welt-XZ.
func _world(x: float, z: float) -> Vector2:
	var p := _zone.global_transform * Vector3(x, 0, z)
	return Vector2(p.x, p.z)


func _change(node_path: String, base: Dictionary, value: Dictionary) -> Dictionary:
	return {"node_path": node_path, "base": base, "value": value}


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


# --- Wertemodell ---------------------------------------------------------------------

func test_wert_mit_faktor() -> void:
	var plain := BuildChanges.make_value(1, 2, 0.5)
	check(not plain.has("scale"), "ohne Faktor: {x, z, yaw} wie bisher")
	var scaled := BuildChanges.make_value(1, 2, 0.5, 1.5)
	check_near(float(scaled["scale"]), 1.5, EPS, "mit Faktor")
	check(BuildChanges.values_equal(plain, scaled), "fehlender Faktor zählt beim Vergleich nicht")
	check(not BuildChanges.values_equal(scaled, BuildChanges.make_value(1, 2, 0.5, 1.6)), "anderer Faktor: ungleich")
	check(BuildChanges.values_equal(scaled, BuildChanges.make_value(1, 2, 0.5, 1.50001)), "innerhalb EPSILON gleich")
	check(not SceneTextPatcher.values_near(scaled, BuildChanges.make_value(1, 2, 0.5, 1.52)),
			"Patcher-Toleranz 0,01 auch für den Faktor")
	# Geänderter Knoten nur über den Faktor ist ungespeichert.
	var changes := BuildChanges.new()
	changes.note_base("z.tscn", "Props/A", BuildChanges.make_value(0, 0, 0, 1.0))
	changes.set_value("z.tscn", "Props/A", BuildChanges.make_value(0, 0, 0, 2.0))
	check(changes.is_node_dirty("z.tscn", "Props/A"), "nur Faktor geändert: ungespeichert")
	changes.set_value("z.tscn", "Props/A", BuildChanges.make_value(0, 0, 0, 1.0))
	check(not changes.is_node_dirty("z.tscn", "Props/A"), "zurück auf 1: sauber")


func test_faktor_einer_basis() -> void:
	var basis := Basis(Vector3.UP, deg_to_rad(71.0)) * 2.0
	check_near(BuildSelection.scale_of(basis), 2.0, EPS, "gedreht und gleichmäßig 2")
	check(BuildSelection.is_uniform_scale(basis), "gleichmäßig")
	var turned := BuildSelection.with_scale(basis, 0.5)
	check_near(BuildSelection.scale_of(turned), 0.5, EPS, "auf 0,5")
	check_near(rad_to_deg(BuildSelection.yaw_of(turned)), 71.0, 0.01, "Drehung bleibt")
	var uneven := Basis.from_scale(Vector3(2, 1, 1))
	check(not BuildSelection.is_uniform_scale(uneven), "ungleichmäßig erkannt")
	check_near(BuildSelection.scale_of(uneven), 4.0 / 3.0, EPS, "Mittelwert der Achsen")
	var unified := BuildSelection.with_scale(uneven, 1.5)
	check(BuildSelection.is_uniform_scale(unified), "vereinheitlicht")
	check_near(BuildSelection.scale_of(unified), 1.5, EPS, "auf den neuen Faktor")
	# Negative Achse (gespiegelt) zählt mit ihrer Länge.
	check_near(BuildSelection.scale_of(Basis.from_scale(Vector3(-1, 1, 1))), 1.0, EPS, "gespiegelt: Länge 1")


func test_get_und_apply_value() -> void:
	var holder := Node3D.new()
	var node := Node3D.new()
	holder.add_child(node)
	node.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(30.0)) * 1.5, Vector3(3, 0.5, 4))
	var value := BuildSelection.get_value(node)
	check_near(float(value["scale"]), 1.5, EPS, "get_value liefert den Faktor")
	value["scale"] = 3.0
	BuildSelection.apply_value(node, value)
	check_near(BuildSelection.scale_of(node.transform.basis), 3.0, EPS, "apply_value setzt ihn")
	check_near(rad_to_deg(BuildSelection.yaw_of(node.transform.basis)), 30.0, 0.01, "Drehung bleibt")
	check_near(node.position.y, 0.5, EPS, "Höhe bleibt")
	# Ohne Faktor im Wert bleibt die Skalierung (ältere Aufrufer).
	BuildSelection.apply_value(node, BuildChanges.make_value(1, 1, 0.0))
	check_near(BuildSelection.scale_of(node.transform.basis), 3.0, EPS, "Wert ohne Faktor: Skalierung bleibt")
	# Ungleichmäßig: Verschieben mit dem Mittelwert lässt sie unangetastet.
	node.transform = Transform3D(Basis.from_scale(Vector3(2, 1, 1)), Vector3.ZERO)
	var uneven := BuildSelection.get_value(node)
	uneven["x"] = 5.0
	BuildSelection.apply_value(node, uneven)
	check(node.transform.basis.get_scale().is_equal_approx(Vector3(2, 1, 1)), "ungleichmäßig bleibt beim Verschieben")
	holder.free()


func test_nur_buildings_und_props_skalierbar() -> void:
	_setup("skalierbar")
	check(BuildSelection.can_scale(_node("Buildings/BigTree")), "Instanz unter Buildings")
	var placed := _mode.place_scene(ZAUN, _world(-45, 30), 0.0)
	check(BuildSelection.can_scale(placed), "Instanz unter Props")
	for path in ["Placeholders", "Points", "Gather", "Npcs", "Enemies"]:
		var holder := _node(path)
		if holder == null:
			continue
		for child in holder.get_children():
			if BuildSelection.is_selectable(child):
				check(not BuildSelection.can_scale(child), "%s/%s nicht skalierbar" % [path, child.name])
	_teardown()


# --- Patcher -------------------------------------------------------------------------

func test_patcher_transform_skalieren() -> void:
	var lines := SCENE.split("\n")
	var block := SceneTextPatcher.find_block(lines, "Buildings/House")
	var parsed := SceneTextPatcher.read_block_value(lines, block)
	var base: Dictionary = parsed["value"]
	check_near(float(base["scale"]), 1.0, EPS, "Faktor aus der Datei: 1")
	var value := base.duplicate()
	value["scale"] = 2.5
	var result := SceneTextPatcher.patch(SCENE, [_change("Buildings/House", base, value)])
	check(result["ok"], "skalieren ok: %s" % result["error"])
	check_equal(_diff_lines(SCENE, result["text"]), PackedInt32Array([block["property_line"]]), "nur die eigene Zeile")
	var line := String(result["text"]).split("\n")[block["property_line"]]
	check_equal(line, "transform = Transform3D(0, 0, -2.5, 0, 2.5, 0, 2.5, 0, 0, -60, 0, 17)",
			"Matrix mal 2,5, Position als Text unverändert")
	var expected: Dictionary = result["expected"]["Buildings/House"]
	check_near(float(expected["scale"]), 2.5, EPS, "Soll-Faktor")
	check_near(angle_difference(float(expected["yaw"]), float(base["yaw"])), 0.0, 0.0001, "Drehung bleibt")
	# Drehen und Skalieren zugleich.
	value["yaw"] = float(base["yaw"]) - deg_to_rad(15)
	var both := SceneTextPatcher.patch(SCENE, [_change("Buildings/House", base, value)])
	var t: Transform3D = str_to_var(String(both["text"]).split("\n")[block["property_line"]].trim_prefix("transform = "))
	check_near(BuildSelection.scale_of(t.basis), 2.5, 0.0005, "gedreht und skaliert: Faktor")
	check_near(angle_difference(BuildSelection.yaw_of(t.basis), float(value["yaw"])), 0.0, 0.001, "… und Drehung")


func test_patcher_position_und_fehlende_zeile() -> void:
	var lines := SCENE.split("\n")
	# position: Skalieren macht daraus transform, X/Y/Z bleiben als Text.
	var block := SceneTextPatcher.find_block(lines, "Buildings/House2")
	var base: Dictionary = SceneTextPatcher.read_block_value(lines, block)["value"]
	var value := base.duplicate()
	value["scale"] = 0.5
	var result := SceneTextPatcher.patch(SCENE, [_change("Buildings/House2", base, value)])
	check(result["ok"], "position skalieren ok")
	check_equal(String(result["text"]).split("\n")[block["property_line"]],
			"transform = Transform3D(0.5, 0, 0, 0, 0.5, 0, 0, 0, 0.5, -10, 0.5, -55)", "aus position wird transform")
	# Nur Verschieben lässt position stehen (Faktor gleich).
	value = base.duplicate()
	value["x"] = -12.0
	var moved := SceneTextPatcher.patch(SCENE, [_change("Buildings/House2", base, value)])
	check_equal(String(moved["text"]).split("\n")[block["property_line"]], "position = Vector3(-12, 0.5, -55)",
			"Verschieben bleibt position")
	# Ohne Zeile (Ursprung): neue transform-Zeile unter der Kopfzeile.
	block = SceneTextPatcher.find_block(lines, "Props/House3")
	base = SceneTextPatcher.read_block_value(lines, block)["value"]
	check_near(float(base["scale"]), 1.0, EPS, "Ursprung: Faktor 1")
	value = base.duplicate()
	value["scale"] = 4.0
	var inserted := SceneTextPatcher.patch(SCENE, [_change("Props/House3", base, value)])
	check(inserted["ok"], "fehlende Zeile skalieren ok")
	check_equal(String(inserted["text"]).split("\n")[block["header"] + 1],
			"transform = Transform3D(4, 0, 0, 0, 4, 0, 0, 0, 4, 0, 0, 0)", "neue Zeile direkt unter der Kopfzeile")


func test_patcher_ungleichmaessig_und_veraltet() -> void:
	var lines := SCENE.split("\n")
	var block := SceneTextPatcher.find_block(lines, "Props/House4")
	var base: Dictionary = SceneTextPatcher.read_block_value(lines, block)["value"]
	check_near(float(base["scale"]), 4.0 / 3.0, EPS, "ungleichmäßig: Mittelwert")
	# Verschieben lässt die ungleichmäßige Matrix als Text stehen.
	var moved_value := base.duplicate()
	moved_value["x"] = 6.0
	var moved := SceneTextPatcher.patch(SCENE, [_change("Props/House4", base, moved_value)])
	check_equal(String(moved["text"]).split("\n")[block["property_line"]],
			"transform = Transform3D(2, 0, 0, 0, 1, 0, 0, 0, 1, 6, 0, 5)", "Verschieben: Matrix bleibt")
	# Neuer Faktor vereinheitlicht.
	var scaled_value := base.duplicate()
	scaled_value["scale"] = 1.5
	var scaled := SceneTextPatcher.patch(SCENE, [_change("Props/House4", base, scaled_value)])
	check_equal(String(scaled["text"]).split("\n")[block["property_line"]],
			"transform = Transform3D(1.5, 0, 0, 0, 1.5, 0, 0, 0, 1.5, 5, 0, 5)", "Faktor: vereinheitlicht")
	# Veraltet: In der Datei steht ein anderer Faktor als der Basiswert.
	var stale_base := base.duplicate()
	stale_base["scale"] = 1.0
	var stale := SceneTextPatcher.patch(SCENE, [_change("Props/House4", stale_base, scaled_value)])
	check(not stale["ok"] and stale["stale"], "anderer Faktor in der Datei: veraltet")
	# Löschen prüft den Faktor ebenso.
	var removed := SceneTextPatcher.patch(SCENE, [], [], [{"node_path": "Props/House4", "base": stale_base}])
	check(not removed["ok"] and removed["stale"], "Löschen mit anderem Faktor: veraltet")


func test_patcher_echte_gebietsszenen() -> void:
	var instances := 0
	for file in DirAccess.get_files_at(ZONE_DIR):
		if not file.ends_with(".tscn"):
			continue
		var text := FileAccess.get_file_as_string(ZONE_DIR.path_join(file))
		var lines := text.split("\n")
		for node_path in SceneTextPatcher.selectable_paths(text):
			if not node_path.begins_with("Buildings/") and not node_path.begins_with("Props/"):
				continue
			var block := SceneTextPatcher.find_block(lines, node_path)
			if not SceneTextPatcher.header_attributes(lines[block["header"]].strip_edges()).has("instance"):
				continue
			instances += 1
			var parsed := SceneTextPatcher.read_block_value(lines, block)
			var base: Dictionary = parsed["value"]
			check(BuildSelection.is_uniform_scale(parsed["transform"].basis), "%s %s: gleichmäßig" % [file, node_path])
			var value := base.duplicate()
			value["scale"] = float(base["scale"]) * 1.3
			var result := SceneTextPatcher.patch(text, [_change(node_path, base, value)])
			check(result["ok"], "%s %s skalieren: %s" % [file, node_path, result["error"]])
			var diff := _diff_lines(text, result["text"])
			check(diff.size() <= 1, "%s %s: höchstens die eigene Zeile" % [file, node_path])
			var expected: Dictionary = result["expected"][node_path]
			check_near(float(expected["scale"]), float(value["scale"]), 0.001, "%s %s: Faktor" % [file, node_path])
			check_near(float(expected["x"]), float(base["x"]), 0.0001, "%s %s: X bleibt" % [file, node_path])
			check_near(angle_difference(float(expected["yaw"]), float(base["yaw"])), 0.0, 0.001,
					"%s %s: Drehung bleibt" % [file, node_path])
	check(instances >= 5, "genug Instanzen unter Buildings/Props geprüft (%d)" % instances)


# --- Setzen, Kopieren, Speichern -----------------------------------------------------

func test_setzen_mit_faktor_und_kopieren() -> void:
	_setup("setzen")
	var zaun := _mode.place_scene(ZAUN, _world(-45, 30), deg_to_rad(30), 2.0)
	check_near(BuildSelection.scale_of(zaun.transform.basis), 2.0, EPS, "gesetzt mit Faktor 2")
	check_near(rad_to_deg(BuildSelection.yaw_of(zaun.transform.basis)), 30.0, 0.01, "und Drehung 30°")
	var added: Array[Dictionary] = _mode.changes.get_added(_copy)
	check_near(BuildSelection.scale_of((added[0]["transform"] as Transform3D).basis), 2.0, EPS,
			"Eintrag in changes hat den Faktor")
	var big := _mode.place_scene(ZAUN, _world(-40, 30), 0.0, 9.0)
	check_near(BuildSelection.scale_of(big.transform.basis), 4.0, EPS, "über scale_max: auf 4 begrenzt")
	var small := _mode.place_scene(ZAUN, _world(-35, 30), 0.0, 0.01)
	check_near(BuildSelection.scale_of(small.transform.basis), 0.25, EPS, "unter scale_min: auf 0,25 begrenzt")
	_mode.select_node(zaun)
	var copy := _mode.duplicate_selected()
	check(copy != null, "kopiert")
	check_near(BuildSelection.scale_of(copy.transform.basis), 2.0, EPS, "Kopie übernimmt den Faktor")
	check_near(float(BuildSelection.get_value(copy)["scale"]), 2.0, EPS, "Kopie: Wert mit Faktor")
	# Rückgängig des Setzens nimmt das Objekt samt Faktor weg, Wiederholen bringt es zurück.
	_mode.undo()
	_mode.undo()
	_mode.undo()
	_mode.undo()
	check(_node("Props/Zaun") == null, "rückgängig: weg")
	_mode.redo()
	check_near(BuildSelection.scale_of(_node("Props/Zaun").transform.basis), 2.0, EPS, "wiederholt: mit Faktor")
	_teardown()
	_check_real_files_unchanged()


func test_speichern_und_neu_laden() -> void:
	_setup("speichern")
	var big := _node("Buildings/BigTree")
	var before := BuildSelection.get_value(big)
	var after := before.duplicate()
	after["scale"] = 1.7
	_mode.commit_value(big, before, after)
	check_near(BuildSelection.scale_of(big.transform.basis), 1.7, EPS, "BigTree skaliert")
	check(_mode.changes.is_node_dirty(_copy, "Buildings/BigTree"), "ungespeichert")
	var zaun := _mode.place_scene(ZAUN, _world(-45, 30), 0.0, 0.5)
	var report := _mode.save()
	check(report["ok"], "gespeichert: %s" % [report["lines"]])
	check(not _mode.changes.has_dirty(), "danach sauber")
	var text := FileAccess.get_file_as_string(_copy)
	var line := _line_of(text, "[node name=\"BigTree\" ") + 1
	check_equal(text.split("\n")[line], "transform = Transform3D(1.7, 0, 0, 0, 1.7, 0, 0, 0, 1.7, 10, 0, -15)",
			"BigTree: Faktor in der transform-Matrix")
	check(text.contains("transform = Transform3D(0.5, 0, 0, 0, 0.5, 0, 0, 0, 0.5, "), "Zaun mit Faktor 0,5")
	# Neu laden: beide mit Faktor.
	var scene := ResourceLoader.load(_copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var reloaded := scene.instantiate()
	check_near(BuildSelection.scale_of((reloaded.get_node(^"Buildings/BigTree") as Node3D).transform.basis), 1.7, EPS,
			"neu geladen: BigTree 1,7")
	check_near(BuildSelection.scale_of((reloaded.get_node(NodePath(BuildSelection.node_path_of(zaun))) as Node3D)
			.transform.basis), 0.5, EPS, "neu geladen: Zaun 0,5")
	reloaded.free()
	# Rückgängig nach dem Speichern: wieder ungespeichert, zweites Speichern stellt 1 her.
	check(_mode.undo(), "Setzen rückgängig")
	check(_mode.undo(), "Skalieren rückgängig")
	check_near(BuildSelection.scale_of(big.transform.basis), 1.0, EPS, "BigTree wieder 1")
	report = _mode.save()
	check(report["ok"], "zweites Speichern: %s" % [report["lines"]])
	text = FileAccess.get_file_as_string(_copy)
	check_equal(text.split("\n")[_line_of(text, "[node name=\"BigTree\" ") + 1],
			"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 10, 0, -15)", "BigTree wieder mit Faktor 1")
	_teardown()
	_check_real_files_unchanged()


# --- Tasten + / − und Verlauf ---------------------------------------------------------

## Tastendruck nach Beschriftung (label) bzw. physischer Taste (physical).
func _key(label: int, physical := KEY_NONE, echo := false) -> InputEventKey:
	var event := InputEventKey.new()
	event.pressed = true
	event.echo = echo
	event.key_label = label
	event.keycode = label if label != KEY_NONE else physical
	event.physical_keycode = physical
	return event


func test_tasten_plus_minus() -> void:
	_setup("tasten")
	var big := _node("Buildings/BigTree")
	_mode.select_node(big)
	var steps := _mode.history.undo_count()
	_mode._unhandled_input(_key(KEY_PLUS))
	check_near(BuildSelection.scale_of(big.transform.basis), 1.1, EPS, "+ : Faktor 1,1")
	check_equal(_mode.history.get_undo_name(), "BigTree skalieren", "Schritt „skalieren“")
	_mode._unhandled_input(_key(KEY_NONE, KEY_KP_ADD))
	check_near(BuildSelection.scale_of(big.transform.basis), 1.2, EPS, "Ziffernblock + : 1,2")
	_mode._unhandled_input(_key(KEY_PLUS, KEY_NONE, true))
	check_near(BuildSelection.scale_of(big.transform.basis), 1.3, EPS, "gehalten (Wiederholung): 1,3")
	_mode._unhandled_input(_key(KEY_MINUS))
	check_near(BuildSelection.scale_of(big.transform.basis), 1.2, EPS, "− : 1,2")
	_mode._unhandled_input(_key(KEY_NONE, KEY_KP_SUBTRACT))
	check_near(BuildSelection.scale_of(big.transform.basis), 1.1, EPS, "Ziffernblock − : 1,1")
	check_equal(_mode.history.undo_count(), steps + 1, "Tastenfolge = ein Schritt im Verlauf")
	check(_mode.changes.is_node_dirty(_copy, "Buildings/BigTree"), "ungespeichert")
	check(_mode.info_text().contains("Größe 1,10"), "Infofeld zeigt die Größe")
	check(_mode.info_text().contains("+/- Größe"), "Infofeld nennt die Tasten")
	check(_mode.undo(), "rückgängig")
	check_near(BuildSelection.scale_of(big.transform.basis), 1.0, EPS, "ein Rückgängig: zurück auf 1")
	check(not _mode.changes.is_node_dirty(_copy, "Buildings/BigTree"), "wieder sauber")
	check(_mode.redo(), "wiederholen")
	check_near(BuildSelection.scale_of(big.transform.basis), 1.1, EPS, "wiederholt: 1,1")
	check(_mode.get_selected() == big, "Rückgängig/Wiederholen wählt das Objekt")
	# Grenzen 0,25 und 4.
	_mode.history.break_merge()
	for i in 60:
		_mode.scale_selected(1)
	check_near(BuildSelection.scale_of(big.transform.basis), 4.0, EPS, "oben bei 4 begrenzt")
	check(not _mode.scale_selected(1), "über 4 hinaus: nichts")
	check(_mode.info_text().contains("Größe nur von 0,25 bis 4,00."), "Hinweis an der Grenze")
	for i in 60:
		_mode.scale_selected(-1)
	check_near(BuildSelection.scale_of(big.transform.basis), 0.25, EPS, "unten bei 0,25 begrenzt")
	# Position und Drehung bleiben beim Skalieren.
	check_near(big.position.x, 10.0, EPS, "X bleibt")
	check_near(big.position.z, -15.0, EPS, "Z bleibt")
	_teardown()


func test_tasten_nur_fuer_skalierbare() -> void:
	_setup("nicht_skalierbar")
	var point: Node3D = null
	for child in _node("Points").get_children():
		if BuildSelection.is_selectable(child):
			point = child
			break
	check(point != null, "Punkt in der Vorlage")
	_mode.select_node(point)
	var before := point.transform
	var steps := _mode.history.undo_count()
	_mode._unhandled_input(_key(KEY_PLUS))
	check(point.transform.is_equal_approx(before), "Punkt bleibt unverändert")
	check_equal(_mode.history.undo_count(), steps, "kein Schritt")
	check(_mode.info_text().contains(BuildMode.NOT_SCALABLE), "Hinweis „nur Buildings und Props“")
	check(not _mode.info_text().contains("Größe 1"), "keine Größe im Infofeld")
	# Ohne Auswahl: nichts.
	_mode.select_node(null)
	check(not _mode.scale_selected(1), "ohne Auswahl nichts")
	_teardown()


func test_mausrad_bleibt_kamera() -> void:
	_setup("mausrad")
	var big := _node("Buildings/BigTree")
	_mode.select_node(big)
	var camera := _mode.get_camera()
	var speed := camera.speed
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	_mode._unhandled_input(wheel)
	check(camera.speed > speed, "Mausrad ändert das Kameratempo")
	check_near(BuildSelection.scale_of(big.transform.basis), 1.0, EPS, "Mausrad skaliert nicht")
	_teardown()


func test_ungleichmaessig_vereinheitlichen() -> void:
	_setup("ungleich")
	var big := _node("Buildings/BigTree")
	big.transform.basis = Basis.from_scale(Vector3(2, 1, 1))
	_mode.select_node(big)
	check(_mode.info_text().contains("Größe –"), "ungleichmäßig: „–“ im Infofeld")
	check_equal(BuildSelection.value_texts(big)["scale"], "–", "Zahlenfeld-Text „–“")
	# Verschieben lässt die Skalierung unangetastet.
	_mode.nudge_selected(Vector2(1, 0))
	check(big.transform.basis.get_scale().is_equal_approx(Vector3(2, 1, 1)), "Verschieben: bleibt ungleichmäßig")
	_mode.history.break_merge()
	_mode.scale_selected(1)
	check(BuildSelection.is_uniform_scale(big.transform.basis), "+ vereinheitlicht")
	check_near(BuildSelection.scale_of(big.transform.basis), 4.0 / 3.0 + 0.1, 0.001, "auf Mittelwert + Schritt")
	_teardown()


# --- Zahlenfeld ----------------------------------------------------------------------

func test_zahl_lesen_und_schreiben() -> void:
	check_near(float(BuildSelection.parse_number("12,5")), 12.5, EPS, "Komma")
	check_near(float(BuildSelection.parse_number(" -3.25 ")), -3.25, EPS, "Punkt, Leerzeichen")
	check_near(float(BuildSelection.parse_number("−70,00")), -70.0, EPS, "typografisches Minus")
	check_near(float(BuildSelection.parse_number("45°")), 45.0, EPS, "Gradzeichen")
	check(BuildSelection.parse_number("abc") == null, "keine Zahl")
	check(BuildSelection.parse_number("") == null, "leer")
	check_equal(BuildSelection.format_fixed(-70.0, 2), "−70,00", "zwei Nachkommastellen, Minus")
	check_equal(BuildSelection.format_fixed(10.0, 2), "10,00", "ganze Zahl mit ,00")
	check_equal(BuildSelection.format_fixed(-0.001, 2), "0,00", "nie „−0,00“")
	check_equal(BuildSelection.format_fixed(15.4, 0), "15", "ganze Grad")


func test_zahlenfeld() -> void:
	_setup("zahlenfeld")
	var toolbar := _mode.get_toolbar()
	check(not toolbar.is_value_row_visible(), "ohne Auswahl kein Zahlenfeld")
	var big := _node("Buildings/BigTree")
	_mode.select_node(big)
	check(toolbar.is_value_row_visible(), "mit Auswahl sichtbar")
	check_equal(toolbar.get_value_edit(&"x").text, "10,00", "X angezeigt")
	check_equal(toolbar.get_value_edit(&"z").text, "−15,00", "Z angezeigt")
	check_equal(toolbar.get_value_edit(&"yaw").text, "0", "Drehung angezeigt")
	check_equal(toolbar.get_value_edit(&"scale").text, "1,00", "Größe angezeigt")
	check(toolbar.get_value_edit(&"scale").editable, "Größe bedienbar")
	check(toolbar.get_info().contains("Auswahl: BigTree"), "Auswahlzeile über dem Zahlenfeld")
	var steps := _mode.history.undo_count()
	# Enter übernimmt: je Feld ein Schritt.
	check(toolbar.enter_value(&"x", "12,5"), "X übernommen")
	check_near(big.position.x, 12.5, EPS, "X = 12,5")
	check_equal(toolbar.get_value_edit(&"x").text, "12,50", "Feld zeigt den neuen Wert")
	check(not toolbar.get_value_edit(&"x").has_focus(), "Enter gibt den Fokus an die Welt")
	check(toolbar.enter_value(&"yaw", "-90"), "Drehung übernommen")
	check_near(rad_to_deg(BuildSelection.yaw_of(big.transform.basis)), -90.0, 0.01, "Drehung −90°")
	check(toolbar.enter_value(&"scale", "2"), "Größe übernommen")
	check_near(BuildSelection.scale_of(big.transform.basis), 2.0, EPS, "Größe 2")
	check_equal(_mode.history.get_undo_name(), "BigTree skalieren", "Schritt „skalieren“")
	check_equal(_mode.history.undo_count(), steps + 3, "drei Eingaben = drei Schritte")
	# Unverändert übernehmen: kein Schritt.
	check(toolbar.enter_value(&"z", toolbar.get_value_edit(&"z").text), "unverändert ok")
	check_equal(_mode.history.undo_count(), steps + 3, "unverändert: kein Schritt")
	# Ungültig: rot, nichts übernommen, Esc stellt her.
	check(not toolbar.enter_value(&"z", "abc"), "keine Zahl: nicht übernommen")
	check_equal(toolbar.get_value_edit(&"z").theme_type_variation, TableField.INVALID_VARIATION, "rot markiert")
	check(_mode.info_text().contains("Keine Zahl: „abc“."), "Hinweis im Infofeld")
	check_near(big.position.z, -15.0, EPS, "Z unverändert")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	toolbar.get_value_edit(&"z").gui_input.emit(esc)
	check_equal(toolbar.get_value_edit(&"z").text, "−15,00", "Esc: alter Wert")
	check_equal(toolbar.get_value_edit(&"z").theme_type_variation, &"", "Esc: nicht mehr rot")
	check(not toolbar.get_value_edit(&"z").has_focus(), "Esc: Fokus an die Welt")
	check(_mode.is_active(), "Esc im Feld beendet den Bau-Modus nicht")
	check(_mode.get_selected() == big, "Esc im Feld hebt die Auswahl nicht auf")
	# Feld verlassen übernimmt.
	var z_edit := toolbar.get_value_edit(&"z")
	z_edit.grab_focus()
	z_edit.text = "-10"
	z_edit.release_focus()
	check_near(big.position.z, -10.0, EPS, "Feld verlassen übernimmt")
	# Ungültig und verlassen: verworfen.
	z_edit.grab_focus()
	z_edit.text = "x"
	z_edit.release_focus()
	check_near(big.position.z, -10.0, EPS, "ungültig verlassen: nichts übernommen")
	check_equal(z_edit.text, "−10,00", "… und alter Wert angezeigt")
	# Tasten im Feld wirken nicht auf die Welt (Pfeil hoch würde verschieben).
	z_edit.grab_focus()
	var up := InputEventKey.new()
	up.physical_keycode = KEY_UP
	up.keycode = KEY_UP
	up.pressed = true
	_mode._unhandled_input(up)
	check_near(big.position.z, -10.0, EPS, "Pfeiltaste im Feld verschiebt nicht")
	z_edit.release_focus()
	# Gebietsgrenze und Größengrenzen.
	check(toolbar.enter_value(&"x", "99999"), "X weit draußen")
	var rect := _zone.get_rect()
	check_near(big.global_position.x, rect.end.x, 0.01, "X an der Gebietsgrenze geklemmt")
	check(_mode.info_text().contains(BuildMode.CLAMPED_TO_ZONE), "Hinweis „geklemmt“")
	check(toolbar.enter_value(&"scale", "10"), "Größe 10")
	check_near(BuildSelection.scale_of(big.transform.basis), 4.0, EPS, "auf 4 begrenzt")
	check(_mode.info_text().contains("Größe nur von 0,25 bis 4,00."), "Hinweis Größengrenze")
	# Rückgängig: Schritt für Schritt.
	_mode.undo()
	check_near(BuildSelection.scale_of(big.transform.basis), 2.0, EPS, "Rückgängig: Größe 2")
	_mode.undo()
	check_near(big.position.x, 12.5, EPS, "Rückgängig: X 12,5")
	check_equal(toolbar.get_value_edit(&"x").text, "12,50", "Feld folgt dem Rückgängig")
	# Speichern und neu laden.
	var report := _mode.save()
	check(report["ok"], "gespeichert: %s" % [report["lines"]])
	var scene := ResourceLoader.load(_copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var reloaded := scene.instantiate()
	var saved := reloaded.get_node(^"Buildings/BigTree") as Node3D
	check_near(saved.position.x, 12.5, 0.01, "neu geladen: X")
	check_near(saved.position.z, -10.0, 0.01, "neu geladen: Z")
	check_near(rad_to_deg(BuildSelection.yaw_of(saved.transform.basis)), -90.0, 0.01, "neu geladen: Drehung")
	check_near(BuildSelection.scale_of(saved.transform.basis), 2.0, 0.001, "neu geladen: Größe")
	reloaded.free()
	# Nicht skalierbar: Größe ausgegraut.
	var point: Node3D = null
	for child in _node("Points").get_children():
		if BuildSelection.is_selectable(child):
			point = child
			break
	_mode.select_node(point)
	check(not toolbar.get_value_edit(&"scale").editable, "Punkt: Größe ausgegraut")
	check_equal(_mode.set_field_value(&"scale", "2"), BuildMode.NOT_SCALABLE, "Punkt: Größe abgelehnt")
	_mode.select_node(null)
	check(not toolbar.is_value_row_visible(), "Auswahl aufgehoben: Zahlenfeld weg")
	_teardown()
	_check_real_files_unchanged()
