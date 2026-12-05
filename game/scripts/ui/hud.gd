class_name Hud
extends Control
## Interface-Grundgerüst im Spiel (Ticket #17): zwei Aktionsleisten, Menüleiste,
## Taschenleiste, die Hauptfenster (vorerst leer) und das Spielmenü.
##
## Jeder Spieler hat sein eigenes HUD; nichts davon wird synchronisiert.
##
## Fensterverwaltung: Fenster (HudWindow) werden nur über open_window(),
## close_window() und toggle_window() geöffnet und geschlossen. Die Anordnung
## übernehmen Container in hud.tscn:
## - links nebeneinander in fester Reihenfolge Charakter, dann Zauberbuch
##   (ein allein offenes Zauberbuch rückt an den linken Rand),
## - Talente mittig im Platz rechts davon,
## - Karte mittig, ca. 70 % des Bildschirms, exklusiv (siehe HudWindow.exclusive),
## - Taschen unten rechts über Menü- und Taschenleiste.
## Inhalte setzen spätere Tickets über get_hud_window(id).set_content() ein
## (z. B. die Karte aus #15).
##
## Gebietsnamen-Einblendung (#15): show_zone_banner() zeigt den Namen eines
## neu betretenen Gebiets oben in der Mitte (ZoneBanner).
##
## Netzwerk (#30): Log-Bereich unten links (add_log_message, z. B. „X ist der
## Gruppe beigetreten“), Spielerliste solange O gehalten wird (Aktion
## „player_list“), Netzwerk-Overlay mit F9 (seit #31; F1–F5 gehören der
## Zielauswahl). Sie lesen nur den Autoload „Network“; nichts davon wird
## synchronisiert.
##
## Fähigkeiten (#21): setup_abilities() verbindet beide Aktionsleisten mit der
## Belegung (ActionBarLayout) und den Fähigkeiten der eigenen Figur. Den
## Inhalt des Zauberbuchs setzt GameWorld (SpellbookPanel). Während eine
## Fähigkeit gezogen wird bzw. am Mauszeiger hängt, brechen Rechtsklick und
## Esc das Ziehen ab (ActionDragData.cancelled), statt die Kamera zu drehen
## bzw. das Spielmenü zu öffnen.
##
## Einheiten (#31): setup_local_player() verbindet Spielerrahmen (oben links),
## Zielrahmen (rechts daneben, nur mit Ziel) und die Namensplaketten
## (NameplateLayer, unter allen Fenstern) mit der eigenen Figur und ihrer
## Zielauswahl (Targeting). Esc hebt nach den Fenstern das Ziel auf.
##
## Auren und Kampftext (#32): eigene Auren oben rechts (PlayerAuras: BuffBar,
## darunter DebuffBar, AuraBar), Auren des Ziels im Zielrahmen, eigene
## Debuffs auf Namensplaketten; CombatTextLayer über den Namensplaketten
## zeigt Kampftext. Rein lokal, Daten vom Host.
##
## Fähigkeiten wirken (#33): eigene Zauberleiste unten mittig über den
## Aktionsleisten (PlayerCastBar), Fehlermeldungen oben in der Mitte
## (ErrorMessages, show_error). Esc bricht zuerst ein offenes Bodenziel, dann
## den eigenen Zauber ab.
##
## Bedrohung und Tod (#35): Bedrohungsanzeige im Zielrahmen (UnitFrame),
## roter Rand an Namensplaketten für Tanks (UnitNameplate), Fenster „Ihr seid
## gestorben“ oben mittig (DeathWindow, setup_death_window).
##
## Boss-Lebensbalken (#75): Stapel „BossBars“ oben mittig (BossBarStack,
## höchstens 3 BossBar). setup_local_player() gibt ihm die eigene Figur und
## die Zielauswahl. Solange er sichtbar ist, rücken die Fehlermeldungen
## darunter (_place_error_messages).
##
## Talente (#20): Inhalt des Talentfensters setzt GameWorld (TalentPanel).
## set_window_hint() zeigt einen Hinweis-Punkt (MenuHintDot) am Menüleisten-
## Button eines Fensters, mit Text im Tooltip als zweitem Signal (z. B.
## „Spezialisierung wählbar“). ask() öffnet eine Rückfrage (MessageDialog).
##
## Inventar (#18): setup_inventory() verbindet die Taschenleiste (BagBarSlot,
## Taschenplatz 1 direkt neben dem Rucksack) und die Zahl freier Plätze am
## Rucksack-Symbol mit dem Inventar. Den Inhalt des Taschenfensters
## (InventoryPanel) setzt GameWorld. Klick auf einen Taschenplatz öffnet bzw.
## schließt das Taschenfenster wie der Rucksack. Rechtsklick und Esc brechen
## auch das Ziehen eines Gegenstands ab (ItemDragData.cancelled).
##
## Stufen und Erfahrung (#27): Erfahrungsbalken über den Aktionsleisten
## (ExperienceBar, setup_experience), Aufstiegsmeldung in der Bildschirmmitte
## (LevelUpBanner, show_level_up; Klick auf einen Hinweis öffnet Zauberbuch
## bzw. Talente) und „+120 EP“ über der eigenen Figur (show_floating_text).
##
## NPC-Dialog (#28): Fenster „npc_dialog“ ganz links in LeftWindows (ohne
## Menüleisten-Button und Taste) mit NpcDialog als Inhalt; setup_interaction()
## verbindet es mit PlayerInteraction der eigenen Figur. Esc schließt es wie
## alle Fenster und beendet damit das Gespräch.
##
## Händler (#116): Fenster „merchant“ am selben Platz (erstes Fenster in
## LeftWindows) mit MerchantPanel als Inhalt; setup_merchant() verbindet es
## mit PlayerMerchant. Es ersetzt den NPC-Dialog, solange gehandelt wird, und
## öffnet die Taschen mit.
##
## Quests (#121): Fenster „questlog“ (Taste L, Menüleisten-Button „Questlog
## (L)“) mittig im selben Platz wie die Talente; beide haben shared_place
## „center“, das Öffnen des einen schließt das andere (open_window). Inhalt
## QuestLog, Abbrechen fragt über ask() nach. Zielverfolgung (QuestTracker)
## oben rechts unter den eigenen Auren. setup_quests() verbindet beide mit
## den Quests der eigenen Figur; rein lokal, Stand vom Host.
##
## Gruppe (#104): Gruppenrahmen (PartyFrames) links unter dem Spielerrahmen,
## je Mitspieler einer (die Sitzung ist die Gruppe, Party). setup_local_player()
## verbindet sie mit der eigenen Figur; Klick auf einen Rahmen wählt das
## Mitglied wie F2–F5. Fenster liegen darüber. Rein lokal, Daten vom Host.
##
## Eingabe: Tastenkürzel laufen über _unhandled_input, damit ein Textfeld mit
## Fokus (später der Chat) sie zuerst bekommt; zusätzlich sind sie gesperrt,
## solange ein Textfeld den Fokus hat oder hotkeys_enabled false ist. Solange
## die Kamera mit gedrückter Maustaste gedreht wird (Zeiger gefangen),
## reagiert das HUD nicht auf die Maus.

## Wird ausgelöst, wenn ein Fenster geöffnet (true) oder geschlossen wird.
signal window_toggled(window_id: StringName, is_open: bool)

## Menüleisten-Buttons (Knotenname in hud.tscn) und das Fenster, das sie umschalten.
const MICRO_MENU_WINDOWS := {
	&"CharacterButton": &"character",
	&"SpellbookButton": &"spellbook",
	&"TalentsButton": &"talents",
	&"QuestLogButton": &"questlog",
	&"MapButton": &"map",
}
const GAME_MENU_ACTION := &"game_menu"
const MESSAGE_DIALOG_SCENE := preload("res://scenes/ui/message_dialog.tscn")
## Größe des Hinweis-Punkts am Menüleisten-Button (#20).
const HINT_DOT_SIZE := 10.0
const PLAYER_LIST_ACTION := &"player_list"
## Fehlermeldungen (#33): Oberkante ohne Boss-Balken und Abstand unter dem
## Boss-Stapel (#75).
const ERROR_MESSAGES_TOP := 96.0
const ERROR_MESSAGES_GAP := 8.0
## NPC-Dialog (#28): Fenster und Inhalt.
const NPC_DIALOG_WINDOW := &"npc_dialog"
const NPC_DIALOG_SCENE := preload("res://scenes/ui/hud/npc_dialog.tscn")
## Questlog (#121): Fenster und Inhalt.
const QUEST_LOG_WINDOW := &"questlog"
const QUEST_LOG_SCENE := preload("res://scenes/ui/hud/quest_log.tscn")
## Händlerfenster (#116): Fenster und Inhalt.
const MERCHANT_WINDOW := &"merchant"
const MERCHANT_PANEL_SCENE := preload("res://scenes/ui/hud/merchant_panel.tscn")

## Tastenkürzel des HUD an- oder abschalten (z. B. später für den Chat).
var hotkeys_enabled := true

var _windows: Dictionary[StringName, HudWindow] = {}
## Zielauswahl der eigenen Figur (#31), null bis setup_local_player.
var _targeting: Targeting = null
## Eigene Figur (#33: Bodenziel und Zauber abbrechen).
var _player: PlayerCharacter = null
## Inventar des eigenen Charakters (#18), null bis setup_inventory.
var _inventory: Inventory = null
## NPC-Dialog (#28) und Ansprechen der eigenen Figur.
var _npc_dialog: NpcDialog = null
var _interaction: PlayerInteraction = null
## Inhalt des Questlogs (#121).
var _quest_log: QuestLog = null
## Händlerfenster (#116): Inhalt und Handel der eigenen Figur. _merchant_switch
## ist gesetzt, während der NPC-Dialog dem Händlerfenster Platz macht (das
## Gespräch bleibt dabei offen).
var _merchant_panel: MerchantPanel = null
var _merchant: PlayerMerchant = null
var _merchant_switch := false

@onready var _game_menu: GameMenu = %GameMenu
@onready var _action_bar_1: ActionBar = %ActionBar1
@onready var _action_bar_2: ActionBar = %ActionBar2
@onready var _player_list: PlayerList = %PlayerList


func _ready() -> void:
	for window: HudWindow in [%MerchantWindow, %NpcDialogWindow, %CharacterWindow, %SpellbookWindow,
			%TalentWindow,
			%QuestLogWindow, %MapWindow, %BagWindow]:
		_windows[window.window_id] = window
		window.visible = false
		window.close_requested.connect(close_window.bind(window.window_id))
	for button_name: StringName in MICRO_MENU_WINDOWS:
		var window := _windows[MICRO_MENU_WINDOWS[button_name]]
		var button: Button = %MicroMenu.get_node(NodePath(button_name))
		button.tooltip_text = _tooltip(window.title, window.toggle_action)
		button.pressed.connect(toggle_window.bind(window.window_id))
	%GameMenuButton.tooltip_text = _tooltip("Spielmenü", GAME_MENU_ACTION)
	%GameMenuButton.pressed.connect(handle_cancel)
	var bags := _windows[&"bags"]
	%BackpackButton.tooltip_text = _tooltip("Rucksack", bags.toggle_action)
	%BackpackButton.pressed.connect(toggle_window.bind(&"bags"))
	for slot in get_bag_bar_slots():
		slot.pressed.connect(toggle_window.bind(&"bags"))
		slot.error.connect(show_error)
	# Aufstiegsmeldung (#27): Klick auf einen Hinweis öffnet das Fenster.
	(%LevelUpBanner as LevelUpBanner).window_requested.connect(open_window)
	# Boss-Balken (#75): Platz zwischen Rahmen (links) und eigenen Auren
	# (rechts); Fehlermeldungen rücken unter den Stapel.
	var boss_bars: BossBarStack = %BossBars
	boss_bars.left_neighbor = $SafeArea/Layout/UnitFrames
	boss_bars.right_neighbor = %PlayerAuras
	boss_bars.stack_changed.connect(_place_error_messages, CONNECT_DEFERRED)
	boss_bars.visibility_changed.connect(_place_error_messages, CONNECT_DEFERRED)
	# NPC-Dialog (#28): Inhalt einsetzen; geöffnet wird er nur über setup_interaction.
	_npc_dialog = NPC_DIALOG_SCENE.instantiate()
	%NpcDialogWindow.set_content(_npc_dialog)
	_npc_dialog.close_requested.connect(close_window.bind(NPC_DIALOG_WINDOW))
	# Händlerfenster (#116): Inhalt einsetzen; geöffnet wird es nur über setup_merchant.
	_merchant_panel = MERCHANT_PANEL_SCENE.instantiate()
	_merchant_panel.dialog_parent = self
	%MerchantWindow.set_content(_merchant_panel)
	# Questlog (#121): Inhalt einsetzen, Abbrechen fragt nach.
	_quest_log = QUEST_LOG_SCENE.instantiate()
	_quest_log.confirm_handler = ask
	%QuestLogWindow.set_content(_quest_log)
	window_toggled.connect(_on_window_toggled)
	_update_layout()


## Eigene Figur ist da (#28): NPC-Dialog mit dem Ansprechen (PlayerInteraction)
## verbinden. Die Zusage des Hosts öffnet das Fenster (Titel = Name des NPCs),
## Schließen des Fensters (X, Esc, „Auf Wiedersehen.“, Karte) beendet das
## Gespräch; „Außer Reichweite.“ erscheint oben in der Mitte.
func setup_interaction(interaction: PlayerInteraction, player: PlayerCharacter) -> void:
	_interaction = interaction
	interaction.interact_failed.connect(show_error)
	interaction.dialog_opened.connect(func(npc: Npc) -> void:
		var window := get_hud_window(NPC_DIALOG_WINDOW)
		window.title = npc.get_unit_name()
		# Reiner Händler (#116): die Rolle öffnet ihr Fenster direkt.
		if not _npc_dialog.show_npc(npc, player):
			open_window(NPC_DIALOG_WINDOW))
	interaction.dialog_closed.connect(func(_npc: Npc) -> void: close_window(NPC_DIALOG_WINDOW))


## Inhalt des NPC-Dialogs (#28).
func get_npc_dialog() -> NpcDialog:
	return _npc_dialog


## Questlog und Zielverfolgung (#121) mit den Quests der eigenen Figur
## verbinden (GameWorld._setup_quests).
func setup_quests(quests: PlayerQuests, player: PlayerCharacter = null) -> void:
	_quest_log.setup(quests, player)
	(%QuestTracker as QuestTracker).setup(quests)


## Inhalt des Questlogs (#121).
func get_quest_log() -> QuestLog:
	return _quest_log


## Zielverfolgung oben rechts (#121).
func get_quest_tracker() -> QuestTracker:
	return %QuestTracker


## Händlerfenster (#116) mit dem Handel der eigenen Figur verbinden
## (GameWorld._setup_merchant). „Zeigt mir Eure Waren.“ tauscht den NPC-Dialog
## gegen das Händlerfenster (gleicher Platz, Titel = Name des NPCs, das
## Gespräch bleibt offen) und öffnet die Taschen mit. Schließen des Fensters
## (X, Esc, Karte) beendet das Gespräch; endet das Gespräch (Entfernung,
## Tod), schließt das Fenster. Fehler oben in der Mitte, Käufe und Verkäufe
## im Log.
func setup_merchant(merchant: PlayerMerchant, inventory: Inventory, equipment: PlayerEquipment = null) -> void:
	_merchant = merchant
	_merchant_panel.setup(merchant, inventory, equipment)
	merchant.merchant_failed.connect(show_error)
	merchant.trade_done.connect(add_log_message)
	merchant.window_requested.connect(func(npc: Npc) -> void:
		get_hud_window(MERCHANT_WINDOW).title = npc.get_unit_name()
		_merchant_panel.show_npc(npc)
		_merchant_switch = true
		close_window(NPC_DIALOG_WINDOW)
		_merchant_switch = false
		open_window(MERCHANT_WINDOW)
		open_window(&"bags"))
	merchant.window_closed.connect(close_window.bind(MERCHANT_WINDOW))


## Inhalt des Händlerfensters (#116).
func get_merchant_panel() -> MerchantPanel:
	return _merchant_panel


func _on_window_toggled(window_id: StringName, is_open: bool) -> void:
	if window_id == NPC_DIALOG_WINDOW and not is_open and not _merchant_switch and _interaction != null \
			and is_instance_valid(_interaction) and _interaction.is_talking():
		_interaction.close_dialog()
	if window_id == MERCHANT_WINDOW and not is_open and _merchant != null and is_instance_valid(_merchant) \
			and _merchant.is_open():
		_merchant.close()


## Taschenplätze der Taschenleiste (#18), Reihenfolge wie in der Leiste.
func get_bag_bar_slots() -> Array[BagBarSlot]:
	var result: Array[BagBarSlot] = []
	for child in %BagBar.get_children():
		if child is BagBarSlot:
			result.append(child)
	return result


## Verbindet Taschenleiste und Rucksack-Symbol mit dem Inventar (#18).
func setup_inventory(inventory: Inventory) -> void:
	_inventory = inventory
	for slot in get_bag_bar_slots():
		slot.setup(inventory)
	if not inventory.changed.is_connected(_update_bag_bar):
		inventory.changed.connect(_update_bag_bar)
	_update_bag_bar()


## Zahl freier Plätze am Rucksack-Symbol (für Tests und Anzeige).
func get_free_slot_text() -> String:
	return %FreeSlots.text


func _update_bag_bar() -> void:
	if _inventory == null:
		return
	for slot in get_bag_bar_slots():
		slot.refresh()
	var free := _inventory.get_free_slots()
	%FreeSlots.visible = true
	%FreeSlots.text = str(free)
	%BackpackButton.tooltip_text = "%s\n%d von %d Plätzen frei" % [
			_tooltip("Rucksack", _windows[&"bags"].toggle_action), free, _inventory.get_total_slots()]


## Hinweis-Punkt am Menüleisten-Button des Fensters an/aus (#20); hint
## ergänzt den Tooltip („Talente (N) – Spezialisierung wählbar“).
func set_window_hint(window_id: StringName, on: bool, hint := "") -> void:
	var button := _micro_button(window_id)
	if button == null:
		return
	var dot := button.get_node_or_null(^"HintDot") as Panel
	if dot == null and on:
		dot = Panel.new()
		dot.name = "HintDot"
		dot.theme_type_variation = &"MenuHintDot"
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		# Punkt bündig in die obere rechte Ecke des Menüleisten-Buttons.
		dot.offset_left = -HINT_DOT_SIZE
		dot.offset_right = 0.0
		dot.offset_top = 0.0
		dot.offset_bottom = HINT_DOT_SIZE
		button.add_child(dot)
	if dot != null:
		dot.visible = on
	var window := get_hud_window(window_id)
	var base := _tooltip(window.title, window.toggle_action)
	button.tooltip_text = base + (" – " + hint if on and hint != "" else "")


func has_window_hint(window_id: StringName) -> bool:
	var button := _micro_button(window_id)
	var dot := button.get_node_or_null(^"HintDot") as Panel if button != null else null
	return dot != null and dot.visible


## Rückfrage mit zwei Buttons (#20, z. B. „Spezialisierung wählen“).
## on_confirm wird nur bei Bestätigung gerufen. Gibt den Dialog zurück.
func ask(title: String, message: String, confirm_text: String, cancel_text: String,
		on_confirm: Callable) -> MessageDialog:
	var dialog: MessageDialog = MESSAGE_DIALOG_SCENE.instantiate()
	add_child(dialog)
	dialog.confirmed.connect(func() -> void:
		dialog.queue_free()
		on_confirm.call())
	dialog.cancelled.connect(dialog.queue_free)
	dialog.open(title, message, confirm_text, cancel_text)
	return dialog


func _micro_button(window_id: StringName) -> Button:
	for button_name: StringName in MICRO_MENU_WINDOWS:
		if MICRO_MENU_WINDOWS[button_name] == window_id:
			return %MicroMenu.get_node_or_null(NodePath(button_name)) as Button
	return null


func _process(_delta: float) -> void:
	# Kamera drehen (Zeiger gefangen): Interface ignoriert die Maus, damit z. B.
	# die zweite Maustaste nicht von einem Fenster abgefangen wird.
	var dragging := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var behavior := MOUSE_BEHAVIOR_DISABLED if dragging else MOUSE_BEHAVIOR_INHERITED
	if mouse_behavior_recursive != behavior:
		mouse_behavior_recursive = behavior
	# Spielerliste: nur solange die Taste gehalten wird.
	_player_list.set_shown(_hotkeys_active() and Input.is_action_pressed(PLAYER_LIST_ACTION))


## Abbruch des Ziehens mit Rechtsklick oder Esc (vor allen anderen
## Eingaben, damit weder Kamera noch Spielmenü reagieren).
func _input(event: InputEvent) -> void:
	if not get_viewport().gui_is_dragging():
		return
	var data: Variant = get_viewport().gui_get_drag_data()
	var press := event is InputEventMouseButton and (event as InputEventMouseButton).pressed
	# Linksklick mit einer am Zeiger hängenden Fähigkeit (nur dann ist beim
	# Ziehen eine Taste neu gedrückt) neben einen Slot: Godot beendet das
	# Ziehen dort nicht selbst. Wie „ins Leere loslassen“ behandeln.
	if press and event.button_index == MOUSE_BUTTON_LEFT:
		var hovered := get_viewport().gui_get_hovered_control()
		if not (hovered is ActionSlot or hovered is ItemSlot or hovered is BagBarSlot or hovered is EquipmentSlot):
			get_viewport().gui_cancel_drag()
			get_viewport().set_input_as_handled()
		return
	var right_click: bool = press and event.button_index == MOUSE_BUTTON_RIGHT
	if not right_click and not event.is_action_pressed(GAME_MENU_ACTION):
		return
	if data is ActionDragData:
		data.cancelled = true
	elif data is ItemDragData:
		data.cancelled = true
	get_viewport().gui_cancel_drag()
	get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.is_echo():
		return
	if event.is_action_pressed(GAME_MENU_ACTION):
		var focus := get_viewport().gui_get_focus_owner()
		if _is_text_field(focus):
			focus.release_focus()
		else:
			handle_cancel()
		get_viewport().set_input_as_handled()
		return
	if not _hotkeys_active():
		return
	var handled := _action_bar_1.handle_key_event(event)
	if not handled:
		for window: HudWindow in _windows.values():
			if window.toggle_action != &"" and event.is_action_pressed(window.toggle_action):
				toggle_window(window.window_id)
				handled = true
				break
	if handled:
		get_viewport().set_input_as_handled()


## Esc und Menüleisten-Button „Spielmenü“. Die Reihenfolge steht bewusst nur
## hier, damit spätere Tickets einen Schritt einfügen können:
## 1. offenes Spielmenü schließen, 2. Bodenziel abbrechen (#33),
## 3. eigenen Zauber abbrechen (#33), 4. offene Fenster schließen,
## 5. Ziel aufheben (#31), 6. Spielmenü öffnen.
func handle_cancel() -> void:
	if _game_menu.visible:
		_game_menu.close()
		return
	if _player != null and is_instance_valid(_player):
		var ground := _player.get_node_or_null(^"GroundTargeting") as GroundTargeting
		if ground != null and ground.cancel():
			return
		var caster := _player.get_caster_node()
		if caster != null and caster.request_cancel():
			return
	if close_all_windows():
		return
	if _targeting != null and is_instance_valid(_targeting) and _targeting.clear():
		return
	_game_menu.open()


## Eigene Figur ist da (#31): Rahmen, Namensplaketten und Esc mit ihrer
## Zielauswahl verbinden.
func setup_local_player(player: PlayerCharacter) -> void:
	_player = player
	_targeting = player.get_targeting()
	%PlayerCastBar.set_unit(player)
	var player_frame: UnitFrame = %PlayerFrame
	var target_frame: UnitFrame = %TargetFrame
	player_frame.set_viewer(player)
	player_frame.set_unit(player)
	# Eigene Auren oben rechts (#32): Buffs, darunter Debuffs.
	%BuffBar.set_unit(player, player)
	%DebuffBar.set_unit(player, player)
	target_frame.set_viewer(player)
	%NameplateLayer.setup(player)
	(%BossBars as BossBarStack).setup(player, _targeting)
	var party_frames: PartyFrames = %PartyFrames
	party_frames.setup(player)
	if _targeting == null:
		return
	_targeting.target_changed.connect(target_frame.set_unit)
	target_frame.set_unit(_targeting.target)
	# Klick auf den eigenen Rahmen wählt sich selbst (wie F1).
	player_frame.clicked.connect(func(unit: Unit) -> void: _targeting.select(unit))
	# Klick auf einen Gruppenrahmen wählt das Mitglied (#104, wie F2–F5).
	party_frames.member_clicked.connect(func(unit: Unit) -> void: _targeting.select(unit))


## Erfahrungsbalken (#27) mit der Erfahrung der eigenen Figur verbinden.
func setup_experience(experience: PlayerExperience) -> void:
	(%ExperienceBar as ExperienceBar).setup(experience)


## Aufstiegsmeldung (#27) in der Bildschirmmitte.
func show_level_up(summary: LevelUpSummary) -> void:
	(%LevelUpBanner as LevelUpBanner).show_summary(summary)


func get_level_up_banner() -> LevelUpBanner:
	return %LevelUpBanner


func get_experience_bar() -> ExperienceBar:
	return %ExperienceBar


## Kurzer Text, der über unit aufsteigt (#27: „+120 EP“), wie Kampftext.
func show_floating_text(unit: Unit, text: String, variation: StringName) -> void:
	(%CombatTextLayer as CombatTextLayer).show_text(unit, text, variation)


## Fenster „Ihr seid gestorben“ (#35) mit der eigenen Figur verbinden.
func setup_death_window(player: PlayerCharacter, revival: RevivalService) -> void:
	(%DeathWindow as DeathWindow).setup(player, revival)


func get_player_frame() -> UnitFrame:
	return %PlayerFrame


func get_target_frame() -> UnitFrame:
	return %TargetFrame


## Gruppenrahmen (#104).
func get_party_frames() -> PartyFrames:
	return %PartyFrames


## Boss-Lebensbalken (#75), von oben nach unten.
func get_boss_bars() -> Array[BossBar]:
	return (%BossBars as BossBarStack).get_bars()


func get_boss_bar_stack() -> BossBarStack:
	return %BossBars


func get_error_messages() -> ErrorMessages:
	return %ErrorMessages


## Fehlermeldungen (#33) unter den Boss-Stapel (#75), solange er sichtbar ist.
func _place_error_messages() -> void:
	var errors: Control = %ErrorMessages
	var stack: Control = %BossBars
	var top := ERROR_MESSAGES_TOP
	if stack.visible:
		var stack_bottom := stack.get_global_rect().end.y - get_global_rect().position.y
		top = maxf(top, stack_bottom + ERROR_MESSAGES_GAP)
	errors.offset_top = top
	errors.offset_bottom = top


## Verbindet die Aktionsleisten mit Belegung und Fähigkeiten der eigenen
## Figur (#21).
func setup_abilities(layout: ActionBarLayout, abilities: PlayerAbilities) -> void:
	_action_bar_1.setup(layout, abilities)
	_action_bar_2.setup(layout, abilities)


func get_action_bar(bar_index: int) -> ActionBar:
	return _action_bar_1 if bar_index == 0 else _action_bar_2


## Fehlermeldung oben in der Mitte (#33), höchstens einmal je Sekunde dieselbe.
func show_error(text: String) -> void:
	%ErrorMessages.show_error(text)


## Neue Zeile im Log-Bereich unten links.
func add_log_message(text: String) -> void:
	%MessageLog.add_message(text)


## Blendet den Namen eines neu betretenen Gebiets kurz groß ein, darunter
## klein subtitle (z. B. „Stufe 4–6“; leer = keine zweite Zeile).
func show_zone_banner(title: String, subtitle: String) -> void:
	%ZoneBanner.show_zone(title, subtitle)


func get_hud_window(window_id: StringName) -> HudWindow:
	return _windows.get(window_id)


func is_window_open(window_id: StringName) -> bool:
	var window := get_hud_window(window_id)
	return window != null and window.visible


func toggle_window(window_id: StringName) -> void:
	if is_window_open(window_id):
		close_window(window_id)
	else:
		open_window(window_id)


func open_window(window_id: StringName) -> void:
	var window := get_hud_window(window_id)
	if window == null or window.visible:
		return
	# Exklusive Fenster (Karte) teilen sich den Bildschirm mit keinem anderen;
	# Fenster mit demselben Platz (#121: Talente, Questlog) schließen einander.
	for other: HudWindow in _windows.values():
		if not other.visible:
			continue
		var same_place := window.shared_place != &"" and other.shared_place == window.shared_place
		if window.exclusive or other.exclusive or same_place:
			_set_window_open(other, false)
	_set_window_open(window, true)
	_update_layout()


func close_window(window_id: StringName) -> void:
	var window := get_hud_window(window_id)
	if window == null or not window.visible:
		return
	_set_window_open(window, false)
	_update_layout()


## Schließt alle Fenster. Gibt true zurück, wenn mindestens eins offen war.
func close_all_windows() -> bool:
	var any_open := false
	for window: HudWindow in _windows.values():
		if window.visible:
			_set_window_open(window, false)
			any_open = true
	_update_layout()
	return any_open


func _set_window_open(window: HudWindow, is_open: bool) -> void:
	window.visible = is_open
	window_toggled.emit(window.window_id, is_open)


func _update_layout() -> void:
	# Leere linke Spalte ausblenden, damit die Mitte wirklich mittig ist.
	var left: Control = %LeftWindows
	left.visible = left.get_children().any(func(c: Node) -> bool: return c.visible)


func _hotkeys_active() -> bool:
	if not hotkeys_enabled or _game_menu.visible:
		return false
	return not _is_text_field(get_viewport().gui_get_focus_owner())


static func _is_text_field(control: Control) -> bool:
	return control is LineEdit or control is TextEdit


static func _tooltip(title: String, action: StringName) -> String:
	var key := InputLabels.for_action(action)
	return "%s (%s)" % [title, key] if key != "" else title
