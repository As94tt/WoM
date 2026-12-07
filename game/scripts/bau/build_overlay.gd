class_name BuildOverlay
extends Node3D
## Graubox-Anzeigen des Bau-Modus (Ticket #131, W1b), Kind von BuildMode:
## - Umriss um das ausgewählte Objekt (Kanten seiner Hüllbox, dreht sich mit),
## - Markierungen für unsichtbare Punkte (Teleport, Start, Wiedereinstieg,
##   NPC-Punkte): kleiner Würfel mit Pfeil in Blickrichtung (-Z) und dem
##   Knotennamen als Beschriftung.
## Alles liegt auf der Entwicklungs-Sichtebene 2 (WorldZone.DEV_RENDER_LAYER),
## - seit #106 die Hüllbox-Vorschau beim Setzen aus dem Katalog (Umriss, keine
##   halbtransparente Kopie des Modells).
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
var _placement: MeshInstance3D = null
var _placement_material: StandardMaterial3D = null
## Markierung → Knoten
var _markers: Dictionary[Node3D, Node3D] = {}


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


## Umriss um node zeigen (null = keiner).
func set_selected(node: Node3D) -> void:
	_selected = node
	if node != null:
		_selected_box = BuildSelection.local_visual_aabb(node)
	_update_highlight()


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


## Markierung zu node oder null.
func get_marker_for(node: Node3D) -> Node3D:
	for marker: Node3D in _markers:
		if _markers[marker] == node:
			return marker
	return null


func is_highlight_visible() -> bool:
	return _highlight != null and _highlight.visible


func _process(_delta: float) -> void:
	_update_highlight()
	_update_markers()


func _update_highlight() -> void:
	if _highlight == null:
		return
	if _selected == null or not is_instance_valid(_selected) or not _selected.is_inside_tree():
		_highlight.visible = false
		return
	# Frisch gesetzte CSG-Objekte (#106) haben ihre Hüllbox erst ein Bild
	# später: solange neu messen.
	if _selected_box.size == Vector3.ZERO:
		_selected_box = BuildSelection.local_visual_aabb(_selected)
	var box := _selected_box
	var frame := _selected.global_transform
	if box.size == Vector3.ZERO:
		# Unsichtbarer Punkt: Umriss um seine Markierung.
		var marker_box := BuildSelection.pick_box(_selected, settings)
		box = AABB(Vector3.ZERO - marker_box.size * 0.5, marker_box.size)
		frame = Transform3D(Basis(Vector3.UP, BuildSelection.yaw_of(frame.basis)), marker_box.get_center())
	var size := box.size + Vector3.ONE * settings.highlight_margin * 2.0
	_highlight.global_transform = frame * Transform3D(Basis.from_scale(size), box.get_center())
	_highlight.visible = true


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
	var root := Node3D.new()
	root.name = MARKER_PREFIX + String(node.name)
	var material := StandardMaterial3D.new()
	material.albedo_color = settings.marker_color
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
	label.text = String(node.name)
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
