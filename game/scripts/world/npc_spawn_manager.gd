class_name NpcSpawnManager
extends Node
## Erzeugt auf dem Host die freundlichen NPCs (Ticket #28) an den
## Aufstellpunkten (NpcSpawnPoint) der Gebiete, analog EnemySpawnManager.
## Kindknoten „NpcSpawns“ der Welt (GameWorld legt ihn an); die NPCs liegen
## unter %Units, der UnitSpawner überträgt sie an alle Mitspieler (auch an
## später Beitretende). Verlässt ein Spieler die Welt, nimmt der Host ihn aus
## allen Gesprächen (Npc.host_end_talk).
##
## Knotenname des NPCs = „Npc_<npc_id>“ (bei mehreren gleichen IDs mit
## Nummer), damit der Pfad auf allen Instanzen gleich ist.

const NPC_SCENE := preload("res://scenes/units/npc.tscn")
const NODE_NAME := "NpcSpawns"
const GROUP := &"npc_spawn_manager"

var _units: Node3D = null


func _init() -> void:
	name = NODE_NAME
	add_to_group(GROUP)


## Der Dienst der laufenden Welt oder null.
static func get_instance(tree: SceneTree) -> NpcSpawnManager:
	return tree.get_first_node_in_group(GROUP) as NpcSpawnManager if tree != null else null


func setup(units: Node3D) -> void:
	_units = units
	if not Network.player_left_world.is_connected(_on_player_left_world):
		Network.player_left_world.connect(_on_player_left_world)


## Host: an jedem Aufstellpunkt den NPC erzeugen. Gibt die neuen NPCs zurück.
func spawn_all() -> Array[Npc]:
	var result: Array[Npc] = []
	if not Network.is_host() or _units == null:
		return result
	for node in get_tree().get_nodes_in_group(NpcSpawnPoint.GROUP):
		var point := node as NpcSpawnPoint
		if point == null:
			continue
		if Data.npc(point.npc_id) == null:
			push_warning("NpcSpawnPoint %s: NPC „%s“ fehlt in npcs.csv." % [point.name, point.npc_id])
			continue
		var npc := spawn(point.npc_id, point.get_spawn_transform())
		if npc != null:
			result.append(npc)
	return result


## Host: einen NPC an transform erzeugen (auch für Tests und Werkzeuge).
func spawn(npc_id: StringName, at: Transform3D) -> Npc:
	if not Network.is_host() or _units == null:
		return null
	var npc: Npc = NPC_SCENE.instantiate()
	npc.name = _free_name("Npc_%s" % npc_id)
	npc.npc_id = npc_id
	npc.transform = at
	_units.add_child(npc, true)
	return npc


## Alle NPCs der Welt.
func get_npcs() -> Array[Npc]:
	var result: Array[Npc] = []
	if _units == null:
		return result
	for node in _units.get_children():
		var npc := node as Npc
		if npc != null and not npc.is_queued_for_deletion():
			result.append(npc)
	return result


func _free_name(base: String) -> String:
	var candidate := base
	var index := 2
	while _units.has_node(NodePath(candidate)):
		candidate = "%s_%d" % [base, index]
		index += 1
	return candidate


func _on_player_left_world(peer_id: int, _display_name: String) -> void:
	if not Network.is_host():
		return
	for npc in get_npcs():
		npc.host_end_talk(peer_id)
