class_name BuildAssetTool
extends BuildTool
## Werkzeug „Assets“ des Bau-Modus (Ticket #162, W7a, Asset-Manager): aus
## einer .glb im Eingangsordner (AssetCatalogData.inbox_dir, Standard
## res://assets/modelle/) eine Wrapper-Szene unter
## assets/welt/<kategorie>/<id>.tscn anlegen (AssetWrapper). Solange das
## Werkzeug gewählt ist, steht links der Asset-Manager (BuildAssetPanel).
##
## - „Anlegen“ schreibt nur die Wrapper-Szene, nie eine Gebiets-Szene, und
##   kommt nicht in den Verlauf (die Datei lässt sich von Hand löschen).
## - Danach liest der Bau-Modus den Katalog neu ein (reload_catalog), das
##   Werkzeug wechselt zu „Objekte“ und wählt das neue Asset, damit man es
##   gleich setzen kann.
## - Wie der übrige Bau-Modus nur allein im Editor-Start; es wird nichts
##   übertragen.
## - Esc hebt zuerst die Wahl in der Liste auf, dann endet der Bau-Modus.
##
## Seit #163 (W7b-1) zeigt die Ansicht „Vorhandene“ alle Katalog-Assets mit
## „Wo benutzt?“ (BuildMode.get_asset_usage, beim Öffnen des Werkzeugs und
## nach dem Speichern neu gelesen; ungespeicherte Exemplare aus
## BuildMode.changes). Löschen (nur ungenutzte Wrapper, nur ohne
## ungespeicherte Änderungen) fragt im Dialog nach, sichert die Datei unter
## saver.backup_dir und entfernt nur die Wrapper-.tscn; die .glb bleibt im
## Eingangsordner. Danach werden Katalog und Index neu eingelesen. Wie
## „Anlegen“ kein Schritt im Verlauf.
##
## Seit #170 (W7b-5) tauscht „Austauschen“ in der Detailansicht ein Asset in
## allen Gebieten oder einem gegen ein anderes (BuildMode.replace_asset,
## Vorschau über BuildMode.replace_plan). Anders als Löschen ist das ein
## Schritt im Verlauf; gespeichert wird wie sonst.
##
## Seit #167 (W7b-2) ändert der Bereich „Bearbeiten“ Anzeigename, Kollision
## (Kiste/keine) und Boden-Andocken eines Wrappers in Standardform
## (AssetWrapper.edit): Sicherung unter saver.backup_dir, Datei komplett neu
## geschrieben, Szene neu geladen. Kein Schritt im Verlauf, keine Rückfrage;
## gilt für frisch gesetzte Objekte sofort, für schon gesetzte nach Neustart.
##
## Seit #168 (W7b-3) gibt es beim Anlegen und Bearbeiten die dritte
## Kollision „Genau“: eine konvexe Hülle der Meshes (höchstens 64 Punkte),
## eingebettet in der Wrapper-Szene (AssetWrapper.COLLISION_HULL). Das
## Werkzeug reicht das Formular nur durch.
##
## Seit #169 (W7b-4) verschiebt der Bereich „Kategorie“ einen Wrapper in eine
## andere oder neue Kategorie (BuildMode.change_category, Vorschau über
## category_plan): Datei verschieben, alle Verweise umschreiben, alles oder
## nichts, mit Sicherung, ohne Rückfrage und ohne Schritt im Verlauf (der
## Verlauf wird geleert).

const PANEL_SCENE := preload("res://scenes/ui/build/build_asset_manager.tscn")
const CREATED := "Angelegt: %s"
## Löschen (#163).
const DELETED := "Gelöscht: %s (Sicherung: %s)"
const DELETE_TITLE := "Asset löschen"
const DELETE_QUESTION := "„%s“ löschen?\nDie Datei %s wird entfernt (Sicherung unter %s). Die .glb %s bleibt im Eingangsordner und erscheint wieder unter „Neues Asset“."
const DELETE_CONFIRM := "Löschen"
const DELETE_CANCEL := "Abbrechen"
## Bearbeiten (#167).
const EDITED := "Gespeichert: %s (Sicherung: %s) · gilt für gesetzte Exemplare nach Neustart"

var _panel: BuildAssetPanel = null
var _dialog: MessageDialog = null
## Asset, das nach der Rückfrage gelöscht wird.
var _pending_delete := ""
## Szenenpfad → Verweise in anderen Dateien (Textsuche, zwischengespeichert
## bis zum nächsten Öffnen, Löschen oder Neueinlesen).
var _references: Dictionary = {}
## Kategorie wechseln (#169): Szenenpfad → Fundstellen (AssetCategory.scan),
## zwischengespeichert wie _references.
var _category_scans: Dictionary = {}


func _init() -> void:
	tool_id = &"assets"
	title = "Assets"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if build_mode != null:
		build_mode.catalog_reloaded.connect(_on_catalog_reloaded)
		build_mode.saved.connect(_on_saved)
		build_mode.changes.changed.connect(_on_changes_changed)


func activate() -> void:
	var panel := get_panel()
	if panel != null:
		# „Wo benutzt?“ beim Öffnen neu zählen (#163).
		build_mode.rebuild_asset_usage()
		_references.clear()
		_category_scans.clear()
		panel.visible = true
		panel.refresh()


func deactivate() -> void:
	if _panel != null:
		_panel.visible = false


## Asset-Manager (beim ersten Aufruf angelegt, in der Ebene des Bau-Modus).
func get_panel() -> BuildAssetPanel:
	if _panel == null and build_mode != null and build_mode.get_canvas_layer() != null:
		_panel = PANEL_SCENE.instantiate()
		_panel.visible = false
		build_mode.get_canvas_layer().add_child(_panel)
		_panel.set_hint(controls_text())
		_panel.create_requested.connect(create)
		_panel.usage_provider = build_mode.get_asset_usage
		_panel.unsaved_provider = build_mode.changes.unsaved_scene_counts
		_panel.delete_checker = delete_error
		_panel.delete_requested.connect(request_delete)
		_panel.replace_checker = func(source: String, target: String, zone_path: String) -> Dictionary:
			return build_mode.replace_plan(source, target, zone_path)
		_panel.replace_requested.connect(replace)
		_panel.edit_checker = edit_error
		_panel.edit_requested.connect(edit)
		_panel.category_checker = category_plan
		_panel.category_requested.connect(change_category)
		_setup_panel()
	return _panel


## Rückfrage vor dem Löschen (beim ersten Aufruf angelegt, in der Ebene des
## Bau-Modus).
func get_delete_dialog() -> MessageDialog:
	if _dialog == null and build_mode != null and build_mode.get_canvas_layer() != null:
		_dialog = BuildMode.MESSAGE_DIALOG_SCENE.instantiate()
		_dialog.name = "AssetDeleteDialog"
		build_mode.get_canvas_layer().add_child(_dialog)
		_dialog.confirmed.connect(func() -> void:
			var path := _pending_delete
			_pending_delete = ""
			if path != "":
				delete(path))
		_dialog.cancelled.connect(func() -> void: _pending_delete = "")
	return _dialog


## Ordner, in denen Löschen nach Verweisen sucht: res:// und umgeleitete
## Ziel- und Gebietsordner außerhalb von res://.
func reference_roots() -> PackedStringArray:
	return build_mode.asset_reference_roots() if build_mode != null else PackedStringArray(["res://"])


## Grund, warum das Asset nicht gelöscht werden darf, oder "" (#163). Die
## Textsuche nach Verweisen läuft erst, wenn alle schnellen Prüfungen
## bestehen, und wird zwischengespeichert.
func delete_error(scene_path: String) -> String:
	if build_mode == null:
		return "Kein Bau-Modus."
	if not build_mode.can_start():
		return BuildMode.BLOCKED_MESSAGE
	var error := AssetWrapper.delete_precheck(scene_path, build_mode.catalog_data.root_dir,
			build_mode.get_asset_usage(), build_mode.has_unsaved())
	if error != "":
		return error
	if not _references.has(scene_path):
		_references[scene_path] = AssetUsage.find_references(scene_path, reference_roots())
	return AssetWrapper.references_error(_references[scene_path])


## „Löschen“ gedrückt: Sperrgrund melden oder nachfragen.
func request_delete(scene_path: String) -> void:
	var error := delete_error(scene_path)
	if error != "":
		_report_delete_error(error)
		return
	var dialog := get_delete_dialog()
	if dialog == null:
		return
	_pending_delete = scene_path
	var item := build_mode.get_catalog().find(scene_path)
	dialog.open(DELETE_TITLE, DELETE_QUESTION % [item.get("name", scene_path.get_file()),
			BuildSaver.display_path(scene_path), BuildSaver.display_path(build_mode.saver.backup_dir),
			AssetWrapper.wrapper_model(scene_path).get_file()], DELETE_CONFIRM, DELETE_CANCEL)


## Wrapper löschen (ohne Rückfrage; Ergebnis wie AssetWrapper.delete). Danach
## Katalog und „Wo benutzt?“ neu einlesen.
func delete(scene_path: String) -> Dictionary:
	if build_mode == null:
		return {"ok": false, "path": scene_path, "error": "Kein Bau-Modus."}
	if not build_mode.can_start():
		_report_delete_error(BuildMode.BLOCKED_MESSAGE)
		return {"ok": false, "path": scene_path, "error": BuildMode.BLOCKED_MESSAGE}
	var usage := build_mode.rebuild_asset_usage()
	var result := AssetWrapper.delete(scene_path, build_mode.catalog_data.root_dir, usage,
			build_mode.has_unsaved(), reference_roots(), build_mode.saver)
	_references.clear()
	if not result["ok"]:
		_report_delete_error(result["error"])
		return result
	var place := build_mode.get_tool(&"objekte") as BuildPlaceTool
	if place != null and place.get_chosen() == scene_path:
		place.clear_choice()
	build_mode.reload_catalog()
	build_mode.rebuild_asset_usage()
	if _panel != null:
		_panel.refresh_assets()
	build_mode.show_notice(DELETED % [BuildSaver.display_path(scene_path), BuildSaver.display_path(result["backup"])])
	return result


## Asset austauschen (#170, ohne Rückfrage; Rückgängig ist möglich).
## Ergebnis wie BuildMode.replace_asset.
func replace(source: String, target: String, zone_path := "") -> Dictionary:
	if build_mode == null:
		return {"ok": false, "errors": PackedStringArray(["Kein Bau-Modus."])}
	var result := build_mode.replace_asset(source, target, zone_path)
	if _panel != null:
		_panel.update_detail()
	return result


## Grund, warum „Übernehmen“ im Bereich „Bearbeiten“ gesperrt ist, oder ""
## (#167); AssetWrapper.NOTHING_CHANGED, solange nichts geändert ist.
func edit_error(scene_path: String, form: Dictionary) -> String:
	if build_mode == null:
		return "Kein Bau-Modus."
	var lock := AssetWrapper.edit_lock(scene_path, build_mode.catalog_data.root_dir)
	if lock != "":
		return lock
	if not build_mode.can_start():
		return BuildMode.BLOCKED_MESSAGE
	return AssetWrapper.edit_error(scene_path, form, build_mode.catalog_data.root_dir, build_mode.get_catalog(),
			build_mode.has_unsaved())


## Wrapper bearbeiten (#167, ohne Rückfrage; Ergebnis wie AssetWrapper.edit).
## Danach Katalog und „Wo benutzt?“ neu einlesen; das Infofeld nennt Datei
## und Sicherung.
func edit(scene_path: String, form: Dictionary) -> Dictionary:
	if build_mode == null:
		return {"ok": false, "path": scene_path, "backup": "", "error": "Kein Bau-Modus."}
	if not build_mode.can_start():
		_report_delete_error(BuildMode.BLOCKED_MESSAGE)
		return {"ok": false, "path": scene_path, "backup": "", "error": BuildMode.BLOCKED_MESSAGE}
	var result := AssetWrapper.edit(scene_path, form, build_mode.catalog_data.root_dir, build_mode.get_catalog(),
			build_mode.has_unsaved(), build_mode.saver)
	if not result["ok"]:
		_report_delete_error(result["error"])
		return result
	if _panel != null:
		_panel.reset_edit()
	build_mode.reload_catalog()
	build_mode.rebuild_asset_usage()
	if _panel != null:
		_panel.refresh_assets()
	build_mode.show_notice(EDITED % [BuildSaver.display_path(scene_path), BuildSaver.display_path(result["backup"])])
	return result


## Vorschau „Kategorie wechseln“ (#169): wie BuildMode.category_plan, die
## Textsuche nach Verweisen läuft erst, wenn die schnellen Prüfungen
## bestehen, und wird zwischengespeichert.
func category_plan(scene_path: String, category: String, category_name := "") -> Dictionary:
	if build_mode == null:
		return {"ok": false, "error": "Kein Bau-Modus.", "text": ""}
	var quick := build_mode.category_plan(scene_path, category, category_name,
			{"counts": {}, "fixed": PackedStringArray()})
	if not quick["ok"]:
		return quick
	if not _category_scans.has(scene_path):
		_category_scans[scene_path] = build_mode.category_scan(scene_path)
	return build_mode.category_plan(scene_path, category, category_name, _category_scans[scene_path])


## Kategorie wechseln (#169, ohne Rückfrage, kein Schritt im Verlauf;
## Ergebnis wie BuildMode.change_category). Danach zeigen die Listen und das
## Werkzeug „Objekte“ das Asset unter dem neuen Pfad.
func change_category(scene_path: String, category: String, category_name := "") -> Dictionary:
	if build_mode == null:
		return {"ok": false, "error": "Kein Bau-Modus."}
	_category_scans.clear()
	_references.clear()
	var result := build_mode.change_category(scene_path, category, category_name)
	if not result["ok"]:
		if _panel != null:
			_panel.update_detail()
		return result
	var target := String(result["target"])
	var place := build_mode.get_tool(&"objekte") as BuildPlaceTool
	if place != null and place.get_chosen() == scene_path:
		place.choose(target)
	if _panel != null:
		_panel.reset_edit()
		_panel.reset_category()
		_panel.refresh_assets()
		_panel.choose_asset(target)
	return result


func _report_delete_error(text: String) -> void:
	if _panel != null:
		_panel.update_detail()
	build_mode.show_notice(text)


## Bedienzeile unter dem Formular.
static func controls_text() -> String:
	return "Die .glb bleibt im Eingangsordner · Anlegen schreibt nur die Wrapper-Szene · danach im Werkzeug „Objekte“ setzen"


## Wrapper-Szene aus dem Formular anlegen (leer = Formular des Panels).
## Ergebnis wie AssetWrapper.create.
func create(form: Dictionary = {}) -> Dictionary:
	if build_mode == null:
		return {"ok": false, "path": "", "error": "Kein Bau-Modus."}
	if form.is_empty() and _panel != null:
		form = _panel.get_form()
	if not build_mode.can_start():
		var reason := BuildMode.BLOCKED_MESSAGE
		_report_error(reason)
		return {"ok": false, "path": "", "error": reason}
	var result := AssetWrapper.create(form, build_mode.catalog_data.root_dir, build_mode.get_catalog())
	if not result["ok"]:
		_report_error(result["error"])
		return result
	build_mode.reload_catalog()
	build_mode.show_notice(CREATED % BuildSaver.display_path(result["path"]))
	var place := build_mode.get_tool(&"objekte") as BuildPlaceTool
	if place != null:
		build_mode.select_tool(&"objekte")
		place.choose(result["path"])
	return result


func handle_cancel() -> bool:
	if _panel == null:
		return false
	if _panel.get_view() == BuildAssetPanel.VIEW_LIST:
		if _panel.get_chosen_asset() != "":
			_panel.choose_asset("")
			return true
		return false
	if _panel.get_chosen() != "":
		_panel.choose("")
		return true
	return false


func get_info_text() -> String:
	if _panel != null and _panel.get_view() == BuildAssetPanel.VIEW_LIST:
		var item := _panel.get_chosen_item()
		if item.is_empty():
			return "Asset aus der Liste wählen"
		var usage := build_mode.get_asset_usage()
		var path := String(item["path"])
		var zones := usage.zones_of(path).size()
		var used := "%d× in %d %s" % [usage.total(path), zones, "Gebiet" if zones == 1 else "Gebieten"] \
				if zones > 0 else BuildAssetPanel.USED_NOWHERE
		return "%s: %s · %s" % [BuildAssetPanel.asset_kind_text(item), item["name"], used]
	if _panel == null or _panel.get_chosen() == "":
		return "Modell aus %s wählen" % BuildSaver.display_path(build_mode.catalog_data.inbox_dir if build_mode != null else "")
	return "Modell: %s · %s" % [_panel.get_chosen().get_file(), _panel.get_file_text()]


func _report_error(text: String) -> void:
	if _panel != null:
		_panel.show_error(text)
	build_mode.show_notice(text)


func _setup_panel() -> void:
	if _panel != null and build_mode != null:
		_panel.setup(build_mode.catalog_data.inbox_dir, build_mode.catalog_data.root_dir, build_mode.get_catalog())


func _on_catalog_reloaded() -> void:
	_references.clear()
	_category_scans.clear()
	_setup_panel()


## Nach dem Speichern zählt „Wo benutzt?“ den neuen Stand (#163).
func _on_saved(_report: Dictionary) -> void:
	_category_scans.clear()
	if _panel != null and _panel.visible:
		_panel.refresh_assets()


## Rückgängig/Wiederholen bei offenem Asset-Manager: ungespeicherte
## Exemplare und Sperrgrund nachführen (#163).
func _on_changes_changed() -> void:
	if _panel != null and _panel.visible:
		_panel.update_detail()
