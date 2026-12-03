class_name AiProfileData
extends Resource
## Verhaltensprofil der Gegner-KI (Ticket #37) als Daten. Datensätze liegen in
## res://data/ai_profiles/<id>.tres; ein Gegnertyp verweist über die Spalte
## „ki_profil“ in gegner.csv darauf (leer = „standard“). Die Zahlen stehen
## hier und nicht in einer Tabelle, weil sie je Profil gelten, nicht je Stufe.
##
## Die Folge-Tickets erweitern die Resource: Fähigkeiten nach
## Prioritätenliste und Zauberwirker (#79), Patrouille, Hilferuf und Flucht
## (#80), Phasen der Bosse (#82: phasen, raum_radius).

## Verhalten in Ruhe.
enum Rest { STAND, WANDER }

const FOLDER := "res://data/ai_profiles/"
const DEFAULT_ID := &"standard"

## Gleich dem Dateinamen (Verweis aus gegner.csv).
@export var id: StringName
@export var display_name: String

@export_group("Ruhe")
## Stehen bleiben oder im Radius um den Ausgangspunkt umherwandern.
@export var ruhe: Rest = Rest.STAND
## Wanderradius um den Ausgangspunkt in Metern.
@export var wander_radius := 8.0
## Pause zwischen zwei Wanderwegen in Sekunden (zufällig dazwischen).
@export var wander_pause_min := 3.0
@export var wander_pause_max := 8.0

@export_group("Kampf")
## Leine: Entfernt sich der Gegner waagerecht weiter von seinem
## Ausgangspunkt, läuft er zurück (Meter).
@export var leine := 40.0
## Fernkämpfer und Zauberwirker (kampfart „fernkampf“, „zauberwirker“):
## Abstand, den sie halten und aus dem sie schießen bzw. zaubern (Reichweite
## des Schusses), Meter.
@export var fernkampf_abstand := 25.0
## Fernkämpfer wechseln in den Nahkampf, wenn das Ziel in Nahkampfreichweite
## ist. Aus: Sie weichen auf Schussabstand zurück.
@export var nahkampf_wechsel := true

@export_group("Boss")
## Boss-Raum (#82): Kreis mit diesem Radius in Metern um den
## Ausgangspunkt, ersetzt die Leine (0 = kein Raum, Leine wie bisher). Spieler
## außerhalb kommen von der Bedrohungsliste, der Boss verlässt den Raum nie.
@export var raum_radius := 0.0
## Phasen des Bosskampfs (#82) in Kampfreihenfolge, die erste mit
## leben_unter 100. Leer = kein Bosskampf (allgemeine Prioritätenliste).
@export var phasen: Array[BossPhaseData] = []

@export_group("Tempo")
## Lauftempo in m/s beim Umherwandern, im Kampf und beim Zurücklaufen.
## Verlangsamungen gelten wie bei Spielern (nicht beim Zurücklaufen).
@export var lauftempo_wandern := 2.5
@export var lauftempo_kampf := 6.0
@export var lauftempo_zurueck := 9.0

static var _cache: Dictionary = {}


## Profil mit dieser ID (leer = „standard“). Fehlt es, gilt „standard“ bzw.
## ein Profil mit den Standardwerten.
static func get_profile(profile_id: StringName) -> AiProfileData:
	if profile_id == &"":
		profile_id = DEFAULT_ID
	if _cache.has(profile_id):
		return _cache[profile_id]
	var path := FOLDER + String(profile_id) + ".tres"
	var profile: AiProfileData = null
	if ResourceLoader.exists(path):
		profile = load(path) as AiProfileData
	if profile == null:
		push_warning("AiProfileData: KI-Profil „%s“ fehlt, nehme „%s“." % [profile_id, DEFAULT_ID])
		profile = get_profile(DEFAULT_ID) if profile_id != DEFAULT_ID else AiProfileData.new()
	_cache[profile_id] = profile
	return profile


## Hat das Profil einen Boss-Raum statt einer Leine (#82)?
func has_room() -> bool:
	return raum_radius > 0.0


## Hat das Profil Phasen (Bosskampf, #82)?
func has_phases() -> bool:
	return not phasen.is_empty()


## Wartezeit bis zum nächsten Wanderweg.
func wander_pause(rng: RandomNumberGenerator) -> float:
	return rng.randf_range(minf(wander_pause_min, wander_pause_max), maxf(wander_pause_min, wander_pause_max))
