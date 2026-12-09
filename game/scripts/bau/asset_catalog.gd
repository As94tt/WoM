class_name AssetCatalog
extends RefCounted
## Asset-Katalog des Bau-Modus (Ticket #106, W2a): alle Szenen, die das
## Werkzeug „Objekte“ setzen kann. Eingelesen aus AssetCatalogData
## (res://data/world/asset_katalog.tres):
## - jede .tscn unter root_dir/<kategorie>/ (rekursiv; Kategorie = erster
##   Ordner unter root_dir), neue Dateien erscheinen ohne Code-Änderung,
## - die Szenen aus entries (vorhandene Props an ihrem alten Platz).
## Rohe Modelle (.glb) erscheinen nicht; sie werden vorher in eine Szene mit
## Kollision verpackt.
##
## Ein Eintrag ist ein Dictionary {"path": Szenenpfad, "category": Ordner,
## "name": Anzeigename, "node_name": Knotenname beim Setzen (Dateiname in
## PascalCase), "collision": Kollision auf der Ebene „Welt“ (sonst Hinweis
## „ohne Kollision“), seit #163 "entry": Handeintrag aus entries, "wrapper":
## Wrapper-Szene aus dem Asset-Manager (AssetWrapper.is_wrapper; sonst
## Handszene)}.
##
## Seit #162 tragen Wrapper-Szenen aus dem Asset-Manager ihren Anzeigenamen
## (und bei einer neuen Kategorie deren Namen) als Metadaten an der Wurzel
## (AssetWrapper.META_DISPLAY_NAME, META_CATEGORY_NAME). Der Katalog zeigt
## sie an; Namen aus den Daten (entries, category_names) gehen vor.

## Physik-Ebene „Welt“ (Ebene 1): blockiert Figuren und das NavMesh.
const WORLD_LAYER := 1
const NO_COLLISION_HINT := "ohne Kollision"

var data: AssetCatalogData = null
var _items: Array[Dictionary] = []
var _categories: Array[Dictionary] = []
## Ordner → Kategoriename aus den Metadaten einer Wrapper-Szene (#162).
var _category_labels: Dictionary = {}


## Katalog aus den Daten einlesen.
static func scan(catalog_data: AssetCatalogData) -> AssetCatalog:
	var catalog := AssetCatalog.new()
	catalog.data = catalog_data
	catalog._scan()
	return catalog


## Knotenname für eine Szene: Dateiname in PascalCase („baum_klein.tscn“ →
## „BaumKlein“, „big_tree.tscn“ → „BigTree“).
static func node_name_for(scene_path: String) -> String:
	return scene_path.get_file().get_basename().to_pascal_case()


## Anzeigename aus dem Dateinamen („baum_klein“ → „Baum klein“).
static func display_name_for(scene_path: String) -> String:
	var text := scene_path.get_file().get_basename().replace("_", " ").strip_edges()
	return text.substr(0, 1).to_upper() + text.substr(1) if text != "" else text


## Metadatum key an der Wurzel der Szene (ohne Instanziieren) oder "".
static func scene_root_meta(scene_path: String, key: String) -> String:
	var scene := load(scene_path) as PackedScene
	if scene == null:
		return ""
	var state := scene.get_state()
	if state.get_node_count() == 0:
		return ""
	var property := "metadata/" + key
	for i in state.get_node_property_count(0):
		if state.get_node_property_name(0, i) == property:
			return String(state.get_node_property_value(0, i))
	return ""


## Hat die Szene eine Kollision auf der Ebene „Welt“ (Körper mit Form oder
## CSG-Wurzel mit use_collision)?
static func scene_has_world_collision(scene_path: String) -> bool:
	var scene := load(scene_path) as PackedScene
	if scene == null:
		return false
	var root := scene.instantiate()
	var result := has_world_collision(root)
	root.free()
	return result


## Wie scene_has_world_collision für einen Knoten samt Unterknoten.
static func has_world_collision(root: Node) -> bool:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is CSGShape3D:
			var csg := node as CSGShape3D
			if not csg.get_parent() is CSGShape3D and csg.use_collision \
					and csg.collision_layer & WORLD_LAYER != 0:
				return true
		elif node is CollisionObject3D and (node as CollisionObject3D).collision_layer & WORLD_LAYER != 0:
			for child in node.get_children():
				if child is CollisionShape3D and (child as CollisionShape3D).shape != null \
						and not (child as CollisionShape3D).disabled:
					return true
		stack.append_array(node.get_children())
	return false


## Kategorien in Anzeigereihenfolge: [{"id": Ordner, "name": Anzeigename,
## "count": Anzahl Einträge}, …]; nur Kategorien mit Einträgen.
func get_categories() -> Array[Dictionary]:
	return _categories


## Einträge, nach Anzeigename sortiert; category &"" = alle, search filtert
## nach Name und Pfad (Groß-/Kleinschreibung egal).
func get_items(category: StringName = &"", search := "") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var needle := search.strip_edges().to_lower()
	for item in _items:
		if category != &"" and item["category"] != category:
			continue
		if needle != "" and not (String(item["name"]).to_lower().contains(needle) \
				or String(item["path"]).to_lower().contains(needle)):
			continue
		result.append(item)
	return result


## Eintrag zu einem Szenenpfad oder {}.
func find(scene_path: String) -> Dictionary:
	for item in _items:
		if item["path"] == scene_path:
			return item
	return {}


## Anzeigename einer Kategorie.
func category_name(category: StringName) -> String:
	if data != null and data.category_names.has(category):
		return data.category_names[category]
	if data != null and data.category_names.has(String(category)):
		return data.category_names[String(category)]
	if _category_labels.has(category):
		return _category_labels[category]
	return String(category)


func _scan() -> void:
	_items.clear()
	_category_labels.clear()
	var seen: Dictionary = {}
	if data == null:
		return
	if DirAccess.dir_exists_absolute(data.root_dir):
		var dirs := DirAccess.get_directories_at(data.root_dir)
		for dir in dirs:
			for path in _scenes_in(data.root_dir.path_join(dir)):
				if not seen.has(path):
					seen[path] = true
					_items.append(_make_item(path, StringName(dir), "", false))
	for entry in data.entries:
		if entry != null and seen.has(entry.scene) and entry.display_name != "":
			# Name aus den Daten geht dem Metadatum vor (#167, Antwort 4).
			for item in _items:
				if item["path"] == entry.scene:
					item["name"] = entry.display_name
			continue
		if entry == null or entry.scene == "" or seen.has(entry.scene) or not ResourceLoader.exists(entry.scene):
			continue
		seen[entry.scene] = true
		_items.append(_make_item(entry.scene, entry.category, entry.display_name, true))
	_items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return String(a["name"]).naturalnocasecmp_to(String(b["name"])) < 0)
	_build_categories()


func _make_item(path: String, category: StringName, display_name: String, from_entry: bool) -> Dictionary:
	if display_name == "":
		display_name = scene_root_meta(path, AssetWrapper.META_DISPLAY_NAME)
	var label := scene_root_meta(path, AssetWrapper.META_CATEGORY_NAME)
	if label != "" and not _category_labels.has(category):
		_category_labels[category] = label
	return {"path": path, "category": category,
			"name": display_name if display_name != "" else display_name_for(path),
			"node_name": node_name_for(path), "collision": scene_has_world_collision(path),
			"entry": from_entry, "wrapper": not from_entry and AssetWrapper.is_wrapper(path)}


## Alle Szenen unter dir (rekursiv), sortiert. In exportierten Spielen heißen
## sie *.tscn.remap.
static func _scenes_in(dir: String) -> PackedStringArray:
	var result := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		var file := f.trim_suffix(".remap")
		if file.ends_with(".tscn") and not result.has(dir.path_join(file)):
			result.append(dir.path_join(file))
	for sub in DirAccess.get_directories_at(dir):
		result.append_array(_scenes_in(dir.path_join(sub)))
	result.sort()
	return result


func _build_categories() -> void:
	_categories.clear()
	var counts: Dictionary = {}
	for item in _items:
		counts[item["category"]] = int(counts.get(item["category"], 0)) + 1
	var order: Array[StringName] = []
	if data != null:
		for key: Variant in data.category_names:
			var id := StringName(key)
			if counts.has(id) and not order.has(id):
				order.append(id)
	var rest: Array = counts.keys().filter(func(id: StringName) -> bool: return not order.has(id))
	rest.sort()
	for id: StringName in rest:
		order.append(id)
	for id in order:
		_categories.append({"id": id, "name": category_name(id), "count": counts[id]})
