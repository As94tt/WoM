class_name BuildAssetPanel
extends PanelContainer
## Asset-Manager des Werkzeugs „Assets“ im Bau-Modus (Ticket #162, W7a), am
## linken Rand wie die Katalog-Leiste, nur sichtbar, solange das Werkzeug
## gewählt ist. Werkzeug, kein Teil des Spiel-Interfaces (UI-Styleguide,
## „Bau-Modus: Asset-Manager“).
##
## Aufbau (ButtonList): Titel „Assets“, darunter (seit #163) zwei
## ChoiceButtons „Neues Asset“ / „Vorhandene“, die zwischen zwei Ansichten
## umschalten:
##
## „Neues Asset“ (#162): Zeile mit dem Eingangsordner, Liste der noch nicht
## eingebundenen .glb als ListEntryButtons (Dateiname, zweite Zeile Pfad bzw.
## „Noch nicht importiert – …“; nicht importierte sind deaktiviert), darunter
## das Formular: Name (LineEdit), Kategorie (OptionButton mit den vorhandenen
## Ordnern und „Neue Kategorie …“, dann ein LineEdit für den Namen),
## Kollision („Kiste“ / „Genau“ / „keine“ als ChoiceButtons, seit #168
## „Genau“ mit der Hinweiszeile „Hülle: n Punkte“), Schalter „Auf den Boden
## setzen“, die Zieldatei, der Grund, warum „Anlegen“ gesperrt ist
## (ErrorText), und der Button „Anlegen“.
##
## „Vorhandene“ (#163, W7b-1): alle Katalog-Assets (Wrapper, Handszenen und
## Handeinträge) als ListEntryButtons mit Name und zweiter Zeile „Wrapper ·
## 5× gesetzt“ bzw. „Handszene · nirgends gesetzt“. Darunter für das gewählte
## Asset Name, Art und Datei, „Wo benutzt?“ (Anzahl je Gebiet aus dem Index
## AssetUsage, Summe, ungespeicherte Exemplare aus BuildChanges), der Grund,
## warum „Löschen“ gesperrt ist, und der Button „Löschen“.
##
## Seit #170 (W7b-5) folgt darunter der Bereich „Austauschen“: Ziel-Asset
## (OptionButton mit allen anderen Katalog-Assets), Bereich „Alle Gebiete“ /
## „Ein Gebiet“ (ChoiceButtons; bei „Ein Gebiet“ eine Auswahl der Gebiete, in
## denen die Quelle steht), die Vorschau „n Exemplare in k Gebieten werden
## ersetzt.“ bzw. die Gründe, warum es nicht geht (ErrorText, bei
## Hindernissen mit Fundstellen), der Hinweis, die Höhe danach zu prüfen, und
## der Button „Austauschen“ (nur bei fehlerfreier Vorschau, ohne Rückfrage).
##
## Seit #167 (W7b-2) steht zwischen „Wo benutzt?“ und „Löschen“ der Bereich
## „Bearbeiten“: Name (LineEdit), Kollision („Kiste“ / „Genau“ / „keine“
## als ChoiceButtons, „Genau“ mit „Hülle: n Punkte“), Schalter „Auf den Boden setzen“, Sperrgrund (ErrorText)
## und „Übernehmen“. Vorbelegt mit dem Stand der Datei (AssetWrapper.
## read_wrapper); bei Handszenen und von Hand angepassten Wrappern sind alle
## Felder gesperrt, bei einem Namen aus asset_katalog.tres nur das
## Namensfeld. „Übernehmen“ ist gesperrt, solange nichts geändert ist (ohne
## Meldung) oder ein Grund gilt.
##
## Seit #169 (W7b-4) folgt unter „Bearbeiten“ der Bereich „Kategorie“:
## Zielkategorie (OptionButton mit den vorhandenen Ordnern und „Neue
## Kategorie …“, dann ein LineEdit für den Namen), Vorschau „1 Datei wird
## verschoben, n Verweise in k Dateien werden umgeschrieben.“ (BodyText),
## Sperrgrund (ErrorText), Hinweis und der Button „Verschieben“ (ohne
## Rückfrage). Vorbelegt ist die aktuelle Kategorie; dann ist „Verschieben“
## ohne Meldung gesperrt.
##
## Kommt das Spielfenster wieder in den Vordergrund (z. B. nachdem der
## Editor ein Modell eingelesen hat), wird die Liste neu eingelesen.

## „Anlegen“ gedrückt (Formular wie AssetWrapper.validate).
signal create_requested(form: Dictionary)
## „Löschen“ gedrückt (#163); das Werkzeug fragt nach und löscht.
signal delete_requested(scene_path: String)
## „Austauschen“ gedrückt (#170): source durch target ersetzen, zone_path ""
## = alle Gebiete.
signal replace_requested(source: String, target: String, zone_path: String)
## „Übernehmen“ im Bereich „Bearbeiten“ gedrückt (#167); form wie
## get_edit_form.
signal edit_requested(scene_path: String, form: Dictionary)
## „Verschieben“ im Bereich „Kategorie“ gedrückt (#169): category = Ordner
## oder "" für eine neue Kategorie namens category_name.
signal category_requested(scene_path: String, category: String, category_name: String)

const NEW_CATEGORY := "Neue Kategorie …"
const EMPTY_TEXT := "Keine neuen Modelle in %s."
const INBOX_TEXT := "Neue Modelle aus %s"
const FILE_TEXT := "Datei: %s"
## Ansichten (#163).
const VIEW_NEW := &"neu"
const VIEW_LIST := &"liste"
const KIND_WRAPPER := "Wrapper"
const KIND_HAND := "Handszene"
const ENTRY_TEXT := "Katalog-Eintrag"
const HAND_HINT := "von Hand gebaut – Form nur im Godot-Editor änderbar"
const MODEL_TEXT := "Modell %s"
const NOT_USED := "Nirgends gesetzt."
const USED_NOWHERE := "nirgends gesetzt"
const USED_TIMES := "%d× gesetzt"
const ZONE_LINE := "%s: %d"
const SUM_TEXT := "Zusammen %d in %d %s (gespeicherter Stand)."
const UNSAVED_TEXT := "Ungespeichert: +%d / −%d"
const COUNT_TEXT := "%d Assets (Wrapper und Handszenen)"
## Austauschen (#170).
const REPLACE_CHOOSE := "Ziel wählen …"
const REPLACE_HINT := "Position, Drehung und Größe bleiben, die Namen kommen vom neuen Asset · Höhe danach prüfen (der Fußpunkt kann abweichen) · ein Schritt im Verlauf, dann speichern"
## Genau (#168): Hinweiszeile unter der Kollisionswahl.
const HULL_TEXT := "Hülle: %d Punkte"
const HULL_SIMPLIFIED_TEXT := "Hülle: %d Punkte (vereinfacht)"
## Kategorie wechseln (#169).
const MOVE_HINT := "Datei wandert, alle Verweise werden umgeschrieben · Sicherung unter user://bau_sicherung · kein Rückgängig, der Verlauf wird geleert · Rückweg: Kategorie zurückwechseln"
const LIST_HINT := "Gezählt wird der gespeicherte Stand aller Gebiets-Szenen · Löschen nur für ungenutzte Wrapper, die .glb bleibt"

## Index „Wo benutzt?“ (→ AssetUsage), vom Werkzeug gesetzt.
var usage_provider: Callable = Callable()
## Ungespeicherte Exemplare (scene_path → wie BuildChanges.unsaved_scene_counts).
var unsaved_provider: Callable = Callable()
## Grund, warum „Löschen“ gesperrt ist (scene_path → Text oder "").
var delete_checker: Callable = Callable()
## Vorschau „Austauschen“ (#170): (source, target, zone_path) → wie
## AssetReplace.plan.
var replace_checker: Callable = Callable()
## Grund, warum „Übernehmen“ gesperrt ist (#167): (scene_path, form) → Text,
## "" oder AssetWrapper.NOTHING_CHANGED.
var edit_checker: Callable = Callable()
## Vorschau „Kategorie wechseln“ (#169): (scene_path, category,
## category_name) → wie AssetCategory.plan.
var category_checker: Callable = Callable()

var _inbox_dir := ""
var _root_dir := ""
var _catalog: AssetCatalog = null
var _models: Array[Dictionary] = []
var _chosen := ""
## Namensvorschlag des gewählten Modells (wird ersetzt, solange unverändert).
var _suggested := ""
var _model_group := ButtonGroup.new()
var _collision_group := ButtonGroup.new()
## .glb-Pfad → Button
var _model_buttons: Dictionary = {}
## Ansicht „Vorhandene“ (#163).
var _view: StringName = VIEW_NEW
var _view_group := ButtonGroup.new()
var _asset_group := ButtonGroup.new()
## Szenenpfad → Button
var _asset_buttons: Dictionary = {}
var _assets: Array[Dictionary] = []
var _chosen_asset := ""
var _new_hint := ""
## Austauschen (#170): gewähltes Ziel, Bereich und Gebiet.
var _replace_target := ""
var _replace_all := true
var _replace_zone := ""
var _scope_group := ButtonGroup.new()
var _replace_plan: Dictionary = {}
## Bearbeiten (#167): Asset, mit dem die Felder vorbelegt sind.
var _edit_source := ""
var _edit_group := ButtonGroup.new()
## Werte der Datei des Bereichs „Bearbeiten“ (AssetWrapper.read_wrapper).
var _edit_info: Dictionary = {}
## Genau (#168): berechnete Hüllen je .glb und Versatz („pfad|versatz“ →
## AssetWrapper.hull), damit eine Eingabe im Namensfeld nichts neu rechnet.
var _hull_cache: Dictionary = {}
## Anzahl der Hüllberechnungen (für Tests).
var hull_computations := 0
## Kategorie wechseln (#169): Asset, für das die Auswahl aufgebaut ist, und
## die letzte Vorschau.
var _category_source := ""
var _category_plan: Dictionary = {}


func _ready() -> void:
	add_to_group(&"blocks_game_input")
	_model_group.allow_unpress = true
	_asset_group.allow_unpress = true
	%BoxButton.button_group = _collision_group
	%HullButton.button_group = _collision_group
	%NoneButton.button_group = _collision_group
	%NewViewButton.button_group = _view_group
	%ListViewButton.button_group = _view_group
	%NewViewButton.pressed.connect(func() -> void: set_view(VIEW_NEW))
	%ListViewButton.pressed.connect(func() -> void: set_view(VIEW_LIST))
	%BoxButton.toggled.connect(func(_on: bool) -> void: update_state())
	%HullButton.toggled.connect(func(_on: bool) -> void: update_state())
	%NoneButton.toggled.connect(func(_on: bool) -> void: update_state())
	%GroundCheck.toggled.connect(func(_on: bool) -> void: update_state())
	%NameEdit.text_changed.connect(func(_text: String) -> void: update_state())
	%NameEdit.text_submitted.connect(func(_text: String) -> void: %NameEdit.release_focus())
	%NewCategoryEdit.text_changed.connect(func(_text: String) -> void: update_state())
	%NewCategoryEdit.text_submitted.connect(func(_text: String) -> void: %NewCategoryEdit.release_focus())
	%CategoryOption.item_selected.connect(func(_index: int) -> void: _on_category_selected())
	%CreateButton.pressed.connect(func() -> void: create_requested.emit(get_form()))
	%DeleteButton.pressed.connect(func() -> void:
		if _chosen_asset != "":
			delete_requested.emit(_chosen_asset))
	%ReplaceAllButton.button_group = _scope_group
	%ReplaceOneButton.button_group = _scope_group
	%ReplaceAllButton.pressed.connect(func() -> void: set_replace_all(true))
	%ReplaceOneButton.pressed.connect(func() -> void: set_replace_all(false))
	%ReplaceTargetOption.item_selected.connect(func(index: int) -> void:
		set_replace_target(String(%ReplaceTargetOption.get_item_metadata(index))))
	%ReplaceZoneOption.item_selected.connect(func(index: int) -> void:
		set_replace_zone(String(%ReplaceZoneOption.get_item_metadata(index))))
	%ReplaceButton.pressed.connect(func() -> void:
		if _chosen_asset != "" and not %ReplaceButton.disabled:
			replace_requested.emit(_chosen_asset, _replace_target, get_replace_zone()))
	%ReplaceHintLabel.text = REPLACE_HINT
	%EditBoxButton.button_group = _edit_group
	%EditHullButton.button_group = _edit_group
	%EditNoneButton.button_group = _edit_group
	%EditBoxButton.toggled.connect(func(_on: bool) -> void: _on_edit_input())
	%EditHullButton.toggled.connect(func(_on: bool) -> void: _on_edit_input())
	%EditNoneButton.toggled.connect(func(_on: bool) -> void: _on_edit_input())
	%EditGroundCheck.toggled.connect(func(_on: bool) -> void: _on_edit_input())
	%EditNameEdit.text_changed.connect(func(_text: String) -> void: _on_edit_input())
	%EditNameEdit.text_submitted.connect(func(_text: String) -> void: %EditNameEdit.release_focus())
	%EditApplyButton.pressed.connect(func() -> void:
		if _chosen_asset != "" and not %EditApplyButton.disabled:
			edit_requested.emit(_chosen_asset, get_edit_form()))
	%MoveCategoryOption.item_selected.connect(func(_index: int) -> void: _on_category_input())
	%MoveNewCategoryEdit.text_changed.connect(func(_text: String) -> void: _on_category_input())
	%MoveNewCategoryEdit.text_submitted.connect(func(_text: String) -> void: %MoveNewCategoryEdit.release_focus())
	%MoveButton.pressed.connect(func() -> void:
		if _chosen_asset != "" and not %MoveButton.disabled:
			category_requested.emit(_chosen_asset, get_move_category(), get_move_category_name()))
	%MoveHintLabel.text = MOVE_HINT
	_apply_view()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and is_visible_in_tree():
		refresh()


## Ordner und Katalog (für belegte IDs und Kategorienamen); liest neu ein.
func setup(inbox_dir: String, root_dir: String, catalog: AssetCatalog) -> void:
	_inbox_dir = inbox_dir
	_root_dir = root_dir
	_catalog = catalog
	# Kategorien können sich geändert haben (#169): Auswahl neu aufbauen.
	_category_source = ""
	refresh()


## Bedienzeile der Ansicht „Neues Asset“.
func set_hint(text: String) -> void:
	_new_hint = text
	_apply_view()


func get_hint_text() -> String:
	return %HintLabel.text


## Liste und Kategorien neu einlesen; Wahl und Eingaben bleiben, soweit es
## sie noch gibt. Seit #163 auch die Liste der vorhandenen Assets.
func refresh() -> void:
	# Ein Modell kann inzwischen neu eingelesen sein: Hüllen neu berechnen.
	_hull_cache.clear()
	_models = AssetWrapper.list_models(_inbox_dir, _root_dir) if _inbox_dir != "" else []
	%InboxLabel.text = INBOX_TEXT % BuildSaver.display_path(_inbox_dir)
	for child in %Models.get_children():
		%Models.remove_child(child)
		child.queue_free()
	_model_buttons.clear()
	for model in _models:
		var button := _make_model_button(model)
		%Models.add_child(button)
		_model_buttons[model["path"]] = button
	%EmptyLabel.text = EMPTY_TEXT % BuildSaver.display_path(_inbox_dir)
	%EmptyLabel.visible = _models.is_empty()
	if _chosen != "" and (not _model_buttons.has(_chosen) or (_model_buttons[_chosen] as Button).disabled):
		_chosen = ""
	_build_categories()
	_update_pressed()
	update_state()
	refresh_assets()


## Modell wählen (auch für Tests und die Tour); setzt den Namensvorschlag,
## solange der Name nicht von Hand geändert wurde. "" hebt die Wahl auf.
func choose(glb_path: String) -> void:
	_chosen = glb_path
	var suggestion := ""
	for model in _models:
		if model["path"] == glb_path:
			suggestion = model["name"]
	if %NameEdit.text == _suggested or %NameEdit.text.strip_edges() == "":
		%NameEdit.text = suggestion
	_suggested = suggestion
	_update_pressed()
	update_state()


func get_chosen() -> String:
	return _chosen


## .glb-Pfade der Liste in Anzeigereihenfolge.
func get_listed_models() -> PackedStringArray:
	var result := PackedStringArray()
	for model in _models:
		result.append(model["path"])
	return result


func get_model_button(glb_path: String) -> Button:
	return _model_buttons.get(glb_path)


func set_model_name(text: String) -> void:
	%NameEdit.text = text
	update_state()


## Vorhandene Kategorie (Ordnername) wählen; gibt es sie nicht, „Neue
## Kategorie …“ mit diesem Namen.
func set_category(category: String) -> void:
	var option: OptionButton = %CategoryOption
	var index := option.item_count - 1
	for i in option.item_count - 1:
		if String(option.get_item_metadata(i)) == category:
			index = i
	option.select(index)
	if index == option.item_count - 1:
		%NewCategoryEdit.text = category
	_on_category_selected()


func set_collision(collision: StringName) -> void:
	%BoxButton.button_pressed = collision == AssetWrapper.COLLISION_BOX
	%HullButton.button_pressed = collision == AssetWrapper.COLLISION_HULL
	%NoneButton.button_pressed = collision == AssetWrapper.COLLISION_NONE


## Gewählte Kollision aus den ChoiceButtons (sonst Kiste).
static func _collision_of(hull: Button, none: Button) -> StringName:
	if hull.button_pressed:
		return AssetWrapper.COLLISION_HULL
	if none.button_pressed:
		return AssetWrapper.COLLISION_NONE
	return AssetWrapper.COLLISION_BOX


func set_ground_snap(on: bool) -> void:
	%GroundCheck.button_pressed = on


func _is_new_category() -> bool:
	var option: OptionButton = %CategoryOption
	return option.selected >= 0 and option.selected == option.item_count - 1


## Ordnername der Kategorie: gewählter Ordner bzw. aus dem neuen Namen.
func get_category() -> String:
	var option: OptionButton = %CategoryOption
	if option.selected < 0:
		return ""
	var id := String(option.get_item_metadata(option.selected))
	if id == "":
		return AssetWrapper.id_from_name(%NewCategoryEdit.text)
	return id


## Formular wie AssetWrapper.validate/create.
func get_form() -> Dictionary:
	return {"model": _chosen, "name": %NameEdit.text, "category": get_category(),
			"category_name": %NewCategoryEdit.text.strip_edges() if _is_new_category() else "",
			"collision": _collision_of(%HullButton, %NoneButton),
			"ground_snap": %GroundCheck.button_pressed}


## Grund, warum „Anlegen“ gesperrt ist, oder "". Bei „Genau“ ohne sichtbare
## Meshes AssetWrapper.NO_MESH (#168).
func get_error() -> String:
	var form := get_form()
	var error := AssetWrapper.validate(form, _root_dir, _catalog)
	if error == "" and form["collision"] == AssetWrapper.COLLISION_HULL \
			and (get_hull_info(_chosen)["points"] as PackedVector3Array).is_empty():
		return AssetWrapper.NO_MESH
	return error


## Hülle eines Modells wie AssetWrapper.hull (Versatz: Unterkante auf y = 0,
## wie beim Anlegen; offset überschreibt ihn), je Modell und Versatz nur
## einmal berechnet.
func get_hull_info(glb_path: String, offset := NAN) -> Dictionary:
	if glb_path == "":
		return {"points": PackedVector3Array(), "simplified": false}
	var lift := AssetWrapper.ground_offset(AssetWrapper.measure(glb_path)) if is_nan(offset) else offset
	var key := "%s|%s" % [glb_path, AssetWrapper.number_text(lift)]
	if not _hull_cache.has(key):
		_hull_cache[key] = AssetWrapper.hull(glb_path, lift)
		hull_computations += 1
	return _hull_cache[key]


## „Hülle: n Punkte“ bzw. „Hülle: 64 Punkte (vereinfacht)“; "" ohne Punkte.
static func hull_text(info: Dictionary) -> String:
	var count := (info.get("points", PackedVector3Array()) as PackedVector3Array).size()
	if count == 0:
		return ""
	return (HULL_SIMPLIFIED_TEXT if info.get("simplified", false) else HULL_TEXT) % count


func get_hull_text() -> String:
	return %HullLabel.text if %HullLabel.visible else ""


func get_collision_buttons() -> Array[Button]:
	return [%BoxButton, %HullButton, %NoneButton]


func get_create_button() -> Button:
	return %CreateButton


func get_error_text() -> String:
	return %ErrorLabel.text if %ErrorLabel.visible else ""


func get_file_text() -> String:
	return %FileLabel.text


## Meldung unter dem Formular (z. B. ein Fehler beim Schreiben).
func show_error(text: String) -> void:
	%ErrorLabel.text = text
	%ErrorLabel.visible = text != ""


## Zieldatei, Sperrgrund und „Anlegen“ nachführen.
func update_state() -> void:
	var form := get_form()
	var id := AssetWrapper.id_from_name(String(form["name"]))
	var category := String(form["category"])
	%FileLabel.text = FILE_TEXT % BuildSaver.display_path(AssetWrapper.scene_path_for(_root_dir,
			category if category != "" else "…", id if id != "" else "…"))
	var error := get_error() if _root_dir != "" else AssetWrapper.NO_MODEL
	show_error(error)
	%CreateButton.disabled = error != ""
	var hull := ""
	if %HullButton.button_pressed and _chosen != "" and AssetWrapper.is_imported(_chosen):
		hull = hull_text(get_hull_info(_chosen))
	%HullLabel.text = hull
	%HullLabel.visible = hull != ""


# --- Ansicht „Vorhandene“ (#163) -----------------------------------------------------

## Ansicht wählen: VIEW_NEW („Neues Asset“) oder VIEW_LIST („Vorhandene“).
func set_view(view: StringName) -> void:
	_view = VIEW_LIST if view == VIEW_LIST else VIEW_NEW
	_apply_view()


func get_view() -> StringName:
	return _view


func get_view_button(view: StringName) -> Button:
	return %ListViewButton if view == VIEW_LIST else %NewViewButton


## Liste der vorhandenen Assets neu aufbauen (Katalog und Index „Wo
## benutzt?“); die Wahl bleibt, solange es das Asset noch gibt.
func refresh_assets() -> void:
	_assets.clear()
	if _catalog != null:
		_assets = _catalog.get_items()
	var usage := get_usage()
	for child in %Assets.get_children():
		%Assets.remove_child(child)
		child.queue_free()
	_asset_buttons.clear()
	for item in _assets:
		var path := String(item["path"])
		var button := _make_entry_button(String(item["name"]),
				asset_info_text(item, usage.total(path) if usage != null else 0), BuildSaver.display_path(path),
				_asset_group, 64)
		button.set_meta(&"scene_path", path)
		button.toggled.connect(_on_asset_toggled.bind(path))
		%Assets.add_child(button)
		_asset_buttons[path] = button
	%AssetCountLabel.text = COUNT_TEXT % _assets.size()
	if _chosen_asset != "" and not _asset_buttons.has(_chosen_asset):
		_chosen_asset = ""
	_update_assets_pressed()
	update_detail()


## Asset wählen (auch für Tests und die Tour); "" hebt die Wahl auf.
func choose_asset(scene_path: String) -> void:
	_chosen_asset = scene_path if _asset_buttons.has(scene_path) else ""
	_update_assets_pressed()
	update_detail()
	# Gewähltes Asset sichtbar machen, sobald die Liste neu angeordnet ist
	# (die Angaben darunter verkleinern sie).
	if _chosen_asset != "" and is_inside_tree() \
			and not get_tree().process_frame.is_connected(_scroll_to_chosen):
		get_tree().process_frame.connect(_scroll_to_chosen, CONNECT_ONE_SHOT)


func _scroll_to_chosen() -> void:
	if _asset_buttons.has(_chosen_asset):
		(%AssetScroll as ScrollContainer).ensure_control_visible(_asset_buttons[_chosen_asset])


func get_chosen_asset() -> String:
	return _chosen_asset


## Szenenpfade der Liste in Anzeigereihenfolge.
func get_listed_assets() -> PackedStringArray:
	var result := PackedStringArray()
	for item in _assets:
		result.append(item["path"])
	return result


func get_asset_button(scene_path: String) -> Button:
	return _asset_buttons.get(scene_path)


## Katalog-Eintrag des gewählten Assets oder {}.
func get_chosen_item() -> Dictionary:
	for item in _assets:
		if item["path"] == _chosen_asset:
			return item
	return {}


func get_usage() -> AssetUsage:
	return usage_provider.call() as AssetUsage if usage_provider.is_valid() else null


## Angaben zum gewählten Asset nachführen: Art, „Wo benutzt?“, ungespeicherte
## Exemplare, Sperrgrund und „Löschen“.
func update_detail() -> void:
	var item := get_chosen_item()
	%DetailScroll.visible = not item.is_empty()
	if item.is_empty():
		%DeleteButton.disabled = true
		%ReplaceButton.disabled = true
		%EditApplyButton.disabled = true
		%MoveButton.disabled = true
		_edit_source = ""
		_edit_info = {}
		_category_source = ""
		_category_plan = {}
		return
	var path := String(item["path"])
	%DetailNameLabel.text = String(item["name"])
	%DetailKindLabel.text = detail_kind_text(item, AssetWrapper.wrapper_model(path) if item.get("wrapper", false) else "")
	var usage := get_usage()
	%UsageLabel.text = usage_lines(usage, path)
	%UsageSumLabel.text = usage_sum_text(usage, path)
	%UsageSumLabel.visible = usage != null and usage.is_used(path)
	var unsaved := unsaved_text(unsaved_provider.call(path) if unsaved_provider.is_valid() else {})
	%UnsavedUsageLabel.text = unsaved
	%UnsavedUsageLabel.visible = unsaved != ""
	var error := String(delete_checker.call(path)) if delete_checker.is_valid() else ""
	%DeleteErrorLabel.text = error
	%DeleteErrorLabel.visible = error != ""
	%DeleteButton.disabled = error != "" or not delete_checker.is_valid()
	_update_edit(item)
	_update_category(item)
	_update_replace(path, usage)


func get_usage_text() -> String:
	return %UsageLabel.text


func get_usage_sum_text() -> String:
	return %UsageSumLabel.text if %UsageSumLabel.visible else ""


func get_unsaved_usage_text() -> String:
	return %UnsavedUsageLabel.text if %UnsavedUsageLabel.visible else ""


func get_detail_kind_text() -> String:
	return %DetailKindLabel.text


func get_delete_error_text() -> String:
	return %DeleteErrorLabel.text if %DeleteErrorLabel.visible else ""


func get_delete_button() -> Button:
	return %DeleteButton


# --- Bearbeiten (#167) ---------------------------------------------------------------

## Eingaben des Bereichs „Bearbeiten“: {"name", "collision", "ground_snap"}.
func get_edit_form() -> Dictionary:
	return {"name": %EditNameEdit.text,
			"collision": _collision_of(%EditHullButton, %EditNoneButton),
			"ground_snap": %EditGroundCheck.button_pressed}


func set_edit_name(text: String) -> void:
	%EditNameEdit.text = text
	_on_edit_input()


func set_edit_collision(collision: StringName) -> void:
	%EditBoxButton.button_pressed = collision == AssetWrapper.COLLISION_BOX
	%EditHullButton.button_pressed = collision == AssetWrapper.COLLISION_HULL
	%EditNoneButton.button_pressed = collision == AssetWrapper.COLLISION_NONE


func set_edit_ground_snap(on: bool) -> void:
	%EditGroundCheck.button_pressed = on


## Felder beim nächsten Nachführen neu aus der Datei vorbelegen (nach
## „Übernehmen“).
func reset_edit() -> void:
	_edit_source = ""


func get_edit_error_text() -> String:
	return %EditErrorLabel.text if %EditErrorLabel.visible else ""


func get_edit_apply_button() -> Button:
	return %EditApplyButton


func get_edit_name_edit() -> LineEdit:
	return %EditNameEdit


func get_edit_collision_buttons() -> Array[Button]:
	return [%EditBoxButton, %EditHullButton, %EditNoneButton]


func get_edit_hull_text() -> String:
	return %EditHullLabel.text if %EditHullLabel.visible else ""


func get_edit_ground_check() -> CheckButton:
	return %EditGroundCheck


## Bereich „Bearbeiten“ für item nachführen: bei einem neu gewählten Asset
## die Felder aus der Datei vorbelegen und sperren, dann Sperrgrund und
## „Übernehmen“.
func _update_edit(item: Dictionary) -> void:
	var path := String(item["path"])
	if path != _edit_source:
		_edit_source = path
		var info := AssetWrapper.read_wrapper(path) if item.get("wrapper", false) else {}
		_edit_info = info
		%EditNameEdit.text = String(item["name"])
		var collision: StringName = info.get("collision",
				AssetWrapper.COLLISION_BOX if item.get("collision", false) else AssetWrapper.COLLISION_NONE)
		%EditBoxButton.set_pressed_no_signal(collision == AssetWrapper.COLLISION_BOX)
		%EditHullButton.set_pressed_no_signal(collision == AssetWrapper.COLLISION_HULL)
		%EditNoneButton.set_pressed_no_signal(collision == AssetWrapper.COLLISION_NONE)
		%EditGroundCheck.set_pressed_no_signal(bool(info.get("ground_snap", false)))
		var locked := AssetWrapper.edit_lock(path, _root_dir) != ""
		%EditNameEdit.editable = not locked and AssetWrapper.entry_name(path, _catalog) == ""
		%EditBoxButton.disabled = locked
		%EditHullButton.disabled = locked
		%EditNoneButton.disabled = locked
		%EditGroundCheck.disabled = locked
	_update_edit_state()


## Sperrgrund und „Übernehmen“ aus den aktuellen Eingaben. Ohne anderen
## Grund steht bei einem Namen aus asset_katalog.tres der Hinweis, warum das
## Namensfeld gesperrt ist.
func _update_edit_state() -> void:
	if _chosen_asset == "":
		return
	var error := String(edit_checker.call(_chosen_asset, get_edit_form())) if edit_checker.is_valid() 			else AssetWrapper.NOTHING_CHANGED
	var shown := "" if error == AssetWrapper.NOTHING_CHANGED else error
	if shown == "" and AssetWrapper.entry_name(_chosen_asset, _catalog) != "" 			and AssetWrapper.edit_lock(_chosen_asset, _root_dir) == "":
		shown = AssetWrapper.NAME_IN_ENTRY
	%EditErrorLabel.text = shown
	%EditErrorLabel.visible = shown != ""
	%EditApplyButton.disabled = error != ""
	_update_edit_hull()


## „Hülle: n Punkte“ im Bereich „Bearbeiten“ (#168): bei einer Hülle aus der
## Datei deren Punkte (sie bleiben beim Übernehmen unverändert), sonst die
## Hülle aus dem Modell (einmal berechnet, siehe get_hull_info).
func _update_edit_hull() -> void:
	var text := ""
	if %EditHullButton.button_pressed and not _edit_info.is_empty():
		if _edit_info.get("collision") == AssetWrapper.COLLISION_HULL:
			text = hull_text({"points": _edit_info["points"], "simplified": false})
		else:
			text = hull_text(get_hull_info(String(_edit_info["model"]), float(_edit_info["model_offset"])))
	%EditHullLabel.text = text
	%EditHullLabel.visible = text != ""


func _on_edit_input() -> void:
	_update_edit_state()
	_show_edit()


## Nach einer Eingabe im Bereich „Bearbeiten“ den Button sichtbar scrollen.
func _show_edit() -> void:
	if is_inside_tree() and not get_tree().process_frame.is_connected(_scroll_to_edit):
		get_tree().process_frame.connect(_scroll_to_edit, CONNECT_ONE_SHOT)


func _scroll_to_edit() -> void:
	if %DetailScroll.visible:
		(%DetailScroll as ScrollContainer).ensure_control_visible(%EditApplyButton)


# --- Kategorie wechseln (#169) --------------------------------------------------------

## Zielkategorie wählen: Ordner einer vorhandenen Kategorie; "" oder ein
## unbekannter Ordner wählt „Neue Kategorie …“ (ein unbekannter Ordner kommt
## dann ins Namensfeld).
func set_move_category(category: String) -> void:
	var option: OptionButton = %MoveCategoryOption
	if option.item_count == 0:
		return
	var index := option.item_count - 1
	for i in option.item_count - 1:
		if String(option.get_item_metadata(i)) == category:
			index = i
	option.select(index)
	if index == option.item_count - 1 and category != "":
		%MoveNewCategoryEdit.text = category
	_on_category_input()


## Name der neuen Kategorie (wählt „Neue Kategorie …“).
func set_move_category_name(text: String) -> void:
	var option: OptionButton = %MoveCategoryOption
	if option.item_count > 0:
		option.select(option.item_count - 1)
	%MoveNewCategoryEdit.text = text
	_on_category_input()


## Gewählter Zielordner oder "" bei „Neue Kategorie …“.
func get_move_category() -> String:
	var option: OptionButton = %MoveCategoryOption
	if option.selected < 0:
		return ""
	return String(option.get_item_metadata(option.selected))


## Eingetippter Name der neuen Kategorie ("" bei einer vorhandenen).
func get_move_category_name() -> String:
	return %MoveNewCategoryEdit.text if get_move_category() == "" else ""


## Ordner der Auswahl in Anzeigereihenfolge (ohne „Neue Kategorie …“).
func get_move_categories() -> PackedStringArray:
	var result := PackedStringArray()
	var option: OptionButton = %MoveCategoryOption
	for i in option.item_count:
		if String(option.get_item_metadata(i)) != "":
			result.append(String(option.get_item_metadata(i)))
	return result


func get_move_preview_text() -> String:
	return %MovePreviewLabel.text if %MovePreviewLabel.visible else ""


func get_move_error_text() -> String:
	return %MoveErrorLabel.text if %MoveErrorLabel.visible else ""


func get_move_hint_text() -> String:
	return %MoveHintLabel.text


func get_move_button() -> Button:
	return %MoveButton


func get_move_option() -> OptionButton:
	return %MoveCategoryOption


## Letzte Vorschau (wie AssetCategory.plan) oder {}.
func get_move_plan() -> Dictionary:
	return _category_plan


## Auswahl beim nächsten Nachführen neu aufbauen (nach dem Verschieben).
func reset_category() -> void:
	_category_source = ""


## Bereich „Kategorie“ für item nachführen: bei einem neu gewählten Asset
## die Auswahl mit der aktuellen Kategorie vorbelegen (bei Handszenen
## gesperrt), dann Vorschau, Sperrgrund und „Verschieben“.
func _update_category(item: Dictionary) -> void:
	var path := String(item["path"])
	if path != _category_source:
		_category_source = path
		var option: OptionButton = %MoveCategoryOption
		option.clear()
		var current := AssetCategory.category_of(path, _root_dir) if _root_dir != "" else ""
		if current == "":
			current = String(item.get("category", ""))
		var index := -1
		for id in AssetWrapper.categories_in(_root_dir):
			option.add_item(_catalog.category_name(StringName(id)) if _catalog != null else id)
			option.set_item_metadata(option.item_count - 1, id)
			if id == current:
				index = option.item_count - 1
		option.add_item(NEW_CATEGORY)
		option.set_item_metadata(option.item_count - 1, "")
		option.select(index if index >= 0 else option.item_count - 1)
		%MoveNewCategoryEdit.text = ""
		var movable := bool(item.get("wrapper", false)) and AssetCategory.category_of(path, _root_dir) != ""
		option.disabled = not movable
		%MoveNewCategoryEdit.editable = movable
	_update_category_state()


## Vorschau bzw. Sperrgrund und „Verschieben“ aus der aktuellen Auswahl;
## „Nichts geändert.“ (Ziel = aktuelle Kategorie) sperrt ohne Meldung.
func _update_category_state() -> void:
	if _chosen_asset == "":
		return
	%MoveNewCategoryEdit.visible = get_move_category() == ""
	_category_plan = category_checker.call(_chosen_asset, get_move_category(), get_move_category_name()) \
			if category_checker.is_valid() else {}
	var ok := bool(_category_plan.get("ok", false))
	var error := String(_category_plan.get("error", ""))
	var shown := "" if error == AssetCategory.NOTHING_CHANGED else error
	%MovePreviewLabel.text = String(_category_plan.get("text", ""))
	%MovePreviewLabel.visible = ok
	%MoveErrorLabel.text = shown
	%MoveErrorLabel.visible = shown != ""
	%MoveButton.disabled = not ok


func _on_category_input() -> void:
	_update_category_state()
	_show_category()


## Nach einer Eingabe im Bereich „Kategorie“ Vorschau und Button sichtbar
## scrollen.
func _show_category() -> void:
	if is_inside_tree() and not get_tree().process_frame.is_connected(_scroll_to_category):
		get_tree().process_frame.connect(_scroll_to_category, CONNECT_ONE_SHOT)


func _scroll_to_category() -> void:
	if %DetailScroll.visible:
		(%DetailScroll as ScrollContainer).ensure_control_visible(%MoveButton)


# --- Austauschen (#170) -------------------------------------------------------------

## Ziel-Asset wählen ("" = keins); die Quelle selbst ist nicht wählbar.
func set_replace_target(scene_path: String) -> void:
	_replace_target = scene_path if scene_path != _chosen_asset else ""
	update_detail()
	_show_replace()


func get_replace_target() -> String:
	return _replace_target


## Bereich: true = alle Gebiete, false = ein Gebiet (get_replace_zone).
func set_replace_all(all: bool) -> void:
	_replace_all = all
	update_detail()
	_show_replace()


func is_replace_all() -> bool:
	return _replace_all


## Gebiet für „Ein Gebiet“ (Gebiets-Szene; schaltet auf „Ein Gebiet“).
func set_replace_zone(zone_path: String) -> void:
	_replace_zone = zone_path
	_replace_all = false
	update_detail()
	_show_replace()


## Gebiet, auf das sich der Tausch bezieht; "" = alle Gebiete.
func get_replace_zone() -> String:
	return "" if _replace_all else _replace_zone


## Szenenpfade der Zielauswahl in Anzeigereihenfolge (ohne „Ziel wählen …“).
func get_replace_targets() -> PackedStringArray:
	var result := PackedStringArray()
	var option: OptionButton = %ReplaceTargetOption
	for i in option.item_count:
		if String(option.get_item_metadata(i)) != "":
			result.append(String(option.get_item_metadata(i)))
	return result


## Gebiets-Szenen der Gebietsauswahl.
func get_replace_zones() -> PackedStringArray:
	var result := PackedStringArray()
	var option: OptionButton = %ReplaceZoneOption
	for i in option.item_count:
		result.append(String(option.get_item_metadata(i)))
	return result


func get_replace_preview_text() -> String:
	return %ReplacePreviewLabel.text if %ReplacePreviewLabel.visible else ""


func get_replace_error_text() -> String:
	return %ReplaceErrorLabel.text if %ReplaceErrorLabel.visible else ""


func get_replace_hint_text() -> String:
	return %ReplaceHintLabel.text


func get_replace_button() -> Button:
	return %ReplaceButton


## Letzte Vorschau (wie AssetReplace.plan) oder {}.
func get_replace_plan() -> Dictionary:
	return _replace_plan


## Nach einer Eingabe im Bereich „Austauschen“ Vorschau und Button sichtbar
## scrollen, sobald die Angaben neu angeordnet sind.
func _show_replace() -> void:
	if is_inside_tree() and not get_tree().process_frame.is_connected(_scroll_to_replace):
		get_tree().process_frame.connect(_scroll_to_replace, CONNECT_ONE_SHOT)


func _scroll_to_replace() -> void:
	if %DetailScroll.visible:
		(%DetailScroll as ScrollContainer).ensure_control_visible(%ReplaceButton)


## Bereich „Austauschen“ für die Quelle source nachführen: Zielauswahl,
## Bereich, Gebietsauswahl, Vorschau bzw. Gründe und Button.
func _update_replace(source: String, usage: AssetUsage) -> void:
	if _replace_target == source:
		_replace_target = ""
	var targets: OptionButton = %ReplaceTargetOption
	targets.clear()
	targets.add_item(REPLACE_CHOOSE)
	targets.set_item_metadata(0, "")
	var target_index := 0
	for item in _assets:
		var path := String(item["path"])
		if path == source:
			continue
		targets.add_item(String(item["name"]))
		targets.set_item_metadata(targets.item_count - 1, path)
		targets.set_item_tooltip(targets.item_count - 1, BuildSaver.display_path(path))
		if path == _replace_target:
			target_index = targets.item_count - 1
	if target_index == 0:
		_replace_target = ""
	targets.select(target_index)
	var zones: OptionButton = %ReplaceZoneOption
	zones.clear()
	var zone_index := 0
	var in_zones := usage.zones_of(source) if usage != null else {}
	for zone_path: String in in_zones:
		zones.add_item(ZONE_LINE % [usage.zone_name(zone_path), in_zones[zone_path]])
		zones.set_item_metadata(zones.item_count - 1, zone_path)
		if zone_path == _replace_zone:
			zone_index = zones.item_count - 1
	if zones.item_count > 0:
		zones.select(zone_index)
		_replace_zone = String(zones.get_item_metadata(zone_index))
	else:
		_replace_zone = ""
	zones.visible = not _replace_all and zones.item_count > 0
	%ReplaceAllButton.set_pressed_no_signal(_replace_all)
	%ReplaceOneButton.set_pressed_no_signal(not _replace_all)
	_replace_plan = replace_checker.call(source, _replace_target, get_replace_zone()) \
			if replace_checker.is_valid() else {}
	var ok := bool(_replace_plan.get("ok", false))
	%ReplacePreviewLabel.text = String(_replace_plan.get("text", ""))
	%ReplacePreviewLabel.visible = ok
	var errors: PackedStringArray = _replace_plan.get("errors", PackedStringArray())
	%ReplaceErrorLabel.text = "\n".join(errors)
	%ReplaceErrorLabel.visible = not errors.is_empty()
	%ReplaceButton.disabled = not ok


## Art eines Katalog-Assets: „Wrapper“ oder „Handszene“.
static func asset_kind_text(item: Dictionary) -> String:
	return KIND_WRAPPER if item.get("wrapper", false) else KIND_HAND


## Zweite Zeile eines Eintrags: „Wrapper · 5× gesetzt“, „Handszene ·
## nirgends gesetzt“.
static func asset_info_text(item: Dictionary, total: int) -> String:
	return "%s · %s" % [asset_kind_text(item), USED_TIMES % total if total > 0 else USED_NOWHERE]


## Art und Datei des gewählten Assets: „Wrapper · assets/welt/zaeune/zaun.tscn
## · Modell assets/modelle/zaun.glb“ bzw. „Handszene · scenes/world/props/
## house.tscn · Katalog-Eintrag · von Hand gebaut – …“.
static func detail_kind_text(item: Dictionary, model: String) -> String:
	var parts := PackedStringArray([asset_kind_text(item), BuildSaver.display_path(String(item["path"]))])
	if item.get("wrapper", false):
		if model != "":
			parts.append(MODEL_TEXT % BuildSaver.display_path(model))
	else:
		if item.get("entry", false):
			parts.append(ENTRY_TEXT)
		parts.append(HAND_HINT)
	return " · ".join(parts)


## „Wo benutzt?“: eine Zeile je Gebiet („Startdorf: 3“) oder „Nirgends
## gesetzt.“.
static func usage_lines(usage: AssetUsage, scene_path: String) -> String:
	if usage == null or not usage.is_used(scene_path):
		return NOT_USED
	var lines := PackedStringArray()
	var zones := usage.zones_of(scene_path)
	for zone_path: String in zones:
		lines.append(ZONE_LINE % [usage.zone_name(zone_path), zones[zone_path]])
	return "\n".join(lines)


## „Zusammen 5 in 2 Gebieten (gespeicherter Stand).“ oder "".
static func usage_sum_text(usage: AssetUsage, scene_path: String) -> String:
	if usage == null or not usage.is_used(scene_path):
		return ""
	var zones := usage.zones_of(scene_path).size()
	return SUM_TEXT % [usage.total(scene_path), zones, "Gebiet" if zones == 1 else "Gebieten"]


## „Ungespeichert: +2 / −1“ aus BuildChanges.unsaved_scene_counts, "" ohne.
static func unsaved_text(counts: Dictionary) -> String:
	var added := 0
	var removed := 0
	for zone_path: String in counts:
		added += int(counts[zone_path].get("added", 0))
		removed += int(counts[zone_path].get("removed", 0))
	if added == 0 and removed == 0:
		return ""
	return UNSAVED_TEXT % [added, removed]


func _apply_view() -> void:
	if not is_node_ready():
		return
	%NewBox.visible = _view == VIEW_NEW
	%ListBox.visible = _view == VIEW_LIST
	%NewViewButton.set_pressed_no_signal(_view == VIEW_NEW)
	%ListViewButton.set_pressed_no_signal(_view == VIEW_LIST)
	%HintLabel.text = LIST_HINT if _view == VIEW_LIST else _new_hint


func _on_asset_toggled(on: bool, scene_path: String) -> void:
	if on:
		choose_asset(scene_path)
	elif _chosen_asset == scene_path:
		choose_asset("")


func _update_assets_pressed() -> void:
	for path: String in _asset_buttons:
		(_asset_buttons[path] as Button).set_pressed_no_signal(path == _chosen_asset)


# --- Hilfen ---------------------------------------------------------------------------

func _build_categories() -> void:
	var option: OptionButton = %CategoryOption
	var previous := ""
	if option.selected >= 0:
		previous = String(option.get_item_metadata(option.selected))
	var was_new := option.selected >= 0 and option.selected == option.item_count - 1
	option.clear()
	for id in AssetWrapper.categories_in(_root_dir):
		option.add_item(_catalog.category_name(StringName(id)) if _catalog != null else id)
		option.set_item_metadata(option.item_count - 1, id)
	option.add_item(NEW_CATEGORY)
	option.set_item_metadata(option.item_count - 1, "")
	var index := 0 if option.item_count > 1 else option.item_count - 1
	if was_new:
		index = option.item_count - 1
	for i in option.item_count - 1:
		if String(option.get_item_metadata(i)) == previous:
			index = i
	option.select(index)
	_on_category_selected()


func _on_category_selected() -> void:
	var option: OptionButton = %CategoryOption
	%NewCategoryEdit.visible = option.selected == option.item_count - 1
	update_state()


func _make_model_button(model: Dictionary) -> Button:
	var button := _make_entry_button(String(model["file"]), model_info_text(model),
			BuildSaver.display_path(model["path"]), _model_group, 64 if model["imported"] else 88)
	button.disabled = not model["imported"]
	button.set_meta(&"glb_path", model["path"])
	button.toggled.connect(_on_model_toggled.bind(String(model["path"])))
	return button


## Umschaltbarer ListEntryButton mit Titel und Hinweiszeile (ohne Bild).
func _make_entry_button(title_text: String, info_text: String, tooltip: String, group: ButtonGroup,
		height: int) -> Button:
	var button := Button.new()
	button.theme_type_variation = &"ListEntryButton"
	button.toggle_mode = true
	button.button_group = group
	button.focus_mode = Control.FOCUS_NONE
	button.tooltip_text = tooltip
	var margin := MarginContainer.new()
	margin.theme_type_variation = &"ListEntryMargin"
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var texts := VBoxContainer.new()
	texts.theme_type_variation = &"SlotColumn"
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(texts)
	var title := Label.new()
	title.text = title_text
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_child(title)
	var info := Label.new()
	info.theme_type_variation = &"SmallHintText"
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.text = info_text
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_child(info)
	# Höhe nach dem Inhalt (die Hinweiszeile kann umbrechen).
	button.custom_minimum_size = Vector2(0, height)
	return button


## Zweite Zeile eines Eintrags: Pfad bzw. Hinweis „noch nicht importiert“.
static func model_info_text(model: Dictionary) -> String:
	if not model["imported"]:
		return AssetWrapper.NOT_IMPORTED
	return BuildSaver.display_path(String(model["path"]).get_base_dir()) + "/"


func _on_model_toggled(on: bool, glb_path: String) -> void:
	if on:
		choose(glb_path)
	elif _chosen == glb_path:
		choose("")


func _update_pressed() -> void:
	for path: String in _model_buttons:
		(_model_buttons[path] as Button).set_pressed_no_signal(path == _chosen)
