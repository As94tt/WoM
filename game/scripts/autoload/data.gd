extends Node
## Autoload „Data“ (Ticket #39): die zentrale Stelle für alle Datentabellen.
## Lädt beim Spielstart alle Tabellen aus res://data/tables/ nach ihren
## Schemas (res://data/schemas/), prüft sie und stellt die Einträge per ID
## bereit. Kein anderes System liest CSV-Dateien selbst.
##
## Zugriff, z. B.:
##   Data.gegner("wolf_jung")             – Zeile (TableRow) oder null
##   Data.konstante("gcd")                – Zahl aus spielkonstanten.csv
##   Data.faehigkeitswert("feuerball", "werte.radius")
##   Data.voelker() / Data.volk(&"human") – Völker als RaceData
##   Data.npc(&"dorfbewohnerin"), Data.npc_rollen(id), Data.npc_seiten(id) – NPCs (#28)
##   Data.quest(&"wolfsplage"), Data.quest_ziele(id), Data.quests_von_geber(npc) – Quests (#102)
##   Data.sammelobjekt(&"wiesenkraut_busch")  – Sammelobjekte (#125)
##   Data.sprueche(&"humanoid_flucht")        – Sprechblasen der Gegner (#80)
##
## Startparameter (ohne Spielstart, z. B. für Agenten und automatische Prüfungen):
##   --daten-pruefen   lädt und prüft alle Tabellen, gibt die Fehler aus und
##                     beendet das Programm (Rückgabewert 1 bei Fehlern)
##   --daten-doku      schreibt die Spaltenübersicht in docs/DATENTABELLEN.md
##   --tests           startet die automatischen Tests (#34, scripts/tests/,
##                     TestRunner) und beendet das Programm (1 bei Fehlern)
##   --beute-simulieren=<gegner_id|tabelle:<id>>[,stufe=N][,anzahl=N][,klasse=<id>][,seed=N]
##                     würfelt Beute (#38, LootSimulator) und gibt die Verteilung
##                     aus (Rückgabewert 1 bei falscher Angabe)
## Beispiel: godot --headless --path game -- --daten-pruefen
##
## Neu laden (nur Entwicklungsmodus): Taste F6 (Aktion „reload_tables“) oder
## Button im Entwickler-Panel. Bei Fehlern bleiben die alten Daten aktiv.
##
## Multiplayer: Die Prüfsumme (get_checksum) vergleicht der Host beim
## Beitreten (Network.get_data_hash). Neu laden ist gesperrt, solange
## Mitspieler verbunden sind, damit alle denselben Stand behalten.

## Nach jedem Versuch, die Tabellen neu zu laden. lines enthält die Meldung
## (und bei Fehlern die Fehlerliste) für Log oder Fehleranzeige.
signal reloaded(ok: bool, lines: PackedStringArray)

const SCHEMA_DIR := "res://data/schemas/"
const TABLE_DIR := "res://data/tables/"
## Dokumentation, relativ zum Projektordner game/.
const DOC_PATH := "../docs/DATENTABELLEN.md"
const RELOAD_ACTION := &"reload_tables"
const ARG_CHECK := "--daten-pruefen"
const ARG_DOC := "--daten-doku"
## Automatische Tests (#34, TestRunner); --tests=<teil> nur passende Sammlungen.
const ARG_TESTS := "--tests"

## true, wenn das Programm nur für --daten-pruefen / --daten-doku läuft.
## Das Hauptmenü startet dann nichts (kein Schnellstart, keine Fehleranzeige).
var command_line_mode := false

## Aktiver Stand der Daten.
var _data: DataSet = null
## true, sobald einmal ein fehlerfreier Stand geladen wurde.
var _valid := false
## Fehler des letzten Ladeversuchs (leer = in Ordnung).
var _last_errors: Array[DataError] = []
## Sortierte Prioritätenliste (gegner_einsatzliste) und der Stand, zu dem sie gehört.
var _einsatz_sorted: Array[TableRow] = []
var _einsatz_for: DataSet = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_loaded()
	var args := PackedStringArray()
	args.append_array(OS.get_cmdline_args())
	args.append_array(OS.get_cmdline_user_args())
	var tests: Variant = _tests_filter(args)
	if tests != null:
		# Erst nach allen Autoloads (Network), deshalb verzögert.
		command_line_mode = true
		_run_tests.call_deferred(str(tests))
	elif args.has(ARG_CHECK) or args.has(ARG_DOC):
		command_line_mode = true
		_run_command_line(args.has(ARG_CHECK), args.has(ARG_DOC))
	elif _loot_spec(args) != "":
		command_line_mode = true
		_run_loot_simulation.call_deferred(_loot_spec(args))


func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build() or command_line_mode:
		return
	if event.is_action_pressed(RELOAD_ACTION) and not event.is_echo():
		get_viewport().set_input_as_handled()
		reload_tables()


# --- Zustand -----------------------------------------------------------------

## true, wenn ein fehlerfreier Stand aktiv ist. Ist er beim Start fehlerhaft,
## zeigt das Hauptmenü die Fehlerliste statt das Spiel zu starten.
func is_valid() -> bool:
	_ensure_loaded()
	return _valid


## Fehler des letzten Ladeversuchs (leer = in Ordnung).
func get_errors() -> Array[DataError]:
	_ensure_loaded()
	return _last_errors


## Prüfsumme der aktiven Daten (SHA-256 als Hex-Text).
func get_checksum() -> String:
	_ensure_loaded()
	return _data.checksum


## Leer = Neu laden ist möglich, sonst der Grund.
func get_reload_block_reason() -> String:
	if Network.has_other_players():
		return "Tabellen neu laden geht nur, solange keine Mitspieler verbunden sind."
	return ""


## Lädt alle Tabellen neu. Bei Fehlern bleiben die alten Daten aktiv (außer
## es gab noch nie einen fehlerfreien Stand). Gibt true bei Erfolg zurück.
func reload_tables() -> bool:
	_ensure_loaded()
	var reason := get_reload_block_reason()
	if reason != "":
		reloaded.emit(false, PackedStringArray([reason]))
		return false
	var fresh := DataSet.load_all(SCHEMA_DIR, TABLE_DIR)
	_last_errors = fresh.errors
	var lines: PackedStringArray = []
	if fresh.is_valid():
		_data = fresh
		_valid = true
		lines.append("Tabellen neu geladen (Prüfsumme %s)." % short_checksum())
		print("Daten: " + lines[0])
	else:
		if not _valid:
			_data = fresh
		lines.append("Tabellen enthalten %d Fehler; %s" % [fresh.errors.size(),
				"die alten Daten bleiben aktiv." if _valid else "es gibt noch keinen gültigen Stand."])
		for e in fresh.errors:
			lines.append(e.to_text())
		_print_errors(fresh.errors)
	reloaded.emit(fresh.is_valid(), lines)
	return fresh.is_valid()


## Die ersten Zeichen der Prüfsumme, z. B. für Anzeigen.
func short_checksum() -> String:
	return get_checksum().substr(0, 8)


# --- Zugriff -----------------------------------------------------------------

## Alle Zeilen einer Tabelle (Name ohne .csv).
func rows(table: String) -> Array:
	_ensure_loaded()
	return _data.get_rows(table)


## Zeile zum Schlüssel oder null; bei mehreren Schlüsselspalten ein Array.
func row(table: String, key: Variant) -> TableRow:
	_ensure_loaded()
	return _data.get_row(table, key)


## Alle Zeilen einer Tabelle, deren Spalte column den Wert value hat.
func rows_where(table: String, column: String, value: Variant) -> Array[TableRow]:
	_ensure_loaded()
	return _data.get_rows_where(table, column, value)


func gegner(id: StringName) -> TableRow:
	return row("gegner", id)


func gegner_stufenwerte(stufe: int) -> TableRow:
	return row("gegner_stufenwerte", stufe)


func gegner_rang(rang: String) -> TableRow:
	return row("gegner_raenge", rang)


## Alle Gegnertypen in Tabellenreihenfolge (#36, z. B. für das Entwickler-Panel).
func alle_gegner() -> Array[TableRow]:
	var result: Array[TableRow] = []
	result.assign(rows("gegner"))
	return result


## Gegnerfamilie (#36) aus familien.csv oder null.
func familie(id: StringName) -> TableRow:
	return row("familien", id)


## Gegnerklasse (#79) aus gegnerklassen.csv oder null.
func gegnerklasse(id: StringName) -> TableRow:
	return row("gegnerklassen", id)


## Fähigkeits-Pool (#79): alle Zeilen aus faehigkeitspools.csv mit dieser
## art („rasse“, „klasse“, „rang“) und diesem schluessel (Familie, Klasse
## bzw. Rang), in Tabellenreihenfolge.
func faehigkeitspool(art: String, schluessel: StringName) -> Array[TableRow]:
	var result: Array[TableRow] = []
	for r: TableRow in rows_where("faehigkeitspools", "art", art):
		if StringName(str(r.get_value("schluessel", ""))) == schluessel:
			result.append(r)
	return result


## Einsatz einer Gegner-Fähigkeit (#85): Zeile aus gegner_einsatz.csv
## (prioritaet, bedingungen) oder null.
func gegner_einsatz(faehigkeit: StringName) -> TableRow:
	return row("gegner_einsatz", faehigkeit)


## Prioritätenliste der Gegner-KI (#85): alle Zeilen aus gegner_einsatz.csv,
## sortiert nach prioritaet (kleiner zuerst), bei Gleichstand in
## Tabellenreihenfolge.
func gegner_einsatzliste() -> Array[TableRow]:
	_ensure_loaded()
	if _einsatz_for == _data:
		return _einsatz_sorted
	var indexed: Array = []
	var all := rows("gegner_einsatz")
	for i in all.size():
		indexed.append([int((all[i] as TableRow).get_value("prioritaet", 1)), i, all[i]])
	indexed.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var result: Array[TableRow] = []
	for entry: Array in indexed:
		result.append(entry[2])
	_einsatz_sorted = result
	_einsatz_for = _data
	return result


## Sprüche der Gegner (#80): alle Zeilen aus sprueche.csv mit dieser ID
## (text, gewicht), in Tabellenreihenfolge. Auswahl: SpeechLines.pick.
func sprueche(id: StringName) -> Array[TableRow]:
	return rows_where("sprueche", "id", id)


## Übungspuppe (#31) aus uebungspuppen.csv oder null.
func uebungspuppe(id: StringName) -> TableRow:
	return row("uebungspuppen", id)


## Schadensschule (#32) aus schadensschulen.csv oder null.
func schadensschule(id: StringName) -> TableRow:
	return row("schadensschulen", id)


## Anzeigename einer Schadensschule (die ID, falls sie fehlt).
func schulname(id: StringName) -> String:
	var r := schadensschule(id)
	return String(r.get_value("name", id)) if r != null else String(id)


## Alle Schadensschulen, sortiert nach Reihenfolge.
func schadensschulen() -> Array[TableRow]:
	var result: Array[TableRow] = []
	result.assign(rows("schadensschulen"))
	result.sort_custom(func(a: TableRow, b: TableRow) -> bool:
		return int(a.get_value("reihenfolge", 0)) < int(b.get_value("reihenfolge", 0)))
	return result


func gebiet(id: StringName) -> TableRow:
	return row("gebiete", id)


func spawngruppe(id: StringName) -> TableRow:
	return row("spawngruppen", id)


## Alle Einträge einer Beutetabelle (Zeilen mit gleicher Spalte „tabelle“).
func beutetabelle(id: StringName) -> Array[TableRow]:
	return rows_where("beutetabellen", "tabelle", id)


func familienbeute(familie: String) -> TableRow:
	return row("familienbeute", familie)


func weltbeute(rang: String) -> Array[TableRow]:
	return rows_where("weltbeute", "rang", rang)


func gegenstand(id: StringName) -> TableRow:
	return row("gegenstaende", id)


## Alle Gegenstände in Tabellenreihenfolge (z. B. für das Entwickler-Panel, #18).
func gegenstaende() -> Array[TableRow]:
	var result: Array[TableRow] = []
	result.assign(rows("gegenstaende"))
	return result


## Seltenheitsstufe (#18) aus seltenheiten.csv oder null.
func seltenheit(id: StringName) -> TableRow:
	return row("seltenheiten", id)


## Ausrüstungsplatz (#19, Bild des leeren Platzes aus dem UI-Paket) aus
## ausruestungsplaetze.csv oder null.
func ausruestungsplatz(id: StringName) -> TableRow:
	return row("ausruestungsplaetze", id)


## Alle Ausrüstungsplätze in Tabellenreihenfolge (#29).
func ausruestungsplaetze() -> Array[TableRow]:
	var result: Array[TableRow] = []
	result.assign(rows("ausruestungsplaetze"))
	return result


## Waffentyp (#29) aus waffentypen.csv oder null.
func waffentyp(id: StringName) -> TableRow:
	return row("waffentypen", id)


## Rüstungsklasse (#29) aus ruestungsklassen.csv oder null.
func ruestungsklasse(id: StringName) -> TableRow:
	return row("ruestungsklassen", id)


## Was eine Klasse tragen darf (#29) aus klassenausruestung.csv oder null.
func klassenausruestung(klasse: StringName) -> TableRow:
	return row("klassenausruestung", klasse)


## Zuordnung einer Gegenstandsart zu Ausrüstungsplätzen (#29) aus
## slotzuordnung.csv: erst slot + handhabung, sonst slot mit leerer
## handhabung; null, wenn keine passt.
func slotzuordnung(slot: StringName, handhabung: StringName = &"") -> TableRow:
	if handhabung != &"":
		var exact := row("slotzuordnung", [slot, handhabung])
		if exact != null:
			return exact
	return row("slotzuordnung", [slot, ""])


## Gegenstandstyp (#18) aus gegenstandstypen.csv oder null.
func gegenstandstyp(id: StringName) -> TableRow:
	return row("gegenstandstypen", id)


## Alle Waren eines Händlers.
func haendler(id: StringName) -> Array[TableRow]:
	return rows_where("haendler", "haendler", id)


## NPC (#28) aus npcs.csv oder null.
func npc(id: StringName) -> TableRow:
	return row("npcs", id)


## Alle NPCs in Tabellenreihenfolge (#28).
func npcs() -> Array[TableRow]:
	var result: Array[TableRow] = []
	result.assign(rows("npcs"))
	return result


## Rollen eines NPCs (#28) aus npc_rollen.csv, sortiert nach reihenfolge
## (bei Gleichstand in Tabellenreihenfolge). Die erste ist die Hauptrolle.
func npc_rollen(id: StringName) -> Array[TableRow]:
	var found := rows_where("npc_rollen", "npc", id)
	var indexed: Array = []
	for i in found.size():
		indexed.append([int(found[i].get_value("reihenfolge", 1)), i, found[i]])
	indexed.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var result: Array[TableRow] = []
	for entry: Array in indexed:
		result.append(entry[2])
	return result


## Alle Zeilen aus npc_rollen.csv mit dieser Rolle in Tabellenreihenfolge,
## z. B. alle Lehrer (#117).
func npc_rollen_mit(rolle: StringName) -> Array[TableRow]:
	return rows_where("npc_rollen", "rolle", rolle)


## Gesprächszeilen eines NPCs (#28) aus npc_gespraeche.csv in
## Tabellenreihenfolge (NpcConversation baut daraus die Seiten).
func npc_seiten(id: StringName) -> Array[TableRow]:
	return rows_where("npc_gespraeche", "npc", id)


## Quest (#102) aus quests.csv oder null.
func quest(id: StringName) -> TableRow:
	return row("quests", id)


## Alle Quests in Tabellenreihenfolge (#102).
func quests() -> Array[TableRow]:
	var result: Array[TableRow] = []
	result.assign(rows("quests"))
	return result


## Ziele einer Quest (#102) aus quest_ziele.csv, sortiert nach reihenfolge.
## Der gespeicherte Fortschritt (Zähler je Ziel) folgt dieser Reihenfolge.
func quest_ziele(id: StringName) -> Array[TableRow]:
	var result := rows_where("quest_ziele", "quest", id)
	result.sort_custom(func(a: TableRow, b: TableRow) -> bool:
		return int(a.get_value("reihenfolge", 0)) < int(b.get_value("reihenfolge", 0)))
	return result


## Quests, die dieser NPC vergibt (#102, Spalte geber), in Tabellenreihenfolge.
func quests_von_geber(npc_id: StringName) -> Array[TableRow]:
	return rows_where("quests", "geber", npc_id)


## Quests, die bei diesem NPC abgegeben werden (#102): Spalte abgabe, leer =
## beim Questgeber.
func quests_zu_abgabe(npc_id: StringName) -> Array[TableRow]:
	var result: Array[TableRow] = []
	for r: TableRow in quests():
		var target := str(r.get_value("abgabe", ""))
		if target == "":
			target = str(r.get_value("geber", ""))
		if StringName(target) == npc_id:
			result.append(r)
	return result


## Sammelobjekt (#125) aus sammelobjekte.csv oder null.
func sammelobjekt(id: StringName) -> TableRow:
	return row("sammelobjekte", id)


## Alle Sammelobjekte in Tabellenreihenfolge (#125).
func sammelobjekte() -> Array[TableRow]:
	var result: Array[TableRow] = []
	result.assign(rows("sammelobjekte"))
	return result


func klassenwachstum(klasse: StringName, stufe: int) -> TableRow:
	return row("klassenwachstum", [klasse, stufe])


## Werte einer Klasse auf einer Stufe (Wertesystem #19): Summe aller Zeilen
## von klassenwachstum.csv bis einschließlich stufe (Stufe 1 = Grundwerte).
## Ergebnis: Spaltenname → Zahl, z. B. {"staerke": 24, "leben": 110, …}.
## Fehlende Stufen zählen als 0.
func klassenwerte(klasse: StringName, stufe: int) -> Dictionary:
	_ensure_loaded()
	var schema: TableSchema = _data.schemas.get("klassenwachstum")
	var result := {}
	if schema == null:
		return result
	for column in schema.columns:
		if column.type == ColumnSchema.Type.INT and column.name != "stufe":
			result[column.name] = 0
	for r in rows_where("klassenwachstum", "klasse", klasse):
		if int(r.get_value("stufe", 0)) > stufe:
			continue
		for column_name: String in result:
			result[column_name] += int(r.get_value(column_name, 0))
	return result


## Umrechnung der Wertungen in Prozent für eine Stufe (umrechnung.csv) oder
## null. Fehlt die Stufe, gilt die höchste vorhandene darunter.
func umrechnung(stufe: int) -> TableRow:
	var r := row("umrechnung", stufe)
	if r != null:
		return r
	var best: TableRow = null
	for candidate: TableRow in rows("umrechnung"):
		var s := int(candidate.get_value("stufe", 0))
		if s <= stufe and (best == null or s > int(best.get_value("stufe", 0))):
			best = candidate
	return best


## Höchststufe (#27): Konstante „hoechststufe“ aus spielkonstanten.csv; fehlt
## sie, die höchste Stufe in umrechnung.csv. Für Aufstieg, Erfahrungsbalken und
## die Stufenregler im Entwickler-Panel.
func hoechste_stufe() -> int:
	var top := int(konstante(&"hoechststufe", 0.0))
	if top > 0:
		return top
	var result := 1
	for r: TableRow in rows("umrechnung"):
		result = maxi(result, int(r.get_value("stufe", 1)))
	return result


## Benötigte Erfahrung für die nächste Stufe; -1, wenn die Stufe fehlt.
func erfahrung(stufe: int) -> int:
	var r := row("erfahrung", stufe)
	return r.get_value("benoetigte_erfahrung", -1) if r != null else -1


## Zahlenwerte einer Fähigkeit (Zeile in faehigkeitswerte.csv) oder null.
func faehigkeitswerte(id: StringName) -> TableRow:
	return row("faehigkeitswerte", id)


## Ein Wert einer Fähigkeit: Spaltenname (z. B. „abklingzeit“) oder
## „werte.<schluessel>“ für die Werte-Paare (z. B. „werte.radius“).
## So holen die .tres der Fähigkeiten (#21/#33) ihre Zahlen aus der Tabelle.
func faehigkeitswert(id: StringName, key: String, fallback: Variant = null) -> Variant:
	var r := faehigkeitswerte(id)
	if r == null:
		return fallback
	if key.begins_with("werte."):
		var pairs: Dictionary = r.get_value("werte", {})
		return pairs.get(key.substr(6), fallback)
	return r.get_value(key, fallback)


## Platzhalter-Waffe (#33) aus platzhalterwaffen.csv oder null, bis
## Ausrüstung kommt (#29): haupthand, nebenhand, fernkampf, unbewaffnet.
func platzhalterwaffe(id: StringName) -> TableRow:
	return row("platzhalterwaffen", id)


## Spielkonstante aus spielkonstanten.csv (z. B. „gcd“).
func konstante(key: StringName, fallback := 0.0) -> float:
	var r := row("spielkonstanten", key)
	return r.get_value("wert", fallback) if r != null else fallback


## Alle Völker, sortiert nach Reihenfolge.
func voelker() -> Array[RaceData]:
	_ensure_loaded()
	return _data.races


## Volk zur ID oder null.
func volk(id: StringName) -> RaceData:
	for race in voelker():
		if race.id == id:
			return race
	return null


# --- Intern ------------------------------------------------------------------

func _ensure_loaded() -> void:
	if _data != null:
		return
	_data = DataSet.load_all(SCHEMA_DIR, TABLE_DIR)
	_last_errors = _data.errors
	_valid = _data.is_valid()
	if _valid:
		print("Daten: %d Tabellen geladen (Prüfsumme %s)." % [_data.schemas.size(), short_checksum()])
	else:
		_print_errors(_data.errors)


## Warnungen der Datenprüfung (#29), z. B. leere Rüstung, die als 0 zählt.
func get_warnings() -> Array[DataError]:
	_ensure_loaded()
	return _data.warnings


func _print_warnings(warnings: Array[DataError]) -> void:
	if warnings.is_empty():
		return
	print("Daten: %d Warnungen:" % warnings.size())
	for w in warnings:
		print("  " + w.to_text())


func _print_errors(errors: Array[DataError]) -> void:
	printerr("Daten: %d Fehler in den Tabellen:" % errors.size())
	for e in errors:
		printerr("  " + e.to_text())


## Filter für --tests (leer = alle) bzw. null, wenn keine Tests gewünscht sind.
## --tests=hit_formulas startet nur Sammlungen mit diesem Teil im Dateinamen.
func _tests_filter(args: PackedStringArray) -> Variant:
	for arg in args:
		if arg == ARG_TESTS:
			return ""
		if arg.begins_with(ARG_TESTS + "="):
			return arg.substr(ARG_TESTS.length() + 1)
	return null


## Angabe zu --beute-simulieren=… (#38) oder leer.
func _loot_spec(args: PackedStringArray) -> String:
	for arg in args:
		if arg.begins_with(LootSimulator.ARG + "="):
			return arg.substr(LootSimulator.ARG.length() + 1)
	return ""


func _run_loot_simulation(spec: String) -> void:
	if not _valid:
		printerr("Beute-Simulation: Die Tabellen enthalten Fehler (siehe oben).")
		get_tree().quit(1)
		return
	get_tree().quit(LootSimulator.run_command_line(spec))


func _run_tests(filter: String) -> void:
	if not _valid:
		printerr("Tests: Die Tabellen enthalten Fehler (siehe oben), Tests nicht gestartet.")
		get_tree().quit(1)
		return
	get_tree().quit(TestRunner.run(get_tree(), filter))


func _run_command_line(check: bool, doc: bool) -> void:
	var code := 0
	if doc:
		var path := ProjectSettings.globalize_path("res://").path_join(DOC_PATH).simplify_path()
		var problem := DataDocWriter.write(_data.schemas, path)
		if problem != "":
			printerr("Daten-Doku: " + problem)
			code = 1
		else:
			print("Daten-Doku geschrieben: " + path)
	if check:
		_print_warnings(_data.warnings)
		if _valid:
			print("Datenprüfung: alles in Ordnung (%d Tabellen, Prüfsumme %s, %d Warnungen)." % [
					_data.schemas.size(), short_checksum(), _data.warnings.size()])
		else:
			print("Datenprüfung: %d Fehler gefunden (Liste oben)." % _last_errors.size())
			code = 1
	get_tree().quit(code)
