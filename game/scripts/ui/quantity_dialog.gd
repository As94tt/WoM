class_name QuantityDialog
extends Control
## Kleines Fenster „Menge kaufen“ (Ticket #116, Umschalt + Klick auf eine
## Ware im Händlerfenster): Anzahl wählen (1 bis max_count, Start 1), darunter
## der Gesamtpreis, dann „Kaufen“. Aufbau wie „Stapel teilen“
## (SplitStackDialog: DimOverlay + DialogPanel, im Code erzeugt); Aussehen nur
## über Theme-Variationen. Enter im Zahlenfeld bestätigt, Esc bricht ab.

## Bestätigt mit der gewählten Anzahl.
signal confirmed(amount: int)
signal cancelled

const PANEL_WIDTH := 360.0

var _spin: SpinBox = null
var _total: Label = null
var _unit_price := 0


## Baut den Dialog und zeigt ihn. max_count = höchste wählbare Anzahl
## (kleinere Zahl aus Stapelgröße und Vorrat), unit_price = Preis je Stück.
func open(item_name: String, max_count: int, unit_price: int) -> void:
	_unit_price = unit_price
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := Panel.new()
	dim.theme_type_variation = &"DimOverlay"
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"DialogPanel"
	panel.custom_minimum_size.x = PANEL_WIDTH
	center.add_child(panel)
	var content := VBoxContainer.new()
	content.theme_type_variation = &"ButtonList"
	panel.add_child(content)
	var title := Label.new()
	title.theme_type_variation = &"PanelTitle"
	title.text = "Menge kaufen"
	content.add_child(title)
	var message := Label.new()
	message.theme_type_variation = &"BodyText"
	message.text = "Wie viele „%s“ kaufen? (1–%d)" % [item_name, maxi(1, max_count)]
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(message)
	_spin = SpinBox.new()
	_spin.min_value = 1
	_spin.max_value = maxi(1, max_count)
	_spin.step = 1
	_spin.value = 1
	_spin.name = "Amount"
	content.add_child(_spin)
	_total = Label.new()
	_total.name = "Total"
	_total.theme_type_variation = &"SmallLabel"
	content.add_child(_total)
	_spin.value_changed.connect(func(_value: float) -> void: _update_total())
	_update_total()
	var buttons := HBoxContainer.new()
	buttons.theme_type_variation = &"ButtonRow"
	buttons.alignment = BoxContainer.ALIGNMENT_END
	content.add_child(buttons)
	var cancel := Button.new()
	cancel.name = "CancelButton"
	cancel.text = "Abbrechen"
	cancel.pressed.connect(_on_cancel)
	buttons.add_child(cancel)
	var ok := Button.new()
	ok.name = "ConfirmButton"
	ok.text = "Kaufen"
	ok.pressed.connect(_on_confirm)
	buttons.add_child(ok)
	_spin.get_line_edit().text_submitted.connect(func(_text: String) -> void: _on_confirm())
	_spin.get_line_edit().grab_focus.call_deferred()


func get_amount() -> int:
	return int(_spin.value) if _spin != null else 0


func set_amount(amount: int) -> void:
	if _spin != null:
		_spin.value = amount
		_spin.get_line_edit().text = str(get_amount())


func get_max_amount() -> int:
	return int(_spin.max_value) if _spin != null else 0


## „Preis: 20 Kupfer“ (für Tests und Bildschirmfotos).
func get_total_text() -> String:
	return _total.text if _total != null else ""


func _update_total() -> void:
	_total.text = "Preis: %s" % ItemInfo.money_text(_unit_price * get_amount())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("game_menu"):
		get_viewport().set_input_as_handled()
		_on_cancel()


func _on_confirm() -> void:
	if _spin != null:
		_spin.apply()
	var amount := get_amount()
	hide()
	confirmed.emit(amount)


func _on_cancel() -> void:
	hide()
	cancelled.emit()
