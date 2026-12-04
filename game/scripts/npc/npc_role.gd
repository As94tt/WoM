class_name NpcRole
extends RefCounted
## Grundlage einer NPC-Rolle (Ticket #28). Eine Rolle ist ein eigenständiger
## Baustein: Sie bringt Dialogoptionen, ein Mauszeiger-Symbol und später ein
## eigenes Fenster bzw. ein Symbol über dem Kopf mit. Welche Rollen ein NPC
## hat, steht in npc_rollen.csv; welches Skript zu einer Rollen-ID gehört,
## steht an einer einzigen Stelle (NpcRoles). Eine neue Rolle ist ein neues
## Skript, das diese Klasse erweitert, plus eine Zeile in NpcRoles; Dialog
## (NpcDialog) und andere Rollen bleiben unverändert.
##
## Rollen entstehen auf jeder Instanz lokal aus den Daten (Npc.get_roles).
## Alles, was den Spielzustand ändert (Kaufen, Lernen …), schickt eine Rolle
## als Wunsch an den Host (wie PlayerLoot); der Dialog selbst ist rein lokal.

## Rollen-ID (Spalte „rolle“), z. B. &"einfach".
var role_id: StringName = &""
## NPC-ID (Spalte „npc“).
var npc_id: StringName = &""
## Spalte „parameter“, z. B. Händler- oder Klassen-ID ("" = keiner).
var parameter := ""
## Spalte „text“: rollenspezifischer Text, z. B. eine Ablehnung.
var text := ""
## Spalte „reihenfolge“.
var order := 1


## Werte aus der Zeile von npc_rollen.csv übernehmen.
func setup(row: TableRow) -> void:
	if row == null:
		return
	role_id = StringName(str(row.get_value("rolle", role_id)))
	npc_id = StringName(str(row.get_value("npc", "")))
	parameter = str(row.get_value("parameter", ""))
	text = str(row.get_value("text", ""))
	order = int(row.get_value("reihenfolge", 1))


# --- Für Unterklassen ----------------------------------------------------------

## Mauszeiger, wenn dies die Hauptrolle ist (Theme-Typ „MouseCursor“).
func get_cursor() -> StringName:
	return &"talk"


## Symbol über dem Kopf des NPCs (für Questgeber, #102: „!“ bzw. „?“);
## &"" = keins. Der Anker dafür ist Npc.get_marker_anchor().
func get_marker(_player: Unit) -> StringName:
	return &""


## Optionen dieser Rolle auf der Seite page des Dialogs (meist nur auf
## NpcConversation.START).
func get_options(_player: Unit, _page: StringName) -> Array[NpcOption]:
	var none: Array[NpcOption] = []
	return none


## Option ohne Zielseite wurde gewählt. true = Dialog schließen (z. B. weil
## die Rolle ein eigenes Fenster öffnet).
func on_option(_player: Unit, _option: NpcOption) -> bool:
	return false


## Hat die Rolle genau eine Funktion und der NPC keinen Text, öffnet der
## Dialog diese Option direkt (z. B. reiner Händler, ab #116). null = nicht.
func get_direct_option(_player: Unit) -> NpcOption:
	return null
