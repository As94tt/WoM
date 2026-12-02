class_name WarningData
extends Resource
## Warnfläche einer Fähigkeit (Ticket #81): Vor dem Treffer erscheint am
## Boden eine Fläche, die sich während der Zauberzeit füllt. Eingetragen in
## AbilityData.warning (leer = keine Warnfläche).
##
## Die Warnung ändert keinen Spielwert, sie kündigt nur an. Deshalb steht
## hier nur, wo die Fläche liegt und wie sie gefärbt ist:
## - Form und Größe kommen aus dem ersten Flächen-Effekt der Fähigkeit
##   (AbilityData.get_warning_shape), die Größe also aus faehigkeitswerte.csv
##   (werte.radius). Gezeigte Fläche und Trefferfläche laufen nie auseinander.
## - Die Vorwarnzeit ist die zauberzeit der Fähigkeit (faehigkeitswerte.csv).
##   Am Ende der Zauberzeit führt der Host die Effekte aus; ihre Zielauflösung
##   entscheidet, wer getroffen wird.
##
## Regeln (Datenprüfung, validate): Flächen-Effekt vorhanden, zauberzeit > 0,
## nicht castable_while_moving, werte.radius gesetzt (bei radius_from_ability).
## Seit #90 außerdem: AROUND_POINT nur mit anchor TARGET_POINT; CONE, LINE und
## AROUND_CASTER nur mit anchor CASTER; Kegel mit cone_angle zwischen 1 und
## 180 Grad, Linie mit line_width > 0.

## Wo die Fläche liegt.
## CASTER       – um den Wirker (Position beim Start der Zauberzeit)
## TARGET_POINT – um den Punkt, an dem das Ziel beim Start stand (Ticket #90)
enum Anchor { CASTER, TARGET_POINT }
## Form der Fläche (aus der Zielbestimmung des Flächen-Effekts).
## CIRCLE – AROUND_CASTER, AROUND_POINT
## CONE   – Kegel vor dem Wirker (#90): Kreissektor, Spitze am Wirker
## LINE   – Linie vor dem Wirker (#90): Rechteck ab dem Wirker
enum Shape { CIRCLE, CONE, LINE }

## Ankerpunkt: CASTER für AROUND_CASTER, CONE, LINE; TARGET_POINT für
## AROUND_POINT.
@export var anchor: Anchor = Anchor.CASTER
## Farbschema in res://data/vfx/farben.tres (Rolle Leuchten). Der Farbwert
## ist ein Platzhalter und bleibt OFFEN (GAME-STYLEGUIDE).
@export var palette: StringName = &"warnung"


## Zielbestimmungen, die als Warnfläche gezeigt werden können (#81 Kreis,
## #90 Kegel und Linie).
static func supported_target_modes() -> Array[int]:
	return [EffectData.TargetMode.AROUND_CASTER, EffectData.TargetMode.AROUND_POINT,
			EffectData.TargetMode.CONE, EffectData.TargetMode.LINE]


## Form der Fläche zu einer Zielbestimmung (Kreis, Kegel, Linie).
static func shape_for(target_mode: int) -> Shape:
	match target_mode:
		EffectData.TargetMode.CONE:
			return Shape.CONE
		EffectData.TargetMode.LINE:
			return Shape.LINE
	return Shape.CIRCLE


## Erster Flächen-Effekt einer Fähigkeit (Kreis, Kegel, Linie) oder null.
static func find_area_effect(ability: AbilityData) -> EffectData:
	if ability == null:
		return null
	for effect in ability.effects:
		if effect != null and supported_target_modes().has(int(effect.target_mode)):
			return effect
	return null


## Datenprüfung einer Fähigkeit mit Warnfläche. row = ihre Zeile aus
## faehigkeitswerte.csv (darf null sein). Gibt die Fehlermeldungen zurück
## (leer = in Ordnung).
static func validate(ability: AbilityData, row: TableRow) -> PackedStringArray:
	var errors: PackedStringArray = []
	if ability == null or ability.warning == null:
		return errors
	var effect := find_area_effect(ability)
	if effect == null:
		errors.append("Warnfläche ohne Flächen-Effekt (Zielbestimmung AROUND_CASTER, AROUND_POINT, CONE oder LINE).")
	else:
		var mode := int(effect.target_mode)
		var anchor := ability.warning.anchor
		if mode == EffectData.TargetMode.AROUND_POINT and anchor != Anchor.TARGET_POINT:
			errors.append("Warnfläche: Flächen-Effekt AROUND_POINT braucht anchor TARGET_POINT.")
		elif mode != EffectData.TargetMode.AROUND_POINT and anchor != Anchor.CASTER:
			errors.append("Warnfläche: Flächen-Effekt %s braucht anchor CASTER." % EffectData.TargetMode.keys()[mode])
		if mode == EffectData.TargetMode.CONE and (effect.cone_angle < 1.0 or effect.cone_angle > 180.0):
			errors.append("Warnfläche: Kegel mit cone_angle %s (erlaubt 1 bis 180 Grad)." % effect.cone_angle)
		if mode == EffectData.TargetMode.LINE and effect.line_width <= 0.0:
			errors.append("Warnfläche: Linie ohne line_width (muss größer als 0 sein).")
	if ability.castable_while_moving:
		errors.append("Warnfläche mit castable_while_moving: Die Fläche muss fest am Boden bleiben.")
	if row == null:
		errors.append("Warnfläche ohne Zeile in faehigkeitswerte.csv.")
		return errors
	var cast_time: Variant = row.get_value("zauberzeit", 0.0)
	if not (cast_time is float or cast_time is int) or float(cast_time) <= 0.0:
		errors.append("Warnfläche ohne zauberzeit (Vorwarnzeit) in faehigkeitswerte.csv.")
	if effect != null and effect.radius_from_ability:
		var pairs: Variant = row.get_value("werte", {})
		var radius: Variant = (pairs as Dictionary).get("radius", 0.0) if pairs is Dictionary else 0.0
		if not (radius is float or radius is int) or float(radius) <= 0.0:
			errors.append("Warnfläche ohne werte.radius in faehigkeitswerte.csv.")
	elif effect != null and effect.radius <= 0.0:
		errors.append("Warnfläche: Flächen-Effekt ohne radius.")
	return errors
