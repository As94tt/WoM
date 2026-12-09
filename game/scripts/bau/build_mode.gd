class_name BuildMode
extends Node
## Bau-Modus des Weltenbauers (Ticket #105, W1a): F12 (Aktion
## „toggle_build_mode“) schaltet zwischen Spiel und Bau-Modus um. Nur
## verfügbar, wenn das Spiel aus dem Godot-Editor läuft
## (OS.has_feature("editor"): F5 im Editor oder „godot --path game“) und
## keine Sitzung läuft (Network.is_online() == false). Sonst erscheint
## BLOCKED_MESSAGE oben in der Mitte.
##
## Eingeschaltet: Die Welt pausiert (get_tree().paused: Figur, Gegner, NPCs,
## Respawn-Zeiten); BuildMode, Flugkamera (BuildCamera) und Werkzeugleiste
## (BuildToolbar) laufen weiter (PROCESS_MODE_ALWAYS). Die Flugkamera startet
## an der Spielerkamera, HUD-Fenster werden geschlossen und das HUD wird
## ausgeblendet (GameWorld.set_hud_visible: Namensplaketten und Kampftext
## blieben sonst an der alten Bildschirmstelle stehen), die Figur bekommt
## keine Eingaben (pausiert). F12, Esc oder „Zurück ins
## Spiel“ beenden den Bau-Modus: Die vorherige Kamera ist wieder aktiv, die
## Figur steht unverändert da. Entsteht doch eine Sitzung, endet der
## Bau-Modus sofort (Network.players_changed, zusätzlich je Frame geprüft).
##
## Andockpunkte für Folgetickets: Werkzeuge melden sich mit register_tool an
## (BuildTool, je ein Button in der Werkzeugleiste); Befehle wie Rückgängig
## oder Speichern kommen über get_toolbar().add_action_button dazu;
## active_changed meldet Ein/Aus. Rein lokal, kein RPC, keine
## Synchronisierung.
##
## Seit W1b (#131) besitzt BuildMode außerdem
## - die Auswahl (select_node, get_selected, selection_changed) mit Umriss und
##   den Markierungen unsichtbarer Punkte (BuildOverlay),
## - den Verlauf (history: BuildHistory, Strg+Z / Strg+Y und Buttons), der
##   nach dem Ausschalten bis zum Verlassen der Welt erhalten bleibt,
## - die ungespeicherten Änderungen (changes: BuildChanges, Grundlage für
##   W1c/#132).
## Bewegt wird über preview_value (ohne Verlauf, z. B. beim Ziehen) und
## commit_value (ein Schritt im Verlauf). Esc bietet dem aktiven Werkzeug
## zuerst handle_cancel an (Ziehen abbrechen, Auswahl aufheben), erst danach
## beendet es den Bau-Modus; F12 und „Zurück ins Spiel“ beenden sofort.
##
## Seit W1c (#132) speichert BuildMode die Änderungen in die Gebiets-Szenen
## (save, Strg+S = Aktion „build_save“, Button „Speichern (Strg+S)“) über
## saver (BuildSaver: Text-Patch mit Prüfung und Sicherung); das Ergebnis
## steht 10 Sekunden im Infofeld. Speichern geht nur im Editor-Start. Vor dem
## Verlassen der Welt (Spielmenü ruft confirm_leave) und beim Schließen des
## Fensters fragt BuildMode bei ungespeicherten Änderungen nach (Speichern /
## Verwerfen / Abbrechen); solange etwas ungespeichert ist, steht
## get_tree().auto_accept_quit auf false.
##
## Seit W2a (#106) setzt, löscht und kopiert BuildMode Szenen-Instanzen:
## place_scene (Werkzeug „Objekte“ mit dem Asset-Katalog, get_catalog),
## delete_selected (Entf, Aktion „build_delete“) und duplicate_selected
## (Strg+D, Aktion „build_duplicate“, Kopie 2 m nach Kamera-rechts). Alles
## sind Schritte im Verlauf (Rückgängig/Wiederholen) und landet in changes
## (gesetzt/gelöscht), gespeichert wird es mit dem Patcher. Neue Objekte
## hängen unter dem Sammelknoten Props des Gebiets, dessen Rechteck den
## Punkt enthält (fehlt Props, entsteht er zur Laufzeit und beim Speichern
## in der Datei); Kopien bleiben im Sammelknoten des Originals. Löschen und
## Kopieren gibt es nur für Instanzen unter Buildings und Props.
##
## Seit W3a (#107) bearbeitet BuildMode Spawner: Spawnbereiche
## (EnemySpawnArea unter Enemies) sind auswählbar und verschiebbar, ihr
## Radius ist eine Eigenschaft (commit_property, Griff am Kreis und Feld im
## Spawner-Panel, BuildSpawnerEditor), die Werte ihrer Spawngruppe sind eine
## Tabellenzeile (commit_row, spawngruppen.csv). Beides sind Schritte im
## selben Verlauf und landen in changes. Nach jeder Zeilenänderung läuft die
## Datenprüfung als Trockenlauf (TableSaver.check_table); solange sie oder
## eine Eingabe im Panel (set_input_errors) Fehler hat, ist Speichern
## gesperrt. save() speichert alles gemeinsam: erst Trockenlauf aller Ziele,
## dann die Tabellen (table_saver), dann die Szenen; schlägt eine Szene
## fehl, werden die schon geschriebenen Dateien aus ihren Sicherungen
## zurückgespielt. Danach lädt Data die Tabellen neu.
##
## Seit W3b (#139) legt BuildMode Spawner an, kopiert und löscht sie:
## place_spawner (Werkzeug „Spawner“, BuildSpawnTool) setzt einen
## Spawnbereich unter Enemies (fehlt Enemies, entsteht er) und legt in
## spawngruppen.csv eine neue Zeile an (ID <gebiet>_<gegner>, belegt: _2,
## _3 …; Stufen vom Gebiet), beides in einem Schritt im Verlauf. Entf und
## Strg+D gelten auch für Spawnbereiche: eine Kopie bekommt eine eigene Zeile
## mit kopierten Werten (feste Punkte sind nicht kopierbar), Löschen nimmt
## die Zeile nur mit, wenn kein anderer Bereich und kein Platzhalter-Pfosten
## sie mehr nutzt. Gespeichert wird alles gemeinsam wie seit W3a.
##
## Seit #146 (146a) setzt das Werkzeug „Route“ (BuildRouteTool) Wegpunkte
## einer Patrouille: add_route_point, remove_route_point und commit_route
## (Verschieben) sind Schritte im Verlauf (apply_route), changes merkt den
## Stand der Route je Bereich. Ein Bereich mit genau einem Wegpunkt sperrt
## das Speichern (Prüfzeile ROUTE_INCOMPLETE_LINE). Die Route wirkt erst
## nach Speichern und Neustart.
##
## Seit #155 hat BuildMode ein Raster (Taste G, Aktion „build_grid_toggle“,
## Standard aus, nur für diese Sitzung): Solange es an ist, rasten Ziehen im
## Werkzeug „Auswahl“, die Pfeiltasten (nudge_selected: Sprung zum nächsten
## Rasterpunkt in Pfeilrichtung) und das Setzen im Werkzeug „Objekte“ die
## Welt-X/Z der Objektposition auf Vielfache von settings.grid_step. Nicht
## gerastet werden Zahlenfeld, Kopier-Versatz und Radius-Griff. Das Infofeld
## nennt „Raster 1 m“ in der Kamerazeile.
##
## Seit #156 (W2b-3) gibt es eine Mehrfachauswahl (BuildMultiSelection):
## get_selection() ist die Auswahlmenge, get_selected() bleibt der Anker
## (zuletzt gewähltes bzw. angeklicktes Objekt). Mehrere Objekte gibt es nur
## im Werkzeug „Auswahl“ (Umschalt+Klick, Aufziehrahmen); jedes andere
## Werkzeug behält nur den Anker. Eine Gruppe lässt sich verschieben (Ziehen,
## Pfeiltasten: nudge_selected) und löschen (delete_selected), je ein
## Gruppenschritt im Verlauf (apply_group_values, apply_group_remove,
## apply_group_add), nach dem die Gruppe wieder gewählt ist. Zahlenfeld und
## Spawner-Panel sind bei Gruppen aus; Drehen, Größe und Kopieren folgen in
## W2b-4 (#159).
##
## Seit #162 (W7a) legt das Werkzeug „Assets“ (BuildAssetTool) aus einer .glb
## im Eingangsordner eine Wrapper-Szene unter assets/welt/<kategorie>/ an
## (AssetWrapper); reload_catalog() liest den Katalog danach neu ein
## (Signal catalog_reloaded), damit das neue Asset ohne Neustart im Werkzeug
## „Objekte“ erscheint. catalog_data ist der Datensatz des Katalogs (Tour:
## umgeleiteter Zielordner unter user://).
##
## Seit #163 (W7b-1) hält BuildMode den Index „Wo benutzt?“ des
## Asset-Managers (get_asset_usage: AssetUsage über die Gebiets-Szenen unter
## catalog_data.zones_dir, gelesen über saver.path_resolver). Er wird beim
## ersten Aufruf aufgebaut, nach erfolgreichem Speichern verworfen und mit
## rebuild_asset_usage neu gelesen (Öffnen des Werkzeugs „Assets“, Löschen).
##
## Seit #170 (W7b-5) tauscht replace_asset ein Asset in allen Gebieten oder
## einem gegen ein anderes (Prüfung und Vorschau: replace_plan/AssetReplace),
## als ein Schritt im Verlauf (apply_asset_replace); gespeichert wird wie
## sonst über save/_save_all.
##
## Seit #169 (W7b-4) wechselt change_category die Kategorie eines Wrappers
## (AssetCategory: Datei verschieben, Verweise umschreiben, alles oder
## nichts; Vorschau über category_plan). Danach zeigen die Exemplare in der
## laufenden Welt auf den neuen Pfad, der Verlauf ist geleert (seine Schritte
## trugen den alten Pfad), Katalog und „Wo benutzt?“ sind neu gelesen. Kein
## Schritt im Verlauf; der Rückweg ist der Wechsel zurück.
##
## Seit #164 (W6a-1) setzt place_npc (Werkzeug „NPCs“, BuildNpcTool) einen
## NPC-Punkt (Marker3D mit npc_spawn_point.gd und npc_id) unter Npcs des
## Gebiets an der Stelle (fehlt Npcs, entsteht er), ein Schritt im Verlauf.
## Entf und Strg+D gelten auch für NPC-Punkte: die Kopie verweist auf
## dieselbe npc_id, Löschen lässt die Einträge in npcs.csv und
## npc_rollen.csv stehen. Gespeichert wird nur die Gebiets-Szene; die NPCs
## erscheinen im Spiel erst nach Speichern und Neustart. Die Markierung
## zeigt „Name (npc_id)“ aus npcs.csv.
##
## Seit #176 (W6a-2) legt create_npc eine neue Zeile in npcs.csv an (ID aus
## dem Namen, new_npc_id), ein Schritt im Verlauf; Änderungen laufen wie beim
## Spawner über commit_row. npc_ids, npc_cells und npc_label lesen „Daten +
## ungespeicherter Stand“, damit ein neuer NPC sofort gewählt, gesetzt und
## beschriftet werden kann. Gesetzt wird ein NPC erst, wenn er eine
## Begrüßung hat (oder Text auf der Startseite in npc_gespraeche.csv).
##
## Seit #179 (W6a-3) prüfen run_table_check und save alle geänderten
## Tabellen gemeinsam (TableSaver.check_tables/save_tables): ein neuer NPC
## und seine Rollen bestehen so auch ungespeichert. add_npc_role,
## remove_npc_role und move_npc_role ändern npc_rollen.csv (je ein Schritt im
## Verlauf); Parameter und Ablehnungstext laufen über commit_row.
## npc_role_rows liest die Rollen eines NPC aus „Daten + ungespeicherter
## Stand“. Die Rolle „questgeber“ bleibt, solange eine Quest den NPC als
## Geber oder Abgabe nennt (quest_users_of_npc).
##
## Seit #181 (W6a-4) legt create_npc einen NPC aus einer Vorlage an
## (NPC_TEMPLATES, Standard „Normaler NPC“): NPC-Zeile und Rollenzeilen in
## einem Schritt. delete_npc löscht einen NPC samt aller Rollenzeilen in
## einem Schritt, ohne Rückfrage; abgelehnt (npc_delete_error, alle Gründe in
## einem Hinweis), solange ein Punkt (npc_point_users), eine Quest
## (quest_users_of_npc) oder eine Gesprächsseite (npc_gespraeche.csv) ihn
## nutzt.

## Bau-Modus ein- oder ausgeschaltet.
signal active_changed(active: bool)
## Einschalten verweigert oder Bau-Modus von außen beendet (Text der Meldung).
signal message_shown(message: String)
## Verfügbarkeit hat sich vielleicht geändert (Sitzung begonnen/beendet).
signal availability_changed
signal tool_registered(tool: BuildTool)
signal active_tool_changed(tool: BuildTool)
## Auswahl geändert (null = keine); node ist der Anker, seit #156 kommt das
## Signal auch, wenn sich nur die Auswahlmenge ändert (get_selection).
signal selection_changed(node: Node3D)
## Speichern beendet (Ergebnis wie save()).
signal saved(report: Dictionary)
## Verlaufsschritt hat eine Eigenschaft gesetzt (#107, z. B. radius).
signal property_applied(zone_path: String, node_path: String, property: String)
## Verlaufsschritt hat eine Tabellenzeile gesetzt (#107).
signal row_applied(table: String, key: String)
## Ergebnis der Datenprüfung (Trockenlauf) hat sich geändert (#107).
signal check_changed
## Verlaufsschritt hat die Wegpunkte eines Spawnbereichs gesetzt (#146).
signal route_applied(zone_path: String, node_path: String)
## Raster ein- oder ausgeschaltet (#155).
signal grid_changed(on: bool)
## Katalog neu eingelesen (#162, z. B. nach „Anlegen“ im Asset-Manager).
signal catalog_reloaded

const TOGGLE_ACTION := &"toggle_build_mode"
## Esc beendet den Bau-Modus (das Spielmenü öffnet dort nicht).
const CANCEL_ACTION := &"game_menu"
const GROUP := &"build_mode"
const TOOLBAR_SCENE := preload("res://scenes/ui/build/build_toolbar.tscn")
## Ebene der Werkzeugleiste, über dem HUD (HudLayer = 1).
const CANVAS_LAYER := 10
const BLOCKED_MESSAGE := "Bau-Modus nur allein im Editor-Start."
const UNDO_ACTION := &"build_undo"
const REDO_ACTION := &"build_redo"
const SAVE_ACTION := &"build_save"
const DELETE_ACTION := &"build_delete"
const DUPLICATE_ACTION := &"build_duplicate"
## Skalieren (#136): + / − (auch Ziffernblock).
const SCALE_UP_ACTION := &"build_scale_up"
const SCALE_DOWN_ACTION := &"build_scale_down"
## Raster ein/aus (#155), Taste G.
const GRID_ACTION := &"build_grid_toggle"
const NOT_SCALABLE := "Skalieren nur für Objekte unter Buildings und Props."
const SCALE_LIMIT := "Größe nur von %s bis %s."
const CLAMPED_TO_ZONE := "An der Gebietsgrenze geklemmt."
const NOT_A_NUMBER := "Keine Zahl: „%s“."
## Sammelknoten für neue Objekte aus dem Katalog (#106).
const PROPS := &"Props"
const CATALOG_DATA: AssetCatalogData = preload("res://data/world/asset_katalog.tres")
const OUTSIDE_ZONES := "Außerhalb aller Gebiete: nichts gesetzt."
const NOT_DELETABLE := "Löschen und Kopieren nur für Objekte unter Buildings und Props, Spawner unter Enemies und NPC-Punkte unter Npcs."
## Spawner (#139).
const ENEMIES := &"Enemies"
const SPAWN_AREA_SCRIPT := "res://scripts/world/enemy_spawn_area.gd"
const SPAWN_AREA_TYPE := "Marker3D"
const NO_COPY_FIXED_POINTS := "Kopieren nur für Bereiche mit Radius, ohne Route."
const GROUP_KEPT := "Gruppe %s bleibt (noch %d %s)."
const GROUP_MISSING := "Gruppe %s fehlt in spawngruppen.csv: nicht kopiert."
const UNKNOWN_ENEMY := "Gegner %s gibt es nicht: nichts gesetzt."
## NPC-Punkte (#164).
const NPCS := &"Npcs"
const NPC_POINT_SCRIPT := "res://scripts/world/npc_spawn_point.gd"
const NPC_POINT_TYPE := "Marker3D"
const UNKNOWN_NPC := "NPC %s gibt es nicht in npcs.csv: nichts gesetzt."
## NPC-Einträge anlegen und ändern (#176).
const NPC_TABLE := "npcs"
const NPC_NAME_NO_ID := "Name braucht mindestens einen Buchstaben oder eine Ziffer."
const NPC_NEEDS_GREETING := "NPC %s braucht zuerst eine Begrüßung: nichts gesetzt."
## Platzhalterfarbe neuer NPCs (Graubox-Grau, im Panel änderbar; keine
## Stilentscheidung).
const NPC_DEFAULT_COLOR := "#808080"
## Rollen der NPCs (#179).
const ROLE_TABLE := "npc_rollen"
const ROLE_QUEST_GIVER := &"questgeber"
const ROLE_MERCHANT := &"haendler"
const ROLE_TRAINER := &"lehrer"
const ROLE_UNKNOWN := "Rolle %s gibt es nicht."
const ROLE_EXISTS := "NPC %s hat die Rolle %s schon."
const ROLE_MISSING := "NPC %s hat die Rolle %s nicht."
const ROLE_NO_MERCHANTS := "Keine Händler in haendler.csv: Rolle haendler nicht hinzugefügt."
const ROLE_NO_CLASSES := "Keine Klasse vorhanden: Rolle lehrer nicht hinzugefügt."
const ROLE_QUEST_KEPT := "Rolle „questgeber“ bleibt: Quest(s) %s nennen den NPC als Geber oder Abgabe."
## Vorlagen beim Anlegen (#181), Reihenfolge = Reihenfolge der Auswahl. Sie
## belegen nur die Rollen vor (Werkzeug-Bequemlichkeit, keine Spieldaten);
## focus = Rolle, deren Parameterauswahl nach dem Anlegen den Fokus bekommt
## ("" = Feld „Begrüßungen“). „Wache“ kommt mit #118.
const NPC_TEMPLATE_DEFAULT := "normal"
const NPC_TEMPLATES: Array[Dictionary] = [
	{"id": "normal", "label": "Normaler NPC", "roles": ["einfach"], "focus": ""},
	{"id": "questgeber", "label": "Questgeber", "roles": ["questgeber"], "focus": ""},
	{"id": "haendler", "label": "Händler", "roles": ["haendler"], "focus": ""},
	{"id": "warenverkaeufer", "label": "Warenverkäufer", "roles": ["haendler"], "focus": "haendler"},
	{"id": "lehrer", "label": "Lehrer", "roles": ["lehrer"], "focus": ""},
]
const NPC_TEMPLATE_UNKNOWN := "Vorlage %s gibt es nicht: nichts angelegt."
const NPC_TEMPLATE_NO_MERCHANTS := "Keine Händler in haendler.csv: nichts angelegt."
const NPC_TEMPLATE_NO_CLASSES := "Keine Klasse vorhanden: nichts angelegt."
## Eintrag löschen (#181): ein Hinweis mit allen Gründen.
const NPC_DELETE_KEPT := "NPC ‚%s‘ bleibt: %s."
const NPC_DELETE_POINTS := "Punkte in %s"
const NPC_DELETE_QUESTS := "Quest(s) %s"
const NPC_DELETE_PAGES := "Gesprächsseiten in npc_gespraeche.csv (zuerst von Hand entfernen)"
const NO_NPC := "Kein NPC vorhanden: nichts gesetzt."
## Buchstaben mit Akzent für IDs aus Namen (ä, ö, ü, ß behandelt
## AssetWrapper.id_from_name).
const ID_LETTERS := {"à": "a", "á": "a", "â": "a", "ã": "a", "å": "a", "æ": "ae", "ç": "c",
		"è": "e", "é": "e", "ê": "e", "ë": "e", "ì": "i", "í": "i", "î": "i", "ï": "i", "ñ": "n",
		"ò": "o", "ó": "o", "ô": "o", "õ": "o", "ø": "o", "œ": "oe", "ù": "u", "ú": "u", "û": "u",
		"ý": "y", "ÿ": "y"}
## Austauschen (#170).
const REPLACE_STEP := "%s → %s (%s)"
const REPLACED := "Ausgetauscht: %s. Höhe prüfen, dann speichern (%s)."
const REPLACE_MISSING := "%s fehlt in %s (Welt und Datei weichen ab): nichts ausgetauscht."
## Kategorie wechseln (#169).
const CATEGORY_CHANGED := "Kategorie gewechselt: %s → %s (%s)."
const CATEGORY_DETAILS := "%s · Verlauf geleert (Sicherung: %s)."
const CATEGORY_RELOAD_HINT := "Wrapper oder Gebiet im Godot-Editor offen? Beim Zurückwechseln „Neu laden“ wählen, sonst schreibt der Editor den alten Pfad zurück."
## So lange steht ein Hinweis (z. B. „außerhalb aller Gebiete“) im Infofeld.
const NOTICE_SECONDS := 5.0
## Strahl gegen das Gelände: Schrittweite und Reichweite in Metern.
const GROUND_RAY_STEP := 1.0
const GROUND_RAY_RANGE := 1500.0
## So lange steht das Speichern-Ergebnis im Infofeld.
const SAVE_REPORT_SECONDS := 10.0
const NOTHING_TO_SAVE := "Nichts zu speichern."
const SAVE_EDITOR_ONLY := "Nicht gespeichert: Speichern nur im Editor-Start."
const EDITOR_RELOAD_HINT := "Falls die Szene im Godot-Editor offen ist: beim Zurückwechseln „Neu laden“ wählen, sonst überschreibt der Editor die Änderung."
const LEAVE_TITLE := "Ungespeicherte Änderungen"
const MESSAGE_DIALOG_SCENE := preload("res://scenes/ui/message_dialog.tscn")
const EDIT_SETTINGS: BuildEditSettings = preload("res://data/world/build_edit.tres")
const ENDED_BY_SESSION_MESSAGE := "Bau-Modus beendet: Eine Sitzung läuft."
## Tabelle der Spawngruppen (#107).
const SPAWN_TABLE := "spawngruppen"
const RESTORED_LINE := "Zurückgespielt: %s (aus der Sicherung)"
const NOTHING_WRITTEN := "Nichts gespeichert: erst die Fehler beheben."
const TABLES_RELOADED := "Tabellen neu geladen: neue Werte gelten ab dem nächsten Erscheinen, Anzahl und Bereiche nach Neustart."
const INPUT_ERRORS_LINE := "Ungültige Eingabe im Spawner-Panel: Speichern gesperrt."
## Dasselbe für das NPC-Panel (#176).
const NPC_INPUT_ERRORS_LINE := "Ungültige Eingabe im NPC-Panel: Speichern gesperrt."
## Quellen ungültiger Eingaben (set_input_errors).
const INPUT_SPAWNER := &"spawner"
const INPUT_NPC := &"npc"
## Werkzeug „Route“ (#146).
const ROUTE_INCOMPLETE_LINE := "Route unvollständig: %s hat 1 Wegpunkt (mindestens 2): Speichern gesperrt."
const ROUTE_MAX_POINTS := "Höchstens %d Wegpunkte je Route."
const ROUTE_TOO_CLOSE := "Wegpunkte brauchen mindestens %s m Abstand zum Nachbarn."
const WAYPOINT_PREFIX := "Wegpunkt"
## Startpose der Flugkamera, falls keine Kamera aktiv ist: 30 m hoch, Blick
## schräg nach unten.
const FALLBACK_POSITION := Vector3(0, 30, 30)
const FALLBACK_PITCH := -0.6

## Prüfungen als Callables, damit Tests sie ersetzen können.
var editor_check: Callable = func() -> bool: return OS.has_feature("editor")
var online_check: Callable = func() -> bool: return Network.is_online()

var _world: Node = null
var _active := false
var _paused_before := false
var _previous_camera: Camera3D = null
var _camera: BuildCamera = null
var _layer: CanvasLayer = null
var _toolbar: BuildToolbar = null
var _tools: Array[BuildTool] = []
var _active_tool: BuildTool = null

## Schrittweiten, Farben der Markierungen (Daten).
var settings: BuildEditSettings = EDIT_SETTINGS
## Datensatz des Asset-Katalogs (#162: Tests und Tour leiten ihn um).
var catalog_data: AssetCatalogData = CATALOG_DATA
## Verlauf (Rückgängig/Wiederholen), bleibt bis zum Verlassen der Welt.
var history := BuildHistory.new()
## Ungespeicherte Änderungen je Gebiet (für W1c/#132).
var changes := BuildChanges.new()
## Schreibt die Änderungen in die Gebiets-Szenen (#132); Tests und die
## Bildschirmfoto-Tour leiten über saver.path_resolver auf Kopien um.
var saver := BuildSaver.new()
## Schreibt Tabellenzeilen (#107); Tests und die Tour leiten über
## table_saver.path_resolver auf Kopien um.
var table_saver := TableSaver.new()

var _overlay: BuildOverlay = null
## Spawner-Panel (#107).
var _spawner_editor: BuildSpawnerEditor = null
## Ergebnisse des Trockenlaufs je Tabelle (#107): Tabelle → Ergebnis von
## TableSaver.check_table.
var _table_checks: Dictionary = {}
## Ungültige Eingaben im Spawner-Panel (#107).
var _input_errors := 0
## Ungültige Eingaben je Panel (#176): {Quelle: Anzahl}.
var _input_error_sources: Dictionary = {}
var _selected: Node3D = null
## Auswahlmenge (#156); _selected ist ihr Anker.
var _multi := BuildMultiSelection.new(self)
var _selectable: Array[Node3D] = []
var _undo_button: Button = null
var _redo_button: Button = null
var _save_button: Button = null
var _save_report: PackedStringArray = []
var _save_report_until_msec := 0
var _leave_dialog: MessageDialog = null
var _leave_callback := Callable()
var _catalog: AssetCatalog = null
## Index „Wo benutzt?“ (#163); null = beim nächsten Aufruf neu lesen.
var _asset_usage: AssetUsage = null
var _thumbnails: AssetThumbnails = null
var _notice := ""
var _notice_until_msec := 0
## Raster (#155): nur diese Sitzung, bleibt bei Werkzeugwechsel und Aus/Ein.
var _grid := false


## Der Bau-Modus der aktuellen Szene oder null (Release-Build, keine Welt).
static func find_in(tree: SceneTree) -> BuildMode:
	return tree.get_first_node_in_group(GROUP) as BuildMode


## Verfügbar nur im Editor-Start und ohne Sitzung.
static func is_available(editor: bool, online: bool) -> bool:
	return editor and not online


## Grund für „gesperrt“ als Text; "" wenn verfügbar.
static func blocked_reason(editor: bool, online: bool) -> String:
	if online:
		return "Eine Sitzung läuft."
	if not editor:
		return "Nur im Editor-Start (Godot-Editor oder „godot --path game“)."
	return ""


func _init() -> void:
	name = "BuildMode"
	process_mode = Node.PROCESS_MODE_ALWAYS


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	_camera = BuildCamera.new()
	add_child(_camera)
	_layer = CanvasLayer.new()
	_layer.name = "BuildLayer"
	_layer.layer = CANVAS_LAYER
	add_child(_layer)
	_toolbar = TOOLBAR_SCENE.instantiate()
	_layer.add_child(_toolbar)
	_toolbar.visible = false
	_toolbar.close_requested.connect(stop)
	_toolbar.tool_selected.connect(select_tool)
	_toolbar.value_handler = set_field_value
	_overlay = BuildOverlay.new()
	_overlay.settings = settings
	_overlay.visible = false
	add_child(_overlay)
	_undo_button = _toolbar.add_action_button(_command_text("Rückgängig", UNDO_ACTION), undo)
	_redo_button = _toolbar.add_action_button(_command_text("Wiederholen", REDO_ACTION), redo)
	_save_button = _toolbar.add_action_button(_command_text("Speichern", SAVE_ACTION), save)
	history.changed.connect(_update_history_buttons)
	changes.changed.connect(_on_changes_changed)
	_update_history_buttons()
	# Rückfrage vor dem Verlassen: eigene Instanz in der BuildLayer, damit sie
	# auch bei ausgeblendetem HUD und nach F12-Aus erscheint.
	_leave_dialog = MESSAGE_DIALOG_SCENE.instantiate()
	_leave_dialog.name = "LeaveDialog"
	_layer.add_child(_leave_dialog)
	_leave_dialog.confirmed.connect(_on_leave_save)
	_leave_dialog.alternative.connect(_on_leave_discard)
	_leave_dialog.cancelled.connect(func() -> void: _leave_callback = Callable())
	_on_changes_changed()
	_spawner_editor = BuildSpawnerEditor.new()
	add_child(_spawner_editor)
	_spawner_editor.setup(self)
	_thumbnails = AssetThumbnails.new()
	_thumbnails.cache_dir = catalog_data.preview_cache_dir
	_thumbnails.size = catalog_data.thumbnail_size
	add_child(_thumbnails)
	Network.players_changed.connect(_on_players_changed)
	# Beschriftung der NPC-Punkte folgt einer geänderten npcs.csv-Zeile (#164,
	# vorbereitet für #176).
	row_applied.connect(func(table: String, _key: String) -> void:
		if table == "npcs":
			_overlay.refresh_marker_labels())


func _exit_tree() -> void:
	# Fenster schließen wieder ohne Rückfrage (die Welt ist weg).
	get_tree().auto_accept_quit = true
	# Welt wird verlassen (Hauptmenü, Spiel beenden): Pause nicht mitnehmen.
	if _active:
		_active = false
		_camera.stop()
		get_tree().paused = _paused_before
		_set_hud_visible(true)


## Welt für Meldungen, HUD und eigene Figur (GameWorld); in Tests null.
func setup(world: Node) -> void:
	_world = world


func is_active() -> bool:
	return _active


func can_start() -> bool:
	return is_available(editor_check.call(), online_check.call())


## Grund für „gesperrt“ oder "".
func get_blocked_reason() -> String:
	return blocked_reason(editor_check.call(), online_check.call())


## Zeile fürs Entwickler-Panel, z. B. „Verfügbar (F12)“ oder „Gesperrt: …“.
func get_status_text() -> String:
	var reason := get_blocked_reason()
	if reason != "":
		return "Gesperrt: %s" % reason
	if _active:
		return "Läuft (%s oder Esc beendet)." % InputLabels.for_action(TOGGLE_ACTION)
	return "Verfügbar (%s), nur allein im Editor-Start." % InputLabels.for_action(TOGGLE_ACTION)


func get_camera() -> BuildCamera:
	return _camera


func get_toolbar() -> BuildToolbar:
	return _toolbar


## Ebene der Werkzeugleiste; Werkzeuge hängen eigene Leisten hier ein
## (z. B. der Katalog, #106).
func get_canvas_layer() -> CanvasLayer:
	return _layer


func toggle() -> void:
	if _active:
		stop()
	else:
		start()


## Schaltet den Bau-Modus ein; false (mit Meldung), wenn er gesperrt ist.
func start() -> bool:
	if _active:
		return true
	if not can_start():
		_show_message(BLOCKED_MESSAGE)
		return false
	var viewport_camera := get_viewport().get_camera_3d()
	_previous_camera = viewport_camera if viewport_camera != _camera else null
	if _previous_camera != null:
		_camera.start_from(_previous_camera.global_transform)
	else:
		_camera.start_from(Transform3D(Basis.from_euler(Vector3(FALLBACK_PITCH, 0.0, 0.0)), FALLBACK_POSITION))
	_camera.make_current()
	_release_game_input()
	_paused_before = get_tree().paused
	get_tree().paused = true
	_toolbar.visible = true
	_active = true
	_selectable = BuildSelection.collect(get_tree())
	_overlay.show_markers(_selectable)
	_overlay.show_spawn_areas(_selectable)
	_overlay.visible = true
	if _active_tool != null:
		_active_tool.activate()
	_update_info()
	active_changed.emit(true)
	return true


## Schaltet den Bau-Modus aus: vorherige Kamera, Welt läuft weiter. message
## erscheint danach oben in der Mitte (z. B. beim Ende durch eine Sitzung).
func stop(message := "") -> void:
	if not _active:
		return
	if _active_tool != null:
		_active_tool.deactivate()
	select_node(null)
	_active = false
	_overlay.clear_markers()
	_overlay.clear_spawn_areas()
	_overlay.visible = false
	_selectable.clear()
	_camera.stop()
	_camera.current = false
	if is_instance_valid(_previous_camera) and _previous_camera.is_inside_tree():
		_previous_camera.make_current()
	_previous_camera = null
	get_tree().paused = _paused_before
	_toolbar.visible = false
	_set_hud_visible(true)
	active_changed.emit(false)
	if message == "" and changes.has_dirty():
		message = unsaved_message()
	if message != "":
		_show_message(message)


# --- Werkzeuge -----------------------------------------------------------------

## Werkzeug anmelden: bekommt einen Button in der Werkzeugleiste. Das erste
## angemeldete Werkzeug ist gleich gewählt.
func register_tool(tool: BuildTool) -> void:
	if tool == null or tool.tool_id == &"" or get_tool(tool.tool_id) != null:
		push_warning("BuildMode: Werkzeug ohne oder mit doppelter Kennung „%s“." % (tool.tool_id if tool != null else &""))
		return
	tool.build_mode = self
	if tool.name == "" or tool.name.begins_with("@"):
		tool.name = String(tool.tool_id).to_pascal_case()
	add_child(tool)
	_tools.append(tool)
	_toolbar.add_tool_button(tool.tool_id, tool.title)
	tool_registered.emit(tool)
	if _active_tool == null:
		select_tool(tool.tool_id)


func get_tools() -> Array[BuildTool]:
	return _tools


func get_tool(tool_id: StringName) -> BuildTool:
	for tool in _tools:
		if tool.tool_id == tool_id:
			return tool
	return null


func get_active_tool() -> BuildTool:
	return _active_tool


## Werkzeug wählen (auch aus der Werkzeugleiste).
func select_tool(tool_id: StringName) -> void:
	var tool := get_tool(tool_id)
	if tool == null or tool == _active_tool:
		_toolbar.set_active_tool(_active_tool.tool_id if _active_tool != null else &"")
		return
	if _active_tool != null and _active:
		_active_tool.deactivate()
	_active_tool = tool
	# Mehrfachauswahl nur im Werkzeug „Auswahl“ (#156): sonst bleibt der Anker.
	if is_multi_selected() and not _allows_multi():
		select_node(get_selected())
	if _active:
		tool.activate()
	_toolbar.set_active_tool(tool_id)
	active_tool_changed.emit(tool)


# --- Eingabe und Ablauf ----------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	# Offene Rückfrage: Tasten gehören dem Dialog.
	if _leave_dialog != null and _leave_dialog.visible:
		return
	if event.is_action_pressed(TOGGLE_ACTION) and not event.is_echo():
		toggle()
		get_viewport().set_input_as_handled()
		return
	if not _active:
		return
	# Tippen in ein Textfeld (#136: Zahlenfeld, Suchfeld des Katalogs):
	# Tasten ohne Strg (Pfeile, R, +/−, Entf) wirken nicht auf die Welt.
	if event is InputEventKey and not (event as InputEventKey).is_command_or_control_pressed() \
			and _typing_focus() and not event.is_action_pressed(CANCEL_ACTION):
		return
	if event.is_action_pressed(CANCEL_ACTION) and not event.is_echo():
		if _active_tool == null or not _active_tool.handle_cancel():
			stop()
		get_viewport().set_input_as_handled()
		return
	# Strg+Umschalt+Z passt auch auf „Strg+Z“ (Zusatztasten); daher genau prüfen.
	if event.is_action_pressed(REDO_ACTION, true, true):
		redo()
		_camera.block_actions_for(event)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(UNDO_ACTION, true, true):
		undo()
		_camera.block_actions_for(event)
		get_viewport().set_input_as_handled()
		return
	# Strg+S: S ist zugleich „zurück fliegen“ und bleibt bis zum Loslassen gesperrt.
	if event.is_action_pressed(SAVE_ACTION, false, true):
		save()
		_camera.block_actions_for(event)
		get_viewport().set_input_as_handled()
		return
	# Strg+D (#106): D ist zugleich „nach rechts fliegen“.
	if event.is_action_pressed(DUPLICATE_ACTION, false, true):
		duplicate_selected()
		_camera.block_actions_for(event)
		get_viewport().set_input_as_handled()
		return
	# + / − (#136): Größe des ausgewählten Objekts, in allen Werkzeugen.
	if event.is_action_pressed(SCALE_UP_ACTION, true) or event.is_action_pressed(SCALE_DOWN_ACTION, true):
		scale_selected(1 if event.is_action_pressed(SCALE_UP_ACTION, true) else -1)
		get_viewport().set_input_as_handled()
		return
	# G (#155): Raster ein/aus, in allen Werkzeugen.
	if event.is_action_pressed(GRID_ACTION, false, true):
		toggle_grid()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(DELETE_ACTION, false, true):
		# Seit #146 darf das Werkzeug zuerst (Wegpunkt löschen).
		if _active_tool == null or not _active_tool.handle_delete():
			delete_selected()
		get_viewport().set_input_as_handled()
		return
	# Klick in die Welt: Suchfeld des Katalogs verliert den Fokus.
	if event is InputEventMouseButton and event.pressed:
		get_viewport().gui_release_focus()
	if _active_tool != null and _active_tool.handle_input(event):
		get_viewport().set_input_as_handled()
		return
	if _camera.handle_input(event):
		get_viewport().set_input_as_handled()


## Hat ein Textfeld den Fokus (LineEdit, seit #176 auch das mehrzeilige
## Feld der Begrüßungen)?
func _typing_focus() -> bool:
	var focus := get_viewport().gui_get_focus_owner()
	return focus is LineEdit or focus is TextEdit


func _process(_delta: float) -> void:
	if not _active:
		return
	# Sicherheitsnetz zu players_changed: nie im Bau-Modus mit Sitzung.
	if online_check.call():
		stop(ENDED_BY_SESSION_MESSAGE)
		return
	_update_info()


func _on_players_changed() -> void:
	if _active and online_check.call():
		stop(ENDED_BY_SESSION_MESSAGE)
	availability_changed.emit()


## Infofeld: Kameraposition, Tempo, gewähltes Werkzeug und dessen Zeile.
func info_text() -> String:
	var sections := info_sections()
	var lines: PackedStringArray = sections["head"]
	if sections["values"] != "":
		lines.append(sections["values"])
	lines.append_array(sections["tail"])
	return "\n".join(lines)


## Infofeld in drei Teilen (#136): {"head": Zeilen bis zur Auswahlzeile,
## "values": Zeile „X … · Z … · Drehung … · Größe …“ (ohne Auswahl ""),
## "tail": die übrigen Zeilen}. In der Werkzeugleiste steht an der Stelle
## von "values" das Zahlenfeld.
func info_sections() -> Dictionary:
	var p := _camera.global_position if _camera.is_inside_tree() else _camera.position
	var lines: PackedStringArray = ["Kamera: %s / %s / %s · Blick %d° · Tempo %s m/s" % [
			StatFormat.number(p.x, 1), StatFormat.number(p.y, 1), StatFormat.number(p.z, 1),
			roundi(rad_to_deg(_camera.yaw)), StatFormat.number(_camera.speed, 1)]]
	if _grid:
		lines[0] = lines[0] + " · " + grid_text()
	if _active_tool != null:
		var tool_info := _active_tool.get_info_text()
		lines.append("Werkzeug: %s%s" % [_active_tool.title, " · " + tool_info if tool_info != "" else ""])
	var head := lines
	var values := ""
	lines = PackedStringArray()
	if is_multi_selected():
		# Gruppe (#156): Auswahlzeile, keine Wertzeile, nur Gruppenbefehle.
		var group_lines := _multi.describe()
		head.append(group_lines[0])
		lines.append_array(group_lines.slice(1))
	elif get_selected() != null:
		var described := BuildSelection.describe(_selected)
		head.append(described[0])
		values = described[1]
		lines.append_array(described.slice(2))
		# Im Werkzeug „Route“ (#146) löscht Entf Wegpunkte, nicht den Spawner.
		if _active_tool is BuildRouteTool:
			pass
		elif BuildSelection.can_duplicate(_selected):
			var keys := "%s löscht · %s kopiert" % [InputLabels.shortcut_for_action(DELETE_ACTION),
					InputLabels.shortcut_for_action(DUPLICATE_ACTION)]
			# Skalieren (#136).
			if BuildSelection.can_scale(_selected):
				keys += " · %s/%s Größe" % [InputLabels.shortcut_for_action(SCALE_UP_ACTION),
						InputLabels.shortcut_for_action(SCALE_DOWN_ACTION)]
			lines.append(keys)
		elif BuildSelection.can_delete(_selected):
			lines.append("%s löscht · %s" % [InputLabels.shortcut_for_action(DELETE_ACTION), NO_COPY_FIXED_POINTS])
	if _notice != "" and Time.get_ticks_msec() < _notice_until_msec:
		lines.append(_notice)
	lines.append_array(get_check_lines())
	if changes.has_dirty():
		lines.append(unsaved_text())
	lines.append_array(get_save_report())
	return {"head": head, "values": values, "tail": lines}


func _update_info() -> void:
	var sections := info_sections()
	_toolbar.set_info("\n".join(sections["head"]), "\n".join(sections["tail"]))
	# Zahlenfeld (#136): nur bei Auswahl; „Größe“ nur bei skalierbaren Objekten bedienbar.
	# Bei Gruppen (#156) aus.
	var node := get_selected() if not is_multi_selected() else null
	_toolbar.set_values(BuildSelection.value_texts(node) if node != null else {},
			node != null and BuildSelection.can_scale(node))


## Wert aus dem Zahlenfeld übernehmen (#136): field ist &"x", &"z", &"yaw"
## (Grad) oder &"scale", text die Eingabe (Komma oder Punkt, „−“ oder „-“).
## X/Z werden wie beim Ziehen an die Gebietsgrenze geklemmt, die Größe auf
## scale_min … scale_max (jeweils mit Hinweis). Ein Schritt im Verlauf.
## Rückgabe: "" (übernommen oder unverändert) oder die Fehlermeldung (auch
## als Hinweis im Infofeld).
func set_field_value(field: StringName, text: String) -> String:
	var node := get_selected()
	if node == null or is_multi_selected():
		return ""
	var number: Variant = BuildSelection.parse_number(text)
	if number == null or not is_finite(number):
		return _field_error(NOT_A_NUMBER % text.strip_edges())
	var before := BuildSelection.get_value(node)
	var after := before.duplicate()
	match field:
		&"x", &"z":
			after[String(field)] = float(number)
			var world := BuildSelection.local_to_world_xz(node, Vector2(after["x"], after["z"]))
			var zone := BuildSelection.zone_of(node)
			if zone != null and not _rect_contains(zone.get_rect(), world):
				var local := BuildSelection.world_to_local_xz(node, BuildSelection.clamp_to_rect(zone.get_rect(), world))
				after["x"] = local.x
				after["z"] = local.y
				show_notice(CLAMPED_TO_ZONE)
		&"yaw":
			after["yaw"] = wrapf(deg_to_rad(float(number)), -PI, PI)
		&"scale":
			if not BuildSelection.can_scale(node):
				return _field_error(NOT_SCALABLE)
			after["scale"] = clamp_scale(float(number))
			if absf(float(after["scale"]) - float(number)) > BuildChanges.EPSILON:
				show_notice(scale_limit_text())
		_:
			return ""
	# Ein neuer Wert beginnt einen eigenen Schritt (keine Zusammenfassung mit Tasten).
	history.break_merge()
	commit_value(node, before, after)
	_update_info()
	return ""


func _field_error(message: String) -> String:
	show_notice(message)
	return message


func _show_message(message: String) -> void:
	message_shown.emit(message)
	if _world != null and _world.has_method(&"show_error"):
		_world.show_error(message)


## HUD-Fenster schließen, Textfokus lösen, gehaltene Maustasten der Figur
## loslassen (sonst bliebe der Zeiger gefangen).
func _release_game_input() -> void:
	get_viewport().gui_release_focus()
	if _world == null:
		return
	if _world.has_method(&"get_hud"):
		var hud: Hud = _world.get_hud()
		if hud != null:
			hud.close_all_windows()
	if _world.has_method(&"get_local_player"):
		var player: PlayerCharacter = _world.get_local_player()
		var input := player.get_node_or_null(^"PlayerInput") as PlayerInput if player != null else null
		if input != null:
			input.release_mouse_buttons()
	_set_hud_visible(false)


func _set_hud_visible(on: bool) -> void:
	if _world != null and _world.has_method(&"set_hud_visible"):
		_world.set_hud_visible(on)


# --- Auswahl (#131) --------------------------------------------------------------

## Anker der Auswahl (bei einem Objekt: das Objekt) oder null.
func get_selected() -> Node3D:
	return _selected if is_instance_valid(_selected) else null


## Auswahlmenge (#156) in der Reihenfolge der Wahl; leer = keine Auswahl.
func get_selection() -> Array[Node3D]:
	return _multi.get_nodes()


## Mehr als ein Objekt gewählt (#156)?
func is_multi_selected() -> bool:
	return _multi.size() > 1


## node auswählen (null oder nicht auswählbar = Auswahl aufheben). Ersetzt
## eine Mehrfachauswahl.
func select_node(node: Node3D) -> void:
	if node != null and not BuildSelection.is_selectable(node):
		node = null
	var nodes: Array[Node3D] = []
	if node != null:
		nodes.append(node)
	select_nodes(nodes, node)


## Auswahlmenge setzen (#156); anchor = Anker (null oder nicht in nodes: das
## letzte). Außerhalb des Werkzeugs „Auswahl“ bleibt nur der Anker.
func select_nodes(nodes: Array[Node3D], anchor: Node3D = null) -> void:
	var before := get_selection()
	var before_anchor := get_selected()
	_multi.set_nodes(nodes)
	var chosen := _multi.get_nodes()
	if anchor == null or not chosen.has(anchor):
		anchor = chosen.back() if not chosen.is_empty() else null
	if chosen.size() > 1 and not _allows_multi():
		_multi.set_nodes([anchor])
		chosen = _multi.get_nodes()
	_selected = anchor
	if chosen == before and anchor == before_anchor:
		return
	_update_overlay_selection()
	selection_changed.emit(anchor)
	_update_info()


## Umschalt+Klick (#156): node zur Auswahl hinzufügen (wird Anker) bzw.
## herausnehmen.
func toggle_selected(node: Node3D) -> void:
	if node == null or not BuildSelection.is_selectable(node):
		return
	var nodes := get_selection()
	if nodes.has(node):
		nodes.erase(node)
		var anchor := get_selected()
		select_nodes(nodes, anchor if anchor != node else null)
	else:
		nodes.append(node)
		select_nodes(nodes, node)


## Anker innerhalb der Auswahl wechseln (#156, Drücken auf ein gewähltes
## Objekt einer Gruppe), ohne die Menge zu ändern.
func set_anchor(node: Node3D) -> void:
	if node == null or not _multi.has(node) or node == get_selected():
		return
	_selected = node
	_update_overlay_selection()
	selection_changed.emit(node)
	_update_info()


## Auswählbare Objekte, deren Weltposition im Bildschirmrechteck rect liegt
## (Aufziehrahmen, #156).
func nodes_in_screen_rect(rect: Rect2) -> Array[Node3D]:
	return BuildMultiSelection.nodes_in_rect(get_selectable_nodes(), get_viewport().get_camera_3d(), rect.abs())


func get_multi_selection() -> BuildMultiSelection:
	return _multi


## Mehrfachauswahl erlaubt: nur im Werkzeug „Auswahl“ (ohne Werkzeug, z. B.
## in Tests, auch).
func _allows_multi() -> bool:
	return _active_tool == null or _active_tool is BuildSelectTool


func _update_overlay_selection() -> void:
	if _overlay == null:
		return
	if is_multi_selected():
		_overlay.set_group(get_selection())
	else:
		_overlay.set_selected(get_selected())


func clear_selection() -> void:
	select_node(null)


func get_spawner_editor() -> BuildSpawnerEditor:
	return _spawner_editor


func get_overlay() -> BuildOverlay:
	return _overlay


## Auswählbare Knoten (beim Einschalten gesammelt, sonst neu).
func get_selectable_nodes() -> Array[Node3D]:
	return _selectable if _active else BuildSelection.collect(get_tree())


## Objekt unter dem Bildschirmpunkt oder null.
func pick_at(screen_position: Vector2) -> Node3D:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return null
	return BuildSelection.pick(get_selectable_nodes(), camera.project_ray_origin(screen_position),
			camera.project_ray_normal(screen_position), settings)


## Wo der Strahl durch den Bildschirmpunkt die Hüllbox von node trifft
## (sonst die Position des Knotens).
func ray_hit_box(screen_position: Vector2, node: Node3D) -> Vector3:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		var hit: Variant = BuildSelection.pick_box(node, settings).intersects_ray(
				camera.project_ray_origin(screen_position), camera.project_ray_normal(screen_position))
		if hit != null:
			return hit
	return node.global_position


## Trifft der Strahl durch den Bildschirmpunkt die Box (Welt)? (#107)
func ray_hits_box(screen_position: Vector2, box: AABB) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	return box.intersects_ray(camera.project_ray_origin(screen_position),
			camera.project_ray_normal(screen_position)) != null


## Schnittpunkt des Strahls mit der waagerechten Ebene auf height oder null.
func ray_on_plane(screen_position: Vector2, height: float) -> Variant:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return null
	return Plane(Vector3.UP, height).intersects_ray(camera.project_ray_origin(screen_position),
			camera.project_ray_normal(screen_position))


# --- Bewegen (#131) ----------------------------------------------------------------

## Wert sofort setzen, ohne Verlaufseintrag (Vorschau beim Ziehen, Abbruch).
func preview_value(node: Node3D, value: Dictionary) -> void:
	BuildSelection.apply_value(node, value)
	_update_info()


## Änderung von before nach after als Schritt im Verlauf (setzt after).
## merge: Tastenfolgen auf dasselbe Objekt zusammenfassen (< 1 s).
func commit_value(node: Node3D, before: Dictionary, after: Dictionary, merge := false) -> void:
	if not BuildSelection.is_selectable(node):
		return
	if BuildChanges.values_equal(before, after):
		BuildSelection.apply_value(node, before)
		return
	var zone_path := BuildSelection.zone_path_of(node)
	var node_path := BuildSelection.node_path_of(node)
	changes.note_base(zone_path, node_path, before)
	# Nur die Größe geändert (#136): „… skalieren“.
	var moved := not BuildChanges.values_equal(before, BuildChanges.make_value(after["x"], after["z"], after["yaw"]))
	history.add_step(("%s bewegen" if moved else "%s skalieren") % node.name,
			apply_transform_value.bind(zone_path, node_path, after),
			apply_transform_value.bind(zone_path, node_path, before),
			"%s|%s" % [zone_path, node_path] if merge else "")


## Ausgewähltes Objekt um einen Schritt verschieben; direction relativ zur
## Kamera (x rechts, y vorwärts), gerastet auf die nächste Weltachse. Ein
## Schritt über die Gebietsgrenze hinaus wird ignoriert (false). Bei
## eingeschaltetem Raster (#155) springt das Objekt in Pfeilrichtung zum
## nächsten Rasterpunkt (strikt voraus); die andere Achse bleibt.
## Seit #156 verschiebt es eine Gruppe: Ziel des Ankers wie hier, alle
## anderen mit demselben Versatz (BuildMultiSelection.nudge).
func nudge_selected(direction: Vector2) -> bool:
	var node := get_selected()
	if node == null or direction == Vector2.ZERO:
		return false
	if is_multi_selected():
		return _multi.nudge(direction)
	var target := nudge_target(node, direction)
	var zone := BuildSelection.zone_of(node)
	if zone != null and not _rect_contains(zone.get_rect(), target):
		return false
	commit_value(node, BuildSelection.get_value(node), BuildSelection.value_at_world(node, target), true)
	return true


## Welt-XZ, auf die ein Pfeiltasten-Schritt node bringt (ohne Gebietsgrenze):
## settings.nudge_step entlang der Kamera-Achse bzw. bei Raster (#155) der
## nächste Rasterpunkt in Pfeilrichtung; die andere Achse bleibt.
func nudge_target(node: Node3D, direction: Vector2) -> Vector2:
	var forward := camera_forward_axis()
	var right := Vector2(-forward.y, forward.x)
	var axis := right * direction.x + forward * direction.y
	var here := Vector2(node.global_position.x, node.global_position.z)
	if _grid:
		return Vector2(BuildSelection.grid_next(here.x, axis.x, settings.grid_step),
				BuildSelection.grid_next(here.y, axis.y, settings.grid_step))
	return here + axis * settings.nudge_step


## Ausgewähltes Objekt um steps Drehschritte drehen (positiv = nach rechts,
## im Uhrzeigersinn von oben gesehen), relativ zur vorhandenen Drehung.
## Seit #159 dreht es eine Gruppe um ihren Mittelpunkt (BuildMultiSelection.rotate).
func rotate_selected(steps: int) -> bool:
	var node := get_selected()
	if node == null or steps == 0:
		return false
	if is_multi_selected():
		return _multi.rotate(steps)
	var before := BuildSelection.get_value(node)
	var after := before.duplicate()
	after["yaw"] = wrapf(float(before["yaw"]) - steps * deg_to_rad(settings.rotate_step_deg), -PI, PI)
	commit_value(node, before, after, true)
	return true


## Ausgewähltes Objekt um steps Schritte (settings.scale_step) größer
## (positiv) bzw. kleiner machen (#136), gleichmäßig, auf scale_min …
## scale_max begrenzt. Eine ungleichmäßige Skalierung wird dabei auf ihren
## Mittelwert ± Schritt vereinheitlicht. Tastenfolgen auf dasselbe Objekt
## werden ein Schritt im Verlauf (wie Pfeiltasten und R). false (mit
## Hinweis) bei Objekten, die nicht skaliert werden dürfen, und an der Grenze.
## Seit #159 skaliert es eine Gruppe um ihren Mittelpunkt (BuildMultiSelection.scale).
func scale_selected(steps: int) -> bool:
	var node := get_selected()
	if node == null or steps == 0:
		return false
	if is_multi_selected():
		return _multi.scale(steps)
	if not BuildSelection.can_scale(node):
		show_notice(NOT_SCALABLE)
		return false
	var before := BuildSelection.get_value(node)
	var current := float(before["scale"])
	var target := clamp_scale(snappedf(current + steps * settings.scale_step, 0.0001))
	if absf(target - current) <= BuildChanges.EPSILON:
		show_notice(scale_limit_text())
		return false
	var after := before.duplicate()
	after["scale"] = target
	commit_value(node, before, after, true)
	return true


# --- Raster (#155) ------------------------------------------------------------

func is_grid_on() -> bool:
	return _grid


## Raster ein- oder ausschalten (nur diese Sitzung).
func set_grid(on: bool) -> void:
	if _grid == on:
		return
	_grid = on
	grid_changed.emit(on)
	if _active:
		_update_info()


func toggle_grid() -> void:
	set_grid(not _grid)


## „Raster 1 m“ (Teil der Kamerazeile im Infofeld, solange das Raster an ist).
func grid_text() -> String:
	return "Raster %s m" % grid_step_text()


## Rasterschritt als Zahl, z. B. „1“ oder „0,5“.
func grid_step_text() -> String:
	var step := settings.grid_step
	return StatFormat.number(step, 0 if is_equal_approx(step, roundf(step)) else 1)


## Welt-XZ auf das Raster, wenn es an ist (sonst unverändert).
func grid_snap(world_xz: Vector2) -> Vector2:
	return BuildSelection.snap_to_grid(world_xz, settings.grid_step) if _grid else world_xz


## „Größe nur von 0,25 bis 4,00.“
func scale_limit_text() -> String:
	return SCALE_LIMIT % [BuildSelection.format_fixed(settings.scale_min, 2),
			BuildSelection.format_fixed(settings.scale_max, 2)]


## Blickrichtung der aktiven Kamera, auf die nächste Weltachse gerastet
## (Welt-XZ, z. B. (0, −1) = Blick nach −Z).
func camera_forward_axis() -> Vector2:
	var camera := get_viewport().get_camera_3d()
	var forward := -camera.global_basis.z if camera != null else Vector3.FORWARD
	if absf(forward.x) > absf(forward.z):
		return Vector2(signf(forward.x), 0.0)
	return Vector2(0.0, 1.0 if forward.z > 0.0 else -1.0)


## Verlaufsschritt anwenden (auch bei Rückgängig/Wiederholen): Knoten über
## Gebiets-Szene und Knotenpfad suchen, Wert setzen, als ungespeichert
## merken und auswählen (die Kamera bleibt, wo sie ist).
func apply_transform_value(zone_path: String, node_path: String, value: Dictionary) -> void:
	var node := _set_transform_value(zone_path, node_path, value)
	if node == null:
		return
	if _active:
		select_node(node)
	_update_info()


## Gruppenschritt (#156, auch Rückgängig/Wiederholen): entries =
## [{"zone_path", "node_path", "value"}]; alle Werte setzen, als
## ungespeichert merken und die Gruppe wählen (Anker entries[anchor_index]).
func apply_group_values(entries: Array[Dictionary], anchor_index := 0) -> void:
	var nodes: Array[Node3D] = []
	var anchor: Node3D = null
	for i in entries.size():
		var entry := entries[i]
		var node := _set_transform_value(entry["zone_path"], entry["node_path"], entry["value"])
		if node == null:
			continue
		nodes.append(node)
		if i == anchor_index:
			anchor = node
	if _active:
		select_nodes(nodes, anchor)
	_update_info()


## Wert setzen und als ungespeichert merken; der Knoten oder null.
func _set_transform_value(zone_path: String, node_path: String, value: Dictionary) -> Node3D:
	var node := find_zone_node(zone_path, node_path)
	if node == null:
		push_warning("BuildMode: Knoten %s in %s nicht gefunden." % [node_path, zone_path])
		return null
	changes.note_base(zone_path, node_path, BuildSelection.get_value(node))
	BuildSelection.apply_value(node, value)
	changes.set_value(zone_path, node_path, value)
	changes.set_added_transform(zone_path, node_path, node.transform)
	return node


## Knoten über Gebiets-Szene und Knotenpfad oder null.
func find_zone_node(zone_path: String, node_path: String) -> Node3D:
	for zone in get_tree().get_nodes_in_group(WorldZone.GROUP):
		if zone.scene_file_path == zone_path:
			return zone.get_node_or_null(NodePath(node_path)) as Node3D
	return null


# --- Eigenschaften und Tabellenzeilen (#107) ------------------------------------------

## Standardwert einer Skript-Eigenschaft (gilt, wenn ihre Zeile in der Datei
## fehlt), z. B. radius = 6 bei EnemySpawnArea.
static func property_default(node: Node, property: String) -> Variant:
	var script := node.get_script() as Script
	if script != null:
		var value: Variant = script.get_property_default_value(StringName(property))
		if value != null:
			return value
	return node.get(property)


## Eigenschaft sofort setzen, ohne Verlaufseintrag (Vorschau beim Ziehen).
func preview_property(node: Node3D, property: String, value: Variant) -> void:
	node.set(property, value)
	_update_info()


## Änderung einer Eigenschaft von before nach after als Schritt im Verlauf.
func commit_property(node: Node3D, property: String, before: Variant, after: Variant, merge := false) -> void:
	if not BuildSelection.is_selectable(node):
		return
	if BuildChanges.property_values_equal(before, after):
		node.set(property, before)
		return
	var zone_path := BuildSelection.zone_path_of(node)
	var node_path := BuildSelection.node_path_of(node)
	changes.note_property_base(zone_path, node_path, property, before, property_default(node, property))
	history.add_step("%s: %s ändern" % [node.name, property],
			apply_property_value.bind(zone_path, node_path, property, after),
			apply_property_value.bind(zone_path, node_path, property, before),
			"%s|%s|%s" % [zone_path, node_path, property] if merge else "")


## Verlaufsschritt: Eigenschaft setzen, als ungespeichert merken, Knoten
## auswählen.
func apply_property_value(zone_path: String, node_path: String, property: String, value: Variant) -> void:
	var node := find_zone_node(zone_path, node_path)
	if node == null:
		push_warning("BuildMode: Knoten %s in %s nicht gefunden." % [node_path, zone_path])
		return
	changes.note_property_base(zone_path, node_path, property, node.get(property), property_default(node, property))
	node.set(property, value)
	changes.set_property(zone_path, node_path, property, value)
	if _active:
		select_node(node)
		# Laufweise (#146): Rundlauf hat eine Strecke mehr.
		if node is EnemySpawnArea:
			_refresh_spawn_overlay()
	property_applied.emit(zone_path, node_path, property)
	_update_info()


## Zellen einer Zeile, wie sie in den Daten stehen ({Spalte: Text}, alle
## Spalten des Schemas); {} wenn es die Zeile nicht gibt.
func data_row_cells(table: String, key: String) -> Dictionary:
	var schema := table_saver.load_schema(table)
	var row := Data.row(table, key)
	if schema == null or row == null:
		return {}
	var cells := {}
	for column in schema.columns:
		cells[column.name] = TableTextPatcher.row_text(row, column)
	return cells


## Aktuelle Zellen einer Zeile (ungespeicherter Stand oder Daten; {} wenn
## sie gelöscht wird, #139).
func current_row_cells(table: String, key: String) -> Dictionary:
	if changes.is_row_removed(table, key):
		return {}
	var cells := changes.get_row(table, key)
	return cells if not cells.is_empty() else data_row_cells(table, key)


## Zellen einer Zeile ändern (after: {Spalte: Text}, nur die geänderten oder
## alle) als Schritt im Verlauf. Die Texte sind schon geprüft und in
## Tabellen-Schreibweise (TableTextPatcher.normalize).
func commit_row(table: String, key: String, after: Dictionary) -> void:
	var before := current_row_cells(table, key)
	if before.is_empty():
		return
	var changed := false
	for column: String in after:
		if str(after[column]) != str(before.get(column, "")):
			changed = true
	if not changed:
		return
	var target := before.duplicate()
	target.merge(after, true)
	changes.note_row_base(table, key, data_row_cells(table, key))
	history.add_step("%s: %s ändern" % [table, key], apply_row_value.bind(table, key, target),
			apply_row_value.bind(table, key, before))


## Verlaufsschritt: Zeile setzen, Prüfung neu, einen Spawnbereich der Gruppe
## auswählen (falls die Auswahl nicht schon einer ist).
func apply_row_value(table: String, key: String, cells: Dictionary) -> void:
	changes.note_row_base(table, key, data_row_cells(table, key))
	changes.set_row(table, key, cells)
	run_table_check(table)
	if _active and table == SPAWN_TABLE:
		var selected := get_selected() as EnemySpawnArea
		if selected == null or String(selected.spawn_group) != key:
			var areas := spawn_areas_of(key)
			if not areas.is_empty():
				select_node(areas[0])
	row_applied.emit(table, key)
	_update_info()


## Auswählbare Spawnbereiche aller Gebiete, die die Spawngruppe key nutzen.
func spawn_areas_of(key: String) -> Array[EnemySpawnArea]:
	var result: Array[EnemySpawnArea] = []
	for node in get_selectable_nodes():
		if node is EnemySpawnArea and String((node as EnemySpawnArea).spawn_group) == key:
			result.append(node)
	return result


## Datenprüfung als Trockenlauf: patcht die Dateien im Speicher und lädt sie
## mit allen Tabellen. Seit #179 (W6a-3) immer alle Tabellen mit Änderungen
## gemeinsam (TableSaver.check_tables), damit z. B. Rollen eines neuen NPC
## bestehen; table bleibt der Kompatibilität wegen (Aufrufer nennen die
## Tabelle, die sie geändert haben). Tabellen ohne Änderung fallen heraus.
func run_table_check(_table := "") -> void:
	var tables := changes.get_dirty_tables()
	_table_checks.clear()
	if not tables.is_empty():
		var checked := table_saver.check_tables(_table_specs(tables))
		for name in tables:
			_table_checks[name] = checked["tables"][name]
	_on_changes_changed()
	check_changed.emit()


## Änderungen der Tabellen für TableSaver.check_tables/save_tables (#179).
func _table_specs(tables: PackedStringArray) -> Array:
	var specs: Array = []
	for name in tables:
		specs.append({"table": name, "changes": changes.get_table_changes(name),
				"added": changes.get_table_added(name), "removed": changes.get_table_removed(name)})
	return specs


## Fehler der letzten Prüfung (DataError aus der Ladeprüfung) über alle
## Tabellen.
func get_check_errors() -> Array[DataError]:
	var result: Array[DataError] = []
	for name: String in _table_checks:
		for e: DataError in _table_checks[name].get("errors", []):
			result.append(e)
	return result


## Fehler der letzten Prüfung in der Zeile key von table, je Spalte
## ({Spalte: Meldung}); Fehler ohne Spalte stehen unter "".
func get_row_check_errors(table: String, key: String) -> Dictionary:
	var result := {}
	var check: Dictionary = _table_checks.get(table, {})
	var line := int(check.get("key_lines", {}).get(key, -1))
	if line < 0:
		return result
	for e: DataError in check.get("errors", []):
		if e.line == line and e.file.get_file().get_basename() == table:
			var column := e.column
			result[column] = e.message if not result.has(column) else "%s; %s" % [result[column], e.message]
	return result


## Zeilen fürs Infofeld: Fehler der Prüfung, sonst Warnungen der geänderten
## Zeilen.
func get_check_lines() -> PackedStringArray:
	var lines := PackedStringArray()
	for name: String in _table_checks:
		var result: Dictionary = _table_checks[name]
		if not result["ok"]:
			lines.append("Prüfung %s.csv: %s" % [name, result["error"]])
		for warning: String in result.get("warnings", PackedStringArray()):
			lines.append("Warnung: %s" % warning)
	lines.append_array(_input_error_lines())
	for entry: Dictionary in changes.get_incomplete_routes():
		lines.append(ROUTE_INCOMPLETE_LINE % entry["node_path"])
	return lines


## Prüfung ohne Fehler und keine ungültige Eingabe.
func is_check_ok() -> bool:
	if _input_errors > 0:
		return false
	if not changes.get_incomplete_routes().is_empty():
		return false
	for name: String in _table_checks:
		if not _table_checks[name]["ok"]:
			return false
	return true


## Ungültige (nicht übernommene) Eingaben eines Panels melden (source:
## INPUT_SPAWNER oder seit #176 INPUT_NPC); solange es welche gibt, ist
## Speichern gesperrt.
func set_input_errors(count: int, source: StringName = INPUT_SPAWNER) -> void:
	if int(_input_error_sources.get(source, 0)) == count:
		return
	_input_error_sources[source] = count
	var total := 0
	for key: StringName in _input_error_sources:
		total += int(_input_error_sources[key])
	_input_errors = total
	_on_changes_changed()
	check_changed.emit()
	_update_info()


## Zeilen „Ungültige Eingabe im …-Panel“ je Panel mit Eingabefehlern.
func _input_error_lines() -> PackedStringArray:
	var lines := PackedStringArray()
	if int(_input_error_sources.get(INPUT_SPAWNER, 0)) > 0:
		lines.append(INPUT_ERRORS_LINE)
	if int(_input_error_sources.get(INPUT_NPC, 0)) > 0:
		lines.append(NPC_INPUT_ERRORS_LINE)
	return lines


func get_input_errors() -> int:
	return _input_errors


# --- Setzen, Löschen, Kopieren (#106) ------------------------------------------------

## Asset-Katalog (beim ersten Aufruf eingelesen).
func get_catalog() -> AssetCatalog:
	if _catalog == null:
		_catalog = AssetCatalog.scan(catalog_data)
	return _catalog


## Katalog neu einlesen (#162: neue Wrapper-Szene ohne Neustart).
func reload_catalog() -> AssetCatalog:
	_catalog = AssetCatalog.scan(catalog_data)
	catalog_reloaded.emit()
	return _catalog


## „Wo benutzt?“ (#163): Index über die Gebiets-Szenen (gespeicherter Stand,
## beim ersten Aufruf gelesen).
func get_asset_usage() -> AssetUsage:
	if _asset_usage == null:
		_asset_usage = AssetUsage.scan(catalog_data.zones_dir, saver.path_resolver)
	return _asset_usage


## Index „Wo benutzt?“ neu lesen (#163).
func rebuild_asset_usage() -> AssetUsage:
	_asset_usage = null
	return get_asset_usage()


## Vorschaubilder des Katalogs (Zwischenspeicher unter user://).
func get_thumbnails() -> AssetThumbnails:
	return _thumbnails


## Hinweis für NOTICE_SECONDS im Infofeld (im Bau-Modus ist die Meldung oben
## in der Mitte mit dem HUD ausgeblendet).
func show_notice(text: String) -> void:
	_notice = text
	_notice_until_msec = Time.get_ticks_msec() + int(NOTICE_SECONDS * 1000.0)
	_update_info()


## Geländehöhe an Welt-X/Z (ohne Gelände 0).
func ground_height(x: float, z: float) -> float:
	var terrain := WorldTerrain.find_in(get_tree()) if is_inside_tree() else null
	return terrain.get_surface_height(x, z) if terrain != null else 0.0


## Wo der Strahl durch den Bildschirmpunkt das Gelände trifft (Vector3) oder
## null (Himmel, keine Kamera).
func ray_on_ground(screen_position: Vector2) -> Variant:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return null
	return ray_ground(camera.project_ray_origin(screen_position), camera.project_ray_normal(screen_position),
			ground_height)


## Strahl (from, dir) gegen das Gelände height_at(x, z): in GROUND_RAY_STEP
## Schritten bis GROUND_RAY_RANGE, dann halbiert (keine Physik). null = kein
## Treffer.
static func ray_ground(from: Vector3, dir: Vector3, height_at: Callable) -> Variant:
	dir = dir.normalized()
	var above := func(p: Vector3) -> bool: return p.y > float(height_at.call(p.x, p.z))
	if not above.call(from):
		return Vector3(from.x, height_at.call(from.x, from.z), from.z)
	var t0 := 0.0
	var t := GROUND_RAY_STEP
	while t <= GROUND_RAY_RANGE:
		if not above.call(from + dir * t):
			for i in 24:
				var mid := (t0 + t) * 0.5
				if above.call(from + dir * mid):
					t0 = mid
				else:
					t = mid
			var hit := from + dir * t
			return Vector3(hit.x, height_at.call(hit.x, hit.z), hit.z)
		t0 = t
		t += GROUND_RAY_STEP
	return null


## Gebiet, dessen Rechteck den Welt-Punkt enthält (bei Überschneidung das
## kleinere), oder null.
func zone_at(world_xz: Vector2) -> WorldZone:
	var best: WorldZone = null
	for zone: WorldZone in get_tree().get_nodes_in_group(WorldZone.GROUP):
		var rect := zone.get_rect()
		if _rect_contains(rect, world_xz) and (best == null or rect.get_area() < best.get_rect().get_area()):
			best = zone
	return best


## Name für ein neues Objekt: Szenenname in PascalCase, bei Doppelten mit
## Zahl („Zaun“, „Zaun2“, …). Belegt sind die Kinder des Sammelknotens und
## Namen, die noch gelöscht in der Datei stehen; seit #159 auch extra_taken
## (Namen der übrigen Kopien einer Gruppe, die es noch nicht gibt).
func unique_name(zone: Node, parent: String, scene_path: String,
		extra_taken := PackedStringArray()) -> String:
	return unique_node_name(zone, parent, AssetCatalog.node_name_for(scene_path), extra_taken)


## Freier Knotenname im Sammelknoten parent: base, sonst base2, base3 …
## (#139: auch für Spawner, z. B. „WolfJung“, „Woelfe2“).
func unique_node_name(zone: Node, parent: String, base: String, extra_taken := PackedStringArray()) -> String:
	var taken := changes.removed_names(zone.scene_file_path, parent)
	taken.append_array(extra_taken)
	var holder := zone.get_node_or_null(NodePath(parent))
	if holder != null:
		for child in holder.get_children():
			taken.append(String(child.name))
	if not taken.has(base):
		return base
	var n := 2
	while taken.has("%s%d" % [base, n]):
		n += 1
	return "%s%d" % [base, n]


## Szene an Welt-X/Z setzen (Höhe = Gelände, Drehung yaw um die Hochachse,
## seit #136 gleichmäßiger Größenfaktor scale, auf scale_min … scale_max
## begrenzt) in Props des Gebiets an dieser Stelle. Ein Schritt im Verlauf;
## das neue Objekt ist danach ausgewählt. null (mit Hinweis), wenn der Punkt
## in keinem Gebiet liegt oder die Szene fehlt.
func place_scene(scene_path: String, world_xz: Vector2, yaw: float, scale := 1.0) -> Node3D:
	var zone := zone_at(world_xz)
	if zone == null:
		show_notice(OUTSIDE_ZONES)
		_show_message(OUTSIDE_ZONES)
		return null
	if not ResourceLoader.exists(scene_path, "PackedScene"):
		show_notice("Szene %s nicht gefunden." % scene_path)
		return null
	var world := Vector3(world_xz.x, ground_height(world_xz.x, world_xz.y), world_xz.y)
	var entry := {"scene": scene_path, "parent": String(PROPS), "name": unique_name(zone, PROPS, scene_path),
			"transform": Transform3D(Basis(Vector3.UP, yaw) * clamp_scale(scale), _to_parent_local(zone, PROPS, world))}
	return _add_step("%s setzen" % entry["name"], zone.scene_file_path, entry)


## Größenfaktor auf settings.scale_min … scale_max begrenzt (#136).
func clamp_scale(scale: float) -> float:
	return clampf(scale, settings.scale_min, settings.scale_max)


## Ausgewähltes Objekt löschen (nur Instanzen unter Buildings/Props, sonst
## Hinweis). Ein Schritt im Verlauf, ohne Rückfrage.
## Seit #156 löscht es eine Gruppe (BuildMultiSelection.delete).
func delete_selected() -> bool:
	var node := get_selected()
	if node == null:
		return false
	if is_multi_selected():
		return _multi.delete()
	if not BuildSelection.can_delete(node):
		show_notice(NOT_DELETABLE)
		return false
	if BuildSelection.is_spawn_area(node):
		return _delete_spawner(node as EnemySpawnArea)
	var zone_path := BuildSelection.zone_path_of(node)
	var node_path := BuildSelection.node_path_of(node)
	var entry := _entry_of(node)
	history.add_step("%s löschen" % node.name, _apply_remove.bind(zone_path, node_path),
			_apply_add.bind(zone_path, entry))
	return true


## Ausgewähltes Objekt kopieren: gleiche Szene, Drehung und Skalierung,
## settings.copy_offset Meter nach Kamera-rechts (an der Gebietsgrenze
## geklemmt), Höhe = Gelände, im selben Sammelknoten. Die Kopie ist danach
## ausgewählt. Seit #159 kopiert es eine Gruppe (BuildMultiSelection.duplicate;
## Rückgabe: die Kopie des Ankers).
func duplicate_selected() -> Node3D:
	var node := get_selected()
	if node == null:
		return null
	if is_multi_selected():
		return _multi.duplicate()
	if not BuildSelection.can_delete(node):
		show_notice(NOT_DELETABLE)
		return null
	if not BuildSelection.can_duplicate(node):
		show_notice(NO_COPY_FIXED_POINTS)
		return null
	var xz := _copy_target(node)
	if BuildSelection.is_spawn_area(node):
		return _duplicate_spawner(node as EnemySpawnArea, Vector3(xz.x, ground_height(xz.x, xz.y), xz.y))
	return _add_step("%s kopieren" % node.name, BuildSelection.zone_path_of(node), copy_entry(node, xz))


## Welt-XZ der Kopie: settings.copy_offset Meter nach Kamera-rechts, an der
## Gebietsgrenze geklemmt.
func _copy_target(node: Node3D) -> Vector2:
	var zone := BuildSelection.zone_of(node)
	var target := Vector2(node.global_position.x, node.global_position.z) + copy_direction() * settings.copy_offset
	return BuildSelection.clamp_to_rect(zone.get_rect(), target)


## Kamera-rechts in Welt-XZ, Länge 1 (Richtung einer Kopie; ohne Kamera +X).
func copy_direction() -> Vector2:
	var camera := get_viewport().get_camera_3d()
	var right := Vector2(camera.global_basis.x.x, camera.global_basis.x.z) if camera != null else Vector2.RIGHT
	return right.normalized() if right.length() > 0.001 else Vector2.RIGHT


## Neues Objekt aus einem vorhandenen (#159, Gruppe kopieren): gleiche Szene,
## gleicher Sammelknoten, Drehung und Skalierung, an Welt-XZ world_xz (Höhe =
## Gelände), Name frei auch gegenüber extra_taken. Eintrag für _apply_add.
func copy_entry(node: Node3D, world_xz: Vector2, extra_taken := PackedStringArray()) -> Dictionary:
	var zone := BuildSelection.zone_of(node)
	var parent := String(node.get_parent().name)
	var world := Vector3(world_xz.x, ground_height(world_xz.x, world_xz.y), world_xz.y)
	if BuildSelection.is_npc_point(node):
		# NPC-Punkt (#164): gleiche npc_id (Verweis), gleiche Drehung.
		var npc_id := (node as NpcSpawnPoint).npc_id
		return npc_entry(unique_node_name(zone, parent, npc_node_base(npc_id), extra_taken), npc_id,
				Transform3D(node.transform.basis, _to_parent_local(zone, parent, world)))
	return {"scene": node.scene_file_path, "parent": parent,
			"name": unique_name(zone, parent, node.scene_file_path, extra_taken),
			"transform": Transform3D(node.transform.basis, _to_parent_local(zone, parent, world))}


## Gruppenschritt „löschen“ (#156): removes = [{"zone_path", "node_path"}]
## verschwinden, danach ist kept (gleiche Form, die nicht gelöschten) gewählt;
## Anker kept[anchor_index] (seit #159, Rückgängig von Kopieren; -1 = letzter).
func apply_group_remove(removes: Array[Dictionary], kept: Array[Dictionary], anchor_index := -1) -> void:
	for entry in removes:
		_apply_remove(entry["zone_path"], entry["node_path"])
	var nodes: Array[Node3D] = []
	var anchor: Node3D = null
	for i in kept.size():
		var node := find_zone_node(kept[i]["zone_path"], kept[i]["node_path"])
		if node != null:
			nodes.append(node)
			if i == anchor_index:
				anchor = node
	if _active:
		select_nodes(nodes, anchor)
	_update_info()


## Gruppenschritt „erscheint“ (#156, Rückgängig von Löschen): adds =
## [{"zone_path", "entry"}]; die wiederhergestellten Objekte sind danach
## die Auswahl, Anker adds[anchor_index] (seit #159, Gruppe kopieren; -1 =
## letztes).
func apply_group_add(adds: Array[Dictionary], anchor_index := -1) -> void:
	var nodes: Array[Node3D] = []
	var anchor: Node3D = null
	for i in adds.size():
		var add := adds[i]
		_apply_add(add["zone_path"], add["entry"])
		var entry: Dictionary = add["entry"]
		var node := find_zone_node(add["zone_path"], "%s/%s" % [entry["parent"], entry["name"]])
		if node != null:
			nodes.append(node)
			if i == anchor_index:
				anchor = node
	if _active:
		select_nodes(nodes, anchor)
	_update_info()


# --- Asset austauschen (#170) ---------------------------------------------------------

## Prüfung und Vorschau „Austauschen“ (#170, AssetReplace.plan): Quelle
## source durch target ersetzen, in allen Gebieten (zone_path "") oder in
## einem. Gelesen wird der gespeicherte Stand der Gebiets-Szenen (über
## saver.path_resolver); geladen heißt: das Gebiet steht in der Welt.
func replace_plan(source: String, target: String, zone_path := "", usage: AssetUsage = null) -> Dictionary:
	return AssetReplace.plan(source, target, zone_path, usage if usage != null else get_asset_usage(),
			func(zone: String) -> String:
				var file := String(saver.path_resolver.call(zone))
				return FileAccess.get_file_as_string(file) if FileAccess.file_exists(file) else "",
			func(zone: String) -> bool: return _find_zone(zone) != null,
			get_catalog(), has_unsaved(), "" if can_start() else BLOCKED_MESSAGE)


## Asset austauschen (#170): prüft neu (Index frisch gelesen), dann ein
## Schritt im Verlauf „A → B (n Objekte in k Gebieten)“. Jedes Exemplar
## verschwindet und an seiner Stelle erscheint das Ziel im selben
## Sammelknoten, mit dem Transform aus der Datei und einem frischen Namen aus
## dem Ziel. Rückgängig stellt die alten Exemplare (Name, Asset, Transform)
## wieder her. Gespeichert wird wie sonst (save/_save_all); danach liest
## „Wo benutzt?“ neu. Ergebnis wie replace_plan, bei Erfolg zusätzlich
## "step": Name des Schritts.
func replace_asset(source: String, target: String, zone_path := "") -> Dictionary:
	var plan := replace_plan(source, target, zone_path, rebuild_asset_usage())
	if not plan["ok"]:
		show_notice(String((plan["errors"] as PackedStringArray)[0]))
		return plan
	var old_removes: Array[Dictionary] = []
	var old_adds: Array[Dictionary] = []
	var new_removes: Array[Dictionary] = []
	var new_adds: Array[Dictionary] = []
	# "Gebiet|Sammelknoten" → Namen der neuen Exemplare, die es noch nicht gibt.
	var taken: Dictionary = {}
	for item: Dictionary in plan["items"]:
		var zone_path_of_item := String(item["zone_path"])
		var node := find_zone_node(zone_path_of_item, item["node_path"])
		if node == null or node.scene_file_path != source:
			var error := REPLACE_MISSING % [item["node_path"], get_asset_usage().zone_name(zone_path_of_item)]
			show_notice(error)
			plan["ok"] = false
			plan["errors"] = PackedStringArray([error])
			return plan
		var zone := BuildSelection.zone_of(node)
		var parent := String(item["parent"])
		var key := "%s|%s" % [zone_path_of_item, parent]
		var extra: PackedStringArray = taken.get(key, PackedStringArray())
		var new_name := unique_name(zone, parent, target, extra)
		extra.append(new_name)
		taken[key] = extra
		old_removes.append({"zone_path": zone_path_of_item, "node_path": item["node_path"]})
		old_adds.append({"zone_path": zone_path_of_item, "entry": _entry_of(node)})
		new_removes.append({"zone_path": zone_path_of_item, "node_path": "%s/%s" % [parent, new_name]})
		new_adds.append({"zone_path": zone_path_of_item, "entry": {"scene": target, "parent": parent, "name": new_name,
				"transform": item["transform"]}})
	var count: int = plan["count"]
	var zones := (plan["zones"] as PackedStringArray).size()
	var step := REPLACE_STEP % [_asset_name(source), _asset_name(target), "%d %s in %d %s" % [count,
			"Objekt" if count == 1 else "Objekte", zones, "Gebiet" if zones == 1 else "Gebieten"]]
	history.add_step(step, apply_asset_replace.bind(old_removes, new_adds),
			apply_asset_replace.bind(new_removes, old_adds))
	show_notice(REPLACED % [step, InputLabels.shortcut_for_action(SAVE_ACTION)])
	plan["step"] = step
	return plan


## Verlaufsschritt „Austauschen“ (#170): removes verschwinden, danach
## erscheinen adds (wie apply_group_remove/apply_group_add) und sind gewählt.
## Gesetzte Exemplare behalten in BuildChanges den Transform ihres Eintrags
## (der aus der Datei), auch wenn ein Skript die Höhe beim Erscheinen ans
## Gelände anpasst.
func apply_asset_replace(removes: Array[Dictionary], adds: Array[Dictionary]) -> void:
	var none: Array[Dictionary] = []
	apply_group_remove(removes, none)
	apply_group_add(adds)
	for add in adds:
		var entry: Dictionary = add["entry"]
		changes.set_added_transform(add["zone_path"], "%s/%s" % [entry["parent"], entry["name"]], entry["transform"])


# --- Kategorie wechseln (#169) --------------------------------------------------------

## Ordner, in denen der Asset-Manager nach Verweisen sucht (Löschen #163,
## Kategorie wechseln #169): res:// und umgeleitete Ziel- und Gebietsordner
## außerhalb von res://.
func asset_reference_roots() -> PackedStringArray:
	var roots := PackedStringArray(["res://"])
	for dir: String in [catalog_data.root_dir, catalog_data.zones_dir]:
		if dir != "" and not dir.begins_with("res://") and not roots.has(dir):
			roots.append(dir)
	return roots


## Dateien der Gebiets-Szenen, wie sie gelesen und geschrieben werden (über
## saver.path_resolver; die Tour leitet auf Kopien um).
func zone_files() -> PackedStringArray:
	var result := PackedStringArray()
	for zone_path in AssetUsage.zones_in(catalog_data.zones_dir):
		var file := String(saver.path_resolver.call(zone_path))
		if not result.has(file):
			result.append(file)
	return result


## Fundstellen eines Wrappers für „Kategorie wechseln“ (AssetCategory.scan).
func category_scan(scene_path: String) -> Dictionary:
	return AssetCategory.scan(scene_path, asset_reference_roots(), zone_files())


## Prüfung und Vorschau „Kategorie wechseln“ (#169, AssetCategory.plan):
## category = Ordner einer bestehenden Kategorie oder "" mit dem Namen
## category_name einer neuen. scan_result leer = jetzt suchen.
func category_plan(scene_path: String, category: String, category_name := "", scan_result := {}) -> Dictionary:
	if scan_result.is_empty() and scene_path != "":
		scan_result = category_scan(scene_path)
	return AssetCategory.plan(scene_path, category, category_name, catalog_data.root_dir, scan_result, get_catalog(),
			has_unsaved(), "" if can_start() else BLOCKED_MESSAGE)


## Kategorie eines Wrappers wechseln (#169, AssetCategory.move, alles oder
## nichts, ohne Rückfrage, kein Schritt im Verlauf). Danach in allen
## geladenen Gebieten scene_file_path der Exemplare auf den neuen Pfad
## setzen (die Szene unter dem neuen Pfad neu laden), den Verlauf leeren
## (Schritte tragen den alten Pfad), Katalog und „Wo benutzt?“ neu lesen.
## Die Meldung steht SAVE_REPORT_SECONDS im Infofeld. Ergebnis wie
## AssetCategory.move, zusätzlich "instances": umgesetzte Exemplare,
## "lines": Meldungszeilen.
func change_category(scene_path: String, category: String, category_name := "", probe := Callable()) -> Dictionary:
	var name_before := _asset_name(scene_path)
	var result := AssetCategory.move(scene_path, category, category_name, catalog_data.root_dir,
			asset_reference_roots(), zone_files(), get_catalog(), has_unsaved(), saver,
			"" if can_start() else BLOCKED_MESSAGE, probe)
	result["instances"] = 0
	result["lines"] = PackedStringArray()
	if not result["ok"]:
		show_notice(String(result["error"]))
		return result
	var target := String(result["target"])
	var scene := ResourceLoader.load(target, "PackedScene", ResourceLoader.CACHE_MODE_REPLACE) as PackedScene
	var moved := 0
	if scene != null:
		for zone in get_tree().get_nodes_in_group(WorldZone.GROUP):
			moved += _retarget_instances(zone, scene_path, target)
	result["instances"] = moved
	history.clear()
	reload_catalog()
	rebuild_asset_usage()
	var count: int = result["count"]
	var files := (result["files"] as PackedStringArray).size()
	var lines := PackedStringArray([CATEGORY_CHANGED % [name_before,
			get_catalog().category_name(StringName(result["category"])), BuildSaver.display_path(target)],
			CATEGORY_DETAILS % [AssetCategory.done_text(count, files), BuildSaver.display_path(saver.backup_dir)]])
	var open := PackedStringArray()
	if saver.is_open_in_editor(scene_path):
		open.append(BuildSaver.display_path(scene_path))
	for zone_path in AssetUsage.zones_in(catalog_data.zones_dir):
		if (result["written"] as PackedStringArray).has(String(saver.path_resolver.call(zone_path))) \
				and saver.is_open_in_editor(zone_path):
			open.append(BuildSaver.display_path(zone_path))
	for shown in open:
		lines.append("Achtung: %s ist im Godot-Editor offen (laut Editor-Layout)." % shown)
	lines.append(CATEGORY_RELOAD_HINT)
	result["lines"] = lines
	_save_report = lines
	_save_report_until_msec = Time.get_ticks_msec() + int(SAVE_REPORT_SECONDS * 1000.0)
	_update_info()
	return result


## scene_file_path aller Knoten unter node (samt node) von old_path auf
## new_path setzen; Anzahl der umgesetzten.
func _retarget_instances(node: Node, old_path: String, new_path: String) -> int:
	var count := 0
	if node.scene_file_path == old_path:
		node.scene_file_path = new_path
		count += 1
	for child in node.get_children():
		count += _retarget_instances(child, old_path, new_path)
	return count


## Anzeigename eines Assets aus dem Katalog (sonst Dateiname).
func _asset_name(scene_path: String) -> String:
	var item := get_catalog().find(scene_path)
	return String(item.get("name", scene_path.get_file().get_basename()))


## Verlaufsschritt „erscheint“ anlegen und ausführen; das neue Objekt.
func _add_step(step_name: String, zone_path: String, entry: Dictionary) -> Node3D:
	var node_path := "%s/%s" % [entry["parent"], entry["name"]]
	history.add_step(step_name, _apply_add.bind(zone_path, entry), _apply_remove.bind(zone_path, node_path))
	return find_zone_node(zone_path, node_path)


## Verlaufsschritt: Objekt aus entry erzeugen (auch Rückgängig von Löschen).
func _apply_add(zone_path: String, entry: Dictionary) -> void:
	var zone := _find_zone(zone_path)
	var is_script_node := String(entry.get("script", "")) != ""
	var scene := load(entry["scene"]) as PackedScene if zone != null and not is_script_node else null
	if zone == null or (scene == null and not is_script_node):
		push_warning("BuildMode: %s in %s nicht erzeugt." % [entry.get("scene", ""), zone_path])
		return
	var parent := zone.get_node_or_null(NodePath(entry["parent"])) as Node3D
	if parent == null:
		# Props fehlt in der Szene: zur Laufzeit anlegen (in der Datei legt ihn
		# der Patcher beim Speichern an).
		parent = Node3D.new()
		parent.name = entry["parent"]
		zone.add_child(parent)
		parent.owner = zone
	var node := _create_script_node(entry) if is_script_node else scene.instantiate() as Node3D
	node.name = entry["name"]
	node.transform = entry["transform"]
	parent.add_child(node)
	node.owner = zone
	# Feste Punkte eines wiederhergestellten Spawnbereichs (#139).
	for child: Dictionary in entry.get("children", []):
		var point := Marker3D.new()
		point.name = child["name"]
		point.transform = child["transform"]
		node.add_child(point)
		point.owner = zone
	# Route einer wiederhergestellten Patrouille (#145): Node3D mit Wegpunkten.
	var route: Dictionary = entry.get("route", {})
	if not route.is_empty():
		var route_node := Node3D.new()
		route_node.name = route.get("name", EnemySpawnArea.ROUTE_NODE)
		route_node.transform = route.get("transform", Transform3D.IDENTITY)
		node.add_child(route_node)
		route_node.owner = zone
		for point_entry: Dictionary in route.get("points", []):
			var point := Marker3D.new()
			point.name = point_entry["name"]
			point.transform = point_entry["transform"]
			route_node.add_child(point)
			point.owner = zone
	var node_path := "%s/%s" % [entry["parent"], entry["name"]]
	if String(node.name) != entry["name"]:
		push_warning("BuildMode: Name %s schon vergeben." % node_path)
	var stored := entry.duplicate(true)
	stored["transform"] = node.transform
	changes.note_added(zone_path, node_path, stored)
	if _active:
		_selectable.append(node)
		if node is EnemySpawnArea or node is NpcSpawnPoint:
			_refresh_spawn_overlay()
		select_node(node)
	_update_info()


## Knoten mit Skript aus einem Eintrag (#139: Spawnbereich, Marker3D mit
## enemy_spawn_area.gd und seinen Eigenschaften).
func _create_script_node(entry: Dictionary) -> Node3D:
	var node: Node3D = Marker3D.new() if entry.get("type", SPAWN_AREA_TYPE) == SPAWN_AREA_TYPE else Node3D.new()
	node.set_script(load(entry["script"]))
	var properties: Dictionary = entry.get("properties", {})
	for property: String in properties:
		node.set(property, properties[property])
	return node


## Markierungen und Spawnkreise neu anlegen (neuer oder entfernter Spawner).
func _refresh_spawn_overlay() -> void:
	_overlay.show_markers(_selectable)
	_overlay.show_spawn_areas(_selectable)
	_update_overlay_selection()


## Verlaufsschritt: Objekt entfernen (auch Rückgängig von Setzen).
func _apply_remove(zone_path: String, node_path: String) -> void:
	var node := find_zone_node(zone_path, node_path)
	if node == null:
		push_warning("BuildMode: Knoten %s in %s nicht gefunden." % [node_path, zone_path])
		return
	changes.note_removed(zone_path, node_path, _entry_of(node))
	if _multi.has(node) and is_multi_selected():
		# Gruppe (#156): nur dieses Objekt fällt aus der Auswahl.
		var rest := get_selection()
		rest.erase(node)
		select_nodes(rest, get_selected() if get_selected() != node else null)
	elif node == get_selected():
		select_node(null)
	_selectable.erase(node)
	node.get_parent().remove_child(node)
	node.queue_free()
	if _active and (node is EnemySpawnArea or node is NpcSpawnPoint):
		_refresh_spawn_overlay()
	_update_info()


## Eintrag zu einem vorhandenen Objekt (Szene, Sammelknoten, Name, Matrix,
## Wert in der Datei).
func _entry_of(node: Node3D) -> Dictionary:
	var zone_path := BuildSelection.zone_path_of(node)
	var node_path := BuildSelection.node_path_of(node)
	var base := changes.get_base(zone_path, node_path)
	var entry := {"scene": node.scene_file_path, "parent": String(node.get_parent().name), "name": String(node.name),
			"transform": node.transform, "base": base if not base.is_empty() else BuildSelection.get_value(node)}
	if node is EnemySpawnArea and node.scene_file_path == "":
		# Spawnbereich (#139): Skript, Gruppe, Radius und feste Punkte.
		var area := node as EnemySpawnArea
		entry.merge(spawner_entry(String(node.name), String(area.spawn_group), area.radius, node.transform), true)
		var children: Array = []
		for point in area.get_fixed_points():
			children.append({"name": String(point.name), "transform": point.transform})
		if not children.is_empty():
			entry["children"] = children
		# Route (#145): Laufweise als Eigenschaft (Standard: Zeile entfällt),
		# Knoten „Route“ samt Wegpunkten, damit Wiederherstellen sie erhält.
		entry["properties"]["route_modus"] = int(area.route_modus)
		entry["defaults"]["route_modus"] = int(EnemySpawnArea.RouteMode.HIN_UND_ZURUECK)
		var route_node := area.get_route_node()
		if route_node != null:
			var points: Array = []
			for child in route_node.get_children():
				if child is Marker3D:
					points.append({"name": String(child.name), "transform": (child as Marker3D).transform})
			entry["route"] = {"name": String(route_node.name), "transform": route_node.transform, "points": points}
	elif node is NpcSpawnPoint and node.scene_file_path == "":
		# NPC-Punkt (#164): Skript und npc_id.
		entry.merge(npc_entry(String(node.name), (node as NpcSpawnPoint).npc_id, node.transform), true)
	return entry


## Welt-Punkt in den Koordinaten des Sammelknotens (fehlt er, liegt er im
## Ursprung des Gebiets).
func _to_parent_local(zone: Node3D, parent: String, world: Vector3) -> Vector3:
	var holder := zone.get_node_or_null(NodePath(parent)) as Node3D
	var frame := holder.global_transform if holder != null else zone.global_transform
	return frame.affine_inverse() * world


func _find_zone(zone_path: String) -> WorldZone:
	for zone in get_tree().get_nodes_in_group(WorldZone.GROUP):
		if zone.scene_file_path == zone_path:
			return zone
	return null


# --- NPC-Punkte setzen (#164) -----------------------------------------------------------

## Eintrag für einen NPC-Punkt unter Npcs (für _apply_add und den
## Szenen-Patcher): Marker3D mit npc_spawn_point.gd und npc_id.
static func npc_entry(node_name: String, npc_id: StringName, transform: Transform3D) -> Dictionary:
	return {"scene": "", "parent": String(NPCS), "name": node_name, "type": NPC_POINT_TYPE,
			"script": NPC_POINT_SCRIPT, "properties": {"npc_id": StringName(npc_id)}, "defaults": {},
			"transform": transform}


## Knotenname eines NPC-Punkts ohne Nummer: ID in PascalCase
## („haendlerin“ → „Haendlerin“).
static func npc_node_base(npc_id: StringName) -> String:
	return String(npc_id).to_pascal_case()


## NPC npc_id (Zeile in npcs.csv) an Welt-X/Z setzen (Höhe = Gelände, Blick
## -Z) unter Npcs des Gebiets an dieser Stelle; Name „Haendlerin“, belegt
## „Haendlerin2“ … Ein Schritt im Verlauf; der neue Punkt ist danach
## ausgewählt. Die Tabellen bleiben unverändert. null (mit Hinweis)
## außerhalb aller Gebiete, bei unbekannter ID (seit #176 zählen auch neue,
## ungespeicherte Zeilen) und ohne Begrüßung (#176).
func place_npc(npc_id: String, world_xz: Vector2) -> NpcSpawnPoint:
	var zone := zone_at(world_xz)
	if zone == null:
		show_notice(OUTSIDE_ZONES)
		_show_message(OUTSIDE_ZONES)
		return null
	if npc_id == "":
		show_notice(NO_NPC)
		return null
	if npc_cells(npc_id).is_empty():
		show_notice(UNKNOWN_NPC % npc_id)
		return null
	if npc_needs_greeting(npc_id):
		show_notice(NPC_NEEDS_GREETING % npc_id)
		_show_message(NPC_NEEDS_GREETING % npc_id)
		return null
	var world := Vector3(world_xz.x, ground_height(world_xz.x, world_xz.y), world_xz.y)
	var entry := npc_entry(unique_node_name(zone, NPCS, npc_node_base(StringName(npc_id))), StringName(npc_id),
			Transform3D(Basis.IDENTITY, _to_parent_local(zone, NPCS, world)))
	return _add_step("%s setzen" % entry["name"], zone.scene_file_path, entry) as NpcSpawnPoint


# --- NPC-Einträge anlegen und ändern (#176) --------------------------------------------

## ID aus einem NPC-Namen: wie AssetWrapper.id_from_name (klein, ä→ae, ö→oe,
## ü→ue, ß→ss, sonst alles außer a–z und 0–9 → „_“, zusammengefasst, Ränder
## gekürzt), dazu Akzente ohne Zeichen („Ärztin Zoë“ → „aerztin_zoe“). "" =
## der Name ergibt keine ID.
static func npc_id_from_name(text: String) -> String:
	var lower := text.strip_edges().to_lower()
	for letter: String in ID_LETTERS:
		lower = lower.replace(letter, ID_LETTERS[letter])
	return AssetWrapper.id_from_name(lower)


## Neue, freie NPC-ID aus dem Namen: npc_id_from_name, belegt (Daten, Datei,
## in dieser Sitzung berührt) „_2“, „_3“ … "" = der Name ergibt keine ID.
func new_npc_id(name_text: String) -> String:
	var base := npc_id_from_name(name_text)
	return new_table_id(NPC_TABLE, base) if base != "" else ""


## Grund, warum aus name_text (mit der Vorlage template_id, #181) kein NPC
## entsteht ("" = geht).
func npc_create_error(name_text: String, template_id := NPC_TEMPLATE_DEFAULT) -> String:
	if npc_id_from_name(name_text) == "":
		return NPC_NAME_NO_ID
	var template_error := npc_template_error(template_id)
	if template_error != "":
		return template_error
	var schema := table_saver.load_schema(NPC_TABLE)
	var column := schema.get_column("name") if schema != null else null
	if column != null:
		var normalized := TableTextPatcher.normalize(column, name_text.strip_edges())
		if normalized[1] != "":
			return String(normalized[1])
	return ""


## Zellen eines neuen NPC ({Spalte: Text}): Standardwerte des Schemas
## (gesinnung „freundlich“, groesse 1), sonst leer; id, name und die
## Platzhalterfarbe NPC_DEFAULT_COLOR. begruessungen bleibt leer (Pflicht,
## das Panel zeigt den Fehler am Feld).
func new_npc_cells(key: String, name_text: String) -> Dictionary:
	var cells := {}
	var schema := table_saver.load_schema(NPC_TABLE)
	if schema != null:
		for column in schema.columns:
			var normalized := TableTextPatcher.normalize(column, column.default_value)
			cells[column.name] = normalized[0] if normalized[1] == "" else ""
			if column.name == "name":
				cells["name"] = TableTextPatcher.normalize(column, name_text.strip_edges())[0]
	cells["id"] = key
	cells["farbe"] = NPC_DEFAULT_COLOR
	return cells


## Neuen NPC-Eintrag in npcs.csv anlegen (ID aus dem Namen, danach fest),
## seit #181 aus einer Vorlage (NPC_TEMPLATES): ein Schritt „NPC <id>
## anlegen“ mit der NPC-Zeile und den Rollenzeilen der Vorlage. Gibt die ID
## zurück, "" (mit Hinweis) bei einem Namen ohne ID, ungültigem Namen,
## unbekannter Vorlage oder fehlendem Parameter (keine Händler, keine
## Klasse).
func create_npc(name_text: String, template_id := NPC_TEMPLATE_DEFAULT) -> String:
	var error := npc_create_error(name_text, template_id)
	if error != "":
		show_notice(error)
		return ""
	var key := new_npc_id(name_text)
	var cells := new_npc_cells(key, name_text)
	var roles := template_role_rows(key, template_id)
	history.add_step("NPC %s anlegen" % key, _apply_npc_rows_add.bind(key, cells, roles),
			_apply_npc_rows_remove.bind(key, PackedStringArray(roles.keys())))
	return key


## Vorlage mit dieser ID ({} = gibt es nicht).
static func npc_template(template_id: String) -> Dictionary:
	for template in NPC_TEMPLATES:
		if template["id"] == template_id:
			return template
	return {}


## Grund, warum eine Vorlage nicht angelegt werden kann ("" = geht):
## unbekannt oder ohne Händler bzw. Klasse für den Parameter.
func npc_template_error(template_id: String) -> String:
	var template := npc_template(template_id)
	if template.is_empty():
		return NPC_TEMPLATE_UNKNOWN % template_id
	for role: String in template["roles"]:
		if StringName(role) == ROLE_MERCHANT and npc_role_options(role).is_empty():
			return NPC_TEMPLATE_NO_MERCHANTS
		if StringName(role) == ROLE_TRAINER and npc_role_options(role).is_empty():
			return NPC_TEMPLATE_NO_CLASSES
	return ""


## Rollenzeilen der Vorlage für den NPC key ({Schlüssel: Zellen}, in der
## Reihenfolge der Vorlage): reihenfolge 1…n, parameter wie bei add_npc_role
## (kleinste Händler-ID, erste Klasse), text leer.
func template_role_rows(key: String, template_id: String) -> Dictionary:
	var result := {}
	var template := npc_template(template_id)
	if template.is_empty():
		return result
	var order := 0
	for role: String in template["roles"]:
		order += 1
		var options := npc_role_options(role)
		result[role_key(key, role)] = {"npc": key, "rolle": role,
				"parameter": str(options[0]["id"]) if not options.is_empty() else "", "text": "",
				"reihenfolge": str(order), "notiz": ""}
	return result


## Verlaufsschritt: NPC-Zeile und Rollenzeilen ({Schlüssel: Zellen})
## erscheinen (Anlegen, Löschen rückgängig), dann eine Prüfung und je
## Tabelle ein row_applied (#181).
func _apply_npc_rows_add(key: String, cells: Dictionary, roles: Dictionary) -> void:
	changes.add_row(NPC_TABLE, key, cells)
	for role_row_key: String in roles:
		changes.add_row(ROLE_TABLE, role_row_key, roles[role_row_key])
	_npc_rows_applied(key, roles.keys())


## Verlaufsschritt: zuerst die Rollenzeilen, dann die NPC-Zeile verschwinden
## (Löschen, Anlegen rückgängig). Neue, nie gespeicherte Zeilen verschwinden
## restlos aus changes.
func _apply_npc_rows_remove(key: String, role_keys: PackedStringArray) -> void:
	for role_row_key in role_keys:
		changes.remove_row(ROLE_TABLE, role_row_key, data_row_cells(ROLE_TABLE, role_row_key))
	changes.remove_row(NPC_TABLE, key, data_row_cells(NPC_TABLE, key))
	_npc_rows_applied(key, Array(role_keys))


func _npc_rows_applied(key: String, role_keys: Array) -> void:
	run_table_check()
	if not role_keys.is_empty():
		row_applied.emit(ROLE_TABLE, str(role_keys[0]))
	row_applied.emit(NPC_TABLE, key)
	_update_info()


## Alle NPC-IDs aus „Daten + ungespeicherter Stand“ (ohne gelöschte, mit
## neuen), sortiert.
func npc_ids() -> PackedStringArray:
	var seen: Dictionary = {}
	for row: TableRow in Data.rows(NPC_TABLE):
		if not changes.is_row_removed(NPC_TABLE, row.id()):
			seen[row.id()] = true
	for key in changes.touched_keys(NPC_TABLE):
		if not changes.get_row(NPC_TABLE, key).is_empty():
			seen[key] = true
	var result := PackedStringArray(seen.keys())
	result.sort()
	return result


## Aktuelle Zellen eines NPC ({} = gibt es nicht).
func npc_cells(npc_id: String) -> Dictionary:
	return current_row_cells(NPC_TABLE, npc_id) if npc_id != "" else {}


## Beschriftung „Name (id)“ aus dem aktuellen Stand, „? id“ bei unbekannter
## ID.
func npc_label(npc_id: String) -> String:
	return BuildSelection.npc_label_from(StringName(npc_id), npc_cells(npc_id))


## Hat der NPC weder eine Begrüßung noch Text auf der Startseite
## (npc_gespraeche.csv)? Dann lässt er sich nicht setzen und nicht speichern.
func npc_needs_greeting(npc_id: String) -> bool:
	var cells := npc_cells(npc_id)
	if cells.is_empty() or str(cells.get("begruessungen", "")).strip_edges() != "":
		return false
	for row: TableRow in Data.npc_seiten(StringName(npc_id)):
		if StringName(str(row.get_value("seite", ""))) == NpcConversation.START \
				and str(row.get_value("text", "")) != "":
			return false
	return true


# --- NPC-Rollen bearbeiten (#179) ------------------------------------------------------

## Schlüssel einer Zeile in npc_rollen.csv: „npc|rolle“.
static func role_key(npc_id: String, role_id: String) -> String:
	return DataSet.KEY_JOIN.join([npc_id, role_id])


## Rollen eines NPC aus „Daten + ungespeicherter Stand“ (ohne gelöschte, mit
## neuen): [{"key", "role", "cells": {Spalte: Text}}, …], sortiert wie
## Data.npc_rollen (reihenfolge, bei Gleichstand Tabellenreihenfolge, neue
## dahinter). Die erste ist die Hauptrolle.
func npc_role_rows(npc_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if npc_id == "":
		return result
	var entries: Array = []
	var seen: Dictionary = {}
	var index := 0
	for row: TableRow in Data.rows(ROLE_TABLE):
		index += 1
		var npc := str(row.get_value("npc", ""))
		var key := role_key(npc, str(row.get_value("rolle", "")))
		seen[key] = true
		if npc != npc_id:
			continue
		var cells := current_row_cells(ROLE_TABLE, key)
		if not cells.is_empty():
			entries.append([_role_order(cells), index, key, cells])
	# Neue Zeilen (auch schon gespeicherte, solange Data nicht neu geladen ist).
	for key in changes.touched_keys(ROLE_TABLE):
		index += 1
		var cells := changes.get_row(ROLE_TABLE, key)
		if seen.has(key) or cells.is_empty() or str(cells.get("npc", "")) != npc_id:
			continue
		entries.append([_role_order(cells), index, key, cells])
	entries.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	for entry: Array in entries:
		result.append({"key": entry[2], "role": str((entry[3] as Dictionary).get("rolle", "")), "cells": entry[3]})
	return result


## Wert von reihenfolge (leer = 1, Standard des Schemas).
static func _role_order(cells: Dictionary) -> int:
	var text := str(cells.get("reihenfolge", "")).strip_edges()
	return text.to_int() if text != "" else 1


## Auswahl für den Parameter einer Rolle: [{"id", "label"}]. haendler =
## verschiedene Händler-IDs aus haendler.csv (sortiert), lehrer = Klassen
## (GameData.get_classes, „Name (id)“), sonst leer.
func npc_role_options(role_id: String) -> Array:
	var result: Array = []
	if StringName(role_id) == ROLE_MERCHANT:
		var ids: Dictionary = {}
		for row: TableRow in Data.rows("haendler"):
			var id := str(row.get_value("haendler", ""))
			if id != "":
				ids[id] = true
		var sorted := PackedStringArray(ids.keys())
		sorted.sort()
		for id in sorted:
			result.append({"id": id, "label": id})
	elif StringName(role_id) == ROLE_TRAINER:
		for class_data in GameData.get_classes():
			var id := String(class_data.id)
			var label := "%s (%s)" % [class_data.display_name, id] if class_data.display_name != "" else id
			result.append({"id": id, "label": label})
	return result


## IDs der Quests aus quests.csv, die den NPC als geber oder abgabe nennen.
func quest_users_of_npc(npc_id: String) -> PackedStringArray:
	var result := PackedStringArray()
	for row: TableRow in Data.quests():
		if str(row.get_value("geber", "")) == npc_id or str(row.get_value("abgabe", "")) == npc_id:
			result.append(row.id())
	return result


## Rollen, die der NPC noch nicht hat (Auswahl „Rolle hinzufügen“), in der
## Reihenfolge von NpcRoles.
func npc_free_roles(npc_id: String) -> PackedStringArray:
	var taken: Dictionary = {}
	for entry in npc_role_rows(npc_id):
		taken[entry["role"]] = true
	var result := PackedStringArray()
	for id: StringName in NpcRoles.get_ids():
		if not taken.has(String(id)):
			result.append(String(id))
	return result


## Rolle role_id für den NPC hinzufügen: ein Schritt „<npc>: Rolle <rolle>
## hinzufügen“. parameter: haendler = kleinste Händler-ID, lehrer = erste
## Klasse, sonst leer; reihenfolge = höchste des NPC + 1 (ohne Rolle 1).
## false (mit Hinweis) bei unbekanntem NPC oder unbekannter Rolle,
## vorhandener Rolle oder ohne Händler bzw. Klasse.
func add_npc_role(npc_id: String, role_id: String) -> bool:
	var reason := npc_role_add_error(npc_id, role_id)
	if reason != "":
		show_notice(reason)
		return false
	var options := npc_role_options(role_id)
	var parameter := str(options[0]["id"]) if not options.is_empty() else ""
	var rows := npc_role_rows(npc_id)
	var order := 0
	for entry in rows:
		order = maxi(order, _role_order(entry["cells"]))
	var key := role_key(npc_id, role_id)
	var cells := {"npc": npc_id, "rolle": role_id, "parameter": parameter, "text": "",
			"reihenfolge": str(order + 1), "notiz": ""}
	history.add_step("%s: Rolle %s hinzufügen" % [npc_id, role_id], _apply_role_add.bind(key, cells),
			_apply_role_remove.bind(key))
	return true


## Grund, warum die Rolle nicht hinzugefügt werden kann ("" = geht).
func npc_role_add_error(npc_id: String, role_id: String) -> String:
	if npc_cells(npc_id).is_empty():
		return UNKNOWN_NPC % npc_id
	if not NpcRoles.has_role(StringName(role_id)):
		return ROLE_UNKNOWN % role_id
	if npc_role_rows(npc_id).any(func(entry: Dictionary) -> bool: return entry["role"] == role_id):
		return ROLE_EXISTS % [npc_id, role_id]
	if StringName(role_id) == ROLE_MERCHANT and npc_role_options(role_id).is_empty():
		return ROLE_NO_MERCHANTS
	if StringName(role_id) == ROLE_TRAINER and npc_role_options(role_id).is_empty():
		return ROLE_NO_CLASSES
	return ""


## Grund, warum die Rolle nicht entfernt werden kann ("" = geht): die Rolle
## fehlt, oder questgeber bleibt, solange eine Quest den NPC nennt.
func npc_role_remove_error(npc_id: String, role_id: String) -> String:
	if current_row_cells(ROLE_TABLE, role_key(npc_id, role_id)).is_empty():
		return ROLE_MISSING % [npc_id, role_id]
	if StringName(role_id) == ROLE_QUEST_GIVER:
		var quests := quest_users_of_npc(npc_id)
		if not quests.is_empty():
			return ROLE_QUEST_KEPT % ", ".join(quests)
	return ""


## Rolle entfernen: ein Schritt „<npc>: Rolle <rolle> entfernen“; false (mit
## Hinweis) siehe npc_role_remove_error. Die übrigen Rollen behalten ihre
## reihenfolge (Lücken bleiben). einfach geht auch bei Gesprächsseiten (das
## Panel zeigt dann einen Hinweis).
func remove_npc_role(npc_id: String, role_id: String) -> bool:
	var reason := npc_role_remove_error(npc_id, role_id)
	if reason != "":
		show_notice(reason)
		return false
	var key := role_key(npc_id, role_id)
	var cells := current_row_cells(ROLE_TABLE, key)
	history.add_step("%s: Rolle %s entfernen" % [npc_id, role_id], _apply_role_remove.bind(key),
			_apply_role_add.bind(key, cells))
	return true


## Rolle früher (delta -1) oder später (+1): ein Schritt, der reihenfolge mit
## dem Nachbarn tauscht. Haben zwei Rollen des NPC denselben Wert, werden im
## selben Schritt vorher alle 1…n nummeriert (bisherige Sortierung). false an
## den Enden oder ohne die Rolle.
func move_npc_role(npc_id: String, role_id: String, delta: int) -> bool:
	var rows := npc_role_rows(npc_id)
	var index := -1
	for i in rows.size():
		if rows[i]["role"] == role_id:
			index = i
	var other := index + signi(delta)
	if index < 0 or delta == 0 or other < 0 or other >= rows.size():
		return false
	var orders: Array[int] = []
	var duplicate := false
	for entry in rows:
		var order := _role_order(entry["cells"])
		duplicate = duplicate or orders.has(order)
		orders.append(order)
	if duplicate:
		for i in orders.size():
			orders[i] = i + 1
	var swap := orders[index]
	orders[index] = orders[other]
	orders[other] = swap
	var before: Dictionary = {}
	var after: Dictionary = {}
	for i in rows.size():
		var cells: Dictionary = rows[i]["cells"]
		if str(orders[i]) == str(cells.get("reihenfolge", "")):
			continue
		before[rows[i]["key"]] = cells.duplicate()
		var changed := cells.duplicate()
		changed["reihenfolge"] = str(orders[i])
		after[rows[i]["key"]] = changed
	history.add_step("%s: Rolle %s %s" % [npc_id, role_id, "früher" if delta < 0 else "später"],
			_apply_role_rows.bind(after), _apply_role_rows.bind(before))
	return true


## Verlaufsschritt: neue Rollenzeile erscheint (bzw. eine entfernte wieder).
func _apply_role_add(key: String, cells: Dictionary) -> void:
	changes.add_row(ROLE_TABLE, key, cells)
	_role_applied(key)


## Verlaufsschritt: Rollenzeile verschwindet.
func _apply_role_remove(key: String) -> void:
	changes.remove_row(ROLE_TABLE, key, data_row_cells(ROLE_TABLE, key))
	_role_applied(key)


## Verlaufsschritt: mehrere Rollenzeilen setzen ({Schlüssel: Zellen}), dann
## eine Prüfung und ein row_applied.
func _apply_role_rows(rows: Dictionary) -> void:
	var first := ""
	for key: String in rows:
		changes.note_row_base(ROLE_TABLE, key, data_row_cells(ROLE_TABLE, key))
		changes.set_row(ROLE_TABLE, key, rows[key])
		if first == "":
			first = key
	_role_applied(first)


func _role_applied(key: String) -> void:
	run_table_check(ROLE_TABLE)
	row_applied.emit(ROLE_TABLE, key)
	_update_info()


# --- NPC-Eintrag löschen (#181) ---------------------------------------------------------

## Punkte, die den NPC setzen: {Gebietsname: Anzahl}. Gesucht wird in der
## laufenden Welt (alle Gebiete hängen in world.tscn), also gespeicherte und
## ungespeicherte Punkte; Dateien werden nicht gelesen. Ein eben gelöschter
## Punkt (queue_free, bis zum Bildende noch in der Gruppe) und Knoten
## außerhalb des Baums zählen nicht.
func npc_point_users(npc_id: String) -> Dictionary:
	var result := {}
	if npc_id == "" or not is_inside_tree():
		return result
	for node: Node in get_tree().get_nodes_in_group(NpcSpawnPoint.GROUP):
		if not is_instance_valid(node) or node.is_queued_for_deletion() or not node.is_inside_tree():
			continue
		if not node is NpcSpawnPoint or String((node as NpcSpawnPoint).npc_id) != npc_id:
			continue
		var zone := BuildSelection.zone_of(node)
		var zone_name := zone.get_display_name() if zone != null else _root_name(node)
		result[zone_name] = int(result.get(zone_name, 0)) + 1
	return result


## Name des obersten Knotens über node (ohne Gebiet).
static func _root_name(node: Node) -> String:
	var top := node
	while top.get_parent() != null and top.get_parent() != top.get_tree().root:
		top = top.get_parent()
	return String(top.name)


## Grund, warum der NPC nicht gelöscht werden kann ("" = geht): alle Gründe
## in einem Hinweis (Punkte je Gebiet mit Anzahl, Quest-IDs,
## Gesprächsseiten); unbekannte ID: UNKNOWN_NPC.
func npc_delete_error(npc_id: String) -> String:
	if npc_id == "" or npc_cells(npc_id).is_empty():
		return UNKNOWN_NPC % npc_id
	var reasons := PackedStringArray()
	var points := npc_point_users(npc_id)
	if not points.is_empty():
		var zones := PackedStringArray(points.keys())
		zones.sort()
		var parts := PackedStringArray()
		for zone_name in zones:
			parts.append("%s (%d)" % [zone_name, points[zone_name]])
		reasons.append(NPC_DELETE_POINTS % ", ".join(parts))
	var quests := quest_users_of_npc(npc_id)
	if not quests.is_empty():
		reasons.append(NPC_DELETE_QUESTS % ", ".join(quests))
	if not Data.npc_seiten(StringName(npc_id)).is_empty():
		reasons.append(NPC_DELETE_PAGES)
	return NPC_DELETE_KEPT % [npc_id, ", ".join(reasons)] if not reasons.is_empty() else ""


## NPC-Eintrag löschen (ohne Rückfrage): ein Schritt „NPC <id> löschen“, der
## zuerst alle Rollenzeilen (auch neue, ungespeicherte) und dann die
## NPC-Zeile entfernt. Rückgängig stellt alle Zeilen mit ihren früheren
## Zellen wieder her. false (mit Hinweis, ohne Änderung) siehe
## npc_delete_error.
func delete_npc(npc_id: String) -> bool:
	var reason := npc_delete_error(npc_id)
	if reason != "":
		show_notice(reason)
		return false
	var cells := npc_cells(npc_id)
	var roles := {}
	for entry in npc_role_rows(npc_id):
		roles[entry["key"]] = (entry["cells"] as Dictionary).duplicate()
	history.add_step("NPC %s löschen" % npc_id, _apply_npc_rows_remove.bind(npc_id, PackedStringArray(roles.keys())),
			_apply_npc_rows_add.bind(npc_id, cells, roles))
	return true


# --- Spawner anlegen, kopieren, löschen (#139) ----------------------------------------

## Eintrag für einen Spawnbereich unter Enemies (für _apply_add und den
## Szenen-Patcher): Marker3D mit enemy_spawn_area.gd, spawn_group und radius
## (Standard aus dem Skript: Zeile entfällt).
static func spawner_entry(node_name: String, group: String, radius: float, transform: Transform3D) -> Dictionary:
	return {"scene": "", "parent": String(ENEMIES), "name": node_name, "type": SPAWN_AREA_TYPE,
			"script": SPAWN_AREA_SCRIPT,
			"properties": {"spawn_group": StringName(group), "radius": radius},
			"defaults": {"radius": spawn_area_default_radius()},
			"transform": transform}


## Standardradius eines Spawnbereichs (Skript, gilt ohne radius-Zeile).
static func spawn_area_default_radius() -> float:
	var script := load(SPAWN_AREA_SCRIPT) as Script
	var value: Variant = script.get_property_default_value(&"radius") if script != null else null
	return float(value) if value != null else 6.0


## Kennung eines Gebiets in den Tabellen (ZoneData.id, z. B. „wolfswiese“).
static func zone_id(zone: WorldZone) -> String:
	return String(zone.data.id) if zone != null and zone.data != null else ""


## Neue, freie ID für spawngruppen.csv: base, sonst base_2, base_3 … Belegt
## ist jede ID aus der Tabelle (Daten und Datei) und jede in dieser Sitzung
## berührte (neu angelegte und noch nicht gespeichert gelöschte).
func new_spawn_id(base: String) -> String:
	return new_table_id(SPAWN_TABLE, base)


## Neue, freie ID für table wie new_spawn_id (seit #176 auch für npcs.csv).
func new_table_id(table: String, base: String) -> String:
	var taken: Dictionary = {}
	for row: TableRow in Data.rows(table):
		taken[row.id()] = true
	for key in changes.touched_keys(table):
		taken[key] = true
	var schema := table_saver.load_schema(table)
	var file := table_saver.target_file(table)
	if schema != null and FileAccess.file_exists(file):
		var text: String = TableTextPatcher.decode(FileAccess.get_file_as_bytes(file))["text"]
		for key: String in TableTextPatcher.read_table(text, schema).get("rows", {}):
			taken[key] = true
	if not taken.has(base):
		return base
	var n := 2
	while taken.has("%s_%d" % [base, n]):
		n += 1
	return "%s_%d" % [base, n]


## Zellen einer neuen Zeile ({Spalte: Text}): Standardwerte des Schemas
## (anzahl 1, respawn_s 180 …), sonst leer; gebiet = Gebiet, gegner =
## <gegner>:1, Stufen aus dem Gebiet (level_min/level_max, sonst 1).
func new_spawn_cells(zone: WorldZone, key: String, enemy_id: String) -> Dictionary:
	var cells := {}
	var schema := table_saver.load_schema(SPAWN_TABLE)
	if schema != null:
		for column in schema.columns:
			var normalized := TableTextPatcher.normalize(column, column.default_value)
			cells[column.name] = normalized[0] if normalized[1] == "" else ""
	var level_min := 1
	var level_max := 1
	if zone != null and zone.data != null:
		level_min = maxi(1, zone.data.level_min)
		level_max = maxi(level_min, zone.data.level_max)
	cells["id"] = key
	cells["gebiet"] = zone_id(zone)
	cells["gegner"] = "%s:1" % enemy_id
	cells["stufe_min"] = str(level_min)
	cells["stufe_max"] = str(level_max)
	return cells


## Spawner für enemy_id an Welt-X/Z setzen (Höhe = Gelände, Radius 6) unter
## Enemies des Gebiets an dieser Stelle, mit neuer Zeile in
## spawngruppen.csv. Ein Schritt im Verlauf; der neue Spawner ist danach
## ausgewählt. null (mit Hinweis) außerhalb aller Gebiete oder bei
## unbekanntem Gegner.
func place_spawner(enemy_id: String, world_xz: Vector2) -> EnemySpawnArea:
	var zone := zone_at(world_xz)
	if zone == null:
		show_notice(OUTSIDE_ZONES)
		_show_message(OUTSIDE_ZONES)
		return null
	if enemy_id == "" or Data.gegner(StringName(enemy_id)) == null:
		show_notice(UNKNOWN_ENEMY % enemy_id)
		return null
	var key := new_spawn_id("%s_%s" % [zone_id(zone), enemy_id])
	var node_name := unique_node_name(zone, ENEMIES, enemy_id.to_pascal_case())
	var world := Vector3(world_xz.x, ground_height(world_xz.x, world_xz.y), world_xz.y)
	var entry := spawner_entry(node_name, key, spawn_area_default_radius(),
			Transform3D(Basis.IDENTITY, _to_parent_local(zone, ENEMIES, world)))
	return _spawner_add_step("%s setzen" % node_name, zone.scene_file_path, entry, key,
			new_spawn_cells(zone, key, enemy_id))


## Kopie eines Spawnbereichs mit Radius an world: gleicher Radius und
## gleiche Drehung, eigene Zeile mit den Werten des Originals (ID ohne
## endende _<Zahl>, hochgezählt), Name des Originals plus Zahl.
func _duplicate_spawner(area: EnemySpawnArea, world: Vector3) -> EnemySpawnArea:
	var source := String(area.spawn_group)
	var cells := current_row_cells(SPAWN_TABLE, source)
	if cells.is_empty():
		show_notice(GROUP_MISSING % source)
		return null
	var zone := BuildSelection.zone_of(area)
	var key := new_spawn_id(_strip_suffix(source, "_"))
	cells["id"] = key
	var node_name := unique_node_name(zone, ENEMIES, _strip_suffix(String(area.name), ""))
	var entry := spawner_entry(node_name, key, area.radius,
			Transform3D(area.transform.basis, _to_parent_local(zone, ENEMIES, world)))
	return _spawner_add_step("%s kopieren" % area.name, zone.scene_file_path, entry, key, cells)


## Spawnbereich löschen; seine Zeile fällt nur mit weg, wenn kein anderer
## Bereich (alle Gebiete, auch ungespeicherte) und kein Platzhalter-Pfosten
## sie nutzt. Sonst Hinweis „Gruppe … bleibt (noch 2 Bereiche)“.
func _delete_spawner(area: EnemySpawnArea) -> bool:
	var zone_path := BuildSelection.zone_path_of(area)
	var node_path := BuildSelection.node_path_of(area)
	var key := String(area.spawn_group)
	var cells := current_row_cells(SPAWN_TABLE, key)
	var users := spawn_group_users(key, area)
	var drop_row := users == 0 and not cells.is_empty()
	var row_key := key if drop_row else ""
	var entry := _entry_of(area)
	history.add_step("%s löschen" % area.name,
			_apply_spawner_remove.bind(zone_path, node_path, row_key, data_row_cells(SPAWN_TABLE, key)),
			_apply_spawner_add.bind(zone_path, entry, row_key, cells))
	if users > 0:
		show_notice(GROUP_KEPT % [key, users, "Bereich" if users == 1 else "Bereiche"])
	return true


## Anzahl der Nutzer einer Spawngruppe außer except: Spawnbereiche aller
## Gebiete (auch neue, ungespeicherte) und Platzhalter-Pfosten mit
## spawn_group_id.
func spawn_group_users(key: String, except: Node = null) -> int:
	var count := 0
	var seen: Dictionary = {}
	var nodes: Array = get_tree().get_nodes_in_group(EnemySpawnArea.GROUP)
	nodes.append_array(get_selectable_nodes())
	for node: Variant in nodes:
		if not is_instance_valid(node) or node == except or seen.has(node) or not (node as Node).is_inside_tree():
			continue
		seen[node] = true
		if node is EnemySpawnArea and String((node as EnemySpawnArea).spawn_group) == key:
			count += 1
		elif node is PlaceholderPost and String((node as PlaceholderPost).spawn_group_id) == key:
			count += 1
	return count


## Schritt „Spawner erscheint“ (Knoten und neue Zeile) anlegen und
## ausführen; der neue Spawnbereich.
func _spawner_add_step(step_name: String, zone_path: String, entry: Dictionary, key: String,
		cells: Dictionary) -> EnemySpawnArea:
	var node_path := "%s/%s" % [entry["parent"], entry["name"]]
	history.add_step(step_name, _apply_spawner_add.bind(zone_path, entry, key, cells),
			_apply_spawner_remove.bind(zone_path, node_path, key, {}))
	return find_zone_node(zone_path, node_path) as EnemySpawnArea


## Verlaufsschritt: Zeile key (falls angegeben) erscheint mit cells, dann der
## Knoten (er wird ausgewählt und zeigt die Zeile im Panel).
func _apply_spawner_add(zone_path: String, entry: Dictionary, key: String, cells: Dictionary) -> void:
	if key != "":
		changes.add_row(SPAWN_TABLE, key, cells)
	_apply_add(zone_path, entry)
	run_table_check(SPAWN_TABLE)
	if key != "":
		row_applied.emit(SPAWN_TABLE, key)


## Verlaufsschritt: Knoten verschwindet, dann die Zeile key (falls
## angegeben; base = Zellen in der Datei, falls sie nie berührt wurde).
func _apply_spawner_remove(zone_path: String, node_path: String, key: String, base: Dictionary) -> void:
	_apply_remove(zone_path, node_path)
	if key != "":
		changes.remove_row(SPAWN_TABLE, key, base)
	run_table_check(SPAWN_TABLE)


## Endung entfernen: „training_woelfe_2“ → „training_woelfe“ (separator
## „_“), „Woelfe2“ → „Woelfe“ (separator "").
static func _strip_suffix(text: String, separator: String) -> String:
	var regex := RegEx.create_from_string("%s\\d+$" % separator)
	var stripped := regex.sub(text, "")
	return stripped if stripped != "" else text


# --- Wegpunkte (#146) -----------------------------------------------------------------

## Lage des Knotens „Route“ eines Bereichs: vorhanden, sonst die Lage aus
## der Datei (Basis in changes, falls die Route zwischendurch ganz gelöscht
## wurde), sonst die Einheitsmatrix.
func route_frame(area: EnemySpawnArea) -> Transform3D:
	var route := area.get_route_node()
	if route != null:
		return route.transform
	var base := changes.get_route_base(BuildSelection.zone_path_of(area), BuildSelection.node_path_of(area))
	if not (base.get("points", []) as Array).is_empty():
		return base.get("transform", Transform3D.IDENTITY)
	return Transform3D.IDENTITY


## Welt-X/Z → X/Z in den Koordinaten von „Route“ (an der Gebietsgrenze
## geklemmt; die Höhe gehört nicht dazu).
func route_local_xz(area: EnemySpawnArea, world_xz: Vector2) -> Vector2:
	var zone := BuildSelection.zone_of(area)
	if zone != null:
		world_xz = BuildSelection.clamp_to_rect(zone.get_rect(), world_xz)
	var frame := area.global_transform * route_frame(area)
	var local := frame.affine_inverse() * Vector3(world_xz.x, frame.origin.y, world_xz.y)
	return Vector2(local.x, local.z)


## X/Z der Wegpunkte eines Stands (Koordinaten von „Route“).
static func route_xz_list(state: Dictionary) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for point: Dictionary in state.get("points", []):
		var t: Transform3D = point.get("transform", Transform3D.IDENTITY)
		result.append(Vector2(t.origin.x, t.origin.z))
	return result


## Name für einen neuen Wegpunkt: Wegpunkt1, Wegpunkt2 … (vorhandene und
## noch in der Datei stehende, gelöschte Namen werden übersprungen).
func new_waypoint_name(area: EnemySpawnArea) -> String:
	var taken: Dictionary = {}
	for marker in BuildSelection.route_markers(area):
		taken[String(marker.name)] = true
	var base := changes.get_route_base(BuildSelection.zone_path_of(area), BuildSelection.node_path_of(area))
	for point: Dictionary in base.get("points", []):
		taken[String(point.get("name", ""))] = true
	var n := 1
	while taken.has("%s%d" % [WAYPOINT_PREFIX, n]):
		n += 1
	return "%s%d" % [WAYPOINT_PREFIX, n]


## Wegpunkt an Welt-X/Z hinten anhängen bzw. seit #151 an Stelle index
## einfügen (an der Gebietsgrenze geklemmt, Höhe 0 in „Route“). Ein Schritt
## im Verlauf. false (mit Hinweis) bei festen Punkten, zu vielen Wegpunkten
## oder zu kleinem Abstand zu den Nachbarn (beim Einfügen auf der
## Schlusslinie eines Rundlaufs, closing, auch zum ersten).
func add_route_point(area: EnemySpawnArea, world_xz: Vector2, index := -1, closing := false) -> bool:
	if not BuildSelection.can_have_route(area):
		show_notice(BuildSelection.ROUTE_FIXED_POINTS)
		return false
	var before := BuildSelection.route_state(area)
	var points: Array = before["points"]
	if points.size() >= settings.route_max_points:
		show_notice(ROUTE_MAX_POINTS % settings.route_max_points)
		return false
	var append := not closing and (index < 0 or index >= points.size())
	if index < 0 or index > points.size():
		index = points.size()
	var xz := route_local_xz(area, world_xz)
	var with_new := route_xz_list(before)
	with_new.insert(index, xz)
	var too_close := not BuildSelection.route_point_allowed(with_new, index, xz, settings.route_min_distance)
	# Schlusslinie eines Rundlaufs: Nachbar ist auch der erste Wegpunkt.
	if closing and not points.is_empty():
		too_close = too_close or with_new[0].distance_to(xz) < settings.route_min_distance - 0.0001
	if too_close:
		show_notice(ROUTE_TOO_CLOSE % StatFormat.number(settings.route_min_distance, 1))
		return false
	var after := before.duplicate(true)
	after["transform"] = route_frame(area)
	var point_name := new_waypoint_name(area)
	(after["points"] as Array).insert(index, {"name": point_name, "transform": Transform3D(Basis.IDENTITY, Vector3(xz.x, 0.0, xz.y))})
	commit_route(area, before, after, ("%s: %s setzen" if append else "%s: %s einfügen") % [area.name, point_name])
	return true


## Wegpunkt index löschen (ein Schritt im Verlauf). Der letzte nimmt
## „Route“ mit.
func remove_route_point(area: EnemySpawnArea, index: int) -> bool:
	var before := BuildSelection.route_state(area)
	var points: Array = before["points"]
	if index < 0 or index >= points.size():
		return false
	var after := before.duplicate(true)
	var point_name := String((after["points"] as Array)[index]["name"])
	(after["points"] as Array).remove_at(index)
	commit_route(area, before, after, "%s: %s löschen" % [area.name, point_name])
	return true


## Wegpunkt index um delta Stellen verschieben (#151, −1 „Früher“, +1
## „Später“), ohne Abstandsprüfung. Ein Schritt im Verlauf. false am Rand.
func move_route_point_order(area: EnemySpawnArea, index: int, delta: int) -> bool:
	var before := BuildSelection.route_state(area)
	var points: Array = before["points"]
	var target := index + delta
	if index < 0 or index >= points.size() or target < 0 or target >= points.size() or delta == 0:
		return false
	var after := before.duplicate(true)
	var point: Dictionary = (after["points"] as Array).pop_at(index)
	(after["points"] as Array).insert(target, point)
	commit_route(area, before, after, "%s: %s %s" % [area.name, point["name"], "früher" if delta < 0 else "später"])
	return true


## Route ganz entfernen (#151): alle Wegpunkte und der Knoten „Route“, ein
## Schritt im Verlauf, ohne Rückfrage. route_modus bleibt stehen.
func remove_route(area: EnemySpawnArea) -> bool:
	if area == null or BuildSelection.route_markers(area).is_empty():
		return false
	var before := BuildSelection.route_state(area)
	var after := before.duplicate(true)
	after["points"] = []
	commit_route(area, before, after, "%s: Route entfernen" % area.name)
	return true


## Wegpunkt index sofort verschieben, ohne Verlaufseintrag (Vorschau beim
## Ziehen). local_xz in den Koordinaten von „Route“.
func preview_route_point(area: EnemySpawnArea, index: int, local_xz: Vector2) -> void:
	var markers := BuildSelection.route_markers(area)
	if index < 0 or index >= markers.size():
		return
	markers[index].position.x = local_xz.x
	markers[index].position.z = local_xz.y
	_update_info()


## Wegpunkte von before nach after als Schritt im Verlauf (setzt after).
func commit_route(area: EnemySpawnArea, before: Dictionary, after: Dictionary, step_name: String) -> void:
	if not BuildSelection.is_spawn_area(area):
		return
	if BuildChanges.routes_equal(before, after):
		_set_route_nodes(area, before)
		return
	var zone_path := BuildSelection.zone_path_of(area)
	var node_path := BuildSelection.node_path_of(area)
	changes.note_route_base(zone_path, node_path, before)
	history.add_step(step_name, apply_route.bind(zone_path, node_path, after),
			apply_route.bind(zone_path, node_path, before))


## Verlaufsschritt: Wegpunkte setzen, als ungespeichert merken, Bereich
## auswählen, Anzeige auffrischen.
func apply_route(zone_path: String, node_path: String, state: Dictionary) -> void:
	var area := find_zone_node(zone_path, node_path) as EnemySpawnArea
	if area == null:
		push_warning("BuildMode: Spawnbereich %s in %s nicht gefunden." % [node_path, zone_path])
		return
	changes.note_route_base(zone_path, node_path, BuildSelection.route_state(area))
	_set_route_nodes(area, state)
	changes.set_route(zone_path, node_path, state)
	if _active:
		select_node(area)
		_refresh_spawn_overlay()
	route_applied.emit(zone_path, node_path)
	check_changed.emit()
	_update_info()


## Knoten „Route“ und Wegpunkte (Marker3D) auf den Stand bringen: fehlende
## anlegen, überzählige entfernen, Reihenfolge und Lage setzen; ohne
## Wegpunkte fällt „Route“ weg.
func _set_route_nodes(area: EnemySpawnArea, state: Dictionary) -> void:
	var zone := BuildSelection.zone_of(area)
	var points: Array = state.get("points", [])
	var route := area.get_route_node()
	if points.is_empty():
		if route != null:
			area.remove_child(route)
			route.queue_free()
		return
	if route == null:
		route = Node3D.new()
		route.name = EnemySpawnArea.ROUTE_NODE
		route.transform = state.get("transform", Transform3D.IDENTITY)
		area.add_child(route)
		route.owner = zone
	var existing: Dictionary = {}
	for marker in BuildSelection.route_markers(area):
		existing[String(marker.name)] = marker
	var keep: Dictionary = {}
	for point: Dictionary in points:
		keep[String(point["name"])] = true
	for point_name: String in existing:
		if not keep.has(point_name):
			route.remove_child(existing[point_name])
			(existing[point_name] as Node).queue_free()
	for i in points.size():
		var point: Dictionary = points[i]
		var marker: Marker3D = existing.get(String(point["name"]))
		if marker == null:
			marker = Marker3D.new()
			marker.name = String(point["name"])
			route.add_child(marker)
			marker.owner = zone
		marker.transform = point.get("transform", Transform3D.IDENTITY)
		route.move_child(marker, i)


# --- Verlauf (#131) ----------------------------------------------------------------

## Rückgängig (nur im Bau-Modus).
func undo() -> bool:
	if not _active:
		return false
	_cancel_tool_drag()
	return history.undo()


## Wiederholen (nur im Bau-Modus).
func redo() -> bool:
	if not _active:
		return false
	_cancel_tool_drag()
	return history.redo()


func get_undo_button() -> Button:
	return _undo_button


func get_redo_button() -> Button:
	return _redo_button


## Zeile fürs Infofeld, z. B. „Ungespeichert: Wolfswiese, Startdorf (3 Objekte)“,
## seit #107 mit Tabellen: „Ungespeichert: Trainingsgelände, spawngruppen.csv
## (1 Objekt, 1 Zeile)“.
func unsaved_text() -> String:
	return "Ungespeichert: %s (%s)" % [", ".join(_unsaved_names()), _unsaved_counts()]


## Hinweis beim Ausschalten, z. B. „Ungespeichert: 2 Gebiete“ bzw.
## „Ungespeichert: 1 Gebiet, 1 Tabelle“.
func unsaved_message() -> String:
	var parts := PackedStringArray()
	var zones := changes.get_dirty_zones().size()
	var tables := changes.get_dirty_tables().size()
	if zones > 0 or tables == 0:
		parts.append("%d %s" % [zones, "Gebiet" if zones == 1 else "Gebiete"])
	if tables > 0:
		parts.append("%d %s" % [tables, "Tabelle" if tables == 1 else "Tabellen"])
	return "Ungespeichert: %s" % ", ".join(parts)


func _unsaved_names() -> PackedStringArray:
	var names: PackedStringArray = []
	for zone_path in changes.get_dirty_zones():
		names.append(_zone_display_name(zone_path))
	for table in changes.get_dirty_tables():
		names.append(table + ".csv")
	return names


## „3 Objekte“, „1 Objekt, 2 Zeilen“ oder „1 Zeile“.
func _unsaved_counts() -> String:
	var parts := PackedStringArray()
	var count := changes.dirty_node_count()
	var rows := changes.dirty_row_count()
	if count > 0 or rows == 0:
		parts.append("%d %s" % [count, "Objekt" if count == 1 else "Objekte"])
	if rows > 0:
		parts.append("%d %s" % [rows, "Zeile" if rows == 1 else "Zeilen"])
	return ", ".join(parts)


func _zone_display_name(zone_path: String) -> String:
	for zone in get_tree().get_nodes_in_group(WorldZone.GROUP):
		if zone.scene_file_path == zone_path:
			return (zone as WorldZone).get_display_name()
	return zone_path.get_file().get_basename()


func _update_history_buttons() -> void:
	if _undo_button != null:
		_undo_button.disabled = not history.can_undo()
	if _redo_button != null:
		_redo_button.disabled = not history.can_redo()


func _on_changes_changed() -> void:
	if _save_button != null:
		# Seit #107 auch gesperrt, solange die Prüfung Fehler meldet.
		_save_button.disabled = not changes.has_dirty() or not is_check_ok()
	# Fenster schließen nur mit Rückfrage, solange etwas ungespeichert ist.
	if is_inside_tree():
		get_tree().auto_accept_quit = not changes.has_dirty()


func _cancel_tool_drag() -> void:
	if _active_tool != null:
		_active_tool.cancel_drag()


## Beschriftung mit Tastenkürzel, z. B. „Rückgängig (Strg+Z)“.
static func _command_text(text: String, action: StringName) -> String:
	var key := InputLabels.shortcut_for_action(action)
	return "%s (%s)" % [text, key] if key != "" else text


## Wie Rect2.has_point, aber mit Rand (geklemmte Objekte stehen genau darauf).
static func _rect_contains(rect: Rect2, point: Vector2) -> bool:
	const EPS := 0.0001
	return point.x >= rect.position.x - EPS and point.x <= rect.end.x + EPS \
			and point.y >= rect.position.y - EPS and point.y <= rect.end.y + EPS


# --- Speichern (#132) --------------------------------------------------------------

func get_save_button() -> Button:
	return _save_button


func has_unsaved() -> bool:
	return changes.has_dirty()


## Alle ungespeicherten Gebiete und (seit #107) Tabellen speichern, alles
## oder nichts: erst ein Trockenlauf aller Ziele, dann die Tabellen, dann
## die Gebiete; schlägt ein Schreiben fehl, werden die schon geschriebenen
## Dateien aus ihren Sicherungen zurückgespielt. Ergebnis: {"ok": alles
## geschrieben (oder nichts zu tun), "saved": Anzahl geschriebener Dateien,
## "lines": Meldungszeilen, "results": Ergebnisse von BuildSaver.save_zone
## und TableSaver.save_table, "restored": zurückgespielte Dateien}.
## Die Zeilen stehen SAVE_REPORT_SECONDS lang im Infofeld; ein Fehler
## erscheint zusätzlich oben in der Mitte.
## Seit #176 verliert ein Textfeld zuerst den Fokus: eine noch nicht
## übernommene Eingabe (z. B. im Feld der Begrüßungen, das erst beim
## Verlassen übernimmt) wird so vor dem Speichern übernommen.
func save() -> Dictionary:
	if is_inside_tree() and _typing_focus():
		get_viewport().gui_release_focus()
	var report := {"ok": true, "saved": 0, "lines": PackedStringArray(), "results": [], "restored": []}
	var lines := PackedStringArray()
	if not editor_check.call():
		report["ok"] = false
		lines.append(SAVE_EDITOR_ONLY)
	elif not changes.has_dirty():
		lines.append(NOTHING_TO_SAVE)
	elif _input_errors > 0:
		report["ok"] = false
		lines.append("Nicht gespeichert: %s" % _input_error_lines()[0])
	elif not changes.get_incomplete_routes().is_empty():
		report["ok"] = false
		var first: Dictionary = changes.get_incomplete_routes()[0]
		lines.append("Nicht gespeichert: %s" % (ROUTE_INCOMPLETE_LINE % first["node_path"]))
	else:
		_save_all(report, lines)
	report["lines"] = lines
	_save_report = lines
	_save_report_until_msec = Time.get_ticks_msec() + int(SAVE_REPORT_SECONDS * 1000.0)
	_update_info()
	if not report["ok"]:
		for line in lines:
			if line.begins_with("Nicht gespeichert"):
				_show_message(line)
				break
	saved.emit(report)
	return report


## Gemeinsames Speichern (#107): Trockenlauf, Tabellen, Gebiete, bei Fehler
## zurückspielen.
func _save_all(report: Dictionary, lines: PackedStringArray) -> void:
	var tables := changes.get_dirty_tables()
	var zones := changes.get_dirty_zones()
	# 1. Trockenlauf aller Ziele: nichts wird geschrieben, solange einer
	# scheitert. Die Tabellen seit #179 gemeinsam (TableSaver.check_tables).
	var failed := false
	var specs := _table_specs(tables)
	if not tables.is_empty():
		var checked := table_saver.check_tables(specs)
		for table in tables:
			var check: Dictionary = checked["tables"][table]
			_table_checks[table] = check
			if not check["ok"]:
				failed = true
				lines.append("Nicht gespeichert: %s: %s" % [BuildSaver.display_path(check["file"]), check["error"]])
		if not checked["ok"] and not failed:
			failed = true
			lines.append("Nicht gespeichert: %s" % checked["error"])
	for zone_path in zones:
		var check := saver.save_zone(zone_path, changes.get_changes(zone_path), changes.get_added(zone_path),
				changes.get_removed(zone_path), changes.get_property_changes(zone_path), true, changes.get_route_changes(zone_path))
		if not check["ok"]:
			failed = true
			lines.append("Nicht gespeichert: %s: %s" % [BuildSaver.display_path(check["file"]), check["error"]])
	if failed:
		report["ok"] = false
		if tables.size() + zones.size() > 1:
			lines.append(NOTHING_WRITTEN)
		check_changed.emit()
		return
	# 2. Tabellen, 3. Gebiete; geschriebene Dateien mit Sicherung merken.
	var written: Array[Dictionary] = []
	var saved_lines := PackedStringArray()
	var table_results: Array[Dictionary] = []
	if not tables.is_empty():
		table_results = table_saver.save_tables(specs)
	for result in table_results:
		report["results"].append(result)
		var shown := BuildSaver.display_path(result["file"])
		if not result["ok"]:
			_fail_and_restore(report, lines, written, "Nicht gespeichert: %s: %s" % [shown, result["error"]])
			return
		if result["backup"] != "":
			written.append({"file": result["file"], "backup": result["backup"], "table": true})
		var count: int = result["count"]
		saved_lines.append("Gespeichert: %s (%d %s)" % [shown, count, "Zeile" if count == 1 else "Zeilen"])
	var zones_saved := 0
	for zone_path in zones:
		var result := saver.save_zone(zone_path, changes.get_changes(zone_path), changes.get_added(zone_path),
				changes.get_removed(zone_path), changes.get_property_changes(zone_path), false,
				changes.get_route_changes(zone_path))
		report["results"].append(result)
		var shown := BuildSaver.display_path(result["file"])
		if not result["ok"]:
			_fail_and_restore(report, lines, written, "Nicht gespeichert: %s: %s" % [shown, result["error"]])
			return
		if result["backup"] != "":
			written.append({"file": result["file"], "backup": result["backup"], "table": false})
		zones_saved += 1
		var count: int = result["count"]
		saved_lines.append("Gespeichert: %s (%d %s)" % [shown, count, "Objekt" if count == 1 else "Objekte"])
		if result["editor_open"]:
			saved_lines.append("Achtung: %s ist im Godot-Editor offen (laut Editor-Layout)." % shown)
	# 4. Alles geschrieben: sauber, Tabellen neu laden.
	for table in tables:
		changes.mark_table_saved(table)
		_table_checks.erase(table)
	for zone_path in zones:
		changes.mark_saved(zone_path)
	report["saved"] = tables.size() + zones_saved
	# „Wo benutzt?“ (#163) zählt den gespeicherten Stand: neu lesen.
	if zones_saved > 0:
		_asset_usage = null
	lines.append_array(saved_lines)
	if not tables.is_empty() and table_saver.reload():
		lines.append(TABLES_RELOADED)
	if zones_saved > 0:
		lines.append(EDITOR_RELOAD_HINT)
	check_changed.emit()


## Schreiben fehlgeschlagen: schon geschriebene Dateien zurückspielen
## (jüngste zuerst), nichts als gespeichert markieren.
func _fail_and_restore(report: Dictionary, lines: PackedStringArray, written: Array[Dictionary],
		reason: String) -> void:
	report["ok"] = false
	lines.append(reason)
	for i in range(written.size() - 1, -1, -1):
		var entry: Dictionary = written[i]
		var error: String = table_saver.restore(entry["file"], entry["backup"]) if entry["table"] \
				else saver.restore(entry["file"], entry["backup"])
		var shown := BuildSaver.display_path(entry["file"])
		if error == "":
			report["restored"].append(entry["file"])
			lines.append(RESTORED_LINE % shown)
		else:
			lines.append("Zurückspielen fehlgeschlagen: %s: %s (Sicherung: %s)" % [shown, error,
					ProjectSettings.globalize_path(entry["backup"])])
	check_changed.emit()


## Zeilen des letzten Speicherns, solange sie im Infofeld stehen.
func get_save_report() -> PackedStringArray:
	return _save_report if Time.get_ticks_msec() < _save_report_until_msec else PackedStringArray()


# --- Rückfrage vor dem Verlassen (#132) ----------------------------------------------

func get_leave_dialog() -> MessageDialog:
	return _leave_dialog


## Vor dem Verlassen der Welt (Spielmenü, Fenster schließen): ohne
## ungespeicherte Änderungen gleich on_done aufrufen (true), sonst die
## Rückfrage „Speichern / Verwerfen / Abbrechen“ öffnen (false). Speichern
## ruft on_done nur bei Erfolg auf, Verwerfen immer, Abbrechen nie.
func confirm_leave(on_done: Callable) -> bool:
	if not changes.has_dirty():
		on_done.call()
		return true
	_leave_callback = on_done
	_leave_dialog.open(LEAVE_TITLE, leave_question(), "Speichern", "Abbrechen", "Verwerfen")
	return false


## Text der Rückfrage, z. B. „Ungespeicherte Änderungen in 2 Gebieten
## (3 Objekte): Wolfswiese, Startdorf.“, seit #107 mit Tabellen
## „… in 1 Gebiet und 1 Tabelle (1 Objekt, 1 Zeile): Trainingsgelände,
## spawngruppen.csv.“
func leave_question() -> String:
	var zones := changes.get_dirty_zones().size()
	var tables := changes.get_dirty_tables().size()
	var where := ""
	if zones > 0 or tables == 0:
		where = "%d %s" % [zones, "Gebiet" if zones == 1 else "Gebieten"]
	if tables > 0:
		where += "%s%d %s" % [" und " if where != "" else "", tables, "Tabelle" if tables == 1 else "Tabellen"]
	return "Ungespeicherte Änderungen in %s (%s): %s." % [where, _unsaved_counts(), ", ".join(_unsaved_names())]


func _on_leave_save() -> void:
	if save()["ok"]:
		_finish_leave()
	else:
		# Spiel bleibt offen; der Grund steht oben in der Mitte.
		_leave_callback = Callable()


func _on_leave_discard() -> void:
	changes.clear()
	_finish_leave()


func _finish_leave() -> void:
	var callback := _leave_callback
	_leave_callback = Callable()
	if callback.is_valid():
		callback.call()


func _notification(what: int) -> void:
	# Fenster schließen (X, Alt+F4): auto_accept_quit ist bei Ungespeichertem
	# aus; erst fragen, dann selbst beenden.
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree() and changes.has_dirty() \
			and _leave_dialog != null and not _leave_dialog.visible:
		confirm_leave(func() -> void: get_tree().quit())
