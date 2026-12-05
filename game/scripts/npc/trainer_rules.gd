class_name TrainerRules
extends RefCounted
## Regeln der Klassenlehrer (Ticket #117), rein aus den Daten und ohne Zustand.
##
## - Lehrer ist ein NPC mit der Rolle „lehrer“ in npc_rollen.csv; parameter
##   ist die Klassen-ID (z. B. „warrior“). Ein NPC lehrt genau die Klassen,
##   für die er eine solche Zeile hat.
## - Fähigkeiten lernt man weiterhin automatisch mit der Stufe; der Lehrer
##   zeigt nur „Was werde ich noch lernen?“ (upcoming_abilities: Fähigkeiten
##   der Klasse aus ClassData.abilities, die noch nicht erlernt sind, nach
##   AbilityData.required_level sortiert, ohne Talent- und Testfähigkeiten).
## - Spielkonstante spezialisierung_nur_beim_lehrer (0/1, Standard 0): Bei 1
##   gehen „Spezialisierung wählen“ und „Spezialisierung wechseln“ nur im
##   Gespräch mit dem eigenen Klassenlehrer – und nur für Klassen, die einen
##   Lehrer-NPC haben (has_trainer). Talentpunkte und „Talente zurücksetzen“
##   bleiben überall möglich.
##
## Genutzt vom Host (PlayerTalents.host_request prüft das Gespräch über
## Npc.is_talking_with) und vom Besitzer (Anzeige im Talentfenster über das
## eigene, vom Host zugesagte Gespräch in PlayerInteraction).

## Rollen-ID der Lehrer in npc_rollen.csv (NpcRoles).
const ROLE_ID := &"lehrer"
## Spielkonstante (spielkonstanten.csv).
const SPEC_ONLY_CONSTANT := &"spezialisierung_nur_beim_lehrer"

const MSG_ONLY_AT_TRAINER := "Nur beim Klassenlehrer."
## Hinweis im Talentfenster, solange die Regel gilt und kein Gespräch offen ist.
const HINT_ONLY_AT_TRAINER := "Spezialisierung wählen und wechseln kannst du nur beim Klassenlehrer."


## Hat die Klasse mindestens einen Lehrer-NPC (npc_rollen.csv)?
static func has_trainer(class_id: StringName) -> bool:
	if class_id == &"":
		return false
	for row: TableRow in Data.npc_rollen_mit(ROLE_ID):
		if StringName(str(row.get_value("parameter", ""))) == class_id:
			return true
	return false


## IDs der NPCs, die die Klasse lehren, in Tabellenreihenfolge.
static func trainers_of(class_id: StringName) -> Array[StringName]:
	var result: Array[StringName] = []
	for row: TableRow in Data.npc_rollen_mit(ROLE_ID):
		if StringName(str(row.get_value("parameter", ""))) == class_id:
			result.append(StringName(str(row.get_value("npc", ""))))
	return result


## Gilt die Regel „nur beim Lehrer“ für diese Klasse?
static func spec_only_at_trainer(class_id: StringName) -> bool:
	return Data.konstante(SPEC_ONLY_CONSTANT, 0.0) >= 0.5 and has_trainer(class_id)


## Lehrt npc die Klasse?
static func is_trainer_for(npc: Npc, class_id: StringName) -> bool:
	if npc == null or not is_instance_valid(npc) or class_id == &"":
		return false
	for role in npc.get_roles():
		if role.role_id == ROLE_ID and StringName(role.parameter) == class_id:
			return true
	return false


## Host: Spricht player gerade mit einem Lehrer seiner Klasse
## (Npc.is_talking_with, gepflegt von PlayerInteraction.host_interact)?
static func host_is_at_trainer(player: PlayerCharacter) -> bool:
	if player == null or not player.is_inside_tree():
		return false
	var peer := player.get_controlling_peer()
	for unit in Unit.all_units(player.get_tree()):
		var npc := unit as Npc
		if npc != null and npc.is_talking_with(peer) and is_trainer_for(npc, player.class_id):
			return true
	return false


## Besitzer: Ist das eigene, vom Host zugesagte Gespräch eines mit einem
## Lehrer der eigenen Klasse?
static func local_is_at_trainer(player: PlayerCharacter) -> bool:
	var interaction := player.get_interaction() if player != null else null
	return interaction != null and is_trainer_for(interaction.get_npc(), player.class_id)


## Warum player die Spezialisierung gerade nicht wählen bzw. wechseln darf
## (leer = Regel erfüllt oder abgeschaltet). Auf dem Host zählt das beim Host
## bekannte Gespräch, beim Besitzer das eigene.
static func spec_block_reason(player: PlayerCharacter, on_host: bool) -> String:
	if player == null or not spec_only_at_trainer(player.class_id):
		return ""
	var at_trainer := host_is_at_trainer(player) if on_host else local_is_at_trainer(player)
	return "" if at_trainer else MSG_ONLY_AT_TRAINER


## Fähigkeiten, die player noch lernen wird: Klassenfähigkeiten, die noch
## nicht erlernt sind (PlayerAbilities.is_learned, sonst Stufe), ohne Talent-
## und Testfähigkeiten, nach benötigter Stufe und Name sortiert.
static func upcoming_abilities(player: Unit) -> Array[AbilityData]:
	var result: Array[AbilityData] = []
	var class_data := player.get_class_data() if player != null else null
	if class_data == null:
		return result
	var character := player as PlayerCharacter
	var abilities := character.get_abilities() if character != null else null
	var talents := character.get_talents() if character != null else null
	var level := player.get_level()
	for ability in class_data.abilities:
		if ability == null or ability.dev_only or result.has(ability):
			continue
		if talents != null and talents.is_talent_ability(ability):
			continue
		var learned := abilities.is_learned(ability) if abilities != null else level >= ability.required_level
		if not learned:
			result.append(ability)
	result.sort_custom(func(a: AbilityData, b: AbilityData) -> bool:
		if a.required_level != b.required_level:
			return a.required_level < b.required_level
		return a.display_name < b.display_name)
	return result
