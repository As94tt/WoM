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

## Zeichen über dem Kopf (get_marker), z. B. für Questgeber (#120). Npc.get_marker
## fasst die Zeichen aller Rollen nach MARKER_PRIORITY zusammen.
const MARKER_NONE := &""
const MARKER_AVAILABLE := &"verfuegbar"
const MARKER_COMPLETE := &"abgebbar"
const MARKER_PROGRESS := &"in_arbeit"
## Vorrang der Zeichen (größer gewinnt).
const MARKER_PRIORITY := {
	MARKER_PROGRESS: 1,
	MARKER_AVAILABLE: 2,
	MARKER_COMPLETE: 3,
}

var _npc_ref: WeakRef = null


## Werte aus der Zeile von npc_rollen.csv übernehmen.
func setup(row: TableRow) -> void:
	if row == null:
		return
	role_id = StringName(str(row.get_value("rolle", role_id)))
	npc_id = StringName(str(row.get_value("npc", "")))
	parameter = str(row.get_value("parameter", ""))
	text = str(row.get_value("text", ""))
	order = int(row.get_value("reihenfolge", 1))


## NPC, zu dem die Rolle gehört (Npc.get_roles); null, wenn es ihn nicht mehr gibt.
func get_npc() -> Npc:
	var node: Variant = _npc_ref.get_ref() if _npc_ref != null else null
	return node as Npc if node != null and is_instance_valid(node) else null


func set_npc(npc: Npc) -> void:
	_npc_ref = weakref(npc) if npc != null else null


# --- Für Unterklassen ----------------------------------------------------------

## Mauszeiger, wenn dies die Hauptrolle ist (Theme-Typ „MouseCursor“).
func get_cursor() -> StringName:
	return &"talk"


## Symbol über dem Kopf des NPCs für player (MARKER_*, Questgeber #120: „!“
## bzw. „?“); MARKER_NONE = keins. Angezeigt von NpcMarker am Anker
## Npc.get_marker_anchor().
func get_marker(_player: Unit) -> StringName:
	return MARKER_NONE


## Text einer eigenen Seite dieser Rolle (z. B. Questseiten, #120); "" = die
## Seite gehört nicht zu dieser Rolle (dann fragt der Dialog die nächste Rolle
## bzw. den Gesprächsbaum). Platzhalter ersetzt der Dialog (NpcText).
func get_page_text(_player: Unit, _page: StringName) -> String:
	return ""


## Begrüßung, die statt der zufälligen aus npcs.csv auf der Startseite steht
## (z. B. die Ablehnung eines Lehrers bei fremder Klasse, #117); "" = keine.
## Die erste Rolle mit Text gewinnt. Platzhalter ersetzt der Dialog (NpcText).
func get_greeting(_player: Unit) -> String:
	return ""


## Fähigkeiten, die der Dialog auf der Seite page unter dem Text als
## Icon-Zeilen zeigt (wie im Zauberbuch, mit Tooltip; z. B. „Was werde ich
## noch lernen?“ des Lehrers, #117). Leer = keine Zeilen.
func get_page_abilities(_player: Unit, _page: StringName) -> Array[AbilityData]:
	var none: Array[AbilityData] = []
	return none


## Optionen dieser Rolle auf der Seite page des Dialogs (Startseite
## NpcConversation.START oder eigene Seiten, siehe get_page_text).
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
