class_name BuildAssetPanel
extends PanelContainer
## Asset-Manager des Werkzeugs „Assets“ im Bau-Modus (Ticket #162, W7a), am
## linken Rand wie die Katalog-Leiste, nur sichtbar, solange das Werkzeug
## gewählt ist. Werkzeug, kein Teil des Spiel-Interfaces (UI-Styleguide,
## „Bau-Modus: Asset-Manager“).
##
## Aufbau (ButtonList): Titel „Assets“, Zeile mit dem Eingangsordner, Liste
## der noch nicht eingebundenen .glb als ListEntryButtons (Dateiname, zweite
## Zeile Pfad bzw. „Noch nicht importiert – …“; nicht importierte sind
## deaktiviert), darunter das Formular: Name (LineEdit), Kategorie
## (OptionButton mit den vorhandenen Ordnern und „Neue Kategorie …“, dann ein
## LineEdit für den Namen), Kollision („Kiste“ / „keine“ als ChoiceButtons),
## Schalter „Auf den Boden setzen“, die Zieldatei, der Grund, warum
## „Anlegen“ gesperrt ist (ErrorText), und der Button „Anlegen“.
## Kommt das Spielfenster wieder in den Vordergrund (z. B. nachdem der
## Editor ein Modell eingelesen hat), wird die Liste neu eingelesen.

## „Anlegen“ gedrückt (Formular wie AssetWrapper.validate).
signal create_requested(form: Dictionary)

const NEW_CATEGORY := "Neue Kategorie …"
const EMPTY_TEXT := "Keine neuen Modelle in %s."
const INBOX_TEXT := "Neue Modelle aus %s"
const FILE_TEXT := "Datei: %s"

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


func _ready() -> void:
	add_to_group(&"blocks_game_input")
	_model_group.allow_unpress = true
	%BoxButton.button_group = _collision_group
	%NoneButton.button_group = _collision_group
	%BoxButton.toggled.connect(func(_on: bool) -> void: update_state())
	%NoneButton.toggled.connect(func(_on: bool) -> void: update_state())
	%GroundCheck.toggled.connect(func(_on: bool) -> void: update_state())
	%NameEdit.text_changed.connect(func(_text: String) -> void: update_state())
	%NameEdit.text_submitted.connect(func(_text: String) -> void: %NameEdit.release_focus())
	%NewCategoryEdit.text_changed.connect(func(_text: String) -> void: update_state())
	%NewCategoryEdit.text_submitted.connect(func(_text: String) -> void: %NewCategoryEdit.release_focus())
	%CategoryOption.item_selected.connect(func(_index: int) -> void: _on_category_selected())
	%CreateButton.pressed.connect(func() -> void: create_requested.emit(get_form()))


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and is_visible_in_tree():
		refresh()


## Ordner und Katalog (für belegte IDs und Kategorienamen); liest neu ein.
func setup(inbox_dir: String, root_dir: String, catalog: AssetCatalog) -> void:
	_inbox_dir = inbox_dir
	_root_dir = root_dir
	_catalog = catalog
	refresh()


func set_hint(text: String) -> void:
	%HintLabel.text = text


## Liste und Kategorien neu einlesen; Wahl und Eingaben bleiben, soweit es
## sie noch gibt.
func refresh() -> void:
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
	%NoneButton.button_pressed = collision == AssetWrapper.COLLISION_NONE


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
			"collision": AssetWrapper.COLLISION_NONE if %NoneButton.button_pressed else AssetWrapper.COLLISION_BOX,
			"ground_snap": %GroundCheck.button_pressed}


## Grund, warum „Anlegen“ gesperrt ist, oder "".
func get_error() -> String:
	return AssetWrapper.validate(get_form(), _root_dir, _catalog)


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
	var button := Button.new()
	button.theme_type_variation = &"ListEntryButton"
	button.toggle_mode = true
	button.button_group = _model_group
	button.focus_mode = Control.FOCUS_NONE
	button.disabled = not model["imported"]
	button.tooltip_text = BuildSaver.display_path(model["path"])
	button.set_meta(&"glb_path", model["path"])
	button.toggled.connect(_on_model_toggled.bind(String(model["path"])))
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
	title.text = model["file"]
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_child(title)
	var info := Label.new()
	info.theme_type_variation = &"SmallHintText"
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.text = model_info_text(model)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_child(info)
	# Höhe nach dem Inhalt (die Hinweiszeile bricht um).
	button.custom_minimum_size = Vector2(0, 64 if model["imported"] else 88)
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
