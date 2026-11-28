class_name Projectile
extends Node3D
## Projektil aus dem Effekt „Projektil“ (Ticket #32). Graubox: kleine Kugel;
## seit #77 mit Zaubereffekten (Phase „projectile“ des VfxSet der Fähigkeit:
## Kern, Schweif, Funken) und dem Treffereffekt beim Ankommen.
##
## Netzwerk: Der Host erzeugt es unter „Effects“ der Welt (EffectSpawner
## überträgt Startpunkt, Ziel, Geschwindigkeit, Schule und seit #77 die
## Fähigkeit für die Effekte, alles nur beim Erzeugen). Alle Instanzen bewegen
## die Kugel selbst mit derselben Geschwindigkeit zum Ziel; nur der Host
## entscheidet den Aufprall, führt die Effekte aus und entfernt das
## Projektil (der Spawner entfernt es dann bei allen). Den Treffereffekt
## zeigt jede Instanz selbst, wenn ihr Projektil ankommt (bzw. wenn der Host
## es vorher entfernt).

## Abstand zur Brust des Ziels, ab dem das Projektil trifft (Meter).
const HIT_DISTANCE := 0.3
## Sicherheitsgrenze: so lange fliegt ein Projektil höchstens (Sekunden).
const MAX_LIFETIME := 15.0
## Entfernt der Host das Projektil, bevor es hier ankommt: Treffereffekt nur,
## wenn es höchstens so weit vom Ziel war (Meter).
const LATE_IMPACT_DISTANCE := 4.0

@export var target_path := NodePath()
@export var speed := 20.0
## Schadensschule für die Farbe (#33, CombatColors). Übertragen.
@export var school: StringName = &"physisch"
## Fähigkeit, deren VfxSet Flug und Treffer zeigt (#77). Übertragen beim
## Erzeugen; leer = Graubox-Kugel.
@export var vfx_ability: StringName = &""

# --- nur Host ---
var _effect: ProjectileEffect = null
var _ctx: EffectContext = null
var _age := 0.0

# --- Darstellung (jede Instanz) ---
var _vfx: VfxEffect = null
var _impact_shown := false


## Host, vor add_child.
func setup(effect: ProjectileEffect, ctx: EffectContext, start: Vector3, target: Unit) -> void:
	_effect = effect
	_ctx = ctx
	position = start
	speed = maxf(0.1, effect.get_speed(ctx))
	school = effect.get_school(ctx)
	target_path = target.get_path()
	if ctx != null and ctx.ability != null:
		vfx_ability = ctx.ability.id


func _ready() -> void:
	$Sync.add_visibility_filter(Network.is_peer_in_world)
	var vfx := _get_vfx()
	if vfx != null and not vfx.projectile.is_empty() and Vfx.is_enabled():
		_aim_at_target()
		_vfx = Vfx.play(vfx.projectile, {"palette": vfx.palette, "scale": vfx.scale,
				"default_anchor": VfxLayer.Anchor.FEET}, self)
		if _vfx != null:
			var ball := get_node_or_null(^"Ball") as Node3D
			if ball != null:
				ball.visible = false
			return
	# Graubox (#33): kleine leuchtende Kugel in der Farbe der Schadensschule.
	var ball := get_node_or_null(^"Ball") as MeshInstance3D
	if ball != null:
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = CombatColors.school_color(school)
		material.emission_enabled = true
		material.emission = material.albedo_color
		ball.material_override = material


func _exit_tree() -> void:
	# Der Host hat das Projektil entfernt, bevor es hier ankam: Treffer trotzdem
	# zeigen, wenn es schon nah am Ziel war.
	if _impact_shown or not is_inside_tree():
		return
	var target := Unit.from_path(get_tree(), target_path)
	if target != null and is_instance_valid(target) \
			and global_position.distance_to(_aim_point(target)) <= LATE_IMPACT_DISTANCE:
		_show_impact(target, false)


func _process(delta: float) -> void:
	_age += delta
	var target := Unit.from_path(get_tree(), target_path)
	if target == null or not is_instance_valid(target):
		if multiplayer.is_server():
			queue_free()
		return
	var aim := _aim_point(target)
	var to := aim - global_position
	var step := speed * delta
	if to.length() <= maxf(step, HIT_DISTANCE):
		global_position = aim
		if visible:
			_show_impact(target)
		visible = false
		if multiplayer.is_server():
			_impact(target)
		return
	global_position += to.normalized() * step
	_orient(to)
	if multiplayer.is_server() and _age > MAX_LIFETIME:
		queue_free()


func _impact(target: Unit) -> void:
	if _effect != null and _ctx != null and not target.is_dead():
		var ctx := _ctx.with_target(target)
		ctx.consumed = {}
		Combat.execute(_effect.effects, ctx)
	queue_free()


func _aim_point(target: Unit) -> Vector3:
	return target.global_position + Vector3.UP * target.get_body_height() * 0.6


# --- Zaubereffekte (#77) -----------------------------------------------------

func _get_vfx() -> VfxSet:
	if vfx_ability == &"":
		return null
	var ability := GameData.get_ability(vfx_ability)
	return ability.vfx if ability != null else null


## +Y zeigt in Flugrichtung (Bausteine am Projektil sind so ausgerichtet).
func _orient(direction: Vector3) -> void:
	if _vfx == null or direction.length() < 0.001:
		return
	var y := direction.normalized()
	var x := y.cross(Vector3.UP)
	if x.length() < 0.001:
		x = Vector3.RIGHT
	x = x.normalized()
	var z := x.cross(y).normalized()
	global_basis = Basis(x, y, z)


func _aim_at_target() -> void:
	var target := Unit.from_path(get_tree(), target_path) if is_inside_tree() else null
	if target != null:
		_orient(_aim_point(target) - global_position)


## detach = Schweif in der Welt auslaufen lassen (nicht beim Entfernen).
func _show_impact(target: Unit, detach := true) -> void:
	_impact_shown = true
	if detach and _vfx != null and is_instance_valid(_vfx):
		_vfx.detach_and_stop()
		_vfx = null
	var vfx := _get_vfx()
	if vfx == null or not Vfx.is_enabled():
		return
	var dir := target.global_position - global_position
	dir.y = 0.0
	var basis := Basis.looking_at(dir.normalized(), Vector3.UP) if dir.length() > 0.01 else Basis.IDENTITY
	var xform := Transform3D(basis, target.global_position)
	var opts := {"palette": vfx.palette, "scale": vfx.scale, "body_height": target.get_body_height(),
			"body_radius": target.get_body_radius(), "default_anchor": VfxLayer.Anchor.CHEST,
			"ability": GameData.get_ability(vfx_ability), "beam_to": target, "beam_to_height": 0.0}
	Vfx.play(vfx.impact, opts, null, xform)
	var ground_opts := opts.duplicate()
	ground_opts["default_anchor"] = VfxLayer.Anchor.FEET
	Vfx.play(vfx.ground, ground_opts, null, xform)
