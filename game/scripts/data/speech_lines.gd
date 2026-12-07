class_name SpeechLines
extends RefCounted
## Auswahl der Sprechblasen-Texte (Ticket #80) aus sprueche.csv. Alle Zeilen
## mit derselben ID bilden eine Auswahl; gewürfelt wird nach der Spalte
## gewicht. Nur der Host würfelt (EnemyAi, Enemy.say_line) und schickt den
## fertigen Text an alle, damit jeder dasselbe sieht.


## Zufälliger Text zur Spruch-ID (leer, wenn die ID leer ist oder fehlt).
static func pick(id: StringName, rng: RandomNumberGenerator) -> String:
	if id == &"":
		return ""
	return pick_from(Data.sprueche(id), rng)


## Zufälliger Text aus Zeilen mit text und gewicht (Gewicht ≤ 0 zählt nie).
## Auch für Tests.
static func pick_from(rows: Array, rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for row: TableRow in rows:
		total += maxf(0.0, float(row.get_value("gewicht", 1.0)))
	if total <= 0.0:
		return ""
	var roll := rng.randf() * total
	var last := ""
	for row: TableRow in rows:
		var weight := maxf(0.0, float(row.get_value("gewicht", 1.0)))
		if weight <= 0.0:
			continue
		last = str(row.get_value("text", ""))
		if roll < weight:
			return last
		roll -= weight
	return last
