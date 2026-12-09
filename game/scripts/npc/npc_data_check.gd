class_name NpcDataCheck
extends RefCounted
## Datenprüfung der NPCs (Ticket #28), aufgerufen von DataSet.load_all,
## sobald alle Tabellen einzeln fehlerfrei sind (wie LootDataCheck).
##
## Fehler (der Stand ist ungültig):
## - npc_rollen.csv: Rolle, die in NpcRoles nicht registriert ist
## - npc_gespraeche.csv: Option ohne Text, aber mit ziel_seite; ziel_seite, die
##   es beim NPC nicht gibt; Seite (außer „start“) ohne Text oder mit mehreren
##   Texten; Seite, die von „start“ aus nicht erreichbar ist; Text der
##   Startseite, obwohl der NPC Begrüßungen hat
## - npcs.csv (#176): NPC ohne Begrüßung und ohne Text auf der Startseite
##   (der Dialog hätte keinen Text)
## - unbekannte Platzhalter (erlaubt nur {name} und {klasse}, NpcText) in
##   Begrüßungen, Seiten, Optionen und Rollentexten
## - Händler (#116): Rolle „haendler“ ohne parameter bzw. ohne Zeile in
##   haendler.csv; Ware ohne preis, deren Gegenstand keinen Verkaufswert hat
## - Lehrer (#117): Rolle „lehrer“ ohne parameter bzw. mit einer Klassen-ID,
##   die es in res://data/classes/ nicht gibt (je NPC höchstens eine
##   Lehrer-Rolle, Schlüssel npc + rolle)
## Warnungen (der Stand bleibt gültig):
## - NPC ohne Rolle (Dialog zeigt nur die Begrüßung)
## - Gesprächsseiten bei einem NPC ohne Rolle „einfach“ (werden nicht gezeigt)
## - Lehrer ohne Ablehnungstext (Spalte text; es gilt der Standardtext)

const NPCS := "npcs"
const ROLES := "npc_rollen"
const PAGES := "npc_gespraeche"
const SIMPLE_ROLE := &"einfach"
const MERCHANTS := "haendler"
const ITEMS := "gegenstaende"
const GREETING_MISSING := "NPC ‚%s‘ braucht mindestens eine Begrüßung (oder Text auf der Startseite in npc_gespraeche.csv)."


static func check(data_set: DataSet) -> void:
	var roles_by_npc: Dictionary = {}  # npc → Array[String] Rollen
	for row: TableRow in data_set.get_rows(ROLES):
		var role_id := StringName(str(row.get_value("rolle", "")))
		if not NpcRoles.has_role(role_id):
			data_set.add_error(ROLES + ".csv", row.line, "rolle",
					"Rolle ‚%s‘ gibt es nicht (registriert: %s)." % [role_id, ", ".join(NpcRoles.get_ids())])
		var npc := str(row.get_value("npc", ""))
		if not roles_by_npc.has(npc):
			roles_by_npc[npc] = []
		(roles_by_npc[npc] as Array).append(String(role_id))
		_check_placeholders(data_set, ROLES, row, "text")
		if role_id == MerchantRules.ROLE_ID:
			_check_merchant_role(data_set, row)
		elif role_id == TrainerRules.ROLE_ID:
			_check_trainer_role(data_set, row)
	var rows_by_npc: Dictionary = {}  # npc → Array[TableRow]
	for row: TableRow in data_set.get_rows(PAGES):
		var npc := str(row.get_value("npc", ""))
		if not rows_by_npc.has(npc):
			rows_by_npc[npc] = []
		(rows_by_npc[npc] as Array).append(row)
		_check_placeholders(data_set, PAGES, row, "text")
		_check_placeholders(data_set, PAGES, row, "option")
		if str(row.get_value("option", "")) == "" and str(row.get_value("ziel_seite", "")) != "":
			data_set.add_error(PAGES + ".csv", row.line, "ziel_seite", "ziel_seite ohne option (die Option braucht einen Text).")
	for npc_row: TableRow in data_set.get_rows(NPCS):
		var npc := npc_row.id()
		var greetings: Array = npc_row.get_value("begruessungen", [])
		for greeting: Variant in greetings:
			var unknown := NpcText.unknown_placeholders(str(greeting))
			if not unknown.is_empty():
				data_set.add_error(NPCS + ".csv", npc_row.line, "begruessungen", _placeholder_message(unknown))
		var roles: Array = roles_by_npc.get(npc, [])
		if roles.is_empty():
			data_set.add_warning(NPCS + ".csv", npc_row.line, "id",
					"NPC ‚%s‘ hat keine Rolle (npc_rollen.csv); der Dialog zeigt nur die Begrüßung." % npc)
		var page_rows: Array = rows_by_npc.get(npc, [])
		if greetings.is_empty() and not _has_start_text(page_rows):
			data_set.add_error(NPCS + ".csv", npc_row.line, "begruessungen", GREETING_MISSING % npc)
		if page_rows.is_empty():
			continue
		if not roles.has(String(SIMPLE_ROLE)):
			data_set.add_warning(PAGES + ".csv", (page_rows[0] as TableRow).line, "npc",
					"NPC ‚%s‘ hat Gesprächsseiten, aber nicht die Rolle „einfach“; sie werden nicht gezeigt." % npc)
		_check_tree(data_set, npc, page_rows, not greetings.is_empty())
	_check_wares(data_set)


## Hat die Seite „start“ in page_rows (Zeilen eines NPCs aus
## npc_gespraeche.csv) einen Text?
static func _has_start_text(page_rows: Array) -> bool:
	for row: TableRow in page_rows:
		if str(row.get_value("seite", "")) == String(NpcConversation.START) and str(row.get_value("text", "")) != "":
			return true
	return false


## Rolle „haendler“ (#116): parameter nennt einen Händler mit Waren.
static func _check_merchant_role(data_set: DataSet, row: TableRow) -> void:
	var merchant := str(row.get_value("parameter", ""))
	if merchant == "":
		data_set.add_error(ROLES + ".csv", row.line, "parameter",
				"Rolle „haendler“ braucht als parameter eine Händler-ID aus haendler.csv.")
	elif data_set.get_rows_where(MERCHANTS, "haendler", merchant).is_empty():
		data_set.add_error(ROLES + ".csv", row.line, "parameter",
				"Händler ‚%s‘ hat keine Waren in haendler.csv." % merchant)


## Rolle „lehrer“ (#117): parameter nennt eine vorhandene Klasse.
static func _check_trainer_role(data_set: DataSet, row: TableRow) -> void:
	var class_id := str(row.get_value("parameter", ""))
	if class_id == "":
		data_set.add_error(ROLES + ".csv", row.line, "parameter",
				"Rolle „lehrer“ braucht als parameter eine Klassen-ID (z. B. warrior).")
		return
	if GameData.get_class_data(StringName(class_id)) == null:
		var ids: PackedStringArray = []
		for class_data in GameData.get_classes():
			ids.append(String(class_data.id))
		data_set.add_error(ROLES + ".csv", row.line, "parameter",
				"Klasse ‚%s‘ gibt es nicht (vorhanden: %s)." % [class_id, ", ".join(ids)])
		return
	if str(row.get_value("text", "")) == "":
		data_set.add_warning(ROLES + ".csv", row.line, "text",
				"Lehrer ohne Ablehnungstext; Spieler anderer Klassen sehen den Standardtext.")


## Waren (#116): Preis muss sich ergeben; Nachfüllen nur mit Vorrat.
static func _check_wares(data_set: DataSet) -> void:
	for row: TableRow in data_set.get_rows(MERCHANTS):
		var item := str(row.get_value("gegenstand", ""))
		if row.is_blank("preis"):
			var found := data_set.get_rows_where(ITEMS, "id", item)
			if not found.is_empty() and int(found[0].get_value("verkaufswert", 0)) <= 0:
				data_set.add_error(MERCHANTS + ".csv", row.line, "preis",
						"Ware ‚%s‘ hat keinen preis und keinen verkaufswert; der Standardpreis ergibt sich aus dem Verkaufswert." % item)
		if not row.is_blank("auffuellen_s") and row.is_blank("vorrat"):
			data_set.add_warning(MERCHANTS + ".csv", row.line, "auffuellen_s",
					"Ware ‚%s‘ hat auffuellen_s, aber keinen vorrat (unbegrenzt); das Nachfüllen wirkt nicht." % item)


## Seiten, Ziele und Erreichbarkeit des Gesprächsbaums eines NPCs.
static func _check_tree(data_set: DataSet, npc: String, page_rows: Array, has_greetings: bool) -> void:
	var file := PAGES + ".csv"
	var text_lines: Dictionary = {}  # Seite → Zeilen mit Text
	var first_line: Dictionary = {}  # Seite → erste Zeile
	for row: TableRow in page_rows:
		var page := str(row.get_value("seite", ""))
		if not first_line.has(page):
			first_line[page] = row.line
			text_lines[page] = []
		if str(row.get_value("text", "")) != "":
			(text_lines[page] as Array).append(row.line)
	for page: String in first_line:
		var lines: Array = text_lines[page]
		if page == String(NpcConversation.START):
			if has_greetings and not lines.is_empty():
				data_set.add_error(file, int(lines[0]), "text",
						"NPC ‚%s‘: Die Startseite nimmt die Begrüßungen aus npcs.csv; text bleibt hier leer." % npc)
			continue
		if lines.is_empty():
			data_set.add_error(file, int(first_line[page]), "text", "NPC ‚%s‘: Seite ‚%s‘ hat keinen Text." % [npc, page])
		elif lines.size() > 1:
			data_set.add_error(file, int(lines[1]), "text",
					"NPC ‚%s‘: Seite ‚%s‘ hat schon in Zeile %d einen Text." % [npc, page, int(lines[0])])
	for row: TableRow in page_rows:
		var target := str(row.get_value("ziel_seite", ""))
		if target != "" and target != String(NpcConversation.START) and not first_line.has(target):
			data_set.add_error(file, row.line, "ziel_seite", "NPC ‚%s‘: Seite ‚%s‘ gibt es nicht." % [npc, target])
	var reachable := NpcConversation.from_rows(page_rows).reachable_pages()
	for page: String in first_line:
		if not reachable.has(StringName(page)):
			data_set.add_error(file, int(first_line[page]), "seite",
					"NPC ‚%s‘: Seite ‚%s‘ ist von „start“ aus nicht erreichbar." % [npc, page])


static func _check_placeholders(data_set: DataSet, table: String, row: TableRow, column: String) -> void:
	var unknown := NpcText.unknown_placeholders(str(row.get_value(column, "")))
	if not unknown.is_empty():
		data_set.add_error(table + ".csv", row.line, column, _placeholder_message(unknown))


static func _placeholder_message(unknown: PackedStringArray) -> String:
	var names: PackedStringArray = []
	for key in unknown:
		names.append("{%s}" % key)
	return "Unbekannter Platzhalter %s (erlaubt: {name}, {klasse})." % ", ".join(names)
