extends NpcRole
## Rolle „Lehrer“ (Ticket #117, Rollen-ID „lehrer“): Klassenlehrer.
## parameter = Klassen-ID (z. B. „warrior“), text = Ablehnung für Spieler
## anderer Klassen (Platzhalter {name}, {klasse}). Mauszeiger „trainer“.
## Regeln und Spielkonstante: TrainerRules.
##
## Dialog für Spieler der eigenen Klasse (Startseite):
## - „Was werde ich noch lernen?“ (Symbol dialog_train) führt zur Seite
##   PAGE_LEARN: die Fähigkeiten, die noch kommen, als Icon-Zeilen mit
##   Tooltip wie im Zauberbuch (get_page_abilities); ist nichts mehr zu
##   lernen, nur TEXT_NOTHING. Fähigkeiten lernt man weiterhin automatisch
##   mit der Stufe.
## - Ab spezialisierung_ab_stufe „Spezialisierung wählen“ bzw. mit Wahl
##   „Spezialisierung wechseln“ (Symbol dialog_train): öffnet das
##   Talentfenster (PlayerTalents.request_window). Der Dialog bleibt offen,
##   damit der Host das Gespräch kennt (Spielkonstante
##   spezialisierung_nur_beim_lehrer).
## Spieler anderer Klassen sehen statt der Begrüßung die Ablehnung und keine
## Optionen dieser Rolle (get_greeting).
##
## Rein lokal und lesend; Wählen und Wechseln laufen wie bisher als Wünsche
## an den Host (PlayerTalents), der bei aktiver Spielkonstante das Gespräch
## mit dem Lehrer prüft.

## Eigene Seite „Was werde ich noch lernen?“.
const PAGE_LEARN := &"lehrer_lernen"
const KEY_SPEC := &"spezialisierung"
const ICON_TRAIN := "res://assets/ui/icons/interface/dialog_train.png"

## Platzhaltertexte (#117, Refinement Frage 4).
const TEXT_LEARN := "Was werde ich noch lernen?"
const TEXT_CHOOSE := "Spezialisierung wählen"
const TEXT_SWITCH := "Spezialisierung wechseln"
const TEXT_BACK := "Zurück"
const TEXT_UPCOMING := "Diese Fähigkeiten erlernt Ihr, sobald Ihr erfahrener seid:"
const TEXT_NOTHING := "Ihr beherrscht bereits alles, was ich Euch beibringen kann."
## Ablehnung, falls die Spalte „text“ leer ist.
const TEXT_REJECT := "Ich kann Euch nichts beibringen, {name}. Sucht einen Lehrer für Euer Handwerk als {klasse}."


func get_cursor() -> StringName:
	return &"trainer"


## Klassen-ID, die dieser Lehrer lehrt.
func get_class_id() -> StringName:
	return StringName(parameter)


## Lehrt diese Rolle die Klasse von player?
func teaches(player: Unit) -> bool:
	return player != null and is_instance_valid(player) and player.get_class_data() != null \
			and player.get_class_data().id == get_class_id()


## Fremde Klasse: Ablehnung statt Begrüßung (je NPC gibt es höchstens eine
## Lehrer-Rolle, Schlüssel npc + rolle in npc_rollen.csv).
func get_greeting(player: Unit) -> String:
	if player == null or player.get_class_data() == null or teaches(player):
		return ""
	return text if text != "" else TEXT_REJECT


func get_page_text(player: Unit, page: StringName) -> String:
	if page != PAGE_LEARN or not teaches(player):
		return ""
	return TEXT_UPCOMING if not TrainerRules.upcoming_abilities(player).is_empty() else TEXT_NOTHING


func get_page_abilities(player: Unit, page: StringName) -> Array[AbilityData]:
	if page != PAGE_LEARN or not teaches(player):
		var none: Array[AbilityData] = []
		return none
	return TrainerRules.upcoming_abilities(player)


func get_options(player: Unit, page: StringName) -> Array[NpcOption]:
	var result: Array[NpcOption] = []
	if not teaches(player):
		return result
	if page == NpcConversation.START:
		result.append(NpcOption.create(TEXT_LEARN, ICON_TRAIN, self, PAGE_LEARN))
		var talents := _talents_of(player)
		if talents != null and not talents.get_specializations().is_empty() and talents.has_spec_level():
			result.append(NpcOption.create(TEXT_SWITCH if talents.has_spec() else TEXT_CHOOSE, ICON_TRAIN,
					self, &"", KEY_SPEC))
	elif page == PAGE_LEARN:
		result.append(NpcOption.create(TEXT_BACK, "", self, NpcConversation.START))
	return result


## „Spezialisierung wählen/wechseln“: Talentfenster öffnen, Dialog bleibt offen.
func on_option(player: Unit, option: NpcOption) -> bool:
	if option.key != KEY_SPEC:
		return false
	var talents := _talents_of(player)
	if talents != null:
		talents.request_window()
	return false


func _talents_of(player: Unit) -> PlayerTalents:
	var character := player as PlayerCharacter
	return character.get_talents() if character != null and is_instance_valid(character) else null
