class_name AiProfileData
extends Resource
## Verhaltensprofil der Gegner-KI (Ticket #37) als Daten. Datensätze liegen in
## res://data/ai_profiles/<id>.tres; ein Gegnertyp verweist über die Spalte
## „ki_profil“ in gegner.csv darauf (leer = „standard“). Die Zahlen stehen
## hier und nicht in einer Tabelle, weil sie je Profil gelten, nicht je Stufe.
##
## Die Folge-Tickets erweitern die Resource: Fähigkeiten nach
## Prioritätenliste und Zauberwirker (#79), Hilferuf und Flucht (#80:
## hilferuf*, flucht*; die Sprüche stehen in sprueche.csv), Phasen der Bosse
## (#82: phasen, raum_radius) und Patrouillen (#145: patrouille_pause_*;
## die Route steht im Spawnbereich, nicht im Profil).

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

@export_group("Patrouille")
## Patrouille (#145): Hat der Spawnbereich eine Route, läuft der Gegner sie
## in Ruhe mit lauftempo_wandern ab (ruhe gilt dann nicht) und wartet an
## jedem Wegpunkt zufällig zwischen patrouille_pause_min und _max Sekunden.
@export var patrouille_pause_min := 0.0
@export var patrouille_pause_max := 2.0

@export_group("Kampf")
## Leine: Entfernt sich der Gegner waagerecht weiter von seinem
## Ausgangspunkt (Patrouille, #145: vom Ort des Kampfbeginns), läuft er
## zurück (Meter).
@export var leine := 40.0
## Fernkämpfer und Zauberwirker (kampfart „fernkampf“, „zauberwirker“):
## Abstand, den sie halten und aus dem sie schießen bzw. zaubern (Reichweite
## des Schusses), Meter.
@export var fernkampf_abstand := 25.0
## Fernkämpfer wechseln in den Nahkampf, wenn das Ziel in Nahkampfreichweite
## ist. Aus: Sie weichen auf Schussabstand zurück.
@export var nahkampf_wechsel := true

@export_group("Hilferuf")
## Hilferuf (#80): Fällt das Leben im Kampf unter hilferuf_ab_leben, ruft
## der Gegner einmal je Kampf mit Sprechblase um Hilfe. Ruhende Gegner
## derselben Familie im Umkreis von hilferuf_radius (auch aus anderen
## Spawngruppen) setzen seine Angreifer auf ihre Liste; neutrale Gegner und
## Bosse kommen nicht. Unabhängig vom gemeinsamen Angriff der Spawngruppe.
@export var hilferuf := false
## Hörweite des Hilferufs in Metern (ohne Sichtlinie).
@export var hilferuf_radius := 12.0
## Lebensanteil in Prozent, unter dem der Gegner ruft.
@export_range(0.0, 100.0, 0.1) var hilferuf_ab_leben := 70.0
## Spruch-ID in sprueche.csv für die Sprechblase (leer = ohne Blase).
@export var hilferuf_spruch: StringName = &""

@export_group("Flucht")
## Flucht (#80): Fällt das Leben im Kampf unter flucht_ab_leben, flieht der
## Gegner einmal je Kampf flucht_dauer_min bis flucht_dauer_max Sekunden
## (mit Sprechblase) und kehrt danach in den Kampf zurück. 0 = flieht nie.
## Gegner mit Rang boss fliehen nie, egal was hier steht.
@export_range(0.0, 100.0, 0.1) var flucht_ab_leben := 0.0
## Dauer der Flucht in Sekunden (zufällig dazwischen).
@export var flucht_dauer_min := 4.0
@export var flucht_dauer_max := 6.0
## Länge eines Fluchtwegs in Metern. Kommt der Gegner vor Ablauf der Dauer
## an, läuft er den nächsten Fluchtweg.
@export var flucht_strecke := 12.0
## Spruch-ID in sprueche.csv für die Sprechblase (leer = ohne Blase).
@export var flucht_spruch: StringName = &""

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


## Flieht ein Gegner mit diesem Profil überhaupt (#80)? Den Rang boss prüft
## EnemyAi.can_flee zusätzlich.
func has_flight() -> bool:
	return flucht_ab_leben > 0.0


## Dauer einer Flucht (#80), zufällig zwischen flucht_dauer_min und _max.
func flight_duration(rng: RandomNumberGenerator) -> float:
	return rng.randf_range(minf(flucht_dauer_min, flucht_dauer_max), maxf(flucht_dauer_min, flucht_dauer_max))


## Wartezeit bis zum nächsten Wanderweg.
func wander_pause(rng: RandomNumberGenerator) -> float:
	return rng.randf_range(minf(wander_pause_min, wander_pause_max), maxf(wander_pause_min, wander_pause_max))


## Wartezeit an einem Wegpunkt der Patrouille (#145).
func patrol_pause(rng: RandomNumberGenerator) -> float:
	return rng.randf_range(minf(patrouille_pause_min, patrouille_pause_max),
			maxf(patrouille_pause_min, patrouille_pause_max))
