class_name BuildSaver
extends RefCounted
## Speichern des Weltenbauers in die Gebiets-Szenen (Ticket #132, W1c). Je
## Gebiet (Antworten in #132, Frage 3):
## 1. Text im Speicher patchen (SceneTextPatcher), mit Schutz vor veralteter
##    Datei (Frage 2).
## 2. Prüfung 1: gleiche Zeilen bis auf die erwarteten.
## 3. Prüfung 2: Kopie unter user:// als PackedScene laden, can_instantiate(),
##    gleiche Knotenzahl wie das Original und die Soll-Werte der geänderten
##    Knoten (instanziert wird nicht, damit keine Skripte laufen).
## 4. Alte Fassung nach user://bau_sicherung/<name>-<Zeit>.tscn kopieren
##    (letzte 5 je Gebiet, außerhalb des Repos).
## 5. <name>.tscn.tmp im selben Ordner schreiben (endet nicht auf .tscn, der
##    Editor sieht sie nicht) und über das Original umbenennen.
## 6. Szene im Ressourcen-Cache neu laden (CACHE_MODE_REPLACE, Frage 7), damit
##    ein erneutes Betreten der Welt im selben Prozess die neue Stelle zeigt.
## Schlägt eine Stufe fehl, bleibt das Original unverändert und das Ergebnis
## nennt den Grund. mark_saved ruft der Aufrufer (BuildMode) nur bei Erfolg.
##
## Tests und die Bildschirmfoto-Tour leiten das Schreiben über path_resolver
## auf Kopien unter user:// um; echte Gebiets-Szenen fassen sie nie an.

## Gebiets-Szene (Schlüssel aus BuildChanges) → Datei, in die geschrieben
## wird. Standard: dieselbe Datei.
var path_resolver: Callable = func(zone_path: String) -> String: return zone_path
## Sicherungen der alten Fassungen.
var backup_dir := "user://bau_sicherung"
## Wie viele Sicherungen je Gebiet bleiben.
var backup_keep := 5
## Ablage für das Probeladen (Prüfung 2).
var check_dir := "user://bau_pruefung"
## Editor-Layout mit den offenen Szenen (Hinweis, Frage 5).
var editor_layout_path := "res://.godot/editor/editor_layout.cfg"
## Szene nach dem Schreiben im Cache neu laden.
var refresh_cache := true


## Ein Gebiet speichern. changes wie BuildChanges.get_changes(zone_path),
## seit #106 zusätzlich gesetzte (added, BuildChanges.get_added) und
## gelöschte Objekte (removed, BuildChanges.get_removed), seit #107
## geänderte Eigenschaften (properties, BuildChanges.get_property_changes,
## z. B. der Radius eines Spawnbereichs). dry_run (#107): nur patchen und
## prüfen (Stufen 1–3), nichts schreiben (Trockenlauf vor dem gemeinsamen
## Speichern von Tabellen und Szenen). Seit #146 routes: Wegpunkte schon
## gespeicherter Spawnbereiche (BuildChanges.get_route_changes).
## Ergebnis: {"ok": bool, "zone_path", "file": geschriebene Datei, "count":
## Anzahl Objekte, "error": Grund oder "", "stale": bool, "editor_open": bool,
## "backup": Pfad der Sicherung oder ""}.
func save_zone(zone_path: String, changes: Array, added: Array = [], removed: Array = [],
		properties: Array = [], dry_run := false, routes: Array = []) -> Dictionary:
	var file: String = path_resolver.call(zone_path)
	var nodes: Dictionary = {}
	for entry: Dictionary in changes + added + removed + properties + routes:
		nodes[entry.get("node_path", "")] = true
	var result := {"ok": false, "zone_path": zone_path, "file": file,
			"count": nodes.size(), "error": "",
			"stale": false, "editor_open": is_open_in_editor(zone_path), "backup": ""}
	if result["count"] == 0:
		result["ok"] = true
		return result
	if not FileAccess.file_exists(file):
		result["error"] = "Datei nicht gefunden"
		return result
	var bytes := FileAccess.get_file_as_bytes(file)
	var old_text := bytes.get_string_from_utf8()
	if old_text.to_utf8_buffer() != bytes:
		result["error"] = "Datei ist kein reiner UTF-8-Text"
		return result
	# 1. Patchen.
	var patched := SceneTextPatcher.patch(old_text, changes, added, removed, properties, routes)
	if not patched["ok"]:
		result["error"] = patched["error"]
		result["stale"] = patched["stale"]
		return result
	var new_text: String = patched["text"]
	# 2. Zeilenprüfung.
	var line_error := SceneTextPatcher.verify_lines(old_text, new_text, patched["changed_lines"],
			patched["inserted_lines"], patched["removed_lines"])
	if line_error != "":
		result["error"] = "Prüfung fehlgeschlagen: %s" % line_error
		return result
	# 3. Probeladen.
	var load_error := _verify_load(file, old_text, new_text, patched)
	if load_error != "":
		result["error"] = "Prüfung fehlgeschlagen: %s" % load_error
		return result
	if dry_run or new_text == old_text:
		result["ok"] = true
		return result
	# 4. Sicherung der alten Fassung.
	var backup := _backup(file, old_text)
	if backup == "":
		result["error"] = "Sicherung unter %s nicht möglich" % backup_dir
		return result
	result["backup"] = backup
	# 5. Temp-Datei und Umbenennen.
	var write_error := _write_and_replace(file, new_text)
	if write_error != "":
		result["error"] = write_error
		return result
	result["ok"] = true
	# 6. Cache neu laden.
	if refresh_cache:
		refresh_cached_scene(file)
	return result


## Sicherung zurückspielen (#107: gemeinsames Speichern, ein späterer
## Schritt ist fehlgeschlagen). "" oder Grund.
func restore(file: String, backup: String) -> String:
	if backup == "" or not FileAccess.file_exists(backup):
		return "Sicherung %s fehlt" % backup
	var error := _write_and_replace(file, FileAccess.get_file_as_bytes(backup).get_string_from_utf8())
	if error == "" and refresh_cache:
		refresh_cached_scene(file)
	return error


## Szene ist laut Editor-Layout im Godot-Editor offen (nur ein Hinweis: die
## Datei schreibt der Editor beim Speichern seines Layouts, z. B. beim
## Öffnen/Schließen von Szenen und beim Beenden).
func is_open_in_editor(zone_path: String) -> bool:
	if editor_layout_path == "" or not FileAccess.file_exists(editor_layout_path):
		return false
	var config := ConfigFile.new()
	if config.load(editor_layout_path) != OK:
		return false
	var scenes: Variant = config.get_value("EditorNode", "open_scenes", PackedStringArray())
	return scenes is PackedStringArray and (scenes as PackedStringArray).has(zone_path)


## Datei im Ressourcen-Cache neu einlesen, falls sie dort liegt (die
## vorhandene PackedScene wird mit dem neuen Inhalt aufgefrischt).
static func refresh_cached_scene(file: String) -> bool:
	if not ResourceLoader.has_cached(file):
		return false
	return ResourceLoader.load(file, "", ResourceLoader.CACHE_MODE_REPLACE) != null


## Pfad ohne „res://“ für Meldungen, z. B. „scenes/world/zones/wolfswiese.tscn“.
static func display_path(path: String) -> String:
	return path.trim_prefix("res://")


# --- Stufen -------------------------------------------------------------------

## Prüfung 2: alte und neue Fassung als Kopie laden und vergleichen:
## Knotenzahl = alt + gesetzt − gelöscht (node_delta), Soll-Werte der
## geänderten und gesetzten Knoten, gesetzte Knoten sind Instanzen der
## richtigen Szene, gelöschte fehlen (#106).
func _verify_load(file: String, old_text: String, new_text: String, patched: Dictionary) -> String:
	var expected: Dictionary = patched["expected"]
	DirAccess.make_dir_recursive_absolute(check_dir)
	var base := check_dir.path_join(file.get_file().get_basename())
	var old_copy := base + "_vorher.tscn"
	var new_copy := base + "_nachher.tscn"
	if not _write_text(old_copy, old_text) or not _write_text(new_copy, new_text):
		return "Kopie unter %s nicht schreibbar" % check_dir
	var old_scene := ResourceLoader.load(old_copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var new_scene := ResourceLoader.load(new_copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	DirAccess.remove_absolute(old_copy)
	DirAccess.remove_absolute(new_copy)
	if new_scene == null or not new_scene.can_instantiate():
		return "neue Fassung lädt nicht als Szene"
	var delta: int = patched.get("node_delta", 0)
	if old_scene != null and old_scene.get_state().get_node_count() + delta != new_scene.get_state().get_node_count():
		return "Knotenzahl stimmt nicht (%d statt %d)" % [new_scene.get_state().get_node_count(),
				old_scene.get_state().get_node_count() + delta]
	var state := new_scene.get_state()
	for node_path: String in expected:
		var actual := scene_state_value(state, node_path)
		if actual.is_empty():
			return "Knoten %s fehlt in der neuen Fassung" % node_path
		if not SceneTextPatcher.values_near(actual, expected[node_path]):
			return "Knoten %s steht nicht an der Soll-Stelle" % node_path
	var added: Dictionary = patched.get("added_nodes", {})
	for node_path: String in added:
		if added[node_path] != "" and scene_state_instance(state, node_path) != added[node_path]:
			return "Knoten %s ist keine Instanz von %s" % [node_path, display_path(added[node_path])]
	# Neue Knoten mit Skript (#139, Spawnbereiche): Skript stimmt.
	var scripts: Dictionary = patched.get("added_scripts", {})
	for node_path: String in scripts:
		var script: Variant = scene_state_property(state, node_path, "script")
		if not script is Script or (script as Script).resource_path != scripts[node_path]:
			return "Knoten %s hat nicht das Skript %s" % [node_path, display_path(scripts[node_path])]
	for node_path: String in patched.get("removed_nodes", PackedStringArray()):
		if not added.has(node_path) and _state_has_node(state, node_path):
			return "Knoten %s ist noch da" % node_path
	# Reihenfolge der Wegpunkte (#151).
	var orders: Dictionary = patched.get("route_orders", {})
	for route_path: String in orders:
		if scene_state_children(state, route_path) != PackedStringArray(orders[route_path]):
			return "Wegpunkte unter %s stehen nicht in der Soll-Reihenfolge" % route_path
	# Eigenschaften (#107): Soll-Wert in der neuen Fassung. Fehlt die Zeile
	# dort, bleibt der Standardwert (der Patcher lässt sie nur weg, wenn der
	# Soll-Wert der Standardwert ist).
	var properties: Dictionary = patched.get("expected_properties", {})
	for node_path: String in properties:
		if not _state_has_node(state, node_path):
			return "Knoten %s fehlt in der neuen Fassung" % node_path
		for property: String in properties[node_path]:
			var actual: Variant = scene_state_property(state, node_path, property)
			if actual != null and not SceneTextPatcher.property_values_near(actual, properties[node_path][property]):
				return "Knoten %s: %s hat nicht den Soll-Wert" % [node_path, property]
	return ""


## Namen der direkten Kinder von node_path in einem SceneState, in
## Reihenfolge (#151).
static func scene_state_children(state: SceneState, node_path: String) -> PackedStringArray:
	var result := PackedStringArray()
	for idx in state.get_node_count():
		var path := String(state.get_node_path(idx)).trim_prefix("./")
		if path.get_base_dir() == node_path and path != node_path:
			result.append(path.get_file())
	return result


## Wert einer Eigenschaft eines Knotens aus einem SceneState oder null
## (Zeile fehlt bzw. Knoten fehlt).
static func scene_state_property(state: SceneState, node_path: String, property: String) -> Variant:
	for idx in state.get_node_count():
		if String(state.get_node_path(idx)).trim_prefix("./") != node_path:
			continue
		for p in state.get_node_property_count(idx):
			if state.get_node_property_name(idx, p) == StringName(property):
				return state.get_node_property_value(idx, p)
		return null
	return null


## Szene, deren Instanz der Knoten ist ("" = keine Instanz oder fehlt).
static func scene_state_instance(state: SceneState, node_path: String) -> String:
	for idx in state.get_node_count():
		if String(state.get_node_path(idx)).trim_prefix("./") == node_path:
			var scene := state.get_node_instance(idx)
			return scene.resource_path if scene != null else ""
	return ""


static func _state_has_node(state: SceneState, node_path: String) -> bool:
	for idx in state.get_node_count():
		if String(state.get_node_path(idx)).trim_prefix("./") == node_path:
			return true
	return false


## Wert {x, z, yaw, scale} eines Knotens aus einem SceneState oder {} (fehlt).
static func scene_state_value(state: SceneState, node_path: String) -> Dictionary:
	for idx in state.get_node_count():
		var path := String(state.get_node_path(idx)).trim_prefix("./")
		if path != node_path:
			continue
		var t := Transform3D.IDENTITY
		for p in state.get_node_property_count(idx):
			var prop := state.get_node_property_name(idx, p)
			if prop == &"transform":
				t = state.get_node_property_value(idx, p)
			elif prop == &"position":
				t.origin = state.get_node_property_value(idx, p)
		return BuildChanges.make_value(t.origin.x, t.origin.z, BuildSelection.yaw_of(t.basis),
				BuildSelection.scale_of(t.basis))
	return {}


## Fassung einer Datei vor dem Löschen sichern (#163, Asset-Manager), wie
## beim Speichern unter backup_dir. Pfad der Sicherung oder "".
func backup(file: String, old_text: String) -> String:
	return _backup(file, old_text)


## Alte Fassung sichern, älteste über backup_keep löschen. Pfad oder "".
func _backup(file: String, old_text: String) -> String:
	if DirAccess.make_dir_recursive_absolute(backup_dir) != OK and not DirAccess.dir_exists_absolute(backup_dir):
		return ""
	var name := file.get_file().get_basename()
	var stamp := Time.get_datetime_string_from_system(false, true).replace("-", "").replace(":", "").replace(" ", "-")
	# Name <gebiet>-JJJJMMTT-HHMMSS-NN.tscn: sortiert nach Zeit, NN zählt
	# Speichervorgänge in derselben Sekunde.
	# Nummer nach der höchsten vorhandenen derselben Sekunde (ältere können
	# schon weggeräumt sein).
	var n := 1
	for f in list_backups(name):
		if f.begins_with("%s-%s-" % [name, stamp]):
			n = maxi(n, f.get_basename().get_slice("-", f.get_basename().get_slice_count("-") - 1).to_int() + 1)
	var target := backup_dir.path_join("%s-%s-%02d.tscn" % [name, stamp, n])
	if not _write_text(target, old_text):
		return ""
	var backups := list_backups(name)
	while backups.size() > backup_keep:
		DirAccess.remove_absolute(backup_dir.path_join(backups[0]))
		backups.remove_at(0)
	return target


## Sicherungen eines Gebiets (Dateinamen, älteste zuerst).
func list_backups(scene_name: String) -> PackedStringArray:
	var result := PackedStringArray()
	for f in DirAccess.get_files_at(backup_dir):
		if f.begins_with(scene_name + "-") and f.ends_with(".tscn"):
			result.append(f)
	result.sort()
	return result


## new_text in <file>.tmp schreiben und über file umbenennen. "" oder Grund.
func _write_and_replace(file: String, new_text: String) -> String:
	var tmp := file + ".tmp"
	if not _write_text(tmp, new_text):
		return "Temp-Datei %s nicht schreibbar" % display_path(tmp)
	if FileAccess.get_file_as_bytes(tmp) != new_text.to_utf8_buffer():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return "Temp-Datei %s fehlerhaft geschrieben" % display_path(tmp)
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(file))
	if err != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return "Umbenennen fehlgeschlagen (%s)" % error_string(err)
	return ""


static func _write_text(path: String, text: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(text.to_utf8_buffer())
	f.close()
	return true
