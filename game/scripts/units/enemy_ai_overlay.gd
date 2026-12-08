class_name EnemyAiOverlay
extends Node3D
## Entwickler-Overlay der Gegner-KI (Ticket #37), nur in Debug-Builds,
## umschaltbar mit F8 (Aktion „debug_ki“; F1–F5 gehören der Zielauswahl).
## Rein lokal auf der Instanz, die es einschaltet; sendet nichts.
##
## Zeigt für jeden Gegner in der Nähe des eigenen Spielers:
## - über dem Kopf Name, Stufe, Rasse, Klasse, die gezogenen Fähigkeiten und
##   die Besonderheiten des Rangs (#79, Enemy.ability_ids vom Host), je
##   Fähigkeit „bereit“ oder die Rest-Abklingzeit und die zuletzt
##   eingesetzte mit Begründung (#85, EnemyAi.last_use vom Host),
##   KI-Zustand und Ziel (vom Host übertragen:
##   EnemyAi.state, Bedrohungsziel aus threat_state); für das eigene
##   aktuelle Ziel zusätzlich die Bedrohungsliste mit Werten,
## - bei Bosskämpfen (#82) Phase (Nummer, ID), Phasenzeit, Kampfzeit und den
##   Spruch der Phase (BossEncounter; Phase und Startzeiten vom Host) sowie
##   die Zahl lebender Helfer (#95; nur der Host kennt sie, Clients „–“),
## - am Boden den Aggro-Radius für den eigenen Spieler (Kreis um den Gegner,
##   grau, wenn er nicht von selbst angreift) und die Leine bzw. den
##   Boss-Raum (#82, raum_radius; Kreis um den Ausgangspunkt),
## - den Laufweg (EnemyAi.path) und eine Linie zum Ziel.
## Farben und Maße aus res://data/units/ki_overlay.tres (AiOverlayStyle).
## Graubox-Entwicklerwerkzeug: Label3D und Linien, keine Theme-Elemente.

const TOGGLE_ACTION := &"debug_ki"
const STYLE: AiOverlayStyle = preload("res://data/units/ki_overlay.tres")

var _mesh := ImmediateMesh.new()
var _lines: MeshInstance3D = null
## Gegner → Label3D.
var _labels: Dictionary = {}
var _elapsed := 0.0


func _ready() -> void:
	name = "EnemyAiOverlay"
	visible = false
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.no_depth_test = true
	material.render_priority = 1
	_lines = MeshInstance3D.new()
	_lines.name = "Lines"
	_lines.mesh = _mesh
	_lines.material_override = material
	_lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lines.layers = 1 << (WorldZone.DEV_RENDER_LAYER - 1)
	add_child(_lines)


func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build() or not InputMap.has_action(TOGGLE_ACTION):
		return
	if event.is_action_pressed(TOGGLE_ACTION) and not event.is_echo():
		set_overlay_visible(not visible)
		get_viewport().set_input_as_handled()


## Overlay ein- bzw. ausschalten.
func set_overlay_visible(on: bool) -> void:
	visible = on
	_elapsed = STYLE.update_interval
	if on:
		refresh()
	else:
		_mesh.clear_surfaces()
		for label: Label3D in _labels.values():
			label.queue_free()
		_labels.clear()


func _process(delta: float) -> void:
	if not visible:
		return
	_elapsed += delta
	if _elapsed < STYLE.update_interval:
		return
	_elapsed = 0.0
	refresh()


## Alles neu zeichnen (Tests rufen das direkt).
func refresh() -> void:
	_mesh.clear_surfaces()
	var player := Unit.local_player(get_tree())
	var shown: Dictionary = {}
	var lines: Array = []  # [Farbe, Punkt, Punkt]
	for unit in Unit.all_units(get_tree()):
		var enemy := unit as Enemy
		if enemy == null or enemy.get_ai() == null:
			continue
		if player != null and player.global_position.distance_to(enemy.global_position) > STYLE.max_distance:
			continue
		shown[enemy] = true
		_draw_enemy(enemy, player, lines)
		_update_label(enemy, player)
	for enemy: Variant in _labels.keys():
		if not shown.has(enemy):
			var label: Label3D = _labels[enemy]
			if is_instance_valid(label):
				label.queue_free()
			_labels.erase(enemy)
	if lines.is_empty():
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for line: Array in lines:
		_mesh.surface_set_color(line[0])
		_mesh.surface_add_vertex(line[1])
		_mesh.surface_set_color(line[0])
		_mesh.surface_add_vertex(line[2])
	_mesh.surface_end()


## Text über einem Gegner (auch für Tests).
static func describe(enemy: Enemy, local_target: Unit) -> String:
	var ai := enemy.get_ai()
	var combat := enemy.get_combat()
	var lines: PackedStringArray = ["%s (Stufe %d)" % [enemy.get_unit_name(), enemy.get_level()]]
	lines.append_array(describe_abilities(enemy))
	lines.append("Zustand: %s" % ai.get_state_name())
	# Kolonne (#148): Rolle kennt nur der Host (nicht übertragen).
	if Network.is_host() and ai.column_role >= 0:
		lines.append("Kolonne: %s" % ("Anführer" if ai.column_role == 0 else "Folger %d" % ai.column_role))
	lines.append_array(describe_boss(enemy))
	var target := combat.get_threat_target() if combat != null else null
	lines.append("Ziel: %s" % (target.get_unit_name() if target != null else "–"))
	if enemy == local_target and combat != null:
		var list: Dictionary = combat.threat_state.get("l", {})
		var entries: Array = []
		for key: String in list:
			var unit := Unit.from_path(enemy.get_tree(), NodePath(key))
			entries.append([unit.get_unit_name() if unit != null else key.get_file(), int(list[key])])
		entries.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
		lines.append("Bedrohung:" if not entries.is_empty() else "Bedrohung: –")
		for entry: Array in entries:
			lines.append("  %s: %d" % [entry[0], entry[1]])
	return "\n".join(lines)


## Zeilen zum Bosskampf (#82): Phase, Phasenzeit, Kampfzeit, Spruch, Raum,
## Helfer (#95). Leer,
## wenn der Gegner keine Phasen hat. Auch für Tests.
static func describe_boss(enemy: Enemy) -> PackedStringArray:
	var lines := PackedStringArray()
	if not enemy.is_boss_encounter():
		return lines
	var boss := enemy.get_boss()
	var data := boss.get_phase_data()
	lines.append("Phase: %d/%d (%s) · Phasenzeit %s s · Kampfzeit %s s" % [boss.phase + 1, boss.get_phases().size(),
			data.id if data != null else "–", EnemyAbilityUse._num(boss.get_phase_time()),
			EnemyAbilityUse._num(boss.get_fight_time())])
	if data != null and data.spruch != "":
		lines.append("Spruch: „%s“" % data.spruch)
	var profile := enemy.get_ai_profile()
	if profile.has_room():
		lines.append("Raum: %s m" % EnemyAbilityUse._num(profile.raum_radius))
	# Helfer (#95): Die Liste kennt nur der Host.
	lines.append("Helfer: %s" % (str(boss.get_helper_count()) if Network.is_host() else "–"))
	return lines


## Zeilen zu Rasse, Klasse, gezogenen Fähigkeiten und Besonderheiten des
## Rangs (#79). Die Fähigkeiten kommen vom Host (Enemy.ability_ids).
static func describe_abilities(enemy: Enemy) -> PackedStringArray:
	var family := Data.familie(enemy.get_family())
	var enemy_class := Data.gegnerklasse(enemy.get_enemy_class())
	var lines: PackedStringArray = ["Rasse: %s · Klasse: %s" % [
			String(family.get_value("name", enemy.get_family())) if family != null else "–",
			String(enemy_class.get_value("name", enemy.get_enemy_class())) if enemy_class != null else "–"]]
	var names: PackedStringArray = []
	var caster := enemy.get_caster_node()
	for id in enemy.get_ability_ids():
		var ability := GameData.get_ability(StringName(id))
		if ability == null:
			names.append(id)
			continue
		names.append("%s (%s)" % [ability.display_name, ability_status(caster, ability)])
	lines.append("Fähigkeiten: %s" % (", ".join(names) if not names.is_empty() else "–"))
	var special: PackedStringArray = []
	for id in enemy.get_rank_aura_ids():
		var aura := GameData.get_aura(StringName(id))
		special.append(aura.display_name if aura != null else id)
	for id in enemy.get_base_immunities():
		special.append("immun: %s" % id)
	if not special.is_empty():
		lines.append("Besonderheiten: %s" % ", ".join(special))
	var ai := enemy.get_ai()
	if ai != null:
		lines.append("Zuletzt: %s" % (ai.last_use if ai.last_use != "" else "–"))
	return lines


## Bereitschaft einer Fähigkeit (#85): „bereit“ oder die Rest-Abklingzeit in
## Sekunden (UnitCaster.get_cooldown, auf Clients über CastSync). Seit #86
## bei Zaubern mit gesperrter Schule (Unterbrechen) „gesperrt“ mit Restzeit.
static func ability_status(caster: UnitCaster, ability: AbilityData) -> String:
	if caster == null:
		return "–"
	if ability.is_spell:
		var lock := caster.get_school_lock(ability.get_school())
		if lock > 0.0:
			return ("gesperrt %.1f s" % lock).replace(".", ",")
	var remaining := caster.get_cooldown(ability).x
	if remaining <= 0.0:
		return "bereit"
	return ("%.1f s" % remaining).replace(".", ",")


func _draw_enemy(enemy: Enemy, player: Unit, lines: Array) -> void:
	var ai := enemy.get_ai()
	var profile := enemy.get_ai_profile()
	var lift := Vector3.UP * STYLE.ground_offset
	if not enemy.is_dead():
		# Aggro-Radius für den eigenen Spieler.
		if player != null:
			var radius := EnemyAi.detection_radius(enemy.get_level(), player.get_level(), player.is_stealthed())
			var attacks := enemy.get_base_reaction() == Unit.Reaction.HOSTILE \
					and not EnemyAi.is_grey(enemy.get_level(), player.get_level())
			_circle(lines, enemy.global_position + lift, radius,
					STYLE.aggro_color if attacks else STYLE.aggro_inactive_color)
		# Leine bzw. Boss-Raum (#82) um den Ausgangspunkt. Patrouille (#145):
		# Die Leine misst vom Ort des Kampfbeginns; den kennt nur der Host
		# (Clients zeigen den Erscheinungsort).
		var center := ai.get_leash_center() if Network.is_host() else ai.home
		_circle(lines, center + lift, profile.raum_radius if profile.has_room() else profile.leine,
				STYLE.leash_color)
	# Laufweg (ab der aktuellen Position).
	if ai.path.size() >= 2:
		var previous := enemy.global_position + lift
		for i in range(1, ai.path.size()):
			var point := ai.path[i] + lift
			lines.append([STYLE.path_color, previous, point])
			previous = point
	# Linie zum Ziel.
	var combat := enemy.get_combat()
	var target := combat.get_threat_target() if combat != null else null
	if target != null and not enemy.is_dead():
		lines.append([STYLE.target_color, enemy.get_eye_position(), target.get_eye_position()])


func _circle(lines: Array, center: Vector3, radius: float, color: Color) -> void:
	var segments := maxi(8, STYLE.circle_segments)
	var previous := center + Vector3(radius, 0.0, 0.0)
	for i in range(1, segments + 1):
		var angle := TAU * float(i) / float(segments)
		var point := center + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
		lines.append([color, previous, point])
		previous = point


func _update_label(enemy: Enemy, player: Unit) -> void:
	var label: Label3D = _labels.get(enemy)
	if label == null or not is_instance_valid(label):
		label = Label3D.new()
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		# Feste Bildschirmgröße: nah und fern gleich lesbar.
		label.fixed_size = true
		label.pixel_size = STYLE.label_pixel_size
		label.no_depth_test = true
		label.layers = 1 << (WorldZone.DEV_RENDER_LAYER - 1)
		add_child(label)
		_labels[enemy] = label
	var targeting := (player as PlayerCharacter).get_targeting() if player is PlayerCharacter else null
	var local_target: Unit = targeting.target if targeting != null else null
	label.text = describe(enemy, local_target)
	var model := enemy.get_node_or_null(^"Model") as Node3D
	var base := model.global_position if model != null else enemy.global_position
	label.global_position = base + Vector3.UP * (enemy.get_body_height() + STYLE.label_height)
