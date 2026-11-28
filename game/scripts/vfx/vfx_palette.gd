class_name VfxPalette
extends Resource
## Farben der Zaubereffekte (Ticket #77) je Farbschema, als Daten in
## res://data/vfx/farben.tres. Die Texturen sind graustufig; jeder Baustein
## (VfxLayer) wählt eine Rolle (Kern, Leuchten, Akzent, Rauch), das Set
## (VfxSet.palette) das Schema. Keine Farben im Code.
##
## Schema-IDs sind die Schadensschulen (schadensschulen.csv, z. B. „feuer“)
## plus eigene Schemata für körperliche Effekte („blut“, „staub“ …). Fehlt ein
## Schema, gilt fallback.

@export var schemes: Array[VfxColorScheme] = []
@export var fallback: StringName = &"physisch"


func get_scheme(id: StringName) -> VfxColorScheme:
	var fallback_scheme: VfxColorScheme = null
	for scheme in schemes:
		if scheme == null:
			continue
		if scheme.id == id:
			return scheme
		if scheme.id == fallback:
			fallback_scheme = scheme
	return fallback_scheme


func has_scheme(id: StringName) -> bool:
	for scheme in schemes:
		if scheme != null and scheme.id == id:
			return true
	return false


## Farbe einer Rolle (VfxLayer.ColorRole) im Schema.
func get_color(id: StringName, role: VfxLayer.ColorRole) -> Color:
	var scheme := get_scheme(id)
	if scheme == null:
		return Color.WHITE
	match role:
		VfxLayer.ColorRole.GLOW:
			return scheme.glow
		VfxLayer.ColorRole.ACCENT:
			return scheme.accent
		VfxLayer.ColorRole.SMOKE:
			return scheme.smoke
		VfxLayer.ColorRole.SHADE:
			return scheme.shade
	return scheme.core
