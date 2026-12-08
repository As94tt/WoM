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

const PANEL_SCENE := preload("res://scenes/ui/build/build_asset_manager.tscn")
const CREATED := "Angelegt: %s"

var _panel: BuildAssetPanel = null


func _init() -> void:
	tool_id = &"assets"
	title = "Assets"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if build_mode != null:
		build_mode.catalog_reloaded.connect(_on_catalog_reloaded)


func activate() -> void:
	var panel := get_panel()
	if panel != null:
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
		_setup_panel()
	return _panel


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
	if _panel != null and _panel.get_chosen() != "":
		_panel.choose("")
		return true
	return false


func get_info_text() -> String:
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
	_setup_panel()
