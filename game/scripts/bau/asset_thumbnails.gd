class_name AssetThumbnails
extends Node
## Vorschaubilder des Asset-Katalogs (Ticket #106). Keine PNG-Dateien im
## Repo: Jede Szene wird beim ersten Bedarf in einem eigenen SubViewport
## (eigene 3D-Welt, durchsichtiger Hintergrund, ein Licht) gerendert und
## unter cache_dir als PNG zwischengespeichert. Schlüssel ist Pfad +
## Änderungszeit der Szene, ein geändertes Asset bekommt also ein neues Bild.
## Liegt neben der Szene eine gleichnamige .png, hat sie Vorrang.
##
## Gerendert wird eins nach dem anderen (auch bei pausierter Welt); ohne
## Grafik (headless) gibt es keine Bilder, der Katalog zeigt dann nur Text.

## Bild für scene_path ist fertig.
signal thumbnail_ready(scene_path: String, texture: Texture2D)

## Blickrichtung der Vorschaukamera (schräg von vorn oben).
const VIEW_DIRECTION := Vector3(1.0, 0.8, 1.4)
const CAMERA_FOV := 35.0
## Bilder bis zum Abholen; erst danach ist der SubViewport gezeichnet.
const SETTLE_FRAMES := 2

var cache_dir := "user://katalog_vorschau"
var size := 128

## Szenenpfad → Texture2D (fertig) bzw. null (fehlgeschlagen).
var _textures: Dictionary = {}
var _queue: PackedStringArray = []
var _busy := false


func _init() -> void:
	name = "AssetThumbnails"
	process_mode = Node.PROCESS_MODE_ALWAYS


## Rendern möglich (nicht headless)?
static func can_render() -> bool:
	return DisplayServer.get_name() != "headless"


## Schlüssel des Zwischenspeichers: Pfad + Änderungszeit.
static func cache_key(scene_path: String) -> String:
	return ("%s|%d" % [scene_path, FileAccess.get_modified_time(scene_path)]).md5_text()


func cache_path(scene_path: String) -> String:
	return cache_dir.path_join(cache_key(scene_path) + ".png")


## Fertiges Bild oder null. Fehlt es, wird es (einmal) angefordert;
## thumbnail_ready meldet es dann.
func get_thumbnail(scene_path: String) -> Texture2D:
	if _textures.has(scene_path):
		return _textures[scene_path]
	var texture := _load_existing(scene_path)
	if texture != null:
		_textures[scene_path] = texture
		return texture
	if can_render() and not _queue.has(scene_path):
		_queue.append(scene_path)
		_next.call_deferred()
	return null


## Gleichnamige .png neben der Szene oder Bild aus dem Zwischenspeicher.
func _load_existing(scene_path: String) -> Texture2D:
	var sidecar := scene_path.get_basename() + ".png"
	if ResourceLoader.exists(sidecar, "Texture2D"):
		return load(sidecar) as Texture2D
	for file in [sidecar, cache_path(scene_path)]:
		if FileAccess.file_exists(file):
			var image := Image.load_from_file(ProjectSettings.globalize_path(file))
			if image != null and not image.is_empty():
				return ImageTexture.create_from_image(image)
	return null


func _next() -> void:
	if _busy or _queue.is_empty() or not is_inside_tree():
		return
	_busy = true
	var scene_path := _queue[0]
	_queue.remove_at(0)
	var texture := await _render(scene_path)
	_textures[scene_path] = texture
	_busy = false
	if texture != null:
		thumbnail_ready.emit(scene_path, texture)
	_next()


## Szene in einem SubViewport rendern und speichern; Texture2D oder null.
func _render(scene_path: String) -> Texture2D:
	var scene := load(scene_path) as PackedScene
	if scene == null:
		return null
	var viewport := SubViewport.new()
	viewport.size = Vector2i(size, size)
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var instance := scene.instantiate() as Node3D
	viewport.add_child(instance)
	var light := DirectionalLight3D.new()
	viewport.add_child(light)
	light.look_at_from_position(Vector3(2, 4, 3), Vector3.ZERO)
	var camera := Camera3D.new()
	camera.fov = CAMERA_FOV
	viewport.add_child(camera)
	# CSG-Formen bekommen ihre Hüllbox erst im nächsten Bild.
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	if not is_instance_valid(instance):
		viewport.queue_free()
		return null
	var box := instance.global_transform * BuildSelection.local_visual_aabb(instance)
	if box.size == Vector3.ZERO:
		box = AABB(instance.global_position - Vector3.ONE * 0.5, Vector3.ONE)
	var radius := maxf(box.size.length() * 0.5, 0.1)
	var distance := radius / sin(deg_to_rad(CAMERA_FOV) * 0.5) * 1.05
	var center := box.get_center()
	camera.look_at_from_position(center + VIEW_DIRECTION.normalized() * distance, center)
	camera.near = maxf(distance - radius * 2.0, 0.05)
	camera.far = distance + radius * 2.0
	camera.current = true
	for i in SETTLE_FRAMES:
		await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image() if is_instance_valid(viewport) else null
	if is_instance_valid(viewport):
		viewport.queue_free()
	if image == null or image.is_empty():
		return null
	DirAccess.make_dir_recursive_absolute(cache_dir)
	image.save_png(cache_path(scene_path))
	return ImageTexture.create_from_image(image)
