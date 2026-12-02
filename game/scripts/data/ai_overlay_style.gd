class_name AiOverlayStyle
extends Resource
## Darstellung des KI-Overlays (Ticket #37, Entwicklerwerkzeug) als Daten.
## Datensatz: res://data/units/ki_overlay.tres. Graubox-Farben der Spielwelt
## (Linien am Boden), keine UI-Farben; die endgültige Gestaltung ist offen.

## Aggro-Radius (Kreis um den Gegner) für den eigenen Spieler.
@export var aggro_color := Color(0.9, 0.08, 0.08, 1.0)
## Aggro-Radius, wenn der Gegner nicht von selbst angreift (grau, neutral).
@export var aggro_inactive_color := Color(0.4, 0.4, 0.4, 1.0)
## Leine (Kreis um den Ausgangspunkt).
@export var leash_color := Color(0.85, 0.55, 0.0, 1.0)
## Laufweg.
@export var path_color := Color(0.0, 0.4, 1.0, 1.0)
## Linie zum aktuellen Ziel.
@export var target_color := Color(0.85, 0.1, 0.75, 1.0)
## Gegner weiter weg vom eigenen Spieler werden nicht gezeigt (Meter).
@export var max_distance := 120.0
## Größe der Beschriftung (Label3D.pixel_size bei fester Bildschirmgröße).
@export var label_pixel_size := 0.0011
## Höhe der Beschriftung über dem Kopf in Metern.
@export var label_height := 0.5
## Kreise: Anzahl Abschnitte und Höhe über dem Boden in Metern.
@export var circle_segments := 64
@export var ground_offset := 0.15
## Sekunden zwischen zwei Aktualisierungen.
@export var update_interval := 0.1
