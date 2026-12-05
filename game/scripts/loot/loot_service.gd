class_name LootService
extends Node
## Beute getöteter Gegner (Ticket #38). Kindknoten „Loot“ der Welt (GameWorld
## legt ihn an, wie ExperienceService). Entscheidet ausschließlich auf dem
## Host; Clients bekommen nur ihre eigene Beute über PlayerLoot.
##
## Tod eines Gegners (GameWorld.unit_died): Berechtigt sind dieselben Spieler
## wie bei der Erfahrung (ExperienceService.get_eligible: Töter ist eine
## Spielfigur, lebende Mitglieder seiner Gruppe im Umkreis
## gruppe_erfahrung_radius; bis #74/#104 ist die Gruppe die ganze Sitzung).
## Für jeden wird getrennt gewürfelt (LootRules.roll_for, mit seiner Klasse
## und seinen Quests: Questbeute nur bei aktiver Quest und unerfülltem
## Sammelziel, Bestand laut Meldung des Besitzers, PlayerQuests, #103).
## Die Beute liegt je Leiche und Peer in einem CorpseLoot (Schlüssel: Pfad der
## Leiche). Jeder Berechtigte mit Beute erfährt nur von seiner eigenen
## (PlayerLoot.host_send_state); wer nach dem Tod beitritt, hat nichts.
##
## Plündern (host_take_all, Wunsch über PlayerLoot): geprüft werden Peer
## berechtigt und mit Beute, Leiche existiert und ist tot, der Plündernde lebt
## und steht höchstens pluender_reichweite + reichweite_toleranz entfernt,
## keine Gewährung ausstehend. Dann geht das Geld sofort an ihn (der Host
## streicht es), die Gegenstände als „ausstehend“; die Antwort des Besitzers
## (host_grant_result) streicht nur die angenommenen Einträge.
##
## Leichenzeit (UnitCombat, leiche_dauer): Haben alle Berechtigten ihre Beute
## vollständig genommen (oder die Sitzung verlassen), verkürzt sich die
## Restzeit auf höchstens leiche_dauer_nach_beute. Leichen ohne Beute bleiben
## leiche_dauer liegen. Verschwindet die Leiche, ist der Rest verloren.

## Host: Für einen Peer wurde Beute gewürfelt (z. B. Tests, Entwickler-Panel).
signal loot_rolled(corpse: Unit, peer: int, money: int, items: Array)

const NODE_NAME := "Loot"
const GROUP := &"loot_service"

var _world: Node = null
var _rng := RandomNumberGenerator.new()
## Pfad der Leiche → CorpseLoot (nur Host).
var _corpses: Dictionary = {}


func _init() -> void:
	name = NODE_NAME
	add_to_group(GROUP)
	_rng.randomize()


## Der Dienst der laufenden Welt oder null.
static func get_instance(tree: SceneTree) -> LootService:
	return tree.get_first_node_in_group(GROUP) as LootService if tree != null else null


func setup(world: Node) -> void:
	_world = world
	if world.has_signal(&"unit_died"):
		world.unit_died.connect(_on_unit_died)
	Network.player_left_world.connect(_on_player_left_world)


## Fester Zufall (Tests).
func set_seed(value: int) -> void:
	_rng.seed = value


func _on_unit_died(unit: Unit, killer: Unit) -> void:
	if Network.is_host():
		host_roll_corpse(unit, killer)


## Berechtigte für den Tod von victim: dieselben wie bei der Erfahrung.
func get_eligible(victim: Unit, killer: Unit) -> Array[PlayerCharacter]:
	var service := ExperienceService.get_instance(get_tree()) if is_inside_tree() else null
	if service == null and _world != null and _world.has_method(&"get_experience_service"):
		service = _world.get_experience_service()
	if service == null:
		var none: Array[PlayerCharacter] = []
		return none
	return service.get_eligible(victim, killer)


## Host: Beute für den Tod von victim würfeln. Gibt den Zustand der Leiche
## zurück (null = keine Beute, z. B. kein Gegner oder kein Spieler als Töter).
func host_roll_corpse(victim: Unit, killer: Unit) -> CorpseLoot:
	var enemy := victim as Enemy
	if not Network.is_host() or enemy == null or not enemy.is_inside_tree():
		return null
	var loot := CorpseLoot.new()
	for player in get_eligible(victim, killer):
		var quests := player.get_quests()
		var quest_context := quests.host_loot_context() if quests != null else {}
		var rolled := LootRules.roll_for(enemy.enemy_id, enemy.level, enemy.zone_id, player.class_id, _rng,
				quest_context, enemy.spawn_group_id)
		var items: Array[Dictionary] = []
		items.assign(rolled["items"])
		loot.set_loot(player.peer_id, int(rolled["money"]), items)
		loot_rolled.emit(enemy, player.peer_id, int(rolled["money"]), items)
	if loot.is_empty():
		return null
	var path := enemy.get_path()
	_corpses[path] = loot
	if not enemy.tree_exiting.is_connected(_on_corpse_exiting):
		enemy.tree_exiting.connect(_on_corpse_exiting.bind(path), CONNECT_ONE_SHOT)
	for peer in loot.get_peers():
		_send_state(peer, path, true)
	return loot


## Host: Beute der Leiche oder null.
func get_corpse_loot(corpse_path: NodePath) -> CorpseLoot:
	return _corpses.get(corpse_path) as CorpseLoot


## Host: Wunsch „alles nehmen“ von player. Gibt "" zurück, wenn gewährt wurde,
## sonst den Grund (nur für Tests und Log; der Client sieht keine Meldung).
func host_take_all(player: PlayerCharacter, corpse_path: NodePath) -> String:
	if not Network.is_host() or player == null:
		return "kein Host"
	var loot := get_corpse_loot(corpse_path)
	var corpse := Unit.from_path(get_tree(), corpse_path)
	if loot == null or corpse == null or not corpse.is_dead():
		return "keine Leiche mit Beute"
	var peer := player.peer_id
	if not loot.has_loot_for(peer):
		return "keine Beute für diesen Spieler"
	if player.is_dead():
		return "Plündernder ist tot"
	var reach := PlayerLoot.loot_range() + Data.konstante(&"reichweite_toleranz", 1.0)
	if player.distance_to_unit(corpse) > reach:
		return "zu weit entfernt"
	if loot.is_pending(peer):
		return "Gewährung steht noch aus"
	var money := loot.take_money(peer)
	var items := loot.get_items(peer)
	loot.set_pending(peer, true)
	var player_loot := _player_loot(peer)
	if player_loot == null:
		loot.set_pending(peer, false)
		return "Spielfigur fehlt"
	player_loot.host_send_grant(corpse_path, money, items)
	return ""


## Host: Antwort des Besitzers (Eintrag-uid → PlayerLoot.Result).
func host_grant_result(player: PlayerCharacter, corpse_path: NodePath, results: Dictionary) -> void:
	if not Network.is_host() or player == null:
		return
	var loot := get_corpse_loot(corpse_path)
	if loot == null or not loot.is_pending(player.peer_id):
		return
	var peer := player.peer_id
	loot.set_pending(peer, false)
	for uid: Variant in results:
		if int(results[uid]) == PlayerLoot.Result.OK:
			loot.remove_item(peer, int(uid))
	if loot.is_empty_for(peer):
		_send_state(peer, corpse_path, false)
	_check_corpse(corpse_path)


## Alle Beute genommen: Leiche verschwindet bald (leiche_dauer_nach_beute).
func _check_corpse(corpse_path: NodePath) -> void:
	var loot := get_corpse_loot(corpse_path)
	if loot == null or not loot.is_empty():
		return
	var corpse := Unit.from_path(get_tree(), corpse_path)
	if corpse != null and corpse.get_combat() != null:
		corpse.get_combat().shorten_corpse_time(Data.konstante(&"leiche_dauer_nach_beute", 30.0))


func _on_corpse_exiting(corpse_path: NodePath) -> void:
	_corpses.erase(corpse_path)


## Verlässt ein Berechtigter die Sitzung, verfällt seine Beute.
func _on_player_left_world(peer_id: int, _display_name := "") -> void:
	if not Network.is_host():
		return
	for path: NodePath in _corpses.keys():
		var loot: CorpseLoot = _corpses[path]
		if loot.has_loot_for(peer_id) or loot.is_pending(peer_id):
			loot.drop_peer(peer_id)
			_check_corpse(path)


func _send_state(peer: int, corpse_path: NodePath, has_loot: bool) -> void:
	var player_loot := _player_loot(peer)
	if player_loot != null:
		player_loot.host_send_state(corpse_path, has_loot)


func _player_loot(peer: int) -> PlayerLoot:
	var player: PlayerCharacter = null
	if _world != null and _world.has_method(&"get_player"):
		player = _world.get_player(peer)
	if player == null and _world != null and _world.has_method(&"get_all_players"):
		for candidate: PlayerCharacter in _world.get_all_players():
			if candidate.peer_id == peer:
				player = candidate
	return player.get_loot() if player != null else null
