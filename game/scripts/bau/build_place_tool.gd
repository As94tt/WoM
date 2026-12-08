class_name BuildPlaceTool
extends BuildTool
## Werkzeug „Objekte“ des Bau-Modus (Ticket #106, W2a): Szenen aus dem
## Asset-Katalog setzen. Die Katalog-Leiste (BuildCatalogPanel) steht links,
## solange das Werkzeug gewählt ist.
##
## - Eintrag im Katalog wählen: Unter dem Mauszeiger zeigt ein Umriss die
##   Hüllbox des Objekts auf dem Gelände (Strahl gegen die Geländehöhe, keine
##   Physik). Außerhalb aller Gebiete ist der Umriss grau und das Infofeld
##   nennt den Grund.
## - Linksklick setzt das Objekt (BuildMode.place_scene: Props des Gebiets,
##   Höhe = Gelände, ein Schritt im Verlauf); es ist danach ausgewählt, der
##   Eintrag bleibt gewählt (mehrere Bäume nacheinander).
## - R / Umschalt+R drehen die Vorschau (und damit das nächste Objekt) um
##   rotate_step_deg; ohne gewählten Eintrag drehen sie die Auswahl.
## - Ohne gewählten Eintrag wählt ein Klick ein vorhandenes Objekt aus (für
##   Entf und Strg+D); Verschieben bleibt beim Werkzeug „Auswahl“.
## - Esc hebt zuerst die Wahl im Katalog auf, dann die Auswahl, dann endet
##   der Bau-Modus.
## - Seit #155: Bei eingeschaltetem Raster (G) rastet die Vorschau und damit
##   der gesetzte Punkt auf grid_step; die Höhe folgt dem Gelände.
## - Seit #155: Zwei Schalter in der Katalog-Leiste, „Zufällige Drehung“
##   (ganze Grad 0–359) und „Zufällige Größe“ (random_scale_min …
##   random_scale_max, zwei Nachkommastellen, auf scale_min … scale_max
##   begrenzt), Standard aus, nur Sitzung. Gewürfelt wird beim Wählen eines
##   Eintrags, beim Einschalten eines Schalters und nach jedem Setzen; die
##   Vorschau zeigt Drehung und Größe des nächsten Objekts. Die Werte landen
##   in der Transform des Verlaufsschritts (Rückgängig/Wiederholen ergeben
##   dasselbe Objekt). Bei zufälliger Drehung dreht R die Vorschau nicht.
##   Strg+D bleibt eine exakte Kopie.

const PANEL_SCENE := preload("res://scenes/ui/build/build_catalog.tscn")

var _panel: BuildCatalogPanel = null
var _chosen := ""
var _yaw := 0.0
## Größenfaktor des nächsten Objekts (#155; ohne Zufall 1).
var _scale := 1.0
var _random_yaw := false
var _random_scale := false
## Würfel für Drehung und Größe (#155); Tests setzen rng.seed.
var rng := RandomNumberGenerator.new()
## Letzter Punkt unter dem Mauszeiger (Vector3) oder null.
var _target: Variant = null
var _target_zone: WorldZone = null
var _mouse := Vector2.ZERO
## Hüllboxen je Szene (lokal), sobald vermessen.
var _boxes: Dictionary = {}
var _measure: Node3D = null
var _measure_path := ""
var _measure_frames := 0


func _init() -> void:
	tool_id = &"objekte"
	title = "Objekte"
	rng.randomize()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if build_mode != null:
		build_mode.grid_changed.connect(func(_on: bool) -> void: _update_preview())
		# Seit #162: neues Asset aus dem Asset-Manager gleich in der Leiste.
		build_mode.catalog_reloaded.connect(_on_catalog_reloaded)


func activate() -> void:
	var panel := get_panel()
	if panel != null:
		panel.visible = true


func deactivate() -> void:
	if _panel != null:
		_panel.visible = false
	_hide_preview()


## Katalog-Leiste (beim ersten Aufruf angelegt, in der Ebene des Bau-Modus).
func get_panel() -> BuildCatalogPanel:
	if _panel == null and build_mode != null and build_mode.get_canvas_layer() != null:
		_panel = PANEL_SCENE.instantiate()
		_panel.visible = false
		build_mode.get_canvas_layer().add_child(_panel)
		_panel.setup(build_mode.get_catalog(), build_mode.get_thumbnails())
		_panel.set_hint(controls_text())
		_panel.item_chosen.connect(choose)
		_panel.item_cleared.connect(clear_choice)
		_panel.set_random(_random_yaw, _random_scale)
		_panel.random_yaw_toggled.connect(set_random_yaw)
		_panel.random_scale_toggled.connect(set_random_scale)
	return _panel


func _on_catalog_reloaded() -> void:
	if _panel != null:
		_panel.setup(build_mode.get_catalog(), build_mode.get_thumbnails())


## Bedienzeile unter dem Katalog.
static func controls_text() -> String:
	return "Klick in die Welt setzt · %s/%s drehen · %s löscht · %s kopiert · %s: Raster · Esc: Wahl aufheben" % [
			InputLabels.shortcut_for_action(BuildSelectTool.ACTION_ROTATE_RIGHT),
			InputLabels.shortcut_for_action(BuildSelectTool.ACTION_ROTATE_LEFT),
			InputLabels.shortcut_for_action(BuildMode.DELETE_ACTION),
			InputLabels.shortcut_for_action(BuildMode.DUPLICATE_ACTION),
			InputLabels.shortcut_for_action(BuildMode.GRID_ACTION)]


## Eintrag wählen (auch aus dem Katalog); würfelt neu (#155).
func choose(scene_path: String) -> void:
	_chosen = scene_path
	if _panel != null and _panel.get_chosen() != scene_path:
		_panel.choose(scene_path)
	roll()
	_start_measure(scene_path)
	_update_preview()


func clear_choice() -> void:
	_chosen = ""
	if _panel != null:
		_panel.clear_choice()
	_hide_preview()


func get_chosen() -> String:
	return _chosen


func get_yaw() -> float:
	return _yaw


## Größenfaktor des nächsten Objekts (#155).
func get_scale() -> float:
	return _scale


func is_random_yaw() -> bool:
	return _random_yaw


func is_random_scale() -> bool:
	return _random_scale


## Schalter „Zufällige Drehung“ (#155); einschalten würfelt gleich.
func set_random_yaw(on: bool) -> void:
	_random_yaw = on
	if _panel != null:
		_panel.set_random(_random_yaw, _random_scale)
	if on:
		_roll_yaw()
	_update_preview()


## Schalter „Zufällige Größe“ (#155); einschalten würfelt gleich, aus = 1.
func set_random_scale(on: bool) -> void:
	_random_scale = on
	if _panel != null:
		_panel.set_random(_random_yaw, _random_scale)
	if on:
		_roll_scale()
	else:
		_scale = 1.0
	_update_preview()


## Drehung und Größe des nächsten Objekts neu würfeln (nur, was an ist).
func roll() -> void:
	if _random_yaw:
		_roll_yaw()
	if _random_scale:
		_roll_scale()


## Ganze Grad 0–359, als Bogenmaß in −π … π.
func _roll_yaw() -> void:
	_yaw = wrapf(deg_to_rad(float(rng.randi_range(0, 359))), -PI, PI)


func _roll_scale() -> void:
	var settings := build_mode.settings if build_mode != null else BuildMode.EDIT_SETTINGS
	var value := snappedf(rng.randf_range(settings.random_scale_min, settings.random_scale_max), 0.01)
	_scale = clampf(value, settings.scale_min, settings.scale_max)


## Lokale Hüllbox der gewählten Szene (bis sie vermessen ist: Würfel mit
## placement_fallback_size).
func get_preview_box() -> AABB:
	if _boxes.has(_chosen):
		return _boxes[_chosen]
	var s := build_mode.settings.placement_fallback_size if build_mode != null else 1.0
	return AABB(Vector3(-s * 0.5, 0.0, -s * 0.5), Vector3.ONE * s)


func get_target() -> Variant:
	return _target


func get_target_zone() -> WorldZone:
	return _target_zone


func get_info_text() -> String:
	if _chosen == "":
		return "Objekt im Katalog wählen · Klick wählt ein Objekt aus"
	var item := build_mode.get_catalog().find(_chosen) if build_mode != null else {}
	var where := ""
	if _target == null:
		where = "Mauszeiger auf das Gelände"
	elif _target_zone == null:
		where = BuildMode.OUTSIDE_ZONES.trim_suffix(".")
	else:
		where = "Ziel: %s" % _target_zone.get_display_name()
	var size := " · Größe %s" % BuildSelection.format_fixed(_scale, 2) if _random_scale else ""
	return "Setzen: %s · Drehung %d°%s · %s" % [item.get("name", _chosen.get_file()), roundi(rad_to_deg(_yaw)),
			size, where]


func handle_input(event: InputEvent) -> bool:
	if build_mode == null:
		return false
	if event is InputEventMouseMotion:
		update_mouse((event as InputEventMouseMotion).position)
		return false
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index != MOUSE_BUTTON_LEFT:
			return false
		if button.pressed:
			click(button.position)
		return true
	if not event is InputEventKey or not event.is_pressed():
		return false
	if event.is_action_pressed(BuildSelectTool.ACTION_ROTATE_LEFT, true, true):
		rotate_preview(-1)
		return true
	if event.is_action_pressed(BuildSelectTool.ACTION_ROTATE_RIGHT, true, true):
		rotate_preview(1)
		return true
	return false


func handle_cancel() -> bool:
	if _chosen != "":
		clear_choice()
		return true
	if build_mode != null and build_mode.get_selected() != null:
		build_mode.clear_selection()
		return true
	return false


## Mauszeiger bewegt: Ziel auf dem Gelände und Vorschau nachführen.
func update_mouse(screen_position: Vector2) -> void:
	_mouse = screen_position
	_update_preview()


## Linksklick: mit gewähltem Eintrag setzen, sonst Objekt auswählen.
func click(screen_position: Vector2) -> Node3D:
	_mouse = screen_position
	if _chosen == "":
		build_mode.select_node(build_mode.pick_at(screen_position))
		return null
	_update_preview()
	if _target == null:
		return null
	var node := build_mode.place_scene(_chosen, Vector2(_target.x, _target.z), _yaw, _scale)
	# Zufall (#155): nach jedem Setzen das nächste Objekt würfeln.
	if node != null:
		roll()
	_update_preview()
	return node


## Vorschau drehen (positiv = nach rechts wie R); ohne Eintrag die Auswahl.
## Bei zufälliger Drehung (#155) dreht R die Vorschau nicht.
func rotate_preview(steps: int) -> void:
	if _chosen == "":
		build_mode.rotate_selected(steps)
		return
	if _random_yaw:
		return
	_yaw = wrapf(_yaw - steps * deg_to_rad(build_mode.settings.rotate_step_deg), -PI, PI)
	_update_preview()


func _process(_delta: float) -> void:
	if _measure == null:
		return
	_measure_frames += 1
	var box := BuildSelection.local_visual_aabb(_measure) if _measure.is_inside_tree() else AABB()
	if box.size != Vector3.ZERO or _measure_frames > 10:
		if box.size != Vector3.ZERO:
			_boxes[_measure_path] = box
		_measure.queue_free()
		_measure = null
		_update_preview()


## Szene einmal unsichtbar und ohne Kollision einhängen, um ihre Hüllbox zu
## messen (CSG-Formen haben sie erst im nächsten Bild).
func _start_measure(scene_path: String) -> void:
	if _boxes.has(scene_path) or not is_inside_tree():
		return
	if _measure != null:
		_measure.queue_free()
		_measure = null
	var scene := load(scene_path) as PackedScene
	if scene == null:
		return
	var holder := Node3D.new()
	holder.name = "Measure"
	holder.visible = false
	holder.process_mode = Node.PROCESS_MODE_DISABLED
	var instance := scene.instantiate() as Node3D
	_disable_collision(instance)
	holder.add_child(instance)
	add_child(holder)
	_measure = holder
	_measure_path = scene_path
	_measure_frames = 0


static func _disable_collision(node: Node) -> void:
	if node is CSGShape3D:
		(node as CSGShape3D).use_collision = false
	elif node is CollisionObject3D:
		(node as CollisionObject3D).collision_layer = 0
		(node as CollisionObject3D).collision_mask = 0
	for child in node.get_children():
		_disable_collision(child)


func _update_preview() -> void:
	if build_mode == null or _chosen == "" or not build_mode.is_active():
		_hide_preview()
		return
	_target = build_mode.ray_on_ground(_mouse) if build_mode.is_inside_tree() else null
	# Raster (#155): Punkt auf das Raster, Höhe neu vom Gelände.
	if _target != null and build_mode.is_grid_on():
		var snapped_xz := build_mode.grid_snap(Vector2(_target.x, _target.z))
		_target = Vector3(snapped_xz.x, build_mode.ground_height(snapped_xz.x, snapped_xz.y), snapped_xz.y)
	_target_zone = build_mode.zone_at(Vector2(_target.x, _target.z)) if _target != null else null
	if _target == null:
		build_mode.get_overlay().hide_placement()
		return
	var box := get_preview_box()
	# Größe des nächsten Objekts (#155): Hüllbox mitskalieren, Rand bleibt.
	box = AABB(box.position * _scale, box.size * _scale)
	build_mode.get_overlay().show_placement(box, Transform3D(Basis(Vector3.UP, _yaw), _target),
			_target_zone != null)


func _hide_preview() -> void:
	_target = null
	_target_zone = null
	if build_mode != null and build_mode.get_overlay() != null:
		build_mode.get_overlay().hide_placement()
