class_name BuildNpcPanel
extends PanelContainer
## NPC-Panel des Bau-Modus (Ticket #164, W6a-1), rechts oben, nur sichtbar,
## solange das Werkzeug „NPCs“ gewählt ist. Werkzeug, kein Teil des
## Spiel-Interfaces (UI-Styleguide, „Bau-Modus: Werkzeug „NPCs““). Reine
## Anzeige: das Werkzeug (BuildNpcTool) setzt Auswahl, Werte, Prüfergebnis
## und Bedienzeile, Eingaben gehen als Signale zurück.
##
## Aufbau (ButtonList): Titel „NPCs“ (Subtitle), Auswahlliste „NPC *“
## (Feld-Baustein TableChoiceField, Verweis auf npcs.csv, Pflicht; Einträge
## „Marta Kesselbach (haendlerin)“, nach ID sortiert) und die Bedienzeile
## (SmallHintText).
##
## Seit #176 (W6a-2) darunter:
## - Button „Neu …“: öffnet im Panel ein Namensfeld mit „Anlegen“ und
##   „Abbrechen“ (Enter = Anlegen); ein Grund, warum nichts angelegt wurde,
##   steht darunter (ErrorText).
## - Die Felder des gewählten NPC (Feld-Bausteine aus dem Schema von
##   npcs.csv, nur EDIT_COLUMNS): name, titel, gesinnung, farbe, groesse und
##   begruessungen (TableLinesField, eine Begrüßung pro Zeile). Die ID steht
##   nur als Text darüber; modell, reichweite und notiz erscheinen nicht.
##   Fehler der Prüfung stehen am Feld, Fehler ohne Feld darunter.
##
## Seit #179 (W6a-3):
## - Lage: Das Panel beginnt unter der Werkzeugleiste (set_toolbar:
##   Unterkante + TOOLBAR_GAP, folgt BuildToolbar.layout_changed und der
##   Fenstergröße) und reicht höchstens bis BOTTOM_MARGIN über den unteren
##   Rand. Titel, Auswahlliste, „Neu …“ und Bedienzeile stehen fest; ID,
##   Felder und Rollen liegen in einem Scrollbereich (nur senkrecht), dessen
##   Höhe _fit_scroll auf min(Inhalt, verfügbarer Platz) setzt.
## - Abschnitt „Rollen (npc_rollen.csv)“ (show_roles): je Rolle ein Block
##   mit Kopfzeile „1. Händler (Hauptrolle)“ und den Buttons „Früher“,
##   „Später“, „Entfernen“, darunter die Parameterauswahl (Händler-ID bzw.
##   Klasse) und beim Lehrer der Ablehnungstext. Darunter „Rolle
##   hinzufügen“ (nur Rollen, die der NPC noch nicht hat), Hinweise und
##   Ablehnungen. Eingaben gehen als Signale an das Werkzeug.
##
## Seit #181 (W6a-4):
## - Im Anlegebereich die Auswahl „Vorlage“ (set_templates; „Normaler NPC“
##   ist bei jedem Öffnen vorgewählt). „Anlegen“ sendet Name und Vorlage.
## - Neben „Neu …“ die Schaltfläche „Eintrag löschen“ (ohne Rückfrage,
##   Strg+Z nimmt zurück); eine Ablehnung mit allen Gründen steht darunter
##   (ErrorText, show_delete_error). Ohne NPC (leere Liste) ist sie aus.
## - focus_role_parameter: Parameterauswahl einer Rolle sichtbar scrollen und
##   fokussieren (nach dem Anlegen mit der Vorlage „Warenverkäufer“).

## NPC gewählt (auch erneut derselbe: Setzen wieder an).
signal npc_chosen(npc_id: String)
## „Anlegen“ mit diesem Namen und dieser Vorlage gedrückt (#176, Vorlage
## seit #181).
signal create_requested(name_text: String, template_id: String)
## „Eintrag löschen“ gedrückt (#181).
signal delete_requested
## Gültiger, geänderter Wert des gewählten NPC (#176).
signal cell_committed(column_name: String, text: String)
## Anzahl ungültiger (nicht übernommener) Eingaben hat sich geändert (#176).
signal input_errors_changed(count: int)
## „Hinzufügen“ mit dieser Rolle (#179).
signal role_add_requested(role_id: String)
## „Entfernen“ einer Rolle (#179).
signal role_remove_requested(role_id: String)
## „Früher“ (-1) bzw. „Später“ (+1) (#179).
signal role_move_requested(role_id: String, delta: int)
## Gültiger, geänderter Parameter oder Text einer Rolle (#179).
signal role_cell_committed(role_id: String, column_name: String, text: String)

## Spalte der Auswahlliste.
const NPC_COLUMN := "NPC"
## Bearbeitbare Spalten von npcs.csv in Anzeigereihenfolge (#176).
const EDIT_COLUMNS: Array[String] = ["name", "titel", "gesinnung", "farbe", "groesse", "begruessungen"]
const GREETINGS_COLUMN := "begruessungen"
const ID_TEXT := "ID: %s (fest)"
const GREETING_HINT := "Eine Begrüßung pro Zeile, beim Ansprechen wird eine zufällig gewählt · Platzhalter {name} und {klasse} · „|“ nicht erlaubt · Feld verlassen übernimmt"
const CREATE_HINT := "Die ID entsteht aus dem Namen und bleibt danach fest · danach eine Begrüßung eintragen"

## Rollen (#179): Anzeigenamen, Beschriftung der Parameter.
const ROLE_NAMES := {"einfach": "Gespräch", "questgeber": "Questgeber", "haendler": "Händler", "lehrer": "Lehrer"}
const PARAMETER_LABELS := {"haendler": "Händler-ID *", "lehrer": "Klasse *"}
const PARAMETER_DESCRIPTIONS := {
	"haendler": "Händler-ID aus haendler.csv: Der NPC verkauft deren Waren. Gleiche ID = gleiche Waren.",
	"lehrer": "Klasse, die dieser Lehrer unterrichtet.",
}
const PARAMETER_COLUMN := "parameter"
const TEXT_COLUMN := "text"
const TEXT_LABEL := "Ablehnungstext"
const MAIN_ROLE_SUFFIX := " (Hauptrolle)"
const NO_ROLE_HINT := "Ohne Rolle zeigt der Dialog nur die Begrüßung."
const PAGES_WITHOUT_SIMPLE_HINT := "Gesprächsseiten werden ohne die Rolle „einfach“ nicht gezeigt."
const TRAINER_TEXT_HINT := "Ohne Ablehnungstext gilt der Standardtext."
const NO_FREE_ROLE := "Alle Rollen vergeben"
## Lage (#179): Abstand unter der Werkzeugleiste, Rand unten, Rand oben ohne
## Leiste, kleinste Höhe des Scrollbereichs.
const TOOLBAR_GAP := 8.0
const BOTTOM_MARGIN := 32.0
const TOP_MARGIN := 32.0
const MIN_SCROLL_HEIGHT := 80.0

var _npc_field: TableChoiceField = null
var _schema: TableSchema = null
var _fields: Dictionary[String, TableField] = {}
var _input_errors := 0
var _npc := ""
## Rollen (#179): role_id → {"block", "label", "parameter", "text", "hint",
## "earlier", "later", "remove"}; _role_shape erkennt, ob die Blöcke neu
## gebaut werden müssen.
var _roles: Dictionary = {}
var _role_order := PackedStringArray()
var _role_shape := ""
var _role_rejection := ""
var _role_check_lines := PackedStringArray()
var _role_schema: TableSchema = null
var _toolbar: BuildToolbar = null
var _fit_queued := false
var _scroll_target := ""
## Vorlagen (#181): [{"id", "label"}], die erste ist vorgewählt.
var _templates: Array = []


func _ready() -> void:
	add_to_group(&"blocks_game_input")
	var npc := ColumnSchema.new()
	npc.name = NPC_COLUMN
	npc.type = ColumnSchema.Type.REF
	npc.ref_table = "npcs"
	npc.ref_label = "NPC"
	npc.required = true
	npc.description = "NPC aus npcs.csv, der gesetzt und unten bearbeitet wird. Name, Aussehen und Rollen kommen aus den Tabellen und gelten für alle Punkte mit diesem NPC."
	_npc_field = TableField.create(npc) as TableChoiceField
	%NpcBox.add_child(_npc_field)
	# Auch ein erneuter Klick auf denselben Eintrag zählt (Setzen wieder an).
	_npc_field.get_option_button().get_popup().index_pressed.connect(func(index: int) -> void:
		var ids := _npc_field.get_ids()
		if index >= 0 and index < ids.size():
			npc_chosen.emit(ids[index]))
	_npc_field.committed.connect(func(_column: String, text: String) -> void: npc_chosen.emit(text))
	# Neu … (#176)
	%NewButton.tooltip_text = "Neuen NPC-Eintrag in npcs.csv anlegen (ungespeichert, Strg+Z nimmt zurück)."
	%NewButton.pressed.connect(open_create)
	%CreateButton.pressed.connect(func() -> void: create_requested.emit(%NameEdit.text, get_template()))
	%NameEdit.text_submitted.connect(func(text: String) -> void: create_requested.emit(text, get_template()))
	# Vorlage und Eintrag löschen (#181).
	%TemplateOption.tooltip_text = "Belegt die Rollen des neuen NPC vor (in npc_rollen.csv, im Panel änderbar)."
	%DeleteButton.tooltip_text = "NPC-Eintrag samt Rollen löschen (ohne Rückfrage, Strg+Z nimmt zurück). Geht nur, wenn kein Punkt, keine Quest und keine Gesprächsseite ihn nutzt."
	%DeleteButton.pressed.connect(func() -> void: delete_requested.emit())
	%CancelButton.pressed.connect(close_create)
	%CreateHint.text = CREATE_HINT
	%GreetingHint.text = GREETING_HINT
	# Rollen (#179).
	%AddButton.tooltip_text = "Rolle für diesen NPC in npc_rollen.csv anlegen (ungespeichert, Strg+Z nimmt zurück)."
	%AddButton.pressed.connect(func() -> void:
		var role := get_add_choice()
		if role != "":
			role_add_requested.emit(role))
	# Lage (#179): Scrollbereich an den Inhalt anpassen.
	%EditBox.minimum_size_changed.connect(_queue_fit)
	%EditBox.visibility_changed.connect(_queue_fit)
	visibility_changed.connect(_update_layout)
	get_viewport().size_changed.connect(_update_layout)
	_update_layout()


## Gewählten NPC und Bedienzeile zeigen.
func show_for(npc_id: String, hint: String) -> void:
	_npc_field.set_text(npc_id)
	%ControlsHint.text = hint


## Einträge der Auswahlliste neu setzen (#176): [{"id", "label"}].
func set_options(options: Array) -> void:
	_npc_field.set_options(options)


## Felder des NPC npc_id mit den Zellen cells ({Spalte: Text}; {} = keiner
## gewählt, die Felder verschwinden) und dem Schema von npcs.csv füllen
## (#176). Nicht übernommene Eingaben verfallen.
func show_npc(npc_id: String, cells: Dictionary, schema: TableSchema) -> void:
	if schema != _schema:
		_build_fields(schema)
	if npc_id != _npc:
		_role_rejection = ""
	if npc_id != _npc:
		show_delete_error("")
		# Anderer NPC (auch nach dem Löschen, #181): Felder von oben zeigen.
		(%Scroll as ScrollContainer).scroll_vertical = 0
	_npc = npc_id
	%DeleteButton.disabled = cells.is_empty()
	%EditBox.visible = not cells.is_empty()
	%Scroll.visible = not cells.is_empty()
	%IdLabel.text = ID_TEXT % npc_id
	for column_name: String in _fields:
		_fields[column_name].set_text(str(cells.get(column_name, "")))
	_count_input_errors()


## Prüfergebnis der Zeile (#176): errors {Spalte → Meldung} markiert die
## Felder (Wert bleibt); Fehler anderer Spalten stehen unter den Feldern.
func set_check(errors: Dictionary) -> void:
	var other := PackedStringArray()
	for column_name: String in errors:
		if not _fields.has(column_name):
			other.append(str(errors[column_name]))
	for column_name: String in _fields:
		_fields[column_name].set_check_error(str(errors.get(column_name, "")))
	%CheckLabel.text = "\n".join(other)
	%CheckLabel.visible = not other.is_empty()


# --- Rollen (#179) ----------------------------------------------------------------------

## Rollen des NPC zeigen: rows = [{"key", "role", "cells"}] in Anzeige-
## reihenfolge (BuildMode.npc_role_rows), options_by_role = {Rolle:
## [{"id", "label"}]} für die Parameter, check_errors = {Rolle: {Spalte:
## Meldung}}, free_roles = Rollen für „Rolle hinzufügen“, has_pages = der NPC
## hat Gesprächsseiten. Die Blöcke werden nur neu gebaut, wenn sich Rollen
## oder ihre Reihenfolge ändern; sonst bekommen die Felder die Werte.
func show_roles(npc_id: String, rows: Array, options_by_role: Dictionary, check_errors: Dictionary,
		free_roles := PackedStringArray(), has_pages := false) -> void:
	if npc_id != _npc:
		_role_rejection = ""
	var order := PackedStringArray()
	for entry: Dictionary in rows:
		order.append(str(entry["role"]))
	var shape := "%s:%s:%s" % [npc_id, ",".join(order), JSON.stringify(options_by_role)]
	if shape != _role_shape:
		_build_roles(rows, options_by_role)
		_role_shape = shape
	_role_check_lines = PackedStringArray()
	var has_simple := false
	for i in rows.size():
		var entry: Dictionary = rows[i]
		var role := str(entry["role"])
		var cells: Dictionary = entry["cells"]
		var parts: Dictionary = _roles[role]
		has_simple = has_simple or role == "einfach"
		(parts["label"] as Label).text = "%d. %s%s" % [i + 1, role_name(role), MAIN_ROLE_SUFFIX if i == 0 else ""]
		(parts["earlier"] as Button).disabled = i == 0
		(parts["later"] as Button).disabled = i == rows.size() - 1
		var errors: Dictionary = check_errors.get(role, {})
		for column_name: String in errors:
			var shown := (column_name == PARAMETER_COLUMN and parts["parameter"] != null) \
					or (column_name == TEXT_COLUMN and parts["text"] != null)
			if not shown:
				_role_check_lines.append("%s: %s" % [role_name(role), errors[column_name]])
		for column_name: String in [PARAMETER_COLUMN, TEXT_COLUMN]:
			var field: TableField = parts[column_name]
			if field != null:
				field.set_text(str(cells.get(column_name, "")))
				field.set_check_error(str(errors.get(column_name, "")))
		if parts["hint"] != null:
			(parts["hint"] as Label).visible = str(cells.get(TEXT_COLUMN, "")).strip_edges() == ""
	# Hinweise wie die Warnungen der Datenprüfung (NpcDataCheck).
	var hints := PackedStringArray()
	if rows.is_empty():
		hints.append(NO_ROLE_HINT)
	if has_pages and not has_simple:
		hints.append(PAGES_WITHOUT_SIMPLE_HINT)
	%RoleHint.text = "\n".join(hints)
	%RoleHint.visible = not hints.is_empty()
	# Rolle hinzufügen: nur Rollen, die der NPC noch nicht hat.
	var add := %AddOption as OptionButton
	var previous := get_add_choice()
	add.clear()
	for role in free_roles:
		add.add_item(role_option_label(role))
		add.set_item_metadata(add.item_count - 1, role)
		if role == previous:
			add.select(add.item_count - 1)
	if free_roles.is_empty():
		add.add_item(NO_FREE_ROLE)
		add.set_item_metadata(0, "")
	add.disabled = free_roles.is_empty()
	%AddButton.disabled = free_roles.is_empty()
	_update_role_error()
	_count_input_errors()


## Ablehnung einer Rollen-Aktion zeigen ("" = keine), z. B. „Rolle
## „questgeber“ bleibt: …“.
func show_role_error(message: String) -> void:
	_role_rejection = message
	_update_role_error()


func get_role_error() -> String:
	return %RoleError.text if %RoleError.visible else ""


## Rollen in Anzeigereihenfolge.
func get_role_ids() -> PackedStringArray:
	return _role_order


## Kopfzeile eines Rollenblocks, z. B. „1. Händler (Hauptrolle)“.
func get_role_title(role_id: String) -> String:
	var parts: Dictionary = _roles.get(role_id, {})
	return (parts["label"] as Label).text if not parts.is_empty() else ""


## Parameterauswahl (Händler-ID, Klasse) einer Rolle oder null.
func get_role_parameter(role_id: String) -> TableChoiceField:
	return _roles.get(role_id, {}).get(PARAMETER_COLUMN) as TableChoiceField


## Feld „Ablehnungstext“ (Lehrer) oder null.
func get_role_text(role_id: String) -> TableTextField:
	return _roles.get(role_id, {}).get(TEXT_COLUMN) as TableTextField


## Hinweis „Ohne Ablehnungstext gilt der Standardtext.“ sichtbar?
func is_role_text_hint_visible(role_id: String) -> bool:
	var hint: Label = _roles.get(role_id, {}).get("hint")
	return hint != null and hint.visible


func get_role_button(role_id: String, which: String) -> Button:
	return _roles.get(role_id, {}).get(which) as Button


func get_role_hint() -> String:
	return %RoleHint.text if %RoleHint.visible else ""


func get_role_block(role_id: String) -> Control:
	return _roles.get(role_id, {}).get("block") as Control


## Rollen der Auswahl „Rolle hinzufügen“.
func get_add_roles() -> PackedStringArray:
	var result := PackedStringArray()
	var add := %AddOption as OptionButton
	for i in add.item_count:
		if str(add.get_item_metadata(i)) != "":
			result.append(str(add.get_item_metadata(i)))
	return result


## Gewählte Rolle in „Rolle hinzufügen“ ("" = keine).
func get_add_choice() -> String:
	var add := %AddOption as OptionButton
	return str(add.get_item_metadata(add.selected)) if add.selected >= 0 else ""


## Rolle in „Rolle hinzufügen“ wählen (Tests, Tour).
func select_add_role(role_id: String) -> bool:
	var add := %AddOption as OptionButton
	for i in add.item_count:
		if str(add.get_item_metadata(i)) == role_id:
			add.select(i)
			return true
	return false


func get_add_button() -> Button:
	return %AddButton


## Block einer Rolle sichtbar scrollen (nach dem Hinzufügen).
func scroll_to_role(role_id: String) -> void:
	_scroll_target = role_id
	_queue_fit()


## Anzeigename einer Rolle („Händler“), unbekannte Rollen mit ihrer ID.
static func role_name(role_id: String) -> String:
	return ROLE_NAMES.get(role_id, role_id)


## Eintrag in „Rolle hinzufügen“: „Händler (haendler)“.
static func role_option_label(role_id: String) -> String:
	var shown := role_name(role_id)
	return "%s (%s)" % [shown, role_id] if shown != role_id else role_id


func _build_roles(rows: Array, options_by_role: Dictionary) -> void:
	# Nicht aus dem Baum nehmen: der Aufruf kommt oft aus einem Button des
	# alten Blocks (Früher, Entfernen); versteckt und später gelöscht.
	for child in %RoleList.get_children():
		if not child.is_queued_for_deletion():
			(child as Control).visible = false
			child.name = "Old_" + child.name
			child.queue_free()
	_roles.clear()
	_role_order = PackedStringArray()
	for entry: Dictionary in rows:
		var role := str(entry["role"])
		_role_order.append(role)
		_roles[role] = _build_role_block(role, options_by_role.get(role, []))


func _build_role_block(role: String, options: Array) -> Dictionary:
	var block := VBoxContainer.new()
	block.name = "Role_" + role
	block.theme_type_variation = &"ButtonList"
	%RoleList.add_child(block)
	# Kopfzeile allein (bei 400 px Breite passt der Name neben drei Buttons
	# nicht), darunter die Buttons.
	var label := Label.new()
	label.name = "TitleLabel"
	label.theme_type_variation = &"SmallLabel"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.tooltip_text = "Rolle %s in npc_rollen.csv. Die erste Rolle ist die Hauptrolle (Mauszeiger), der Dialog zeigt die Optionen in dieser Reihenfolge." % role
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	block.add_child(label)
	var head := HBoxContainer.new()
	head.name = "Buttons"
	head.theme_type_variation = &"ButtonRow"
	block.add_child(head)
	var parts := {"block": block, "label": label, PARAMETER_COLUMN: null, TEXT_COLUMN: null, "hint": null}
	for button_entry: Array in [["earlier", "Früher", -1], ["later", "Später", 1], ["remove", "Entfernen", 0]]:
		var button := Button.new()
		button.name = str(button_entry[0]).to_pascal_case()
		button.text = button_entry[1]
		button.focus_mode = Control.FOCUS_NONE
		var delta: int = button_entry[2]
		if delta == 0:
			button.tooltip_text = "Rolle entfernen (ungespeichert, Strg+Z nimmt zurück)."
			button.pressed.connect(func() -> void: role_remove_requested.emit(role))
		else:
			button.tooltip_text = "Reihenfolge mit der Rolle %s tauschen." % ("davor" if delta < 0 else "danach")
			button.pressed.connect(func() -> void: role_move_requested.emit(role, delta))
		head.add_child(button)
		parts[button_entry[0]] = button
	if PARAMETER_LABELS.has(role):
		var column := ColumnSchema.new()
		column.name = PARAMETER_COLUMN
		column.type = ColumnSchema.Type.REF
		column.required = true
		column.description = PARAMETER_DESCRIPTIONS.get(role, "")
		var field := TableField.create(column, options) as TableChoiceField
		field.set_label_text(PARAMETER_LABELS[role])
		# Lange Einträge („id (fehlt)“) verbreitern das Panel nicht.
		field.get_option_button().clip_text = true
		block.add_child(field)
		field.committed.connect(func(name: String, text: String) -> void: role_cell_committed.emit(role, name, text))
		field.input_error_changed.connect(func(_field: TableField) -> void: _count_input_errors())
		parts[PARAMETER_COLUMN] = field
	if role == "lehrer":
		var text_column := _role_text_column()
		if text_column != null:
			var text_field := TableField.create(text_column)
			text_field.set_label_text(TEXT_LABEL)
			block.add_child(text_field)
			text_field.committed.connect(func(name: String, text: String) -> void: role_cell_committed.emit(role, name, text))
			text_field.input_error_changed.connect(func(_field: TableField) -> void: _count_input_errors())
			parts[TEXT_COLUMN] = text_field
			var hint := Label.new()
			hint.name = "TextHint"
			hint.theme_type_variation = &"SmallHintText"
			hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			hint.text = TRAINER_TEXT_HINT
			block.add_child(hint)
			parts["hint"] = hint
	return parts


func _role_text_column() -> ColumnSchema:
	if _role_schema == null:
		_role_schema = load("res://data/schemas/npc_rollen.tres") as TableSchema
	return _role_schema.get_column(TEXT_COLUMN) if _role_schema != null else null


func _update_role_error() -> void:
	var lines := PackedStringArray()
	if _role_rejection != "":
		lines.append(_role_rejection)
	lines.append_array(_role_check_lines)
	%RoleError.text = "\n".join(lines)
	%RoleError.visible = not lines.is_empty()


# --- Lage (#179) ------------------------------------------------------------------------

## Werkzeugleiste, unter der das Panel beginnt (null = Rand oben).
func set_toolbar(toolbar: BuildToolbar) -> void:
	if _toolbar != null and _toolbar.layout_changed.is_connected(_update_layout):
		_toolbar.layout_changed.disconnect(_update_layout)
	_toolbar = toolbar
	if _toolbar != null:
		_toolbar.layout_changed.connect(_update_layout)
	_update_layout()


## Oberkante unter der Werkzeugleiste, Scrollbereich neu einpassen.
func _update_layout() -> void:
	if not is_inside_tree():
		return
	var top := TOP_MARGIN
	if is_instance_valid(_toolbar) and _toolbar.is_visible_in_tree():
		top = _toolbar.get_panel_rect().end.y + TOOLBAR_GAP
	offset_top = top
	offset_bottom = top
	_queue_fit()


func _queue_fit() -> void:
	if _fit_queued or not is_inside_tree():
		return
	_fit_queued = true
	_fit_scroll.call_deferred()


## Höhe des Scrollbereichs: so hoch wie der Inhalt, höchstens bis
## BOTTOM_MARGIN über dem unteren Rand.
func _fit_scroll() -> void:
	_fit_queued = false
	if not is_inside_tree():
		return
	var scroll := %Scroll as ScrollContainer
	var content: float = (%EditBox as Control).get_combined_minimum_size().y if %EditBox.visible else 0.0
	var fixed := get_combined_minimum_size().y - scroll.get_combined_minimum_size().y
	var available := get_viewport_rect().size.y - BOTTOM_MARGIN - offset_top - fixed
	var height := minf(content, maxf(available, minf(content, MIN_SCROLL_HEIGHT)))
	if not is_equal_approx(scroll.custom_minimum_size.y, height):
		scroll.custom_minimum_size.y = height
	# Unterkante = Oberkante: das Panel ist so hoch wie sein Inhalt.
	offset_bottom = offset_top
	if _scroll_target != "":
		var block := get_role_block(_scroll_target)
		_scroll_target = ""
		if block != null:
			_ensure_visible(block)


## Block sichtbar scrollen, sobald die Größen nach dem Einpassen stehen.
func _ensure_visible(block: Control) -> void:
	await get_tree().process_frame
	if is_instance_valid(block) and block.is_inside_tree():
		(%Scroll as ScrollContainer).ensure_control_visible(block)


## Höhe des Scrollbereichs (Tests, Tour).
func get_scroll() -> ScrollContainer:
	return %Scroll


## Namensfeld für einen neuen NPC zeigen (#176); Vorlage „Normaler NPC“
## (die erste, #181).
func open_create() -> void:
	%NewButton.visible = false
	%DeleteButton.visible = false
	show_delete_error("")
	%CreateBox.visible = true
	%NameEdit.text = ""
	if (%TemplateOption as OptionButton).item_count > 0:
		(%TemplateOption as OptionButton).select(0)
	show_create_error("")
	if is_inside_tree():
		%NameEdit.grab_focus()


## Namensfeld schließen (#176).
func close_create() -> void:
	%CreateBox.visible = false
	%NewButton.visible = true
	%DeleteButton.visible = true
	show_create_error("")
	if %NameEdit.has_focus():
		%NameEdit.release_focus()


func is_create_open() -> bool:
	return %CreateBox.visible


## Grund, warum nichts angelegt wurde ("" = keiner).
func show_create_error(message: String) -> void:
	%CreateError.text = message
	%CreateError.visible = message != ""
	TableField.mark_line_edit(%NameEdit, message != "")


func get_create_error() -> String:
	return %CreateError.text if %CreateError.visible else ""


## Vorlagen der Auswahl „Vorlage“ setzen (#181): [{"id", "label"}], die
## erste ist vorgewählt.
func set_templates(templates: Array) -> void:
	_templates = templates
	var option := %TemplateOption as OptionButton
	option.clear()
	for template: Dictionary in templates:
		option.add_item(str(template["label"]))
		option.set_item_metadata(option.item_count - 1, str(template["id"]))
	if option.item_count > 0:
		option.select(0)


## Gewählte Vorlage ("" = keine).
func get_template() -> String:
	var option := %TemplateOption as OptionButton
	return str(option.get_item_metadata(option.selected)) if option.selected >= 0 else ""


## Vorlage wählen (Tests, Tour); false, wenn es sie nicht gibt.
func select_template(template_id: String) -> bool:
	var option := %TemplateOption as OptionButton
	for i in option.item_count:
		if str(option.get_item_metadata(i)) == template_id:
			option.select(i)
			return true
	return false


## Beschriftungen der Vorlagen in Anzeigereihenfolge.
func get_template_labels() -> PackedStringArray:
	var result := PackedStringArray()
	var option := %TemplateOption as OptionButton
	for i in option.item_count:
		result.append(option.get_item_text(i))
	return result


func get_template_option() -> OptionButton:
	return %TemplateOption


## Ablehnung von „Eintrag löschen“ zeigen ("" = keine, #181).
func show_delete_error(message: String) -> void:
	%DeleteError.text = message
	%DeleteError.visible = message != ""


func get_delete_error() -> String:
	return %DeleteError.text if %DeleteError.visible else ""


func get_delete_button() -> Button:
	return %DeleteButton


## Parameterauswahl einer Rolle sichtbar scrollen und fokussieren (#181,
## Vorlage „Warenverkäufer“). false ohne Auswahl.
func focus_role_parameter(role_id: String) -> bool:
	var field := get_role_parameter(role_id)
	if field == null or not field.is_inside_tree():
		return false
	var button := field.get_option_button()
	# Die Auswahl ist sonst nur per Maus bedienbar (FOCUS_NONE).
	button.focus_mode = Control.FOCUS_ALL
	button.grab_focus()
	scroll_to_role(role_id)
	return true


## Fokus ins Feld der Begrüßungen (nach dem Anlegen, #176).
func focus_greetings() -> void:
	var field := _fields.get(GREETINGS_COLUMN) as TableLinesField
	if field != null and field.is_inside_tree():
		field.get_text_edit().grab_focus()


func get_npc_field() -> TableChoiceField:
	return _npc_field


func get_controls_hint() -> String:
	return %ControlsHint.text


func get_field(column_name: String) -> TableField:
	return _fields.get(column_name)


## Spaltennamen der Felder in Anzeigereihenfolge.
func get_field_names() -> PackedStringArray:
	var result := PackedStringArray()
	for child in %Fields.get_children():
		if child is TableField:
			result.append((child as TableField).column.name)
	return result


func is_edit_visible() -> bool:
	return %EditBox.visible


func get_id_text() -> String:
	return %IdLabel.text


func get_check_text() -> String:
	return %CheckLabel.text if %CheckLabel.visible else ""


func get_new_button() -> Button:
	return %NewButton


func get_name_edit() -> LineEdit:
	return %NameEdit


func get_create_button() -> Button:
	return %CreateButton


func get_cancel_button() -> Button:
	return %CancelButton


func get_input_error_count() -> int:
	return _input_errors


func _build_fields(schema: TableSchema) -> void:
	_schema = schema
	for child in %Fields.get_children():
		%Fields.remove_child(child)
		child.queue_free()
	_fields.clear()
	if schema == null:
		return
	for column_name in EDIT_COLUMNS:
		var column := schema.get_column(column_name)
		if column == null:
			continue
		var field := TableField.create(column)
		if field is TableLinesField:
			(field as TableLinesField).item_label = "Begrüßung"
		%Fields.add_child(field)
		_fields[column_name] = field
		field.committed.connect(func(name: String, text: String) -> void: cell_committed.emit(name, text))
		field.input_error_changed.connect(func(_field: TableField) -> void: _count_input_errors())


func _count_input_errors() -> void:
	var count := 0
	for column_name: String in _fields:
		if _fields[column_name].has_input_error():
			count += 1
	for role: String in _roles:
		for column_name: String in [PARAMETER_COLUMN, TEXT_COLUMN]:
			var field: TableField = _roles[role][column_name]
			if field != null and field.has_input_error():
				count += 1
	if count != _input_errors:
		_input_errors = count
		input_errors_changed.emit(count)
