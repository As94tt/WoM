class_name AssetUsage
extends RefCounted
## „Wo benutzt?“ des Asset-Managers (Ticket #163, W7b-1): ein Index über alle
## Gebiets-Szenen, in einem Durchgang aus dem Text gelesen (nichts wird
## instanziert, keine Skripte laufen):
## - Jede Gebiets-Szene wird einmal gelesen; ihre ext_resource-Zeilen ergeben
##   „id → Pfad“.
## - Gezählt werden die Knotenzeilen mit instance=ExtResource("id"), je
##   Szenenpfad und Gebiet. Ein Haus, das 6-mal im Startdorf steht, zählt 6.
## - Der Gebietsname kommt aus den Gebietsdaten der Wurzel
##   (data = ExtResource(…) → ZoneData.display_name), sonst aus dem Dateinamen.
##
## Gezählt wird der gespeicherte Stand der Dateien. Ungespeicherte Änderungen
## des Bau-Modus nennt BuildChanges.unsaved_scene_counts dazu.
##
## Die Gebiete sind die Szenen unter AssetCatalogData.zones_dir (Standard
## res://scenes/world/zones). resolver bildet eine Gebiets-Szene auf die Datei
## ab, die gelesen wird (wie BuildSaver.path_resolver: Tests und die Tour
## lesen Kopien unter user://).
##
## find_references sucht zusätzlich in allen .tscn/.tres (andere Szenen,
## Katalog-Einträge) nach dem Pfad; das braucht erst das Löschen.

## Gebiets-Szene → Datei, die gelesen wird.
var resolver: Callable = func(zone_path: String) -> String: return zone_path

## Gebiets-Szenen in Lesereihenfolge.
var _zones := PackedStringArray()
## Szenenpfad → {Gebiets-Szene → Anzahl}
var _counts: Dictionary = {}
## Gebiets-Szene → Anzeigename
var _zone_names: Dictionary = {}


## Index über die Gebiets-Szenen unter zones_dir aufbauen.
static func scan(zones_dir: String, path_resolver := Callable()) -> AssetUsage:
	return scan_zones(zones_in(zones_dir), path_resolver)


## Index über eine Liste von Gebiets-Szenen aufbauen.
static func scan_zones(zone_paths: PackedStringArray, path_resolver := Callable()) -> AssetUsage:
	var usage := AssetUsage.new()
	if path_resolver.is_valid():
		usage.resolver = path_resolver
	usage._scan(zone_paths)
	return usage


## Alle Gebiets-Szenen unter zones_dir (rekursiv, sortiert).
static func zones_in(zones_dir: String) -> PackedStringArray:
	if zones_dir == "" or not DirAccess.dir_exists_absolute(zones_dir):
		return PackedStringArray()
	return AssetCatalog._scenes_in(zones_dir)


## Instanzen je Szenenpfad im Text einer Szene: {Szenenpfad → Anzahl}.
static func count_instances(text: String) -> Dictionary:
	var ids := ext_resource_paths(text)
	var result := {}
	for line in text.split("\n"):
		line = line.strip_edges(false, true)
		if not line.begins_with("[node "):
			continue
		var instance := String(SceneTextPatcher.header_attributes(line).get("instance", ""))
		if instance == "":
			continue
		for id in SceneTextPatcher._ext_ids_in(instance):
			if ids.has(id):
				result[ids[id]] = int(result.get(ids[id], 0)) + 1
	return result


## ext_resource-Zeilen eines Szenentexts: {id → Pfad}.
static func ext_resource_paths(text: String) -> Dictionary:
	var result := {}
	for line in text.split("\n"):
		line = line.strip_edges(false, true)
		if not line.begins_with("[ext_resource "):
			continue
		var attrs := SceneTextPatcher.header_attributes(line)
		if attrs.has("id") and attrs.has("path"):
			result[String(attrs["id"])] = String(attrs["path"])
	return result


## Anzeigename eines Gebiets aus seinem Text: Gebietsdaten der Wurzel
## (data = ExtResource(…), ZoneData.display_name), sonst der Dateiname.
static func zone_name_from_text(text: String, zone_path: String) -> String:
	var ids := ext_resource_paths(text)
	var in_root := false
	for line in text.split("\n"):
		line = line.strip_edges(false, true)
		if line.begins_with("["):
			if in_root:
				break
			in_root = line.begins_with("[node ") and not SceneTextPatcher.header_attributes(line).has("parent")
			continue
		if in_root and line.begins_with("data = "):
			for id in SceneTextPatcher._ext_ids_in(line):
				if ids.has(id) and ResourceLoader.exists(ids[id]):
					var data := load(ids[id]) as ZoneData
					if data != null and data.display_name != "":
						return data.display_name
	return zone_path.get_file().get_basename()


## Gebiets-Szenen in Lesereihenfolge.
func get_zones() -> PackedStringArray:
	return _zones


## Anzeigename eines Gebiets.
func zone_name(zone_path: String) -> String:
	return _zone_names.get(zone_path, zone_path.get_file().get_basename())


## Gesetzte Exemplare einer Szene je Gebiet: {Gebiets-Szene → Anzahl}, nur
## Gebiete mit mindestens einem, in Lesereihenfolge.
func zones_of(scene_path: String) -> Dictionary:
	var counts: Dictionary = _counts.get(scene_path, {})
	var result := {}
	for zone_path in _zones:
		if int(counts.get(zone_path, 0)) > 0:
			result[zone_path] = counts[zone_path]
	return result


## Gesetzte Exemplare einer Szene über alle Gebiete.
func total(scene_path: String) -> int:
	var sum := 0
	for count: int in (_counts.get(scene_path, {}) as Dictionary).values():
		sum += count
	return sum


## Ist die Szene in irgendeinem Gebiet gesetzt?
func is_used(scene_path: String) -> bool:
	return total(scene_path) > 0


## Alle gezählten Szenenpfade (sortiert).
func get_scenes() -> PackedStringArray:
	var result := PackedStringArray(_counts.keys())
	result.sort()
	return result


func _scan(zone_paths: PackedStringArray) -> void:
	_zones = zone_paths.duplicate()
	_counts.clear()
	_zone_names.clear()
	for zone_path in _zones:
		var file := String(resolver.call(zone_path))
		var text := FileAccess.get_file_as_string(file) if FileAccess.file_exists(file) else ""
		_zone_names[zone_path] = zone_name_from_text(text, zone_path)
		var counts := count_instances(text)
		for scene_path: String in counts:
			(_counts.get_or_add(scene_path, {}) as Dictionary)[zone_path] = counts[scene_path]


# --- Verweise in anderen Dateien (Löschen) ------------------------------------------

## Alle .tscn/.tres unter den Ordnern roots (rekursiv, ohne versteckte
## Ordner wie .godot), die den Pfad scene_path in Anführungszeichen enthalten
## (ext_resource path="…", Katalog-Eintrag scene = "…"), außer den Dateien in
## exclude. Sortiert, ohne Doppelte.
static func find_references(scene_path: String, roots: PackedStringArray,
		exclude: PackedStringArray = PackedStringArray()) -> PackedStringArray:
	var needle := "\"%s\"" % scene_path
	var result := PackedStringArray()
	for root in roots:
		for file in _text_resources_in(root):
			if file == scene_path or exclude.has(file) or result.has(file):
				continue
			if FileAccess.get_file_as_string(file).contains(needle):
				result.append(file)
	result.sort()
	return result


## .tscn und .tres unter dir (rekursiv), ohne Ordner, die mit „.“ beginnen.
static func _text_resources_in(dir: String) -> PackedStringArray:
	var result := PackedStringArray()
	if not DirAccess.dir_exists_absolute(dir):
		return result
	for f in DirAccess.get_files_at(dir):
		var ext := f.get_extension().to_lower()
		if ext == "tscn" or ext == "tres":
			result.append(dir.path_join(f))
	for sub in DirAccess.get_directories_at(dir):
		if not sub.begins_with("."):
			result.append_array(_text_resources_in(dir.path_join(sub)))
	return result
