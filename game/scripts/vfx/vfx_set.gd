class_name VfxSet
extends Resource
## Zaubereffekte einer Fähigkeit oder Aura (Ticket #77): je Phase eine Liste
## von VfxLayer-Bausteinen und das Farbschema (VfxPalette). Datensätze in
## res://data/vfx/sets/; AbilityData.vfx und AuraData.vfx verweisen darauf.
## Neue Fähigkeiten bekommen Effekte ohne Code-Änderung: Set anlegen (oder ein
## vorhandenes wiederverwenden) und in der .tres der Fähigkeit eintragen.
##
## Phasen (wer sie auslöst, siehe UnitVfx):
##   cast       – an den Händen, solange eine Zauberzeit bzw. Kanalisierung läuft
##   release    – kurzer Ausbruch beim Auslösen (Hände; ohne Zauber vor der Brust)
##   swing      – Waffenspur vor dem Wirker zum Ziel hin (Nahkampf)
##   projectile – am Flugobjekt (Projektil)
##   impact     – beim Treffer am Ziel (bzw. am Wirker, siehe impact_at)
##   ground     – einmalig am Boden unter dem Treffer
##   beam       – Band vom Wirker zum Ziel (Blitzbogen, Kette)
##   zone       – solange eine Bodenfläche (GroundArea) der Fähigkeit besteht
##   persistent – solange die Aura auf dem Träger liegt (nur an Auren genutzt)
##
## Reine Darstellung: nichts hier verändert Spielwerte.

## Ort des Treffereffekts:
## AUTO              – Ziel, bei Fähigkeiten ohne Ziel der Wirker
## TARGET            – immer am Ziel
## CASTER            – am Wirker (Novas, Rufe, Haltungen)
## CASTER_AFTER_MOVE – am Wirker nach dessen Bewegung (Schritt, Sprung)
enum ImpactAt { AUTO, TARGET, CASTER, CASTER_AFTER_MOVE }

## Farbschema (ID in data/vfx/farben.tres), z. B. &"feuer".
@export var palette: StringName = &"physisch"
## Farbschema der aktuellen Variante dieser Fähigkeit beim Wirker der Aura
## nehmen (z. B. Magische Fessel: Flammen-, Eis- oder Blitzfessel teilen sich
## die Aura). Leer = palette.
@export var palette_from_ability: StringName = &""

@export var cast: Array[VfxLayer] = []
@export var release: Array[VfxLayer] = []
@export var swing: Array[VfxLayer] = []
@export var projectile: Array[VfxLayer] = []
@export var impact: Array[VfxLayer] = []
@export var ground: Array[VfxLayer] = []
@export var beam: Array[VfxLayer] = []
@export var zone: Array[VfxLayer] = []
@export var persistent: Array[VfxLayer] = []

@export_group("Ablauf")
@export var impact_at: ImpactAt = ImpactAt.AUTO
## Verzögerung des Treffereffekts nach dem Auslösen (Sekunden), z. B. damit
## der Schlag erst nach der Waffenspur ankommt.
@export var impact_delay := 0.0
## Gesamtgröße aller Bausteine dieses Sets.
@export var scale := 1.0
## Bildschirmwackeln beim Treffer (0–1), nur bei eigenen Fähigkeiten und nie
## bei „Effekte reduzieren“.
@export_range(0.0, 1.0, 0.05) var shake := 0.0


## Alle Phasen mit ihren Bausteinen (für Tests und die Leistungsabschätzung).
func get_phases() -> Dictionary:
	return {"cast": cast, "release": release, "swing": swing, "projectile": projectile,
			"impact": impact, "ground": ground, "beam": beam, "zone": zone, "persistent": persistent}


## Alle Bausteine aller Phasen.
func get_all_layers() -> Array[VfxLayer]:
	var result: Array[VfxLayer] = []
	for layers: Array in get_phases().values():
		for layer in layers:
			if layer != null:
				result.append(layer)
	return result


func has_visible_phase() -> bool:
	return not get_all_layers().is_empty()
