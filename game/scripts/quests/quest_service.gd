class_name QuestService
extends Node
## Kill-Fortschritt der Quests (Ticket #102). Kindknoten „Quests“ der Welt
## (GameWorld legt ihn an, wie „Experience“ und „Loot“). Läuft nur auf dem
## Host: Er hört auf GameWorld.unit_died und zählt den Kill bei allen
## Berechtigten, deren aktive Quests ein passendes Ziel haben
## (PlayerQuests.host_add_kill).
##
## Berechtigt sind dieselben Spieler wie bei Beute und Erfahrung
## (ExperienceService.get_eligible: der Töter ist eine Spielfigur, dazu seine
## lebenden Gruppenmitglieder im Umkreis gruppe_erfahrung_radius). Es zählen
## nur Gegner (Enemy) mit ihrer ID und Familie, unabhängig vom
## Stufenunterschied (auch graue Gegner). Die Gruppe ist seit #104 die
## Sitzung (Party); Markieren (#74) würde nur ExperienceService.get_eligible
## ändern.

const NODE_NAME := "Quests"
const GROUP := &"quest_service"

## Welt (GameWorld; als Node, damit keine zyklische Abhängigkeit entsteht).
var _world: Node = null


func _init() -> void:
	name = NODE_NAME
	add_to_group(GROUP)


## Der Dienst der laufenden Welt oder null.
static func get_instance(tree: SceneTree) -> QuestService:
	return tree.get_first_node_in_group(GROUP) as QuestService if tree != null else null


func setup(world: Node) -> void:
	_world = world
	if world.has_signal(&"unit_died"):
		world.unit_died.connect(_on_unit_died)


func _on_unit_died(unit: Unit, killer: Unit) -> void:
	if Network.is_host():
		host_count_kill(unit, killer)


## Berechtigte für den Tod von victim: dieselben wie bei der Erfahrung.
func get_eligible(victim: Unit, killer: Unit) -> Array[PlayerCharacter]:
	var service := ExperienceService.get_instance(get_tree()) if is_inside_tree() else null
	if service == null and _world != null and _world.has_method(&"get_experience_service"):
		service = _world.get_experience_service()
	if service == null:
		var none: Array[PlayerCharacter] = []
		return none
	return service.get_eligible(victim, killer)


## Host: Kill von victim für alle Berechtigten zählen. Gibt die Spielfiguren
## zurück, bei denen sich etwas geändert hat.
func host_count_kill(victim: Unit, killer: Unit) -> Array[PlayerCharacter]:
	var changed: Array[PlayerCharacter] = []
	var enemy := victim as Enemy
	if not Network.is_host() or enemy == null:
		return changed
	for player in get_eligible(enemy, killer):
		var quests := player.get_quests()
		if quests != null and quests.host_add_kill(enemy.enemy_id, enemy.get_family()):
			changed.append(player)
	return changed
