class_name UnitFrame
extends PanelContainer
## Spieler- bzw. Zielrahmen im HUD (Ticket #31). Zeigt eine Einheit:
## Platzhalter-Porträt (Anfangsbuchstabe), Name, Stufe, Lebensbalken,
## Ressourcenbalken in Ressourcenfarbe und Kennzeichen. Seit dem UI-Paket
## „Stone & Brass“ liegt alles auf einer festen Rahmengrafik (340 × 90,
## UnitFramePlayer/UnitFrameTarget); der Zielrahmen ist gespiegelt
## (Porträt rechts), Texte und Balken laufen normal von links nach rechts.
##
## - Spielerrahmen (mode PLAYER, oben links): Leben als „1.250 / 2.000“,
##   Hauptressource, darunter klein eine Zweitressource (Chi beim Mönch; Mana
##   beim Druiden, sobald seine Gestalten eine andere Hauptressource haben),
##   „Im Kampf“. Platz für Last (Eisenmönch) ist angelegt, aber leer.
##   Klick auf den Rahmen wählt sich selbst (wie F1).
## - Zielrahmen (mode TARGET, rechts daneben, nur mit Ziel sichtbar): Name in
##   der Farbe der Gesinnung, Stufe in der Farbe des Stufenunterschieds, Leben
##   in Prozent, Ressource, Rang („Elite“, „Selten“, „Boss“), seit #32 die
##   Auren des Ziels (AuraBar, eigene Debuffs größer und zuerst), seit #33
##   die Zauberleiste des Ziels unter den Balken (CastBar). Platz für
##   Combopunkte ist angelegt, aber leer.
##
## - Bedrohung (#35, nur Zielrahmen): Steht man auf der Bedrohungsliste des
##   Ziels, zeigt eine eigene Zeile unter der Rahmengrafik (#100) die eigene
##   Bedrohung in Prozent der für den Zielwechsel nötigen
##   (ThreatFormulas.display_percent; Schwelle 110 % in Nahkampfreichweite,
##   sonst 130 %), grün (ThreatSafe), ab
##   bedrohung_warnung_ab gelb (ThreatWarning, mit „!“), rot mit „greift
##   Euch an“, wenn man selbst die Aufmerksamkeit hat (ThreatAggro). Wird
##   jedes Bild aus dem übertragenen threat_state gerechnet. Die Zeile belegt
##   im Zielrahmen immer ihre Höhe (Text leer ohne Bedrohung), damit Auren
##   und Zauberleiste nicht springen; im Spielerrahmen ist sie ausgeblendet.
##   Die Kopfzeile in der Grafik enthält nur Name (mindestens 96 px, sonst
##   mit „…“ gekürzt), Rang-Abzeichen und Stufe.
##
## - Gruppenrahmen (mode PARTY, #104, links unter dem Spielerrahmen, je
##   Mitspieler einer, PartyFrames): kompakte Graubox-Variante ohne feste
##   Rahmengrafik (Theme-Variation „PartyFrame“, 220 × 56; endgültige Grafik
##   im UI-Styleguide OFFEN). Porträt (Anfangsbuchstabe), Name, Stufe, Leben
##   in Prozent, Hauptressource als schmale Leiste (<Ressource>SecondaryBar,
##   Zahlen im Tooltip), darunter bis zu 6 kleine Auren (Debuffs zuerst, ohne
##   Restzeit). Ohne Bedrohungszeile, Zauberleiste, Rang und „Im Kampf“.
##   Darunter bleibt die Aurenzeile immer reserviert (PARTY_HEIGHT), damit die
##   Rahmen darunter nicht springen. Tot: grau (PartyFrame/colors/dead) und
##   „Tot“ statt Prozent; weiter als gruppe_erfahrung_radius von der eigenen
##   Figur: abgedunkelt (PartyFrame/colors/out_of_range), Tooltip „Außer
##   Reichweite für Erfahrung und Beute“. Klick wählt das Mitglied (clicked).
##
## Alles aktualisiert sich sofort über die Signale der Einheit
## (unit_changed) und ihrer Werte (resources_changed, stats_changed,
## combat_changed). Leben und Ressourcen kommen vom Host (StatsSync). Rein
## lokal, nichts wird synchronisiert.

## Linksklick auf den Rahmen.
signal clicked(unit: Unit)

enum Mode { PLAYER, TARGET, PARTY }

const RANK_TEXTS := {
	Unit.Rank.ELITE: "Elite",
	Unit.Rank.RARE: "Selten",
	Unit.Rank.BOSS: "Boss",
}
## Symbol des Rangs im Kennzeichen (Theme-Typ „UnitFrameIcons“); der Text
## bleibt als zweites Signal daneben.
const RANK_ICONS := {
	Unit.Rank.ELITE: &"rank_elite",
	Unit.Rank.RARE: &"rank_rare",
	Unit.Rank.BOSS: &"rank_boss",
}
const ICON_THEME_TYPE := &"UnitFrameIcons"
## Feste Rahmengrafik 340 × 90 (UI-Paket): Porträt beim Spieler links, beim
## Ziel rechts gespiegelt. Gespiegelt werden nur die Plätze, nie Text oder
## Bilder. Werte in Pixeln der Grafik (Porträt 54 × 54 im Kreis, Inhalt
## im rechteckigen Teil des Rahmens).
const FRAME_WIDTH := 340.0
const PORTRAIT_X := 8.0
const CONTENT_X := 84.0
const CONTENT_RIGHT := 332.0
## Gruppenrahmen (#104): Maße der kompakten Variante. Rahmen 220 × 56, darunter
## eine Aurenzeile (4 px Abstand + 20 px Symbole), die immer reserviert ist.
const PARTY_FRAME_SIZE := Vector2(220, 56)
const PARTY_AURA_SIZE := 20
const PARTY_AURA_MAX := 6
const PARTY_HEIGHT := 80.0
const PARTY_THEME_TYPE := &"PartyFrame"
const PARTY_RANGE_TEXT := "Außer Reichweite für Erfahrung und Beute"
const DEAD_TEXT := "Tot"
## Theme-Variationen der Bedrohungsanzeige (#35).
const THREAT_VARIATIONS := {
	ThreatFormulas.Level.SAFE: &"ThreatSafe",
	ThreatFormulas.Level.WARNING: &"ThreatWarning",
	ThreatFormulas.Level.AGGRO: &"ThreatAggro",
}

@export var mode: Mode = Mode.PLAYER

var _unit: Unit = null
var _stats: CharacterStats = null
## Aus dessen Sicht Gesinnung und Stufenunterschied gelten (eigene Figur).
var _viewer: Unit = null
## Gruppenrahmen (#104): zuletzt angezeigter Zustand (tot, in Reichweite).
var _party_dead := false
var _party_in_range := true


func _ready() -> void:
	gui_input.connect(_on_gui_input)
	if mode == Mode.TARGET:
		_mirror_layout()
	elif mode == Mode.PARTY:
		_compact_layout()
	visible = mode != Mode.TARGET and _unit != null
	# Bedrohungszeile (#100) nur im Zielrahmen, dort immer mit fester Höhe.
	%ThreatLabel.visible = mode == Mode.TARGET
	set_process(mode != Mode.PLAYER)


func _process(_delta: float) -> void:
	if not visible:
		return
	if mode == Mode.TARGET:
		_refresh_threat()
	elif mode == Mode.PARTY:
		refresh_party_state()


## Gruppenrahmen (#104): kompakte Variante ohne Rahmengrafik. Porträt 40 × 40
## links, rechts Kopfzeile (22 px), Leben (18 px) und Ressource (8 px).
func _compact_layout() -> void:
	custom_minimum_size = Vector2(PARTY_FRAME_SIZE.x, PARTY_HEIGHT)
	size = custom_minimum_size
	var frame: Control = %Frame
	frame.theme_type_variation = PARTY_THEME_TYPE
	frame.custom_minimum_size = PARTY_FRAME_SIZE
	_place(%Portrait, Rect2(8, 8, 40, 40))
	_place(%Header, Rect2(56, 2, 156, 22))
	_place(%HealthBar, Rect2(56, 26, 156, 18))
	_place(%ResourceBar, Rect2(56, 46, 156, 8))
	# Klick auf die Leiste wählt das Mitglied wie der Rest des Rahmens.
	(%ResourceBar as Control).mouse_filter = Control.MOUSE_FILTER_PASS
	%ResourceText.visible = false
	%SecondaryBar.visible = false
	var auras: AuraBar = %AuraSlot
	auras.own_icon_size = PARTY_AURA_SIZE
	auras.other_icon_size = PARTY_AURA_SIZE
	auras.max_icons = PARTY_AURA_MAX
	auras.show_time = false
	%CastBar.visible = false


static func _place(part: Control, rect: Rect2) -> void:
	part.offset_left = rect.position.x
	part.offset_top = rect.position.y
	part.offset_right = rect.end.x
	part.offset_bottom = rect.end.y


## Zielrahmen: Rahmengrafik mit Porträt rechts, Inhalt links davon.
func _mirror_layout() -> void:
	%Frame.theme_type_variation = &"UnitFrameTarget"
	var portrait: Control = %Portrait
	var portrait_width := portrait.offset_right - portrait.offset_left
	portrait.offset_left = FRAME_WIDTH - PORTRAIT_X - portrait_width
	portrait.offset_right = FRAME_WIDTH - PORTRAIT_X
	for part: Control in [%Header, %HealthBar, %ResourceBar, %SecondaryBar]:
		part.offset_left = FRAME_WIDTH - CONTENT_RIGHT
		part.offset_right = FRAME_WIDTH - CONTENT_X


## Bedrohungsanzeige (#35) aus dem übertragenen Stand der Liste des Ziels.
func _refresh_threat() -> void:
	var label: Label = %ThreatLabel
	var combat := _unit.get_combat() if _unit != null and is_instance_valid(_unit) else null
	if combat == null or _viewer == null or not is_instance_valid(_viewer) or not combat.holds_threat() \
			or not combat.is_on_threat_list(_viewer):
		# Zeile bleibt stehen, nur der Text verschwindet (kein Springen, #100).
		label.text = ""
		label.tooltip_text = ""
		return
	var target := combat.get_threat_target()
	var is_target := target == _viewer
	var target_threat := maxf(0.0, combat.get_threat_of(target)) if target != null else 0.0
	var in_melee := _unit.distance_to_unit(_viewer) <= Data.konstante(&"nahkampf_reichweite", 5.0)
	var percent := ThreatFormulas.display_percent(combat.get_threat_of(_viewer), target_threat, is_target,
			in_melee, Data.konstante(&"bedrohung_schwelle_nahkampf", 110.0),
			Data.konstante(&"bedrohung_schwelle_fernkampf", 130.0))
	var level := ThreatFormulas.display_level(percent, is_target, Data.konstante(&"bedrohung_warnung_ab", 80.0))
	var text := "Bedrohung %d %%" % floori(percent)
	match level:
		ThreatFormulas.Level.WARNING:
			text += " !"
		ThreatFormulas.Level.AGGRO:
			text += " · greift Euch an"
	label.text = text
	label.tooltip_text = "Eigene Bedrohung in Prozent der Bedrohung, ab der %s das Ziel wechseln würde." \
			% _unit.get_unit_name()
	var variation: StringName = THREAT_VARIATIONS[level]
	if label.theme_type_variation != variation:
		label.theme_type_variation = variation


func get_unit() -> Unit:
	return _unit


func set_viewer(viewer: Unit) -> void:
	_viewer = viewer
	refresh()


## Zeigt unit (null = Rahmen ausblenden).
func set_unit(unit: Unit) -> void:
	if unit == _unit:
		return
	_disconnect()
	_unit = unit if unit != null and is_instance_valid(unit) else null
	_stats = _unit.get_stats() if _unit != null else null
	if _unit != null:
		_unit.unit_changed.connect(refresh)
		_unit.tree_exiting.connect(_on_unit_exiting)
		if _viewer != null and _viewer != _unit:
			_viewer.unit_changed.connect(refresh)
	if _stats != null:
		_stats.resources_changed.connect(_refresh_bars)
		_stats.stats_changed.connect(refresh)
		_stats.combat_changed.connect(_on_combat_changed)
	visible = _unit != null
	# Auren des Ziels (#32) bzw. des Mitspielers (#104); eigene Auren stehen
	# oben rechts, nicht im Spielerrahmen.
	if mode != Mode.PLAYER:
		%AuraSlot.set_unit(_unit, _viewer if is_instance_valid(_viewer) else null)
	if mode == Mode.TARGET:
		# Zauberleiste des Ziels (#33); die eigene steht unten mittig.
		%CastBar.set_unit(_unit)
	refresh()


## Alles neu anzeigen.
func refresh() -> void:
	if _unit == null or not is_node_ready():
		return
	var unit_name := _unit.get_unit_name()
	%NameLabel.text = unit_name
	%PortraitLabel.text = unit_name.substr(0, 1).to_upper() if unit_name != "" else "?"
	%LevelLabel.text = str(_unit.get_level())
	var reaction := _unit.get_reaction_to(_viewer)
	if mode == Mode.TARGET:
		%NameLabel.add_theme_color_override("font_color", UnitColors.reaction_color(reaction))
		var own_level := _viewer.get_level() if _viewer != null else 1
		var difficulty := UnitColors.difficulty(_unit.get_level(), own_level)
		# Totenkopf statt Zahl bei sehr viel höheren Gegnern (#27); Spieler nie.
		if not _unit.is_player_unit():
			%LevelLabel.text = UnitColors.level_text(_unit.get_level(), own_level)
		%LevelLabel.add_theme_color_override("font_color", UnitColors.difficulty_color(difficulty))
		var level_label := "Stufe %d" % _unit.get_level() if _unit.is_player_unit() \
				else UnitColors.level_label(_unit.get_level(), own_level)
		tooltip_text = "%s · %s (%s) · %s" % [unit_name, level_label,
				UnitColors.DIFFICULTY_NAMES[difficulty], UnitColors.REACTION_NAMES[reaction]]
	else:
		tooltip_text = "%s · Stufe %d" % [unit_name, _unit.get_level()]
	if mode == Mode.PARTY:
		_party_dead = _unit.is_dead()
		_party_in_range = Party.is_in_range(_viewer, _unit) if _viewer != null else true
		_apply_party_state()
	var rank_text: String = RANK_TEXTS.get(_unit.get_rank(), "")
	%RankBadge.visible = rank_text != ""
	%RankLabel.text = rank_text
	var rank_icon: StringName = RANK_ICONS.get(_unit.get_rank(), &"")
	%RankIcon.texture = get_theme_icon(rank_icon, ICON_THEME_TYPE) if rank_icon != &"" else null
	_on_combat_changed(_stats != null and _stats.is_in_combat())
	_refresh_bars()


func _refresh_bars() -> void:
	if _unit == null or _stats == null or not is_node_ready():
		return
	var health_bar: ProgressBar = %HealthBar
	health_bar.max_value = maxf(1.0, _stats.max_health)
	health_bar.value = _stats.health
	if mode == Mode.PLAYER:
		%HealthText.text = "%s / %s" % [StatFormat.grouped(_stats.health), StatFormat.grouped(_stats.max_health)]
	elif mode == Mode.PARTY and _unit.is_dead():
		%HealthText.text = DEAD_TEXT
	else:
		var percent := 100.0 * _stats.health / _stats.max_health if _stats.max_health > 0.0 else 0.0
		%HealthText.text = "%d %%" % ceili(percent) if percent < 100.0 else "100 %"
	var resources := _stats.get_resource_ids()
	var main: StringName = resources[0] if not resources.is_empty() else &""
	# Gruppenrahmen (#104): schmale Leiste ohne Text (Zahlen im Tooltip).
	if mode == Mode.PARTY:
		_show_resource(%ResourceBar, null, main, &"SecondaryBar")
	else:
		_show_resource(%ResourceBar, %ResourceText, main, &"Bar")
	# Zweitressource klein darunter: weitere Leiste der Klasse (Chi beim
	# Mönch) bzw. Mana, falls die Hauptressource nicht Mana ist (Druide in
	# Gestalt, sobald es Gestalten gibt).
	var secondary: StringName = &""
	if mode == Mode.PLAYER:
		if resources.size() > 1:
			secondary = resources[1]
		elif main != &"mana" and _stats.max_mana > 0.0:
			secondary = &"mana"
	_show_resource(%SecondaryBar, null, secondary, &"SecondaryBar")


## suffix: „Bar“ (Ressourcenbalken 18 px, z. B. ManaBar) bzw. „SecondaryBar“
## (Zweitressource 8 px, z. B. ChiSecondaryBar).
func _show_resource(bar: ProgressBar, text: Label, resource_id: StringName, suffix: StringName) -> void:
	var maximum := _stats.get_resource_max(resource_id) if resource_id != &"" else 0.0
	bar.visible = maximum > 0.0
	if not bar.visible:
		return
	var current := _stats.get_resource(resource_id)
	var variation := StringName(String(resource_id).capitalize() + suffix)
	if bar.theme_type_variation != variation:
		bar.theme_type_variation = variation
	bar.max_value = maximum
	bar.value = current
	var resource_name := CharacterStats.RULES.get_resource_name(resource_id)
	var amount := "%s / %s" % [StatFormat.grouped(current), StatFormat.grouped(maximum)]
	bar.tooltip_text = "%s: %s" % [resource_name, amount]
	if text != null:
		text.text = amount


## Gruppenrahmen (#104): Tod und Reichweite prüfen (jedes Bild, rein lokal
## aus übertragenem Leben und Positionen) und bei Änderung neu zeichnen.
func refresh_party_state() -> void:
	if mode != Mode.PARTY or _unit == null or not is_instance_valid(_unit):
		return
	var dead := _unit.is_dead()
	var in_range := Party.is_in_range(_viewer, _unit) if _viewer != null else true
	if dead == _party_dead and in_range == _party_in_range:
		return
	_party_dead = dead
	_party_in_range = in_range
	refresh()


func is_party_dead() -> bool:
	return _party_dead


func is_party_in_range() -> bool:
	return _party_in_range


## Tönung und Tooltip aus dem Zustand; Farben aus dem Theme (PartyFrame).
func _apply_party_state() -> void:
	var tint := Color.WHITE
	if _party_dead:
		tint *= get_theme_color(&"dead", PARTY_THEME_TYPE)
		tooltip_text += "\n" + DEAD_TEXT
	if not _party_in_range:
		tint *= get_theme_color(&"out_of_range", PARTY_THEME_TYPE)
		tooltip_text += "\n" + PARTY_RANGE_TEXT
	modulate = tint


func _on_combat_changed(in_combat: bool) -> void:
	%CombatBadge.visible = mode == Mode.PLAYER and in_combat


func _on_gui_input(event: InputEvent) -> void:
	if _unit != null and event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(_unit)
		accept_event()


func _on_unit_exiting() -> void:
	set_unit(null)


func _disconnect() -> void:
	if _unit != null and is_instance_valid(_unit):
		if _unit.unit_changed.is_connected(refresh):
			_unit.unit_changed.disconnect(refresh)
		if _unit.tree_exiting.is_connected(_on_unit_exiting):
			_unit.tree_exiting.disconnect(_on_unit_exiting)
	if _viewer != null and is_instance_valid(_viewer) and _viewer.unit_changed.is_connected(refresh):
		_viewer.unit_changed.disconnect(refresh)
	if _stats != null and is_instance_valid(_stats):
		_stats.resources_changed.disconnect(_refresh_bars)
		_stats.stats_changed.disconnect(refresh)
		_stats.combat_changed.disconnect(_on_combat_changed)
