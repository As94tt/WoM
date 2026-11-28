class_name GroundArea
extends Node3D
## Bodeneffekt aus „Fläche erzeugen“ (Ticket #32). Graubox: halbdurchsichtige
## flache Scheibe in der Größe des Radius. Seit #77 zeigt die Phase „zone“
## des VfxSet der Fähigkeit die Fläche (Bodenmarkierung, Partikel) statt der
## Scheibe, sofern vorhanden.
##
## Netzwerk: Der Host erzeugt die Fläche unter „Effects“ der Welt; der
## EffectSpawner überträgt sie (Position, Radius, Ablaufzeit beim Erzeugen).
## Nur der Host wendet die Effekte an und entfernt die Fläche nach Ablauf;
## der Spawner entfernt sie dann auch bei allen Clients. Die Fähigkeit für
## die Zaubereffekte (vfx_ability, #77) wird nur beim Erzeugen übertragen.

## Gruppe des Behälters für Flächen und Projektile (Knoten „Effects“ der Welt).
const CONTAINER_GROUP := &"combat_effects"

## Übertragen beim Erzeugen.
@export var radius := 1.0:
	set(value):
		radius = value
		if is_node_ready():
			_apply_radius()
## Ablaufzeit in Host-Zeit (für Anzeigen).
@export var expires_at := 0.0
## Fähigkeit, deren VfxSet (Phase „zone“) die Fläche zeigt (#77). Übertragen
## beim Erzeugen; leer = Graubox-Scheibe.
@export var vfx_ability: StringName = &""

# --- nur Host ---
var _effect: AreaEffect = null
var _ctx: EffectContext = null
var _next_tick := 0.0


## Behälter der Welt oder null.
static func find_container(tree: SceneTree) -> Node:
	return tree.get_first_node_in_group(CONTAINER_GROUP) if tree != null else null


## Host, vor add_child.
func setup(effect: AreaEffect, ctx: EffectContext, at: Vector3) -> void:
	_effect = effect
	_ctx = ctx
	_ctx.point = at
	_ctx.has_point = true
	_ctx.periodic = true
	position = at
	radius = effect.area_radius
	var now := Network.host_time()
	expires_at = now + effect.duration
	_next_tick = now if effect.tick_on_create else now + effect.interval
	if ctx.ability != null:
		vfx_ability = ctx.ability.id


func _ready() -> void:
	$Sync.add_visibility_filter(Network.is_peer_in_world)
	_apply_radius()
	_show_vfx()


func _process(_delta: float) -> void:
	if not multiplayer.is_server() or _effect == null:
		return
	var now := Network.host_time()
	while now >= _next_tick and _next_tick <= expires_at + 0.001:
		_tick()
		_next_tick += maxf(0.1, _effect.interval)
	if now >= expires_at:
		queue_free()


func _tick() -> void:
	var units: Array[Unit] = []
	var caster := _ctx.get_caster()
	for unit in Unit.all_units(get_tree()):
		if unit.is_dead():
			continue
		var offset := unit.global_position - global_position
		if Vector2(offset.x, offset.z).length() - unit.get_body_radius() > radius:
			continue
		if absf(offset.y) > maxf(2.0, unit.get_body_height()):
			continue
		if _effect.area_filter == EffectData.Filter.HOSTILE and not Combat.is_hostile(caster, unit):
			continue
		if _effect.area_filter == EffectData.Filter.FRIENDLY and caster != null \
				and caster.get_reaction_to(unit) != Unit.Reaction.FRIENDLY:
			continue
		units.append(unit)
	if _effect.max_targets > 0 and units.size() > _effect.max_targets:
		units.resize(_effect.max_targets)
	for unit in units:
		var ctx := _ctx.with_target(unit)
		ctx.consumed = {}
		for effect in _effect.effects:
			if effect != null:
				effect.apply_checked(ctx, unit)


func _apply_radius() -> void:
	$Disc.scale = Vector3(radius, 1.0, radius)


## Zaubereffekt der Fläche (#77) statt der Graubox-Scheibe.
func _show_vfx() -> void:
	if vfx_ability == &"" or not Vfx.is_enabled():
		return
	var ability := GameData.get_ability(vfx_ability)
	var vfx := ability.vfx if ability != null else null
	if vfx == null or vfx.zone.is_empty():
		return
	var effect := Vfx.play(vfx.zone, {"palette": vfx.palette, "scale": vfx.scale, "radius": radius,
			"default_anchor": VfxLayer.Anchor.FEET, "ability": ability}, self)
	if effect != null:
		$Disc.visible = false
