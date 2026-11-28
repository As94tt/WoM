class_name UnitVfx
extends Node3D
## Zaubereffekte einer Einheit (Ticket #77), vom Autoload Vfx an jede Einheit
## gehängt. Liest nur Ereignisse, die jede Instanz ohnehin bekommt:
##
## - Zauberzeit/Kanalisieren: UnitCaster.get_cast_info() (beim Besitzer die
##   Vorhersage, sonst cast_state über CastSync) → Phase cast an den Händen.
## - Fertig gewirkt: UnitCaster.cast_ended (cast_end über CastSync) und
##   Sofort-Fähigkeiten: UnitCaster.instant_used (instant_cast über CastSync,
##   #63) → release, swing, beam, impact, ground.
## - Projektile zeigen Flug und Treffer selbst (Projectile), Flächen ihre
##   Zone (GroundArea).
## - Auren: UnitCombat.auras_changed (aura_state über den Synchronizer) →
##   Phase persistent des VfxSet der Aura, solange sie liegt, mit Stapeln.
##
## Angehängte Effekte (Wirken, Zustände) sind Kinder dieses Knotens und
## folgen der Sichtbarkeit des Modells (Tarnung).
##
## Netzwerk: nichts wird übertragen, alles ist lokale Darstellung.

## Hände ohne Skelett (Graubox-Kapsel): Abstand seitlich, Höhe (Anteil der
## Körpergröße) und nach vorn, in Metern.
const HAND_SIDE := 0.32
const HAND_HEIGHT := 0.62
const HAND_FORWARD := 0.5
## Knochen der Hände laut SkeletonProfileHumanoid (#59).
const HAND_BONES: Array[StringName] = [&"LeftHand", &"RightHand"]
## Abstand vor der Brust für Ausbrüche und Waffenspuren (Meter).
const FRONT_DISTANCE := 0.55
## Nach so vielen Sekunden steht der Wirker nach einem Schritt/Sprung.
const AFTER_MOVE_DELAY := 0.2

var _unit: Unit = null
var _caster: UnitCaster = null
var _combat: UnitCombat = null
## Wurzel für angehängte Effekte (dieser Knoten).
var _root: Node3D = null
var _hands: Array[Node3D] = [null, null]
var _cast_key := ""
var _cast_effects: Array[VfxEffect] = []
## Zuletzt laufender Zauber: {ability, target_path}.
var _last_cast: Dictionary = {}
## Aura-Schlüssel → VfxEffect.
var _aura_effects: Dictionary = {}


func _ready() -> void:
	_unit = get_parent() as Unit
	if _unit == null:
		queue_free()
		return
	_root = self
	_caster = _unit.get_caster_node()
	_combat = _unit.get_combat()
	if _caster != null:
		_caster.instant_used.connect(_on_instant_used)
		_caster.cast_ended.connect(_on_cast_ended)
	if _combat != null:
		_combat.auras_changed.connect(_update_auras)
		_update_auras.call_deferred()


func _process(_delta: float) -> void:
	if _unit == null or not is_instance_valid(_root):
		return
	var model := _unit.get_node_or_null(^"Model") as Node3D
	if model != null and _root.visible != model.visible:
		_root.visible = model.visible
	if _caster != null:
		_follow_cast()


## Effekte, die gerade an dieser Einheit hängen (für Tests).
func get_aura_effect_keys() -> Array:
	return _aura_effects.keys()


func is_casting_vfx() -> bool:
	return not _cast_effects.is_empty()


# --- Zauberzeit --------------------------------------------------------------

func _follow_cast() -> void:
	var info := _caster.get_cast_info()
	var key := CharacterAnimator.cast_key(info)
	if key == _cast_key:
		return
	_cast_key = key
	_stop_cast_effects()
	if key == "":
		return
	var ability: AbilityData = info["ability"]
	_last_cast = {"ability": ability, "target_path": info.get("target_path", NodePath())}
	if ability == null or ability.vfx == null or ability.vfx.cast.is_empty():
		return
	var palette := Vfx.resolve_palette(ability.vfx, _unit)
	for side in 2:
		var hand := _get_hand(side)
		var effect := Vfx.play(ability.vfx.cast, _options(ability.vfx, palette, ability), hand)
		if effect != null:
			_cast_effects.append(effect)


func _stop_cast_effects() -> void:
	for effect in _cast_effects:
		if is_instance_valid(effect):
			effect.stop()
	_cast_effects.clear()


func _on_cast_ended(result: int, ability_id: StringName) -> void:
	_stop_cast_effects()
	if result != UnitCaster.Result.DONE or _last_cast.is_empty():
		return
	var ability: AbilityData = _last_cast["ability"]
	if ability == null or ability.id != ability_id:
		return
	var path: Variant = _last_cast.get("target_path", NodePath())
	var target := Unit.from_path(get_tree(), path) if path is NodePath and path != NodePath() else null
	_last_cast = {}
	# Kanalisierte Zauber wirken je Tick (Projektile zeigen sich selbst).
	if _caster.get_cast_type(ability) == AbilityData.CastType.CHANNELED:
		return
	fire(ability, target)


func _on_instant_used(ability: AbilityData, target: Unit) -> void:
	fire(ability, target)


# --- Auslösen ----------------------------------------------------------------

## Fähigkeit wurde ausgelöst: Ausbruch, Waffenspur, Band, Treffer, Boden.
func fire(ability: AbilityData, target: Unit) -> void:
	if ability == null or ability.vfx == null or not Vfx.is_enabled() or not _unit.is_inside_tree():
		return
	var vfx := ability.vfx
	var palette := Vfx.resolve_palette(vfx, _unit)
	var opts := _options(vfx, palette, ability)
	if target == _unit:
		target = null
	var facing := _facing_to(target)
	if not vfx.release.is_empty():
		var at := _release_point(ability, facing)
		var release_opts := opts.duplicate()
		release_opts["default_anchor"] = VfxLayer.Anchor.FEET
		Vfx.play(vfx.release, release_opts, null, Transform3D(_yaw_basis(facing), at))
	if not vfx.swing.is_empty():
		var at := _chest() + facing * FRONT_DISTANCE
		var swing_opts := opts.duplicate()
		swing_opts["default_anchor"] = VfxLayer.Anchor.FEET
		Vfx.play(vfx.swing, swing_opts, null, Transform3D(_yaw_basis(facing), at))
	if not vfx.beam.is_empty() and target != null:
		var beam_opts := opts.duplicate()
		beam_opts["beam_from"] = _get_hand(1) if SpellAnimation.animates(ability) else _root
		beam_opts["beam_to"] = target
		beam_opts["beam_to_height"] = target.get_body_height() * 0.6
		Vfx.play(vfx.beam, beam_opts, null, Transform3D(Basis.IDENTITY, _unit.global_position))
	# Projektile zeigen Treffer selbst.
	if Vfx.ability_has_projectile(ability):
		return
	var delay := vfx.impact_delay
	if vfx.impact_at == VfxSet.ImpactAt.CASTER_AFTER_MOVE:
		delay = maxf(delay, AFTER_MOVE_DELAY)
	if delay > 0.0:
		var target_ref: WeakRef = weakref(target) if target != null else null
		get_tree().create_timer(delay).timeout.connect(func() -> void:
			if not is_instance_valid(self) or not is_inside_tree():
				return
			var t: Unit = target_ref.get_ref() if target_ref != null else null
			_impact(ability, t, opts))
	else:
		_impact(ability, target, opts)


func _impact(ability: AbilityData, target: Unit, opts: Dictionary) -> void:
	var vfx := ability.vfx
	var at_caster := vfx.impact_at == VfxSet.ImpactAt.CASTER or vfx.impact_at == VfxSet.ImpactAt.CASTER_AFTER_MOVE \
			or (vfx.impact_at == VfxSet.ImpactAt.AUTO and target == null)
	var where: Unit = _unit if at_caster or target == null or not is_instance_valid(target) else target
	var dir := (where.global_position - _unit.global_position)
	dir.y = 0.0
	if dir.length() < 0.01:
		dir = _unit.get_facing()
	var xform := Transform3D(_yaw_basis(dir.normalized()), where.global_position)
	var impact_opts := opts.duplicate()
	impact_opts["body_height"] = where.get_body_height()
	impact_opts["body_radius"] = where.get_body_radius()
	impact_opts["default_anchor"] = VfxLayer.Anchor.CHEST
	impact_opts["beam_to"] = where
	impact_opts["beam_to_height"] = 0.0
	Vfx.play(vfx.impact, impact_opts, null, xform)
	var ground_opts := opts.duplicate()
	ground_opts["body_height"] = where.get_body_height()
	ground_opts["default_anchor"] = VfxLayer.Anchor.FEET
	Vfx.play(vfx.ground, ground_opts, null, xform)
	if vfx.shake > 0.0 and _unit == Unit.local_player(get_tree()):
		Vfx.shake(vfx.shake)


# --- Auren -------------------------------------------------------------------

func _update_auras() -> void:
	if _combat == null or not is_instance_valid(_root) or not Vfx.is_enabled():
		return
	var wanted: Dictionary = {}
	for inst in _combat.get_auras():
		if inst.data == null or inst.data.vfx == null or inst.data.vfx.persistent.is_empty():
			continue
		var key := "%s|%s" % [inst.data.id, inst.caster_path]
		wanted[key] = inst
	for key: String in _aura_effects.keys():
		if not wanted.has(key):
			var old: VfxEffect = _aura_effects[key]
			if is_instance_valid(old):
				old.stop()
			_aura_effects.erase(key)
	for key: String in wanted:
		var inst: AuraInstance = wanted[key]
		var effect: VfxEffect = _aura_effects.get(key)
		if effect != null and is_instance_valid(effect):
			effect.set_stacks(inst.stacks, _max_stacks(inst))
			continue
		var caster := Unit.from_path(get_tree(), inst.caster_path) if inst.caster_path != NodePath() else null
		var vfx := inst.data.vfx
		var opts := _options(vfx, Vfx.resolve_palette(vfx, caster), null)
		opts["default_anchor"] = VfxLayer.Anchor.CHEST
		opts["body_radius"] = _unit.get_body_radius()
		opts["stacks"] = inst.stacks
		opts["max_stacks"] = _max_stacks(inst)
		effect = Vfx.play(vfx.persistent, opts, _root)
		if effect != null:
			_aura_effects[key] = effect


func _max_stacks(inst: AuraInstance) -> int:
	var caster := Unit.from_path(get_tree(), inst.caster_path) if inst.caster_path != NodePath() else null
	return maxi(1, inst.data.get_max_stacks(caster))


# --- Hilfen ------------------------------------------------------------------

func _options(vfx: VfxSet, palette: StringName, ability: AbilityData) -> Dictionary:
	return {"palette": palette, "scale": vfx.scale, "body_height": _unit.get_body_height(),
			"default_anchor": VfxLayer.Anchor.FEET, "caster": _unit, "ability": ability}


func _chest() -> Vector3:
	return _unit.global_position + Vector3.UP * _unit.get_body_height() * 0.6


func _facing_to(target: Unit) -> Vector3:
	if target != null and is_instance_valid(target):
		var dir := target.global_position - _unit.global_position
		dir.y = 0.0
		if dir.length() > 0.05:
			return dir.normalized()
	return _unit.get_facing()


## Basis mit -Z in Richtung dir (waagrecht).
static func _yaw_basis(dir: Vector3) -> Basis:
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length() < 0.001:
		return Basis.IDENTITY
	return Basis.looking_at(flat.normalized(), Vector3.UP)


## Ausbruch: Zauber an der Hand (Animation „Loslassen“), sonst vor der Brust.
func _release_point(ability: AbilityData, facing: Vector3) -> Vector3:
	if SpellAnimation.animates(ability):
		var hand := _get_hand(1)
		if hand != null and hand.is_inside_tree():
			return hand.global_position
	return _chest() + facing * FRONT_DISTANCE * 0.6


## Anker einer Hand (0 = links, 1 = rechts): Knochen des Modells (#59, #63),
## ohne Skelett ein fester Punkt vor der Kapsel.
func _get_hand(side: int) -> Node3D:
	var current := _hands[side]
	if current != null and is_instance_valid(current) and current.is_inside_tree():
		# Kapsel-Anker gegen Knochen tauschen, sobald das Modell da ist.
		if current is BoneAttachment3D or _find_skeleton() == null:
			return current
		current.queue_free()
	var skeleton := _find_skeleton()
	var hand: Node3D = null
	if skeleton != null and skeleton.find_bone(HAND_BONES[side]) >= 0:
		var attach := BoneAttachment3D.new()
		attach.name = "Vfx%s" % HAND_BONES[side]
		attach.bone_name = HAND_BONES[side]
		skeleton.add_child(attach)
		hand = attach
	else:
		hand = Node3D.new()
		hand.name = "VfxHand%d" % side
		var sign := -1.0 if side == 0 else 1.0
		hand.position = Vector3(HAND_SIDE * sign, _unit.get_body_height() * HAND_HEIGHT, -HAND_FORWARD)
		if is_instance_valid(_root) and _root.is_inside_tree():
			_root.add_child(hand)
		else:
			_unit.add_child(hand)
	_hands[side] = hand
	return hand


func _find_skeleton() -> Skeleton3D:
	var model := _unit.get_node_or_null(^"Model")
	return CharacterAnimator.find_skeleton(model) if model != null else null
