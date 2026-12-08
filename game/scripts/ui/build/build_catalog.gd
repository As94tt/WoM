class_name BuildCatalogPanel
extends PanelContainer
## Katalog-Leiste des Werkzeugs „Objekte“ im Bau-Modus (Ticket #106), am
## linken Rand, nur sichtbar, solange das Werkzeug gewählt ist. Werkzeug,
## kein Teil des Spiel-Interfaces (UI-Styleguide, „Bau-Modus“).
##
## Aufbau (ButtonList): Titel „Katalog“, Suchfeld, Kategorien als
## ChoiceButtons („Alle“ und je Kategorie mit Anzahl), seit #155 die Schalter
## „Zufällige Drehung“ und „Zufällige Größe“ (CheckButtons untereinander,
## ButtonList, Standard aus, ohne Fokus), darunter die
## Einträge als ListEntryButtons mit Vorschaubild (64 px), Name und einer
## Zeile „Kategorie“ bzw. „Kategorie · ohne Kollision“; ganz unten die
## Bedienung. Ein Klick wählt einen Eintrag (item_chosen), ein zweiter Klick
## auf denselben hebt die Wahl auf (item_cleared).

signal item_chosen(scene_path: String)
signal item_cleared
## Schalter „Zufällige Drehung“ bzw. „Zufällige Größe“ umgelegt (#155).
signal random_yaw_toggled(on: bool)
signal random_scale_toggled(on: bool)

const THUMB_SIZE := 64
const ALL := &""

var _catalog: AssetCatalog = null
var _thumbnails: AssetThumbnails = null
var _category: StringName = ALL
var _chosen := ""
var _category_group := ButtonGroup.new()
var _item_group := ButtonGroup.new()
var _category_buttons: Dictionary[StringName, Button] = {}
## Szenenpfad → Button
var _item_buttons: Dictionary = {}


func _ready() -> void:
	add_to_group(&"blocks_game_input")
	_item_group.allow_unpress = true
	%SearchEdit.text_changed.connect(func(_text: String) -> void: refresh())
	%SearchEdit.text_submitted.connect(func(_text: String) -> void: %SearchEdit.release_focus())
	%RandomYawCheck.toggled.connect(func(on: bool) -> void: random_yaw_toggled.emit(on))
	%RandomScaleCheck.toggled.connect(func(on: bool) -> void: random_scale_toggled.emit(on))


func setup(catalog: AssetCatalog, thumbnails: AssetThumbnails) -> void:
	_catalog = catalog
	_thumbnails = thumbnails
	if _thumbnails != null and not _thumbnails.thumbnail_ready.is_connected(_on_thumbnail_ready):
		_thumbnails.thumbnail_ready.connect(_on_thumbnail_ready)
	_build_categories()
	refresh()


func set_hint(text: String) -> void:
	%HintLabel.text = text


## Stand der Zufall-Schalter (#155) ohne Signal.
func set_random(yaw_on: bool, scale_on: bool) -> void:
	%RandomYawCheck.set_pressed_no_signal(yaw_on)
	%RandomScaleCheck.set_pressed_no_signal(scale_on)


func get_random_yaw_check() -> CheckButton:
	return %RandomYawCheck


func get_random_scale_check() -> CheckButton:
	return %RandomScaleCheck


## Kategorie wählen (&"" = alle).
func select_category(category: StringName) -> void:
	_category = category
	for id: StringName in _category_buttons:
		_category_buttons[id].set_pressed_no_signal(id == category)
	refresh()


func get_category() -> StringName:
	return _category


func set_search(text: String) -> void:
	%SearchEdit.text = text
	refresh()


## Eintrag wählen (ohne Signal, z. B. für Tests und die Tour).
func choose(scene_path: String) -> void:
	_chosen = scene_path
	_update_pressed()


func clear_choice() -> void:
	_chosen = ""
	_update_pressed()


func get_chosen() -> String:
	return _chosen


## Szenenpfade der sichtbaren Einträge in Anzeigereihenfolge.
func get_visible_items() -> PackedStringArray:
	var result := PackedStringArray()
	for child in %Items.get_children():
		if child.has_meta(&"scene_path"):
			result.append(child.get_meta(&"scene_path"))
	return result


func get_item_button(scene_path: String) -> Button:
	return _item_buttons.get(scene_path)


func get_category_button(category: StringName) -> Button:
	return _category_buttons.get(category)


## Liste neu aufbauen (Kategorie, Suche).
func refresh() -> void:
	for child in %Items.get_children():
		%Items.remove_child(child)
		child.queue_free()
	_item_buttons.clear()
	if _catalog == null:
		return
	var items := _catalog.get_items(_category, %SearchEdit.text)
	for item in items:
		var button := _make_item_button(item)
		%Items.add_child(button)
		_item_buttons[item["path"]] = button
	%EmptyLabel.visible = items.is_empty()
	_update_pressed()


func _build_categories() -> void:
	for child in %Categories.get_children():
		%Categories.remove_child(child)
		child.queue_free()
	_category_buttons.clear()
	var total := _catalog.get_items().size()
	_add_category_button(ALL, "Alle (%d)" % total)
	for category in _catalog.get_categories():
		_add_category_button(category["id"], "%s (%d)" % [category["name"], category["count"]])
	# Neu eingelesen (#162): fehlt die gewählte Kategorie, gilt „Alle“.
	if not _category_buttons.has(_category):
		_category = ALL
	_category_buttons[_category].set_pressed_no_signal(true)


func _add_category_button(id: StringName, text: String) -> void:
	var button := Button.new()
	button.theme_type_variation = &"ChoiceButton"
	button.text = text
	button.toggle_mode = true
	button.button_group = _category_group
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(select_category.bind(id))
	%Categories.add_child(button)
	_category_buttons[id] = button


func _make_item_button(item: Dictionary) -> Button:
	var button := Button.new()
	button.theme_type_variation = &"ListEntryButton"
	button.toggle_mode = true
	button.button_group = _item_group
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0, THUMB_SIZE + 24)
	button.tooltip_text = String(item["path"]).trim_prefix("res://")
	button.set_meta(&"scene_path", item["path"])
	button.toggled.connect(_on_item_toggled.bind(String(item["path"])))
	var margin := MarginContainer.new()
	margin.theme_type_variation = &"ListEntryMargin"
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var row := HBoxContainer.new()
	row.theme_type_variation = &"InlineRow"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(row)
	var picture := TextureRect.new()
	picture.name = "Picture"
	picture.custom_minimum_size = Vector2(THUMB_SIZE, THUMB_SIZE)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.texture = _thumbnails.get_thumbnail(item["path"]) if _thumbnails != null else null
	row.add_child(picture)
	var texts := VBoxContainer.new()
	texts.theme_type_variation = &"SlotColumn"
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	var title := Label.new()
	title.text = item["name"]
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_child(title)
	var info := Label.new()
	info.theme_type_variation = &"SmallHintText"
	info.text = item_info_text(item)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_child(info)
	return button


## Zweite Zeile eines Eintrags, z. B. „Bäume“ oder „Zäune · ohne Kollision“.
func item_info_text(item: Dictionary) -> String:
	var text := _catalog.category_name(item["category"]) if _catalog != null else String(item["category"])
	if not item["collision"]:
		text += " · " + AssetCatalog.NO_COLLISION_HINT
	return text


func _on_item_toggled(on: bool, scene_path: String) -> void:
	if on:
		_chosen = scene_path
		item_chosen.emit(scene_path)
	elif _chosen == scene_path:
		_chosen = ""
		item_cleared.emit()


func _update_pressed() -> void:
	for path: String in _item_buttons:
		(_item_buttons[path] as Button).set_pressed_no_signal(path == _chosen)


func _on_thumbnail_ready(scene_path: String, texture: Texture2D) -> void:
	var button: Button = _item_buttons.get(scene_path)
	if button != null:
		var picture := button.find_child("Picture", true, false) as TextureRect
		if picture != null:
			picture.texture = texture
