class_name AssetCategory
extends RefCounted
## „Kategorie wechseln“ des Asset-Managers (Ticket #169, W7b-4): ein Wrapper
## wandert von <root_dir>/<alt>/<id>.tscn nach <root_dir>/<neu>/<id>.tscn,
## und jeder Verweis auf den alten Pfad wird umgeschrieben (Gebiets-Szenen,
## andere Szenen, asset_katalog.tres) – alles oder nichts. Reine Prüfung und
## Textarbeit wie AssetReplace, ohne Szenenbaum; die laufende Welt führt
## BuildMode.change_category nach.
##
## Regeln (Antworten zu #169):
## - Nur Wrapper unter root_dir (AssetWrapper.is_wrapper); Handszenen und
##   Handeinträge sind gesperrt.
## - Gesperrt bei ungespeicherten Änderungen und außerhalb des Editor-Starts
##   bzw. in einer Sitzung (blocked).
## - ID, Dateiname, Knotenname und Anzeigename bleiben; nur der Ordner
##   ändert sich. Eine vorhandene Datei im Ziel bricht ab, nichts wird
##   überschrieben. Ergibt ein neuer Kategoriename einen vorhandenen Ordner,
##   wird dieser genutzt.
## - Umgeschrieben wird jede Fundstelle "<alt>" in .tscn/.tres (nur der Pfad;
##   id= und ein vorhandenes uid= bleiben), in asset_katalog.tres bei einem
##   Eintrag dieses Assets auch category. Eine Fundstelle in .gd, .csv, .cfg
##   oder project.godot oder ein Vorschaubild <id>.png neben der Szene bricht
##   ohne Änderung ab (nicht umschreibbar).
## - Metadatum kategoriename: bei einer bestehenden Zielkategorie entfernt,
##   bei einer neuen auf den eingetippten Namen gesetzt. Trug der Wrapper den
##   Namen seiner alten Kategorie, übernimmt ihn der erste verbleibende
##   Wrapper in Standardform dort (sofern category_names ihn nicht nennt und
##   kein anderer dort einen trägt).
## - Ablauf von move: Prüfung und Trockenlauf, Sicherung aller betroffenen
##   Dateien (BuildSaver.backup), neuer Wrapper, Verweise, Probeladen, alte
##   Datei löschen (leerer Ordner mit). Fehler ab dem Schreiben: alles wird
##   zurückgespielt.

const NO_ASSET := "Kein Asset gewählt."
const HAND_SCENE := "Handszene: Datei von Hand verschieben."
const SAVE_FIRST := "Erst speichern: Kategorie wechseln geht nur ohne ungespeicherte Änderungen."
const NO_CATEGORY := AssetWrapper.NO_CATEGORY
## Ziel = aktuelle Kategorie: „Verschieben“ gesperrt, ohne Meldung im Panel.
const NOTHING_CHANGED := AssetWrapper.NOTHING_CHANGED
const TARGET_EXISTS := "Datei %s gibt es schon: nichts verschoben."
const FIXED_REFERENCES := "Verwendet in %s (nicht umschreibbar): nichts verschoben."
const EXISTING_FOLDER := "Kategorie „%s“ gibt es schon, wird verwendet."
const LABEL_MOVES := "Kategoriename „%s“ geht an %s."
const PREVIEW := "1 Datei wird verschoben, %d %s in %d %s %s umgeschrieben."
const PREVIEW_NONE := "1 Datei wird verschoben, keine Verweise umzuschreiben."
const CHECK_FAILED := "Prüfung fehlgeschlagen (%s): nichts verschoben."
const BACKUP_FAILED := "Sicherung in %s nicht möglich: nichts verschoben."
const NOT_LOADABLE := "%s lässt sich nicht laden"
const ROLLED_BACK := "%s – alles zurückgespielt."
const ROLLBACK_FAILED := "%s – Zurückspielen unvollständig, Sicherungen unter %s."


## Fundstellen eines Wrappers: {"counts": {Datei → Anzahl} (umschreibbar,
## .tscn/.tres unter roots und extra_files), "fixed": PackedStringArray
## (nicht umschreibbar: .gd/.csv/.cfg/project.godot unter roots und ein
## Vorschaubild <id>.png neben der Szene)}.
static func scan(scene_path: String, roots: PackedStringArray,
		extra_files: PackedStringArray = PackedStringArray()) -> Dictionary:
	var fixed := AssetUsage.find_fixed_references(scene_path, roots)
	var thumbnail := scene_path.get_basename() + ".png"
	if FileAccess.file_exists(thumbnail) and not fixed.has(thumbnail):
		fixed.append(thumbnail)
	return {"counts": AssetUsage.reference_counts(scene_path, roots, extra_files), "fixed": fixed}


## Ordner (Kategorie) einer Szene unter root_dir: erster Ordner darunter.
static func category_of(scene_path: String, root_dir: String) -> String:
	var prefix := root_dir.trim_suffix("/") + "/"
	if not scene_path.begins_with(prefix):
		return ""
	var rest := scene_path.trim_prefix(prefix)
	return rest.get_slice("/", 0) if rest.contains("/") else ""


## Prüfung und Vorschau. category: Ordner einer bestehenden Kategorie oder
## "" für „Neue Kategorie …“ mit dem eingetippten Namen category_name.
## scan: Ergebnis von scan(); unsaved: ungespeicherte Änderungen; blocked:
## Sperrgrund des Bau-Modus oder "". Ergebnis: {"ok", "error": Grund oder ""
## (NOTHING_CHANGED: Ziel = aktuelle Kategorie), "text": Vorschau (mehrere
## Zeilen) oder "", "source", "target": neuer Pfad, "category": Zielordner,
## "new_folder": Ordner entsteht neu, "category_name": neues Metadatum am
## verschobenen Wrapper ("" = Zeile entfernen), "files": {Datei → Anzahl},
## "count": Fundstellen zusammen, "heir": Wrapper, der den alten
## Kategorienamen übernimmt, oder "", "heir_name"}.
static func plan(scene_path: String, category: String, category_name: String, root_dir: String, scan_result: Dictionary,
		catalog: AssetCatalog, unsaved: bool, blocked := "") -> Dictionary:
	var result := {"ok": false, "error": "", "text": "", "source": scene_path, "target": "", "category": "",
			"new_folder": false, "category_name": "", "files": {}, "count": 0, "heir": "", "heir_name": ""}
	var root := root_dir.trim_suffix("/")
	if blocked != "":
		return _fail(result, blocked)
	if scene_path == "":
		return _fail(result, NO_ASSET)
	if not FileAccess.file_exists(scene_path):
		return _fail(result, AssetWrapper.NOT_FOUND % BuildSaver.display_path(scene_path))
	if category_of(scene_path, root) == "" or not AssetWrapper.is_wrapper(scene_path):
		return _fail(result, HAND_SCENE)
	if unsaved:
		return _fail(result, SAVE_FIRST)
	var notes := PackedStringArray()
	var folder := category
	var label := ""
	if folder == "":
		var typed := category_name.strip_edges()
		folder = AssetWrapper.id_from_name(typed)
		if folder == "":
			return _fail(result, NO_CATEGORY)
		if DirAccess.dir_exists_absolute(root.path_join(folder)):
			notes.append(EXISTING_FOLDER % folder)
		else:
			label = typed
	var current := category_of(scene_path, root)
	if folder == current:
		return _fail(result, NOTHING_CHANGED)
	var target := AssetWrapper.scene_path_for(root, folder, scene_path.get_file().get_basename())
	if FileAccess.file_exists(target):
		return _fail(result, TARGET_EXISTS % BuildSaver.display_path(target))
	var fixed: PackedStringArray = scan_result.get("fixed", PackedStringArray())
	if not fixed.is_empty():
		var shown := PackedStringArray()
		for file in fixed:
			shown.append(BuildSaver.display_path(file))
		return _fail(result, FIXED_REFERENCES % ", ".join(shown))
	var counts: Dictionary = scan_result.get("counts", {})
	var count := 0
	for file: String in counts:
		count += int(counts[file])
	result["ok"] = true
	result["target"] = target
	result["category"] = folder
	result["new_folder"] = not DirAccess.dir_exists_absolute(root.path_join(folder))
	result["category_name"] = label
	result["files"] = counts.duplicate()
	result["count"] = count
	# Alter Kategoriename (Antwort 6): an den ersten verbleibenden Wrapper.
	var old_label := String(AssetWrapper.read_wrapper(scene_path).get("category_name", ""))
	if old_label != "" and not _named_in_data(catalog, current):
		var heir := label_heir(scene_path, root)
		if heir != "":
			result["heir"] = heir
			result["heir_name"] = old_label
			notes.append(LABEL_MOVES % [old_label, BuildSaver.display_path(heir)])
	var lines := PackedStringArray([preview_text(count, counts.size())])
	lines.append_array(notes)
	result["text"] = "\n".join(lines)
	return result


## „1 Datei wird verschoben, 7 Verweise in 3 Dateien werden umgeschrieben.“
static func preview_text(count: int, files: int) -> String:
	if count == 0:
		return PREVIEW_NONE
	return PREVIEW % [count, "Verweis" if count == 1 else "Verweise", files, "Datei" if files == 1 else "Dateien",
			"wird" if count == 1 else "werden"]


## „7 Verweise in 3 Dateien umgeschrieben“ bzw. „Keine Verweise
## umgeschrieben“ (Meldung nach dem Wechsel).
static func done_text(count: int, files: int) -> String:
	if count == 0:
		return "Keine Verweise umgeschrieben"
	return "%d %s in %d %s umgeschrieben" % [count, "Verweis" if count == 1 else "Verweise", files,
			"Datei" if files == 1 else "Dateien"]


## Wrapper, der den Kategorienamen übernimmt, wenn scene_path seinen Ordner
## verlässt: der erste verbleibende Wrapper in Standardform dort, aber nur,
## wenn keine verbleibende Szene selbst einen Kategorienamen trägt; sonst "".
static func label_heir(scene_path: String, root_dir: String) -> String:
	var folder := category_of(scene_path, root_dir)
	if folder == "":
		return ""
	var rest := PackedStringArray()
	for scene in AssetWrapper.scenes_in(root_dir.trim_suffix("/").path_join(folder)):
		if scene != scene_path:
			rest.append(scene)
	for scene in rest:
		if AssetCatalog.scene_root_meta(scene, AssetWrapper.META_CATEGORY_NAME) != "":
			return ""
	for scene in rest:
		if AssetWrapper.is_wrapper(scene) and AssetWrapper.standard_form_error(scene) == "":
			return scene
	return ""


## Text mit umgeschriebenem Pfad: jede Fundstelle "old_path" wird
## "new_path"; in einer .tres (is_resource) bekommt jeder Abschnitt mit
## scene = "new_path" (Katalog-Eintrag) die Kategorie category.
static func rewrite_text(text: String, old_path: String, new_path: String, category: String,
		is_resource: bool) -> String:
	var result := text.replace("\"%s\"" % old_path, "\"%s\"" % new_path)
	if not is_resource or category == "":
		return result
	var lines := result.split("\n")
	var scene_line := "scene = \"%s\"" % new_path
	var start := 0
	for i in lines.size() + 1:
		if i < lines.size() and not lines[i].begins_with("["):
			continue
		# Abschnitt start … i-1 abgeschlossen.
		var has_scene := false
		for j in range(start, i):
			has_scene = has_scene or lines[j].strip_edges() == scene_line
		if has_scene:
			for j in range(start, i):
				if lines[j].begins_with("category = "):
					lines[j] = "category = &\"%s\"" % category
		start = i
	return "\n".join(lines)


## Kategorie wechseln (alles oder nichts). Parameter wie plan, dazu roots und
## extra_files für die Suche (scan), saver für die Sicherungen
## (BuildSaver.backup) und probe: Callable(path) -> bool (leer =
## Probeladen). Ergebnis: {"ok", "error", "source", "target", "category",
## "files": umgeschriebene Dateien (PackedStringArray), "count", "heir",
## "written": alle geschriebenen Dateien außer dem neuen Wrapper,
## "backups": Sicherungen, "removed_dir": alter Ordner entfernt}.
static func move(scene_path: String, category: String, category_name: String, root_dir: String,
		roots: PackedStringArray, extra_files: PackedStringArray, catalog: AssetCatalog, unsaved: bool,
		saver: BuildSaver, blocked := "", probe := Callable()) -> Dictionary:
	var result := {"ok": false, "error": "", "source": scene_path, "target": "", "category": "",
			"files": PackedStringArray(), "count": 0, "heir": "", "written": PackedStringArray(),
			"backups": PackedStringArray(), "removed_dir": false}
	var checked := plan(scene_path, category, category_name, root_dir, scan(scene_path, roots, extra_files), catalog,
			unsaved, blocked)
	if not checked["ok"]:
		result["error"] = checked["error"]
		return result
	var target := String(checked["target"])
	result["target"] = target
	result["category"] = checked["category"]
	result["count"] = checked["count"]
	result["heir"] = checked["heir"]
	# 1. Neue Texte berechnen und prüfen (nichts wird geschrieben).
	var old_wrapper := FileAccess.get_file_as_string(scene_path)
	var new_wrapper := AssetWrapper.with_category_name(old_wrapper, String(checked["category_name"]))
	var old_texts := {}
	var new_texts := {}
	var reference_files := PackedStringArray()
	for file: String in checked["files"]:
		old_texts[file] = FileAccess.get_file_as_string(file)
		new_texts[file] = rewrite_text(old_texts[file], scene_path, target, String(checked["category"]),
				file.get_extension().to_lower() == "tres")
		reference_files.append(file)
	result["files"] = reference_files
	var heir := String(checked["heir"])
	if heir != "":
		if not old_texts.has(heir):
			old_texts[heir] = FileAccess.get_file_as_string(heir)
		new_texts[heir] = AssetWrapper.with_category_name(new_texts.get(heir, old_texts[heir]),
				String(checked["heir_name"]))
	var check_error := _dry_run(scene_path, target, new_wrapper, old_texts, new_texts, saver)
	if check_error != "":
		result["error"] = CHECK_FAILED % check_error
		return result
	# 2. Sicherung aller betroffenen Dateien.
	var backups := PackedStringArray()
	for file: String in [scene_path] + old_texts.keys():
		var backup := saver.backup(file, old_wrapper if file == scene_path else String(old_texts[file]))
		if backup == "":
			result["error"] = BACKUP_FAILED % BuildSaver.display_path(saver.backup_dir)
			return result
		backups.append(backup)
	result["backups"] = backups
	# 3. Neuer Wrapper, 4. Verweise, Probeladen, 5. alte Datei löschen.
	var dir := target.get_base_dir()
	var made_dir := not DirAccess.dir_exists_absolute(dir)
	if made_dir and DirAccess.make_dir_recursive_absolute(dir) != OK:
		result["error"] = "Ordner %s nicht anlegbar: nichts verschoben." % BuildSaver.display_path(dir)
		return result
	var written := PackedStringArray()
	var error := AssetWrapper._write_new(target, new_wrapper)
	var wrapper_written := error == ""
	# Eine uid im Kopf (vom Godot-Editor) zeigt im laufenden Spiel ab jetzt
	# auf den neuen Pfad; Verweise mit uid= laden sonst die alte Datei.
	var uid := scene_uid(old_wrapper)
	if wrapper_written:
		_point_uid(uid, target)
	if error == "":
		for file: String in new_texts:
			if new_texts[file] == old_texts[file]:
				continue
			error = AssetWrapper._write_replace(file, new_texts[file])
			if error != "":
				break
			written.append(file)
	if error == "":
		for file: String in [target] + Array(written):
			var loads := bool(probe.call(file)) if probe.is_valid() else _probe_load(file, file == target)
			if not loads:
				error = NOT_LOADABLE % BuildSaver.display_path(file)
				break
	if error == "":
		var err := DirAccess.remove_absolute(ProjectSettings.globalize_path(scene_path))
		if err != OK:
			error = AssetWrapper.REMOVE_FAILED % [BuildSaver.display_path(scene_path), error_string(err)]
	if error != "":
		_point_uid(uid, scene_path)
		var failed := _roll_back(target, wrapper_written, made_dir, written, old_texts)
		result["error"] = (ROLLBACK_FAILED % [error, BuildSaver.display_path(saver.backup_dir)]) if failed \
				else ROLLED_BACK % error
		return result
	result["written"] = written
	# Leerer alter Ordner wird entfernt (wie beim Löschen).
	var old_dir := scene_path.get_base_dir()
	if old_dir.begins_with(root_dir.trim_suffix("/") + "/") and DirAccess.get_files_at(old_dir).is_empty() \
			and DirAccess.get_directories_at(old_dir).is_empty():
		result["removed_dir"] = DirAccess.remove_absolute(ProjectSettings.globalize_path(old_dir)) == OK
	# Zwischenspeicher: umgeschriebene Szenen neu einlesen (wie nach dem
	# Speichern), den Erben immer (der Katalog liest seine Metadaten).
	for file in written:
		if file == heir:
			ResourceLoader.load(file, "PackedScene", ResourceLoader.CACHE_MODE_REPLACE)
		elif saver.refresh_cache:
			BuildSaver.refresh_cached_scene(file)
	result["ok"] = true
	return result


## uid aus der Kopfzeile eines Szenentexts („uid://…“) oder "".
static func scene_uid(text: String) -> String:
	for line in text.split("
"):
		if line.begins_with("[gd_scene"):
			return String(SceneTextPatcher.header_attributes(line).get("uid", ""))
		if line.begins_with("["):
			break
	return ""


## Bekannte uid im laufenden Spiel auf path umstellen (unbekannte bleiben
## unbekannt; der Editor führt seine Tabelle beim nächsten Scan selbst nach).
static func _point_uid(uid: String, path: String) -> void:
	if uid == "":
		return
	var id := ResourceUID.text_to_id(uid)
	if id != ResourceUID.INVALID_ID and ResourceUID.has_id(id):
		ResourceUID.set_id(id, path)


static func _fail(result: Dictionary, error: String) -> Dictionary:
	result["ok"] = false
	result["error"] = error
	return result


static func _named_in_data(catalog: AssetCatalog, folder: String) -> bool:
	if catalog == null or catalog.data == null:
		return false
	return catalog.data.category_names.has(folder) or catalog.data.category_names.has(StringName(folder))


## Trockenlauf: geänderte Zeilen der Verweise sind genau die erwarteten (Pfad,
## Kategorie im Katalog-Eintrag, Kategoriename), und der neue Wrapper lädt
## als Kopie unter saver.check_dir. "" oder Grund.
static func _dry_run(scene_path: String, target: String, new_wrapper: String, old_texts: Dictionary,
		new_texts: Dictionary, saver: BuildSaver) -> String:
	for file: String in new_texts:
		var line_error := verify_rewrite(old_texts[file], new_texts[file], scene_path, target)
		if line_error != "":
			return "%s: %s" % [BuildSaver.display_path(file), line_error]
	DirAccess.make_dir_recursive_absolute(saver.check_dir)
	var copy := saver.check_dir.path_join(target.get_file().get_basename() + "_kategorie.tscn")
	var f := FileAccess.open(copy, FileAccess.WRITE)
	if f == null:
		return "Kopie unter %s nicht schreibbar" % saver.check_dir
	f.store_buffer(new_wrapper.to_utf8_buffer())
	f.close()
	var scene := ResourceLoader.load(copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	DirAccess.remove_absolute(copy)
	if scene == null or not scene.can_instantiate():
		return "neuer Wrapper lädt nicht als Szene"
	return ""


## "" oder Grund: neue Fassung = alte bis auf die Zeilen mit dem Pfad (alt →
## neu), category-Zeilen und Zeilen metadata/kategoriename.
static func verify_rewrite(old_text: String, new_text: String, old_path: String, new_path: String) -> String:
	var before := _without_label(old_text)
	var after := _without_label(new_text)
	if before.size() != after.size():
		return "Zeilenzahl stimmt nicht"
	var old_needle := "\"%s\"" % old_path
	var new_needle := "\"%s\"" % new_path
	for i in before.size():
		if before[i] == after[i] or before[i].replace(old_needle, new_needle) == after[i]:
			continue
		if before[i].begins_with("category = ") and after[i].begins_with("category = "):
			continue
		return "unerwartete Änderung in Zeile %d" % (i + 1)
	return ""


static func _without_label(text: String) -> PackedStringArray:
	var result := PackedStringArray()
	var key := "metadata/%s = " % AssetWrapper.META_CATEGORY_NAME
	for line in text.split("\n"):
		if not line.begins_with(key):
			result.append(line)
	return result


## Probeladen einer geschriebenen Datei: Szenen lassen sich instanziieren,
## andere Ressourcen laden. Der neue Wrapper ersetzt dabei den
## Zwischenspeicher, alle übrigen laden ohne ihn.
static func _probe_load(file: String, replace_cache: bool) -> bool:
	var mode := ResourceLoader.CACHE_MODE_REPLACE if replace_cache else ResourceLoader.CACHE_MODE_IGNORE
	if file.get_extension().to_lower() == "tscn":
		var scene := ResourceLoader.load(file, "PackedScene", mode) as PackedScene
		return scene != null and scene.can_instantiate()
	return ResourceLoader.load(file, "", mode) != null


## Fehler nach dem ersten Schreiben: geschriebene Dateien zurück, neuen
## Wrapper und neu angelegten Ordner entfernen. true = etwas blieb zurück.
static func _roll_back(target: String, wrapper_written: bool, made_dir: bool, written: PackedStringArray,
		old_texts: Dictionary) -> bool:
	var failed := false
	for i in range(written.size() - 1, -1, -1):
		var file := written[i]
		if AssetWrapper._write_replace(file, old_texts[file]) != "":
			failed = true
	if wrapper_written and DirAccess.remove_absolute(ProjectSettings.globalize_path(target)) != OK:
		failed = true
	var dir := target.get_base_dir()
	if made_dir and DirAccess.dir_exists_absolute(dir) and DirAccess.get_files_at(dir).is_empty() \
			and DirAccess.get_directories_at(dir).is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(dir))
	return failed
