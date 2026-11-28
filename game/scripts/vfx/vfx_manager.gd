extends Node
## Autoload „Vfx“ (Ticket #77): zentrale Stelle der Zaubereffekte.
##
## - Hängt an jede Einheit einen UnitVfx-Knoten (Wirken, Treffer, Zustände;
##   siehe scripts/vfx/unit_vfx.gd).
## - Erzeugt VfxEffect-Knoten (play) mit Farben aus data/vfx/farben.tres,
##   gemeinsamen Materialien (Shader in game/assets/vfx/shaders/) und
##   Prozessmaterialien je Baustein.
## - „Effekte reduzieren“ (GameSettings, Spielmenü): weniger Partikel, keine
##   Nebeneffekte (optional), kein Bildschirmwackeln. Warnflächen (essential)
##   bleiben immer.
## - Obergrenze gleichzeitiger Partikel (spielkonstanten.csv:
##   vfx_partikel_max, vfx_partikel_max_reduziert); darüber fallen Nebeneffekte
##   weg und andere werden gekürzt. Effekte leben kurz und entfernen sich
##   selbst (kein Pool nötig).
##
## Netzwerk: Es wird nichts übertragen. Jede Instanz baut die Effekte aus den
## Ereignissen, die sie ohnehin bekommt (CastSync, Projektile und Flächen vom
## EffectSpawner, Aura-Stand von UnitCombat). Ohne Fenster (--headless, Tests)
## entstehen keine Effekte.

const PALETTE_PATH := "res://data/vfx/farben.tres"
const SHADER_ADD := "res://assets/vfx/shaders/vfx_add.gdshader"
const SHADER_MIX := "res://assets/vfx/shaders/vfx_mix.gdshader"
const UNIT_VFX_NAME := "UnitVfx"

## Für Tests: Effekte auch ohne Fenster bauen.
var force_enabled := false

var _palette: VfxPalette = null
var _active_particles := 0
var _materials: Dictionary = {}
var _beam_materials: Dictionary = {}
var _process_materials: Dictionary = {}
var _quads: Dictionary = {}
var _scale_curves: Dictionary = {}
var _alpha_ramps: Dictionary = {}
var _container: Node3D = null
var _shader_add: Shader = null
var _shader_mix: Shader = null


func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)


func _exit_tree() -> void:
	# Zwischenspeicher vor dem Herunterfahren des RenderingServers freigeben.
	_materials.clear()
	_beam_materials.clear()
	_process_materials.clear()
	_quads.clear()
	_scale_curves.clear()
	_alpha_ramps.clear()


## Effekte werden gebaut (Fenster vorhanden oder für Tests erzwungen).
func is_enabled() -> bool:
	return force_enabled or DisplayServer.get_name() != "headless"


func is_reduced() -> bool:
	return GameSettings.is_effects_reduced()


func get_palette() -> VfxPalette:
	if _palette == null:
		_palette = load(PALETTE_PATH) as VfxPalette
		if _palette == null:
			_palette = VfxPalette.new()
	return _palette


## Behälter für Effekte in der Welt (Treffer, auslaufende Spuren).
func get_world_container() -> Node3D:
	if not is_instance_valid(_container):
		_container = Node3D.new()
		_container.name = "VfxWorld"
		add_child(_container)
	return _container


## Effekt aus layers erzeugen. parent = Träger (Effekt folgt ihm), sonst in
## der Welt an xform. Gibt den Effekt zurück (oder null, wenn nichts entsteht).
func play(layers: Array, opts: Dictionary, parent: Node3D = null, xform := Transform3D.IDENTITY) -> VfxEffect:
	if not is_enabled() or layers.is_empty():
		return null
	var effect := VfxEffect.new()
	effect.name = "VfxEffect"
	effect.setup(layers, opts)
	if parent != null and is_instance_valid(parent) and parent.is_inside_tree():
		parent.add_child(effect)
		effect.transform = xform
	else:
		get_world_container().add_child(effect)
		effect.global_transform = xform
	return effect


## Farbschema eines Sets für einen Wirker (palette_from_ability: Schema der
## aktuellen Variante dieser Fähigkeit beim Wirker).
func resolve_palette(vfx: VfxSet, caster: Unit) -> StringName:
	if vfx == null:
		return get_palette().fallback
	if vfx.palette_from_ability != &"" and caster != null and is_instance_valid(caster):
		var base := GameData.get_ability(vfx.palette_from_ability)
		if base != null:
			var variant := base.get_replacement_for(caster)
			if variant != null and variant.vfx != null:
				return variant.vfx.palette
	return vfx.palette


## Wirkt die Fähigkeit über ein Projektil (Treffereffekt kommt dann vom Projektil)?
static func ability_has_projectile(ability: AbilityData) -> bool:
	if ability == null:
		return false
	for effect in ability.effects:
		if effect is ProjectileEffect:
			return true
	return false


# --- Obergrenze --------------------------------------------------------------

## Fragt Partikel für einen Baustein an; Rückgabe = erlaubte Anzahl (0 = keine).
func request_particles(amount: int, layer: VfxLayer) -> int:
	var n := maxi(1, amount)
	var reduced := is_reduced()
	if reduced and not layer.essential:
		if layer.optional:
			return 0
		n = maxi(1, roundi(n * Data.konstante(&"vfx_reduziert_anteil", 0.35)))
	var cap := int(Data.konstante(&"vfx_partikel_max_reduziert", 1200.0) if reduced \
			else Data.konstante(&"vfx_partikel_max", 3000.0))
	if not layer.essential and _active_particles + n > cap:
		var room := cap - _active_particles
		if room <= 0 or layer.optional:
			return 0
		n = mini(n, room)
	_active_particles += n
	return n


func release_particles(amount: int) -> void:
	_active_particles = maxi(0, _active_particles - amount)


func get_active_particles() -> int:
	return _active_particles


# --- Bildschirmwackeln -------------------------------------------------------

## Kurzes Wackeln der eigenen Kamera (nur ohne „Effekte reduzieren“).
func shake(strength: float) -> void:
	if strength <= 0.0 or is_reduced() or not is_enabled():
		return
	var player := Unit.local_player(get_tree())
	if player == null:
		return
	for node in player.find_children("*", "PlayerCamera", true, false):
		(node as PlayerCamera).shake(strength * Data.konstante(&"vfx_wackeln_staerke", 0.12),
				Data.konstante(&"vfx_wackeln_dauer", 0.25))


# --- Materialien -------------------------------------------------------------

func get_quad(flat: bool) -> QuadMesh:
	if not _quads.has(flat):
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		quad.orientation = PlaneMesh.FACE_Y if flat else PlaneMesh.FACE_Z
		_quads[flat] = quad
	return _quads[flat]


func get_material(layer: VfxLayer) -> ShaderMaterial:
	var key := layer.get_instance_id()
	if _materials.has(key):
		return _materials[key]
	var material := _make_material(layer)
	material.set_shader_parameter(&"billboard_mode",
			0 if layer.facing == VfxLayer.Facing.FLAT else (2 if layer.facing == VfxLayer.Facing.VELOCITY else 1))
	material.set_shader_parameter(&"use_particle_anim", true)
	material.set_shader_parameter(&"anim_loop", layer.is_loop_flipbook())
	# Flache Partikel liegen knapp über dem Boden: ohne weiches Ausblenden.
	material.set_shader_parameter(&"soft_distance", 0.0 if layer.facing == VfxLayer.Facing.FLAT else 0.35)
	_materials[key] = material
	return material


## Material für ein Band (ohne Partikel: Flipbook über die Zeit, Farbe je Knoten).
func get_beam_material(layer: VfxLayer) -> ShaderMaterial:
	var key := layer.get_instance_id()
	if _beam_materials.has(key):
		return _beam_materials[key]
	var material := _make_material(layer)
	material.set_shader_parameter(&"billboard_mode", 0)
	material.set_shader_parameter(&"use_particle_anim", false)
	material.set_shader_parameter(&"frame_fps", layer.get_fps())
	material.set_shader_parameter(&"soft_distance", 0.0)
	_beam_materials[key] = material
	return material


func _make_material(layer: VfxLayer) -> ShaderMaterial:
	if _shader_add == null:
		_shader_add = load(SHADER_ADD) as Shader
		_shader_mix = load(SHADER_MIX) as Shader
	var material := ShaderMaterial.new()
	material.shader = _shader_add if layer.blend == VfxLayer.Blend.ADD else _shader_mix
	material.set_shader_parameter(&"tex", layer.texture)
	var grid := layer.get_grid()
	material.set_shader_parameter(&"h_frames", grid.x)
	material.set_shader_parameter(&"v_frames", grid.y)
	material.set_shader_parameter(&"brightness", layer.brightness)
	material.set_shader_parameter(&"hot_core", layer.hot_core)
	material.set_shader_parameter(&"texture_rotation", layer.texture_rotation)
	if layer.blend == VfxLayer.Blend.ADD:
		material.set_shader_parameter(&"occlusion", layer.occlusion)
	if layer.noise != null and layer.noise_strength > 0.0:
		material.set_shader_parameter(&"noise_tex", layer.noise)
		material.set_shader_parameter(&"noise_strength", layer.noise_strength)
		material.set_shader_parameter(&"noise_scale", layer.noise_scale)
		material.set_shader_parameter(&"noise_scroll", layer.noise_scroll)
	# Rendering-Reihenfolge: deckende Effekte (Rauch) vor leuchtenden.
	material.render_priority = 1 if layer.blend == VfxLayer.Blend.ADD else 0
	return material


## extra_radius: kommt zum Entstehungsradius dazu (Körperradius der Einheit).
func get_process_material(layer: VfxLayer, color: Color, size: float, extra_radius := 0.0) -> ParticleProcessMaterial:
	var key := "%d|%s|%.3f|%.2f" % [layer.get_instance_id(), color.to_html(), size, extra_radius]
	if _process_materials.has(key):
		return _process_materials[key]
	var m := ParticleProcessMaterial.new()
	var dir := layer.direction.normalized() if layer.direction.length() > 0.001 else Vector3.UP
	m.direction = dir
	m.spread = layer.spread
	m.initial_velocity_min = layer.velocity * (1.0 - layer.velocity_random)
	m.initial_velocity_max = layer.velocity
	m.gravity = layer.gravity
	m.damping_min = layer.damping
	m.damping_max = layer.damping
	var radius := layer.emission_radius + extra_radius
	if layer.emission_radius > 0.0:
		if layer.emission_ring:
			m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
			m.emission_ring_axis = Vector3.UP
			m.emission_ring_radius = radius
			m.emission_ring_inner_radius = radius * 0.85
			m.emission_ring_height = 0.05
		elif extra_radius > 0.0:
			# Um den Körper: Kugelschale statt Vollkugel.
			m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE_SURFACE
			m.emission_sphere_radius = radius
		else:
			m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			m.emission_sphere_radius = radius
	m.scale_min = size * (1.0 - layer.size_random)
	m.scale_max = size
	m.scale_curve = _scale_curve(layer.scale_curve)
	m.color = Color(color.r, color.g, color.b, layer.alpha)
	m.color_ramp = _alpha_ramp(layer.alpha_curve)
	m.angle_min = layer.rotation_base - layer.rotation_range
	m.angle_max = layer.rotation_base + layer.rotation_range
	m.angular_velocity_min = -layer.spin
	m.angular_velocity_max = layer.spin
	if layer.facing == VfxLayer.Facing.FLAT:
		m.particle_flag_rotate_y = true
	elif layer.facing == VfxLayer.Facing.VELOCITY and (layer.velocity > 0.0 or layer.gravity != Vector3.ZERO):
		m.particle_flag_align_y = true
	if layer.is_flipbook():
		var loops := maxf(0.01, layer.flipbook_loops) if layer.is_loop_flipbook() else 1.0
		m.anim_speed_min = loops
		m.anim_speed_max = loops
		if layer.is_loop_flipbook():
			m.anim_offset_min = 0.0
			m.anim_offset_max = 1.0
	m.lifetime_randomness = 0.25 if layer.amount > 1 else 0.0
	_process_materials[key] = m
	return m


func _scale_curve(preset: VfxLayer.ScaleCurve) -> CurveTexture:
	if _scale_curves.has(preset):
		return _scale_curves[preset]
	var curve := Curve.new()
	match preset:
		VfxLayer.ScaleCurve.GROW:
			curve.add_point(Vector2(0.0, 0.4))
			curve.add_point(Vector2(1.0, 1.0))
		VfxLayer.ScaleCurve.SHRINK:
			curve.add_point(Vector2(0.0, 1.0))
			curve.add_point(Vector2(1.0, 0.15))
		VfxLayer.ScaleCurve.POP:
			curve.add_point(Vector2(0.0, 0.3))
			curve.add_point(Vector2(0.2, 1.0))
			curve.add_point(Vector2(1.0, 0.9))
		VfxLayer.ScaleCurve.EXPAND:
			curve.add_point(Vector2(0.0, 0.15), 0.0, 3.0)
			curve.add_point(Vector2(0.5, 0.85))
			curve.add_point(Vector2(1.0, 1.0))
		_:
			curve.add_point(Vector2(0.0, 1.0))
			curve.add_point(Vector2(1.0, 1.0))
	var tex := CurveTexture.new()
	tex.curve = curve
	_scale_curves[preset] = tex
	return tex


func _alpha_ramp(preset: VfxLayer.AlphaCurve) -> GradientTexture1D:
	if _alpha_ramps.has(preset):
		return _alpha_ramps[preset]
	var gradient := Gradient.new()
	match preset:
		VfxLayer.AlphaCurve.FADE_IN_OUT:
			gradient.offsets = PackedFloat32Array([0.0, 0.15, 0.7, 1.0])
			gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
		VfxLayer.AlphaCurve.FLASH:
			gradient.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
			gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
		VfxLayer.AlphaCurve.CONSTANT:
			gradient.offsets = PackedFloat32Array([0.0, 0.9, 1.0])
			gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
		_:
			gradient.offsets = PackedFloat32Array([0.0, 0.1, 1.0])
			gradient.colors = PackedColorArray([Color(1, 1, 1, 0.6), Color.WHITE, Color(1, 1, 1, 0)])
	var tex := GradientTexture1D.new()
	tex.gradient = gradient
	_alpha_ramps[preset] = tex
	return tex


# --- Einheiten ---------------------------------------------------------------

func _on_node_added(node: Node) -> void:
	if node is Unit and is_enabled():
		_attach_unit_vfx.call_deferred(node)


func _attach_unit_vfx(unit: Unit) -> void:
	if not is_instance_valid(unit) or not unit.is_inside_tree() or unit.has_node(UNIT_VFX_NAME):
		return
	var watcher := UnitVfx.new()
	watcher.name = UNIT_VFX_NAME
	unit.add_child(watcher)
