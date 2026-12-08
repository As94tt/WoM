class_name BuildSpawnerPreview
extends Node3D
## Spawner-Vorschau im Bau-Modus (Ticket #142, W3c): zeigt, wo und welche
## Gegner ein Spawnbereich erscheinen lassen würde, ohne echte Gegner, ohne
## KI, ohne zu speichern. Kind von BuildMode, angelegt von
## BuildSpawnerEditor (Button „Vorschau“ im Spawner-Panel).
##
## show_for würfelt wie das Spiel (SpawnRoll.choose, dann
## EnemySpawnArea.get_spawn_point, gleiche Reihenfolge), aber mit den
## übergebenen Spaltenwerten (ungespeicherter Stand) und einem eigenen
## Zufallsgenerator: Kreis (zufällige Stellen), feste Punkte (je Punkt
## einer), Route (Platz i an Wegpunkt i mod Anzahl) und Kolonne (alle am
## ersten Wegpunkt, seitlich versetzt). Höchstens ein Seltener per Chance,
## wie im Spiel. Die Höhe kommt nur aus dem Gelände (SpawnRoll.on_terrain),
## nicht vom NavMesh: Im Spiel kann der Ort bis zu
## EnemySpawnManager.NAV_SNAP_MAX Meter abweichen.
##
## Je Gegner eine Graubox-Kapsel (Farbe des Platzhalters „Spawn“,
## spawn.tres, unbeleuchtet) mit kurzem Strich in Blickrichtung und einem
## Label3D „Name, Stufe“ (bei Chance-Seltenen „(selten)“), alles auf der
## Sichtebene WorldZone.DEV_RENDER_LAYER. Höchstens
## BuildEditSettings.spawn_preview_max Kapseln. Seltene nach Zeit
## (selten_zeit_*) bekommen keine Kapsel, nur eine Textzeile
## (get_rare_line) im Panel. Rein lokal, kein Netzwerk.

## Label der Kapsel: Gegnername (gegner.csv), Stufe.
const LABEL_FORMAT := "%s, Stufe %d"
const RARE_SUFFIX := " (selten)"
const RARE_LINE := "Selten nach %s min: %s, %s"
## Label über der Kapsel (Meter über dem Kapselkopf).
const LABEL_GAP := 0.5
## Stehen Kapseln näher als LABEL_CROWD_DISTANCE (Meter, waagerecht), rückt
## das Label jeder weiteren um LABEL_STEP nach oben, damit es lesbar bleibt.
const LABEL_CROWD_DISTANCE := 1.5
const LABEL_STEP := 0.45
## Strich in Blickrichtung: Länge, Dicke und Höhe am Körper (Meter).
const DIRECTION_LENGTH := 0.6
const DIRECTION_THICKNESS := 0.1
const DIRECTION_HEIGHT := 1.4

var settings: BuildEditSettings = BuildMode.EDIT_SETTINGS
## Zeile eines Gegners (gegner.csv) oder null; als Callable, damit Tests und
## die Bildschirmfoto-Tour fehlende IDs nachstellen können (die Datenprüfung
## lässt sie sonst nicht zu).
var enemy_row: Callable = func(enemy_id: StringName) -> TableRow: return Data.gegner(enemy_id)

var _rng := RandomNumberGenerator.new()
var _area: EnemySpawnArea = null
## Je Kapsel {"id", "level", "rare", "text", "transform"}.
var _entries: Array[Dictionary] = []
var _rare_line := ""
var _material: StandardMaterial3D = null


func _init() -> void:
	name = "SpawnerPreview"
	_rng.randomize()


## Für Tests: Zufall mit festem Startwert.
func set_seed(value: int) -> void:
	_rng.seed = value


## Vorschau für area mit den Spaltenwerten values (Spalte → Wert, z. B.
## SpawnRoll.values_from_cells). Ersetzt eine vorherige Vorschau. Gibt die
## Anzahl der Kapseln zurück (0 = keine Gegner, z. B. kein Gewicht über 0
## oder nur fehlende IDs).
func show_for(area: EnemySpawnArea, values: Dictionary) -> int:
	clear()
	if area == null or values.is_empty():
		return 0
	_area = area
	var tree := area.get_tree() if area.is_inside_tree() else null
	var count := mini(area.get_slot_count(values), maxi(0, settings.spawn_preview_max))
	var rare_shown := false
	for i in count:
		var choice := SpawnRoll.choose(values, _rng, rare_shown, false)
		var enemy_id: StringName = choice[0]
		var row: TableRow = enemy_row.call(enemy_id) if enemy_id != &"" else null
		if row == null:
			# Wie im Spiel: ohne gültigen Gegner keine Stelle würfeln.
			continue
		var at := SpawnRoll.on_terrain(tree, area.get_spawn_point(i, _rng, values))
		var rare := bool(choice[2])
		rare_shown = rare_shown or rare
		var level := clampi(int(choice[1]), 1, Data.hoechste_stufe())
		var text := LABEL_FORMAT % [str(row.get_value("name", enemy_id)), level]
		if rare:
			text += RARE_SUFFIX
		# Dicht beieinander (Kolonne, feste Punkte nah): Label gestaffelt.
		var crowd := 0
		for other in _entries:
			var o: Vector3 = (other["transform"] as Transform3D).origin
			if Vector2(o.x - at.origin.x, o.z - at.origin.z).length() < LABEL_CROWD_DISTANCE:
				crowd += 1
		_entries.append({"id": enemy_id, "level": level, "rare": rare, "text": text, "transform": at})
		_add_capsule(at, text, crowd)
	_rare_line = rare_timer_text(values)
	return _entries.size()


## Vorschau entfernen.
func clear() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_entries.clear()
	_rare_line = ""
	_area = null


## Ist gerade eine Vorschau zu sehen (mindestens eine Kapsel oder die
## Zeile des Zeit-Seltenen)?
func is_shown() -> bool:
	return not _entries.is_empty() or _rare_line != ""


## Bereich der aktuellen Vorschau oder null.
func get_area() -> EnemySpawnArea:
	return _area if is_instance_valid(_area) else null


func get_entries() -> Array[Dictionary]:
	return _entries


func get_capsule_count() -> int:
	return _entries.size()


## Zeile des seltenen Gegners nach Zeit (leer, wenn es keinen gibt).
func get_rare_line() -> String:
	return _rare_line


## „Selten nach 20–40 min: Grauschnauze, Stufe 6“ bzw. "" ohne Seltenen
## nach Zeit. Ohne eigene Stufe gilt der Bereich der Gruppe.
static func rare_timer_text(values: Dictionary) -> String:
	if not SpawnRoll.has_rare_timer(values):
		return ""
	var rare_id := str(values.get("selten_gegner", ""))
	var row := Data.gegner(StringName(rare_id))
	var rare_name := str(row.get_value("name", rare_id)) if row != null else rare_id
	var rare_level := int(values.get("selten_stufe", 0))
	var low := int(values.get("stufe_min", 1))
	var high := maxi(low, int(values.get("stufe_max", low)))
	var level_text := "Stufe %d" % rare_level if rare_level > 0 \
			else ("Stufe %d" % low if low == high else "Stufe %d–%d" % [low, high])
	var min_s := float(values.get("selten_zeit_min_s", 0.0))
	var max_s := maxf(min_s, float(values.get("selten_zeit_max_s", 0.0)))
	var time_text := _minutes(max_s) if is_equal_approx(min_s, max_s) \
			else "%s–%s" % [_minutes(min_s), _minutes(max_s)]
	return RARE_LINE % [time_text, rare_name, level_text]


static func _minutes(seconds: float) -> String:
	var minutes := seconds / 60.0
	if is_equal_approx(minutes, roundf(minutes)):
		return str(int(roundf(minutes)))
	return String.num(minutes, 1).replace(".", ",")


func _capsule_material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_material.albedo_color = EnemySpawnArea.SPAWN_KIND.color
	return _material


func _add_capsule(at: Transform3D, text: String, crowd: int) -> void:
	var layer := 1 << (WorldZone.DEV_RENDER_LAYER - 1)
	var height := settings.spawn_preview_height
	var radius := settings.spawn_preview_radius
	var root := Node3D.new()
	root.name = "Kapsel%d" % _entries.size()
	root.transform = at
	var capsule := CapsuleMesh.new()
	capsule.height = height
	capsule.radius = radius
	capsule.material = _capsule_material()
	var body := MeshInstance3D.new()
	body.name = "Koerper"
	body.mesh = capsule
	body.layers = layer
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.position = Vector3.UP * height * 0.5
	root.add_child(body)
	# Blickrichtung (-Z) als kurzer Strich vor dem Körper.
	var stick := BoxMesh.new()
	stick.size = Vector3(DIRECTION_THICKNESS, DIRECTION_THICKNESS, DIRECTION_LENGTH)
	stick.material = _capsule_material()
	var direction := MeshInstance3D.new()
	direction.name = "Blick"
	direction.mesh = stick
	direction.layers = layer
	direction.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	direction.position = Vector3(0.0, minf(DIRECTION_HEIGHT, height * 0.7), -(radius + DIRECTION_LENGTH * 0.5))
	root.add_child(direction)
	var label := Label3D.new()
	label.name = "Name"
	label.text = text
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = EnemySpawnArea.DEBUG_LABEL_PIXEL
	label.no_depth_test = true
	label.layers = layer
	label.position = Vector3.UP * (height + LABEL_GAP + crowd * LABEL_STEP)
	root.add_child(label)
	add_child(root)
