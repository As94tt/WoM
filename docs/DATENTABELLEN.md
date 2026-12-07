# Datentabellen – Anleitung

Flache Spieldaten (Gegner, Gegenstände, Beute, Spawns, Werte pro Stufe, Fähigkeitswerte, Konstanten, Völker) stehen in Tabellen, die man mit Excel oder LibreOffice bearbeiten kann. Strukturierte Daten (Aufbau von Fähigkeiten, Auren, Talente, Klassen, Gebiete) bleiben als `.tres` und holen ihre Zahlen aus den Tabellen.

- **Tabellen:** `game/data/tables/<name>.csv`
- **Schemas** (welche Spalten es gibt, Typ, Pflichtfeld, Standardwert, erlaubte Werte): `game/data/schemas/<name>.tres`
- **Spaltenübersicht:** weiter unten in dieser Datei. Sie wird aus den Schemas erzeugt und nicht von Hand geändert.

## 1. Tabellen öffnen und richtig speichern

Die Dateien sind CSV mit **Semikolon** als Trennzeichen und **UTF-8** als Zeichenkodierung.

**Excel**

1. Datei per Doppelklick öffnen. Umlaute und Spalten sollten richtig angezeigt werden.
2. Bearbeiten.
3. Speichern über *Datei → Speichern unter* und als Dateityp **„CSV UTF-8 (durch Trennzeichen getrennt)“** wählen.
   Nicht „CSV (Trennzeichen-getrennt)“ nehmen: Dann gehen die Umlaute kaputt, und das Spiel meldet „Die Datei ist nicht als UTF-8 gespeichert“.
4. Excel nimmt das Trennzeichen aus den Windows-Ländereinstellungen. Bei deutscher Einstellung ist es das Semikolon. Bei englischer Einstellung schreibt Excel Kommas. Dann meldet das Spiel fehlende Spalten.
5. Zahlen mit Komma schreiben (`1,5`). Ein Punkt (`1.5`) wird vom Spiel auch verstanden, aber deutsches Excel macht daraus gern ein Datum.

**LibreOffice Calc**

1. Datei öffnen. Im Fenster „Textimport“: Zeichensatz **Unicode (UTF-8)**, Trennoptionen **nur Semikolon**, Zeichenketten-Trenner `"`.
2. Bearbeiten.
3. Speichern mit *Strg+S* und **„Aktuelles Format beibehalten“** wählen. Wenn LibreOffice nach den Optionen fragt: Feldtrenner `;`, Zeichensatz UTF-8.

**Danach prüfen:** Im laufenden Spiel (Entwicklungsmodus) **F6** drücken oder im Entwickler-Panel (F10) „Tabellen neu laden“ wählen. Ohne das Spiel geht es auch über die Eingabeaufforderung:

```
godot --headless --path game -- --daten-pruefen
```

`godot` steht für das Godot-Programm, z. B. `Godot_v4.7.2-stable_win64_console.exe`. Die Ausgabe ist „alles in Ordnung“ oder eine Fehlerliste.

**Automatische Tests (#34):** Die Formeln der Trefferberechnung (Würfel, Rüstung, Krit, Blocken, Heilung …) prüft ein eigener kleiner Test-Runner ohne Fenster. Nach Änderungen an Kampfkonstanten oder -formeln ausführen (Rückgabewert 1 bei Fehlern):

```
godot --headless --path game -- --tests
```

Nur eine Sammlung: `--tests=hit_formulas`. Die Tests liegen in `game/scripts/tests/` (`test_*.gd`).

## 2. So ist eine Tabelle aufgebaut

- **Erste Zeile:** die Spaltennamen. Reihenfolge egal, Namen genau wie in der Übersicht unten.
- **Zeilen mit `#` am Anfang** und **leere Zeilen** ignoriert das Spiel. Sie sind für Kommentare und Gliederung gedacht.
- **Spalte `notiz`:** Jede Tabelle hat sie. Hier kann man frei Anmerkungen schreiben, das Spiel ignoriert sie.
- **IDs:** nur Kleinbuchstaben, Ziffern und `_`, z. B. `wolf_jung`. Eine ID ist innerhalb der Tabelle eindeutig und wird **nie geändert**, denn andere Tabellen und gespeicherte Charaktere verweisen über sie. Namen dagegen darf man jederzeit ändern.
- **Leere Zelle:** Das Spiel nimmt den Standardwert aus der Übersicht. Ein Pflichtfeld darf nicht leer sein.
- **Listen in einer Zelle:** mit `|` trennen, z. B. `feuerball|frostnova`.
- **Werte-Paare in einer Zelle:** `schluessel:wert`, mit `|` getrennt, z. B. `wolf_jung:3|grauschnauze:1`.
- **Ja/Nein:** `ja` oder `nein` (auch `wahr`/`falsch` geht).
- **Text mit Semikolon:** Den Text in Anführungszeichen setzen. Excel und LibreOffice machen das beim Speichern automatisch.

## 3. Beispiele

### Einen neuen Gegner anlegen

1. `gegner.csv` öffnen und eine Zeile ergänzen, z. B.:
   `wolf_alt;Alter Wolf;;tier;normal;feindlich;nahkampf;2;physisch;1,2;1;1;1;5;0;0;;;;wolf_jung;;1;;`
2. Pflicht sind `id`, `name` und `familie` (ID aus `familien.csv`; eine neue Familie ist eine neue Zeile dort). Für die anderen Spalten gilt der Standardwert, wenn die Zelle leer bleibt.
3. Leben und Schaden stehen nicht beim Gegner. Sie kommen aus `gegner_stufenwerte.csv` (je Stufe), werden mit dem Rang aus `gegner_raenge.csv` multipliziert und mit `leben_mod`, `schaden_mod` usw. angepasst. `1,2` bei `leben_mod` heißt: 20 % mehr Leben.
4. Speichern, F6 drücken bzw. `--daten-pruefen` ausführen.

### Gegner in einem Gebiet erscheinen lassen

1. Das Gebiet muss in `gebiete.csv` stehen (die ID wie in `game/data/zones/`, z. B. `wolfswiese`).
2. In `spawngruppen.csv` eine Gruppe anlegen:
   `wolfswiese_alte;wolfswiese;wolf_alt:1;3;4;2;240;nein;;0;0;0;0;;`
   Das heißt: Alte Wölfe der Stufe 3–4, zwei gleichzeitig, jeder erscheint 240 s nach seinem Tod neu (eigener Timer je Gegner), sie greifen nicht gemeinsam an. Die Stufe wird bei jedem Erscheinen zufällig zwischen `stufe_min` und `stufe_max` gewürfelt. Mehrere Gegnertypen mischt man mit Gewichtung, z. B. `wolf_jung:3|wolf_alt:1` (drei von vier sind junge Wölfe).
3. **Seltene Gegner** stehen nicht in der Gewichtung, sondern in `selten_gegner` (höchstens einer gleichzeitig je Spawnbereich, Stufe aus `selten_stufe`, 0 = wie die Gruppe). Zwei Regeln:
   - `selten_chance` (Prozent): Bei jedem Erscheinen ersetzt er mit dieser Chance einen normalen Gegner.
   - `selten_zeit_min_s` / `selten_zeit_max_s`: Er erscheint zusätzlich nach einer zufälligen Zeit dazwischen (ab Start bzw. ab seinem Tod), z. B. `1200` / `2400` = nach 20–40 min. 0 = nicht genutzt.
4. In der Welt verweist ein **Spawnbereich** (Knoten mit dem Skript `enemy_spawn_area.gd`, in der Szene des Gebiets) auf die ID der Spawngruppe. Er bestimmt nur den Ort:
   - `radius` > 0: Die Gegner erscheinen an zufälligen Stellen im Kreis auf begehbarem Boden.
   - **Feste Punkte:** `Marker3D`-Kinder des Bereichs. Je Punkt steht ein Gegner (die `anzahl` der Gruppe gilt dann nicht), er blickt in Richtung des Punkts. So stehen Wachen und Bosse; ein Boss bekommt eine eigene Gruppe mit langer `respawn_s`.
5. Steht beim Wiedererscheinen ein lebender Spieler näher als `respawn_naehe_radius` (15 m), wartet der Gegner `respawn_verschiebung_s` (10 s) und prüft dann erneut. Die Leiche bleibt `leiche_dauer` (120 s) liegen, unabhängig vom Respawn.
6. **Beute der Spawngruppe** (#103): Die optionale Spalte `beutetabelle` nennt eine Beutetabelle, die alle hier erscheinenden Gegner zusätzlich würfeln (nach eigener und Familienbeute, vor der Gebietsbeute), z. B. Questbeute nur für diesen Ort (siehe „Eine Quest anlegen“).
7. Die Farbe des Platzhalters kommt aus `familien.csv` (Spalte `farbe` in `gegner.csv` überschreibt sie), die Größe aus `groesse`.

### Einen neuen Gegenstand anlegen und in eine Beutetabelle aufnehmen

1. In `gegenstaende.csv` eine Zeile ergänzen, z. B. einen Umhang:
   `umhang_wolf;Wolfsumhang;Riecht etwas.;;ausruestung;umhang;gewoehnlich;3;2;stoff;;;;;;;;;;;2;;;;;;;;;;;nein;nein;beim_anlegen;1;15;;;;`
   Rüstung und Waffenschaden dürfen leer bleiben. Sie werden dann aus Gegenstandsstufe, Slot und Rüstungsklasse bzw. Waffentyp berechnet (Gegenstands-Ticket).
2. In `beutetabellen.csv` eine Zeile ergänzen:
   `wolf_jung;umhang_wolf;2;1;1;;;sehr selten`
   Das heißt: Junge Wölfe lassen ihn mit 2 % Chance fallen. Alle Zeilen mit derselben Spalte `tabelle` bilden eine Beutetabelle. Mit `tabelle:<id>` als Eintrag nimmt man eine andere Beutetabelle auf. Einträge mit gleicher `gruppe` schließen sich aus: genau einer davon fällt (die Chance ist das Gewicht, Summe 100 = garantiert einer).
3. Mit Gruppe und Bedingung (#38), z. B. ein Boss lässt garantiert eine von zwei Waffen fallen, dazu Magier mit 20 % einen Leuchtkristall:
   `banditenhauptmann;hauptmann_klinge;50;1;1;waffe;;`
   `banditenhauptmann;hauptmann_stab;50;1;1;waffe;;`
   `banditenhauptmann;leuchtkristall;20;1;1;;klasse=mage;nur für Magier`
   Bedingungen (höchstens eine je Zeile): `stufe>=N`, `stufe<=N` (Stufe des Gegners), `klasse=<id>` (Klasse des Plündernden), `quest=<id>` (Questbeute, #103: nur mit aktiver Quest des Plündernden, solange vom Gegenstand noch etwas fehlt). Fällt eine Zeile der Gruppe wegen ihrer Bedingung weg, bleibt die Chance der übrigen gleich.
4. Welche Tabellen ein Gegner würfelt: Spalte `beutetabelle` in `gegner.csv` (leer = Tabelle mit der Gegner-ID, falls es sie gibt), dazu `familienbeute.csv`, die `beutetabelle` seiner Spawngruppe (`spawngruppen.csv`, #103), die `gebietsbeute` seines Gebiets (`gebiete.csv`) und die Weltbeute seines Rangs (`weltbeute.csv`); jede Tabelle höchstens einmal je Kill. Geld kommt aus `gegner_stufenwerte.csv` (`geld_min`/`geld_max`) × `geld_faktor` des Rangs, nur wenn die Familie `gibt_geld` hat. Jeder Berechtigte würfelt getrennt.
5. Verteilung prüfen: `godot --headless --path game -- --beute-simulieren=wolf_jung,anzahl=10000` (weitere Angaben: `stufe=N`, `klasse=<id>`, `quest=<id>` (Quest aktiv, noch nichts gesammelt), `seed=N`; statt eines Gegners `tabelle:<id>`). Dasselbe im Entwickler-Panel, Abschnitt „Beute“.

### Einen Zauber schneller oder stärker machen

In `faehigkeitswerte.csv` die Zeile der Fähigkeit suchen, z. B. `feuerball`:

- schneller: `zauberzeit` verkleinern (z. B. `2,5` → `2`), `abklingzeit` verkleinern
- stärker: `grundwert` oder `faktor` erhöhen (Schaden = Grundwert + Faktor × Zaubermacht bzw. Kampfkraft oder Waffenschaden)
- weitere Zahlen stehen in `werte`, z. B. `radius:8` bei der Frostnova

Die `.tres` der Fähigkeit beschreibt nur den Aufbau (welche Effekte), die Zahlen kommen aus dieser Tabelle. So stehen die Zahlen aller Klassen nebeneinander.

### Eine neue Fähigkeit anlegen (#21)

1. In `game/data/abilities/` eine `.tres` vom Typ `AbilityData` anlegen (z. B. eine vorhandene kopieren): `id` (nie ändern, gespeicherte Aktionsleisten verweisen darauf), Name, Beschreibung, optional Icon, Klasse (leer = „Allgemein“), benötigte Stufe, passiv ja/nein.
2. In `faehigkeitswerte.csv` eine Zeile mit derselben `id` ergänzen (Kosten, Ressource, Zauberzeit, Abklingzeit, Reichweite …). Ohne Zeile meldet die Datenprüfung einen Fehler. `klasse` und `stufe` gleich wie in der `.tres` halten; bei Abweichung gilt die `.tres` (Warnung in der Konsole).
3. Die Fähigkeit in die Liste `abilities` der Klasse (`game/data/classes/<klasse>.tres`) bzw. des Reiters „Allgemein“ (`game/data/spellbook/general.tres`) aufnehmen. Dann erscheint sie im Zauberbuch.

### Spezialisierungen und Talente anlegen (#20)

Spezialisierungen und Talentbäume sind **Struktur** und bleiben `.tres`; Zahlen kommen wie immer aus den Tabellen.

1. **Spezialisierung:** In `game/data/specializations/` eine `.tres` vom Typ `SpecializationData` anlegen (z. B. `mage_feuer.tres` kopieren): `id` (nie ändern, Charaktere speichern sie), Name, Beschreibung (erste Zeile = Kurzbeschreibung), Reihenfolge, bevorzugte Werte (IDs aus `stat_rules.tres`, nur Anzeige), `locked` und `unlock_hint` für gesperrte Spezialisierungen, Verwandlungen (`AbilityTransformData`: Grundfähigkeit → Variante, optional), Talentbaum, optional eine Erweiterung der Klasse (`SpecializationExtension`).
2. **Talentbaum:** In `game/data/talents/` eine `.tres` vom Typ `TalentTreeData` mit Reihen (`TalentRowData`: Art „Wahl“ oder „Ränge“, `required_points` = Punkte in den Reihen darüber) und Talenten (`TalentData`: `id`, Name, Beschreibung, Ränge 1–3, optional `requires`, Wirkung über `grants_abilities`, `effects` – z. B. „Fähigkeit verändern“ – und passive `auras`). Talent-Auren dauerhaft (Dauer 0), versteckt und nicht beendbar anlegen; mit „Werte × Stapel“ wirkt jeder Rang stärker.
3. **Fähigkeiten:** Varianten und Talent-Fähigkeiten sind normale Fähigkeiten (`game/data/abilities/` + Zeile in `faehigkeitswerte.csv`). In der Spalte `spezialisierung` steht zur Übersicht die Spezialisierung (Verweis, wird geprüft). Varianten bekommen dieselbe `stufe` wie ihre Grundfähigkeit.
4. Die Spezialisierung in die Liste `specializations` der Klasse (`game/data/classes/<klasse>.tres`) aufnehmen.

Konstanten in `spielkonstanten.csv`, Abschnitt „Spezialisierung und Talente (#20)“: `spezialisierung_ab_stufe` (10), `talentpunkt_ab_stufe` (11), `talentpunkte_je_stufe` (1). Talentpunkte werden nicht gespeichert, sondern aus der Stufe berechnet. Testen: Entwickler-Panel (F10) → „Werte“ → Stufe, dann „Talente“ (entsperren, Punkte geben, zurücksetzen); Talentfenster mit N. `--tests` prüft die Bäume aller Klassen.

### Magier: Zahlen der Mechaniken (#22)

Alle Zahlen des Magiers stehen in `faehigkeitswerte.csv` (Abschnitte „Magier“, „Magier – Feuer/Frost/Blitz“). Die `.tres` beschreiben nur den Aufbau; die Effekte der Klasse (`scripts/combat/effects/mage/`, `scripts/combat/logic/`) lesen die Zahlen immer mit den Veränderungen durch Talente.

- **Mechanik-Zeilen:** `brand` und `ladung` sind keine Zauber, sondern tragen die Zahlen der Mechanik (erscheinen in keinem Zauberbuch). `brand`: `grundwert`/`faktor` = Schaden je Stapel und Tick, `dauer`/`tick` der Aura, `werte.radius` und `explosion_schaden`/`explosion_faktor` (je Stapel) der Explosion, `aschenregen_*`, `meteor_cd_je_explosion`. `ladung`: `dauer`, `bonus_je_stapel` (Prozent mehr Blitzschaden je Stapel), `sprung_radius` (Entladung), `ueberspannung_dauer`.
- **Häufige Schlüssel in `werte`:** `brand_stapel`, `ladung_stapel` (Stapel, die ein Zauber legt), `verlangsamung_dauer`, `flaeche_dauer`/`flaeche_radius`/`flaeche_tick`/`flaeche_schaden`/`flaeche_faktor`/`flaeche_verlangsamung` (eisige Flächen), `schild`/`schild_faktor` (Absorption = schild + schild_faktor × Zaubermacht), `distanz` (Schritt), `spruenge`/`sprung_prozent`/`bonus_je_ladung` (Donnerschlag), `flug` (Geschwindigkeit von Projektilen).
- **Talente** verändern diese Schlüssel über „Fähigkeit verändern“ (z. B. Glutkern `brand` · `werte.radius` +1 je Rang). Die Boni je Rang stehen wie in #20 im Talentbaum (`game/data/talents/mage_*.tres`).
- **Verlangsamung:** Die Stärke steht in der Aura (`kaelte` 30 %, `tiefe_kaelte` 60 %, `eiseskaelte` 70 %), die Dauer beim Zauber (`verlangsamung_dauer`).

### Krieger: Wut und Zahlen der Mechaniken (#53)

Alle Zahlen des Kriegers stehen in `faehigkeitswerte.csv` (Abschnitte „Krieger“, „Krieger – Bollwerk/Berserker/Schlachtmeister“). Die `.tres` beschreiben den Aufbau mit den allgemeinen Bausteinen (`StrikeEffect`, `ResourceEffect` mit `amount_key`, `PercentHealEffect`, `SpreadAuraEffect`, `EchoDamageEffect`, Logik in `scripts/combat/logic/`); gelesen wird immer mit den Veränderungen durch Talente.

- **Wut:** Ressource `wut` (0–`wut_max`). Entsteht durch ausgeteilten Schaden (`wut_pro_schaden_ausgeteilt`, seit #53 0,05), erlittenen Schaden (`wut_pro_schaden_genommen`) und Fähigkeiten (`werte.wut`, z. B. Hieb 10), verfällt außerhalb des Kampfes (`wut_verfall_pro_s`). Kosten stehen wie bei Mana in `kosten`/`ressource`.
- **Mechanik-Zeilen** (passiv, in keinem Zauberbuch): `bollwerk_haltung` (`wut_je_block`, `heilung_je_block` je Rang Standhaft), `rache` (`dauer` = Fenster für Vergeltung), `raserei` (`dauer`, `stapel` je Auslösung, `wut_je_stapel` ausgegebene Wut je Stapel, `wutentbrannt_wut`, `blutdurst_heilung`, `siegesrausch_heilung`), `blutrausch` (`dauer`), `tiefe_wunde` (`grundwert`/`faktor` je Stapel und Tick, `dauer`/`tick`, `max_stapel`, `zerreissen_wut`).
- **Häufige Schlüssel in `werte`:** `wut` (erzeugte Wut), `bedrohung` (Zusatzbedrohung), `bedrohung_bonus` (Prozent des Schadens), `radius`, `mindestreichweite` (Sturmangriff: zu nah = „Ihr seid zu nah dran.“), `betaeubung_dauer`, `schlaege` (Wilder Hieb), `ziele` (Wirbelwind), `ziel_leben_unter` (Hinrichten nur unter diesem Leben in Prozent), `zusatz_wut`/`bonus_je_wut` (zusätzlich verbrauchte Wut und Prozent Schaden je Punkt), `krit_bonus`, `erstattung`, `verbreiten_ziele`/`verbreiten_radius`, `flaeche_*` (Erdbeben), `raserei_stapel`, `prozent` (Klingenschwung).
- **In den Auren** stehen Prozentwerte, die zur Aura gehören (Bollwerk-Haltung +200 % Bedrohung und −10 % Schaden, Raserei +3 % Tempo je Stapel, Verlangsamung 20 %); die Boni je Talentrang stehen wie beim Magier im Talentbaum bzw. in der Talent-Aura (`game/data/talents/warrior_*.tres`, `game/data/auras/talent_*.tres`).

### Werte der Charaktere anpassen (Wertesystem #19)

Alle Zahlen des Wertesystems stehen in Tabellen, der Aufbau (welche Formel welche Spalten nutzt, Namen und Tooltips der Werte) in `game/data/stats/stat_rules.tres`. Alle Zahlen sind Platzhalter.

- **Grundwerte je Klasse und Stufe:** `klassenwachstum.csv`. Die Zeile mit Stufe 1 enthält die Grundwerte, jede weitere Zeile den Zuwachs beim Erreichen dieser Stufe. Beispiel: Ein Krieger auf Stufe 3 hat die Stärke aus den Zeilen 1, 2 und 3 zusammen.
- **Volksboni:** Spalten `staerke` bis `willenskraft` in `voelker.csv`; sie werden zu den Klassenwerten addiert.
- **Wertungen in Prozent:** `umrechnung.csv`. Die Spalte nennt, wie viele Punkte einer Wertung 1 % ergeben, z. B. `praezision` = 10 heißt 100 Präzision = 10 % kritische Trefferchance. `ruestung_konstante` ist die Rüstung, bei der der Schaden um 50 % sinkt (abnehmender Ertrag: Verringerung = Rüstung / (Rüstung + Konstante)).
- **Faktoren, Grundwerte, Obergrenzen, Regeneration, Wut und Chi:** `spielkonstanten.csv`, Abschnitte „Wertesystem (#19)“, z. B. `leben_pro_ausdauer`, `obergrenze_krit`, `leben_regen_ausser_kampf`, `chi_verfall_pro_s`.
- **Formeln (Platzhalter):** Leben = Grundleben + `leben_pro_ausdauer` × Ausdauer. Kampfkraft = Grund-Kampfkraft + `kampfkraft_pro_hauptattribut` × Hauptattribut. Zaubermacht = Grund-Zaubermacht + `zaubermacht_pro_intellekt` × Intellekt. Mana = Grundmana + `mana_pro_intellekt` × Intellekt. Prozentwerte = Grundwert + Wertung / Umrechnung, höchstens die Obergrenze. Verfehlen = `verfehlen_grund` + `verfehlen_pro_stufe` × Stufenunterschied, zwischen `verfehlen_min` und `verfehlen_max`.

Testen: Im Spiel C drücken, im Charakterfenster „»“ klicken und im Entwickler-Panel (F10) unter „Werte“ Stufe, Testmodifikatoren usw. ändern. Nach dem Ändern einer Tabelle F6 drücken; die Werte werden sofort mit den neuen Zahlen neu berechnet.

### Übungspuppen und Zielauswahl (#31)

- **Puppen:** `uebungspuppen.csv`, eine Zeile pro Puppentyp (Name, Art `schaden`/`heilung`, Gesinnung, Stufe, Rang, Leben, bei der Heilpuppe Lebensverlust je Intervall). Wo welche Puppe steht, legen Aufstellpunkte (`UnitSpawnPoint`, Feld `unit_id`) in `game/scenes/world/zones/training.tscn` fest. Eine weitere Puppe: Zeile ergänzen und in der Szene einen Aufstellpunkt mit dieser `id` anlegen. Das Leben ersetzt die Formel des Wertesystems (feste Grundwerte).
- **Konstanten:** `spielkonstanten.csv`, Abschnitte „Zielauswahl und Einheiten (#31)“, „Stufenunterschied (#31)“ und „Übungspuppen (#31)“: Tab-Reichweite (`zielwahl_reichweite`), Reichweite der Namensplaketten, Blickwinkel für „vor mir“ und „hinter dem Ziel“, die Mausbewegung, bis zu der ein Klick als Klick zählt (`klickweg_max`), die Schwellen für die Farbe der Stufe am Zielrahmen (`stufe_rot_ab`, `stufe_orange_ab`, `stufe_gruen_bis`, `stufe_grau_bis`; Unterschied = Stufe des Ziels − eigene Stufe) sowie Anzeigefenster und Rücksetzzeit der Puppen.

### Eine Quest anlegen (#102)

1. In `quests.csv` eine Zeile ergänzen: `id`, `name`, Texte (`text`, optional `fortschritt_text`, `abschluss_text`; Platzhalter `{name}` und `{klasse}`), Questgeber `geber` (ID aus `npcs.csv`), optional Abgabe-NPC `abgabe` (leer = beim Questgeber), `mindeststufe`, optional `vorgaenger` und die Belohnung: `erfahrung`, `geld` (Kupfer), feste Gegenstände `belohnung_gegenstaende` als `id:anzahl|…` und eine Auswahl `auswahl_gegenstaende` als `id|id|…` (der Spieler wählt einen).
2. In `quest_ziele.csv` je Ziel eine Zeile: `quest`, `art` (`toeten_gegner` mit Gegner-ID, `toeten_familie` mit Familie aus `familien.csv`, `sammeln` mit Gegenstands-ID), `anzahl`, optional `anzeige` (z. B. „Junge Wölfe“) und `reihenfolge` (1, 2, …).
3. `--daten-pruefen` ausführen. Fehler: Ziel passt nicht zur Art, Quest ohne Ziel, Vorgänger-Schleife, unbekannter Platzhalter, doppelte Auswahl und (sobald es die Rolle mit #120 gibt) Questgeber bzw. Abgabe-NPC ohne Rolle „questgeber“. Warnung: Quest ohne Belohnung.
4. **Questgegenstände und Questbeute (#103):** Ein Gegenstand mit `typ = questgegenstand` in `gegenstaende.csv` belegt normale Taschenplätze, ist nicht verkaufbar (`verkaufswert` 0, sonst Warnung) und wird bei der Abgabe entfernt; bricht man die Quest ab, bleibt er im Inventar. Damit er nur mit Quest fällt, in `beutetabellen.csv` eine Zeile mit `bedingung = quest=<id>` anlegen, z. B. `wolf_jung;wolfszahn;30;1;2;;quest=zaehne_fuers_dorf;` (eigene Beute des Gegners) oder in einer Tabelle, die über die Spalte `beutetabelle` einer Spawngruppe gilt. Gewürfelt wird für jeden Berechtigten einzeln und nur, solange die Quest aktiv ist und vom Gegenstand noch etwas fehlt (die gewürfelte Anzahl wird nicht gekappt). Prüfung: unbekannte Quest = Fehler, Gegenstand kein Sammelziel der Quest = Warnung (die Zeile fiele nie). Questketten über `vorgaenger`, z. B. `felle_fuer_den_schmied` nach `zaehne_fuers_dorf`.
- **Konstante:** `quest_max_aktiv` in `spielkonstanten.csv` (Abschnitt „Quests (#102)“) begrenzt die gleichzeitig angenommenen Quests.
- **Testen:** Entwickler-Panel (F10), Abschnitt „Quests“: Quest wählen, annehmen, Ziele erfüllen, abgeben. Die Reihenfolge der Ziele nicht nachträglich umstellen, sonst passt gespeicherter Fortschritt nicht mehr zu den Zielen.

## 4. Was tun bei Fehlermeldungen?

Jede Meldung nennt Datei, Zeile, Spalte und Grund, z. B.:

```
gegner.csv, Zeile 14, Spalte faehigkeiten: Listeneintrag ‚Biss_Stark‘: ‚Biss_Stark‘ ist keine gültige ID (nur Kleinbuchstaben, Ziffern und _).
```

Die Zeilennummer ist die Zeile in der Datei. Kommentar- und Kopfzeilen werden mitgezählt, wie bei der Zeilennummer in Excel.

| Meldung | Was tun |
| --- | --- |
| Pflichtfeld ist leer | Wert eintragen. |
| ‚x‘ ist keine Zahl / keine Ganzzahl | Nur Ziffern, Komma oder Punkt verwenden, ohne Einheit. |
| ‚x‘ ist nicht erlaubt (erlaubt: …) | Einen der genannten Werte nehmen (genau so geschrieben). |
| ‚x‘ ist keine gültige ID | Nur Kleinbuchstaben, Ziffern und `_`. Keine Umlaute, keine Leerzeichen. |
| … gibt es nicht | Tippfehler in der ID? Oder der Eintrag fehlt in der anderen Tabelle. |
| ID ‚x‘ gibt es schon in Zeile n | Jede ID nur einmal verwenden. |
| Endlosschleife: a → b → a | Beutetabellen verweisen im Kreis aufeinander. Einen der Verweise entfernen. |
| Diese Spalte gibt es im Schema nicht / Die Spalte fehlt | Kopfzeile prüfen: Tippfehler oder falsches Trennzeichen (Komma statt Semikolon). |
| Die Zeile hat mehr Zellen als die Kopfzeile Spalten | Ein Semikolon steht im Text. Den Text in `"…"` setzen. |
| Die Datei ist nicht als UTF-8 gespeichert | Neu speichern als „CSV UTF-8“ (siehe Abschnitt 1). |

**Was passiert bei Fehlern?**

- **Beim Spielstart:** Das Spiel startet nicht. Das Hauptmenü zeigt die Fehlerliste. Tabelle korrigieren, speichern und „Neu laden“ drücken.
- **Beim Neu laden (F6) im laufenden Spiel:** Die alten Daten bleiben aktiv. Die Fehler stehen im Log-Bereich unten links und vollständig in der Konsole.

## 5. Neu laden und Mehrspieler

- Neu laden geht nur im Entwicklungsmodus (Editor, Debug-Export): Taste **F6** oder Entwickler-Panel (F10) → „Daten“ → „Tabellen neu laden“.
- Neu erscheinende Gegner, neue Beute, neu gewirkte Fähigkeiten und neue Werteberechnungen nutzen sofort die neuen Werte. Was schon existiert, darf seine alten Werte behalten.
- **Mit Mitspielern ist Neu laden gesperrt.** Es erscheint eine Meldung im Log. Erst die Sitzung verlassen bzw. warten, bis alle Mitspieler weg sind.
- Beim Beitreten vergleicht der Host eine Prüfsumme über alle Tabellen. Weicht sie ab, wird der Beitritt mit „Unterschiedliche Spieldaten“ abgelehnt. Kommentare, Notizen, Zeilenenden und die Schreibweise von Zahlen (`1,5` oder `1.5`) ändern die Prüfsumme nicht.

## 6. Für Entwickler

- **Zugriff** nur über den Autoload `Data`, kein System liest CSV-Dateien selbst. Beispiele: `Data.gegner(&"wolf_jung")`, `Data.konstante(&"gcd")`, `Data.faehigkeitswert(&"frostnova", "werte.radius")`, `Data.beutetabelle(&"wolf_jung")`, `Data.row("tabelle", schluessel)`. Zeilen sind `TableRow` mit Werten im Typ laut Schema. `row.is_blank("spalte")` sagt, ob die Zelle leer war.
- **Wertesystem (#19):** `Data.klassenwerte(&"warrior", 5)` liefert die summierten Klassenwerte einer Stufe, `Data.umrechnung(5)` die Umrechnungszeile, `Data.hoechste_stufe()` die höchste Stufe in `umrechnung.csv`. Gerechnet wird nur in `StatBlock` (`game/scripts/stats/`).
- **Völker** gibt es als `RaceData` über `GameData.get_races()` / `GameData.get_race(id)` bzw. `Data.voelker()`.
- **Verweise auf `.tres`** (Auren, Fähigkeiten, KI-Profile, Klassen, Gebiete) gehen über das Feld `id` der Ressourcen im angegebenen Ordner. Liegen dort noch keine Daten, wird nur das Format der ID geprüft. Sobald es Daten gibt, wird jeder Verweis geprüft.
- **Neue Tabelle:** Schema als `TableSchema` in `game/data/schemas/<name>.tres` anlegen, dazu `game/data/tables/<name>.csv` (Kopfzeile mit allen Spalten und `notiz`) und daneben `<name>.csv.import` mit dem Inhalt `[remap]` / `importer="keep"`. Ohne die `.import`-Datei hält Godot die CSV für eine Übersetzungstabelle und packt sie nicht ins exportierte Spiel. Danach die Spaltenübersicht neu erzeugen:

```
godot --headless --path game -- --daten-doku
```

## 7. Spaltenübersicht

<!-- SPALTEN-ANFANG: automatisch erzeugt mit --daten-doku, nicht von Hand ändern -->

### Gegner

#### gegner.csv – Gegner

Ein Gegnertyp pro Zeile. Kein fester Lebenswert: Leben, Schaden usw. ergeben sich aus der Stufe (vom Spawn), dem Rang (gegner_raenge.csv) und den Modifikatoren.

Eindeutig: `id`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `id` | ID | ja |  |  | Feste ID, wird nie geändert (z. B. wolf_jung). |
| `name` | Text | ja |  |  | Anzeigename. |
| `titel` | Text |  |  |  | Optionaler Titel unter dem Namen, z. B. <Anführer der Banditen>. |
| `familie` | Verweis | ja |  | Familie aus `familien.csv` | Familie (ID aus familien.csv; für Talente, Fähigkeiten, Immunitäten, Familienbeute und die Platzhalterfarbe). |
| `klasse` | Verweis | ja |  | Gegnerklasse aus `gegnerklassen.csv` | Gegnerklasse (ID aus gegnerklassen.csv, #79). Mit der Familie (Rasse) und dem Rang bestimmt sie die Fähigkeits-Pools (faehigkeitspools.csv). |
| `rang` | Auswahl |  | normal | `normal`, `elite`, `selten`, `boss` | Rang; die Faktoren stehen in gegner_raenge.csv. |
| `gesinnung` | Auswahl |  | feindlich | `feindlich`, `neutral` | feindlich greift an, neutral erst wenn angegriffen. |
| `kampfart` | Auswahl |  | nahkampf | `nahkampf`, `fernkampf`, `zauberwirker` | Art des Kampfes. fernkampf schießt automatisch, zauberwirker (#86) hat keinen automatischen Angriff und wirkt nur seine Fähigkeiten; beide halten Abstand. |
| `angriffstempo` | Kommazahl |  | 2 | 0,1 bis 10 | Sekunden zwischen zwei automatischen Angriffen. |
| `schule` | Verweis |  | physisch | Schadensschule aus `schadensschulen.csv` | Schadensschule des automatischen Angriffs (ID aus schadensschulen.csv). |
| `leben_mod` | Kommazahl |  | 1 | 0 bis 100 | Faktor auf das Leben aus Stufe und Rang (1 = unverändert). |
| `schaden_mod` | Kommazahl |  | 1 | 0 bis 100 | Faktor auf den Schaden. |
| `ruestung_mod` | Kommazahl |  | 1 | 0 bis 100 | Faktor auf die Rüstung (1,5 = +50 %). |
| `zauberschutz_mod` | Kommazahl |  | 1 | 0 bis 100 | Faktor auf den Zauberschutz. |
| `ausweichen` | Kommazahl |  | 0 | 0 bis 100 | Ausweichchance in Prozent. |
| `parieren` | Kommazahl |  | 0 | 0 bis 100 | Parierchance in Prozent. |
| `blocken` | Kommazahl |  | 0 | 0 bis 100 | Blockchance in Prozent. |
| `immunitaeten` | Liste (ID) |  |  |  | Zustände oder Schulen, gegen die der Gegner immun ist (IDs, z. B. betaeubung\|feuer). |
| `faehigkeiten` | Liste (Verweis) |  |  | Fähigkeit aus `res://data/abilities/` | Feste Fähigkeiten des Gegnertyps (IDs der Fähigkeits-.tres); kommen beim Erscheinen immer zu den aus den Pools gezogenen dazu (#79). |
| `ki_profil` | Verweis |  |  | KI-Profil aus `res://data/ai_profiles/` | Verhaltensprofil der KI (ID der KI-Profil-.tres). |
| `beutetabelle` | Verweis |  |  | Beutetabelle aus `beutetabellen.csv` (Spalte `tabelle`) | Optionale eigene Beute (Name in beutetabellen.csv). |
| `modell` | Text |  |  |  | Pfad zum 3D-Modell; leer = Platzhalter-Kapsel. |
| `groesse` | Kommazahl |  | 1 | 0,1 bis 10 | Größenfaktor des Modells. |
| `farbe` | Farbe |  |  |  | Platzhalterfarbe als Hex-Code; leer = Farbe der Familie. |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

#### gegner_stufenwerte.csv – Gegnerwerte pro Stufe

Grundwerte eines normalen Gegners je Stufe. Rang (gegner_raenge.csv) und Modifikatoren (gegner.csv) werden darauf angewendet.

Eindeutig: `stufe`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `stufe` | Ganzzahl | ja |  | 1 bis 100 | Stufe des Gegners. |
| `leben` | Ganzzahl | ja |  | ab 1 | Lebenspunkte. |
| `schaden_min` | Ganzzahl | ja |  | ab 0 | Kleinster Schaden eines automatischen Angriffs. |
| `schaden_max` | Ganzzahl | ja |  | ab 0 | Größter Schaden eines automatischen Angriffs. |
| `ruestung` | Ganzzahl |  |  | ab 0 | Rüstung. |
| `zauberschutz` | Ganzzahl |  |  | ab 0 | Zauberschutz. |
| `erfahrung` | Ganzzahl |  |  | ab 0 | Erfahrung für den Sieg. |
| `geld_min` | Ganzzahl |  |  | ab 0 | Kleinste Geldbeute in Kupfer. |
| `geld_max` | Ganzzahl |  |  | ab 0 | Größte Geldbeute in Kupfer. |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

#### gegner_raenge.csv – Gegnerränge

Faktoren je Rang, mit denen die Stufenwerte multipliziert werden. Seit #79 außerdem, wie viele Fähigkeiten ein Gegner beim Erscheinen aus den Pools zieht, und die Auren des Rangs.

Eindeutig: `rang`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `rang` | Auswahl | ja |  | `normal`, `elite`, `selten`, `boss` | Rang. |
| `leben_faktor` | Kommazahl |  | 1 | ab 0 | Faktor auf das Leben. |
| `schaden_faktor` | Kommazahl |  | 1 | ab 0 | Faktor auf den Schaden. |
| `erfahrung_faktor` | Kommazahl |  | 1 | ab 0 | Faktor auf die Erfahrung. |
| `geld_faktor` | Kommazahl |  | 1 | ab 0 | Faktor auf die Geldbeute. |
| `zug_rasse` | Ganzzahl |  | 0 | ab 0 | So viele Fähigkeiten zieht ein Gegner dieses Rangs aus dem Pool seiner Rasse (Familie, faehigkeitspools.csv, #79). |
| `zug_klasse` | Ganzzahl |  | 0 | ab 0 | So viele Fähigkeiten aus dem Pool seiner Gegnerklasse (#79). |
| `zug_rang` | Ganzzahl |  | 0 | ab 0 | So viele Fähigkeiten aus dem Pool seines Rangs (#79). |
| `auren` | Liste (Verweis) |  |  | Aura aus `res://data/auras/` | Besonderheiten des Rangs: Auren (IDs der Aura-.tres), die jeder Gegner dieses Rangs ab dem Erscheinen dauerhaft trägt (#79), z. B. gegner_zaeh. |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

#### familien.csv – Gegnerfamilien

Familien der Gegner (für spätere Talente, Fähigkeiten, Immunitäten und die Familienbeute) mit ihrer Platzhalterfarbe und ob sie Geld fallen lassen.

Eindeutig: `familie`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `familie` | ID | ja |  |  | Feste ID der Familie (z. B. tier). Neue Familie = neue Zeile. |
| `name` | Text | ja |  |  | Anzeigename. |
| `farbe` | Farbe | ja |  |  | Platzhalterfarbe der Gegner-Kapsel als Hex-Code (Graubox); die Spalte „farbe“ in gegner.csv überschreibt sie. |
| `gibt_geld` | Ja/Nein |  | ja |  | ja = Gegner der Familie lassen Geld fallen (#38; Menge aus gegner_stufenwerte.csv geld_min/geld_max × geld_faktor des Rangs). Tiere: nein. |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

#### gegnerklassen.csv – Gegnerklassen

Klassen der Gegner (#79). Zusammen mit der Familie (Rasse) bestimmt die Klasse, aus welchen Fähigkeits-Pools (faehigkeitspools.csv) ein Gegner beim Erscheinen zieht.

Eindeutig: `klasse`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `klasse` | ID | ja |  |  | Feste ID der Gegnerklasse (z. B. wolf). Neue Klasse = neue Zeile. |
| `name` | Text | ja |  |  | Anzeigename (z. B. im KI-Overlay). |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

#### uebungspuppen.csv – Übungspuppen

Übungspuppen im Trainingsbereich (#31). Eine Zeile pro Puppentyp; aufgestellt werden sie über Aufstellpunkte (UnitSpawnPoint) in der Szene des Trainingsgeländes. Anzeigefenster und Rücksetzzeit stehen in spielkonstanten.csv.

Eindeutig: `id`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `id` | ID | ja |  |  | Feste ID, wird nie geändert (z. B. schadenspuppe_10). Die Aufstellpunkte im Trainingsbereich verweisen darauf. |
| `name` | Text | ja |  |  | Anzeigename (Rahmen, Namensplakette). |
| `art` | Auswahl | ja |  | `schaden`, `heilung`, `angriff` | schaden: zeigt Schaden pro Sekunde und Gesamtschaden, stirbt nie. heilung: verliert regelmäßig Leben, zeigt Heilung pro Sekunde und Überheilung. angriff (#35): wie schaden, greift aber den Spieler mit der höchsten Bedrohung in Nahkampfreichweite an (angriff_schaden, angriff_takt). |
| `gesinnung` | Auswahl |  | feindlich | `feindlich`, `neutral`, `freundlich` | Gesinnung gegenüber Spielern. |
| `stufe` | Ganzzahl | ja |  | 1 bis 100 | Stufe der Puppe (im Entwickler-Panel zur Laufzeit änderbar). |
| `rang` | Auswahl |  | normal | `normal`, `elite`, `selten`, `boss` | Rang für die Kennzeichnung am Zielrahmen (wie bei Gegnern). |
| `leben` | Ganzzahl | ja |  | ab 1 | Maximales Leben (fester Grundwert, ersetzt die Formel des Wertesystems). |
| `verlust_prozent` | Kommazahl |  | 0 | 0 bis 100 | Nur Heilpuppe: Lebensverlust je Intervall in Prozent des maximalen Lebens (0 = kein Verlust). |
| `verlust_intervall` | Kommazahl |  | 1 | 0,1 bis 60 | Nur Heilpuppe: Sekunden zwischen zwei Lebensverlusten. |
| `immunitaeten` | Liste (ID) |  |  |  | Zustände oder Schadensschulen, gegen die die Puppe immun ist (#32), z. B. betaeubung\|feuer. Zustände: betaeubung, festhalten, verlangsamung, stille, umwerfen, tarnung, unverwundbarkeit; Schulen: IDs aus schadensschulen.csv. |
| `ruestung` | Kommazahl |  |  | ab 0 | Rüstung (#34, mindert körperlichen Schaden). Leer = Wertesystem (0). |
| `zauberschutz` | Kommazahl |  |  | ab 0 | Zauberschutz (#34, mindert magischen Schaden). Leer = Wertesystem (0). |
| `ausweichen` | Kommazahl |  |  | 0 bis 100 | Ausweichchance in Prozent (#34). Leer = Wertesystem (ausweichen_grund). |
| `parieren` | Kommazahl |  |  | 0 bis 100 | Parierchance in Prozent (#34, nur Nahkampf von vorne). Leer = Wertesystem (ohne Nahkampfwaffe 0). |
| `blocken` | Kommazahl |  |  | 0 bis 100 | Blockchance in Prozent (#34, nur Nah- und Fernkampf von vorne). Leer = Wertesystem (ohne Schild 0). |
| `blockwert` | Kommazahl |  |  | ab 0 | Schaden, den ein Block abfängt (#34). Leer = Wertesystem (ohne Schild 0). |
| `angriff_schaden` | Kommazahl |  | 0 | ab 0 | Nur Angriffspuppe (#35): fester Schaden je Schlag (körperlich, Nahkampfwurf: Ausweichen, Parieren, Blocken und Rüstung des Spielers wirken). |
| `angriff_takt` | Kommazahl |  | 2 | 0,1 bis 60 | Nur Angriffspuppe (#35): Sekunden zwischen zwei Schlägen. |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

#### faehigkeitspools.csv – Fähigkeits-Pools der Gegner

Mögliche Fähigkeiten je Rasse, Klasse und Rang (#79), eine Zeile je Eintrag. Beim Erscheinen zieht der Host je Gegner zug_rasse, zug_klasse und zug_rang (gegner_raenge.csv) Fähigkeiten gewichtet ohne Zurücklegen; ist ein Pool kleiner, kommen alle. Die Spalte faehigkeiten in gegner.csv kommt immer dazu.

Eindeutig: `id`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `id` | ID | ja |  |  | Feste ID des Eintrags (z. B. wolf_sprint). |
| `art` | Auswahl | ja |  | `rasse`, `klasse`, `rang` | Art des Pools: rasse (Familie aus familien.csv), klasse (aus gegnerklassen.csv) oder rang (normal, elite, selten, boss). |
| `schluessel` | ID | ja |  |  | Wessen Pool: Familien-ID (art rasse), Klassen-ID (art klasse) bzw. Rang (art rang). Die Datenprüfung prüft den Verweis je nach art. |
| `faehigkeit` | Verweis | ja |  | Fähigkeit aus `res://data/abilities/` | Fähigkeit (ID der Fähigkeits-.tres, Zahlen in faehigkeitswerte.csv). |
| `gewicht` | Kommazahl |  | 1 | ab 0 | Gewicht beim Ziehen (größer = häufiger; 0 = wird nie gezogen). |
| `stufe_min` | Ganzzahl |  | 1 | ab 1 | Nur Gegner ab dieser Stufe können die Fähigkeit ziehen. |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

#### gegner_einsatz.csv – Einsatz der Gegner-Fähigkeiten

Prioritätenliste der Gegner-KI (#85), eine Zeile je Fähigkeit. Im Kampf prüft der Host im Takt ki_ziel_takt die gezogenen Fähigkeiten eines Gegners nach prioritaet und setzt die erste ein, deren Bedingungen stimmen und die gerade geht (Abklingzeit aus faehigkeitswerte.csv, globaler Cooldown gcd, Reichweite, gesperrte Schule, Stille). Seit #86 auch Zauber und Kanäle: Der Gegner bleibt dafür stehen, beim Zurückweichen startet er keinen. Höchstens eine je Takt; sonst läuft der automatische Angriff (Zauberwirker haben keinen und warten).

Eindeutig: `faehigkeit`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `faehigkeit` | Verweis | ja |  | Fähigkeit aus `res://data/abilities/` | Fähigkeit (ID der Fähigkeits-.tres). Jede Fähigkeit aus faehigkeitspools.csv und der Spalte faehigkeiten in gegner.csv braucht eine Zeile, auch Zauber und Kanäle (#86). |
| `prioritaet` | Ganzzahl | ja |  | ab 1 | Reihenfolge der Prüfung: kleiner zuerst. Bei Gleichstand gilt die Reihenfolge in der Tabelle. |
| `bedingungen` | Werte-Paare (Wert: Text) |  |  |  | Bedingungen als Werte-Paare typ:wert, alle müssen stimmen (leer = immer). Typen: leben_unter (% eigenes Leben), ziel_leben_unter (%), ziel_abstand_min, ziel_abstand_max (Meter, Rand zu Rand), spieler_min mit spieler_radius, verbuendete_min mit verbuendete_radius (lebende Gegner ohne den Wirker), selbst_ohne_aura, ziel_ohne_aura (Aura-ID), ziel_zaubert:1 (zaubernder Spieler der Bedrohungsliste als Ziel). |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

#### sprueche.csv – Sprüche

Texte der Sprechblasen über Gegnern (#80), z. B. beim Hilferuf und bei der Flucht. Eine Zeile je Text; alle Zeilen mit derselben ID bilden eine Auswahl, aus der der Host nach Gewicht würfelt und den Text an alle schickt. Die Sprüche der Boss-Phasen stehen weiter im KI-Profil (BossPhaseData.spruch).

Eindeutig: keine Vorgabe (mehrere Zeilen mit gleichen Werten erlaubt).

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `id` | ID | ja |  |  | Spruch-ID, auf die ein KI-Profil verweist (hilferuf_spruch, flucht_spruch). Mehrere Zeilen mit derselben ID: Der Host wählt zufällig eine davon. |
| `text` | Text | ja |  |  | Text der Sprechblase über dem Gegner (deutsch, keine Lokalisierung). |
| `gewicht` | Kommazahl |  | 1 | ab 0,01 | Gewicht bei der Zufallsauswahl unter den Zeilen mit derselben ID (2 = doppelt so oft wie 1). |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

### Welt

#### gebiete.csv – Gebiete

Flache Werte zu den Gebieten. Die Gebiete selbst (Name, Stufenbereich, Bodenfarbe) bleiben als .tres in res://data/zones/; die ID muss dort existieren.

Eindeutig: `id`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `id` | Verweis | ja |  | Gebiet aus `res://data/zones/` | ID des Gebiets (wie in res://data/zones/). |
| `gebietsbeute` | Verweis |  |  | Beutetabelle aus `beutetabellen.csv` (Spalte `tabelle`) | Beutetabelle für alle Gegner im Gebiet. |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

#### spawngruppen.csv – Spawngruppen

Was in einem Spawnbereich erscheint. Die Spawnbereiche in der Welt (EnemySpawnArea, #36) bestimmen nur Ort, Radius bzw. feste Punkte und verweisen auf eine Spawngruppe. Jeder Gegner hat einen eigenen Respawn-Timer ab seinem Tod; die Stufe wird bei jedem Erscheinen gleichverteilt gewürfelt.

Eindeutig: `id`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `id` | ID | ja |  |  | Feste ID der Spawngruppe. |
| `gebiet` | Verweis | ja |  | Gebiet aus `gebiete.csv` | Gebiet der Gruppe. |
| `gegner` | Werte-Paare (Wert: Ganzzahl) | ja |  | ab 1; Schlüssel: Gegner aus `gegner.csv` | Gegner-ID:Gewichtung, z. B. wolf_jung:3\|grauschnauze:1. |
| `stufe_min` | Ganzzahl | ja |  | 1 bis 100 | Niedrigste Stufe der Gegner. |
| `stufe_max` | Ganzzahl | ja |  | 1 bis 100 | Höchste Stufe der Gegner. |
| `anzahl` | Ganzzahl |  | 1 | ab 1 | Wie viele Gegner gleichzeitig. |
| `respawn_s` | Kommazahl |  | 180 | ab 0 | Sekunden bis zum Wiedererscheinen. |
| `gemeinsamer_angriff` | Ja/Nein |  | nein |  | ja = wird einer angegriffen, greifen alle an. |
| `selten_gegner` | Verweis |  |  | Gegner aus `gegner.csv` | Optionaler seltener Gegner der Gruppe (#36). Höchstens einer gleichzeitig je Spawnbereich. |
| `selten_stufe` | Ganzzahl |  | 0 | 0 bis 100 | Stufe des seltenen Gegners; 0 = wie die Gruppe (stufe_min bis stufe_max). |
| `selten_chance` | Kommazahl |  | 0 | 0 bis 100 | Chance in Prozent, dass bei einem Erscheinen statt des normalen Gegners der seltene erscheint (0 = nicht genutzt). |
| `selten_zeit_min_s` | Kommazahl |  | 0 | ab 0 | Alternativ: Der seltene Gegner erscheint zusätzlich nach einer zufälligen Zeit zwischen selten_zeit_min_s und selten_zeit_max_s (ab Start bzw. ab seinem Tod). 0 = nicht genutzt. |
| `selten_zeit_max_s` | Kommazahl |  | 0 | ab 0 | Größte Zeit in Sekunden bis zum Erscheinen des seltenen Gegners (siehe selten_zeit_min_s). |
| `beutetabelle` | Verweis |  |  | Beutetabelle aus `beutetabellen.csv` (Spalte `tabelle`) | Optionale Beutetabelle für alle Gegner, die hier erscheinen (#103), zusätzlich zu eigener, Familien- und Gebietsbeute (z. B. Questbeute mit bedingung quest=<id>). |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

### Beute

#### beutetabellen.csv – Beutetabellen

Eine Zeile pro Eintrag; alle Zeilen mit gleicher Spalte tabelle bilden eine Beutetabelle. Ein Eintrag ist ein Gegenstand oder eine andere Beutetabelle (tabelle:<id>). Ohne gruppe wird jeder Eintrag einzeln gegen chance gewürfelt; Einträge mit gleicher gruppe bilden „genau einer davon“ (chance ist das Gewicht, die Summe darf 100 nicht übersteigen; 100 = garantiert einer). Jede Beutetabelle wird je Kill und Plünderndem höchstens einmal gewürfelt, auch wenn sie mehrfach vorkommt.

Eindeutig: keine Vorgabe (mehrere Zeilen mit gleichen Werten erlaubt).

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `tabelle` | ID | ja |  |  | Name der Beutetabelle. |
| `eintrag` | Verweis | ja |  | Gegenstand aus `gegenstaende.csv`; oder `tabelle:<id>` aus `beutetabellen.csv` | Gegenstands-ID oder tabelle:<id> für eine verschachtelte Beutetabelle. |
| `chance` | Kommazahl |  | 100 | 0 bis 100 | Chance in Prozent. |
| `anzahl_min` | Ganzzahl |  | 1 | ab 1 | Kleinste Anzahl. |
| `anzahl_max` | Ganzzahl |  | 1 | ab 1 | Größte Anzahl. |
| `gruppe` | ID |  |  |  | Einträge mit gleicher Gruppe: genau einer davon fällt (chance = Gewicht, Summe höchstens 100). |
| `bedingung` | Text |  |  |  | Höchstens eine Bedingung (leer = immer): stufe>=N bzw. stufe<=N (Stufe des Gegners), klasse=<id> (Klasse des Plündernden, aus res://data/classes/), quest=<id> (Questbeute, #103: nur mit aktiver Quest des Plündernden und solange vom Gegenstand noch etwas fehlt; der Eintrag sollte ein Sammelziel der Quest sein, bei tabelle:<id> genügt die aktive Quest). Andere Schreibweisen meldet die Datenprüfung als Fehler. |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

#### familienbeute.csv – Familienbeute

Beute, die alle Gegner einer Familie zusätzlich haben können.

Eindeutig: `familie`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `familie` | Auswahl | ja |  | `tier`, `humanoid`, `untoter`, `elementar`, `daemon`, `riese` | Familie. |
| `beutetabelle` | Verweis | ja |  | Beutetabelle aus `beutetabellen.csv` (Spalte `tabelle`) | Beutetabelle der Familie. |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

#### weltbeute.csv – Weltbeute

Zufällige Ausrüstung passender Stufe, je Rang und Seltenheit. Jede Zeile ist ein eigener Wurf; ein Treffer wählt zufällig eine Ausrüstung dieser Seltenheit mit Gegenstandsstufe = Gegnerstufe ± weltbeute_stufen_toleranz (spielkonstanten.csv), die die Klasse des Plündernden tragen kann, ohne Talismane. Fehlende Zeile = nie, 100 = garantiert. Beim Tod eines Gegners werden eigene Beute, Familienbeute, Gebietsbeute und Weltbeute zusammengeführt (gilt für alle Gegner).

Eindeutig: die Kombination `rang` + `seltenheit`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `rang` | Auswahl | ja |  | `normal`, `elite`, `selten`, `boss` | Rang des Gegners. |
| `seltenheit` | Verweis | ja |  | Seltenheit aus `seltenheiten.csv` | Seltenheit (ID aus seltenheiten.csv). |
| `chance` | Kommazahl | ja |  | 0 bis 100 | Chance in Prozent. |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

### Gegenstände

#### gegenstaende.csv – Gegenstände

Ein Gegenstand pro Zeile. Ausrüstung (#29) prüft die Datenprüfung zusätzlich gegen slotzuordnung.csv, waffentypen.csv und die Auren: Waffe ohne passenden Waffentyp, Rüstungsteil ohne Rüstungsklasse, Aura nicht versteckt/dauerhaft oder doppelt genutzt sind Fehler; leere Rüstung bzw. leerer Waffenschaden zählt 0 und gibt eine Warnung. Wertebudget und Berechnung folgen mit #71.

Eindeutig: `id`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `id` | ID | ja |  |  | Feste ID, wird nie geändert (z. B. schwert_rostig). |
| `name` | Text | ja |  |  | Anzeigename. |
| `beschreibung` | Text |  |  |  | Beschreibung im Tooltip. |
| `icon` | Text |  |  |  | Pfad zum Icon; leer = Platzhalter. |
| `typ` | Verweis | ja |  | Gegenstandstyp aus `gegenstandstypen.csv` | Art des Gegenstands (ID aus gegenstandstypen.csv). |
| `slot` | Auswahl |  |  | `helm`, `schulter`, `brust`, `guertel`, `beine`, `schuhe`, `handschuhe`, `armschienen`, `umhang`, `ring`, `kette`, `einhand`, `zweihand`, `schild`, `zauberstab`, `fokus`, `fernkampfwaffe`, `siegel`, `talisman` | Ausrüstungsplatz (nur bei Ausrüstung). |
| `seltenheit` | Verweis |  | gewoehnlich | Seltenheit aus `seltenheiten.csv` | Seltenheit (ID aus seltenheiten.csv). |
| `gegenstandsstufe` | Ganzzahl |  | 1 | 1 bis 100 | Bestimmt das Wertebudget. |
| `mindeststufe` | Ganzzahl |  | 1 | 1 bis 100 | Mindeststufe zum Anlegen. |
| `ruestungsklasse` | Verweis |  |  | Rüstungsklasse aus `ruestungsklassen.csv` | Nur Rüstungsteile (Helm bis Armschienen, siehe slotzuordnung.csv); Umhang und Schmuck ohne. |
| `waffentyp` | Verweis |  |  | Waffentyp aus `waffentypen.csv` | Nur Waffen, Schilde und Fokusse; muss zum Slot passen (slotzuordnung.csv). |
| `handhabung` | Auswahl |  |  | `haupthand`, `nebenhand`, `einhand`, `zweihand`, `fernkampf` | Nur Waffen: haupthand, nebenhand, einhand, zweihand, fernkampf (zusammen mit slot in slotzuordnung.csv). |
| `schaden_min` | Ganzzahl |  |  | ab 0 | Kleinster Waffenschaden je Schlag; leer = 0 (Warnung, Berechnung folgt mit #71). |
| `schaden_max` | Ganzzahl |  |  | ab 0 | Größter Waffenschaden je Schlag; leer = 0 (Warnung). Schaden pro Sekunde = Mittelwert / Geschwindigkeit. |
| `geschwindigkeit` | Kommazahl |  |  | ab 0 | Sekunden pro Waffenschlag; leer = standardtempo des Waffentyps. |
| `ruestung` | Ganzzahl |  |  | ab 0 | Rüstung; leer = 0 (Warnung bei Rüstungsteilen und Schilden, Berechnung folgt mit #71). |
| `blockwert` | Ganzzahl |  |  | ab 0 | Blockwert (Schilde). |
| `staerke` | Ganzzahl |  |  |  | Stärke. |
| `gewandtheit` | Ganzzahl |  |  |  | Gewandtheit. |
| `intellekt` | Ganzzahl |  |  |  | Intellekt. |
| `ausdauer` | Ganzzahl |  |  |  | Ausdauer. |
| `willenskraft` | Ganzzahl |  |  |  | Willenskraft. |
| `praezision` | Ganzzahl |  |  |  | Präzision. |
| `verheerung` | Ganzzahl |  |  |  | Verheerung. |
| `tempo` | Ganzzahl |  |  |  | Tempo. |
| `durchschlag` | Ganzzahl |  |  |  | Durchschlag. |
| `abwehr` | Ganzzahl |  |  |  | Abwehr. |
| `eile` | Ganzzahl |  |  |  | Eile. |
| `zauberschutz` | Ganzzahl |  |  |  | Zauberschutz. |
| `effekte` | Liste (Verweis) |  |  | Aura aus `res://data/auras/` | Auren, die der Gegenstand angelegt verleiht (IDs der Aura-.tres, Präfix item_): versteckt, nicht beendbar, dauerhaft; jede Aura nur bei einem Gegenstand. |
| `klassen` | Liste (Verweis) |  |  | Klasse aus `res://data/classes/` | Nur für diese Klassen; leer = alle. |
| `einzigartig` | Ja/Nein |  | nein |  | Nur einmal im Besitz (Tasche und angelegt zusammen). |
| `einzigartig_angelegt` | Ja/Nein |  | nein |  | Nur einmal gleichzeitig angelegt. |
| `bindung` | Auswahl |  | keine | `keine`, `beim_aufheben`, `beim_anlegen` | Bindung (vorerst nur Anzeige). |
| `stapelgroesse` | Ganzzahl |  | 1 | ab 1 | Wie viele auf einem Platz. |
| `verkaufswert` | Ganzzahl |  |  | ab 0 | Verkaufswert in Kupfer. |
| `taschenplaetze` | Ganzzahl |  |  | ab 0 | Nur Taschen: Anzahl Plätze. |
| `herkunft` | Text |  |  |  | Herkunftstext (Goldschrift im Tooltip). |
| `modell` | Text |  |  |  | Pfad zum 3D-Modell; leer = Platzhalter je Slot. |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

#### haendler.csv – Händler

Waren der Händler, eine Zeile pro Händler und Gegenstand.

Eindeutig: die Kombination `haendler` + `gegenstand`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `haendler` | ID | ja |  |  | ID des Händlers. |
| `gegenstand` | Verweis | ja |  | Gegenstand aus `gegenstaende.csv` | Angebotener Gegenstand. |
| `preis` | Ganzzahl |  |  | ab 0 | Preis in Kupfer; leer = Standardpreis. |
| `vorrat` | Ganzzahl |  |  | ab 0 | Vorrat; leer = unbegrenzt. |
| `auffuellen_s` | Kommazahl |  |  | ab 0 | Nachfüllen: +1 Stück alle X Sekunden bis `vorrat`; leer = Einmalvorrat (wird nie aufgefüllt). |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

#### seltenheiten.csv – Seltenheiten

Seltenheitsstufen der Gegenstände (#18). Die Farben stehen im Theme (RarityColors), die Namen sind vorläufig. Neue Stufe = neue Zeile plus Farbe im Theme.

Eindeutig: `id`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `id` | ID | ja |  |  | Feste ID der Seltenheit (z. B. selten). Gegenstände und Weltbeute verweisen darauf; nie ändern. |
| `name` | Text | ja |  |  | Anzeigename (Tooltip, zweites Signal neben der Farbe). Vorläufig. |
| `reihenfolge` | Ganzzahl |  | 0 | ab 0 | Rang der Seltenheit (größer = seltener). Sortieren im Taschenfenster: seltenere zuerst. |
| `farbe` | ID | ja |  |  | Name der Farbe im Theme-Typ „RarityColors“ (game/assets/ui/theme.tres), z. B. rare für das Token rarity/rare. Die Farbe selbst steht nur im Theme. |
| `rahmen` | Ja/Nein |  | nein |  | ja = Der Platz im Taschenfenster bekommt einen Rahmen in der Seltenheitsfarbe. |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

#### gegenstandstypen.csv – Gegenstandstypen

Arten von Gegenständen (#18): Tasche, Ausrüstung, Verbrauchsgut, Material, Questgegenstand, Plunder.

Eindeutig: `id`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `id` | ID | ja |  |  | Feste ID des Typs (z. B. tasche). Gegenstände verweisen darauf; nie ändern. Das Inventar erkennt Taschen an der ID tasche. |
| `name` | Text | ja |  |  | Anzeigename (Tooltip). |
| `reihenfolge` | Ganzzahl |  | 0 | ab 0 | Sortieren im Taschenfenster (kleiner = weiter vorn). |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

#### ausruestungsplaetze.csv – Ausrüstungsplätze

Ausrüstungsplätze im Charakterfenster (#19, seit #29 mit angelegten Gegenständen) mit dem Bild für den leeren Platz (UI-Paket „Stone & Brass“). Die deutsche ID bleibt, die Datei trägt den englischen Namen aus dem Paket.

Eindeutig: `id`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `id` | ID | ja |  |  | Feste ID des Ausrüstungsplatzes (z. B. helm, ring_1). Das Charakterfenster verweist darauf; nie ändern. |
| `name` | Text | ja |  |  | Anzeigename (Tooltip „Name (leer)“). |
| `icon` | Text |  |  |  | Pfad zum Bild des leeren Platzes (englischer Dateiname aus dem UI-Paket); leer = nur der Rahmen. |
| `im_kampf_wechselbar` | Ja/Nein |  | nein |  | Waffenplatz (#29): darf im Kampf gewechselt werden (ohne laufenden globalen Cooldown oder Zauber; startet den globalen Cooldown). Alle anderen Plätze sind im Kampf gesperrt. |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

### NPCs

#### npcs.csv – NPCs

Freundliche NPCs (#28), ein NPC pro Zeile. Rollen stehen in npc_rollen.csv, Gesprächsseiten in npc_gespraeche.csv. Platziert werden NPCs mit einem NpcSpawnPoint (npc_id) in der Gebietsszene.

Eindeutig: `id`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `id` | ID | ja |  |  | ID des NPCs (z. B. „dorfbewohnerin“). Ein NpcSpawnPoint in der Gebietsszene setzt den NPC über diese ID. |
| `name` | Text | ja |  |  | Anzeigename (Namensplakette, Zielrahmen, Dialog). |
| `titel` | Text |  |  |  | Titel ohne spitze Klammern, z. B. „Dorfbewohnerin“; erscheint als „<Dorfbewohnerin>“ unter dem Namen. Leer = keiner. |
| `gesinnung` | Auswahl |  | freundlich | `freundlich` | Gesinnung gegenüber Spielern. Vorerst nur „freundlich“ (nicht angreifbar, kein Tab-Ziel). |
| `modell` | Text |  |  |  | Pfad zum 3D-Modell; leer = Platzhalter-Kapsel (vorerst immer Kapsel). |
| `farbe` | Farbe | ja |  |  | Platzhalterfarbe der Kapsel als Hex-Code (anders als Spieler und Gegner). |
| `groesse` | Kommazahl |  | 1 | 0,1 bis 10 | Größenfaktor des Modells. |
| `begruessungen` | Liste (Text) |  |  |  | Begrüßungstexte, mit \| getrennt; beim Ansprechen wird einer zufällig gewählt. Platzhalter {name} und {klasse}. Leer = Text der Seite „start“ aus npc_gespraeche.csv. |
| `reichweite` | Kommazahl |  |  | 0,5 bis 40 | Ansprechreichweite in Metern (Rand zu Rand); leer = Spielkonstante npc_reichweite. |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

### Gegenstände

#### ruestungsklassen.csv – Rüstungsklassen

Rüstungsklassen der Ausrüstung (#29) in der Reihenfolge Stoff, Leder, Kette, Platte.

Eindeutig: `id`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `id` | ID | ja |  |  | Feste ID der Rüstungsklasse (stoff, leder, kette, platte). |
| `name` | Text | ja |  |  | Anzeigename (Tooltip rechts neben dem Platz, z. B. „Platte“). |
| `rang` | Ganzzahl | ja |  | ab 1 | Reihenfolge von leicht nach schwer. Wer eine Rüstungsklasse tragen darf, darf alle mit kleinerem Rang tragen. |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

### NPCs

#### npc_rollen.csv – NPC-Rollen

Rollen der NPCs (#28), eine Zeile pro NPC und Rolle. Ein NPC kann mehrere Rollen haben (z. B. Händler und Lehrer).

Eindeutig: die Kombination `npc` + `rolle`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `npc` | Verweis | ja |  | NPC aus `npcs.csv` | NPC, der die Rolle hat. |
| `rolle` | ID | ja |  |  | Rolle: „einfach“ (Gespräch), „questgeber“ (bietet Quests an und nimmt sie ab; welche, steht in quests.csv unter geber und abgabe, keine Parameterspalte; #120), „haendler“ (verkauft und kauft, parameter = Händler-ID; #116), „lehrer“ (Klassenlehrer, parameter = Klassen-ID, text = Ablehnung fremder Klassen; #117). Jede Rolle ist ein Skript, registriert in scripts/npc/npc_roles.gd (unbekannte Rollen meldet --daten-pruefen). |
| `parameter` | ID |  |  |  | Verweis für die Rolle, z. B. Händler-ID (haendler.csv) oder Klassen-ID beim Lehrer (z. B. warrior, #117); leer = keiner. |
| `text` | Text |  |  |  | Rollenspezifischer Text, z. B. die Ablehnung eines Lehrers. Platzhalter {name} und {klasse}. |
| `reihenfolge` | Ganzzahl |  | 1 |  | Reihenfolge der Rollen eines NPCs (kleiner zuerst): Die erste ist die Hauptrolle (Mauszeiger), der Dialog zeigt die Optionen in dieser Reihenfolge. |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

### Gegenstände

#### waffentypen.csv – Waffentypen

Waffentypen (#29) mit Handhabung, Reichweite und Standardtempo. Bogen, Langbogen, Kurzbogen und Armbrust darf keine heutige Klasse tragen. Schadensfaktoren folgen mit #71.

Eindeutig: `id`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `id` | ID | ja |  |  | Feste ID des Waffentyps (z. B. dolch, zweihandschwert, zauberstab, schild). |
| `name` | Text | ja |  |  | Anzeigename (Tooltip rechts neben dem Platz, z. B. „Schwert“). |
| `handhabung` | Auswahl | ja |  | `einhand`, `zweihand`, `fernkampf`, `nebenhand` | Art der Waffe. nebenhand (Schild, Fokus) macht keinen Waffenschaden. |
| `reichweite` | Kommazahl |  |  | ab 0 | Reichweite in Metern für automatische Schüsse (0 = Nahkampf, es gilt nahkampf_reichweite). |
| `standardtempo` | Kommazahl |  |  | ab 0 | Sekunden je Schlag, wenn der Gegenstand keine Geschwindigkeit hat. |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

#### klassenausruestung.csv – Ausrüstung der Klassen

Wer darf was tragen (#29): Rüstungsklasse, Waffentypen und Beidhändigkeit je Klasse (Platzhalter). Jede Klasse braucht eine Zeile.

Eindeutig: `klasse`.

Zu jeder Ressource in `res://data/classes/` muss es eine Zeile geben (sobald dort Daten liegen).

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `klasse` | Verweis | ja |  | Klasse aus `res://data/classes/` | Klasse (ID der Klassen-.tres). |
| `ruestungsklasse` | Verweis | ja |  | Rüstungsklasse aus `ruestungsklassen.csv` | Höchste erlaubte Rüstungsklasse; alle leichteren (kleinerer Rang) gehen auch. |
| `waffentypen` | Liste (Verweis) |  |  | Waffentyp aus `waffentypen.csv` | Erlaubte Waffentypen (auch Schild und Fokus). |
| `beidhaendig` | Ja/Nein |  | nein |  | Darf zwei Einhandwaffen führen (Einhandwaffe in der Nebenhand). |
| `zwei_zweihand` | Ja/Nein |  | nein |  | Vorgesehen für zwei Zweihandwaffen (Berserker); es gibt noch keine Regel dafür. |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

### NPCs

#### npc_gespraeche.csv – NPC-Gespräche

Gesprächsbäume der NPCs mit der Rolle „einfach“ (#28): Seiten mit Text und Optionen, die zu weiteren Seiten führen, eine Zeile je Option. Geprüft wird, dass jede Seite genau einen Text hat, jedes Ziel existiert und jede Seite von „start“ aus erreichbar ist.

Eindeutig: keine Vorgabe (mehrere Zeilen mit gleichen Werten erlaubt).

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `npc` | Verweis | ja |  | NPC aus `npcs.csv` | NPC, zu dessen Gespräch die Zeile gehört. |
| `seite` | ID | ja |  |  | Seite, zu der die Zeile gehört; „start“ = Begrüßungsseite (ihr Text kommt aus den Begrüßungen in npcs.csv). |
| `text` | Text |  |  |  | Text der Seite; genau eine Zeile je Seite hat ihn (bei „start“ nur, wenn der NPC keine Begrüßungen hat). Platzhalter {name} und {klasse}. |
| `option` | Text |  |  |  | Klickbare Gesprächsoption auf dieser Seite; leer = die Zeile legt nur den Text fest. Platzhalter {name} und {klasse}. |
| `ziel_seite` | ID |  |  |  | Seite desselben NPCs, zu der die Option führt; leer = zurück zur Startseite. |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

### Gegenstände

#### slotzuordnung.csv – Slotzuordnung

Welche Gegenstandsart in welchen Ausrüstungsplatz passt (#29). Gesucht wird erst die Zeile mit slot und handhabung des Gegenstands, dann die mit leerer handhabung.

Eindeutig: die Kombination `slot` + `handhabung`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `slot` | Auswahl | ja |  | `helm`, `schulter`, `brust`, `guertel`, `beine`, `schuhe`, `handschuhe`, `armschienen`, `umhang`, `ring`, `kette`, `einhand`, `zweihand`, `schild`, `zauberstab`, `fokus`, `fernkampfwaffe`, `siegel`, `talisman` | Gegenstandsart (Spalte slot in gegenstaende.csv). |
| `handhabung` | Auswahl |  |  | `haupthand`, `nebenhand`, `einhand`, `zweihand`, `fernkampf` | Handhabung des Gegenstands; leer = gilt für alle Handhabungen ohne eigene Zeile. |
| `anzeige` | Text | ja |  |  | Text links im Tooltip (z. B. „Brust“, „Zweihand“). |
| `plaetze` | Liste (Verweis) | ja |  | Ausrüstungsplatz aus `ausruestungsplaetze.csv` | Ausrüstungsplätze, in die der Gegenstand passt; Rechtsklick nimmt den ersten freien, sonst den ersten. |
| `belegt_beide_haende` | Ja/Nein |  | nein |  | Belegt Haupt- und Nebenhand (Zweihand); der Gegenstand der Nebenhand wandert in die Tasche. |
| `nebenhand_nur_beidhaendig` | Ja/Nein |  | nein |  | In der Nebenhand nur für Klassen mit Beidhändigkeit (klassenausruestung.csv). |
| `ruestungsklasse_noetig` | Ja/Nein |  | nein |  | Rüstungsteil: braucht eine Rüstungsklasse (die Datenprüfung meldet fehlende). |
| `immer_einzigartig_angelegt` | Ja/Nein |  | nein |  | Gilt immer als „Einzigartig angelegt“ (Siegel, Talisman). |
| `waffentypen` | Liste (Verweis) |  |  | Waffentyp aus `waffentypen.csv` | Erlaubte Waffentypen dieser Gegenstandsart; leer = keine Waffe (dann darf kein Waffentyp gesetzt sein). |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

### Charaktere

#### voelker.csv – Völker

Die spielbaren Völker. Die ID darf nie geändert werden, weil gespeicherte Charaktere sie verwenden.

Eindeutig: `id`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `id` | ID | ja |  |  | Feste ID, unter der Charaktere das Volk speichern (nie ändern!). |
| `name` | Text | ja |  |  | Anzeigename. |
| `beschreibung` | Text |  |  |  | Kurzbeschreibung in der Charaktererstellung. |
| `koerperfamilie` | Auswahl | ja |  | `normal`, `kompakt`, `massiv`, `gross_gebeugt` | Körperfamilie laut GDD (Rig, Animationen, Ausrüstung). |
| `groessenfaktor` | Kommazahl |  | 1 | 0,5 bis 2 | Größe des Platzhaltermodells (Mensch = 1). |
| `reihenfolge` | Ganzzahl |  |  |  | Reihenfolge in Listen. |
| `staerke` | Ganzzahl |  |  |  | Stärke-Bonus des Volks (Platzhalter, wird zu den Klassenwerten addiert). |
| `gewandtheit` | Ganzzahl |  |  |  | Gewandtheit-Bonus des Volks (Platzhalter, wird zu den Klassenwerten addiert). |
| `intellekt` | Ganzzahl |  |  |  | Intellekt-Bonus des Volks (Platzhalter, wird zu den Klassenwerten addiert). |
| `ausdauer` | Ganzzahl |  |  |  | Ausdauer-Bonus des Volks (Platzhalter, wird zu den Klassenwerten addiert). |
| `willenskraft` | Ganzzahl |  |  |  | Willenskraft-Bonus des Volks (Platzhalter, wird zu den Klassenwerten addiert). |
| `volksfaehigkeit` | Verweis |  |  | Aura aus `res://data/auras/` | Volksfähigkeit als dauerhafte Aura (ID der Aura-.tres). |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

#### klassenwachstum.csv – Klassenwachstum

Wertezuwachs je Klasse und Stufe. Die Zeile mit Stufe 1 enthält die Grundwerte; die Werte einer Stufe sind die Summe aller Zeilen bis zu dieser Stufe. Fehlende Stufen zählen als 0 (Wertesystem #19).

Eindeutig: die Kombination `klasse` + `stufe`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `klasse` | Verweis | ja |  | Klasse aus `res://data/classes/` | Klasse (ID wie in res://data/classes/). |
| `stufe` | Ganzzahl | ja |  | 1 bis 100 | Stufe, die erreicht wird (1 = Grundwerte). |
| `staerke` | Ganzzahl |  |  |  | Stärke-Zuwachs. |
| `gewandtheit` | Ganzzahl |  |  |  | Gewandtheit-Zuwachs. |
| `intellekt` | Ganzzahl |  |  |  | Intellekt-Zuwachs. |
| `ausdauer` | Ganzzahl |  |  |  | Ausdauer-Zuwachs. |
| `willenskraft` | Ganzzahl |  |  |  | Willenskraft-Zuwachs. |
| `leben` | Ganzzahl |  |  |  | Lebenszuwachs. |
| `mana` | Ganzzahl |  |  |  | Manazuwachs. |
| `kampfkraft` | Ganzzahl |  |  |  | Zuwachs der Grund-Kampfkraft (Krieger, Schurke, Mönch; dazu kommt das Hauptattribut). |
| `zaubermacht` | Ganzzahl |  |  |  | Zuwachs der Grund-Zaubermacht (Magier, Druide; dazu kommt der Intellekt). |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

#### erfahrung.csv – Erfahrungskurve

Benötigte Erfahrung, um von einer Stufe zur nächsten aufzusteigen (#27). Je Stufe von 1 bis eine unter der Höchststufe (spielkonstanten.csv, hoechststufe) eine Zeile; fehlt eine Stufe, geht es dort nicht weiter. Erfahrung für Kills: gegner_stufenwerte.csv (erfahrung) und gegner_raenge.csv (erfahrung_faktor).

Eindeutig: `stufe`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `stufe` | Ganzzahl | ja |  | 1 bis 100 | Aktuelle Stufe. |
| `benoetigte_erfahrung` | Ganzzahl | ja |  | ab 0 | Erfahrung bis zur nächsten Stufe. |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

#### stufenfreischaltungen.csv – Weitere Freischaltungen je Stufe

Was eine Stufe außer Werten, Fähigkeiten (Feld required_level der Fähigkeit), Spezialisierung und Talentpunkten (spielkonstanten.csv) noch freischaltet, z. B. später ein Reittier oder eine neue Funktion. Erscheint in der Aufstiegsmeldung; abfragbar über LevelUpSummary.has_unlock. Neue Freischaltungen brauchen keine Code-Änderung.

Eindeutig: `id`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `id` | ID | ja |  |  | Eindeutige ID der Freischaltung (z. B. „reittier“). Andere Systeme fragen sie mit LevelUpSummary.has_unlock ab. |
| `klasse` | Verweis |  |  | Klasse aus `res://data/classes/` | Nur für diese Klasse (ID wie in res://data/classes/); leer = für alle Klassen. |
| `stufe` | Ganzzahl | ja |  | 2 bis 100 | Stufe, ab der die Freischaltung gilt. |
| `text` | Text | ja |  |  | Zeile in der Aufstiegsmeldung, z. B. „Du kannst jetzt reiten.“ |
| `fenster` | Auswahl |  |  | `character`, `spellbook`, `talents`, `map`, `bags` | Fenster, das ein Klick auf die Zeile öffnet (leer = keins). |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

#### umrechnung.csv – Umrechnung je Stufe

Wie viele Wertungspunkte 1 % ergeben und wie stark Rüstung und Zauberschutz wirken, je Stufe des Charakters (Wertesystem #19). Prozent = Wertung / Spaltenwert der eigenen Stufe.

Eindeutig: `stufe`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `stufe` | Ganzzahl | ja |  | 1 bis 100 | Stufe des Charakters. |
| `praezision` | Kommazahl | ja |  | ab 0,1 | Präzision für 1 % kritische Trefferchance. |
| `verheerung` | Kommazahl | ja |  | ab 0,1 | Verheerung für 1 % kritischen Schaden. |
| `tempo` | Kommazahl | ja |  | ab 0,1 | Tempo für 1 % Tempo. |
| `durchschlag` | Kommazahl | ja |  | ab 0,1 | Durchschlag für 1 % Durchschlag. |
| `abwehr` | Kommazahl | ja |  | ab 0,1 | Abwehr für je 1 % Ausweichen, Parieren und Blocken. |
| `eile` | Kommazahl | ja |  | ab 0,1 | Eile für 1 % Laufgeschwindigkeit. |
| `ruestung_konstante` | Kommazahl | ja |  | ab 0,1 | Rüstungskonstante K: Verringerung = Rüstung / (Rüstung + K); bei Rüstung = K sind es 50 %. |
| `zauberschutz_konstante` | Kommazahl | ja |  | ab 0,1 | Zauberschutzkonstante K, wie bei der Rüstung. |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

### Kampf

#### schadensschulen.csv – Schadensschulen

Schadensschulen (#32, Liste aus #39 um die Schulen aus #34 ergänzt). Schadenseffekte, Gegner (Spalte schule) und Immunitäten verweisen über die ID. Neue Schule = neue Zeile.

Eindeutig: `id`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `id` | ID | ja |  |  | Feste ID der Schule (z. B. feuer). Effekte (.tres), Gegner und Immunitäten verweisen darauf; nie ändern. |
| `name` | Text | ja |  |  | Anzeigename (Tooltip, Kampftext, Entwickler-Panel). |
| `art` | Auswahl |  | magisch | `koerperlich`, `magisch` | koerperlich: Rüstung verringert den Schaden; magisch: Zauberschutz verringert ihn (Trefferberechnung #34). |
| `reihenfolge` | Ganzzahl |  | 0 | ab 0 | Sortierung in Listen (kleiner = weiter vorn). |
| `icon` | Text |  |  |  | Pfad zum Schulsymbol (UI-Paket „Stone & Brass“, englischer Dateiname, z. B. icons/schools/fire.png für feuer); leer = kein Symbol. |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

#### platzhalterwaffen.csv – Platzhalter-Waffen

Waffenwerte für den automatischen Angriff (#33), bis Ausrüstung kommt (#29). Welche Zeile gilt, schaltet das Entwickler-Panel (Nahkampfwaffe, Nebenhand, Fernkampfwaffe).

Eindeutig: `id`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `id` | ID | ja |  |  | Feste ID: unbewaffnet, haupthand, nebenhand, fernkampf (der automatische Angriff fragt diese IDs ab). |
| `name` | Text | ja |  |  | Anzeigename (Entwickler-Panel). |
| `tempo` | Kommazahl | ja |  | ab 0,1 | Waffengeschwindigkeit: Sekunden zwischen zwei Schlägen bzw. Schüssen (vor Tempo). |
| `schaden_min` | Kommazahl |  |  | ab 0 | Kleinster Waffenschaden je Schlag. |
| `schaden_max` | Kommazahl |  |  | ab 0 | Größter Waffenschaden je Schlag. Dazu kommt Kampfkraft / kampfkraft_je_dps × tempo. |
| `reichweite` | Kommazahl |  |  | ab 0 | Reichweite in Metern (nur Fernkampf; Nahkampf nutzt nahkampf_reichweite). |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

### Fähigkeiten

#### faehigkeitswerte.csv – Fähigkeitswerte

Die Zahlen aller Fähigkeiten nebeneinander, für das Balancing. Die .tres einer Fähigkeit beschreibt den Aufbau (Effekte, Bedingungen) und liest ihre Zahlen hier, z. B. Data.faehigkeitswert("feuerball", "werte.radius").

Eindeutig: `id`.

Zu jeder Ressource in `res://data/abilities/` muss es eine Zeile geben (sobald dort Daten liegen).

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `id` | Verweis | ja |  | Fähigkeit aus `res://data/abilities/` | ID der Fähigkeit (gleich der ID der Fähigkeits-.tres). |
| `klasse` | Verweis |  |  | Klasse aus `res://data/classes/` | Klasse; leer = keine (z. B. Gegnerfähigkeit). |
| `spezialisierung` | Verweis |  |  | Spezialisierung aus `res://data/specializations/` | Spezialisierung (#20, nur zur Übersicht); leer = alle. |
| `stufe` | Ganzzahl |  | 1 | 1 bis 100 | Stufe, ab der die Fähigkeit gelernt wird. |
| `kosten` | Kommazahl |  |  | ab 0 | Kosten in Einheiten der Ressource. |
| `ressource` | Auswahl |  | keine | `keine`, `mana`, `wut`, `energie`, `chi` | Ressource der Kosten. |
| `zauberzeit` | Kommazahl |  |  | ab 0 | Zauberzeit in Sekunden; 0 = sofort. |
| `kanalisierzeit` | Kommazahl |  |  | ab 0 | Kanalisierzeit in Sekunden. |
| `abklingzeit` | Kommazahl |  |  | ab 0 | Abklingzeit in Sekunden. |
| `aufladungen` | Ganzzahl |  | 1 | ab 1 | Aufladungen. |
| `reichweite` | Kommazahl |  |  | ab 0 | Reichweite in Metern; 0 = Nahkampf bzw. selbst. |
| `grundwert` | Kommazahl |  |  |  | Fester Grundwert (Schaden oder Heilung). |
| `faktor` | Kommazahl |  |  | ab 0 | Faktor auf die Quelle (faktor_quelle). |
| `faktor_quelle` | Auswahl |  |  | `kampfkraft`, `zaubermacht`, `waffe` | Wovon der Faktor abhängt. |
| `dauer` | Kommazahl |  |  | ab 0 | Dauer in Sekunden (Auren, Effekte über Zeit). |
| `tick` | Kommazahl |  |  | ab 0 | Abstand der Ticks in Sekunden. |
| `werte` | Werte-Paare (Wert: Kommazahl) |  |  |  | Alles Weitere als Werte-Paare, z. B. brand_stapel:1\|radius:8. |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

### Konstanten

#### spielkonstanten.csv – Spielkonstanten

Alle einzelnen Stellschrauben an einem Ort (z. B. globaler Cooldown, Bedrohungsschwellen, Aggro-Radius).

Eindeutig: `schluessel`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `schluessel` | ID | ja |  |  | Name der Konstante. |
| `wert` | Kommazahl | ja |  |  | Wert. |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

### Quests

#### quests.csv – Quests

Quests (#102), eine Zeile je Quest. Die Ziele stehen in quest_ziele.csv. Quests sind nicht wiederholbar. Geprüft werden Verweise, Vorgängerschleifen, mindestens ein Ziel und erlaubte Platzhalter; eine Quest ohne Belohnung ergibt eine Warnung.

Eindeutig: `id`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `id` | ID | ja |  |  | ID der Quest (z. B. „wolfsplage“). Gespeichert wird beim Charakter nur diese ID. |
| `name` | Text | ja |  |  | Titel der Quest (Dialog, Questlog, Meldungen wie „Quest abgeschlossen: Wolfsplage“). |
| `text` | Text | ja |  |  | Annahmetext beim Questgeber. Platzhalter {name} und {klasse}. |
| `fortschritt_text` | Text |  |  |  | Text, solange die Quest angenommen, aber nicht erfüllt ist; leer = keiner. Platzhalter {name} und {klasse}. |
| `abschluss_text` | Text | ja |  |  | Text bei der Abgabe. Platzhalter {name} und {klasse}. |
| `geber` | Verweis | ja |  | NPC aus `npcs.csv` | NPC, der die Quest vergibt. Er braucht die Rolle „questgeber“ (npc_rollen.csv); geprüft wird das, sobald es die Rolle gibt (#120). |
| `abgabe` | Verweis |  |  | NPC aus `npcs.csv` | NPC, bei dem die Quest abgegeben wird; leer = der Questgeber. Braucht ebenfalls die Rolle „questgeber“. |
| `mindeststufe` | Ganzzahl |  | 1 | 1 bis 100 | Ab dieser Stufe wird die Quest angeboten und kann angenommen werden. |
| `vorgaenger` | Verweis |  |  | Quest aus `quests.csv` | Quest, die vorher abgeschlossen sein muss; leer = keine. Schleifen meldet --daten-pruefen. |
| `erfahrung` | Ganzzahl |  |  | ab 0 | Feste Erfahrung bei der Abgabe (keine Stufenformel; Balancing später). |
| `geld` | Ganzzahl |  |  | ab 0 | Geld in Kupfer bei der Abgabe (100 Kupfer = 1 Silber). |
| `belohnung_gegenstaende` | Werte-Paare (Wert: Ganzzahl) |  |  | ab 1; Schlüssel: Gegenstand aus `gegenstaende.csv` | Feste Belohnung als Gegenstand-ID:Anzahl, z. B. wolfsfell:2\|heiltrank:1; leer = keine. |
| `auswahl_gegenstaende` | Liste (Verweis) |  |  | Gegenstand aus `gegenstaende.csv` | Auswahlbelohnung: Gegenstands-IDs, mit \| getrennt; der Spieler wählt bei der Abgabe genau einen (je 1 Stück). Leer = keine Auswahl. |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

#### quest_ziele.csv – Quest-Ziele

Ziele der Quests (#102), eine Zeile je Ziel. Kills zählen für alle Berechtigten wie bei Beute und Erfahrung (Töter und Gruppe im Umkreis), auch graue Gegner. Sammelziele zählen die Gegenstände im Inventar.

Eindeutig: die Kombination `quest` + `reihenfolge`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `quest` | Verweis | ja |  | Quest aus `quests.csv` | Quest, zu der das Ziel gehört. |
| `art` | Auswahl | ja |  | `toeten_gegner`, `toeten_familie`, `sammeln` | toeten_gegner = Gegner mit dieser ID töten, toeten_familie = Gegner dieser Familie töten, sammeln = Gegenstand im Inventar haben (wird bei der Abgabe entfernt). |
| `ziel` | ID | ja |  |  | Je nach Art eine ID aus gegner.csv, familien.csv bzw. gegenstaende.csv (prüft --daten-pruefen). |
| `anzahl` | Ganzzahl | ja |  | ab 1 | Wie viele Gegner bzw. Gegenstände nötig sind. |
| `anzeige` | Text |  |  |  | Eigener Text für die Zielzeile, z. B. „Junge Wölfe“ (ergibt „Junge Wölfe: 3/6“); leer = Name aus den Daten („Junger Wolf: 3/6“). |
| `reihenfolge` | Ganzzahl | ja |  | ab 1 | Reihenfolge der Ziele einer Quest (kleiner zuerst). Der Fortschritt wird in dieser Reihenfolge gespeichert. |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

#### sammelobjekte.csv – Sammelobjekte

Sammelobjekte in der Welt (#125), z. B. Kräuter oder Kisten, ein Objekt pro Zeile. Platziert werden sie mit gather_node.tscn (object_id) in der Gebietsszene. Über das Sammeln entscheidet der Host; danach ist das Objekt nur für den Sammler respawn_s Sekunden ausgeblendet.

Eindeutig: `id`.

| Spalte | Typ | Pflicht | Standard | Erlaubt | Erklärung |
| --- | --- | --- | --- | --- | --- |
| `id` | ID | ja |  |  | ID des Sammelobjekts (z. B. „wiesenkraut_busch“). Ein GatherNode (gather_node.tscn) in der Gebietsszene setzt das Objekt über diese ID (object_id). |
| `name` | Text | ja |  |  | Name für Datenpflege und Entwickler-Werkzeuge; im Spiel gibt es kein Namensschild und keinen Tooltip. |
| `gegenstand` | Verweis | ja |  | Gegenstand aus `gegenstaende.csv` | Gegenstand, den man beim Sammeln erhält (meist ein Questgegenstand, sonst warnt --daten-pruefen). Die Quest muss ein Sammelziel für ihn haben. |
| `anzahl_min` | Ganzzahl |  | 1 | ab 1 | Kleinste Menge je Sammeln. |
| `anzahl_max` | Ganzzahl |  | 1 | ab 1 | Größte Menge je Sammeln (gewürfelt zwischen anzahl_min und anzahl_max, nicht auf den fehlenden Rest gekappt). anzahl_min größer als anzahl_max ist ein Fehler. |
| `quest` | Verweis | ja |  | Quest aus `quests.csv` | Nur wer diese Quest aktiv hat und vom Gegenstand noch etwas braucht, kann das Objekt sammeln (sonst glitzert es nicht und ist nicht anklickbar). |
| `respawn_s` | Kommazahl | ja |  | ab 1 | Sekunden, die das Objekt nach dem Sammeln für den Sammler ausgeblendet bleibt (je Spieler; Mitspieler sehen es unverändert). |
| `reichweite` | Kommazahl |  |  | 0,5 bis 40 | Sammelreichweite in Metern, waagerecht von Figurmitte zu Objektmitte; leer = Spielkonstante sammel_reichweite. |
| `farbe` | Farbe | ja |  |  | Platzhalterfarbe der Graubox-Kugel als Hex-Code. |
| `notiz` | Text | | | | Freie Anmerkung, wird vom Spiel ignoriert. |

<!-- SPALTEN-ENDE -->
