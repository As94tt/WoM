class_name VfxColorScheme
extends Resource
## Ein Farbschema der Zaubereffekte (Ticket #77), Teil von VfxPalette.

## ID, z. B. &"arkan", &"feuer", &"blut".
@export var id: StringName
@export var display_name := ""
## Heller Kern (Geschosse, Funken, Treffer).
@export var core := Color.WHITE
## Weiches Leuchten drumherum (Glühen, Auren, Zonen).
@export var glow := Color.WHITE
## Zweitfarbe für Abwechslung (Glut, Splitter, Bögen).
@export var accent := Color.WHITE
## Rauch, Staub, Nebel (Blendmodus MIX).
@export var smoke := Color(0.5, 0.5, 0.5, 1.0)
## Dunkler, satter Schatten hinter leuchtenden Effekten (MIX), damit die
## Schulfarbe auch vor hellem Boden und Himmel lesbar bleibt.
@export var shade := Color(0.2, 0.2, 0.2, 1.0)
