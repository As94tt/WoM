class_name BuildOverlay
extends Node3D
## Graubox-Anzeigen des Bau-Modus (Ticket #131, W1b), Kind von BuildMode:
## - Umriss um das ausgewählte Objekt (Kanten seiner Hüllbox, dreht sich mit),
## - Markierungen für unsichtbare Punkte (Teleport, Start, Wiedereinstieg,
##   NPC-Punkte): kleiner Würfel mit Pfeil in Blickrichtung (-Z) und dem
##   Knotennamen als Beschriftung.
## Alles liegt auf der Entwicklungs-Sichtebene 2 (WorldZone.DEV_RENDER_LAYER),
## - seit #106 die Hüllbox-Vorschau beim Setzen aus dem Katalog (Umriss, keine
##   halbtransparente Kopie des Modells),
## - seit #107 die Kreise der Spawnbereiche (Linie am Boden mit dem Radius,
##   bei festen Punkten ein kleiner Kreis je Punkt; der ausgewählte heller)
##   und am ausgewählten Kreis der Radius-Griff (Würfel am Rand in +X),
## - seit #145 bei Spawnbereichen mit Route statt des Kreises ein kleiner
##   Kreis je Wegpunkt und Linien dazwischen (der Radius wirkt dort nicht,
##   kein Griff),
## - seit #139 der Kreis unter dem Mauszeiger beim Setzen eines Spawners
##   (Farben wie die Hüllbox-Vorschau beim Setzen).
## - seit #146 am ausgewählten Spawnbereich die Nummern 1, 2, 3 … über den
##   Wegpunkten (Label3D), bei nur einem Wegpunkt (noch keine Route) ein
##   kleiner Kreis um ihn, und im Werkzeug „Route“ der aktive Wegpunkt hell
##   (die übrigen Kreise der Route dann dunkel),
## - seit #156 bei einer Mehrfachauswahl ein Umriss je gewähltem Objekt
##   (set_group; die Kreise gewählter Spawnbereiche hell, aber kein
##   Radius-Griff und keine Wegpunkt-Nummern),
## - seit #164 bei NPC-Punkten statt des Knotennamens „Name (npc_id)“ aus
##   npcs.csv als Beschriftung („? npc_id“ bei unbekannter ID) und beim
##   Setzen eines NPCs eine Markierung unter dem Mauszeiger (Farben wie die
##   Hüllbox-Vorschau beim Setzen, Beschriftung = gewählter NPC),
## folgt den Knoten jedes Bild (auch nach Verschieben, Drehen, Rückgängig)
## und hängt nie an den Knoten der Gebiets-Szene selbst. Farben und Größen aus
## BuildEditSettings (Daten), keine UI-Farben.

const MARKER_PREFIX := "Marker_"
const SHAFT_WIDTH := 0.12
const LABEL_PIXEL_SIZE := 0.02
const LABEL_FONT_SIZE := 32

var settings: BuildEditSettings = null

var _selected: Node3D = null
var _selected_box := AABB()
var _highlight: MeshInstance3D = null
## Mehrfachauswahl (#156): gewählte Knoten, ihre Hüllboxen (lokal) und je
## ein Umriss (gleiche Linien und Farbe wie _highlight).
var _group: Array[Node3D] = []
var _group_boxes: Dictionary = {}
var _group_highlights: Array[MeshInstance3D] = []
var _placement: MeshInstance3D = null
var _placement_material: StandardMaterial3D = null
## Markierung → Knoten
var _markers: Dictionary[Node3D, Node3D] = {}
## Spawnbereich → Kreise (#107)
var _rings: Dictionary = {}
var _ring_mesh: ArrayMesh = null
## Linie von (0, 0, 0) nach (0, 0, 1) für die Strecken einer Route (#145).
var _segment_mesh: ArrayMesh = null
## Spawnbereich → Strecken der Route (#145)
var _route_lines: Dictionary = {}
var _ring_material: StandardMaterial3D = null
var _ring_selected_material: StandardMaterial3D = null
var _handle: MeshInstance3D = null
## Kreis beim Setzen eines Spawners (#139).
var _spawn_preview: MeshInstance3D = null
## Nummern der Wegpunkte des ausgewählten Bereichs (#146).
var _route_labels: Array[Label3D] = []
## Kreis um einen einzelnen Wegpunkt (noch keine Route, #146).
var _route_single_ring: MeshInstance3D = null
## Aktiver Wegpunkt im Werkzeug „Route“ (-1 = keiner, #146).
var _active_route_point := -1
## Markierung beim Setzen eines NPCs (#164).
var _npc_preview: Node3D = null


func _init() -> void:
	name = "BuildOverlay"
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_highlight = MeshInstance3D.new()
	_highlight.name = "Highlight"
	_highlight.mesh = _box_lines_mesh()
	_highlight.layers = _dev_layer()
	_highlight.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.no_depth_test = true
	material.albedo_color = settings.highlight_color
	_highlight.material_override = material
	_highlight.visible = false
	add_child(_highlight)
	# Hüllbox-Vorschau beim Setzen (#106).
	_placement = MeshInstance3D.new()
	_placement.name = "Placement"
	_placement.mesh = _highlight.mesh
	_placement.layers = _dev_layer()
	_placement.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_placement_material = StandardMaterial3D.new()
	_placement_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_placement_material.no_depth_test = true
	_placement.material_override = _placement_material
	_placement.visible = false
	add_child(_placement)
	# Kreise der Spawnbereiche und Radius-Griff (#107).
	_ring_mesh = _circle_lines_mesh()
	_segment_mesh = _segment_lines_mesh()
	_ring_material = _line_material(settings.spawn_ring_color)
	_ring_selected_material = _line_material(settings.spawn_ring_selected_color)
	_handle = MeshInstance3D.new()
	_handle.name = "RadiusHandle"
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * settings.radius_handle_size
	_handle.mesh = cube
	_handle.layers = _dev_layer()
	_handle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_handle.material_override = _line_material(settings.spawn_ring_selected_color)
	_handle.visible = false
	add_child(_handle)
	# Kreis beim Setzen eines Spawners (#139): Material wie die Vorschau.
	_spawn_preview = MeshInstance3D.new()
	_spawn_preview.name = "SpawnPreview"
	_spawn_preview.mesh = _ring_mesh
	_spawn_preview.layers = _dev_layer()
	_spawn_preview.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spawn_preview.material_override = _placement_material
	_spawn_preview.visible = false
	add_child(_spawn_preview)
	# Einzelner Wegpunkt (#146): kleiner Kreis wie bei festen Punkten.
	_route_single_ring = MeshInstance3D.new()
	_route_single_ring.name = "RouteSingleRing"
	_route_single_ring.mesh = _ring_mesh
	_route_single_ring.layers = _dev_layer()
	_route_single_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_route_single_ring.material_override = _ring_selected_material
	_route_single_ring.visible = false
	add_child(_route_single_ring)


## Kreis mit radius um center (Welt, am Boden) beim Setzen eines Spawners
## (#139); valid = false (außerhalb aller Gebiete) zeigt
## placement_invalid_color.
func show_spawn_preview(center: Vector3, radius: float, valid: bool) -> void:
	if _spawn_preview == null:
		return
	var r := maxf(radius, 0.01)
	_spawn_preview.global_transform = Transform3D(Basis.from_scale(Vector3(r, 1.0, r)), center + Vector3.UP * 0.1)
	_placement_material.albedo_color = settings.placement_color if valid else settings.placement_invalid_color
	_spawn_preview.visible = true


func hide_spawn_preview() -> void:
	if _spawn_preview != null:
		_spawn_preview.visible = false


func is_spawn_preview_visible() -> bool:
	return _spawn_preview != null and _spawn_preview.visible


## Mitte des Kreises beim Setzen (für Tests und die Tour).
func get_spawn_preview_center() -> Vector3:
	return _spawn_preview.global_position if _spawn_preview != null else Vector3.ZERO


# --- NPC setzen (#164) ----------------------------------------------------------------

## Markierung (Würfel mit Pfeil nach -Z, Beschriftung text) an at (Welt, am
## Boden) beim Setzen eines NPCs; valid = false (außerhalb aller Gebiete)
## zeigt placement_invalid_color.
func show_npc_preview(at: Vector3, text: String, valid: bool) -> void:
	if _npc_preview == null:
		_npc_preview = _marker_body(_placement_material)
		_npc_preview.name = "NpcPreview"
		add_child(_npc_preview)
	_npc_preview.global_transform = Transform3D(Basis.IDENTITY, at)
	(_npc_preview.get_node(^"Label") as Label3D).text = text
	_placement_material.albedo_color = settings.placement_color if valid else settings.placement_invalid_color
	_npc_preview.visible = true


func hide_npc_preview() -> void:
	if _npc_preview != null:
		_npc_preview.visible = false


func is_npc_preview_visible() -> bool:
	return _npc_preview != null and _npc_preview.visible


## Stelle und Beschriftung der Markierung beim Setzen (Tests, Tour).
func get_npc_preview_position() -> Vector3:
	return _npc_preview.global_position if _npc_preview != null else Vector3.ZERO


func get_npc_preview_text() -> String:
	return (_npc_preview.get_node(^"Label") as Label3D).text if _npc_preview != null else ""


# --- Spawnbereiche (#107) ------------------------------------------------------------

## Kreise für alle Spawnbereiche unter nodes anlegen.
func show_spawn_areas(nodes: Array[Node3D]) -> void:
	clear_spawn_areas()
	for node in nodes:
		if not is_instance_valid(node) or not node is EnemySpawnArea:
			continue
		var area := node as EnemySpawnArea
		var count := 1 if BuildSelection.has_radius_handle(area) else maxi(1, area.get_fixed_points().size())
		var route_count := area.get_route_points().size()
		if route_count > 0:
			# Route (#145): ein kleiner Kreis je Wegpunkt, Strecken dazwischen.
			count = route_count
			var segments := route_count if area.route_modus == EnemySpawnArea.RouteMode.RUNDLAUF else route_count - 1
			var lines: Array = []
			for i in segments:
				var line := MeshInstance3D.new()
				line.name = "Route_%s_%d" % [area.name, i]
				line.mesh = _segment_mesh
				line.layers = _dev_layer()
				line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				line.material_override = _ring_material
				add_child(line)
				lines.append(line)
			_route_lines[area] = lines
		var rings: Array = []
		for i in count:
			var ring := MeshInstance3D.new()
			ring.name = "Ring_%s_%d" % [area.name, i]
			ring.mesh = _ring_mesh
			ring.layers = _dev_layer()
			ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ring.material_override = _ring_material
			add_child(ring)
			rings.append(ring)
		_rings[area] = rings
	_update_rings()


func clear_spawn_areas() -> void:
	for area: Variant in _rings:
		for ring: Variant in _rings[area]:
			if is_instance_valid(ring):
				ring.queue_free()
	_rings.clear()
	for area: Variant in _route_lines:
		for line: Variant in _route_lines[area]:
			if is_instance_valid(line):
				line.queue_free()
	_route_lines.clear()
	if _handle != null:
		_handle.visible = false


## Anzahl der Spawnbereiche mit Kreis (für Tests und die Tour).
func get_spawn_ring_count() -> int:
	return _rings.size()


## Kreise eines Spawnbereichs (MeshInstance3D) oder [].
func get_rings_for(area: Object) -> Array:
	return _rings.get(area, [])


## Strecken der Route eines Spawnbereichs (#145, MeshInstance3D) oder [].
func get_route_lines_for(area: Object) -> Array:
	return _route_lines.get(area, [])


## Aktiven Wegpunkt des ausgewählten Bereichs setzen (#146, -1 = keiner).
func set_active_route_point(index: int) -> void:
	_active_route_point = index
	_update_rings()


func get_active_route_point() -> int:
	return _active_route_point


## Sichtbare Nummern der Wegpunkte (#146), z. B. ["1", "2", "3"].
func get_route_label_texts() -> PackedStringArray:
	var result := PackedStringArray()
	for label in _route_labels:
		if label.visible:
			result.append(label.text)
	return result


## Kreis um einen einzelnen Wegpunkt sichtbar (#146)?
func is_route_single_ring_visible() -> bool:
	return _route_single_ring != null and _route_single_ring.visible


## Nummern und Einzelkreis am ausgewählten Bereich nachführen (#146).
func _update_route_edit() -> void:
	var area: EnemySpawnArea = null
	if is_instance_valid(_selected) and _selected is EnemySpawnArea and _selected.is_inside_tree() \
			and _selected.is_visible_in_tree():
		area = _selected as EnemySpawnArea
	var markers: Array[Marker3D] = BuildSelection.route_markers(area)
	while _route_labels.size() < markers.size():
		var label := Label3D.new()
		label.name = "RouteNumber%d" % (_route_labels.size() + 1)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.fixed_size = true
		label.pixel_size = settings.route_label_pixel_size
		label.font_size = LABEL_FONT_SIZE
		label.no_depth_test = true
		label.layers = _dev_layer()
		add_child(label)
		_route_labels.append(label)
	for i in _route_labels.size():
		var label := _route_labels[i]
		label.visible = i < markers.size()
		if label.visible:
			label.text = str(i + 1)
			label.global_position = BuildSelection.marker_position(markers[i]) + Vector3.UP * settings.marker_label_height
	if _route_single_ring != null:
		_route_single_ring.visible = markers.size() == 1
		if _route_single_ring.visible:
			var r := settings.spawn_point_ring_radius
			_route_single_ring.global_transform = Transform3D(Basis.from_scale(Vector3(r, 1.0, r)),
					BuildSelection.marker_position(markers[0]) + Vector3.UP * 0.1)


func is_radius_handle_visible() -> bool:
	return _handle != null and _handle.visible


func get_radius_handle_position() -> Vector3:
	return _handle.global_position if _handle != null else Vector3.ZERO


func _update_rings() -> void:
	if _handle == null:
		return
	var handle_area: EnemySpawnArea = null
	for node: Variant in _rings:
		var rings: Array = _rings[node]
		var alive := is_instance_valid(node) and (node as Node).is_inside_tree()
		var area: EnemySpawnArea = node if alive else null
		var selected := alive and area == _selected
		for i in rings.size():
			var ring := rings[i] as MeshInstance3D
			ring.visible = alive and area.is_visible_in_tree()
			if not ring.visible:
				continue
			var bright := selected or (alive and _group.has(area))
			if selected and _active_route_point >= 0 and area.has_route():
				bright = i == _active_route_point
			ring.material_override = _ring_selected_material if bright else _ring_material
			var center := BuildSelection.marker_position(area)
			var r := settings.spawn_point_ring_radius
			var route := area.get_route_points()
			if not route.is_empty():
				if i < route.size():
					center = BuildSelection.marker_position(route[i])
			elif BuildSelection.has_radius_handle(area):
				r = maxf(area.radius, 0.01)
			else:
				var points := area.get_fixed_points()
				if i < points.size():
					center = BuildSelection.marker_position(points[i])
			ring.global_transform = Transform3D(Basis.from_scale(Vector3(r, 1.0, r)), center + Vector3.UP * 0.1)
		if selected and BuildSelection.has_radius_handle(area):
			handle_area = area
		_update_route_lines(node, alive and area.is_visible_in_tree(), selected)
	_update_route_edit()
	_handle.visible = handle_area != null
	if handle_area != null:
		_handle.global_position = BuildSelection.radius_handle_position(handle_area) \
				+ Vector3.UP * settings.radius_handle_size * 0.5


## Hüllbox-Vorschau beim Setzen (#106): local_box in den Koordinaten des
## künftigen Objekts, frame = seine Lage in der Welt; valid = false
## (außerhalb aller Gebiete) zeigt die Farbe placement_invalid_color.
func show_placement(local_box: AABB, frame: Transform3D, valid: bool) -> void:
	if _placement == null:
		return
	var size := local_box.size + Vector3.ONE * settings.highlight_margin * 2.0
	_placement.global_transform = frame * Transform3D(Basis.from_scale(size), local_box.get_center())
	_placement_material.albedo_color = settings.placement_color if valid else settings.placement_invalid_color
	_placement.visible = true


func hide_placement() -> void:
	if _placement != null:
		_placement.visible = false


func is_placement_visible() -> bool:
	return _placement != null and _placement.visible


## Lage der Vorschau (für Tests und die Bildschirmfoto-Tour).
func get_placement_transform() -> Transform3D:
	return _placement.global_transform if _placement != null else Transform3D.IDENTITY


## Umriss um node zeigen (null = keiner); beendet eine Mehrfachauswahl.
func set_selected(node: Node3D) -> void:
	_selected = node
	if node != null:
		_selected_box = BuildSelection.local_visual_aabb(node)
	_group.clear()
	_group_boxes.clear()
	_update_highlight()
	_update_rings()


## Mehrfachauswahl (#156): ein Umriss je Knoten, kein Radius-Griff, keine
## Wegpunkt-Nummern.
func set_group(nodes: Array[Node3D]) -> void:
	_selected = null
	_group = nodes.duplicate()
	_group_boxes.clear()
	for node in _group:
		_group_boxes[node] = BuildSelection.local_visual_aabb(node)
	while _group_highlights.size() < _group.size():
		var instance := MeshInstance3D.new()
		instance.name = "GroupHighlight%d" % (_group_highlights.size() + 1)
		instance.mesh = _highlight.mesh
		instance.layers = _dev_layer()
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		instance.material_override = _highlight.material_override
		instance.visible = false
		add_child(instance)
		_group_highlights.append(instance)
	_update_highlight()
	_update_rings()


## Anzahl sichtbarer Umrisse (Einzel- und Gruppenauswahl, #156).
func get_highlight_count() -> int:
	var count := 1 if _highlight != null and _highlight.visible else 0
	for instance in _group_highlights:
		if instance.visible:
			count += 1
	return count


## Markierungen für alle Knoten ohne sichtbares Mesh anlegen.
func show_markers(nodes: Array[Node3D]) -> void:
	clear_markers()
	for node in nodes:
		if is_instance_valid(node) and not BuildSelection.has_visual(node):
			var marker := _create_marker(node)
			add_child(marker)
			_markers[marker] = node
	_update_markers()


func clear_markers() -> void:
	for marker: Node3D in _markers:
		if is_instance_valid(marker):
			marker.queue_free()
	_markers.clear()


func get_marker_count() -> int:
	return _markers.size()


## Beschriftungen aller Markierungen neu lesen (#164: NPC-Name aus npcs.csv,
## z. B. nach Rückgängig oder einer Namensänderung in #176).
func refresh_marker_labels() -> void:
	for marker: Node3D in _markers:
		var node := _markers[marker]
		if is_instance_valid(node) and is_instance_valid(marker):
			(marker.get_node(^"Label") as Label3D).text = marker_text(node)


## Beschriftung der Markierung: Knotenname, bei NPC-Punkten (#164)
## „Name (npc_id)“ bzw. „? npc_id“.
static func marker_text(node: Node3D) -> String:
	if node is NpcSpawnPoint:
		return BuildSelection.npc_label((node as NpcSpawnPoint).npc_id, BuildSelection.build_mode_of(node))
	return String(node.name)


## Text der Markierung zu node ("" ohne Markierung).
func get_marker_text(node: Node3D) -> String:
	var marker := get_marker_for(node)
	return (marker.get_node(^"Label") as Label3D).text if marker != null else ""


## Markierung zu node oder null.
func get_marker_for(node: Node3D) -> Node3D:
	for marker: Node3D in _markers:
		if _markers[marker] == node:
			return marker
	return null


func is_highlight_visible() -> bool:
	return get_highlight_count() > 0


func _process(_delta: float) -> void:
	_update_highlight()
	_update_markers()
	_update_rings()


func _update_highlight() -> void:
	if _highlight == null:
		return
	# Mehrfachauswahl (#156): ein Umriss je Knoten.
	for i in _group_highlights.size():
		var item: Variant = _group[i] if i < _group.size() else null
		var alive := is_instance_valid(item) and (item as Node3D).is_inside_tree()
		_group_highlights[i].visible = alive
		if alive:
			var node := item as Node3D
			if (_group_boxes.get(node, AABB()) as AABB).size == Vector3.ZERO:
				_group_boxes[node] = BuildSelection.local_visual_aabb(node)
			_place_outline(_group_highlights[i], node, _group_boxes[node])
	if _selected == null or not is_instance_valid(_selected) or not _selected.is_inside_tree():
		_highlight.visible = false
		return
	# Frisch gesetzte CSG-Objekte (#106) haben ihre Hüllbox erst ein Bild
	# später: solange neu messen.
	if _selected_box.size == Vector3.ZERO:
		_selected_box = BuildSelection.local_visual_aabb(_selected)
	_place_outline(_highlight, _selected, _selected_box)
	_highlight.visible = true


## Umriss instance um node legen (box = lokale Hüllbox, Größe null:
## unsichtbarer Punkt, dann um seine Markierung).
func _place_outline(instance: MeshInstance3D, node: Node3D, box: AABB) -> void:
	var frame := node.global_transform
	if box.size == Vector3.ZERO:
		# Unsichtbarer Punkt: Umriss um seine Markierung (bei Spawnbereichen
		# nicht um die ganze Kreisfläche, #107).
		var marker_box := BuildSelection.marker_box(node, settings)
		box = AABB(Vector3.ZERO - marker_box.size * 0.5, marker_box.size)
		frame = Transform3D(Basis(Vector3.UP, BuildSelection.yaw_of(frame.basis)), marker_box.get_center())
	var size := box.size + Vector3.ONE * settings.highlight_margin * 2.0
	instance.global_transform = frame * Transform3D(Basis.from_scale(size), box.get_center())


func _update_markers() -> void:
	for marker: Node3D in _markers:
		var node := _markers[marker]
		if not is_instance_valid(node) or not node.is_inside_tree():
			marker.visible = false
			continue
		marker.visible = node.is_visible_in_tree()
		marker.global_transform = Transform3D(Basis(Vector3.UP, BuildSelection.yaw_of(node.global_transform.basis)),
				BuildSelection.marker_position(node))


## Würfel mit Pfeil nach -Z und Beschriftung.
func _create_marker(node: Node3D) -> Node3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = settings.marker_color
	var root := _marker_body(material)
	root.name = MARKER_PREFIX + String(node.name)
	(root.get_node(^"Label") as Label3D).text = marker_text(node)
	return root


## Würfel mit Pfeil nach -Z und leerer Beschriftung „Label“ (Markierung und
## Vorschau beim Setzen eines NPCs, #164).
func _marker_body(material: Material) -> Node3D:
	var root := Node3D.new()
	var s := settings.marker_size
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * s
	root.add_child(_mesh_instance(cube, material, Vector3(0, s * 0.5, 0)))
	var length := settings.marker_arrow_length
	var shaft := BoxMesh.new()
	shaft.size = Vector3(SHAFT_WIDTH, SHAFT_WIDTH, length)
	root.add_child(_mesh_instance(shaft, material, Vector3(0, s * 0.5, -length * 0.5)))
	var tip := PrismMesh.new()
	tip.size = Vector3(s * 0.6, s * 0.6, SHAFT_WIDTH)
	var tip_instance := _mesh_instance(tip, material, Vector3(0, s * 0.5, -length))
	# Spitze des Prismas (+Y) zeigt nach -Z.
	tip_instance.rotation.x = -PI / 2.0
	root.add_child(tip_instance)
	var label := Label3D.new()
	label.name = "Label"
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = LABEL_PIXEL_SIZE
	label.font_size = LABEL_FONT_SIZE
	label.layers = _dev_layer()
	label.position = Vector3(0, s + settings.marker_label_height, 0)
	root.add_child(label)
	return root


func _mesh_instance(mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.layers = _dev_layer()
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.position = at
	return instance


func _dev_layer() -> int:
	return 1 << (WorldZone.DEV_RENDER_LAYER - 1)


## Strecken der Route (#145) zwischen den Wegpunkten setzen.
func _update_route_lines(node: Variant, visible_now: bool, selected: bool) -> void:
	var lines: Array = _route_lines.get(node, [])
	if lines.is_empty():
		return
	var points: Array[Marker3D] = (node as EnemySpawnArea).get_route_points() if visible_now else []
	for i in lines.size():
		var line := lines[i] as MeshInstance3D
		line.visible = visible_now and points.size() >= 2
		if not line.visible:
			continue
		line.material_override = _ring_selected_material if selected else _ring_material
		var a := BuildSelection.marker_position(points[i % points.size()]) + Vector3.UP * 0.1
		var b := BuildSelection.marker_position(points[(i + 1) % points.size()]) + Vector3.UP * 0.1
		var offset := b - a
		if offset.length() < 0.001:
			line.visible = false
			continue
		var basis := Basis.looking_at(offset.normalized(), Vector3.UP if absf(offset.normalized().y) < 0.99 else Vector3.RIGHT)
		# looking_at blickt nach −Z; die Strecke läuft nach +Z.
		line.global_transform = Transform3D(Basis(basis.x, basis.y, -basis.z * offset.length()), a)


## Unbeleuchtete Linienfarbe, auch durch Gelände sichtbar (#107).
func _line_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.no_depth_test = true
	material.albedo_color = color
	return material


## Strecke von (0, 0, 0) nach (0, 0, 1) (#145).
static func _segment_lines_mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3(0.0, 0.0, 1.0)])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
	return mesh


## Kreis mit Radius 1 in der XZ-Ebene aus 64 Linienstücken (#107).
static func _circle_lines_mesh() -> ArrayMesh:
	const SEGMENTS := 64
	var points: PackedVector3Array = []
	for i in SEGMENTS:
		var a := TAU * i / SEGMENTS
		var b := TAU * (i + 1) / SEGMENTS
		points.append(Vector3(cos(a), 0.0, sin(a)))
		points.append(Vector3(cos(b), 0.0, sin(b)))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
	return mesh


## Die zwölf Kanten eines Würfels der Kantenlänge 1 um den Ursprung.
static func _box_lines_mesh() -> ArrayMesh:
	var corners: PackedVector3Array = []
	for i in 8:
		corners.append(Vector3((i & 1) - 0.5, ((i >> 1) & 1) - 0.5, ((i >> 2) & 1) - 0.5))
	var points: PackedVector3Array = []
	for i in 8:
		for bit in [1, 2, 4]:
			if i & bit == 0:
				points.append(corners[i])
				points.append(corners[i | bit])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
	return mesh
