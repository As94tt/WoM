class_name AiOverlayStyle
extends Resource
## Darstellung des KI-Overlays (Ticket #37, Entwicklerwerkzeug) als Daten.
## Datensatz: res://data/units/ki_overlay.tres. Graubox-Farben der Spielwelt
## (Linien am Boden), keine UI-Farben; die endgültige Gestaltung ist offen.

## Aggro-Radius (Kreis um den Gegner) für den eigenen Spieler.
@export var aggro_color := Color(0.95, 0.25, 0.2, 0.9)
## Aggro-Radius, wenn der Gegner nicht von selbst angreift (grau, neutral).
@export var aggro_inactive_color := Color(0.6, 0.6, 0.6, 0.6)
## Leine (Kreis um den Ausgangspunkt).
@export var leash_color := Color(0.95, 0.8, 0.2, 0.9)
## Laufweg.
@export var path_color := Color(0.2, 0.75, 1.0, 1.0)
## Linie zum aktuellen Ziel.
@export var target_color := Color(1.0, 0.45, 0.85, 1.0)
## Gegner weiter weg vom eigenen Spieler werden nicht gezeigt (Meter).
@export var max_distance := 120.0
## Größe der Beschriftung (Label3D.pixel_size).
@export var label_pixel_size := 0.012
## Höhe der Beschriftung über dem Kopf in Metern.
@export var label_height := 0.9
## Kreise: Anzahl Abschnitte und Höhe über dem Boden in Metern.
@export var circle_segments := 48
@export var ground_offset := 0.15
## Sekunden zwischen zwei Aktualisierungen.
@export var update_interval := 0.1
