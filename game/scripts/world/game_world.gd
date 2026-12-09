class_name GameWorld
extends Node3D
## Hauptszene der Startwelt (Ticket #15, ersetzt die Testszene aus #6/#16).
## Bindet je Gebiet eine Unterszene ein (scenes/world/zones/), dazu Gelände,
## Wege, Berge, Navigation, Spielfiguren und das Interface.
##
## Aufbau:
## - Navigation (NavigationRegion3D): alles Begehbare und alle Hindernisse
##   liegen darunter (Gelände, Wege, Gebiete, Ränder); daraus wird beim Start
##   das NavMesh für die Gegner-KI gebacken (nur auf dem Host).
## - Players: Spielfiguren, Knotenname = Peer-ID. Der PlayerSpawner
##   (MultiplayerSpawner, #30) überträgt Figuren, die der Host hier anlegt,
##   an alle Mitspieler. Neue Figuren erscheinen am Startpunkt.
## - ZoneTracker: aktuelles Gebiet jeder Figur; für die eigene Figur zeigt das
##   HUD den Gebietsnamen.
## - MapRenderer: Kartenbild von oben für das Kartenfenster (M).
## - Units: Einheiten außer Spielern (#31), z. B. Übungspuppen. Der Host
##   erzeugt sie an den Aufstellpunkten (UnitSpawnPoint) der Gebiete, der
##   UnitSpawner (MultiplayerSpawner) überträgt sie an alle.
## - Hud: Interface (#17) mit Spieler- und Zielrahmen, Namensplaketten (#31)
##   und Entwickler-Panel (F10, nur Debug).
##   Inhalt des Charakterfensters (C) ist CharacterPanel (#19) mit der eigenen
##   Figur; das Entwickler-Panel hat dafür den Abschnitt „Werte“.
##   Inhalt des Zauberbuchs (P) ist SpellbookPanel (#21). Die Belegung der
##   Aktionsleisten (ActionBarLayout) gehört dem eigenen Charakter und wird
##   mit ihm gespeichert (CharacterData.action_bars); das Entwickler-Panel
##   hat dafür den Abschnitt „Fähigkeiten“.
## - Abschnitt „Einheiten“ im Entwickler-Panel (#31): Leben, Stufe und Rang des
##   aktuellen Ziels ändern. Wünsche eines Clients gehen per RPC an den Host
##   (_rpc_unit_dev_action), der seit #32 wie bei echtem Schaden
##   Combat.deal_damage bzw. Combat.heal nutzt.
## - Effects/EffectSpawner (#32): Flächen und Projektile, erzeugt vom Host.
## - Fähigkeiten wirken (#33): Fehlermeldungen oben in der Mitte; im
##   Entwickler-Panel „Testfähigkeiten erlernen“, „Abklingzeiten
##   zurücksetzen“ und „Ziel zaubert“ (die Waffenschalter ersetzt seit #29 die
##   Ausrüstung).
## - Abschnitt „Auren“ im Entwickler-Panel (#32): CombatDevSection (Kindknoten
##   „CombatDev“). Den Schalter „Im Kampf“ aus #19/#31 gibt es nicht mehr;
##   den Kampfzustand bestimmt UnitCombat.
##
## - Spezialisierung und Talente (#20): Inhalt des Talentfensters (N) ist
##   TalentPanel mit der eigenen Figur; Rückfragen über Hud.ask, Ablehnungen
##   des Hosts oben in der Mitte. Erreicht die eigene Figur Stufe 10 ohne
##   Spezialisierung, erscheint ein Hinweis (seit #27 als Zeile der
##   Aufstiegsmeldung, Klick öffnet die Talente); solange keine
##   gewählt ist, trägt der Menüleisten-Button einen Hinweis-Punkt. Fähigkeiten
##   aus Talenten verschwinden beim Zurücksetzen von den Leisten. Abschnitt
##   „Talente“ im Entwickler-Panel (TalentDevSection).
##
## - Inventar (#18): Das Inventar (Inventory) gehört dem eigenen Charakter und
##   wird aus CharacterData geladen, sobald die eigene Figur da ist. Jede
##   Änderung schreibt InventorySaver in den Charakter und speichert ihn
##   (höchstens einmal pro Frame). Inhalt des Taschenfensters (B) ist
##   InventoryPanel; Taschenleiste und Rucksack-Symbol verbindet
##   Hud.setup_inventory. Abschnitt „Inventar“ im Entwickler-Panel
##   (InventoryDevSection). Noch keine Synchronisierung: Das Inventar liegt
##   nur beim Spieler; Beute vergibt später der Host über Inventory.add_item
##   (meldet ADDED oder FULL).
##
## - Ausrüstung (#29): Die Figur hat den Kindknoten „Equipment“
##   (PlayerEquipment). Für die eigene Figur verbindet _setup_equipment ihn
##   mit dem Inventar (Gegenstände wandern erst nach der Bestätigung des Hosts
##   zwischen Tasche und Platz), dem Taschenfenster (Rechtsklick, Schleier,
##   Vergleich) und dem Charakterfenster; Ablehnungen erscheinen oben in der
##   Mitte, Hinweise (verworfene Ausrüstung) im Log. Gespeichert wird der
##   bestätigte Stand in CharacterData.equipment. Die Waffenschalter im
##   Entwickler-Panel („Werte“) gibt es für Spielerfiguren nicht mehr; Waffen
##   kommen aus der Ausrüstung (Abschnitt „Inventar“: Testausrüstung).
##
## - Tod und Wiederbelebung (#35): Kindknoten „Revival“ (RevivalService) für
##   Wiedereinstieg, Aufhelfen und gemeinsame Rückkehr; Wiedereinstiegspunkte
##   aus #15 (get_respawn_transform). unit_died meldet auf dem Host jeden Tod
##   einer Einheit (Ereignis für spätere Systeme: Erfahrung, Beute, Respawn).
##
## - Stufen und Erfahrung (#27): Kindknoten „Experience“ (ExperienceService)
##   verteilt auf dem Host die Erfahrung für Kills (unit_died). Für die eigene
##   Figur: Erfahrungsbalken, „+120 EP“ und Log, Aufstiegsmeldung mit
##   Zusammenfassung (LevelUpSummary); Aufstiege von Mitspielern im Log.
##   Abschnitt „Stufe und Erfahrung“ im Entwickler-Panel (LevelDevSection).
##
## - Beute (#38): Kindknoten „Loot“ (LootService) würfelt auf dem Host die
##   persönliche Beute je Berechtigtem (unit_died). Für die eigene Figur
##   verbindet _setup_loot PlayerLoot mit dem Inventar und den Meldungen
##   (Log bzw. oben in der Mitte). Abschnitt „Beute“ im Entwickler-Panel
##   (LootDevSection).
##
## - Gegner (#36): Kindknoten „EnemySpawns“ (EnemySpawnManager) füllt auf dem
##   Host die Spawnbereiche (EnemySpawnArea) der Gebiete, sobald das NavMesh
##   gebacken ist, und lässt tote Gegner nach ihren Regeln neu erscheinen. Die
##   Gegner (enemy.tscn) liegen unter %Units, der UnitSpawner überträgt sie.
##   Abschnitt „Gegner“ im Entwickler-Panel (EnemyDevSection).
##
## - NPCs (#28): Kindknoten „NpcSpawns“ (NpcSpawnManager) erzeugt auf dem Host
##   die freundlichen NPCs an den NpcSpawnPoints der Gebiete (npc.tscn unter
##   %Units, UnitSpawner). Für die eigene Figur verbindet Hud.setup_interaction
##   das Ansprechen (PlayerInteraction) mit dem NPC-Dialog.
## - Händler (#116): _setup_merchant verbindet PlayerMerchant der eigenen Figur
##   mit Inventar, Händlerfenster (Hud.setup_merchant) und Taschenfenster.
## - Sammelobjekte (#125): Kindknoten „Gather“ (GatherService) entscheidet auf
##   dem Host über das Sammeln an den GatherNodes der Gebiete. Für die eigene
##   Figur verbindet _setup_gather PlayerGather mit dem Inventar und den
##   Meldungen (Log „Ihr sammelt: …“ bzw. oben in der Mitte).
## - Bau-Modus (#105, nur Debug-Builds): Kindknoten „BuildMode“ (F12), nur im
##   Editor-Start und ohne Sitzung verfügbar; pausiert die Welt und fliegt mit
##   eigener Kamera. Abschnitt „Bau-Modus“ im Entwickler-Panel.
##
## Multiplayer (#30): Alle Spieler laden dieselbe Szene; Gelände, Wald und
## Berge entstehen auf jeder Instanz gleich aus denselben Daten. Die
## Verbindung baut vorher der Autoload „Network“ auf. Ist die Welt geladen,
## meldet sie das (Network.notify_world_ready); der Host erzeugt daraufhin die
## Figur des Spielers an get_start_transform(index), der Spawner überträgt
## sie. Verlässt ein Spieler die Sitzung, entfernt der Host seine Figur bei
## allen. Teleports (Entwickler-Panel) und Wiedereinstieg entscheidet der
## Host: Clients schicken einen Wunsch per RPC, der Host setzt die Figur über
## PlayerCharacter.server_teleport, damit seine Bewegungsprüfung Bescheid weiß.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const MAP_VIEW_SCENE := preload("res://scenes/ui/hud/map_view.tscn")
const DEV_PANEL_SCENE := preload("res://scenes/ui/dev/dev_panel.tscn")
const CHARACTER_PANEL_SCENE := preload("res://scenes/ui/hud/character_panel.tscn")
const SPELLBOOK_PANEL_SCENE := preload("res://scenes/ui/hud/spellbook_panel.tscn")
const TALENT_PANEL_SCENE := preload("res://scenes/ui/hud/talent_panel.tscn")
const INVENTORY_PANEL_SCENE := preload("res://scenes/ui/hud/inventory_panel.tscn")
const STAT_DEV_TOOLS: StatDevTools = preload("res://data/stats/dev_tools.tres")
const DUMMY_SCENE := preload("res://scenes/units/training_dummy.tscn")
const ENEMY_SCENE := preload("res://scenes/units/enemy.tscn")
const UNIT_DEV_TOOLS: UnitDevTools = preload("res://data/units/dev_tools.tres")
## Flächen und Projektile (#32) sowie Warnflächen (#81), erzeugt vom Host unter „Effects“.
const EFFECT_SCENES: Array[String] = [AreaEffect.AREA_SCENE, ProjectileEffect.PROJECTILE_SCENE,
		WarningArea.SCENE]

## Weitere Spieler stehen im Kreis mit diesem Abstand um den Startpunkt, in
## Metern (#30).
const START_SPACING := 1.5
const NETWORK_SETTINGS: NetworkSettings = preload("res://data/network/network_settings.tres")
## Teleportziele werden so weit über dem Boden gesetzt (Figur fällt kurz).
const TELEPORT_LIFT := 0.3
## Sekunden nach dem Backen des NavMesh, bis die Gegner erscheinen (#36).
const ENEMY_START_DELAY := 0.2

## Nur Host (#35): Eine Einheit (Spieler, Puppe, später Gegner) ist gestorben.
signal unit_died(unit: Unit, killer: Unit)

## Weltdaten (Kartengröße).
@export var world_data: WorldData

var _zones: Array[WorldZone] = []
var _local_zone: WorldZone = null
var _nav_status := "noch nicht gebacken"
var _dev_info: Label = null
var _map_view: MapView = null
var _character_panel: CharacterPanel = null
var _spellbook_panel: SpellbookPanel = null
var _talent_panel: TalentPanel = null
## Belegung der Aktionsleisten des eigenen Charakters (#21).
var _bar_layout: ActionBarLayout = null
## Entwickler-Panel, Abschnitt „Werte“ (#19): Infozeilen und Bedienelemente,
## die dem Stand der eigenen Figur folgen.
var _stat_dev_info: Label = null
var _stat_dev_toggles: Dictionary[String, CheckBox] = {}
## Entwickler-Panel, Abschnitt „Einheiten“ (#31).
var _unit_dev_info: Label = null
var _unit_dev_level_label: Label = null
var _unit_dev_level_slider: HSlider = null
var _unit_dev_dot_timer: Timer = null
## Rückkehr nach dem Tod (#35).
var _revival: RevivalService = null
## Erfahrung für Kills (#27).
var _experience_service: ExperienceService = null
## Beute getöteter Gegner (#38).
var _loot_service: LootService = null
## Sammelobjekte (#125).
var _gather_service: GatherService = null
## Kill-Fortschritt der Quests (#102).
var _quest_service: QuestService = null
## Bau-Modus des Weltenbauers (#105), nur in Debug-Builds.
var _build_mode: BuildMode = null
## Gegner der Spawnbereiche (#36).
var _enemy_spawns: EnemySpawnManager = null
## Freundliche NPCs der Gebiete (#28).
var _npc_spawns: NpcSpawnManager = null
## Inventar des eigenen Charakters (#18).
var _inventory: Inventory = null
var _inventory_saver: InventorySaver = null
var _inventory_panel: InventoryPanel = null

@onready var _players: Node3D = %Players
@onready var _navigation: NavigationRegion3D = %Navigation
@onready var _zone_tracker: ZoneTracker = %ZoneTracker
@onready var _map_renderer: MapRenderer = %MapRenderer
@onready var _hud: Hud = %GameHud
@onready var _spawner: MultiplayerSpawner = %PlayerSpawner
@onready var _units: Node3D = %Units
@onready var _unit_spawner: MultiplayerSpawner = %UnitSpawner
@onready var _effect_spawner: MultiplayerSpawner = %EffectSpawner


func _ready() -> void:
	for node in get_tree().get_nodes_in_group(WorldZone.GROUP):
		var zone := node as WorldZone
		_zones.append(zone)
		_zone_tracker.register_zone(zone)
	_zones.sort_custom(func(a: WorldZone, b: WorldZone) -> bool: return a.data.order < b.data.order)
	_zone_tracker.zone_changed.connect(_on_zone_changed)
	_spawner.add_spawnable_scene(PLAYER_SCENE.resource_path)
	_unit_spawner.add_spawnable_scene(DUMMY_SCENE.resource_path)
	_unit_spawner.add_spawnable_scene(ENEMY_SCENE.resource_path)
	_unit_spawner.add_spawnable_scene(NpcSpawnManager.NPC_SCENE.resource_path)
	for scene_path in EFFECT_SCENES:
		_effect_spawner.add_spawnable_scene(scene_path)
	_players.child_entered_tree.connect(_on_player_node_added)
	_players.child_entered_tree.connect(_on_unit_node_added)
	_units.child_entered_tree.connect(_on_unit_node_added)
	_revival = RevivalService.new()
	add_child(_revival)
	_revival.setup(self)
	# Erfahrung für Kills (#27), entscheidet der Host.
	_experience_service = ExperienceService.new()
	add_child(_experience_service)
	_experience_service.setup(self)
	# Beute getöteter Gegner (#38), entscheidet der Host.
	_loot_service = LootService.new()
	add_child(_loot_service)
	_loot_service.setup(self)
	# Sammelobjekte (#125), entscheidet der Host.
	_gather_service = GatherService.new()
	add_child(_gather_service)
	_gather_service.setup(self)
	# Kill-Fortschritt der Quests (#102), entscheidet der Host.
	_quest_service = QuestService.new()
	add_child(_quest_service)
	_quest_service.setup(self)
	# Gegner der Spawnbereiche (#36): startet auf dem Host nach dem NavMesh.
	_enemy_spawns = EnemySpawnManager.new()
	add_child(_enemy_spawns)
	_enemy_spawns.setup(_units)
	# Freundliche NPCs (#28): erzeugt der Host an den NpcSpawnPoints.
	_npc_spawns = NpcSpawnManager.new()
	add_child(_npc_spawns)
	_npc_spawns.setup(_units)
	Network.player_entered_world.connect(_on_player_entered_world)
	Network.player_left_world.connect(_on_player_left_world)
	Network.players_changed.connect(_on_players_changed)
	Data.reloaded.connect(_on_data_reloaded)
	_setup_character_window()
	_setup_spellbook_window()
	_setup_talent_window()
	_setup_bag_window()
	_setup_map()
	_start_autosave()
	if OS.is_debug_build():
		_setup_build_mode()
		_setup_dev_panel()
	_bake_navigation.call_deferred()
	if multiplayer.is_server():
		_spawn_units()
		_npc_spawns.spawn_all()
	# Host bzw. offline: eigene Figur entsteht sofort; Client: Host erzeugt sie.
	Network.notify_world_ready()


## Figur des lokalen Spielers oder null.
func get_local_player() -> PlayerCharacter:
	return get_player(multiplayer.get_unique_id())


## Figur des Spielers mit dieser Peer-ID oder null.
func get_player(peer_id: int) -> PlayerCharacter:
	return _players.get_node_or_null(NodePath(str(peer_id))) as PlayerCharacter


## Startplatz für den Spieler mit der Nummer index (0 = erster). Der erste
## steht auf dem Startpunkt, weitere im Kreis mit START_SPACING darum, damit
## sie nicht ineinander erscheinen.
func get_start_transform(index := 0) -> Transform3D:
	var point := get_tree().get_first_node_in_group(WorldSpawnPoint.START_GROUP) as Node3D
	var t := point.global_transform if point != null else Transform3D.IDENTITY
	if index > 0:
		var places := maxi(NETWORK_SETTINGS.max_players - 1, 1)
		var angle := TAU * float((index - 1) % places) / float(places)
		t.origin += (t.basis.x * cos(angle) + t.basis.z * sin(angle)) * START_SPACING
	return _on_ground(t)


## Alle Spielfiguren in der Welt (#35).
func get_all_players() -> Array[PlayerCharacter]:
	var result: Array[PlayerCharacter] = []
	for node in _players.get_children():
		var player := node as PlayerCharacter
		if player != null and player.is_inside_tree() and not player.is_queued_for_deletion():
			result.append(player)
	return result


## Rückkehr nach dem Tod (#35).
func get_revival() -> RevivalService:
	return _revival


## Erfahrung für Kills (#27).
func get_experience_service() -> ExperienceService:
	return _experience_service


## Beute getöteter Gegner (#38).
func get_loot_service() -> LootService:
	return _loot_service


## Sammelobjekte (#125).
func get_gather_service() -> GatherService:
	return _gather_service


## Ort für die Rückkehr am nächsten Wiedereinstiegspunkt (#35); ohne Punkte
## der Startpunkt.
func get_respawn_transform(world_position: Vector3) -> Transform3D:
	var point := get_nearest_respawn(world_position)
	return _on_ground(point.global_transform) if point != null else get_start_transform(0)


## Alle Wiedereinstiegspunkte.
func get_respawn_points() -> Array[WorldSpawnPoint]:
	var result: Array[WorldSpawnPoint] = []
	for node in get_tree().get_nodes_in_group(WorldSpawnPoint.RESPAWN_GROUP):
		result.append(node as WorldSpawnPoint)
	return result


## Nächster Wiedereinstiegspunkt zu einer Position oder null.
func get_nearest_respawn(world_position: Vector3) -> WorldSpawnPoint:
	var best: WorldSpawnPoint = null
	for point in get_respawn_points():
		if best == null or point.global_position.distance_squared_to(world_position) \
				< best.global_position.distance_squared_to(world_position):
			best = point
	return best


## Setzt eine Figur an den nächsten Wiedereinstiegspunkt (nach dem Tod, M3).
## Entscheidet der Host; auf einem Client wird der Wunsch an ihn geschickt
## (nur für die eigene Figur).
func respawn_player(player: PlayerCharacter) -> void:
	if not Network.is_host():
		if player == get_local_player():
			_rpc_request_respawn.rpc_id(1)
		return
	var point := get_nearest_respawn(player.global_position)
	if point != null:
		player.server_teleport(_on_ground(point.global_transform))


## Teleportiert die eigene Figur (Entwickler-Panel). Auf einem Client
## entscheidet der Host (Wunsch per RPC), damit seine Bewegungsprüfung den
## Teleport erwartet; die neue Position überträgt der Synchronizer.
func teleport_local_player(target: Transform3D) -> void:
	if not Network.is_host():
		_rpc_request_teleport.rpc_id(1, target)
		return
	var player := get_local_player()
	if player != null:
		player.server_teleport(_on_ground(target))


## Wunsch eines Clients: eigene Figur teleportieren (Entwickler-Panel, nur
## wenn der Host ein Debug-Build ist).
@rpc("any_peer", "call_remote", "reliable")
func _rpc_request_teleport(target: Transform3D) -> void:
	if not Network.is_host() or not OS.is_debug_build():
		return
	var player := get_player(multiplayer.get_remote_sender_id())
	if player != null:
		player.server_teleport(_on_ground(target))


## Wunsch eines Clients: eigene Figur zum nächsten Wiedereinstiegspunkt.
@rpc("any_peer", "call_remote", "reliable")
func _rpc_request_respawn() -> void:
	if not Network.is_host():
		return
	var player := get_player(multiplayer.get_remote_sender_id())
	if player != null:
		respawn_player(player)


## Aktuelles Gebiet der eigenen Figur oder null.
func get_local_zone() -> WorldZone:
	return _local_zone


## Setzt t auf die Geländehöhe (nie darunter), etwas angehoben.
func _on_ground(t: Transform3D) -> Transform3D:
	var terrain := WorldTerrain.find_in(get_tree())
	if terrain != null:
		t.origin.y = maxf(t.origin.y, terrain.get_surface_height(t.origin.x, t.origin.z))
	t.origin.y += TELEPORT_LIFT
	return t


# --- Spieler (Netzwerk, #30) -------------------------------------------------

func _on_player_entered_world(peer_id: int) -> void:
	if Network.is_host():
		_spawn_player(peer_id)
	var info := Network.get_player(peer_id)
	if peer_id != multiplayer.get_unique_id() and info != null:
		_hud.add_log_message(join_message(info.display_name))


func _on_player_left_world(peer_id: int, display_name: String) -> void:
	if Network.is_host():
		var player := get_player(peer_id)
		if player != null:
			# Der Spawner entfernt die Figur auch bei allen Mitspielern.
			player.queue_free()
	if peer_id != multiplayer.get_unique_id():
		_hud.add_log_message(leave_message(display_name))


## Log-Meldung beim Beitreten (#104: die Sitzung ist die Gruppe).
static func join_message(display_name: String) -> String:
	return "%s ist der Gruppe beigetreten." % display_name


## Log-Meldung beim Verlassen (#104).
static func leave_message(display_name: String) -> String:
	return "%s hat die Gruppe verlassen." % display_name


## Nur auf dem Host: Figur für einen Spieler anlegen. Der PlayerSpawner
## überträgt sie an alle, die die Welt geladen haben.
func _spawn_player(peer_id: int) -> void:
	var info := Network.get_player(peer_id)
	if info == null or get_player(peer_id) != null:
		return
	var player: PlayerCharacter = PLAYER_SCENE.instantiate()
	player.name = str(peer_id)  # bestimmt peer_id und Authority der Figur
	player.setup_from_info(info)
	player.transform = _free_start_transform()
	_players.add_child(player, true)


## Erster Startplatz, auf dem gerade niemand steht (sonst der erste).
func _free_start_transform() -> Transform3D:
	for index in NETWORK_SETTINGS.max_players:
		var t := get_start_transform(index)
		var taken := false
		for other in _players.get_children():
			var p := (other as Node3D).global_position
			if Vector2(p.x - t.origin.x, p.z - t.origin.z).length() < START_SPACING * 0.5:
				taken = true
				break
		if not taken:
			return t
	return get_start_transform(0)


func _on_players_changed() -> void:
	for node in _players.get_children():
		var player := node as PlayerCharacter
		if player == null or player.is_queued_for_deletion():
			continue
		# Neue Mitspieler in der Welt bekommen die Figuren jetzt zugeschickt.
		player.refresh_visibility()
		if Network.is_host():
			var info := Network.get_player(player.peer_id)
			if info != null:
				player.setup_from_info(info)
	# Ebenso die Einheiten (Übungspuppen).
	for node in _units.get_children():
		if node.has_method(&"refresh_visibility") and not node.is_queued_for_deletion():
			node.refresh_visibility()


## Eine Figur ist unter Players aufgetaucht (selbst erzeugt oder vom Spawner).
func _on_player_node_added(node: Node) -> void:
	var player := node as PlayerCharacter
	if player != null:
		player.ready.connect(_on_player_ready.bind(player), CONNECT_ONE_SHOT)


## Host (#35): Tod jeder Einheit als unit_died weitermelden.
func _on_unit_node_added(node: Node) -> void:
	var unit := node as Unit
	if unit != null and not unit.died.is_connected(_on_unit_died):
		unit.died.connect(_on_unit_died.bind(unit))


func _on_unit_died(killer: Unit, unit: Unit) -> void:
	unit_died.emit(unit, killer)


func _on_player_ready(player: PlayerCharacter) -> void:
	if player.is_local():
		if _character_panel != null:
			_character_panel.setup(player)
		# Fenster „Ihr seid gestorben“ (#35).
		_hud.setup_death_window(player, _revival)
		_connect_stat_dev(player)
		_setup_abilities(player)
		_setup_talents(player)
		_setup_experience(player)
		_setup_inventory()
		_setup_equipment(player)
		_setup_loot(player)
		_setup_gather(player)
		_setup_merchant(player)
		_setup_quests(player)
		# Spieler- und Zielrahmen, Namensplaketten, Esc hebt das Ziel auf (#31).
		_hud.setup_local_player(player)
		# NPCs ansprechen (#28): Dialog und Meldungen im HUD.
		if player.get_interaction() != null:
			_hud.setup_interaction(player.get_interaction(), player)
		_connect_unit_dev(player)
	elif player.get_experience() != null:
		# Aufstieg eines Mitspielers (#27) im Log; den Effekt spielt die Figur selbst.
		player.get_experience().leveled_up.connect(func(_previous: int, level: int) -> void:
			_hud.add_log_message("%s hat Stufe %d erreicht." % [player.display_name, level]))
	if _map_view == null:
		return
	if player.is_local():
		_map_view.set_tracked_node(player)
	else:
		var class_data := player.get_class_data()
		_map_view.add_mate_marker(player, player.display_name,
				class_data.color if class_data != null else Color.WHITE)


## Speichert den eigenen Charakter regelmäßig (NetworkSettings).
func _start_autosave() -> void:
	var timer := Timer.new()
	timer.name = "AutosaveTimer"
	timer.wait_time = NETWORK_SETTINGS.autosave_interval_s
	timer.autostart = true
	timer.timeout.connect(Network.save_local_character)
	add_child(timer)


func _on_zone_changed(body: Node3D, zone: WorldZone) -> void:
	if body != get_local_player():
		return
	_local_zone = zone
	_hud.show_zone_banner(zone.get_display_name(), zone.data.get_level_text())
	var map_window := _hud.get_hud_window(&"map")
	if map_window != null:
		map_window.title = "Karte – %s" % zone.get_display_name()


# --- Charakterfenster (#19) ---------------------------------------------------

func _setup_character_window() -> void:
	var window := _hud.get_hud_window(&"character")
	if window == null:
		return
	_character_panel = CHARACTER_PANEL_SCENE.instantiate()
	window.set_content(_character_panel)


# --- Zauberbuch und Aktionsleisten (#21) -------------------------------------

func _setup_spellbook_window() -> void:
	var window := _hud.get_hud_window(&"spellbook")
	if window == null:
		return
	_spellbook_panel = SPELLBOOK_PANEL_SCENE.instantiate()
	window.set_content(_spellbook_panel)


## Eigene Figur ist da: Belegung laden (oder beim ersten Mal die
## Standardbelegung mit der gespeicherten Stufe anlegen), Leisten und
## Zauberbuch verbinden.
func _setup_abilities(player: PlayerCharacter) -> void:
	var abilities := player.get_abilities()
	var c := Network.get_local_character()
	_bar_layout = ActionBarLayout.new()
	if c != null and not c.action_bars.is_empty():
		var saved := 0
		for row: PackedStringArray in c.action_bars:
			for key in row:
				if key != "":
					saved += 1
		_bar_layout.load_save(c.action_bars)
		var removed := abilities.clean_bar_layout(_bar_layout)
		if not removed.is_empty():
			push_warning("Aktionsleisten: %s gehören nicht (mehr) zur Figur und wurden entfernt." % ", ".join(removed))
		# Alte Fähigkeits-IDs (#22): Fehlt danach etwas, kommen erlernte
		# Fähigkeiten, die auf keiner Leiste liegen, in freie Slots.
		if _count_filled_slots() < saved:
			for ability in abilities.get_default_bar_abilities(c.level):
				if not _bar_layout.has_ability(ability.id):
					_bar_layout.place_ability(ability.id)
	else:
		_bar_layout.reset(abilities.get_default_bar_abilities(c.level if c != null else 1))
	_bar_layout.changed.connect(_save_bar_layout)
	_save_bar_layout()
	_hud.setup_abilities(_bar_layout, abilities)
	if _spellbook_panel != null:
		_spellbook_panel.setup(abilities)
	abilities.abilities_learned.connect(_on_abilities_learned.bind(abilities))
	# Talente (#20): weggefallene Talent-Fähigkeiten von den Leisten nehmen.
	abilities.abilities_unlearned.connect(_on_abilities_unlearned)
	# Fehlermeldungen oben in der Mitte (#33).
	abilities.ability_failed.connect(func(_ability: AbilityData, reason: String) -> void:
		_hud.show_error(reason))


func _count_filled_slots() -> int:
	var count := 0
	for bar in ActionBarLayout.BAR_COUNT:
		for index in ActionBarLayout.SLOT_COUNT:
			if _bar_layout.get_content(bar, index) != null:
				count += 1
	return count


## Belegung in den Charakter schreiben und speichern (Testcharaktere nie).
func _save_bar_layout() -> void:
	var c := Network.get_local_character()
	if c == null or _bar_layout == null:
		return
	c.action_bars = _bar_layout.to_save()
	Network.save_local_character()


## Neu erlernte, aktive Fähigkeiten in den ersten freien Slot (Leiste 1,
## sonst Leiste 2), sofern sie nicht schon auf einer Leiste liegen.
func _on_abilities_learned(learned: Array[AbilityData], abilities: PlayerAbilities) -> void:
	if _bar_layout == null:
		return
	for ability in learned:
		if not abilities.can_place(ability) or _bar_layout.has_ability(ability.id):
			continue
		_bar_layout.place_ability(ability.id)
		_hud.add_log_message("Neue Fähigkeit erlernt: %s" % ability.display_name)


func _on_abilities_unlearned(removed: Array[AbilityData]) -> void:
	if _bar_layout == null:
		return
	for ability in removed:
		if _bar_layout.remove_ability(ability.id) > 0:
			_hud.add_log_message("Fähigkeit entfernt: %s" % ability.display_name)


# --- Talente (#20) -----------------------------------------------------------

func _setup_talent_window() -> void:
	var window := _hud.get_hud_window(&"talents")
	if window == null:
		return
	_talent_panel = TALENT_PANEL_SCENE.instantiate()
	window.set_content(_talent_panel)
	_talent_panel.confirm_handler = _hud.ask
	_talent_panel.error.connect(_hud.show_error)


## Eigene Figur ist da: Talentfenster, Fehlermeldungen des Hosts, Hinweis bei
## Stufe 10 und Hinweis-Punkt an der Menüleiste; der Klassenlehrer (#117)
## öffnet das Talentfenster (PlayerTalents.window_requested).
func _setup_talents(player: PlayerCharacter) -> void:
	var talents := player.get_talents()
	if talents == null:
		return
	if _talent_panel != null:
		_talent_panel.setup(player)
	talents.request_failed.connect(_hud.show_error)
	# Klassenlehrer (#117): „Spezialisierung wählen“ öffnet das Talentfenster.
	talents.window_requested.connect(_hud.open_window.bind(&"talents"))
	talents.talents_changed.connect(_update_talent_hint.bind(talents))
	talents.talents_changed.connect(_refresh_npc_dialog)
	player.get_stats().level_changed.connect(_on_local_level_changed.bind(talents))
	_update_talent_hint(talents)


## Hinweis-Punkt: Stufe reicht, aber noch keine Spezialisierung gewählt.
func _update_talent_hint(talents: PlayerTalents) -> void:
	_hud.set_window_hint(&"talents", talents.has_spec_level() and not talents.has_spec(),
			"Spezialisierung wählbar")


## Stufe geändert: Hinweis-Punkt aktualisieren. Den Hinweis „Du kannst jetzt
## eine Spezialisierung wählen.“ zeigt seit #27 die Aufstiegsmeldung
## (LevelUpBanner, Klick öffnet das Talentfenster) statt einer Rückfrage, damit
## beide sich nicht überdecken.
func _on_local_level_changed(_level: int, _previous: int, talents: PlayerTalents) -> void:
	_update_talent_hint(talents)
	_refresh_npc_dialog()


## Offenen NPC-Dialog neu aufbauen (Klassenlehrer, #117: „Spezialisierung
## wählen“ wird nach der Wahl zu „wechseln“, die kommenden Fähigkeiten folgen
## der Stufe).
func _refresh_npc_dialog() -> void:
	if _hud != null and _hud.is_window_open(Hud.NPC_DIALOG_WINDOW):
		_hud.get_npc_dialog().refresh()


# --- Stufen und Erfahrung (#27) ----------------------------------------------

## Eigene Figur ist da: Erfahrungsbalken, „+120 EP“ und Log bei Erfahrung,
## Aufstiegsmeldung mit Zusammenfassung.
func _setup_experience(player: PlayerCharacter) -> void:
	var experience := player.get_experience()
	if experience == null:
		return
	_hud.setup_experience(experience)
	experience.experience_gained.connect(_on_local_experience_gained.bind(player))
	experience.leveled_up.connect(_on_local_leveled_up.bind(player))


func _on_local_experience_gained(amount: int, source: StringName, source_name: String,
		player: PlayerCharacter) -> void:
	var amount_text := StatFormat.grouped(amount)
	_hud.show_floating_text(player, "+%s EP" % amount_text, &"CombatTextExperience")
	var origin := ""
	match source:
		PlayerExperience.SOURCE_QUEST:
			origin = " (Quest: %s)" % source_name if source_name != "" else " (Quest)"
		_:
			origin = " (%s)" % source_name if source_name != "" else ""
	_hud.add_log_message("Du erhältst %s Erfahrung%s." % [amount_text, origin])


func _on_local_leveled_up(previous: int, level: int, player: PlayerCharacter) -> void:
	var abilities := player.get_abilities()
	var all: Array[AbilityData] = abilities.get_all_abilities() if abilities != null else []
	var talent_abilities: Array[AbilityData] = []
	var talents := player.get_talents()
	if talents != null:
		for ability in all:
			if talents.is_talent_ability(ability):
				talent_abilities.append(ability)
	var summary := LevelUpSummary.build(player.class_id, previous, level, all, talent_abilities)
	_hud.show_level_up(summary)
	_hud.add_log_message(summary.title())
	if summary.stat_text() != "":
		_hud.add_log_message(summary.stat_text())


# --- Inventar (#18) ----------------------------------------------------------

func _setup_bag_window() -> void:
	var window := _hud.get_hud_window(&"bags")
	if window == null:
		return
	_inventory_panel = INVENTORY_PANEL_SCENE.instantiate()
	window.set_content(_inventory_panel)
	_inventory_panel.confirm_handler = _hud.ask
	_inventory_panel.dialog_parent = _hud
	_inventory_panel.error.connect(_hud.show_error)


## Eigene Figur ist da: Inventar aus dem Charakter laden und mit Fenster,
## Taschenleiste und Speichern verbinden (nur einmal je Welt).
func _setup_inventory() -> void:
	if _inventory != null:
		return
	var c := Network.get_local_character()
	_inventory = Inventory.new()
	if c != null:
		for warning in InventorySaver.load_into(_inventory, c):
			push_warning("Inventar: " + warning)
		_inventory_saver = InventorySaver.new(_inventory, c, Network.save_local_character)
	_hud.setup_inventory(_inventory)
	if _inventory_panel != null:
		_inventory_panel.setup(_inventory)


## Eigene Figur ist da (#29): Ausrüstung mit Inventar, Fenstern und Meldungen
## verbinden (nach _setup_inventory).
func _setup_equipment(player: PlayerCharacter) -> void:
	var equipment := player.get_equipment()
	if equipment == null or _inventory == null:
		return
	equipment.request_failed.connect(_hud.show_error)
	equipment.notice.connect(_hud.add_log_message)
	equipment.attach_inventory(_inventory)
	if _inventory_panel != null:
		_inventory_panel.setup_equipment(equipment)


## Eigene Figur ist da (#38): Beute kommt ins eigene Inventar, Meldungen im
## Log („Ihr erhaltet Beute: …“, Geld) bzw. oben in der Mitte (voll,
## einzigartig, zu weit).
func _setup_loot(player: PlayerCharacter) -> void:
	var loot := player.get_loot()
	if loot == null or _inventory == null:
		return
	loot.attach_inventory(_inventory)
	loot.loot_received.connect(_on_local_loot_received)
	loot.loot_failed.connect(_hud.show_error)


## Eigene Figur ist da (#125): Gesammeltes kommt ins eigene Inventar,
## Meldungen im Log („Ihr sammelt: Wiesenkraut“) bzw. oben in der Mitte (voll,
## einzigartig, zu weit).
func _setup_gather(player: PlayerCharacter) -> void:
	var gather := player.get_gather()
	if gather == null or _inventory == null:
		return
	gather.attach_inventory(_inventory)
	gather.gather_received.connect(func(items: Array) -> void:
		for line in gather_messages(items):
			_hud.add_log_message(line))
	gather.gather_failed.connect(_hud.show_error)


## Log-Zeilen für Gesammeltes (#125), z. B. „Ihr sammelt: Wiesenkraut ×2“
## (×N nur ab 2 Stück).
static func gather_messages(items: Array) -> PackedStringArray:
	var lines: PackedStringArray = []
	for item: Dictionary in items:
		var count := int(item["count"])
		lines.append("Ihr sammelt: %s%s" % [ItemInfo.display_name(StringName(item["id"])),
				" ×%d" % count if count > 1 else ""])
	return lines


## Eigene Figur ist da (#116): Handel mit dem eigenen Inventar, Händlerfenster
## und Rechtsklick-Verkauf in der Tasche verbinden.
func _setup_merchant(player: PlayerCharacter) -> void:
	var merchant := player.get_merchant()
	if merchant == null or _inventory == null:
		return
	merchant.attach_inventory(_inventory)
	_hud.setup_merchant(merchant, _inventory, player.get_equipment())
	if _inventory_panel != null:
		_inventory_panel.setup_merchant(merchant)


func _on_local_loot_received(items: Array, money: int) -> void:
	for line in loot_messages(items, money):
		_hud.add_log_message(line)


## Log-Zeilen für erhaltene Beute (#38, Klartext; Item-Links folgen mit #114).
static func loot_messages(items: Array, money: int) -> PackedStringArray:
	var lines: PackedStringArray = []
	for item: Dictionary in items:
		var count := int(item["count"])
		lines.append("Ihr erhaltet Beute: %s%s" % [ItemInfo.display_name(StringName(item["id"])),
				" ×%d" % count if count > 1 else ""])
	if money > 0:
		lines.append("Ihr erhaltet %s" % ItemInfo.money_text(money))
	return lines


# --- Quests (#102) -------------------------------------------------------------

## Eigene Figur ist da: Sammelziele und Abgabe nutzen das eigene Inventar,
## Meldungen im Log („Quest angenommen: …“, „Junge Wölfe: 3/6“, „Quest
## abgeschlossen: …“) bzw. oben in der Mitte (z. B. „Questlog ist voll.“),
## Questlog und Zielverfolgung im HUD (#121).
func _setup_quests(player: PlayerCharacter) -> void:
	var quests := player.get_quests()
	if quests == null or _inventory == null:
		return
	quests.attach_inventory(_inventory)
	quests.request_failed.connect(_hud.show_error)
	quests.quest_accepted.connect(func(quest_id: StringName) -> void:
		_hud.add_log_message("Quest angenommen: %s" % QuestRules.quest_name(quest_id)))
	quests.quest_progress.connect(func(quest_id: StringName, goal_index: int, progress: int, _needed: int) -> void:
		var goals := Data.quest_ziele(quest_id)
		if goal_index < goals.size():
			_hud.add_log_message(QuestRules.goal_text(goals[goal_index], progress)))
	quests.quest_completed.connect(func(quest_id: StringName) -> void:
		_hud.add_log_message("Quest abgeschlossen: %s" % QuestRules.quest_name(quest_id)))
	quests.quest_abandoned.connect(func(quest_id: StringName) -> void:
		_hud.add_log_message("Quest abgebrochen: %s" % QuestRules.quest_name(quest_id)))
	quests.rewards_received.connect(func(items: Array, money: int) -> void:
		for line in quest_reward_messages(items, money):
			_hud.add_log_message(line))
	_hud.setup_quests(quests, player)


## Log-Zeilen für eine Questbelohnung (#102, Klartext wie bei der Beute).
static func quest_reward_messages(items: Array, money: int) -> PackedStringArray:
	var lines: PackedStringArray = []
	for item: Dictionary in items:
		var count := int(item["count"])
		lines.append("Ihr erhaltet: %s%s" % [ItemInfo.display_name(StringName(item["id"])),
				" ×%d" % count if count > 1 else ""])
	if money > 0:
		lines.append("Ihr erhaltet %s" % ItemInfo.money_text(money))
	return lines


func get_quest_service() -> QuestService:
	return _quest_service


## Inventar des eigenen Charakters oder null (vor der eigenen Figur).
func get_local_inventory() -> Inventory:
	return _inventory


func get_inventory_saver() -> InventorySaver:
	return _inventory_saver


## Meldung des Inventars oben in der Mitte (z. B. „Inventar ist voll.“).
func show_inventory_error(message: String) -> void:
	_hud.show_error(message)


## Fehlermeldung oben in der Mitte (z. B. aus dem Entwickler-Panel).
func show_error(message: String) -> void:
	_hud.show_error(message)


## Das HUD der Welt (z. B. für Tests).
func get_hud() -> Hud:
	return _hud


## Bau-Modus (#105) oder null (Release-Build).
func get_build_mode() -> BuildMode:
	return _build_mode


## HUD samt Entwickler-Panel ein- oder ausblenden (Bau-Modus, #105).
func set_hud_visible(on: bool) -> void:
	%HudLayer.visible = on


func _exit_tree() -> void:
	# Ausstehendes Speichern nicht verlieren (Welt verlassen, Spiel beenden).
	if _inventory_saver != null:
		_inventory_saver.flush()


# --- Einheiten (#31) ---------------------------------------------------------

## Nur auf dem Host: an jedem Aufstellpunkt die Einheit erzeugen. Der
## UnitSpawner überträgt sie an alle, die die Welt geladen haben (auch an
## später Beitretende). Knotenname = Name des Aufstellpunkts, damit der Pfad
## auf allen Instanzen gleich ist.
func _spawn_units() -> void:
	for node in get_tree().get_nodes_in_group(UnitSpawnPoint.GROUP):
		var point := node as UnitSpawnPoint
		if point == null or _units.has_node(NodePath(String(point.name))):
			continue
		match point.kind:
			UnitSpawnPoint.Kind.TRAINING_DUMMY:
				if Data.uebungspuppe(point.unit_id) == null:
					push_warning("Aufstellpunkt %s: Übungspuppe „%s“ fehlt in uebungspuppen.csv." % [
							point.name, point.unit_id])
					continue
				var dummy: TrainingDummy = DUMMY_SCENE.instantiate()
				dummy.name = point.name
				dummy.dummy_id = point.unit_id
				dummy.transform = point.get_spawn_transform()
				_units.add_child(dummy, true)


# --- Karte -------------------------------------------------------------------

func _setup_map() -> void:
	var map_window := _hud.get_hud_window(&"map")
	if map_window == null:
		return
	var map_view: MapView = MAP_VIEW_SCENE.instantiate()
	_map_view = map_view
	map_window.set_content(map_view)
	var half := world_data.map_half_extent
	map_view.world_rect = Rect2(-half, -half, 2.0 * half, 2.0 * half)
	for zone in _zones:
		map_view.add_zone_label(zone.get_display_name(), zone.get_map_label_position())
	for point in get_respawn_points():
		var p := point.global_position
		map_view.add_respawn_marker(point.display_name, Vector2(p.x, p.z))
	# Die eigene Figur und Mitspieler kommen über _on_player_ready dazu.
	# Spielfiguren und Einheiten gehören nicht ins Kartenbild.
	_players.visible = false
	_units.visible = false
	var on_rendered := func(texture: Texture2D) -> void:
		_players.visible = true
		_units.visible = true
		map_view.set_map_texture(texture)
	_map_renderer.map_rendered.connect(on_rendered, CONNECT_ONE_SHOT)
	_map_renderer.render(map_view.world_rect)


# --- Navigation --------------------------------------------------------------

## Backt das NavMesh aus allem unter Navigation (Kollisionen der Ebenen „Welt“
## und „Unsichtbare Wände“). Nur der Host braucht es (Gegner-KI läuft dort);
## ohne Netzwerk ist die eigene Instanz der Host.
func _bake_navigation() -> void:
	if not multiplayer.is_server():
		_nav_status = "nicht nötig (Client)"
		return
	var start := Time.get_ticks_msec()
	_nav_status = "wird gebacken …"
	_replace_csg_collisions(_navigation)
	var on_baked := func() -> void:
		var polygons := _navigation.navigation_mesh.get_polygon_count()
		_nav_status = "%d Polygone, %d ms" % [polygons, Time.get_ticks_msec() - start]
		print("NavMesh fertig: ", _nav_status)
		# Gegner (#36) erst jetzt, damit sie auf dem NavMesh stehen. Der
		# NavigationServer übernimmt das neue Mesh im nächsten Physikschritt.
		get_tree().create_timer(ENEMY_START_DELAY).timeout.connect(_enemy_spawns.start)
	_navigation.bake_finished.connect(on_baked, CONNECT_ONE_SHOT)
	_navigation.bake_navigation_mesh(true)


## CSG-Formen (Häuser, Zäune, Parcours) bringen ihre Kollision selbst mit;
## beim Backen müsste der NavMesh-Baker dafür die Grafik-Meshes von der
## Grafikkarte zurücklesen (langsam, Warnung). Deshalb bekommt jede CSG-Form
## mit Kollision einmal einen gleichwertigen StaticBody3D aus
## bake_collision_shape(); die CSG-eigene Kollision wird abgeschaltet.
func _replace_csg_collisions(node: Node) -> void:
	for child in node.get_children():
		_replace_csg_collisions(child)
	var csg := node as CSGShape3D
	if csg == null or not csg.is_root_shape() or not csg.use_collision:
		return
	var body := StaticBody3D.new()
	body.name = "BakedCollision"
	body.collision_layer = csg.collision_layer
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = csg.bake_collision_shape()
	body.add_child(shape)
	csg.add_child(body)
	csg.use_collision = false


# --- Bau-Modus (#105) ---------------------------------------------------------

## Bau-Modus anlegen (nur Debug-Builds; ob er startet, entscheidet BuildMode:
## Editor-Start und keine Sitzung). Werkzeuge melden sich dort an: seit #131
## das Werkzeug „Auswahl“ (auswählen, verschieben, drehen).
func _setup_build_mode() -> void:
	_build_mode = BuildMode.new()
	add_child(_build_mode)
	_build_mode.setup(self)
	_build_mode.register_tool(BuildSelectTool.new())
	# Seit #106: Objekte aus dem Asset-Katalog setzen.
	_build_mode.register_tool(BuildPlaceTool.new())
	# Seit #139: Spawner anlegen (Gegner wählen, Klick setzt).
	_build_mode.register_tool(BuildSpawnTool.new())
	# Seit #146: Wegpunkte einer Patrouille auf dem ausgewählten Spawner.
	_build_mode.register_tool(BuildRouteTool.new())
	# Seit #164: NPCs aus npcs.csv setzen (Punkte unter Npcs).
	_build_mode.register_tool(BuildNpcTool.new())
	# Seit #162: Asset-Manager (Wrapper-Szene aus einer .glb anlegen).
	_build_mode.register_tool(BuildAssetTool.new())


## Abschnitt „Bau-Modus“ im Entwickler-Panel: Ein/Aus und warum gesperrt.
func _setup_build_dev_section(panel: DevPanel) -> void:
	if _build_mode == null:
		return
	var section := panel.add_section("Bau-Modus")
	panel.add_button(section, "Bau-Modus ein/aus (%s)" % InputLabels.for_action(BuildMode.TOGGLE_ACTION),
			_build_mode.toggle)
	var status := panel.add_info(section, _build_mode.get_status_text())
	var update := func() -> void: status.text = _build_mode.get_status_text()
	_build_mode.availability_changed.connect(update)
	_build_mode.active_changed.connect(func(_active: bool) -> void: update.call())


# --- Entwickler-Panel --------------------------------------------------------

func _setup_dev_panel() -> void:
	var panel: DevPanel = DEV_PANEL_SCENE.instantiate()
	%HudLayer.add_child(panel)

	var teleport := panel.add_section("Teleport")
	var points: Array[TeleportPoint] = []
	for node in get_tree().get_nodes_in_group(TeleportPoint.GROUP):
		points.append(node as TeleportPoint)
	points.sort_custom(func(a: TeleportPoint, b: TeleportPoint) -> bool: return a.order < b.order)
	for point in points:
		panel.add_button(teleport, point.display_name,
				func() -> void: teleport_local_player(point.global_transform))

	var respawn := panel.add_section("Wiedereinstieg")
	for point in get_respawn_points():
		panel.add_button(respawn, "Teleport zu Wiedereinstieg: %s" % point.display_name,
				func() -> void: teleport_local_player(point.global_transform))
	var to_nearest := func() -> void:
		var player := get_local_player()
		if player != null:
			respawn_player(player)
	panel.add_button(respawn, "Zum nächsten Wiedereinstiegspunkt", to_nearest)

	# Netzwerk (#30): künstliche Verzögerung der eigenen Bewegungsdaten.
	var network := panel.add_section("Netzwerk")
	var delay_label := panel.add_info(network)
	var on_delay := func(value: float) -> void:
		Network.artificial_delay_ms = int(value)
		delay_label.text = "Künstliche Verzögerung: %d ms" % Network.artificial_delay_ms
	panel.add_slider(network, 0.0, NETWORK_SETTINGS.max_artificial_delay_ms, 10.0,
			Network.artificial_delay_ms, on_delay)
	on_delay.call(Network.artificial_delay_ms)

	# Datentabellen (#39): neu laden wie mit F6; gesperrt mit Mitspielern.
	var data := panel.add_section("Daten")
	panel.add_button(data, "Tabellen neu laden (%s)" % InputLabels.for_action(Data.RELOAD_ACTION),
			func() -> void: Data.reload_tables())

	_setup_build_dev_section(panel)

	_setup_stat_dev_section(panel)

	# Stufe und Erfahrung (#27): Stufe setzen, Erfahrung, Aufstieg, Kill.
	var level_dev := LevelDevSection.new()
	level_dev.name = "LevelDev"
	add_child(level_dev)
	level_dev.setup(panel, self)

	# Fähigkeiten (#21): nur diese Sitzung bzw. die eigene Belegung.
	var ability_section := panel.add_section("Fähigkeiten")
	panel.add_button(ability_section, "Alle Fähigkeiten der Klasse erlernen", func() -> void:
		var player := get_local_player()
		if player != null:
			player.get_abilities().request_learn(PlayerAbilities.LEARN_ALL, true))
	# Testfähigkeiten (#33): Reiter „Allgemein“, wirken auf die Übungspuppen.
	panel.add_button(ability_section, "Testfähigkeiten erlernen", func() -> void:
		var player := get_local_player()
		if player != null:
			player.get_abilities().request_learn(PlayerAbilities.LEARN_TEST, true))
	panel.add_button(ability_section, "Abklingzeiten zurücksetzen", func() -> void:
		var player := get_local_player()
		if player != null and player.get_caster_node() != null:
			player.get_caster_node().request_reset_cooldowns())
	panel.add_button(ability_section, "Aktionsleisten zurücksetzen", func() -> void:
		var player := get_local_player()
		if player != null and _bar_layout != null:
			_bar_layout.reset(player.get_abilities().get_default_bar_abilities()))

	_setup_unit_dev_section(panel)

	# Gegner (#36): erscheinen lassen, töten, Spawnbereiche zurücksetzen/zeigen.
	var enemy_dev := EnemyDevSection.new()
	enemy_dev.name = "EnemyDev"
	add_child(enemy_dev)
	enemy_dev.setup(panel, self)
	# KI-Overlay (#37): F8 (debug_ki), nur Anzeige auf dieser Instanz.
	add_child(EnemyAiOverlay.new())

	# Auren (#32): Testeffekte und Testauren auf Ziel oder sich selbst.
	var combat_dev := CombatDevSection.new()
	add_child(combat_dev)
	combat_dev.setup(panel, self)

	# Talente (#20): entsperren, Bonuspunkte, Spezialisierung zurücksetzen.
	var talent_dev := TalentDevSection.new()
	add_child(talent_dev)
	talent_dev.setup(panel, self)

	# Inventar (#18): Testgegenstände, Geld, leeren.
	var inventory_dev := InventoryDevSection.new()
	inventory_dev.name = "InventoryDev"
	add_child(inventory_dev)
	inventory_dev.setup(panel, self)

	# Beute (#38): Verteilung simulieren, Inventar füllen.
	var loot_dev := LootDevSection.new()
	loot_dev.name = "LootDev"
	add_child(loot_dev)
	loot_dev.setup(panel, self)

	# Quests (#102): annehmen, Ziele erfüllen, abgeben, zurücksetzen.
	var quest_dev := QuestDevSection.new()
	quest_dev.name = "QuestDev"
	add_child(quest_dev)
	quest_dev.setup(panel, self)

	var display := panel.add_section("Anzeige")
	panel.add_toggle(display, "Platzhalter anzeigen", true, _set_placeholders_visible)
	panel.add_toggle(display, "Gebietsgrenzen anzeigen", false, _set_bounds_visible)
	panel.add_toggle(display, "NavMesh anzeigen", false, NavigationServer3D.set_debug_enabled)

	var info := panel.add_section("Info")
	_dev_info = panel.add_info(info)
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(_update_dev_info)
	panel.add_child(timer)


## Ergebnis von „Tabellen neu laden“ (F6 oder Entwickler-Panel) im Log.
## Bei Fehlern stehen die ersten Fehler im Log, alle in der Konsole.
func _on_data_reloaded(_ok: bool, lines: PackedStringArray) -> void:
	const MAX_LOG_LINES := 8
	for i in mini(lines.size(), MAX_LOG_LINES):
		_hud.add_log_message(lines[i])
	if lines.size() > MAX_LOG_LINES:
		_hud.add_log_message("… und %d weitere Fehler (siehe Konsole)." % (lines.size() - MAX_LOG_LINES))


## Abschnitt „Werte“ (#19): Testmodifikatoren, Stufe, Nahkampfwaffe/Schild,
## Schaden und Ressourcen. Alles wirkt auf die eigene Figur; auf einem Client
## geht es als Wunsch an den Host (CharacterStats.request_dev_action), der
## die Werte bestimmt. Der Kampfzustand steht seit #32 nur noch als Infozeile
## da (er entsteht durch Schaden und feindliche Auren, UnitCombat).
func _setup_stat_dev_section(panel: DevPanel) -> void:
	var section := panel.add_section("Werte")
	_stat_dev_info = panel.add_info(section)
	# Waffen und Schild kommen seit #29 aus der Ausrüstung (die Schalter aus
	# #19/#33 gibt es für Spielerfiguren nicht mehr; Übungspuppen und Gegner
	# nutzen weiter platzhalterwaffen.csv).
	panel.add_info(section, "Waffen und Schild: Abschnitt „Inventar“ (Testausrüstung anlegen).")
	# Stufe ändern seit #27 im Abschnitt „Stufe und Erfahrung“ (echter Aufstieg).
	panel.add_info(section, "Stufe ändern: Abschnitt „Stufe und Erfahrung“.")
	panel.add_button(section, "Schaden nehmen (%s %% Leben)" % StatFormat.number(
			STAT_DEV_TOOLS.damage_taken_percent, 0), _stat_dev_action.bind("take_damage", null))
	# Tod (#35): eigene Figur stirbt sofort (Leben 0).
	panel.add_button(section, "Sterben (Leben auf 0)", _stat_dev_action.bind("die", null))
	panel.add_button(section, "Schaden austeilen (%s, nur Wut)" % StatFormat.number(
			STAT_DEV_TOOLS.damage_dealt, 0), _stat_dev_action.bind("deal_damage", null))
	panel.add_button(section, "Mana/Energie verbrauchen (%s)" % StatFormat.number(
			STAT_DEV_TOOLS.resource_spent, 0), _stat_dev_action.bind("spend", null))
	panel.add_button(section, "Chi aufbauen (+%s)" % StatFormat.number(
			STAT_DEV_TOOLS.chi_built, 0), _stat_dev_action.bind("build_chi", null))
	panel.add_button(section, "Wut auf 100 setzen", _stat_dev_action.bind("rage_full", null))
	panel.add_button(section, "Leben und Ressourcen auffüllen", _stat_dev_action.bind("refill", null))
	panel.add_info(section, "Testmodifikatoren:")
	for index in STAT_DEV_TOOLS.test_modifiers.size():
		_stat_dev_toggles["modifier_%d" % index] = panel.add_toggle(section,
				CharacterStats.dev_modifier_label(index), false,
				func(on: bool) -> void: _stat_dev_action("modifier", [index, on]))


func _stat_dev_action(action: String, value: Variant) -> void:
	var player := get_local_player()
	if player != null:
		player.get_stats().request_dev_action(action, value)


## Eigene Figur ist da: Abschnitt „Werte“ folgt ihrem Stand (auch wenn der
## Host etwas ändert).
func _connect_stat_dev(player: PlayerCharacter) -> void:
	if _stat_dev_info == null:
		return
	var stats := player.get_stats()
	stats.stats_changed.connect(_sync_stat_dev.bind(stats))
	stats.resources_changed.connect(_update_stat_dev_info.bind(stats))
	_sync_stat_dev(stats)


## Schalter und Regler auf den Stand der Figur setzen, ohne Aktionen auszulösen.
func _sync_stat_dev(stats: CharacterStats) -> void:
	for index in STAT_DEV_TOOLS.test_modifiers.size():
		_stat_dev_toggles["modifier_%d" % index].set_pressed_no_signal(
				stats.block.has_source(CharacterStats.dev_source(index)))
	_update_stat_dev_info(stats)


## Zustände aus der Ausrüstung als Text (#29), z. B. „Nahkampfwaffe, Schild“.
func _weapon_flag_text(stats: CharacterStats) -> String:
	var parts: PackedStringArray = []
	for entry: Array in [[StatBlock.FLAG_MELEE_WEAPON, "Nahkampfwaffe"], [StatBlock.FLAG_SHIELD, "Schild"],
			[StatBlock.FLAG_OFFHAND_WEAPON, "Nebenhandwaffe"], [StatBlock.FLAG_RANGED_WEAPON, "Fernkampfwaffe"]]:
		if stats.has_flag(entry[0]):
			parts.append(entry[1])
	return ", ".join(parts) if not parts.is_empty() else "keine"


func _update_stat_dev_info(stats: CharacterStats) -> void:
	var lines: PackedStringArray = ["Leben: %s / %s" % [StatFormat.number(stats.health, 0),
			StatFormat.number(stats.max_health, 0)],
			"Kampfzustand: %s" % ("im Kampf" if stats.is_in_combat() else "außerhalb des Kampfes"),
			"Waffen: %s" % _weapon_flag_text(stats)]
	for resource_id in stats.get_resource_ids():
		lines.append("%s: %s / %s" % [CharacterStats.RULES.get_resource_name(resource_id),
				StatFormat.number(stats.get_resource(resource_id), 0),
				StatFormat.number(stats.get_resource_max(resource_id), 0)])
	_stat_dev_info.text = "\n".join(lines)


## Abschnitt „Einheiten“ (#31): wirkt auf das aktuelle Ziel der eigenen Figur.
## Auf einem Client geht jede Aktion als Wunsch an den Host.
func _setup_unit_dev_section(panel: DevPanel) -> void:
	var section := panel.add_section("Einheiten")
	_unit_dev_info = panel.add_info(section, "Kein Ziel (Tab, Klick oder F1)")
	panel.add_button(section, "Ziel: Schaden (%s %% Leben)" % StatFormat.number(
			UNIT_DEV_TOOLS.damage_percent, 0),
			_unit_dev_action.bind("damage_percent", UNIT_DEV_TOOLS.damage_percent))
	panel.add_button(section, "Ziel: Treffer (%s Schaden)" % StatFormat.grouped(UNIT_DEV_TOOLS.damage_flat),
			_unit_dev_action.bind("damage", UNIT_DEV_TOOLS.damage_flat))
	panel.add_button(section, "Ziel: Heilung (%s %% Leben)" % StatFormat.number(
			UNIT_DEV_TOOLS.heal_percent, 0), _unit_dev_action.bind("heal_percent", UNIT_DEV_TOOLS.heal_percent))
	panel.add_button(section, "Ziel: Leben und Ressourcen auffüllen", _unit_dev_action.bind("refill", null))
	# Tod (#35): Schaden in Höhe des Lebens (Übungspuppen füllen sich wieder auf).
	panel.add_button(section, "Ziel: tödlicher Treffer", _unit_dev_action.bind("kill", null))
	panel.add_toggle(section, "Ziel: Dauerschaden (%s je Sekunde)" % StatFormat.grouped(
			UNIT_DEV_TOOLS.damage_per_second), false, _set_unit_dev_dot)
	_unit_dev_level_label = panel.add_info(section, "Stufe des Ziels: –")
	_unit_dev_level_slider = panel.add_slider(section, 1.0, Data.hoechste_stufe(), 1.0, 1.0,
			func(value: float) -> void:
				_unit_dev_level_label.text = "Stufe des Ziels: %d" % int(value)
				_unit_dev_action("level", int(value)))
	# Zauber der Puppe (#33): zum Testen von Unterbrechen und Zauberleisten.
	panel.add_info(section, "Ziel zaubert immer wieder (nur Übungspuppen):")
	panel.add_button(section, "Ziel zaubert: unterbrechbar",
			_unit_dev_action.bind("dev_cast", "test_puppenzauber"))
	panel.add_button(section, "Ziel zaubert: nicht unterbrechbar",
			_unit_dev_action.bind("dev_cast", "test_puppenzauber_schild"))
	panel.add_button(section, "Ziel zaubert nicht mehr", _unit_dev_action.bind("dev_cast", ""))
	panel.add_info(section, "Rang des Ziels (nur Übungspuppen):")
	for rank: String in Unit.RANK_IDS:
		panel.add_button(section, "Rang: %s" % rank.capitalize(),
				_unit_dev_action.bind("rank", Unit.RANK_IDS[rank]))
	_unit_dev_dot_timer = Timer.new()
	_unit_dev_dot_timer.wait_time = 1.0
	_unit_dev_dot_timer.timeout.connect(func() -> void:
		_unit_dev_action("damage", UNIT_DEV_TOOLS.damage_per_second))
	panel.add_child(_unit_dev_dot_timer)
	var info_timer := Timer.new()
	info_timer.wait_time = 0.25
	info_timer.autostart = true
	info_timer.timeout.connect(_update_unit_dev_info)
	panel.add_child(info_timer)


## Eigene Figur ist da: Regler „Stufe des Ziels“ folgt dem gewählten Ziel.
func _connect_unit_dev(player: PlayerCharacter) -> void:
	var targeting := player.get_targeting()
	if targeting == null or _unit_dev_level_slider == null:
		return
	targeting.target_changed.connect(func(target: Unit) -> void:
		if target != null:
			_unit_dev_level_slider.set_value_no_signal(target.get_level())
			_unit_dev_level_label.text = "Stufe des Ziels: %d" % target.get_level()
		else:
			_unit_dev_level_label.text = "Stufe des Ziels: –")


func _set_unit_dev_dot(on: bool) -> void:
	if on:
		_unit_dev_dot_timer.start()
	else:
		_unit_dev_dot_timer.stop()


func _update_unit_dev_info() -> void:
	if _unit_dev_info == null or not _unit_dev_info.is_visible_in_tree():
		return
	var target := _local_target()
	if target == null:
		_unit_dev_info.text = "Kein Ziel (Tab, Klick oder F1)"
		return
	var stats := target.get_stats()
	var player := get_local_player()
	var lines: PackedStringArray = ["Ziel: %s (Stufe %d, %s)" % [target.get_unit_name(), target.get_level(),
			UnitColors.REACTION_NAMES[target.get_reaction_to(player)]]]
	if stats != null:
		lines.append("Leben: %s / %s" % [StatFormat.grouped(stats.health), StatFormat.grouped(stats.max_health)])
	if player != null and target != player:
		lines.append("Entfernung: %s m · Sichtlinie: %s" % [StatFormat.number(player.distance_to_unit(target), 1),
				"ja" if player.has_line_of_sight_to(target) else "nein"])
		lines.append("Ziel vor mir: %s · ich hinter dem Ziel: %s" % [
				"ja" if player.is_in_front(target) else "nein", "ja" if player.is_behind(target) else "nein"])
	_unit_dev_info.text = "\n".join(lines)


func _local_target() -> Unit:
	var player := get_local_player()
	if player == null or player.get_targeting() == null:
		return null
	return player.get_targeting().target


## Aktion auf das Ziel: auf dem Host sofort, sonst als Wunsch an ihn.
func _unit_dev_action(action: String, value: Variant) -> void:
	var target := _local_target()
	if target == null:
		return
	if Network.is_host():
		_do_unit_dev_action(target, get_local_player(), action, value)
	else:
		_rpc_unit_dev_action.rpc_id(1, target.get_path(), action, value)


## Wunsch eines Clients aus dem Entwickler-Panel (nur wenn der Host ein
## Debug-Build ist).
@rpc("any_peer", "call_remote", "reliable")
func _rpc_unit_dev_action(target_path: NodePath, action: String, value: Variant) -> void:
	if not Network.is_host() or not OS.is_debug_build():
		return
	var target := Unit.from_path(get_tree(), target_path)
	var source := get_player(multiplayer.get_remote_sender_id())
	if target != null and source != null:
		_do_unit_dev_action(target, source, action, value)


## Host: Aktion ausführen. Schaden und Heilung laufen seit #32 über
## Combat.deal_damage bzw. Combat.heal (physisch, bewusst ohne Rüstung und
## Würfel, damit die Beträge fest sind): Kampfzustand, Schilde, Auslöser,
## Kampftext und Kampflog wie bei echten Treffern (#34, Combat.roll_damage).
func _do_unit_dev_action(target: Unit, source: Unit, action: String, value: Variant) -> void:
	var stats := target.get_stats()
	if stats == null:
		return
	match action:
		"damage":
			Combat.deal_damage(source, target, float(value), &"physisch")
		"damage_percent":
			Combat.deal_damage(source, target, stats.max_health * float(value) / 100.0, &"physisch")
		"heal_percent":
			Combat.heal(source, target, stats.max_health * float(value) / 100.0)
		"refill":
			stats.refill()
		"kill":
			Combat.deal_damage(source, target, stats.health, &"physisch")
		"level":
			if target is Enemy:
				# Gegner (#36): echte Stufe (Werte aus gegner_stufenwerte.csv).
				(target as Enemy).level = clampi(int(value), 1, Data.hoechste_stufe())
			else:
				stats.set_level_override(clampi(int(value), 1, Data.hoechste_stufe()))
		"rank":
			if target is TrainingDummy:
				(target as TrainingDummy).rank_override = int(value)
		"dev_cast":
			if target is TrainingDummy:
				(target as TrainingDummy).dev_cast_ability = StringName(str(value))
				if str(value) == "" and target.get_caster_node() != null:
					target.get_caster_node().host_cancel()
		_:
			push_warning("GameWorld: unbekannte Einheiten-Aktion %s." % action)


func _set_placeholders_visible(on: bool) -> void:
	for node in get_tree().get_nodes_in_group(PlaceholderPost.GROUP):
		(node as Node3D).visible = on


func _set_bounds_visible(on: bool) -> void:
	for zone in _zones:
		zone.set_bounds_visible(on)


func _update_dev_info() -> void:
	if _dev_info == null or not _dev_info.is_visible_in_tree():
		return
	var player := get_local_player()
	var pos := player.global_position if player != null else Vector3.ZERO
	_dev_info.text = "\n".join([
		"Gebiet: %s" % (_local_zone.get_display_name() if _local_zone != null else "–"),
		"Position: %d / %d / %d" % [pos.x, pos.y, pos.z],
		"Bilder/s: %d" % Performance.get_monitor(Performance.TIME_FPS),
		"Zeichenaufrufe: %d" % Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"NavMesh: %s" % _nav_status,
	])
