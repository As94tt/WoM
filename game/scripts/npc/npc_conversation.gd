class_name NpcConversation
extends RefCounted
## Gesprächsbaum eines NPCs (Ticket #28) aus npc_gespraeche.csv. Jede Zeile
## gehört zu einer Seite (Spalte „seite“): Eine Zeile je Seite legt den Text
## fest, jede Zeile mit „option“ fügt der Seite eine klickbare Option hinzu,
## die zu „ziel_seite“ führt (leer = zurück zur Startseite). Die Startseite
## heißt „start“; ihr Text ist eine der Begrüßungen aus npcs.csv (fehlen sie,
## der Text der Startseite).
##
## Wird aus den Zeilen gebaut, die jeder Spieler lokal hat (Data); welche
## Seite gerade offen ist, bleibt beim Spieler und wird nicht übertragen.

const START := &"start"

## Seite → {"text": String, "options": Array von {"text": String, "target": StringName}}.
var pages: Dictionary = {}


## Gesprächsbaum aus Zeilen von npc_gespraeche.csv (eines NPCs).
static func from_rows(rows: Array) -> NpcConversation:
	var conversation := NpcConversation.new()
	for row: TableRow in rows:
		var page := StringName(str(row.get_value("seite", "")))
		var entry := conversation._page(page)
		var text := str(row.get_value("text", ""))
		if text != "" and str(entry["text"]) == "":
			entry["text"] = text
		var option := str(row.get_value("option", ""))
		if option != "":
			var target := StringName(str(row.get_value("ziel_seite", "")))
			(entry["options"] as Array).append({"text": option, "target": target if target != &"" else START})
	return conversation


## Gesprächsbaum eines NPCs aus den aktiven Daten.
static func for_npc(npc_id: StringName) -> NpcConversation:
	return from_rows(Data.npc_seiten(npc_id))


func has_page(page: StringName) -> bool:
	return pages.has(page)


## Text der Seite ohne ersetzte Platzhalter ("" = keiner).
func get_text(page: StringName) -> String:
	return str(pages[page]["text"]) if pages.has(page) else ""


## Optionen der Seite: Array von {"text", "target"}.
func get_options(page: StringName) -> Array:
	return pages[page]["options"] if pages.has(page) else []


## Seiten, die von der Startseite aus erreichbar sind (mit „start“).
func reachable_pages() -> Dictionary:
	var seen := {START: true}
	var queue: Array[StringName] = [START]
	while not queue.is_empty():
		var page: StringName = queue.pop_front()
		for option: Dictionary in get_options(page):
			var target: StringName = option["target"]
			if not seen.has(target):
				seen[target] = true
				queue.append(target)
	return seen


func _page(page: StringName) -> Dictionary:
	if not pages.has(page):
		pages[page] = {"text": "", "options": []}
	return pages[page]
