class_name WarningArea
extends Node3D
## Warnfläche einer Gegner-Fähigkeit (Ticket #81): kündigt am Boden an, wo
## die Fähigkeit am Ende ihrer Zauberzeit trifft. Reine Anzeige; wer
## getroffen wird, entscheidet die Zielauflösung der Effekte (EffectData.
## resolve_targets) auf dem Host.
##
## Graubox: Ring mit Strichen (ground_warning_ring.png) in voller Größe als
## Umriss, darunter ein schwacher Grund und eine Füllung, die in der
## Vorwarnzeit von innen auf volle Größe wächst. Farbe aus dem Farbschema
## palette (farben.tres, Rolle Leuchten); die Deckkraft steht in den
## Materialien der Szene. Keine Partikel: Die Fläche bleibt auch mit
## „Effekte reduzieren“ vollständig sichtbar. Kegel und Linie folgen mit #90.
##
## Netzwerk: Der Host erzeugt die Fläche beim Start der Zauberzeit
## (UnitCaster._begin_cast) unter „Effects“ der Welt; der EffectSpawner
## überträgt sie mit allen Werten beim Erzeugen (auch an spät Beitretende).
## Danach ändert sich nichts mehr; den Füllstand rechnet jede Instanz aus
## start/end und Network.host_time(). Der Host entfernt die Fläche am Ende
## der Zauberzeit (jedes Ergebnis), der Spawner dann auch bei allen Clients.
## Absicherung auf dem Host: Sie löscht sich selbst, wenn der Wirker fehlt,
## tot ist oder nicht mehr zaubert.

const SCENE := "res://scenes/combat/warning_area.tscn"
## So lange nach end bleibt eine verwaiste Fläche höchstens bestehen (Host).
const ORPHAN_GRACE := 1.0
## Kleinster Maßstab der Füllung (ein Maßstab 0 ist für Godot ungültig).
const MIN_SCALE := 0.001

## Übertragen beim Erzeugen (WarningData.Shape).
@export var shape: int = WarningData.Shape.CIRCLE
## Radius in Metern (Kreis) bzw. Länge (Kegel, Linie; #90).
@export var radius := 1.0:
	set(value):
		radius = value
		if is_node_ready():
			_apply_geometry()
@export var cone_angle := 90.0
@export var line_width := 2.0
## Richtung beim Start (fest, #90 richtet Kegel und Linie danach aus).
@export var yaw := 0.0:
	set(value):
		yaw = value
		if is_node_ready():
			_apply_geometry()
## Beginn und Ende der Vorwarnzeit in Host-Zeit.
@export var start := 0.0
@export var end := 0.0
## Farbschema (VfxPalette).
@export var palette: StringName = &"warnung":
	set(value):
		palette = value
		if is_node_ready():
			_apply_color()
## Wirker (für die Absicherung auf dem Host und für Anzeigen).
@export var caster_path: NodePath
## Anteil der halben Texturbreite, an dem der Ring der Textur außen liegt
## (ground_warning_ring.png: 0,75). Damit liegt der Rand genau auf radius.
@export var ring_extent := 0.75

@onready var _ring: MeshInstance3D = $Ring
@onready var _base: MeshInstance3D = $Base
@onready var _fill: MeshInstance3D = $Fill


## Host: Warnfläche für einen Zauber erzeugen und in den Behälter der Welt
## hängen. Gibt null zurück, wenn die Fähigkeit keine (zeigbare) Warnung hat
## oder es keinen Behälter gibt.
static func spawn(caster: Unit, ability: AbilityData, from: float, until: float) -> WarningArea:
	if caster == null or ability == null or ability.warning == null or not caster.is_inside_tree():
		return null
	var info := ability.get_warning_shape(caster)
	if info.is_empty():
		return null
	var container := GroundArea.find_container(caster.get_tree())
	if container == null:
		return null
	var area: WarningArea = (load(SCENE) as PackedScene).instantiate()
	area.shape = int(info["shape"])
	area.radius = float(info["radius"])
	area.cone_angle = float(info["cone_angle"])
	area.line_width = float(info["line_width"])
	area.yaw = caster.global_rotation.y
	area.start = from
	area.end = until
	area.palette = ability.warning.palette
	area.caster_path = caster.get_path()
	area.position = caster.global_position
	container.add_child(area, true)
	return area


## Füllstand 0 … 1 zur Host-Zeit now.
func get_fill(now := Network.host_time()) -> float:
	if end <= start:
		return 1.0
	return clampf((now - start) / (end - start), 0.0, 1.0)


func get_caster() -> Unit:
	return Unit.from_path(get_tree(), caster_path) if is_inside_tree() and not caster_path.is_empty() else null


func _ready() -> void:
	$Sync.add_visibility_filter(Network.is_peer_in_world)
	# Eigene Materialien je Fläche (Farbe aus dem Schema, Deckkraft aus der Szene).
	for mesh: MeshInstance3D in [_ring, _base, _fill]:
		mesh.material_override = (mesh.material_override as StandardMaterial3D).duplicate()
	_apply_color()
	_apply_geometry()
	_update_fill()


func _process(_delta: float) -> void:
	_update_fill()
	if multiplayer.is_server():
		_check_orphan()


## Farbe der Rolle Leuchten aus dem Schema; die Deckkraft bleibt die der Szene.
func get_color() -> Color:
	return Vfx.get_palette().get_color(palette, VfxLayer.ColorRole.GLOW)


func _apply_color() -> void:
	var color := get_color()
	for mesh: MeshInstance3D in [_ring, _base, _fill]:
		var material := mesh.material_override as StandardMaterial3D
		material.albedo_color = Color(color, material.albedo_color.a)


func _apply_geometry() -> void:
	rotation.y = yaw
	var ring_scale := radius / maxf(0.01, ring_extent)
	_ring.scale = Vector3(ring_scale, 1.0, ring_scale)
	_base.scale = Vector3(maxf(MIN_SCALE, radius), 1.0, maxf(MIN_SCALE, radius))


func _update_fill() -> void:
	var size := maxf(MIN_SCALE, get_fill() * radius)
	_fill.scale = Vector3(size, 1.0, size)


## Host: verwaiste Fläche entfernen (Wirker fehlt, tot, zaubert nicht mehr).
func _check_orphan() -> void:
	if is_queued_for_deletion():
		return
	var caster := get_caster()
	var gone := caster == null or caster.is_dead()
	if not gone and caster.get_caster_node() != null:
		gone = not caster.get_caster_node().is_casting()
	if gone or Network.host_time() > end + ORPHAN_GRACE:
		queue_free()
