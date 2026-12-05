class_name NpcDialog
extends VBoxContainer
## Inhalt des NPC-Dialogs (Ticket #28) im Fenster „npc_dialog“ (HudWindow in
## LeftWindows von hud.tscn; Titel = Name des NPCs). Darunter der Titel des
## NPCs („<Dorfbewohnerin>“, HintText), der Text der Seite (BodyText, beim
## Öffnen eine zufällige Begrüßung) und die Optionen aller Rollen in ihrer
## Reihenfolge als ChoiceButton mit Symbol, zuletzt „Auf Wiedersehen.“.
##
## Optionen mit Zielseite wechseln nur lokal die Seite; andere führt die
## Rolle aus (NpcRole.on_option). Seiten können einer Rolle gehören
## (NpcRole.get_page_text, z. B. Questseiten des Questgebers, #120), sonst
## kommen sie aus dem Gesprächsbaum. Zwischen Text und Optionen stehen die
## Fähigkeiten der Seite als Icon-Zeilen (NpcRole.get_page_abilities, z. B.
## „Was werde ich noch lernen?“ des Lehrers, #117; SpellbookEntry mit Tooltip
## wie im Zauberbuch). Eine Rolle kann die Begrüßung ersetzen
## (NpcRole.get_greeting, z. B. Ablehnung fremder Klassen beim Lehrer). Der
## Dialog kennt keine einzelne Rolle: Eine
## neue Rolle ändert hier nichts. Platzhalter ({name}, {klasse}) ersetzt
## NpcText mit der eigenen Figur. Rein lokal, nichts wird übertragen.

## „Auf Wiedersehen.“ oder eine Rolle hat den Dialog beendet.
signal close_requested

const GOODBYE_TEXT := "Auf Wiedersehen."
const ENTRY_SCENE := preload("res://scenes/ui/hud/spellbook_entry.tscn")

var _npc: Npc = null
var _player: Unit = null
var _page: StringName = NpcConversation.START
var _greeting := ""
var _rng: RandomNumberGenerator = null

@onready var _title_label: Label = %NpcTitle
@onready var _text_label: Label = %PageText
@onready var _abilities_box: VBoxContainer = %Abilities
@onready var _options: VBoxContainer = %Options


## Fester Zufall für die Begrüßung (Tests, Bildschirmfotos).
func set_rng(rng: RandomNumberGenerator) -> void:
	_rng = rng


## Dialog mit npc für player auf der Startseite zeigen. Hat eine Rolle eine
## direkte Option (NpcRole.get_direct_option, z. B. reiner Händler, #116),
## wird sie sofort gewählt und true zurückgegeben: Dann zeigt das HUD den
## Dialog nicht.
func show_npc(npc: Npc, player: Unit) -> bool:
	_npc = npc
	_player = player
	_greeting = _greeting_for(npc, player)
	show_page(NpcConversation.START)
	if npc != null:
		for role in npc.get_roles():
			var direct := role.get_direct_option(player)
			if direct != null:
				choose(direct)
				return true
	return false


func get_npc() -> Npc:
	return _npc if _npc != null and is_instance_valid(_npc) else null


func get_page() -> StringName:
	return _page


## Seite page zeigen (Text und Optionen aller Rollen).
func show_page(page: StringName) -> void:
	_page = page
	var npc := get_npc()
	var title := npc.get_unit_title() if npc != null else ""
	_title_label.text = title
	_title_label.visible = title != ""
	var text := _greeting if page == NpcConversation.START else _page_text(page)
	_text_label.text = NpcText.fill(text, _player)
	_text_label.visible = _text_label.text != ""
	for child in _abilities_box.get_children():
		_abilities_box.remove_child(child)
		child.queue_free()
	var character := _player as PlayerCharacter
	var player_abilities := character.get_abilities() if character != null and is_instance_valid(character) else null
	for ability in get_page_abilities():
		var entry: SpellbookEntry = ENTRY_SCENE.instantiate()
		_abilities_box.add_child(entry)
		entry.setup(ability, player_abilities, false)
	_abilities_box.visible = _abilities_box.get_child_count() > 0
	for child in _options.get_children():
		_options.remove_child(child)
		child.queue_free()
	for option in get_options():
		_add_button(option)
	_add_button(NpcOption.create(GOODBYE_TEXT))


## Aktuelle Seite neu aufbauen, z. B. wenn sich Stufe oder Spezialisierung
## geändert haben (Klassenlehrer, #117); die Begrüßung bleibt.
func refresh() -> void:
	if get_npc() != null:
		show_page(_page)


## Optionen der aktuellen Seite (ohne „Auf Wiedersehen.“), Rollen in ihrer Reihenfolge.
func get_options() -> Array[NpcOption]:
	var result: Array[NpcOption] = []
	var npc := get_npc()
	if npc == null:
		return result
	for role in npc.get_roles():
		result.append_array(role.get_options(_player, _page))
	return result


## Fähigkeiten der aktuellen Seite (Icon-Zeilen), Rollen in ihrer Reihenfolge.
func get_page_abilities() -> Array[AbilityData]:
	var result: Array[AbilityData] = []
	var npc := get_npc()
	if npc == null:
		return result
	for role in npc.get_roles():
		for ability in role.get_page_abilities(_player, _page):
			if ability != null and not result.has(ability):
				result.append(ability)
	return result


## Angezeigte Icon-Zeilen (für Tests und Bildschirmfotos).
func get_ability_entries() -> Array[SpellbookEntry]:
	var result: Array[SpellbookEntry] = []
	for child in _abilities_box.get_children():
		if child is SpellbookEntry and not child.is_queued_for_deletion():
			result.append(child)
	return result


## Texte der Buttons (für Tests und Bildschirmfotos).
func get_button_texts() -> PackedStringArray:
	var result: PackedStringArray = []
	for child in _options.get_children():
		result.append((child as Button).text)
	return result


func get_text() -> String:
	return _text_label.text


func get_title_text() -> String:
	return _title_label.text if _title_label.visible else ""


## Eine Option wählen (Klick).
func choose(option: NpcOption) -> void:
	if option == null or option.role == null:
		close_requested.emit()
		return
	if option.target_page != &"":
		show_page(option.target_page)
		return
	if option.role.on_option(_player, option):
		close_requested.emit()


## Option mit diesem Text wählen (Tests, Bildschirmfotos). false = gibt es nicht.
func choose_text(text: String) -> bool:
	if text == GOODBYE_TEXT:
		choose(null)
		return true
	for option in get_options():
		if option.text == text:
			choose(option)
			return true
	return false


## Begrüßung der Startseite: Text einer Rolle (NpcRole.get_greeting, z. B.
## Ablehnung des Lehrers) oder eine zufällige aus npcs.csv.
func _greeting_for(npc: Npc, player: Unit) -> String:
	if npc == null:
		return ""
	for role in npc.get_roles():
		var text := role.get_greeting(player)
		if text != "":
			return text
	return npc.pick_greeting(_rng)


## Text einer Seite: zuerst eigene Seiten der Rollen (NpcRole.get_page_text,
## z. B. Questseiten #120), sonst der Gesprächsbaum.
func _page_text(page: StringName) -> String:
	var npc := get_npc()
	if npc == null:
		return ""
	for role in npc.get_roles():
		var text := role.get_page_text(_player, page)
		if text != "":
			return text
	return NpcConversation.for_npc(npc.npc_id).get_text(page)


func _add_button(option: NpcOption) -> void:
	var button := Button.new()
	button.theme_type_variation = &"ChoiceButton"
	button.text = option.text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if option.icon_path != "" and ResourceLoader.exists(option.icon_path):
		button.icon = load(option.icon_path)
		button.expand_icon = false
	button.pressed.connect(choose.bind(option if option.role != null else null))
	_options.add_child(button)
