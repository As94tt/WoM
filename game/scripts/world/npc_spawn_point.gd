class_name NpcSpawnPoint
extends Marker3D
## Aufstellpunkt eines freundlichen NPCs (Ticket #28). Liegt in der
## Unterszene eines Gebiets und nennt nur die ID aus npcs.csv; der Host
## erzeugt beim Laden der Welt dort den NPC (NpcSpawnManager, UnitSpawner).
## Der NPC blickt in Richtung -Z des Markers und steht auf der Geländehöhe.
## So kann später der Weltenbauer (#105/#112) NPCs setzen, ohne Szenen zu
## schreiben. Wegpunkte und Umherwandern folgen mit #118.

const GROUP := &"npc_spawn_points"

## ID des NPCs in npcs.csv.
@export var npc_id: StringName


func _enter_tree() -> void:
	add_to_group(GROUP)


## Lage des NPCs: Position auf der Geländehöhe, Drehung um die Hochachse.
func get_spawn_transform() -> Transform3D:
	var t := global_transform
	var terrain := WorldTerrain.find_in(get_tree())
	if terrain != null:
		t.origin.y = terrain.get_surface_height(t.origin.x, t.origin.z)
	var forward := -t.basis.z
	return Transform3D(Basis(Vector3.UP, atan2(-forward.x, -forward.z)), t.origin)
