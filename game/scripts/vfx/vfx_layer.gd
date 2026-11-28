class_name VfxLayer
extends Resource
## Ein wiederverwendbarer VFX-Baustein (Ticket #77): eine Textur aus
## game/assets/vfx/ mit Darstellungsart, Größe, Lebensdauer, Bewegung und
## Blendmodus. Bausteine sind farblos; die Farbe kommt zur Laufzeit aus dem
## Farbschema des VfxSet (VfxPalette, data/vfx/farben.tres) über die Rolle
## (color_role). Datensätze in res://data/vfx/bausteine/.
##
## Flipbooks (4×4-Raster, z. B. flame_loop_4x4_16fps.png) erkennt der Baustein
## am Dateinamen: Raster und Bildrate stehen dort, „_loop_“ = Schleife.
##
## Reine Darstellung: Bausteine verändern nie Spielwerte, Radien oder Zeiten.

## Darstellungsart:
## PARTICLES – GPUParticles3D (Funken, Splitter, Staub, Glühen, Flipbooks)
## GROUND    – Decal auf dem Boden (Ringe, Zonen), von oben projiziert
## BEAM      – gestrecktes Band vom Wirker zum Ziel (Blitzbögen, Ketten)
enum Kind { PARTICLES, GROUND, BEAM }
## Blendmodus: ADD für Leuchten, Funken, Magie; MIX für Rauch, Staub, Blut.
enum Blend { ADD, MIX }
## Ausrichtung der Partikel:
## BILLBOARD – zur Kamera gedreht
## VELOCITY  – entlang der Flugrichtung gestreckt (Schlieren, Splitter)
## FLAT      – waagrecht auf dem Boden (Druckwellen, Kreise um die Füße)
enum Facing { BILLBOARD, VELOCITY, FLAT }
## Farbrolle im Farbschema (VfxColorScheme). SHADE = dunkler, satter
## Schatten hinter leuchtenden Effekten (Lesbarkeit vor hellem Grund).
enum ColorRole { CORE, GLOW, ACCENT, SMOKE, SHADE }
## Größe über die Lebensdauer.
enum ScaleCurve { CONSTANT, GROW, SHRINK, POP, EXPAND }
## Deckkraft über die Lebensdauer.
enum AlphaCurve { FADE_OUT, FADE_IN_OUT, FLASH, CONSTANT }
## Ankerpunkt am Körper.
enum Anchor { AUTO, FEET, CHEST, HEAD }

static var _grid_regex: RegEx = null
static var _fps_regex: RegEx = null

@export var texture: Texture2D
@export var kind: Kind = Kind.PARTICLES
@export var blend: Blend = Blend.ADD
@export var facing: Facing = Facing.BILLBOARD
@export var color_role: ColorRole = ColorRole.CORE
## Helligkeit (Faktor auf die Farbe; über 1 = leuchtender).
@export_range(0.0, 8.0, 0.05) var brightness := 1.5
## Anteil der hellen Bildmitte, der zu Weiß aufhellt („heißer Kern“).
@export_range(0.0, 1.0, 0.05) var hot_core := 0.35
@export_range(0.0, 1.0, 0.05) var alpha := 1.0
## Nur ADD: wie stark der Effekt den Hintergrund abdunkelt (0 = rein additiv,
## leuchtet nur auf dunklem Grund; höher = Farbe auch vor hellem Boden lesbar).
@export_range(0.0, 1.0, 0.05) var occlusion := 0.6

@export_group("Partikel")
## Anzahl (bei Schleifen gleichzeitig sichtbar, bei Ausbrüchen insgesamt).
@export_range(1, 256) var amount := 1
## Lebensdauer eines Partikels in Sekunden (Flipbook ohne Schleife: 0 = so
## lange wie die Animation dauert).
@export var lifetime := 0.5
## Einmaliger Ausbruch (true) oder fortlaufend, solange der Effekt läuft.
@export var one_shot := true
## 1 = alle Partikel auf einmal, 0 = gleichmäßig über die Lebensdauer.
@export_range(0.0, 1.0, 0.05) var explosiveness := 1.0
## Größe in Metern (Kantenlänge) und Streuung (0 = alle gleich).
@export var size := 0.5
@export_range(0.0, 1.0, 0.05) var size_random := 0.3
@export var scale_curve: ScaleCurve = ScaleCurve.SHRINK
@export var alpha_curve: AlphaCurve = AlphaCurve.FADE_OUT
## Startgeschwindigkeit (m/s), Richtung (lokal) und Streuwinkel.
@export var velocity := 0.0
@export_range(0.0, 1.0, 0.05) var velocity_random := 0.4
@export var direction := Vector3.UP
@export_range(0.0, 180.0, 1.0) var spread := 180.0
@export var gravity := Vector3.ZERO
@export var damping := 0.0
## Radius der Kugel, aus der Partikel entstehen (0 = Punkt). An Einheiten
## (Treffer, Zustände) kommt der Körperradius dazu, damit die Partikel außen
## am Körper entstehen; flache Ringe wachsen ebenso um den Körper.
@export var emission_radius := 0.0
## Nur auf einem waagrechten Ring (statt Kugel), z. B. um die Füße.
@export var emission_ring := false
## Drehung beim Entstehen: Grundwinkel und zufällige Streuung ± (Grad);
## Drehgeschwindigkeit (Grad/s, Richtung zufällig).
@export var rotation_base := 0.0
@export_range(0.0, 180.0, 1.0) var rotation_range := 180.0
@export var spin := 0.0
## Partikel bleiben am Anker (true) oder bleiben in der Welt zurück (Spuren).
@export var local_coords := true
## Flipbook: Anzahl Durchläufe je Partikel-Lebensdauer (nur Schleifen).
@export var flipbook_loops := 1.0
## Drehung der Textur in Grad (z. B. 45 für diagonal gezeichnete Schlieren,
## damit sie entlang der Flugrichtung liegen).
@export var texture_rotation := 0.0

@export_group("Rauschen")
## Rauschmuster aus game/assets/vfx/noise/ (Wiederholung im Shader).
@export var noise: Texture2D
## Stärke der Flacker- bzw. Auflösungswirkung (0 = aus).
@export_range(0.0, 1.0, 0.05) var noise_strength := 0.0
@export var noise_scale := 1.0
## Bewegung des Rauschens je Sekunde (UV), z. B. aufsteigende Flammen.
@export var noise_scroll := Vector2(0.0, -0.6)

@export_group("Platzierung")
## Ankerpunkt am Körper (AUTO = je Phase: Treffer/Zustand Brust, Boden Füße,
## Wirken Hände). Höhe richtet sich nach der Körpergröße der Einheit.
@export var anchor: Anchor = Anchor.AUTO
## Versatz zum Anker in Metern (lokal zur Blickrichtung: -Z = vorn; an
## Projektilen: +Y = Flugrichtung).
@export var offset := Vector3.ZERO
## Start nach so vielen Sekunden (gestaffelte Effekte).
@export var delay := 0.0
## Boden und Band: Größe aus faehigkeitswerte.csv (z. B. „werte.radius“, als
## Radius); leer oder 0 = size. size_factor skaliert den Wert.
@export var size_key := ""
@export var size_factor := 1.0

@export_group("Leistung")
## Bleibt bei „Effekte reduzieren“ und über der Partikel-Obergrenze immer
## erhalten (Warnflächen, Zonen). Sonst wird die Anzahl reduziert.
@export var essential := false
## Nebeneffekt (Rauch, Trümmer): fällt bei „Effekte reduzieren“ ganz weg.
@export var optional := false
## Anzahl wächst mit den Stapeln einer Aura (bis max_stacks).
@export var scales_with_stacks := false


## Flipbook-Raster aus dem Dateinamen ([Spalten, Zeilen]); [1, 1] ohne.
func get_grid() -> Vector2i:
	return grid_of(texture)


## Bildrate laut Dateiname (0 = kein Flipbook).
func get_fps() -> float:
	return fps_of(texture)


func is_flipbook() -> bool:
	var grid := get_grid()
	return grid.x * grid.y > 1


## Schleife laut Dateiname („_loop_“).
func is_loop_flipbook() -> bool:
	return is_flipbook() and texture.resource_path.get_file().contains("_loop_")


## Lebensdauer eines Partikels (Flipbook ohne Schleife: Dauer der Animation).
func get_lifetime() -> float:
	if lifetime > 0.0:
		return lifetime
	var fps := get_fps()
	if fps > 0.0:
		var grid := get_grid()
		return float(grid.x * grid.y) / fps
	return 0.5


static func grid_of(tex: Texture2D) -> Vector2i:
	if tex == null:
		return Vector2i.ONE
	if _grid_regex == null:
		_grid_regex = RegEx.create_from_string("_(\\d+)x(\\d+)_\\d+fps")
	var found := _grid_regex.search(tex.resource_path.get_file())
	if found == null:
		return Vector2i.ONE
	return Vector2i(int(found.get_string(1)), int(found.get_string(2)))


static func fps_of(tex: Texture2D) -> float:
	if tex == null:
		return 0.0
	if _fps_regex == null:
		_fps_regex = RegEx.create_from_string("_(\\d+)fps")
	var found := _fps_regex.search(tex.resource_path.get_file())
	return float(found.get_string(1)) if found != null else 0.0
