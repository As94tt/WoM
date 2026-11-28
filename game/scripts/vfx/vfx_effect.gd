class_name VfxEffect
extends Node3D
## Ein laufender Zaubereffekt (Ticket #77): baut aus einer Liste von
## VfxLayer-Bausteinen die Knoten (GPUParticles3D, Decal, Band) und entfernt
## sich selbst, wenn alles abgespielt ist. Schleifen (one_shot = false)
## laufen, bis stop() gerufen wird (Zauberzeit zu Ende, Aura weg).
##
## Erzeugt nur über Vfx (Autoload, scripts/vfx/vfx_manager.gd), das Farben,
## Materialien, „Effekte reduzieren“ und die Partikel-Obergrenze verwaltet.
## Rein lokal: wird auf jeder Instanz aus denselben Ereignissen gebaut,
## nichts davon wird übertragen.

## Nach stop(): so lange blenden Böden und Bänder aus (Sekunden).
const FADE_OUT_TIME := 0.35

## Einstellungen beim Erzeugen (siehe Vfx.play):
## palette, scale, body_height, body_radius, default_anchor, caster, ability,
## radius, stacks, max_stacks, beam_from (Node3D), beam_to (Node3D),
## beam_to_height. Band ohne beam_from: von beam_to + offset (Blitz von oben).
var options: Dictionary = {}

var _layers: Array[VfxLayer] = []
## Je Baustein: {layer, node, kind, start, life, started, base_amount}
var _parts: Array[Dictionary] = []
var _age := 0.0
var _stopped_at := -1.0
var _end_time := 0.0
var _looping := false
var _granted := 0


func setup(layers: Array, opts: Dictionary) -> void:
	options = opts
	for layer in layers:
		if layer is VfxLayer and (layer as VfxLayer).texture != null:
			_layers.append(layer)


func get_part_count() -> int:
	return _parts.size()


## Partikel, die dieser Effekt von der Obergrenze belegt.
func get_particle_count() -> int:
	return _granted


func _ready() -> void:
	for layer in _layers:
		_build(layer)
	if _parts.is_empty():
		queue_free()


func _exit_tree() -> void:
	if _granted > 0:
		Vfx.release_particles(_granted)
		_granted = 0


## Schleifen beenden; der Effekt verschwindet, wenn alles ausgelaufen ist.
func stop() -> void:
	if _stopped_at >= 0.0:
		return
	_stopped_at = _age
	var longest := 0.0
	for part in _parts:
		var node: Node = part["node"]
		if node is GPUParticles3D:
			(node as GPUParticles3D).emitting = false
			longest = maxf(longest, (node as GPUParticles3D).lifetime)
		else:
			longest = maxf(longest, FADE_OUT_TIME)
	_end_time = _age + longest + 0.1
	_looping = false


## Effekt vom Träger lösen und in der Welt auslaufen lassen (z. B. die Spur
## eines Projektils, das gerade getroffen hat).
func detach_and_stop() -> void:
	var keep := global_transform
	var container := Vfx.get_world_container()
	if container != null and get_parent() != container:
		get_parent().remove_child(self)
		container.add_child(self)
		global_transform = keep
	# Kopf (am Träger hängende Partikel) sofort ausblenden, Spuren auslaufen lassen.
	for part in _parts:
		var node: Node = part["node"]
		if node is GPUParticles3D and (node as GPUParticles3D).local_coords:
			(node as Node3D).visible = false
	stop()


## Stapel einer Aura: Bausteine mit scales_with_stacks zeigen mehr Partikel.
func set_stacks(stacks: int, max_stacks: int) -> void:
	options["stacks"] = stacks
	options["max_stacks"] = max_stacks
	for part in _parts:
		var layer: VfxLayer = part["layer"]
		var node: Node = part["node"]
		if layer.scales_with_stacks and node is GPUParticles3D:
			(node as GPUParticles3D).amount_ratio = _stack_ratio()


func _stack_ratio() -> float:
	var max_stacks := maxi(1, int(options.get("max_stacks", 1)))
	var stacks := clampi(int(options.get("stacks", 1)), 1, max_stacks)
	return float(stacks) / float(max_stacks)


func _process(delta: float) -> void:
	_age += delta
	var all_done := true
	for part in _parts:
		var layer: VfxLayer = part["layer"]
		var node: Node3D = part["node"]
		if not bool(part["started"]):
			if _age >= float(part["start"]) and _stopped_at < 0.0:
				part["started"] = true
				node.visible = true
				if node is GPUParticles3D:
					(node as GPUParticles3D).restart()
					(node as GPUParticles3D).emitting = true
			else:
				if _stopped_at < 0.0:
					all_done = false
				continue
		var t := _age - float(part["start"])
		var life := float(part["life"])
		match int(part["kind"]):
			VfxLayer.Kind.GROUND:
				_update_ground(part, node as Decal, layer, t, life)
			VfxLayer.Kind.BEAM:
				_update_beam(part, node as MeshInstance3D, layer, t, life)
		if not layer.one_shot or t < life + 0.05:
			all_done = false
	if _stopped_at >= 0.0:
		if _age >= _end_time:
			queue_free()
	elif all_done and not _looping:
		queue_free()


# --- Aufbau ------------------------------------------------------------------

func _build(layer: VfxLayer) -> void:
	var node: Node3D = null
	match layer.kind:
		VfxLayer.Kind.PARTICLES:
			node = _build_particles(layer)
		VfxLayer.Kind.GROUND:
			node = _build_ground(layer)
		VfxLayer.Kind.BEAM:
			node = _build_beam(layer)
	if node == null:
		return
	node.position = _anchor_position(layer) + layer.offset * _scale()
	node.visible = layer.delay <= 0.0
	add_child(node)
	if not layer.one_shot:
		_looping = true
	var life := layer.get_lifetime()
	if layer.kind == VfxLayer.Kind.PARTICLES:
		# Ohne Explosivität verteilt sich das Entstehen über eine Lebensdauer.
		life *= 2.0 - layer.explosiveness
	_parts.append({"layer": layer, "node": node, "kind": layer.kind, "start": layer.delay,
			"life": life, "started": false})


func _scale() -> float:
	return float(options.get("scale", 1.0))


func _palette() -> StringName:
	return StringName(options.get("palette", &"physisch"))


func _anchor_position(layer: VfxLayer) -> Vector3:
	var anchor := layer.anchor
	if anchor == VfxLayer.Anchor.AUTO:
		anchor = int(options.get("default_anchor", VfxLayer.Anchor.FEET)) as VfxLayer.Anchor
	var height := float(options.get("body_height", 0.0))
	match anchor:
		VfxLayer.Anchor.CHEST:
			return Vector3.UP * height * 0.6
		VfxLayer.Anchor.HEAD:
			return Vector3.UP * height
	return Vector3.ZERO


## Größe in Metern: bei size_key aus faehigkeitswerte.csv (als Radius), bei
## Flächen der Radius der Fläche, sonst size.
func _layer_size(layer: VfxLayer) -> float:
	var radius := float(options.get("radius", 0.0))
	if layer.size_key != "":
		var ability: AbilityData = options.get("ability")
		if ability != null:
			var caster: Unit = options.get("caster")
			var value := ability.get_number_for(caster if is_instance_valid(caster) else null, layer.size_key)
			if value > 0.0:
				return value * 2.0 * layer.size_factor
	elif radius > 0.0 and layer.kind == VfxLayer.Kind.GROUND:
		return radius * 2.0 * layer.size_factor
	if layer.kind == VfxLayer.Kind.PARTICLES and layer.facing == VfxLayer.Facing.FLAT:
		return layer.size * _scale() + _body_radius() * 2.0
	return layer.size * _scale()


func _body_radius() -> float:
	return float(options.get("body_radius", 0.0))


func _build_particles(layer: VfxLayer) -> GPUParticles3D:
	var amount := layer.amount
	if layer.scales_with_stacks:
		amount *= maxi(1, int(options.get("max_stacks", 1)))
	amount = Vfx.request_particles(amount, layer)
	if amount <= 0:
		return null
	_granted += amount
	var particles := GPUParticles3D.new()
	particles.name = "Vfx_%s" % layer.texture.resource_path.get_file().get_basename()
	particles.amount = amount
	particles.lifetime = layer.get_lifetime()
	particles.one_shot = layer.one_shot
	particles.explosiveness = layer.explosiveness
	particles.randomness = 0.25 if layer.amount > 1 else 0.0
	particles.local_coords = layer.local_coords
	particles.emitting = false
	# Je Bild emittieren (nicht 30 Hz), sonst reißen Schweife schneller
	# Projektile in einzelne Flecken auf.
	particles.fixed_fps = 0
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.draw_order = GPUParticles3D.DRAW_ORDER_VIEW_DEPTH if layer.blend == VfxLayer.Blend.MIX \
			else GPUParticles3D.DRAW_ORDER_INDEX
	var reach := maxf(4.0, layer.velocity * particles.lifetime + _layer_size(layer) * 2.0)
	particles.visibility_aabb = AABB(Vector3.ONE * -reach, Vector3.ONE * reach * 2.0)
	particles.draw_pass_1 = Vfx.get_quad(layer.facing == VfxLayer.Facing.FLAT)
	particles.material_override = Vfx.get_material(layer)
	var color := Vfx.get_palette().get_color(_palette(), layer.color_role)
	var extra := _body_radius() if layer.emission_radius > 0.0 else 0.0
	particles.process_material = Vfx.get_process_material(layer, color, _layer_size(layer), extra)
	if _body_radius() > 0.0 and layer.facing != VfxLayer.Facing.FLAT:
		particles.set_instance_shader_parameter(&"camera_pull", _body_radius() + 0.1)
	if layer.scales_with_stacks:
		particles.amount_ratio = _stack_ratio()
	return particles


func _build_ground(layer: VfxLayer) -> Decal:
	var decal := Decal.new()
	var diameter := _layer_size(layer)
	decal.size = Vector3(diameter, 1.6, diameter)
	decal.position = Vector3.UP * 0.2
	decal.texture_albedo = layer.texture
	var color := Vfx.get_palette().get_color(_palette(), layer.color_role)
	decal.modulate = Color(color.r, color.g, color.b, 0.0)
	decal.upper_fade = 0.15
	decal.lower_fade = 0.6
	decal.normal_fade = 0.4
	if layer.blend == VfxLayer.Blend.ADD:
		# Farbiger Ring auf dem Boden plus Leuchten (Emission), damit er auf
		# hellem und dunklem Boden gleich gut lesbar ist.
		decal.texture_emission = layer.texture
		decal.emission_energy = layer.brightness * 0.6
		decal.albedo_mix = lerpf(0.5, 1.0, layer.occlusion)
	else:
		decal.albedo_mix = 1.0
	decal.rotation.y = deg_to_rad(layer.rotation_base + randf_range(-layer.rotation_range, layer.rotation_range))
	decal.set_meta(&"diameter", diameter)
	decal.set_meta(&"base_color", color)
	return decal


func _update_ground(part: Dictionary, decal: Decal, layer: VfxLayer, t: float, life: float) -> void:
	var diameter := float(decal.get_meta(&"diameter", 1.0))
	var color: Color = decal.get_meta(&"base_color", Color.WHITE)
	var k := clampf(t / maxf(life, 0.01), 0.0, 1.0)
	var a := layer.alpha
	if layer.one_shot:
		a *= _alpha_at(layer.alpha_curve, k)
		var s := _scale_at(layer.scale_curve, k)
		decal.size = Vector3(diameter * s, decal.size.y, diameter * s)
	else:
		a *= clampf(t / 0.25, 0.0, 1.0)
		if layer.scale_curve == VfxLayer.ScaleCurve.EXPAND or layer.scale_curve == VfxLayer.ScaleCurve.POP:
			var s := _scale_at(layer.scale_curve, clampf(t / 0.4, 0.0, 1.0))
			decal.size = Vector3(diameter * s, decal.size.y, diameter * s)
	if _stopped_at >= 0.0:
		a *= clampf(1.0 - (_age - _stopped_at) / FADE_OUT_TIME, 0.0, 1.0)
	if layer.spin != 0.0:
		decal.rotation.y += deg_to_rad(layer.spin) * get_process_delta_time()
	decal.modulate = Color(color.r, color.g, color.b, a)
	part["alpha"] = a


func _build_beam(layer: VfxLayer) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = Vfx.get_quad(false)
	mesh.material_override = Vfx.get_beam_material(layer)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.top_level = true
	var color := Vfx.get_palette().get_color(_palette(), layer.color_role)
	mesh.set_meta(&"base_color", color)
	mesh.set_instance_shader_parameter(&"tint", Color(color.r, color.g, color.b, 0.0))
	return mesh


func _update_beam(_part: Dictionary, mesh: MeshInstance3D, layer: VfxLayer, t: float, life: float) -> void:
	var from := global_position + Vector3.UP * float(options.get("body_height", 1.8)) * 0.6
	var to := from + Vector3.FORWARD
	var target: Node3D = options.get("beam_to")
	if is_instance_valid(target):
		to = target.global_position + Vector3.UP * float(options.get("beam_to_height", 1.0))
	var source: Node3D = options.get("beam_from")
	if is_instance_valid(source):
		from = source.global_position
	elif layer.offset != Vector3.ZERO:
		from = to + layer.offset * _scale()
	var axis := to - from
	var length := axis.length()
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if length < 0.05 or camera == null:
		mesh.visible = false
		return
	var mid := (from + to) * 0.5
	var to_cam := (camera.global_position - mid).normalized()
	var side := axis.cross(to_cam)
	if side.length() < 0.001:
		side = camera.global_basis.x
	var width := layer.size * _scale()
	var x := side.normalized() * width
	var z := x.cross(axis).normalized()
	mesh.global_transform = Transform3D(Basis(x, axis, z), mid)
	var k := clampf(t / maxf(life, 0.01), 0.0, 1.0)
	var a := layer.alpha * (_alpha_at(layer.alpha_curve, k) if layer.one_shot else 1.0)
	if _stopped_at >= 0.0:
		a *= clampf(1.0 - (_age - _stopped_at) / FADE_OUT_TIME, 0.0, 1.0)
	# Zucken: Helligkeit springt (Blitz), sanft bei anderen.
	a *= randf_range(0.55, 1.0) if layer.noise_strength > 0.0 else 1.0
	var color: Color = mesh.get_meta(&"base_color", Color.WHITE)
	mesh.set_instance_shader_parameter(&"tint", Color(color.r, color.g, color.b, a))


static func _alpha_at(curve: VfxLayer.AlphaCurve, k: float) -> float:
	match curve:
		VfxLayer.AlphaCurve.FADE_IN_OUT:
			if k < 0.15:
				return k / 0.15
			if k > 0.7:
				return (1.0 - k) / 0.3
			return 1.0
		VfxLayer.AlphaCurve.FLASH:
			return pow(1.0 - k, 2.0)
		VfxLayer.AlphaCurve.CONSTANT:
			return 1.0
	return 1.0 - k


static func _scale_at(curve: VfxLayer.ScaleCurve, k: float) -> float:
	match curve:
		VfxLayer.ScaleCurve.GROW:
			return lerpf(0.4, 1.0, k)
		VfxLayer.ScaleCurve.SHRINK:
			return lerpf(1.0, 0.2, k)
		VfxLayer.ScaleCurve.POP:
			return minf(1.0, 0.3 + k * 4.0)
		VfxLayer.ScaleCurve.EXPAND:
			return lerpf(0.15, 1.0, 1.0 - pow(1.0 - k, 3.0))
	return 1.0
