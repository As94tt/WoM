class_name GatherNode
extends Node3D
## Sammelobjekt in der Welt (Ticket #125), z. B. ein Kräuterbusch. Platzierbare
## Szene game/scenes/world/props/gather_node.tscn; welches Objekt es ist, sagt
## object_id (Zeile in sammelobjekte.csv). Ein neues Objekt entsteht nur durch
## Tabellenzeile, Instanz und object_id (später auch über den Weltenbauer).
##
## Graubox: kleine Kugel in der Farbe aus der Tabelle, dazu ein StaticBody3D
## auf der Physikebene 4 „Sammelobjekte“ (nur für den Klick-Strahl von
## PlayerGather.pick_at; Spielfiguren, Kamera und NavMesh sehen die Ebene
## nicht). Steht beim Start auf dem Gelände (GroundSnap).
##
## Zustand je Spieler, rein lokal: Die eigene Figur (PlayerGather) setzt über
## set_local_state, ob das Objekt für den lokalen Spieler gesperrt ist (nach
## dem Sammeln bis respawn_s: Kugel unsichtbar, nicht anklickbar) und ob er es
## sammeln kann (Quest aktiv, Ziel unerfüllt: Glitzern LootSparkle,
## anklickbar). Ohne passende Quest bleibt die Kugel sichtbar, glitzert nicht
## und ist nicht anklickbar. Mitspieler sehen davon nichts; maßgeblich ist
## immer die Prüfung des Hosts (GatherService).
##
## Netzwerk: Die Objekte sind feste Teile der Gebiets-Szenen (kein Spawner,
## kein Synchronizer). Der Pfad der Instanz ist auf allen Peers gleich und
## dient als Schlüssel für Wünsche, Gewährungen und Sperren.

const GROUP := &"gather_nodes"
## Physikebene 4 „Sammelobjekte“ (project.godot, layer_names) als Bitwert.
const PHYSICS_LAYER := 8
const SPARKLE_SCENE := preload("res://scenes/world/loot_sparkle.tscn")
const SPARKLE_NAME := "LootSparkle"

## Zeile in sammelobjekte.csv.
@export var object_id: StringName

var _locked := false
var _gatherable := false
var _material: StandardMaterial3D = null

@onready var _mesh: MeshInstance3D = get_node_or_null(^"Mesh") as MeshInstance3D
@onready var _shape: CollisionShape3D = get_node_or_null(^"PickBody/Shape") as CollisionShape3D


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	GroundSnap.snap(self)
	if _mesh != null:
		_material = StandardMaterial3D.new()
		var row := get_row()
		if row != null:
			_material.albedo_color = row.get_value("farbe", Color.WHITE)
		_mesh.material_override = _material
	_apply()


## Zeile aus sammelobjekte.csv oder null (unbekannte object_id).
func get_row() -> TableRow:
	return Data.sammelobjekt(object_id) if object_id != &"" else null


func get_quest_id() -> StringName:
	var row := get_row()
	return StringName(str(row.get_value("quest", ""))) if row != null else &""


func get_item_id() -> StringName:
	var row := get_row()
	return StringName(str(row.get_value("gegenstand", ""))) if row != null else &""


## Sekunden, die das Objekt nach dem Sammeln für den Sammler gesperrt bleibt.
func get_respawn_s() -> float:
	var row := get_row()
	return float(row.get_value("respawn_s", 60.0)) if row != null else 60.0


## Sammelreichweite in Metern (Spalte reichweite, leer = sammel_reichweite).
func get_gather_range() -> float:
	var row := get_row()
	var value := float(row.get_value("reichweite", 0.0)) if row != null else 0.0
	return value if value > 0.0 else Data.konstante(&"sammel_reichweite", 3.0)


## Gewürfelte Menge zwischen anzahl_min und anzahl_max.
func roll_count(rng: RandomNumberGenerator) -> int:
	var row := get_row()
	if row == null:
		return 1
	var low := maxi(1, int(row.get_value("anzahl_min", 1)))
	var high := maxi(low, int(row.get_value("anzahl_max", 1)))
	return rng.randi_range(low, high)


## Waagerechter Abstand von der Mitte von node zur Mitte dieses Objekts.
func horizontal_distance_to(node: Node3D) -> float:
	if node == null:
		return INF
	var a := node.global_position
	var b := global_position
	return Vector2(b.x - a.x, b.z - a.z).length()


## Lokaler Zustand für den eigenen Spieler (PlayerGather).
func set_local_state(locked: bool, gatherable: bool) -> void:
	if locked == _locked and gatherable == _gatherable:
		return
	_locked = locked
	_gatherable = gatherable and not locked
	_apply()


## Für den lokalen Spieler ausgeblendet (gesammelt, wartet auf respawn_s).
func is_locally_locked() -> bool:
	return _locked


## Für den lokalen Spieler sammelbar (glitzert, anklickbar).
func is_locally_gatherable() -> bool:
	return _gatherable


## Kugel sichtbar (für Tests und Bildschirmfotos).
func is_mesh_visible() -> bool:
	return _mesh != null and _mesh.visible


func has_sparkle() -> bool:
	return get_node_or_null(NodePath(SPARKLE_NAME)) != null


func _apply() -> void:
	if not is_node_ready():
		return
	if _mesh != null:
		_mesh.visible = not _locked
	if _shape != null:
		_shape.disabled = not _gatherable
	var sparkle := get_node_or_null(NodePath(SPARKLE_NAME))
	if _gatherable and sparkle == null:
		sparkle = SPARKLE_SCENE.instantiate()
		sparkle.name = SPARKLE_NAME
		add_child(sparkle)
	elif not _gatherable and sparkle != null:
		remove_child(sparkle)
		sparkle.queue_free()
