class_name MerchantPanel
extends VBoxContainer
## Inhalt des Händlerfensters (Ticket #116) im Fenster „merchant“ (HudWindow
## in LeftWindows von hud.tscn, am Platz des NPC-Dialogs; Titel = Name des
## NPCs). Oben der Titel des NPCs („<Händlerin>“, HintText), darunter zwei
## Reiter „Kaufen“ und „Rückkauf“ (ChoiceButton, der gewählte mit
## „(gewählt)“), dann die Liste und unten „Plunder verkaufen“.
##
## Je Ware eine Zeile (InlineRow): Platz (SlotButton40 mit Icon bzw. Kürzel,
## Rahmen ab Ungewöhnlich, Anzahl ab 2), Name in der Seltenheitsfarbe
## (BodyText), Preis mit Münzsymbolen (SmallLabel; nicht leistbar in
## ItemColors/requirement_missing und mit Text im Tooltip) und rechts der Vorrat
## („Vorrat: 2“, „Ausverkauft“, unbegrenzt ohne Angabe). Tooltip wie in der
## Tasche plus Preis und Bedienung.
##
## Bedienung: Klick (links oder rechts) auf eine Ware kauft 1 Stück,
## Umschalt + Klick öffnet „Menge kaufen“ (QuantityDialog). Im Reiter
## „Rückkauf“ kauft ein Klick den Eintrag zurück. Verkaufen geht per
## Rechtsklick in der Tasche (ItemSlot) und „Plunder verkaufen“. Das Fenster
## zeigt nur an und schickt Wünsche über PlayerMerchant; Vorrat (vom Host
## übertragen), Geld und Rückkaufliste aktualisieren es.

const TAB_BUY := &"kaufen"
const TAB_BUYBACK := &"rueckkauf"
const TEXT_CHOSEN := " (gewählt)"
const TEXT_EMPTY_BUYBACK := "Nichts zum Zurückkaufen."
const TEXT_EMPTY_WARES := "Keine Waren."
const TEXT_SOLD_OUT := "Ausverkauft"
const TEXT_JUNK := "Plunder verkaufen"
const SLOT_SIZE := Vector2(40, 40)
## Höchste Höhe der Liste, darüber mit Bildlaufleiste.
const MAX_LIST_HEIGHT := 440.0
const LIST_WIDTH := 360.0

## Knoten, unter den der Dialog „Menge kaufen“ gehängt wird (im Spiel das
## HUD); null = dieses Panel.
var dialog_parent: Node = null

var _merchant: PlayerMerchant = null
var _inventory: Inventory = null
var _equipment: PlayerEquipment = null
var _npc: Npc = null
var _stock: MerchantStock = null
var _tab := TAB_BUY
var _title: Label = null
var _tabs: Dictionary[StringName, Button] = {}
var _scroll: ScrollContainer = null
var _list: VBoxContainer = null
var _empty: Label = null
var _info: Label = null
var _junk_button: Button = null
var _quantity_dialog: QuantityDialog = null


## Platz einer Ware: Tooltip wie in der Tasche plus Preis und Bedienung.
class WareSlot:
	extends Button

	var item_id: StringName = &""
	var count := 0
	var price := 0
	var affordable := true
	var hint := ""
	var equipment: PlayerEquipment = null

	func _make_custom_tooltip(_for_text: String) -> Object:
		if item_id == &"":
			return null
		var box := ItemTooltip.create(item_id, 0, equipment, false)
		var price_label := Label.new()
		price_label.theme_type_variation = &"SmallLabel"
		price_label.text = "Preis: %s" % ItemInfo.money_text(price)
		if not affordable:
			price_label.text += " (nicht genug Geld)"
			price_label.add_theme_color_override(&"font_color", ItemTooltip.item_color(ItemTooltip.COLOR_MISSING))
		box.add_child(price_label)
		var hint_label := Label.new()
		hint_label.theme_type_variation = &"HintText"
		hint_label.text = hint
		box.add_child(hint_label)
		return box


func _ready() -> void:
	theme_type_variation = &"ButtonList"
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_title = Label.new()
	_title.name = "NpcTitle"
	_title.theme_type_variation = &"HintText"
	add_child(_title)
	var tab_row := HBoxContainer.new()
	tab_row.name = "Tabs"
	tab_row.theme_type_variation = &"ButtonRow"
	add_child(tab_row)
	for tab: Array in [[TAB_BUY, "Kaufen"], [TAB_BUYBACK, "Rückkauf"]]:
		var button := Button.new()
		button.theme_type_variation = &"ChoiceButton"
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.set_meta(&"label", tab[1])
		button.pressed.connect(show_tab.bind(tab[0]))
		tab_row.add_child(button)
		_tabs[tab[0]] = button
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_scroll)
	_list = VBoxContainer.new()
	_list.name = "List"
	_list.theme_type_variation = &"SlotColumn"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.custom_minimum_size.x = LIST_WIDTH
	_scroll.add_child(_list)
	_empty = Label.new()
	_empty.theme_type_variation = &"HintText"
	_empty.visible = false
	add_child(_empty)
	var bottom := HBoxContainer.new()
	bottom.theme_type_variation = &"InlineRow"
	add_child(bottom)
	_info = Label.new()
	_info.theme_type_variation = &"SmallLabel"
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(_info)
	_junk_button = Button.new()
	_junk_button.name = "JunkButton"
	_junk_button.text = TEXT_JUNK
	_junk_button.focus_mode = Control.FOCUS_NONE
	_junk_button.pressed.connect(sell_junk)
	bottom.add_child(_junk_button)
	refresh()


## Mit dem Handel und dem Inventar der eigenen Figur verbinden.
func setup(merchant: PlayerMerchant, inventory: Inventory, equipment: PlayerEquipment = null) -> void:
	if _merchant != null and _merchant.buyback_changed.is_connected(refresh):
		_merchant.buyback_changed.disconnect(refresh)
	if _inventory != null and _inventory.changed.is_connected(refresh):
		_inventory.changed.disconnect(refresh)
	_merchant = merchant
	_inventory = inventory
	_equipment = equipment
	if _merchant != null:
		_merchant.buyback_changed.connect(refresh)
	if _inventory != null:
		_inventory.changed.connect(refresh)
	refresh()


## Waren von npc zeigen (Reiter „Kaufen“).
func show_npc(npc: Npc) -> void:
	if _stock != null and is_instance_valid(_stock) and _stock.stock_changed.is_connected(refresh):
		_stock.stock_changed.disconnect(refresh)
	_npc = npc
	_stock = npc.get_stock() if npc != null else null
	if _stock != null:
		_stock.stock_changed.connect(refresh)
	_tab = TAB_BUY
	refresh()


func get_npc() -> Npc:
	return _npc if _npc != null and is_instance_valid(_npc) else null


func get_tab() -> StringName:
	return _tab


func show_tab(tab: StringName) -> void:
	_tab = tab
	refresh()


## Texte der Reiter (für Tests), z. B. ["Kaufen (gewählt)", "Rückkauf"].
func get_tab_texts() -> PackedStringArray:
	var result: PackedStringArray = []
	for tab: StringName in _tabs:
		result.append(_tabs[tab].text)
	return result


## Zeilen der Liste als Text (für Tests): „Name | Preis | Vorrat“.
func get_row_texts() -> PackedStringArray:
	var result: PackedStringArray = []
	if _list == null:
		return result
	for row in _list.get_children():
		result.append(str(row.get_meta(&"summary", "")))
	return result


## Platz der n-ten Zeile (für Tests und Bildschirmfotos) oder null.
func get_row_slot(n: int) -> WareSlot:
	if _list == null or n < 0 or n >= _list.get_child_count():
		return null
	return _list.get_child(n).get_meta(&"slot") as WareSlot


func get_junk_button() -> Button:
	return _junk_button


## Offener Dialog „Menge kaufen“ oder null.
func get_quantity_dialog() -> QuantityDialog:
	return _quantity_dialog if is_instance_valid(_quantity_dialog) and _quantity_dialog.visible else null


# --- Bedienung -------------------------------------------------------------------

## Klick auf die n-te Zeile: kaufen bzw. zurückkaufen; shift = Menge wählen.
func click_row(n: int, shift := false) -> void:
	if _merchant == null or _list == null or n < 0 or n >= _list.get_child_count():
		return
	var row := _list.get_child(n)
	if _tab == TAB_BUYBACK:
		_merchant.request_buyback(int(row.get_meta(&"uid", 0)))
		return
	var item_id: StringName = row.get_meta(&"item", &"")
	if shift:
		open_quantity_dialog(item_id)
	else:
		_merchant.request_buy(item_id, 1)


## Umschalt + Klick: „Menge kaufen“ (höchstens Stapelgröße und Vorrat).
func open_quantity_dialog(item_id: StringName) -> void:
	if _stock == null or _merchant == null:
		return
	var index := _stock.index_of(item_id)
	if index < 0:
		return
	var amount := _stock.get_amount(index)
	if amount == 0:
		_merchant.request_buy(item_id, 1)  # meldet „Ausverkauft.“
		return
	var max_count := ItemInfo.stack_size(item_id)
	if amount > 0:
		max_count = mini(max_count, amount)
	if is_instance_valid(_quantity_dialog):
		_quantity_dialog.queue_free()
	_quantity_dialog = QuantityDialog.new()
	(dialog_parent if dialog_parent != null else self).add_child(_quantity_dialog)
	_quantity_dialog.open(ItemInfo.display_name(item_id), max_count, MerchantRules.buy_price(_stock.get_ware(index)))
	_quantity_dialog.confirmed.connect(func(count: int) -> void:
		_quantity_dialog.queue_free()
		_merchant.request_buy(item_id, count))
	_quantity_dialog.cancelled.connect(_quantity_dialog.queue_free)


## „Plunder verkaufen“.
func sell_junk() -> void:
	if _merchant != null:
		_merchant.request_sell_junk()


# --- Anzeige -----------------------------------------------------------------------

func refresh() -> void:
	if _list == null:
		return
	var npc := get_npc()
	var npc_title := npc.get_unit_title() if npc != null else ""
	_title.text = npc_title
	_title.visible = npc_title != ""
	for tab: StringName in _tabs:
		var button := _tabs[tab]
		button.set_pressed_no_signal(tab == _tab)
		button.text = str(button.get_meta(&"label")) + (TEXT_CHOSEN if tab == _tab else "")
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	if _tab == TAB_BUYBACK:
		_fill_buyback()
	else:
		_fill_wares()
	_empty.visible = _list.get_child_count() == 0
	var junk := _merchant.get_junk_slots().size() if _merchant != null else 0
	_junk_button.disabled = junk == 0
	_junk_button.tooltip_text = ("Verkauft alle minderwertigen Gegenstände mit Verkaufswert (%d Stapel)" % junk
			if junk > 0 else "Kein Plunder in den Taschen")
	_update_list_height.call_deferred()


func _fill_wares() -> void:
	_empty.text = TEXT_EMPTY_WARES
	_info.text = ""
	if _stock == null:
		return
	for index in _stock.ware_count():
		var row := _stock.get_ware(index)
		var item_id := MerchantRules.ware_item(row)
		var price := MerchantRules.buy_price(row)
		var amount := _stock.get_amount(index)
		var stock_text := "" if amount < 0 else (TEXT_SOLD_OUT if amount == 0 else "Vorrat: %d" % amount)
		var line := _make_row(item_id, 1, price, stock_text,
				"Klick: 1 kaufen · Umschalt + Klick: Menge wählen")
		line.set_meta(&"item", item_id)
		_list.add_child(line)


func _fill_buyback() -> void:
	_empty.text = TEXT_EMPTY_BUYBACK
	var entries := _merchant.get_buyback() if _merchant != null else ([] as Array[Dictionary])
	_info.text = "Rückkauf: %d / %d" % [entries.size(), MerchantRules.buyback_slots()]
	# Neueste zuerst.
	for i in range(entries.size() - 1, -1, -1):
		var entry := entries[i]
		var line := _make_row(entry["id"], int(entry["count"]), int(entry["price"]), "", "Klick: zurückkaufen")
		line.set_meta(&"uid", int(entry["uid"]))
		_list.add_child(line)


func _make_row(item_id: StringName, count: int, price: int, stock_text: String, hint: String) -> HBoxContainer:
	var affordable := _inventory == null or _inventory.money >= price
	var row := HBoxContainer.new()
	row.theme_type_variation = &"InlineRow"
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	var slot := WareSlot.new()
	slot.item_id = item_id
	slot.count = count
	slot.price = price
	slot.affordable = affordable
	slot.hint = hint
	slot.equipment = _equipment
	slot.theme_type_variation = &"SlotButton40"
	slot.custom_minimum_size = SLOT_SIZE
	slot.focus_mode = Control.FOCUS_NONE
	slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slot.tooltip_text = ItemInfo.display_name(item_id)
	ItemSlot.apply_icon(slot, item_id)
	if ItemInfo.has_rarity_frame(item_id):
		var frame := Panel.new()
		frame.theme_type_variation = &"ItemRarityFrame"
		frame.set_anchors_preset(Control.PRESET_FULL_RECT)
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.self_modulate = ItemInfo.rarity_color(item_id)
		slot.add_child(frame)
	if count > 1:
		var count_label := Label.new()
		count_label.theme_type_variation = &"ItemCount"
		count_label.text = str(count)
		count_label.set_anchors_preset(Control.PRESET_FULL_RECT)
		count_label.offset_left = 4.0
		count_label.offset_top = 2.0
		count_label.offset_right = -4.0
		count_label.offset_bottom = -2.0
		count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		count_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		count_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(count_label)
	row.add_child(slot)
	var texts := VBoxContainer.new()
	texts.theme_type_variation = &"SlotColumn"
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	var name_label := Label.new()
	name_label.theme_type_variation = &"BodyText"
	name_label.text = ItemInfo.display_name(item_id)
	name_label.add_theme_color_override(&"font_color", ItemInfo.rarity_color(item_id))
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_child(name_label)
	texts.add_child(_price_row(price, affordable))
	var stock_label := Label.new()
	stock_label.theme_type_variation = &"SmallLabel"
	stock_label.text = stock_text
	stock_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(stock_label)
	var index := _list.get_child_count()
	row.gui_input.connect(_on_row_input.bind(index))
	slot.gui_input.connect(_on_row_input.bind(index))
	row.set_meta(&"slot", slot)
	row.set_meta(&"summary", "%s | %s | %s" % [MerchantRules.item_text(item_id, count),
			ItemInfo.money_text(price), stock_text])
	return row


## Preis mit Münzsymbolen wie die Geldanzeige der Tasche.
func _price_row(copper: int, affordable: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.theme_type_variation = &"InlineRow"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var parts := ItemInfo.money_parts(copper)
	var values := [parts.x, parts.y, parts.z]
	var coins := [[&"CoinGold", "G"], [&"CoinSilver", "S"], [&"CoinCopper", "K"]]
	for i in 3:
		var shown: bool = values[i] > 0 or (i == 2 and copper == 0)
		if not shown:
			continue
		var amount := Label.new()
		amount.theme_type_variation = &"SmallLabel"
		amount.text = StatFormat.grouped(values[i]) if i == 0 else str(values[i])
		amount.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not affordable:
			amount.add_theme_color_override(&"font_color", ItemTooltip.item_color(ItemTooltip.COLOR_MISSING))
		row.add_child(amount)
		row.add_child(InventoryPanel.make_coin(coins[i][0], coins[i][1]))
	return row


func _on_row_input(event: InputEvent, index: int) -> void:
	var mouse := event as InputEventMouseButton
	if mouse == null or not mouse.pressed:
		return
	if mouse.button_index == MOUSE_BUTTON_LEFT or mouse.button_index == MOUSE_BUTTON_RIGHT:
		accept_event()
		click_row(index, mouse.shift_pressed and mouse.button_index == MOUSE_BUTTON_LEFT)


## Liste so hoch wie ihr Inhalt, höchstens MAX_LIST_HEIGHT.
func _update_list_height() -> void:
	if _list == null or _scroll == null:
		return
	_scroll.custom_minimum_size.y = minf(_list.get_combined_minimum_size().y, MAX_LIST_HEIGHT)
