extends NpcRole
## Rolle „Einfacher NPC“ (Ticket #28, Rollen-ID „einfach“): Begrüßung und
## Gesprächsoptionen aus npc_gespraeche.csv, für Stimmung und Hintergrund.
## Die Optionen jeder Seite führen zu weiteren Seiten (NpcConversation);
## der Dialog wechselt dann nur lokal die Seite. Plaudertexte und Umherwandern
## kommen mit #118.

var _conversation: NpcConversation = null


func get_cursor() -> StringName:
	return &"talk"


func get_options(player: Unit, page: StringName) -> Array[NpcOption]:
	var result: Array[NpcOption] = []
	for entry: Dictionary in get_conversation().get_options(page):
		result.append(NpcOption.create(NpcText.fill(str(entry["text"]), player), NpcOption.ICON_TALK,
				self, entry["target"]))
	return result


func get_conversation() -> NpcConversation:
	if _conversation == null:
		_conversation = NpcConversation.for_npc(npc_id)
	return _conversation
