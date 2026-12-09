class_name AssetWrapper
extends RefCounted
## Wrapper-Szenen für eigene Modelle (Ticket #162, W7a, Asset-Manager im
## Bau-Modus). Aus einer importierten .glb im Eingangsordner
## (AssetCatalogData.inbox_dir, Standard res://assets/modelle/) entsteht
## <root_dir>/<kategorie>/<id>.tscn:
##
##     [node name="GrosserZaun" type="Node3D"]      ← Wurzel, bei „auf den
##     script = ExtResource(ground_snap.gd)            Boden setzen“ mit GroundSnap
##     metadata/anzeigename = "Großer Zaun"         ← eingetippter Name (Katalog)
##     metadata/kategoriename = "Zäune"             ← nur bei neuer Kategorie
##     [node name="Modell" instance=<die .glb>]     ← um position.y angehoben:
##                                                     Unterkante auf y = 0
##     [node name="Kollision" type="StaticBody3D"]  ← nur bei „Kiste“ oder
##     [node name="Form" type="CollisionShape3D"]      „Genau“: Ebene 1 (Welt),
##                                                     Maske 0 wie die Props,
##                                                     BoxShape3D aus den
##                                                     Mesh-Grenzen bzw. (#168)
##                                                     ConvexPolygonShape3D als
##                                                     konvexe Hülle der Meshes
##
## Die .glb bleibt im Eingangsordner liegen; die Wrapper-Szene verweist per
## Pfad (und uid aus der .glb.import, sofern lesbar) darauf. Gesetzte Objekte
## bleiben reine Verweise auf die Wrapper-Szene, deshalb gelten spätere
## Änderungen an ihr für alle gesetzten Exemplare. Geschrieben wird nur die
## Wrapper-Szene (atomar über <id>.tscn.tmp wie BuildSaver), nie eine
## Gebiets-Szene, und beim Anlegen nie eine vorhandene Datei überschrieben.
## Seit #167 (W7b-2) lässt sich ein Wrapper in Standardform bearbeiten
## (Anzeigename, Kollision Kiste/keine, Boden-Andocken; seit #168 auch
## „Genau“, die konvexe Hülle): die Datei wird nach
## einer Sicherung aus den gelesenen Werten komplett neu geschrieben.
##
## Seit #169 (W7b-4) wechselt AssetCategory die Kategorie eines Wrappers
## (Datei verschieben, Verweise umschreiben); dafür setzt bzw. entfernt
## with_category_name nur die Zeile metadata/kategoriename im Text.
##
## Ein Modell gilt als „eingebunden“, sobald eine .tscn unter root_dir seinen
## Pfad enthält (Textsuche); es erscheint dann nicht mehr in der Liste.
## Ohne <datei>.glb.import (der Editor hat es noch nicht eingelesen) bleibt
## „Anlegen“ gesperrt: Ein laufendes Spiel importiert keine Modelle.

const GROUND_SNAP_SCRIPT := "res://scripts/world/ground_snap.gd"
## Kollision aus den Mesh-Grenzen bzw. keine.
const COLLISION_BOX := &"kiste"
const COLLISION_NONE := &"keine"
## Kollision „Genau“ (#168): konvexe Hülle aller sichtbaren Meshes,
## eingebettet als ConvexPolygonShape3D in der Wrapper-Szene, höchstens
## MAX_HULL_POINTS Punkte (Werkzeug-Logik, kein Spielinhalt).
const COLLISION_HULL := &"huelle"
const MAX_HULL_POINTS := 64
const MODEL_NODE := "Modell"
## Metadaten an der Wurzel der Wrapper-Szene: eingetippter Name (mit
## Umlauten) und, bei einer neuen Kategorie, ihr eingetippter Name. Der
## Katalog zeigt sie an (AssetCatalog).
const META_DISPLAY_NAME := "anzeigename"
const META_CATEGORY_NAME := "kategoriename"
const COLLISION_NODE := "Kollision"
const SHAPE_NODE := "Form"
## Physik-Ebene „Welt“ wie AssetCatalog.WORLD_LAYER.
const WORLD_LAYER := 1
## Kleinste Kantenlänge der Kiste (flache Modelle, z. B. eine Platte).
const MIN_BOX_SIZE := 0.05

const NOT_IMPORTED := "Noch nicht importiert – Editor-Fenster kurz anklicken, damit Godot das Modell einliest."
const NO_MODEL := "Erst ein Modell wählen."
const NO_NAME := "Name fehlt."
const BAD_NAME := "Name ergibt keine ID (nur Buchstaben und Ziffern zählen)."
const NO_CATEGORY := "Kategorie fehlt."
const ID_TAKEN := "ID „%s“ gibt es schon (%s): nichts angelegt."
const MODEL_USED := "Modell ist bereits eingebunden (%s)."
const NO_MESH := "Modell hat keine sichtbaren Meshes: keine Kiste oder genaue Form möglich, Kollision „keine“ wählen."
const NOT_LOADABLE := "Modell lässt sich nicht laden: %s"
## Löschen (#163).
const HAND_SCENE_NOT_DELETABLE := "Handszene: nur Wrapper lassen sich hier löschen (Datei von Hand löschen)."
const SAVE_FIRST := "Erst speichern: Löschen geht nur ohne ungespeicherte Änderungen."
const IN_USE := "Gesetzt in %s: Löschen gesperrt."
const REFERENCED := "Verwendet in %s: Löschen gesperrt."
const NOT_FOUND := "Datei %s gibt es nicht."
const BACKUP_FAILED := "Sicherung in %s nicht möglich: nichts gelöscht."
const REMOVE_FAILED := "Datei %s nicht gelöscht (%s)."
## Bearbeiten (#167).
const HAND_SCENE_NOT_EDITABLE := "Handszene: von Hand gebaut – Form nur im Godot-Editor änderbar."
const EDIT_SAVE_FIRST := "Erst speichern: Bearbeiten geht nur ohne ungespeicherte Änderungen."
const HAND_MODIFIED := "Nicht bearbeitbar: Hand angepasst (%s)."
const NAME_TAKEN := "Name „%s“ gibt es schon (%s)."
const NAME_IN_ENTRY := "Name steht in asset_katalog.tres: dort ändern"
## Nichts geändert: „Übernehmen“ gesperrt, ohne Meldung im Panel.
const NOTHING_CHANGED := "Nichts geändert."
const EDIT_BACKUP_FAILED := "Sicherung in %s nicht möglich: nichts geändert."
const RESTORED := "%s lässt sich nicht laden: alte Fassung wiederhergestellt."


## ID aus einem Namen: klein, ä→ae, ö→oe, ü→ue, ß→ss, alles außer a–z und
## 0–9 → „_“, mehrfache „_“ zusammengefasst, Ränder ohne „_“ („Großer Zaun“
## → „grosser_zaun“). "" = kein gültiger Name.
static func id_from_name(text: String) -> String:
	var lower := text.strip_edges().to_lower()
	for pair: Array in [["ä", "ae"], ["ö", "oe"], ["ü", "ue"], ["ß", "ss"]]:
		lower = lower.replace(pair[0], pair[1])
	var result := ""
	for i in lower.length():
		var c := lower[i]
		var code := c.unicode_at(0)
		var ok := (code >= 97 and code <= 122) or (code >= 48 and code <= 57)
		if ok:
			result += c
		elif not result.ends_with("_"):
			result += "_"
	return result.trim_prefix("_").trim_suffix("_")


## Knotenname der Wurzel (wie AssetCatalog.node_name_for: „grosser_zaun“ →
## „GrosserZaun“).
static func node_name_for_id(id: String) -> String:
	return id.to_pascal_case()


## Datei der Wrapper-Szene.
static func scene_path_for(root_dir: String, category: String, id: String) -> String:
	return root_dir.path_join(category).path_join(id + ".tscn")


## Vom Editor eingelesen: <datei>.glb.import existiert und der Loader kennt
## das Modell.
static func is_imported(glb_path: String) -> bool:
	return FileAccess.file_exists(glb_path + ".import") and ResourceLoader.exists(glb_path, "PackedScene")


## uid aus der .glb.import („uid://…“) oder "".
static func import_uid(glb_path: String) -> String:
	var config := ConfigFile.new()
	if config.load(glb_path + ".import") != OK:
		return ""
	var uid := String(config.get_value("remap", "uid", ""))
	return uid if uid.begins_with("uid://") else ""


## Alle .glb im Eingangsordner (auch in Unterordnern), sortiert.
static func models_in(inbox_dir: String) -> PackedStringArray:
	var result := PackedStringArray()
	if not DirAccess.dir_exists_absolute(inbox_dir):
		return result
	for f in DirAccess.get_files_at(inbox_dir):
		if f.get_extension().to_lower() == "glb":
			result.append(inbox_dir.path_join(f))
	for sub in DirAccess.get_directories_at(inbox_dir):
		result.append_array(models_in(inbox_dir.path_join(sub)))
	result.sort()
	return result


## Alle .tscn unter root_dir (rekursiv, wie der Katalog).
static func scenes_in(root_dir: String) -> PackedStringArray:
	return AssetCatalog._scenes_in(root_dir) if DirAccess.dir_exists_absolute(root_dir) else PackedStringArray()


## Szene unter root_dir, die das Modell verwendet (Textsuche nach dem
## Pfad), oder "".
static func user_of(glb_path: String, root_dir: String) -> String:
	var needle := "path=\"%s\"" % glb_path
	for scene in scenes_in(root_dir):
		if FileAccess.get_file_as_string(scene).contains(needle):
			return scene
	return ""


## Noch nicht eingebundene Modelle: [{"path", "file", "name" (Vorschlag für
## das Namensfeld), "imported": bool}, …].
static func list_models(inbox_dir: String, root_dir: String) -> Array[Dictionary]:
	var texts := PackedStringArray()
	for scene in scenes_in(root_dir):
		texts.append(FileAccess.get_file_as_string(scene))
	var result: Array[Dictionary] = []
	for path in models_in(inbox_dir):
		var needle := "path=\"%s\"" % path
		var taken := false
		for text in texts:
			if text.contains(needle):
				taken = true
				break
		if taken:
			continue
		result.append({"path": path, "file": path.get_file(), "name": AssetCatalog.display_name_for(path),
				"imported": is_imported(path)})
	return result


## Kategorien = Ordner unter root_dir, sortiert.
static func categories_in(root_dir: String) -> PackedStringArray:
	if not DirAccess.dir_exists_absolute(root_dir):
		return PackedStringArray()
	var result := DirAccess.get_directories_at(root_dir)
	result.sort()
	return result


## Belegte IDs: Dateinamen aller Szenen unter root_dir (jede Kategorie) und
## aller Katalog-Einträge → Pfad der Szene.
static func taken_ids(root_dir: String, catalog: AssetCatalog = null) -> Dictionary:
	var result := {}
	for scene in scenes_in(root_dir):
		result[scene.get_file().get_basename()] = scene
	if catalog != null:
		for item in catalog.get_items():
			var id := String(item["path"]).get_file().get_basename()
			if not result.has(id):
				result[id] = item["path"]
	return result


## Szene mit dieser ID (oder demselben Knotennamen) oder "".
static func id_user(id: String, taken: Dictionary) -> String:
	if taken.has(id):
		return taken[id]
	var node_name := node_name_for_id(id)
	for other: String in taken:
		if node_name_for_id(other) == node_name:
			return taken[other]
	return ""


## Hüllbox aller sichtbaren Meshes des Modells in seinen eigenen
## Koordinaten (das Modell steht in der Wrapper-Szene an der Wurzel ohne
## Versatz). Größe null, wenn es keine Meshes gibt oder es nicht lädt.
static func measure(glb_path: String) -> AABB:
	var scene := ResourceLoader.load(glb_path, "PackedScene") as PackedScene
	if scene == null:
		return AABB()
	var root := scene.instantiate()
	var box := local_mesh_aabb(root)
	root.free()
	return box


## Hüllbox der sichtbaren Meshes unter root in dessen Koordinaten, ohne
## Szenenbaum (Transforms von root abwärts aufmultipliziert).
static func local_mesh_aabb(root: Node) -> AABB:
	var result := AABB()
	var found := false
	var stack: Array = [[root, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var entry: Array = stack.pop_back()
		var node: Node = entry[0]
		var xform: Transform3D = entry[1]
		if node != root and node is Node3D:
			if not (node as Node3D).visible:
				continue
			xform = xform * (node as Node3D).transform
		if node is MeshInstance3D or node is MultiMeshInstance3D:
			var box := (node as VisualInstance3D).get_aabb()
			if box.size != Vector3.ZERO:
				var placed := xform * box
				result = placed if not found else result.merge(placed)
				found = true
		for child in node.get_children():
			stack.append([child, xform])
	return result


## Versatz nach oben, der die Unterkante der Hüllbox auf y = 0 bringt (auf
## Millimeter; ohne Meshes 0).
static func ground_offset(box: AABB) -> float:
	if box.size == Vector3.ZERO:
		return 0.0
	var offset := snappedf(-box.position.y, 0.001)
	return 0.0 if is_zero_approx(offset) else offset


## Kiste aus einer Hüllbox: Mitte und Größe auf Millimeter gerundet, jede
## Kante mindestens MIN_BOX_SIZE.
static func collision_box(box: AABB) -> AABB:
	var size := box.size.snappedf(0.001).max(Vector3.ONE * MIN_BOX_SIZE)
	var center := (box.position + box.size * 0.5).snappedf(0.001)
	return AABB(center - size * 0.5, size)


## Vector3 wie in .tscn, auf Millimeter („Vector3(0.64, 1, 0.189)“).
static func vector_text(v: Vector3) -> String:
	var parts := PackedStringArray()
	for value: float in [v.x, v.y, v.z]:
		parts.append(number_text(value))
	return "Vector3(%s)" % ", ".join(parts)


## Zahl wie in .tscn, auf Millimeter („0.64“, „1“, „-0.189“).
static func number_text(value: float) -> String:
	return String.num(0.0 if is_zero_approx(value) else value, 3).trim_suffix(".0")


# --- Genaue Form: konvexe Hülle (#168, W7b-3) ----------------------------------------

## Punkte der konvexen Hülle aller sichtbaren Meshes des Modells in
## Wrapper-Koordinaten (um offset angehoben), auf Millimeter, höchstens
## MAX_HULL_POINTS. Ohne Meshes (oder wenn es nicht lädt) leer.
static func hull_points(glb_path: String, offset: float) -> PackedVector3Array:
	return hull(glb_path, offset)["points"]


## Wie hull_points mit Angabe, ob vereinfacht wurde: {"points":
## PackedVector3Array, "simplified": bool}.
static func hull(glb_path: String, offset: float) -> Dictionary:
	if not ResourceLoader.exists(glb_path, "PackedScene"):
		return {"points": PackedVector3Array(), "simplified": false}
	var scene := ResourceLoader.load(glb_path, "PackedScene") as PackedScene
	if scene == null:
		return {"points": PackedVector3Array(), "simplified": false}
	var root := scene.instantiate()
	var cloud := local_mesh_points(root)
	root.free()
	return hull_from_points(cloud, offset)


## Vertices aller sichtbaren Meshes unter root in dessen Koordinaten (wie
## local_mesh_aabb: unsichtbare Knoten übersprungen, Transforms von root
## abwärts aufmultipliziert; Ruhepose). Ein MultiMeshInstance3D liefert die
## 8 Ecken seiner Hüllbox.
static func local_mesh_points(root: Node) -> PackedVector3Array:
	var result := PackedVector3Array()
	var stack: Array = [[root, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var entry: Array = stack.pop_back()
		var node: Node = entry[0]
		var xform: Transform3D = entry[1]
		if node != root and node is Node3D:
			if not (node as Node3D).visible:
				continue
			xform = xform * (node as Node3D).transform
		if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
			var mesh := (node as MeshInstance3D).mesh
			for i in mesh.get_surface_count():
				var arrays := mesh.surface_get_arrays(i)
				if arrays.size() > Mesh.ARRAY_VERTEX and arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
					result.append_array(xform * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array))
		elif node is MultiMeshInstance3D:
			var box := (node as VisualInstance3D).get_aabb()
			if box.size != Vector3.ZERO:
				for i in 8:
					result.append(xform * box.get_endpoint(i))
		for child in node.get_children():
			stack.append([child, xform])
	return result


## Hülle aus einer Punktwolke (Modellkoordinaten): um offset anheben, auf
## Millimeter runden, doppelte entfernen, zu dünne Achsen auf MIN_BOX_SIZE
## auseinanderziehen (wie collision_box), Hülle über die Engine
## (Mesh.create_convex_shape) bilden und, solange es mehr als
## MAX_HULL_POINTS Punkte sind, in einem schrittweise gröberen Raster
## zusammenfassen. Ergebnis sortiert (gleiche Eingabe = gleicher Dateitext).
static func hull_from_points(cloud: PackedVector3Array, offset: float) -> Dictionary:
	var result := {"points": PackedVector3Array(), "simplified": false}
	if cloud.is_empty():
		return result
	var lifted := PackedVector3Array()
	lifted.resize(cloud.size())
	for i in cloud.size():
		lifted[i] = cloud[i] + Vector3(0, offset, 0)
	var base := _thick(_snap_unique(lifted, 0.001))
	var points := _engine_hull(base)
	if points.size() > MAX_HULL_POINTS:
		result["simplified"] = true
		var bounds := _bounds(base)
		var cell := maxf(bounds.get_longest_axis_size() / 32.0, 0.002)
		for _step in 40:
			points = _engine_hull(_thick(_snap_unique(base, cell)))
			if points.size() <= MAX_HULL_POINTS:
				break
			cell *= 1.25
		if points.size() > MAX_HULL_POINTS:
			# Notlösung: die Ecken der (verdickten) Hüllbox.
			points = _thick(_corners(bounds))
	points = _snap_unique(points, 0.001)
	points.sort()
	result["points"] = points
	return result


## Konvexe Hülle über die Engine (QuickHull in Mesh.create_convex_shape).
static func _engine_hull(points: PackedVector3Array) -> PackedVector3Array:
	if points.size() < 4:
		return points
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS, arrays)
	var shape := mesh.create_convex_shape(true, false) as ConvexPolygonShape3D
	return shape.points if shape != null else points


## Punkte auf ein Raster runden (Ursprung 0), doppelte entfernen.
static func _snap_unique(points: PackedVector3Array, step: float) -> PackedVector3Array:
	var seen := {}
	var result := PackedVector3Array()
	for p in points:
		var key := p.snappedf(step).snappedf(0.001)
		if not seen.has(key):
			seen[key] = true
			result.append(key)
	return result


## Achsen, auf denen die Punkte weniger als MIN_BOX_SIZE auseinander liegen,
## um ihre Mitte auf MIN_BOX_SIZE auseinanderziehen (wie collision_box): so
## entsteht nie eine flache, entartete Hülle.
static func _thick(points: PackedVector3Array) -> PackedVector3Array:
	if points.is_empty():
		return points
	var bounds := _bounds(points)
	var result := points
	for axis in 3:
		if bounds.size[axis] >= MIN_BOX_SIZE:
			continue
		var center := snappedf(bounds.position[axis] + bounds.size[axis] * 0.5, 0.001)
		var spread := PackedVector3Array()
		for p in result:
			var low := p
			var high := p
			low[axis] = center - MIN_BOX_SIZE * 0.5
			high[axis] = center + MIN_BOX_SIZE * 0.5
			spread.append(low)
			spread.append(high)
		result = _snap_unique(spread, 0.001)
	return result


static func _bounds(points: PackedVector3Array) -> AABB:
	var box := AABB(points[0], Vector3.ZERO)
	for p in points:
		box = box.expand(p)
	return box


static func _corners(box: AABB) -> PackedVector3Array:
	var result := PackedVector3Array()
	for i in 8:
		result.append(box.get_endpoint(i).snappedf(0.001))
	return result


## „PackedVector3Array(0.1, 0, 0.2, …)“ wie in .tscn, auf Millimeter.
static func points_text(points: PackedVector3Array) -> String:
	var parts := PackedStringArray()
	for p in points:
		for value: float in [p.x, p.y, p.z]:
			parts.append(number_text(value))
	return "PackedVector3Array(%s)" % ", ".join(parts)


## Text der Wrapper-Szene. box nur bei collision == COLLISION_BOX, points
## (#168) nur bei COLLISION_HULL. model_offset hebt das Modell an
## (Unterkante der Mesh-Grenzen auf y = 0), box und points sind dann schon
## mit angehoben (die Form der Hülle hat deshalb keine position).
## display_name und category_name stehen als Metadaten an der Wurzel
## (META_DISPLAY_NAME, META_CATEGORY_NAME), wenn nicht leer.
static func scene_text(model_path: String, uid: String, node_name: String, collision: StringName,
		box: AABB, ground_snap: bool, model_offset := 0.0, display_name := "", category_name := "",
		points := PackedVector3Array()) -> String:
	var lines := PackedStringArray(["[gd_scene format=3]", ""])
	var uid_part := " uid=\"%s\"" % uid if uid != "" else ""
	lines.append("[ext_resource type=\"PackedScene\"%s path=\"%s\" id=\"1_modell\"]" % [uid_part, model_path])
	if ground_snap:
		lines.append("[ext_resource type=\"Script\" path=\"%s\" id=\"2_snap\"]" % GROUND_SNAP_SCRIPT)
	lines.append("")
	var with_box := collision == COLLISION_BOX
	var with_hull := collision == COLLISION_HULL
	if with_box:
		lines.append("[sub_resource type=\"BoxShape3D\" id=\"BoxShape3D_kiste\"]")
		lines.append("size = %s" % vector_text(box.size))
		lines.append("")
	elif with_hull:
		lines.append("[sub_resource type=\"ConvexPolygonShape3D\" id=\"ConvexPolygonShape3D_huelle\"]")
		lines.append("points = %s" % points_text(points))
		lines.append("")
	lines.append("[node name=\"%s\" type=\"Node3D\"]" % node_name)
	if ground_snap:
		lines.append("script = ExtResource(\"2_snap\")")
	if display_name != "":
		lines.append("metadata/%s = %s" % [META_DISPLAY_NAME, var_to_str(display_name)])
	if category_name != "":
		lines.append("metadata/%s = %s" % [META_CATEGORY_NAME, var_to_str(category_name)])
	lines.append("")
	lines.append("[node name=\"%s\" parent=\".\" instance=ExtResource(\"1_modell\")]" % MODEL_NODE)
	if not is_zero_approx(model_offset):
		lines.append("position = %s" % vector_text(Vector3(0, model_offset, 0)))
	if with_box or with_hull:
		lines.append("")
		lines.append("[node name=\"%s\" type=\"StaticBody3D\" parent=\".\"]" % COLLISION_NODE)
		lines.append("collision_layer = %d" % WORLD_LAYER)
		lines.append("collision_mask = 0")
		lines.append("")
		lines.append("[node name=\"%s\" type=\"CollisionShape3D\" parent=\"%s\"]" % [SHAPE_NODE, COLLISION_NODE])
		if with_box:
			lines.append("position = %s" % vector_text(box.get_center()))
			lines.append("shape = SubResource(\"BoxShape3D_kiste\")")
		else:
			lines.append("shape = SubResource(\"ConvexPolygonShape3D_huelle\")")
	lines.append("")
	return "\n".join(lines)


## Formular prüfen. form = {"model": .glb-Pfad, "name": Anzeigename,
## "category": Ordnername (schon als ID), optional "category_name":
## eingetippter Name einer neuen Kategorie, "collision": COLLISION_BOX,
## COLLISION_HULL (#168) oder COLLISION_NONE, "ground_snap": bool}. Ergebnis: Grund oder "".
static func validate(form: Dictionary, root_dir: String, catalog: AssetCatalog = null) -> String:
	var model := String(form.get("model", ""))
	if model == "":
		return NO_MODEL
	if not is_imported(model):
		return NOT_IMPORTED
	var used := user_of(model, root_dir)
	if used != "":
		return MODEL_USED % BuildSaver.display_path(used)
	if String(form.get("name", "")).strip_edges() == "":
		return NO_NAME
	var id := id_from_name(String(form.get("name", "")))
	if id == "":
		return BAD_NAME
	if id_from_name(String(form.get("category", ""))) == "":
		return NO_CATEGORY
	var other := id_user(id, taken_ids(root_dir, catalog))
	if other != "":
		return ID_TAKEN % [id, BuildSaver.display_path(other)]
	return ""


## Wrapper-Szene anlegen. Ergebnis {"ok": bool, "path": Szene oder "",
## "error": Grund oder ""}. Nichts wird überschrieben; schlägt das Probeladen
## fehl, wird die neue Datei wieder entfernt.
static func create(form: Dictionary, root_dir: String, catalog: AssetCatalog = null) -> Dictionary:
	var error := validate(form, root_dir, catalog)
	if error != "":
		return {"ok": false, "path": "", "error": error}
	var model := String(form["model"])
	var id := id_from_name(String(form["name"]))
	var category := id_from_name(String(form["category"]))
	var collision: StringName = form.get("collision", COLLISION_BOX)
	var box := AABB()
	var points := PackedVector3Array()
	# Unterkante der Mesh-Grenzen auf y = 0: das Modell steht auf dem Boden.
	var measured := measure(model)
	var offset := ground_offset(measured)
	if collision == COLLISION_BOX:
		if measured.size == Vector3.ZERO:
			return {"ok": false, "path": "", "error": NO_MESH}
		box = collision_box(AABB(measured.position + Vector3(0, offset, 0), measured.size))
	elif collision == COLLISION_HULL:
		points = hull_points(model, offset) if measured.size != Vector3.ZERO else PackedVector3Array()
		if points.is_empty():
			return {"ok": false, "path": "", "error": NO_MESH}
	var uid := import_uid(model)
	_register_uid(uid, model)
	var category_name := String(form.get("category_name", "")).strip_edges()
	var text := scene_text(model, uid, node_name_for_id(id), collision, box, bool(form.get("ground_snap", true)),
			offset, String(form["name"]).strip_edges(), category_name, points)
	var path := scene_path_for(root_dir, category, id)
	if FileAccess.file_exists(path):
		return {"ok": false, "path": "", "error": ID_TAKEN % [id, BuildSaver.display_path(path)]}
	var dir := path.get_base_dir()
	var made_dir := not DirAccess.dir_exists_absolute(dir)
	if made_dir:
		DirAccess.make_dir_recursive_absolute(dir)
	var write_error := _write_new(path, text)
	if write_error == "":
		var scene := ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_REPLACE) as PackedScene
		if scene == null or not scene.can_instantiate():
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
			write_error = NOT_LOADABLE % BuildSaver.display_path(path)
	if write_error != "":
		if made_dir and DirAccess.get_files_at(dir).is_empty():
			DirAccess.remove_absolute(ProjectSettings.globalize_path(dir))
		return {"ok": false, "path": "", "error": write_error}
	return {"ok": true, "path": path, "error": ""}


# --- Wrapper erkennen und löschen (#163, W7b-1) -------------------------------------

## Ist die Szene ein Wrapper aus dem Asset-Manager? Erkannt an der Struktur
## (Antwort 1 in #163): Wurzel Node3D (ohne Skript oder mit ground_snap.gd)
## mit Metadatum META_DISPLAY_NAME (optional META_CATEGORY_NAME), Kind
## MODEL_NODE als Instanz einer .glb und optional COLLISION_NODE
## (StaticBody3D) mit SHAPE_NODE (CollisionShape3D), sonst nichts. Alles
## andere ist eine Handszene (von Hand gebaut).
static func is_wrapper(scene_path: String) -> bool:
	return wrapper_model(scene_path) != ""


## .glb eines Wrappers oder "" (keine Wrapper-Szene).
static func wrapper_model(scene_path: String) -> String:
	if not scene_path.ends_with(".tscn") or not ResourceLoader.exists(scene_path, "PackedScene"):
		return ""
	var scene := ResourceLoader.load(scene_path, "PackedScene") as PackedScene
	if scene == null:
		return ""
	var state := scene.get_state()
	if state.get_node_count() < 2 or state.get_node_type(0) != "Node3D" or state.get_node_instance(0) != null:
		return ""
	var has_name := false
	for i in state.get_node_property_count(0):
		var property := state.get_node_property_name(0, i)
		var value: Variant = state.get_node_property_value(0, i)
		if property == "metadata/" + META_DISPLAY_NAME:
			has_name = String(value) != ""
		elif property == "script":
			if not (value is Script and (value as Script).resource_path == GROUND_SNAP_SCRIPT):
				return ""
		elif property != "metadata/" + META_CATEGORY_NAME:
			return ""
	if not has_name:
		return ""
	var model := ""
	var has_body := false
	var has_shape := false
	for i in range(1, state.get_node_count()):
		var path := String(state.get_node_path(i)).trim_prefix("./")
		var instance := state.get_node_instance(i)
		if path == MODEL_NODE and instance != null and instance.resource_path.get_extension().to_lower() == "glb":
			model = instance.resource_path
		elif path == COLLISION_NODE and instance == null and state.get_node_type(i) == "StaticBody3D":
			has_body = true
		elif path == COLLISION_NODE + "/" + SHAPE_NODE and instance == null \
				and state.get_node_type(i) == "CollisionShape3D":
			has_shape = true
		else:
			return ""
	if has_shape and not has_body:
		return ""
	return model


## Grund, warum der Wrapper nicht gelöscht werden darf, oder "". Gesperrt
## (Antworten in #163): Handszenen und alles außerhalb von root_dir, solange
## der Bau-Modus ungespeicherte Änderungen hat (unsaved), wenn die Szene in
## einem Gebiet steht (usage) oder eine andere .tscn/.tres unter roots auf
## sie verweist.
static func delete_error(scene_path: String, root_dir: String, usage: AssetUsage, unsaved: bool,
		roots: PackedStringArray) -> String:
	var error := delete_precheck(scene_path, root_dir, usage, unsaved)
	if error != "":
		return error
	return references_error(AssetUsage.find_references(scene_path, roots))


## Die schnellen Prüfungen von delete_error (ohne Textsuche in allen Dateien).
static func delete_precheck(scene_path: String, root_dir: String, usage: AssetUsage, unsaved: bool) -> String:
	if not FileAccess.file_exists(scene_path):
		return NOT_FOUND % BuildSaver.display_path(scene_path)
	if not scene_path.begins_with(root_dir.trim_suffix("/") + "/") or not is_wrapper(scene_path):
		return HAND_SCENE_NOT_DELETABLE
	if unsaved:
		return SAVE_FIRST
	if usage != null and usage.is_used(scene_path):
		return IN_USE % usage_text(usage, scene_path)
	return ""


## Sperrgrund aus den Verweisen in anderen Dateien oder "".
static func references_error(references: PackedStringArray) -> String:
	if references.is_empty():
		return ""
	var shown := PackedStringArray()
	for file in references:
		shown.append(BuildSaver.display_path(file))
	return REFERENCED % ", ".join(shown)


## „Startdorf (3), Wolfswiese (2)“.
static func usage_text(usage: AssetUsage, scene_path: String) -> String:
	var parts := PackedStringArray()
	var zones := usage.zones_of(scene_path)
	for zone_path: String in zones:
		parts.append("%s (%d)" % [usage.zone_name(zone_path), zones[zone_path]])
	return ", ".join(parts)


## Wrapper löschen (#163): erst alle Prüfungen wie delete_error, dann die
## alte Fassung über saver sichern (BuildSaver.backup, user://bau_sicherung),
## dann die .tscn entfernen. Die .glb im Eingangsordner bleibt (sie
## erscheint wieder unter „Neues Asset anlegen“). Ein leerer Kategorie-Ordner
## wird mit entfernt. Ergebnis {"ok": bool, "path", "model": .glb, "backup":
## Sicherung oder "", "error": Grund oder ""}.
static func delete(scene_path: String, root_dir: String, usage: AssetUsage, unsaved: bool,
		roots: PackedStringArray, saver: BuildSaver) -> Dictionary:
	var result := {"ok": false, "path": scene_path, "model": "", "backup": "", "error": ""}
	var error := delete_error(scene_path, root_dir, usage, unsaved, roots)
	if error != "":
		result["error"] = error
		return result
	result["model"] = wrapper_model(scene_path)
	var backup := saver.backup(scene_path, FileAccess.get_file_as_string(scene_path))
	if backup == "":
		result["error"] = BACKUP_FAILED % BuildSaver.display_path(saver.backup_dir)
		return result
	result["backup"] = backup
	var err := DirAccess.remove_absolute(ProjectSettings.globalize_path(scene_path))
	if err != OK:
		result["error"] = REMOVE_FAILED % [BuildSaver.display_path(scene_path), error_string(err)]
		return result
	var dir := scene_path.get_base_dir()
	if dir.begins_with(root_dir.trim_suffix("/") + "/") and DirAccess.get_files_at(dir).is_empty() \
			and DirAccess.get_directories_at(dir).is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(dir))
	result["ok"] = true
	return result


# --- Wrapper bearbeiten (#167, W7b-2) -----------------------------------------------

## Werte einer Wrapper-Szene: {"name": Metadatum anzeigename,
## "category_name": Metadatum kategoriename oder "", "model": .glb,
## "model_uid": uid aus der ext_resource der .glb oder "", "scene_uid": uid
## der Szene selbst (Kopfzeile) oder "", "node_name": Knotenname der Wurzel,
## "model_offset": position.y von MODEL_NODE, "collision": COLLISION_BOX /
## COLLISION_HULL / COLLISION_NONE, "box": AABB der vorhandenen Kiste (Mitte
## = position von SHAPE_NODE, Größe aus BoxShape3D; ohne Kiste AABB()),
## "points": Punkte der vorhandenen Hülle in Wrapper-Koordinaten (#168; eine
## position von SHAPE_NODE ist eingerechnet; ohne Hülle leer), "ground_snap":
## ground_snap.gd an der Wurzel}. Keine Wrapper-Szene: {}.
static func read_wrapper(scene_path: String) -> Dictionary:
	var model := wrapper_model(scene_path)
	if model == "":
		return {}
	var state := (ResourceLoader.load(scene_path, "PackedScene") as PackedScene).get_state()
	var result := {"name": "", "category_name": "", "model": model, "model_uid": "", "scene_uid": "",
			"node_name": String(state.get_node_name(0)), "model_offset": 0.0, "collision": COLLISION_NONE,
			"box": AABB(), "points": PackedVector3Array(), "ground_snap": false}
	for i in state.get_node_property_count(0):
		var property := state.get_node_property_name(0, i)
		var value: Variant = state.get_node_property_value(0, i)
		if property == "metadata/" + META_DISPLAY_NAME:
			result["name"] = String(value)
		elif property == "metadata/" + META_CATEGORY_NAME:
			result["category_name"] = String(value)
		elif property == "script":
			result["ground_snap"] = true
	var center := Vector3.ZERO
	var size := Vector3.ZERO
	var points := PackedVector3Array()
	for i in range(1, state.get_node_count()):
		var path := String(state.get_node_path(i)).trim_prefix("./")
		for p in state.get_node_property_count(i):
			var property := state.get_node_property_name(i, p)
			var value: Variant = state.get_node_property_value(i, p)
			if path == MODEL_NODE and property == "position" and value is Vector3:
				result["model_offset"] = (value as Vector3).y
			elif path == COLLISION_NODE + "/" + SHAPE_NODE:
				if property == "position" and value is Vector3:
					center = value
				elif property == "shape" and value is BoxShape3D:
					size = (value as BoxShape3D).size
					result["collision"] = COLLISION_BOX
				elif property == "shape" and value is ConvexPolygonShape3D:
					points = (value as ConvexPolygonShape3D).points
					result["collision"] = COLLISION_HULL
	if result["collision"] == COLLISION_BOX:
		result["box"] = AABB(center - size * 0.5, size)
	elif result["collision"] == COLLISION_HULL:
		var placed := PackedVector3Array()
		for p in points:
			placed.append((p + center).snappedf(0.001))
		result["points"] = placed
	# uids stehen nur im Text (Kopfzeile der Szene, ext_resource der .glb).
	for line in FileAccess.get_file_as_string(scene_path).split("\n"):
		if line.begins_with("[gd_scene"):
			result["scene_uid"] = String(SceneTextPatcher.header_attributes(line).get("uid", ""))
		elif line.begins_with("[ext_resource"):
			var attrs := SceneTextPatcher.header_attributes(line)
			if String(attrs.get("path", "")) == model:
				result["model_uid"] = String(attrs.get("uid", ""))
		elif line.begins_with("[node"):
			break
	return result


## "" oder „Nicht bearbeitbar: Hand angepasst (…).“. Standardform (Antwort 2
## in #167): MODEL_NODE hat höchstens position (nur y), COLLISION_NODE ist
## ein StaticBody3D mit Ebene 1 und Maske 0, SHAPE_NODE eine
## CollisionShape3D mit BoxShape3D oder (seit #168) ConvexPolygonShape3D
## (nur position und shape); keine Gruppen, Signalverbindungen oder
## bearbeitbaren Kinder. Alles andere (z. B. eine SphereShape3D) würde beim
## Neuschreiben verloren gehen.
static func standard_form_error(scene_path: String) -> String:
	if not is_wrapper(scene_path):
		return HAND_SCENE_NOT_EDITABLE
	var state := (ResourceLoader.load(scene_path, "PackedScene") as PackedScene).get_state()
	var found := PackedStringArray()
	if state.get_connection_count() > 0:
		found.append("Signalverbindung")
	var text := FileAccess.get_file_as_string(scene_path)
	if text.contains("\n[editable"):
		found.append("bearbeitbare Kinder")
	var has_mask := false
	for i in state.get_node_count():
		var path := String(state.get_node_path(i)).trim_prefix("./")
		var label := "Wurzel" if i == 0 else path.get_file()
		if not state.get_node_groups(i).is_empty():
			found.append("%s: Gruppe" % label)
		if i == 0:
			continue
		for p in state.get_node_property_count(i):
			var property := state.get_node_property_name(i, p)
			var value: Variant = state.get_node_property_value(i, p)
			var ok := false
			if path == MODEL_NODE:
				ok = property == "position" and value is Vector3 and is_zero_approx((value as Vector3).x) \
						and is_zero_approx((value as Vector3).z)
			elif path == COLLISION_NODE:
				if property == "collision_layer":
					ok = int(value) == WORLD_LAYER
				elif property == "collision_mask":
					ok = int(value) == 0
					has_mask = true
			elif path == COLLISION_NODE + "/" + SHAPE_NODE:
				ok = property == "position" or (property == "shape"
						and (value is BoxShape3D or value is ConvexPolygonShape3D))
			if not ok:
				found.append("%s: %s" % [label, property])
		if path == COLLISION_NODE + "/" + SHAPE_NODE and not _has_property(state, i, "shape"):
			found.append("%s: keine Form" % label)
	if _node_index(state, COLLISION_NODE) >= 0:
		if not has_mask:
			found.append("%s: collision_mask" % COLLISION_NODE)
		if _node_index(state, COLLISION_NODE + "/" + SHAPE_NODE) < 0:
			found.append("%s ohne %s" % [COLLISION_NODE, SHAPE_NODE])
	if found.is_empty():
		return ""
	return HAND_MODIFIED % ", ".join(found)


## Sperrgrund, der das ganze Formular „Bearbeiten“ sperrt (Datei fehlt,
## Handszene, Hand angepasst), oder "".
static func edit_lock(scene_path: String, root_dir: String) -> String:
	if not FileAccess.file_exists(scene_path):
		return NOT_FOUND % BuildSaver.display_path(scene_path)
	if not scene_path.begins_with(root_dir.trim_suffix("/") + "/"):
		return HAND_SCENE_NOT_EDITABLE
	return standard_form_error(scene_path)


## Anzeigename aus einem Eintrag in asset_katalog.tres (entries) für diese
## Szene oder "". Er geht dem Metadatum vor (Antwort 4 in #167).
static func entry_name(scene_path: String, catalog: AssetCatalog) -> String:
	if catalog == null or catalog.data == null:
		return ""
	for entry in catalog.data.entries:
		if entry != null and entry.scene == scene_path and entry.display_name != "":
			return entry.display_name
	return ""


## Grund, warum „Übernehmen“ gesperrt ist, oder "". form = {"name",
## "collision": COLLISION_BOX/COLLISION_HULL/COLLISION_NONE, "ground_snap":
## bool}. Ist
## nichts geändert, NOTHING_CHANGED.
static func edit_error(scene_path: String, form: Dictionary, root_dir: String, catalog: AssetCatalog,
		unsaved: bool) -> String:
	var lock := edit_lock(scene_path, root_dir)
	if lock != "":
		return lock
	if unsaved:
		return EDIT_SAVE_FIRST
	var info := read_wrapper(scene_path)
	var changes := _edit_changes(info, form, scene_path, catalog)
	if changes.has("error"):
		return changes["error"]
	if changes.has("name"):
		var new_name := String(changes["name"])
		if new_name == "":
			return NO_NAME
		if id_from_name(new_name) == "":
			return BAD_NAME
		if catalog != null:
			for item in catalog.get_items():
				if item["path"] != scene_path and String(item["name"]).to_lower() == new_name.to_lower():
					return NAME_TAKEN % [new_name, BuildSaver.display_path(item["path"])]
	if changes.has("collision") and changes["collision"] in [COLLISION_BOX, COLLISION_HULL] \
			and measure(String(info["model"])).size == Vector3.ZERO:
		return NO_MESH
	if changes.is_empty():
		return NOTHING_CHANGED
	return ""


## Was form gegenüber info ändert: {"name"?, "collision"?, "ground_snap"?}
## bzw. {"error": NAME_IN_ENTRY}, wenn der Name trotz Katalog-Eintrag
## geändert werden soll.
static func _edit_changes(info: Dictionary, form: Dictionary, scene_path: String, catalog: AssetCatalog) -> Dictionary:
	var result := {}
	var new_name := String(form.get("name", info["name"])).strip_edges()
	var from_entry := entry_name(scene_path, catalog)
	if from_entry != "":
		if new_name != from_entry and new_name != String(info["name"]):
			return {"error": NAME_IN_ENTRY}
	elif new_name != String(info["name"]):
		result["name"] = new_name
	var collision: StringName = StringName(form.get("collision", info["collision"]))
	if collision != info["collision"]:
		result["collision"] = collision
	var snap := bool(form.get("ground_snap", info["ground_snap"]))
	if snap != bool(info["ground_snap"]):
		result["ground_snap"] = snap
	return result


## Wrapper bearbeiten (#167): prüft wie edit_error, sichert die alte Fassung
## über saver (BuildSaver.backup, user://bau_sicherung), schreibt die Datei
## über scene_text komplett neu (Modellversatz, Kategoriename, Knotenname,
## uids und eine unveränderte Kiste bzw. Hülle aus der Datei; eine neu
## gewählte Hülle wird aus dem Modell berechnet) und lädt sie zur Probe
## mit CACHE_MODE_REPLACE (probe: Callable(path) -> bool, leer = Laden und
## can_instantiate). Schlägt die Probe fehl, wird die alte Fassung
## zurückgeschrieben. Ergebnis {"ok", "path", "backup", "error"}.
static func edit(scene_path: String, form: Dictionary, root_dir: String, catalog: AssetCatalog, unsaved: bool,
		saver: BuildSaver, probe := Callable()) -> Dictionary:
	var result := {"ok": false, "path": scene_path, "backup": "", "error": ""}
	var error := edit_error(scene_path, form, root_dir, catalog, unsaved)
	if error != "":
		result["error"] = error
		return result
	var info := read_wrapper(scene_path)
	var changes := _edit_changes(info, form, scene_path, catalog)
	var display_name := String(changes.get("name", info["name"]))
	var collision: StringName = changes.get("collision", info["collision"])
	var offset := float(info["model_offset"])
	var box: AABB = info["box"]
	if collision == COLLISION_BOX and info["collision"] != COLLISION_BOX:
		# „keine → Kiste“: neu vermessen, mit dem Versatz aus der Datei.
		var measured := measure(String(info["model"]))
		box = collision_box(AABB(measured.position + Vector3(0, offset, 0), measured.size))
	# Hülle bleibt Hülle: die Punkte aus der Datei unverändert zurückschreiben.
	var points: PackedVector3Array = info["points"]
	if collision == COLLISION_HULL and info["collision"] != COLLISION_HULL:
		# Wechsel zu „Genau“: Hülle neu aus dem Modell, mit dem Versatz aus der Datei.
		points = hull_points(String(info["model"]), offset)
		if points.is_empty():
			result["error"] = NO_MESH
			return result
	var text := scene_text(String(info["model"]), String(info["model_uid"]), String(info["node_name"]), collision,
			box, bool(changes.get("ground_snap", info["ground_snap"])), offset, display_name,
			String(info["category_name"]), points)
	if String(info["scene_uid"]) != "":
		text = text.replace("[gd_scene format=3]", "[gd_scene format=3 uid=\"%s\"]" % info["scene_uid"])
	var old_text := FileAccess.get_file_as_string(scene_path)
	var backup := saver.backup(scene_path, old_text)
	if backup == "":
		result["error"] = EDIT_BACKUP_FAILED % BuildSaver.display_path(saver.backup_dir)
		return result
	result["backup"] = backup
	var write_error := _write_replace(scene_path, text)
	if write_error != "":
		result["error"] = write_error
		return result
	var loads := bool(probe.call(scene_path)) if probe.is_valid() else _probe_load(scene_path)
	if not loads:
		_write_replace(scene_path, old_text)
		ResourceLoader.load(scene_path, "PackedScene", ResourceLoader.CACHE_MODE_REPLACE)
		result["error"] = RESTORED % BuildSaver.display_path(scene_path)
		return result
	result["ok"] = true
	return result


## Text einer Wrapper-Szene mit gesetzter (category_name nicht leer) bzw.
## entfernter Zeile metadata/kategoriename an der Wurzel (#169, Kategorie
## wechseln). Kopfzeile samt uid und alle übrigen Zeilen bleiben unverändert;
## eine neue Zeile steht nach metadata/anzeigename, sonst am Ende der Zeilen
## der Wurzel. Ohne Wurzelknoten bleibt der Text, wie er ist.
static func with_category_name(text: String, category_name: String) -> String:
	var lines := text.split("\n")
	var key := "metadata/%s = " % META_CATEGORY_NAME
	var root_start := -1
	var root_end := lines.size()
	for i in lines.size():
		if not lines[i].begins_with("["):
			continue
		if root_start >= 0:
			root_end = i
			break
		if lines[i].begins_with("[node ") and not SceneTextPatcher.header_attributes(lines[i]).has("parent"):
			root_start = i
	if root_start < 0:
		return text
	var existing := -1
	var after_name := -1
	var last_filled := root_start
	for i in range(root_start + 1, root_end):
		if lines[i].begins_with(key):
			existing = i
		elif lines[i].begins_with("metadata/%s = " % META_DISPLAY_NAME):
			after_name = i + 1
		if lines[i].strip_edges() != "":
			last_filled = i
	var new_line := key + var_to_str(category_name)
	if existing >= 0:
		if category_name == "":
			lines.remove_at(existing)
		else:
			lines[existing] = new_line
	elif category_name != "":
		lines.insert(after_name if after_name >= 0 else last_filled + 1, new_line)
	return "\n".join(lines)


## Szene neu laden (Zwischenspeicher ersetzen) und prüfen, ob sie sich
## instanziieren lässt.
static func _probe_load(scene_path: String) -> bool:
	var scene := ResourceLoader.load(scene_path, "PackedScene", ResourceLoader.CACHE_MODE_REPLACE) as PackedScene
	return scene != null and scene.can_instantiate()


static func _node_index(state: SceneState, path: String) -> int:
	for i in range(1, state.get_node_count()):
		if String(state.get_node_path(i)).trim_prefix("./") == path:
			return i
	return -1


static func _has_property(state: SceneState, index: int, property: String) -> bool:
	for p in state.get_node_property_count(index):
		if state.get_node_property_name(index, p) == property:
			return true
	return false


## uid der .glb im laufenden Spiel bekannt machen (ein im Spiel neu
## importiertes Modell kennt die UID-Tabelle des Prozesses noch nicht).
static func _register_uid(uid: String, path: String) -> void:
	if uid == "":
		return
	var id := ResourceUID.text_to_id(uid)
	if id == ResourceUID.INVALID_ID:
		return
	if not ResourceUID.has_id(id):
		ResourceUID.add_id(id, path)


## text in <path>.tmp schreiben und auf path umbenennen (path existiert noch
## nicht). "" oder Grund.
static func _write_new(path: String, text: String) -> String:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return "Datei %s nicht schreibbar." % BuildSaver.display_path(tmp)
	f.store_buffer(text.to_utf8_buffer())
	f.close()
	if FileAccess.get_file_as_bytes(tmp) != text.to_utf8_buffer():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return "Datei %s fehlerhaft geschrieben." % BuildSaver.display_path(tmp)
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path))
	if err != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return "Umbenennen fehlgeschlagen (%s)." % error_string(err)
	return ""


## Wie _write_new, ersetzt aber eine vorhandene Datei (#167, Bearbeiten):
## erst <path>.tmp schreiben und prüfen, dann über path umbenennen.
static func _write_replace(path: String, text: String) -> String:
	if not FileAccess.file_exists(path):
		return NOT_FOUND % BuildSaver.display_path(path)
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return "Datei %s nicht schreibbar." % BuildSaver.display_path(tmp)
	f.store_buffer(text.to_utf8_buffer())
	f.close()
	if FileAccess.get_file_as_bytes(tmp) != text.to_utf8_buffer():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return "Datei %s fehlerhaft geschrieben." % BuildSaver.display_path(tmp)
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path))
	if err != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return "Umbenennen fehlgeschlagen (%s)." % error_string(err)
	return ""
