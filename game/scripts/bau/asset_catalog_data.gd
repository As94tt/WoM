class_name AssetCatalogData
extends Resource
## Einstellungen des Asset-Katalogs im Bau-Modus (Ticket #106) als Daten,
## Standardsatz in res://data/world/asset_katalog.tres.
##
## Der Katalog liest jede fertige Szene (.tscn) unter root_dir/<kategorie>/
## (auch in Unterordnern) ohne Code-Änderung ein. Zusätzlich erscheinen die
## Szenen aus entries (vorhandene Props, die an ihrem Platz bleiben).
## category_names gibt den Ordnern einen Anzeigenamen und legt ihre
## Reihenfolge fest; Ordner ohne Eintrag folgen alphabetisch mit ihrem
## Ordnernamen.

## Ordner des Katalogs.
@export_dir var root_dir: String = "res://assets/welt"
## Eingangsordner für eigene Modelle (.glb), aus denen der Asset-Manager
## (#162) Wrapper-Szenen unter root_dir anlegt; die .glb bleiben dort liegen.
@export_dir var inbox_dir: String = "res://assets/modelle"
## Ordnername → Anzeigename, in dieser Reihenfolge („baeume“ → „Bäume“).
@export var category_names: Dictionary = {}
## Ordner der Gebiets-Szenen, über die der Asset-Manager „Wo benutzt?“
## zählt (#163).
@export_dir var zones_dir: String = "res://scenes/world/zones"
## Zusätzliche Szenen außerhalb von root_dir.
@export var entries: Array[AssetCatalogEntry] = []
## Zwischenspeicher der zur Laufzeit gerenderten Vorschaubilder.
@export var preview_cache_dir: String = "user://katalog_vorschau"
## Kantenlänge der Vorschaubilder in Pixeln.
@export var thumbnail_size: int = 128
