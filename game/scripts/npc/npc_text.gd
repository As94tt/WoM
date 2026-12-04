class_name NpcText
extends RefCounted
## Platzhalter in NPC-Texten (Ticket #28): Begrüßungen, Gesprächsseiten,
## Optionen und Rollentexte dürfen {name} (Name der Spielfigur) und {klasse}
## (Name ihrer Klasse) enthalten. Andere Platzhalter meldet die Datenprüfung
## (NpcDataCheck). Ersetzt wird erst bei der Anzeige, lokal mit der eigenen
## Figur; nichts davon wird übertragen.

## Erlaubte Platzhalter (ohne Klammern).
const PLACEHOLDERS: PackedStringArray = ["name", "klasse"]

static var _regex: RegEx = null


## text mit den Platzhaltern für player (null = Platzhalter bleiben leer).
static func fill(text: String, player: Unit) -> String:
	if not text.contains("{"):
		return text
	var player_name := player.get_unit_name() if player != null else ""
	var class_data := player.get_class_data() if player != null else null
	var class_name_text := class_data.display_name if class_data != null else ""
	return text.replace("{name}", player_name).replace("{klasse}", class_name_text)


## Unbekannte Platzhalter in text (ohne Klammern), z. B. ["volk"]. Leer = in Ordnung.
static func unknown_placeholders(text: String) -> PackedStringArray:
	var result: PackedStringArray = []
	if not text.contains("{"):
		return result
	if _regex == null:
		_regex = RegEx.create_from_string("\\{([^{}]*)\\}")
	for match_result in _regex.search_all(text):
		var key := match_result.get_string(1)
		if not PLACEHOLDERS.has(key) and not result.has(key):
			result.append(key)
	return result
