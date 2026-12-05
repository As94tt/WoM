class_name BuildCameraSettings
extends Resource
## Einstellungen der Flugkamera im Bau-Modus (Ticket #105) als Daten. Der
## Standardsatz liegt in res://data/camera/build_camera.tres.

## Grundgeschwindigkeit beim Einschalten, in Metern pro Sekunde.
@export var base_speed: float = 12.0
## Kleinste und größte Grundgeschwindigkeit (Mausrad), in Metern pro Sekunde.
@export var min_speed: float = 1.0
@export var max_speed: float = 120.0
## Faktor je Mausrad-Raste (hoch = schneller, runter = langsamer).
@export var speed_step_factor: float = 1.25
## Faktor, solange Umschalt (schnell) bzw. Strg (langsam) gehalten wird.
@export var fast_factor: float = 4.0
@export var slow_factor: float = 0.25
## Drehung pro Pixel Mausbewegung bei gehaltener rechter Maustaste, in Grad.
@export var mouse_sensitivity_deg: float = 0.2
## Grenzen des Blickwinkels nach unten bzw. oben, in Grad.
@export var min_pitch_deg: float = -89.0
@export var max_pitch_deg: float = 89.0
## Sichtweite der Flugkamera, in Metern.
@export var far: float = 1000.0
