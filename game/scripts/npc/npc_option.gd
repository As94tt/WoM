class_name NpcOption
extends RefCounted
## Eine klickbare Option im NPC-Dialog (Ticket #28), geliefert von einer
## Rolle (NpcRole.get_options). Entweder führt sie zu einer Seite des
## Gesprächsbaums (target_page) oder die Rolle führt sie selbst aus
## (NpcRole.on_option, z. B. ab #116 „Zeigt mir Eure Waren.“).

## Symbol für Gesprächsoptionen (Graubox aus dem UI-Paket).
const ICON_TALK := "res://assets/ui/icons/interface/dialog_talk.png"

## Angezeigter Text (Platzhalter bereits ersetzt).
var text := ""
## Pfad zum Symbol links neben dem Text ("" = keins).
var icon_path := ""
## Rolle, die die Option liefert (null bei „Auf Wiedersehen.“).
var role: NpcRole = null
## Seite des Gesprächsbaums, zu der die Option führt (&"" = keine Seite).
var target_page: StringName = &""
## Kennung der Option für die Rolle (frei wählbar).
var key: StringName = &""


static func create(p_text: String, p_icon_path := "", p_role: NpcRole = null,
		p_target_page: StringName = &"", p_key: StringName = &"") -> NpcOption:
	var option := NpcOption.new()
	option.text = p_text
	option.icon_path = p_icon_path
	option.role = p_role
	option.target_page = p_target_page
	option.key = p_key
	return option
