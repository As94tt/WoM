extends Control
## Vorschauszene für das zentrale UI-Theme (Ticket #10, erweitert in #6, #8, #17, #15, #30, #21, #31, #32, #20, #18 und #27).
## Zeigt alle Button-Zustände gleichzeitig. Hover lässt sich nicht statisch
## erzwingen, deshalb bekommen die Hover-Beispiele die Hover-Werte aus dem
## Theme als Normalzustand. Es werden keine eigenen Farben gesetzt, nur Werte
## aus theme.tres übernommen. Rein lokal, keine Netzwerkfunktion.

const BUBBLE_SCENE := preload("res://scenes/ui/speech_bubble.tscn")


func _ready() -> void:
	var hover_button: Button = %HoverButton
	hover_button.add_theme_stylebox_override("normal", hover_button.get_theme_stylebox("hover"))
	hover_button.add_theme_color_override("font_color", hover_button.get_theme_color("font_hover_color"))

	# Listeneinträge der Charakterauswahl (#6) mit einem Beispielcharakter.
	# Volk und Klasse kommen aus den Daten, die Klassenfarbe aus ClassData.
	var sample := CharacterData.new()
	sample.character_name = "Durgin"
	sample.level = 12
	var races := GameData.get_races()
	var classes := GameData.get_classes()
	if not races.is_empty():
		sample.race_id = races[0].id
	if not classes.is_empty():
		sample.class_id = classes[0].id
	for entry: CharacterEntry in [%EntryNormal, %EntryHover, %EntrySelected, %EntryDisabled]:
		entry.setup(sample)
	%EntryHover.add_theme_stylebox_override("normal", %EntryHover.get_theme_stylebox("hover"))

	# Auswahlbutton der Charaktererstellung (#8), Hover dauerhaft dargestellt.
	var choice_hover: Button = %ChoiceHover
	choice_hover.add_theme_stylebox_override("normal", choice_hover.get_theme_stylebox("hover"))
	choice_hover.add_theme_color_override("font_color", choice_hover.get_theme_color("font_hover_color"))

	# Interface im Spiel (#17): Aktionsslots mit Hover, Aufleuchten und Taste.
	%SlotHover.add_theme_stylebox_override("normal", %SlotHover.get_theme_stylebox("hover"))
	%SlotFlashing.get_node("%Flash").visible = true
	%SlotKey.input_action = &"action_bar_1_slot_1"

	# Mitspieler auf der Karte (#30): Klassenfarbe aus den Daten.
	if not classes.is_empty():
		%MateMarker.fill_color = classes[0].color

	_add_spellbook_samples()
	_add_unit_samples()
	_add_combat_samples()
	_add_casting_samples()
	_add_talent_samples()
	_add_inventory_samples()
	_add_level_samples()

	%FocusButton.grab_focus()


## Stufen und Erfahrung (#27): Erfahrungsbalken, „+120 EP“, Aufstiegsmeldung
## mit Zeilen und Hinweisen, Totenkopf statt Stufe. Alles Platzhalter.
func _add_level_samples() -> void:
	var grid: GridContainer = $ScrollContainer/MarginContainer/Content/HudGrid
	_add_row(grid, "Erfahrungsbalken (#27, ExperienceBar), Tooltip „1.250 / 4.000 (31 %)“")
	var bar := ProgressBar.new()
	bar.theme_type_variation = &"ExperienceBar"
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(320, 10)
	bar.max_value = 4000
	bar.value = 1250
	bar.tooltip_text = "Erfahrung (Stufe 5): %s" % PlayerExperience.progress_text(1250, 4000)
	grid.add_child(bar)
	_add_row(grid, "Erfahrung über der Figur (#27, CombatTextExperience)")
	grid.add_child(CombatTextLayer.make_label({"text": "+120 EP", "variation": &"CombatTextExperience",
			"school": &""}))
	_add_row(grid, "Aufstiegsmeldung (#27): LevelUpTitle, LevelUpText, Hinweise LevelUpLink (Klick öffnet Fenster)")
	var banner: LevelUpBanner = preload("res://scenes/ui/hud/level_up_banner.tscn").instantiate()
	grid.add_child(banner)
	var summary := LevelUpSummary.build(&"warrior", 9, 12)
	summary.abilities = [GameData.get_ability(&"spott")]
	banner.show_summary(summary, false)
	_add_row(grid, "Zielverfolgung (#121): TrackerTitle, darunter TrackerText je Ziel")
	var tracker := VBoxContainer.new()
	tracker.theme_type_variation = &"SlotColumn"
	grid.add_child(tracker)
	for entry: Array in [["Wolfsplage", &"TrackerTitle"], ["Junge Wölfe: 3/6", &"TrackerText"],
			["Wolfszahn: 4/4 (erfüllt)", &"TrackerText"]]:
		var line := Label.new()
		line.theme_type_variation = entry[1]
		line.text = entry[0]
		tracker.add_child(line)
	_add_row(grid, "Stufe am Ziel (#27): Zahl bzw. Totenkopf ab 10 Stufen höher (UnitColors level_impossible)")
	var levels := HBoxContainer.new()
	levels.theme_type_variation = &"InlineRow"
	grid.add_child(levels)
	for target_level in [12, 20]:
		var label := Label.new()
		label.theme_type_variation = &"NameplateText"
		label.text = UnitColors.level_text(target_level, 10)
		label.add_theme_color_override("font_color", UnitColors.difficulty_color(UnitColors.difficulty(target_level, 10)))
		levels.add_child(label)


## Zauberbuch und Aktionsleisten (#21): Einträge (erlernt, passiv, nicht
## erlernt), Slots mit Fähigkeit (normal, ausgegraut) und der Tooltip.
func _add_spellbook_samples() -> void:
	var grid: GridContainer = $ScrollContainer/MarginContainer/Content/HudGrid
	var geschoss := GameData.get_ability(&"magisches_geschoss")
	var passive := GameData.get_ability(&"passiv_druide")
	var fessel := GameData.get_ability(&"magische_fessel")
	if geschoss == null or passive == null or fessel == null:
		return
	_add_row(grid, "Zauberbuch-Eintrag: erlernt, passiv, nicht erlernt (HintText, SmallHintText)")
	var entries := VBoxContainer.new()
	entries.theme_type_variation = &"SpellbookGrid"
	entries.custom_minimum_size.x = 218
	grid.add_child(entries)
	for ability in [geschoss, passive, fessel]:
		var entry: SpellbookEntry = preload("res://scenes/ui/hud/spellbook_entry.tscn").instantiate()
		entries.add_child(entry)
		# Ohne Figur (null) gilt learned_without_player.
		entry.setup(ability, null, ability != fessel)

	_add_row(grid, "Aktionsslot mit Fähigkeit: normal, ausgegraut (nicht erlernt)")
	var slots := HBoxContainer.new()
	slots.theme_type_variation = &"SlotRow"
	grid.add_child(slots)
	for learned in [true, false]:
		var slot: ActionSlot = preload("res://scenes/ui/hud/action_slot.tscn").instantiate()
		slots.add_child(slot)
		slot.show_content(ActionSlotContent.ability(geschoss.id), learned)

	_add_row(grid, "Tooltip einer Fähigkeit (Subtitle, SmallLabel, BodyText, HintText)")
	var tooltip := PanelContainer.new()
	tooltip.theme_type_variation = &"TooltipPanel"
	tooltip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tooltip.add_child(AbilityTooltip.create(fessel, false))
	grid.add_child(tooltip)


## Talente (#20): Reiter (wählbar, gesperrt), Talente (leer, gelernt,
## vorläufig, gesperrt) mit Pfeil für Voraussetzungen, Hinweis-Punkt am
## Menüleisten-Button. Alles Platzhalter aus dem Theme.
func _add_talent_samples() -> void:
	var grid: GridContainer = $ScrollContainer/MarginContainer/Content/HudGrid
	_add_row(grid, "Talentfenster (#20): Reiter wählbar (ChoiceButton), gewählt, gesperrt (LockedChoiceButton)")
	var tabs := HBoxContainer.new()
	tabs.theme_type_variation = &"ButtonRow"
	grid.add_child(tabs)
	for sample: Array in [["Feuer (gewählt)", &"ChoiceButton", true], ["Frost", &"ChoiceButton", false],
			["Arkan", &"LockedChoiceButton", false]]:
		var tab := Button.new()
		tab.text = sample[0]
		tab.theme_type_variation = sample[1]
		tab.toggle_mode = true
		tab.button_pressed = sample[2]
		tabs.add_child(tab)
	_add_row(grid, "Talente: leer, gelernt (SlotActive), vorläufig (TalentPending), gesperrt; Pfeil für Voraussetzung (TalentArrows)")
	var stack := MarginContainer.new()
	grid.add_child(stack)
	var nodes := HBoxContainer.new()
	nodes.theme_type_variation = &"ButtonRow"
	stack.add_child(nodes)
	var talent := TalentData.new()
	talent.display_name = "Glühende Kraft"
	var buttons: Array[TalentNodeButton] = []
	for sample: Array in [["0/3", false, false, false], ["2/3", true, false, false], ["1/3 (+1)", true, true, false],
			["0/1", false, false, true]]:
		var column := VBoxContainer.new()
		column.theme_type_variation = &"SlotColumn"
		var button := TalentNodeButton.new()
		button.setup(talent, Callable())
		button.set_marks(sample[1], sample[2])
		button.disabled = sample[3]
		column.add_child(button)
		var rank := Label.new()
		rank.theme_type_variation = &"SmallHintText" if sample[3] else &"SmallLabel"
		rank.text = sample[0]
		rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(rank)
		nodes.add_child(column)
		buttons.append(button)
	var arrows := TalentArrows.new()
	stack.add_child(arrows)
	arrows.links = [[buttons[1], buttons[2], true]]
	_add_row(grid, "Hinweis-Punkt an der Menüleiste (MenuHintDot), z. B. „Spezialisierung wählbar“")
	var micro := Button.new()
	micro.theme_type_variation = &"SlotButton"
	micro.custom_minimum_size = Vector2(40, 40)
	micro.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	micro.text = "T"
	micro.tooltip_text = "Talente (N) – Spezialisierung wählbar"
	var dot := Panel.new()
	dot.theme_type_variation = &"MenuHintDot"
	dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	dot.offset_left = -12.0
	dot.offset_right = -2.0
	dot.offset_top = 2.0
	dot.offset_bottom = 12.0
	micro.add_child(dot)
	grid.add_child(micro)


## Inventar (#18): Plätze je Seltenheit (Rahmen ab Ungewöhnlich, Anzahl
## unten rechts), leerer Platz, Tooltip mit Namen in Seltenheitsfarbe und die
## Geldanzeige mit Münzsymbolen. Farben aus dem Theme (RarityColors, Coin*).
func _add_inventory_samples() -> void:
	var grid: GridContainer = $ScrollContainer/MarginContainer/Content/HudGrid
	_add_row(grid, "Taschenfenster (#18): Plätze minderwertig, gewöhnlich (Anzahl), ungewöhnlich, selten, episch (ItemRarityFrame), leer")
	var inventory := Inventory.new(6)
	for entry: Array in [[&"zahn_zerbrochen", 4], [&"wolfsfell", 7], [&"lederkappe", 1], [&"tasche_gross", 1],
			[&"leuchtkristall", 3]]:
		inventory.add_item(entry[0], entry[1])
	var row := GridContainer.new()
	row.theme_type_variation = &"SlotGrid"
	row.columns = 6
	grid.add_child(row)
	for index in 6:
		var slot: ItemSlot = preload("res://scenes/ui/hud/item_slot.tscn").instantiate()
		row.add_child(slot)
		slot.setup(inventory, 0, index)
	_add_row(grid, "Tooltip eines Gegenstands: Name in Seltenheitsfarbe (RarityColors), Seltenheit und Typ als Text")
	var tooltip := PanelContainer.new()
	tooltip.theme_type_variation = &"TooltipPanel"
	tooltip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tooltip.add_child(ItemTooltip.create(&"leuchtkristall", 3))
	grid.add_child(tooltip)
	_add_row(grid, "Geldanzeige: Betrag (SmallLabel) mit Münzsymbol (CoinGold, CoinSilver, CoinCopper, Buchstabe CoinText)")
	var money := HBoxContainer.new()
	money.theme_type_variation = &"InlineRow"
	money.tooltip_text = "Geld: %s" % ItemInfo.money_text(1234567)
	grid.add_child(money)
	for coin: Array in [["123", &"CoinGold", "G"], ["45", &"CoinSilver", "S"], ["67", &"CoinCopper", "K"]]:
		var amount := Label.new()
		amount.theme_type_variation = &"SmallLabel"
		amount.text = coin[0]
		money.add_child(amount)
		money.add_child(InventoryPanel.make_coin(coin[1], coin[2]))


func _add_row(grid: GridContainer, text: String) -> void:
	var label := Label.new()
	label.theme_type_variation = &"SmallLabel"
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 240
	grid.add_child(label)


## Einheiten (#31): Bestandteile von Spieler- und Zielrahmen und der
## Namensplaketten. Farben kommen aus dem Theme (UnitColors, *Bar).
func _add_unit_samples() -> void:
	var grid: GridContainer = $ScrollContainer/MarginContainer/Content/HudGrid
	_add_row(grid, "Rahmen-Bestandteile: Lebens- und Ressourcenbalken (HealthBar, ManaBar, RageBar, EnergyBar, ChiBar, Text BarText)")
	var bars := VBoxContainer.new()
	bars.theme_type_variation = &"SlotColumn"
	bars.custom_minimum_size.x = 260
	grid.add_child(bars)
	for entry: Array in [[&"HealthBar", "1.250 / 2.000", 0.62], [&"ManaBar", "415 / 415", 1.0],
			[&"RageBar", "40 / 100", 0.4], [&"EnergyBar", "80 / 100", 0.8], [&"ChiBar", "25 / 100", 0.25]]:
		var bar := ProgressBar.new()
		bar.theme_type_variation = entry[0]
		bar.show_percentage = false
		bar.custom_minimum_size.y = 22
		bar.value = entry[2] * 100.0
		var text := Label.new()
		text.theme_type_variation = &"BarText"
		text.text = entry[1]
		text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		bar.add_child(text)
		bars.add_child(bar)

	_add_row(grid, "Gesinnung (UnitColors: hostile, neutral, friendly) und Stufenunterschied (level_*), Kennzeichen (UnitBadge)")
	var colors := VBoxContainer.new()
	colors.theme_type_variation = &"SlotColumn"
	grid.add_child(colors)
	var reactions := HBoxContainer.new()
	reactions.theme_type_variation = &"InlineRow"
	colors.add_child(reactions)
	for reaction: Unit.Reaction in UnitColors.REACTION_NAMES:
		var label := Label.new()
		label.theme_type_variation = &"BodyText"
		label.text = UnitColors.REACTION_NAMES[reaction]
		label.add_theme_color_override("font_color", UnitColors.reaction_color(reaction))
		reactions.add_child(label)
	var levels := HBoxContainer.new()
	levels.theme_type_variation = &"InlineRow"
	colors.add_child(levels)
	for difficulty: UnitColors.Difficulty in UnitColors.DIFFICULTY_NAMES:
		var label := Label.new()
		label.theme_type_variation = &"SmallLabel"
		label.text = UnitColors.DIFFICULTY_NAMES[difficulty]
		label.add_theme_color_override("font_color", UnitColors.difficulty_color(difficulty))
		levels.add_child(label)
	var badges := HBoxContainer.new()
	badges.theme_type_variation = &"InlineRow"
	colors.add_child(badges)
	for text: String in ["Elite", "Selten", "Boss", "Im Kampf"]:
		var badge := PanelContainer.new()
		badge.theme_type_variation = &"UnitBadge"
		var label := Label.new()
		label.theme_type_variation = &"SmallLabel"
		label.text = text
		badge.add_child(label)
		badges.add_child(badge)

	_add_row(grid, "Namensplakette: normal (NameplatePanel), Ziel (NameplateTargetPanel), Tank-Hinweis greift jemand anderen an (NameplateWarningPanel, NameplateTargetWarningPanel, #35), Text NameplateText")
	var plates := HBoxContainer.new()
	plates.theme_type_variation = &"ButtonRow"
	grid.add_child(plates)
	for variation: StringName in [&"NameplatePanel", &"NameplateTargetPanel", &"NameplateWarningPanel",
			&"NameplateTargetWarningPanel"]:
		var panel := PanelContainer.new()
		panel.theme_type_variation = variation
		var column := VBoxContainer.new()
		column.theme_type_variation = &"NameplateColumn"
		panel.add_child(column)
		var plate_name := Label.new()
		plate_name.theme_type_variation = &"NameplateText"
		plate_name.text = "Schadenspuppe"
		plate_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		plate_name.add_theme_color_override("font_color", UnitColors.reaction_color(Unit.Reaction.HOSTILE))
		column.add_child(plate_name)
		var row := HBoxContainer.new()
		row.theme_type_variation = &"InlineRow"
		column.add_child(row)
		var level := Label.new()
		level.theme_type_variation = &"NameplateText"
		level.text = "10"
		row.add_child(level)
		var bar := ProgressBar.new()
		bar.theme_type_variation = &"HealthBar"
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(120, 8)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.value = 70.0
		row.add_child(bar)
		plates.add_child(panel)

	_add_row(grid, "Sprechblase über Gegnern (#80): kurzer Text und langer Text mit Umbruch (SpeechBubblePanel, SpeechBubbleText; Platzhalter, Stil OFFEN)")
	var bubbles := HBoxContainer.new()
	bubbles.theme_type_variation = &"ButtonRow"
	grid.add_child(bubbles)
	for text: String in ["Zu mir!", "Ihr wagt es, mein Lager zu betreten? Dafür werdet Ihr bezahlen!"]:
		var bubble: SpeechBubble = BUBBLE_SCENE.instantiate()
		bubble.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		bubbles.add_child(bubble)
		bubble.set_text(text)

	_add_row(grid, "Bedrohung im Zielrahmen (#35): sicher (ThreatSafe), über 80 % (ThreatWarning), Aufmerksamkeit (ThreatAggro)")
	var threat_row := HBoxContainer.new()
	threat_row.theme_type_variation = &"ButtonRow"
	grid.add_child(threat_row)
	for sample: Array in [[&"ThreatSafe", "Bedrohung 45 %"], [&"ThreatWarning", "Bedrohung 85 % !"],
			[&"ThreatAggro", "Bedrohung 100 % · greift Euch an"]]:
		var threat := Label.new()
		threat.theme_type_variation = sample[0]
		threat.text = sample[1]
		threat_row.add_child(threat)


## Auren und Kampftext (#32): Buff, Debuffs je Kategorie (AuraBuff,
## AuraDebuff*), Stapelzahl, Restzeit (AuraText) und die Kampftext-Arten.
func _add_combat_samples() -> void:
	var grid: GridContainer = $ScrollContainer/MarginContainer/Content/HudGrid
	_add_row(grid, "Aura-Symbole: Buff (AuraBuff), Debuffs ohne Kategorie, Magie, Gift, Krankheit, Fluch, körperlich (AuraDebuff*), Stapel und Restzeit (AuraText)")
	var row := HFlowContainer.new()
	row.theme_type_variation = &"AuraFlow"
	grid.add_child(row)
	var samples: Array[Array] = [[false, AuraData.Category.MAGIC, 1], [true, AuraData.Category.NONE, 1],
			[true, AuraData.Category.MAGIC, 3], [true, AuraData.Category.POISON, 1],
			[true, AuraData.Category.DISEASE, 1], [true, AuraData.Category.CURSE, 1],
			[true, AuraData.Category.PHYSICAL, 5]]
	for sample in samples:
		var data := AuraData.new()
		data.id = &"vorschau"
		data.display_name = "Vorschau Aura"
		data.is_debuff = sample[0]
		data.category = sample[1]
		data.duration = 12.0
		var inst := AuraInstance.new()
		inst.data = data
		inst.stacks = sample[2]
		inst.expires_at = Network.host_time() + 12.0
		var icon: AuraIcon = preload("res://scenes/ui/hud/aura_icon.tscn").instantiate()
		row.add_child(icon)
		icon.setup(inst, null, 36)
	_add_row(grid, "Kampftext (#34): Schaden je Schule (CombatTextDamage + CombatTextSchool), kritisch (CombatTextCrit), über Zeit (CombatTextDamagePeriodic), Heilung (CombatTextHeal, CombatTextHealCrit, CombatTextHealPeriodic), erlittener Schaden (CombatTextTaken), Wörter (CombatTextInfo)")
	var texts := HFlowContainer.new()
	texts.theme_type_variation = &"AuraFlow"
	grid.add_child(texts)
	var me := NodePath("/root/Ich")
	var other := NodePath("/root/Puppe")
	var hits: Array[HitResult] = []
	for school: TableRow in Data.schadensschulen():
		hits.append(_hit_sample(me, other, StringName(String(school.get_value("id"))),
				HitFormulas.Outcome.HIT, 1234.0))
	hits.append(_hit_sample(me, other, &"feuer", HitFormulas.Outcome.CRIT, 2468.0))
	var dot := _hit_sample(me, other, &"natur", HitFormulas.Outcome.HIT, 120.0)
	dot.flags |= HitResult.FLAG_PERIODIC
	hits.append(dot)
	hits.append(_hit_sample(me, other, &"physisch", HitFormulas.Outcome.HIT, 12345.0))
	var blocked := _hit_sample(me, other, &"physisch", HitFormulas.Outcome.BLOCK, 55.0)
	blocked.blocked = 45.0
	hits.append(blocked)
	var absorbed := _hit_sample(me, other, &"frost", HitFormulas.Outcome.HIT, 0.0)
	absorbed.absorbed = 300.0
	hits.append(absorbed)
	for outcome: HitFormulas.Outcome in [HitFormulas.Outcome.MISS, HitFormulas.Outcome.DODGE,
			HitFormulas.Outcome.PARRY, HitFormulas.Outcome.IMMUNE]:
		hits.append(_hit_sample(me, other, &"physisch", outcome, 0.0))
	for outcome: HitFormulas.Outcome in [HitFormulas.Outcome.HIT, HitFormulas.Outcome.CRIT]:
		var heal := _hit_sample(me, other, &"", outcome, 800.0)
		heal.flags |= HitResult.FLAG_HEAL
		hits.append(heal)
	var hot := _hit_sample(me, other, &"", HitFormulas.Outcome.HIT, 90.0)
	hot.flags |= HitResult.FLAG_HEAL | HitResult.FLAG_PERIODIC
	hits.append(hot)
	hits.append(_hit_sample(other, me, &"physisch", HitFormulas.Outcome.HIT, 321.0))
	hits.append(_hit_sample(other, me, &"physisch", HitFormulas.Outcome.CRIT, 642.0))
	for sample in hits:
		for item in CombatTextLayer.describe(sample, me):
			texts.add_child(CombatTextLayer.make_label(item))


## Beispiel-Kampfereignis für die Vorschau.
func _hit_sample(source: NodePath, target: NodePath, school: StringName,
		outcome: HitFormulas.Outcome, amount: float) -> HitResult:
	var result := HitResult.new()
	result.source_path = source
	result.target_path = target
	result.school = school
	result.outcome = outcome
	result.amount = amount
	return result


## Fähigkeiten wirken (#33): Aktionsslots mit Abklingzeit, Proc-Leuchten,
## aktivem Umschalter, Tönungen (außer Reichweite, Ressource fehlt),
## Aufladungen; Zauberleisten (füllen, kanalisieren, nicht unterbrechbar,
## fertig, unterbrochen); Fehlermeldung; Schulfarben.
func _add_casting_samples() -> void:
	var grid: GridContainer = $ScrollContainer/MarginContainer/Content/HudGrid
	var ability := GameData.get_ability(&"test_meteor")
	_add_row(grid, "Aktionsslots: Abklingzeit (CooldownSweep, SlotCooldownText), Proc (SlotProcGlow), aktiv (SlotActive), außer Reichweite, nicht nutzbar (z. B. ohne Schild), Ressource fehlt (AbilityColors), Aufladungen")
	var slots := HBoxContainer.new()
	slots.theme_type_variation = &"SlotRow"
	grid.add_child(slots)
	var states: Array[Dictionary] = [
		{"cooldown": Vector2(7.0, 10.0)},
		{"gcd": Vector2(0.6, 1.5)},
		{"highlight": true},
		{"active": true},
		{"out_of_range": true},
		{"unusable": true},
		{"no_resource": true},
		{"charges": 2},
	]
	for state in states:
		var slot: ActionSlot = preload("res://scenes/ui/hud/action_slot.tscn").instantiate()
		slots.add_child(slot)
		if ability != null:
			slot.show_content(ActionSlotContent.ability(ability.id), true)
		slot.update_state(state)
	_add_row(grid, "Zauberleisten: Zauberzeit (CastBar), kanalisiert (CastBarChannel), nicht unterbrechbar (Schild), fertig (CastBarDone), unterbrochen (CastBarFailed)")
	var bars := VBoxContainer.new()
	bars.theme_type_variation = &"SlotColumn"
	bars.custom_minimum_size = Vector2(360, 0)
	grid.add_child(bars)
	var samples := [[&"CastBar", "Testblitz  1,2 s", 0.6, false], [&"CastBarChannel", "Testkanal  2,0 s", 0.66, false],
			[&"CastBar", "Puppenschild  2,4 s", 0.2, true], [&"CastBarDone", "Testblitz", 1.0, false],
			[&"CastBarFailed", "Testblitz – Unterbrochen", 1.0, false]]
	for sample: Array in samples:
		var bar: CastBar = preload("res://scenes/ui/hud/cast_bar.tscn").instantiate()
		bars.add_child(bar)
		bar.set_process(false)
		bar.visible = true
		bar.get_node("%Shield").visible = sample[3]
		var progress: ProgressBar = bar.get_node("%Bar")
		progress.theme_type_variation = sample[0]
		progress.max_value = 1.0
		progress.value = sample[2]
		bar.get_node("%Text").text = sample[1]
	_add_row(grid, "Fehlermeldung oben in der Mitte (ErrorMessage)")
	var error := Label.new()
	error.theme_type_variation = &"ErrorMessage"
	error.text = AbilityError.text(AbilityError.Code.NO_RESOURCE, "mana")
	grid.add_child(error)
	_add_row(grid, "Schulfarben (SchoolColors): Projektile, Leuchten beim Zaubern")
	var schools := HFlowContainer.new()
	schools.theme_type_variation = &"AuraFlow"
	grid.add_child(schools)
	for row in Data.schadensschulen():
		var label := Label.new()
		label.theme_type_variation = &"SmallLabel"
		label.text = "● " + String(row.get_value("name", ""))
		label.add_theme_color_override("font_color", CombatColors.school_color(StringName(str(row.get_value("id", "")))))
		schools.add_child(label)
