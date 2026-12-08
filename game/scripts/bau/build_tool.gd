class_name BuildTool
extends Node
## Grundlage eines Werkzeugs im Bau-Modus (Ticket #105). Folgetickets leiten
## davon ab und melden ihr Werkzeug bei BuildMode an, statt eigene Leisten
## oder Eingaben zu bauen (W1b Auswahl, W2 Objekte, W3 Spawner, W4 Gelände,
## W5 Daten):
##     var mode := BuildMode.find_in(get_tree())
##     if mode != null:
##         mode.register_tool(MyTool.new())
## Die Werkzeugleiste bekommt dafür einen Auswahlbutton (title). Höchstens
## ein Werkzeug ist aktiv; es bekommt Eingaben vor der Flugkamera und kann
## eine Zeile ins Infofeld schreiben. Läuft wie BuildMode auch bei
## pausierter Welt.

## Eindeutige Kennung, z. B. &"auswahl".
@export var tool_id: StringName = &""
## Beschriftung des Buttons in der Werkzeugleiste.
@export var title := ""

## Der Bau-Modus, bei dem das Werkzeug angemeldet ist (setzt register_tool).
var build_mode: BuildMode = null


## Werkzeug wurde gewählt bzw. der Bau-Modus mit ihm eingeschaltet.
func activate() -> void:
	pass


## Anderes Werkzeug gewählt oder Bau-Modus beendet.
func deactivate() -> void:
	pass


## Eingabe im Bau-Modus (vor der Flugkamera). true = verbraucht.
func handle_input(_event: InputEvent) -> bool:
	return false


## Esc im Bau-Modus: zuerst darf das Werkzeug abbrechen (z. B. Ziehen,
## Auswahl aufheben). true = verbraucht, sonst beendet Esc den Bau-Modus.
func handle_cancel() -> bool:
	return false


## Entf im Bau-Modus (#146): zuerst darf das Werkzeug löschen (z. B. einen
## Wegpunkt). true = verbraucht, sonst löscht BuildMode das ausgewählte Objekt.
func handle_delete() -> bool:
	return false


## Laufendes Ziehen abbrechen (vor Rückgängig/Wiederholen, #146 für alle
## Werkzeuge).
func cancel_drag() -> void:
	pass


## Zusätzliche Zeile fürs Infofeld (z. B. die Auswahl); "" = keine.
func get_info_text() -> String:
	return ""
