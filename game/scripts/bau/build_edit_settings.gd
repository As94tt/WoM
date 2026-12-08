class_name BuildEditSettings
extends Resource
## Einstellungen fürs Auswählen, Verschieben und Drehen im Bau-Modus
## (Ticket #131) als Daten. Der Standardsatz liegt in
## res://data/world/build_edit.tres. Die Farben sind neutrale
## Graubox-Platzhalter der Spielwelt (Entwicklungs-Sichtebene 2), keine
## UI-Farben.

## Schrittweite der Pfeiltasten in Metern.
@export var nudge_step: float = 0.5
## Drehschritt der Tasten R / Umschalt+R in Grad.
@export var rotate_step_deg: float = 15.0
## Ab dieser Mausbewegung (Pixel) ist ein Klick ein Ziehen.
@export var drag_threshold_px: float = 4.0
## Umriss um das ausgewählte Objekt; seit #156 auch Farbe des Aufziehrahmens
## (Rand voll, Fläche mit selection_frame_alpha).
@export var highlight_color: Color = Color(1, 1, 1, 1)
## Deckkraft der Fläche des Aufziehrahmens (#156, 0 … 1). Graubox-Platzhalter.
@export_range(0.0, 1.0) var selection_frame_alpha: float = 0.15
## Zusätzlicher Rand des Umrisses um die Hüllbox, in Metern.
@export var highlight_margin: float = 0.15
## Markierung unsichtbarer Punkte (Teleport, Start, Wiedereinstieg, NPC).
@export var marker_color: Color = Color(0.75, 0.75, 0.75, 1)
## Kantenlänge des Markierungswürfels in Metern.
@export var marker_size: float = 0.6
## Länge des Blickrichtungspfeils ab Würfelmitte, in Metern.
@export var marker_arrow_length: float = 1.2
## Höhe der Namensbeschriftung über dem Würfel, in Metern.
@export var marker_label_height: float = 1.0
## Versatz einer Kopie (Strg+D) nach Kamera-rechts, in Metern (#106).
@export var copy_offset: float = 2.0
## Umriss der Hüllbox beim Setzen aus dem Katalog (#106).
@export var placement_color: Color = Color(0.85, 0.85, 0.85, 1)
## Umriss der Hüllbox außerhalb aller Gebiete (dort wird nichts gesetzt).
@export var placement_invalid_color: Color = Color(0.35, 0.35, 0.35, 1)
## Ersatzgröße der Hüllbox, solange die Szene noch vermessen wird (Meter).
@export var placement_fallback_size: float = 1.0
## Kreis eines Spawnbereichs im Bau-Modus (#107), Linie am Boden.
@export var spawn_ring_color: Color = Color(0.2, 0.2, 0.2, 1)
## Kreis des ausgewählten Spawnbereichs.
@export var spawn_ring_selected_color: Color = Color(1, 1, 1, 1)
## Radius der kleinen Kreise um feste Punkte (Boss), in Metern.
@export var spawn_point_ring_radius: float = 0.8
## Griff am Kreisrand zum Ändern des Radius: Kantenlänge in Metern.
@export var radius_handle_size: float = 0.8
## Schrittweite beim Ziehen des Radius-Griffs, in Metern.
@export var radius_step: float = 0.5
## Kleinster und größter Radius in Metern (wie EnemySpawnArea.radius).
@export var radius_min: float = 0.5
@export var radius_max: float = 100.0
## Werkzeug „Route“ (#146): höchstens so viele Wegpunkte je Route und
## mindestens so viel Abstand (Meter) zum Nachbarn. Graubox-Platzhalter,
## keine endgültige Festlegung.
@export var route_max_points: int = 16
@export var route_min_distance: float = 1.0
## Werkzeug „Route“ (#151): Trefferbreite (Meter) der Verbindungslinie
## zwischen zwei Wegpunkten; ein Klick darauf fügt dort einen Wegpunkt ein.
## Graubox-Platzhalter.
@export var route_segment_pick_width: float = 1.0
## Nummern der Wegpunkte (#146): feste Bildschirmgröße (Label3D.fixed_size),
## Pixelgröße wie beim KI-Overlay.
@export var route_label_pixel_size: float = 0.0012
## Spawner-Vorschau (#142): höchstens so viele Kapseln je Vorschau und ihre
## Größe in Metern (Höhe wie die Spielerkapsel). Graubox-Platzhalter, keine
## endgültige Festlegung.
@export var spawn_preview_max: int = 50
@export var spawn_preview_height: float = 2.0
@export var spawn_preview_radius: float = 0.4
## Skalieren (#136): Schritt der Tasten +/− und kleinster bzw. größter
## gleichmäßiger Größenfaktor (auch fürs Zahlenfeld „Größe“).
@export var scale_step: float = 0.1
@export var scale_min: float = 0.25
@export var scale_max: float = 4.0
## Raster (#155): Schrittweite in Metern. Gerastet wird die Welt-X/Z der
## Objektposition beim Ziehen, mit den Pfeiltasten und beim Setzen (Taste G).
@export var grid_step: float = 1.0
## Zufällige Größe beim Setzen (#155): kleinster und größter Faktor,
## gleichverteilt, zusätzlich auf scale_min … scale_max begrenzt.
## Graubox-Platzhalter, keine endgültige Festlegung.
@export var random_scale_min: float = 0.8
@export var random_scale_max: float = 1.25
