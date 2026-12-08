class_name BuildGroupTransform
extends RefCounted
## Reine Rechenhilfen für Gruppe drehen, skalieren und kopieren im Bau-Modus
## (Ticket #159, W2b-4). Ohne Knoten und ohne Zustand, damit sie sich direkt
## prüfen lassen; BuildMultiSelection wendet sie auf die Auswahl an.
##
## Punkte sind Welt-XZ (Vector2(x, z)). Drehwinkel wie BuildSelection.yaw_of:
## positiver Winkel = Drehung um die Hochachse wie Basis(Vector3.UP, Winkel),
## von oben gesehen gegen den Uhrzeigersinn.


## Gemeinsamer Mittelpunkt: Mittelwert der Punkte (leer: Ursprung).
static func center(points: Array[Vector2]) -> Vector2:
	if points.is_empty():
		return Vector2.ZERO
	var sum := Vector2.ZERO
	for p in points:
		sum += p
	return sum / float(points.size())


## Punkte um pivot um angle drehen (wie Basis(Vector3.UP, angle)).
static func rotate_points(points: Array[Vector2], pivot: Vector2, angle: float) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for p in points:
		var v := Vector3(p.x - pivot.x, 0.0, p.y - pivot.y).rotated(Vector3.UP, angle)
		result.append(pivot + Vector2(v.x, v.z))
	return result


## Punkte von pivot aus mit factor strecken (factor < 1: zusammenziehen).
static func scale_points(points: Array[Vector2], pivot: Vector2, factor: float) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for p in points:
		result.append(pivot + (p - pivot) * factor)
	return result


## Faktor eines Größenschritts der Gruppe: + = 1 + step, − = Kehrwert davon,
## steps Schritte hintereinander (so macht − ein + genau rückgängig).
static func scale_factor(steps: int, step: float) -> float:
	return pow(1.0 + step, steps)


## Neue Größe eines Objekts: alt × factor, auf 4 Nachkommastellen gerundet.
static func scaled(value: float, factor: float) -> float:
	return snappedf(value * factor, 0.0001)


## Liegen alle neuen Größen in lo … hi (mit kleiner Toleranz)?
static func scales_in_range(scales: Array[float], factor: float, lo: float, hi: float) -> bool:
	const EPS := 0.0001
	for s in scales:
		var target := scaled(s, factor)
		if target < lo - EPS or target > hi + EPS:
			return false
	return true


## Liegt jeder Punkt in seinem Rechteck (Rand inklusive)? Ein Rechteck der
## Größe null bedeutet „keine Grenze“ (Objekt ohne Gebiet).
static func all_inside(points: Array[Vector2], rects: Array[Rect2]) -> bool:
	const EPS := 0.0001
	for i in points.size():
		var r := rects[i]
		if r.size == Vector2.ZERO:
			continue
		var p := points[i]
		if p.x < r.position.x - EPS or p.x > r.end.x + EPS or p.y < r.position.y - EPS or p.y > r.end.y + EPS:
			return false
	return true
