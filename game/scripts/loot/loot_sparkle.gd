class_name LootSparkle
extends Node3D
## Glitzern einer Leiche mit eigener Beute (Ticket #38), Graubox-Platzhalter:
## ein flacher, pulsierender Ring am Boden und drei kleine Funken, die
## darüber kreisen und auf- und absteigen. Rein lokal: PlayerLoot hängt es
## beim Besitzer an die Leiche, solange sie für ihn Beute hat; mit der Leiche
## verschwindet es. Farbe aus dem Theme (UnitColors „loot_sparkle“), nicht
## aus dem Code.

## Ring etwas größer als der Körper der Leiche, knapp über dem Boden.
const RING_MARGIN := 0.35
const RING_LIFT := 0.06
const RING_THICKNESS := 0.12
## Funken: Anzahl, Größe, Umlaufzeit in Sekunden, Höhe des Auf und Ab.
const SPARK_COUNT := 3
const SPARK_RADIUS := 0.07
const SPARK_PERIOD := 2.4
const SPARK_HEIGHT := 0.6
## Pulsieren des Rings (Sekunden je Takt, kleinster Anteil der Deckkraft).
const PULSE_PERIOD := 1.2
const PULSE_MIN := 0.35

var _ring: MeshInstance3D = null
var _ring_material: StandardMaterial3D = null
var _sparks: Array[MeshInstance3D] = []
var _radius := 0.8
var _time := 0.0


func _ready() -> void:
	top_level = true
	var unit := get_parent() as Unit
	if unit != null:
		_radius = unit.get_body_radius() + RING_MARGIN
	var color := UnitColors.loot_sparkle_color()
	_ring_material = _material(color)
	var torus := TorusMesh.new()
	torus.inner_radius = 1.0 - RING_THICKNESS
	torus.outer_radius = 1.0
	torus.rings = 48
	torus.ring_segments = 6
	torus.material = _ring_material
	_ring = MeshInstance3D.new()
	_ring.name = "Ring"
	_ring.mesh = torus
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.scale = Vector3(_radius, 0.3, _radius)
	_ring.position = Vector3.UP * RING_LIFT
	add_child(_ring)
	var sphere := SphereMesh.new()
	sphere.radius = SPARK_RADIUS
	sphere.height = SPARK_RADIUS * 2.0
	sphere.radial_segments = 8
	sphere.rings = 4
	sphere.material = _material(color)
	for i in SPARK_COUNT:
		var spark := MeshInstance3D.new()
		spark.name = "Spark%d" % i
		spark.mesh = sphere
		spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(spark)
		_sparks.append(spark)
	_follow()
	_animate()


func _process(delta: float) -> void:
	_time += delta
	_follow()
	_animate()


## An der Leiche bleiben (top_level, damit das Umkippen des Modells nicht mitdreht).
func _follow() -> void:
	var unit := get_parent() as Node3D
	if unit != null:
		global_transform = Transform3D(Basis.IDENTITY, unit.global_position)


func _animate() -> void:
	var pulse := PULSE_MIN + (1.0 - PULSE_MIN) * (0.5 + 0.5 * sin(TAU * _time / PULSE_PERIOD))
	var color := _ring_material.albedo_color
	color.a = pulse * UnitColors.loot_sparkle_color().a
	_ring_material.albedo_color = color
	for i in _sparks.size():
		var phase := TAU * (_time / SPARK_PERIOD + float(i) / float(_sparks.size()))
		var radius := _radius * 0.7
		_sparks[i].position = Vector3(cos(phase) * radius,
				0.25 + SPARK_HEIGHT * (0.5 + 0.5 * sin(phase * 2.0)), sin(phase) * radius)


static func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	material.no_depth_test = false
	return material
