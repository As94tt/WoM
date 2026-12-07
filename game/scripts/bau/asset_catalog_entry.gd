class_name AssetCatalogEntry
extends Resource
## Eine Szene außerhalb des Katalog-Ordners, die trotzdem im Asset-Katalog
## des Bau-Modus erscheint (Ticket #106), z. B. die vorhandenen Graubox-Props
## unter scenes/world/props/. Liste in res://data/world/asset_katalog.tres.

## Szene (.tscn), die gesetzt wird.
@export_file("*.tscn") var scene: String = ""
## Kategorie (Ordnername im Katalog-Ordner, z. B. &"gebaeude").
@export var category: StringName = &""
## Name in der Katalog-Liste ("" = aus dem Dateinamen).
@export var display_name: String = ""
