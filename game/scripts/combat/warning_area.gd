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
## „Effekte reduzieren“ vollständig sichtbar.
##
## Kegel und Linie (#90): dieselben Bausteine mit anderer Geometrie, im Code
## als ArrayMesh erzeugt (kein Bild). Kegel = Kreissektor mit der Spitze am
## Wirker (Länge radius, Öffnungswinkel cone_angle), Linie = Rechteck ab dem
## Wirker (Länge radius, Breite line_width). Statt des Rings zeigt ein
## schmales Band (Outline) den Rand. Die Füllung wächst von der Spitze bzw.
## vom Wirker aus entlang der Länge. Ausgerichtet nach yaw (beim Start
## festgehalten, danach fest).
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
## Breite des Randbands von Kegel und Linie in Metern (#90).
const OUTLINE_WIDTH := 0.15
## Ungefähre Winkelschritte des Kegelbogens in Grad.
const ARC_STEP_DEG := 4.0

## Übertragen beim Erzeugen (WarningData.Shape).
@export var shape: int = WarningData.Shape.CIRCLE:
	set(value):
		shape = value
		if is_node_ready():
			_apply_geometry()
## Radius in Metern (Kreis) bzw. Länge (Kegel, Linie; #90).
@export var radius := 1.0:
	set(value):
		radius = value
		if is_node_ready():
			_apply_geometry()
## Öffnungswinkel des Kegels in Grad.
@export var cone_angle := 90.0:
	set(value):
		cone_angle = value
		if is_node_ready():
			_apply_geometry()
## Breite der Linie in Metern.
@export var line_width := 2.0:
	set(value):
		line_width = value
		if is_node_ready():
			_apply_geometry()
## Richtung beim Start (fest; Kegel und Linie zeigen in diese Richtung).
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
@onready var _outline: MeshInstance3D = $Outline
## Scheibe aus der Szene (Kreis); Kegel und Linie bekommen eigene Meshes.
@onready var _disc: Mesh = _base.mesh


## Host: Warnfläche für einen Zauber erzeugen und in den Behälter der Welt
## hängen. Gibt null zurück, wenn die Fähigkeit keine (zeigbare) Warnung hat
## oder es keinen Behälter gibt. point/has_point: Zielpunkt (Anker
## TARGET_POINT, sonst liegt die Fläche am Wirker). facing: festgehaltene
## Richtung für Kegel und Linie (Vector3.ZERO = Blick des Wirkers).
static func spawn(caster: Unit, ability: AbilityData, from: float, until: float,
		point := Vector3.ZERO, has_point := false, facing := Vector3.ZERO) -> WarningArea:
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
	var flat := Vector3(facing.x, 0.0, facing.z)
	if flat.length_squared() > 0.0001:
		area.yaw = atan2(-flat.x, -flat.z)
	area.start = from
	area.end = until
	area.palette = ability.warning.palette
	area.caster_path = caster.get_path()
	area.position = caster.global_position
	if ability.warning.anchor == WarningData.Anchor.TARGET_POINT and has_point:
		area.position = point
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
	for mesh: MeshInstance3D in [_ring, _base, _fill, _outline]:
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
	for mesh: MeshInstance3D in [_ring, _base, _fill, _outline]:
		var material := mesh.material_override as StandardMaterial3D
		material.albedo_color = Color(color, material.albedo_color.a)


func _apply_geometry() -> void:
	rotation.y = yaw
	var length := maxf(MIN_SCALE, radius)
	_ring.visible = shape == WarningData.Shape.CIRCLE
	_outline.visible = not _ring.visible
	match shape:
		WarningData.Shape.CONE:
			var sector := build_sector(1.0, cone_angle)
			_base.mesh = sector
			_fill.mesh = sector
			_outline.mesh = build_cone_outline(length, cone_angle, OUTLINE_WIDTH)
			_base.scale = Vector3(length, 1.0, length)
		WarningData.Shape.LINE:
			var rect := build_rect(line_width, 1.0)
			_base.mesh = rect
			_fill.mesh = rect
			_outline.mesh = build_rect_outline(line_width, length, OUTLINE_WIDTH)
			_base.scale = Vector3(1.0, 1.0, length)
		_:
			_base.mesh = _disc
			_fill.mesh = _disc
			var ring_scale := radius / maxf(0.01, ring_extent)
			_ring.scale = Vector3(ring_scale, 1.0, ring_scale)
			_base.scale = Vector3(length, 1.0, length)
	_update_fill()


func _update_fill() -> void:
	var size := maxf(MIN_SCALE, get_fill() * radius)
	if shape == WarningData.Shape.LINE:
		# Linie: wächst vom Wirker aus entlang der Länge, die Breite bleibt.
		_fill.scale = Vector3(1.0, 1.0, size)
	else:
		# Kreis von innen, Kegel von der Spitze (Sektor mit Radius size).
		_fill.scale = Vector3(size, 1.0, size)


# --- Geometrie (#90) ---------------------------------------------------------
# Flach in der Ebene y = 0, vorne = −Z (wie Unit.get_facing bei yaw 0).

## Richtung im Winkel degrees (Grad) neben vorne (−Z), positiv nach links.
static func direction(degrees: float) -> Vector3:
	var a := deg_to_rad(degrees)
	return Vector3(-sin(a), 0.0, -cos(a))


## Kreissektor mit der Spitze im Ursprung, Radius length, Öffnungswinkel angle.
static func build_sector(length: float, angle: float) -> ArrayMesh:
	var st := _begin()
	var steps := maxi(2, ceili(angle / ARC_STEP_DEG))
	for i in steps:
		var a := -angle / 2.0 + angle * float(i) / float(steps)
		var b := -angle / 2.0 + angle * float(i + 1) / float(steps)
		_triangle(st, Vector3.ZERO, direction(a) * length, direction(b) * length)
	return st.commit()


## Rechteck ab dem Ursprung nach vorne: Breite width (quer), Länge length.
static func build_rect(width: float, length: float) -> ArrayMesh:
	var st := _begin()
	_quad(st, Vector3(-width / 2.0, 0, 0), Vector3(width / 2.0, 0, 0),
			Vector3(width / 2.0, 0, -length), Vector3(-width / 2.0, 0, -length))
	return st.commit()


## Rand des Kegels: Band der Breite band innen an Bogen und beiden Schenkeln.
static func build_cone_outline(length: float, angle: float, band: float) -> ArrayMesh:
	var st := _begin()
	var inner := maxf(0.0, length - band)
	var steps := maxi(2, ceili(angle / ARC_STEP_DEG))
	for i in steps:
		var a := direction(-angle / 2.0 + angle * float(i) / float(steps))
		var b := direction(-angle / 2.0 + angle * float(i + 1) / float(steps))
		_quad(st, a * inner, a * length, b * length, b * inner)
	for side: float in [-1.0, 1.0]:
		var edge := direction(side * angle / 2.0)
		# Nach innen versetzt (zur Mitte des Kegels hin).
		var inward := direction(side * angle / 2.0 - side * 90.0) * band
		_quad(st, Vector3.ZERO, edge * length, edge * length + inward, inward)
	return st.commit()


## Rand der Linie: Band der Breite band innen an allen vier Seiten.
static func build_rect_outline(width: float, length: float, band: float) -> ArrayMesh:
	var st := _begin()
	var w := width / 2.0
	var b := minf(band, w)
	_quad(st, Vector3(-w, 0, 0), Vector3(-w + b, 0, 0), Vector3(-w + b, 0, -length), Vector3(-w, 0, -length))
	_quad(st, Vector3(w - b, 0, 0), Vector3(w, 0, 0), Vector3(w, 0, -length), Vector3(w - b, 0, -length))
	_quad(st, Vector3(-w, 0, 0), Vector3(w, 0, 0), Vector3(w, 0, -b), Vector3(-w, 0, -b))
	_quad(st, Vector3(-w, 0, -length + b), Vector3(w, 0, -length + b), Vector3(w, 0, -length),
			Vector3(-w, 0, -length))
	return st.commit()


static func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	return st


static func _triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	for v: Vector3 in [a, b, c]:
		st.add_vertex(v)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_triangle(st, a, b, c)
	_triangle(st, a, c, d)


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
