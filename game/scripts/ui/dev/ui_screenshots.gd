class_name UiScreenshots
extends Node
## Entwickler-Hilfsmittel (nur Debug-Builds, keine Spielmechanik): macht
## Bildschirmfotos der Oberfläche und beendet das Spiel.
##
##   --ui-screenshots=<Ordner>            Hauptmenü, Dialog, Charakterauswahl
##                                        und -erstellung
##   --host --ui-screenshots=<Ordner>     HUD mit Ziel, Zauber, Auren und die
##                                        Fenster (Taschen, Charakter, …)
##   --host --ui-screenshots=<Ordner> --ui-screenshots-icons [--class warrior]
##                                        Zauber-Icons der Klasse: Stufe 30,
##                                        Aktionsleiste, Zauberbuch, Talentfenster
##                                        ohne und mit jeder Spezialisierung, HUD
##                                        mit den Auren der Klasse
##   --host --class warrior --ui-screenshots=<Ordner> --ui-screenshots-equipment
##                                        Ausrüstung (#29): Charakterfenster mit
##                                        angelegter Ausrüstung, Tooltip mit
##                                        Vergleich, roter Schleier, Aufleuchten
##                                        beim Ziehen, Fehlermeldung beim
##                                        verbotenen Anlegen
##   --join <IP> --class warrior --ui-screenshots=<Ordner> --ui-screenshots-equipment
##                                        Zwei-Instanzen-Probe (#29) als Client:
##                                        Anlegen, Tauschen, verbotenes Anlegen und
##                                        Ablegen über den Host; gibt den Stand
##                                        aller Figuren im Log aus („Probe:“)
##   --host --ui-screenshots=<Ordner> --ui-screenshots-enemies
##                                        Gegner (#36): Testgelände mit Gegnern,
##                                        Zielrahmen (Elite, Selten, Boss), Leiche
##                                        nach dem Tod, Spawnbereiche und
##                                        Entwickler-Panel-Abschnitt „Gegner“
##   --host --ui-screenshots=<Ordner> --ui-screenshots-enemies-probe
##   --join <IP> --ui-screenshots=<Ordner> --ui-screenshots-enemies-probe
##                                        Zwei-Instanzen-Probe (#36): Der Host tötet
##                                        Gegner (schneller Respawn), der Client
##                                        steht zuerst bei den Wölfen (Respawn wird
##                                        verschoben) und geht dann weg; beide
##                                        geben ihren Stand im Log aus („Probe:“)
##   --host --class mage|warrior --ui-screenshots=<Ordner> --ui-screenshots-vfx
##                                        Zaubereffekte (#77): wirkt im
##                                        Trainingsgelände echte Fähigkeiten auf
##                                        Übungspuppen und fotografiert Wirken,
##                                        Flug, Einschlag und Fläche je Schule
##                                        (Magier) bzw. Schläge, Ansturm und
##                                        Schockwelle (Krieger), dazu Zustände am
##                                        Ziel und den Vergleich „Effekte
##                                        reduzieren“ (Einstellung wird danach
##                                        zurückgesetzt). Dateien vfx_*.png
##   --host --ui-screenshots=<Ordner> --ui-screenshots-vfx-probe
##   --join <IP> --ui-screenshots=<Ordner> --ui-screenshots-vfx-probe
##                                        Zwei-Instanzen-Probe (#77): Der Host
##                                        (Magier) wirkt Feuerball, Feuernova und
##                                        Frostblitz auf eine Puppe, der Client
##                                        schaut zu und gibt aus, welche Effekte
##                                        er selbst erzeugt („Probe:“)
##   --host --ui-screenshots=<Ordner> --ui-screenshots-ai
##                                        Gegner-KI (#37) auf der Wolfswiese mit
##                                        Overlay (F8): Ruhe mit Aggro-Kreis und
##                                        Leine, Rudel verfolgt den Spieler,
##                                        Bedrohungsliste, Zurücklaufen mit
##                                        „Ausgewichen“, Fernkämpfer hält Abstand
##                                        und wechselt in den Nahkampf. Dateien ki_*.png
##   --host --ui-screenshots=<Ordner> --ui-screenshots-ai-probe
##   --join <IP> --ui-screenshots=<Ordner> --ui-screenshots-ai-probe
##                                        Zwei-Instanzen-Probe (#37): Der Host
##                                        erzeugt ein Rudel, der Client läuft
##                                        hinein, beide geben den KI-Stand aus
##                                        („Probe:“); der Client beendet sich im
##                                        Kampf, der Host meldet das Zurücklaufen
##   --host --ui-screenshots=<Ordner> --ui-screenshots-pools
##                                        Fähigkeits-Pools (#79) auf der
##                                        Wolfswiese mit Overlay (F8): mehrere
##                                        Wölfe, Grizzly (Elite), Grauschnauze
##                                        (selten) und Banditen mit ihren
##                                        gezogenen Fähigkeiten. Dateien pools_*.png
##   --host --ui-screenshots=<Ordner> --ui-screenshots-pools-probe
##   --join <IP> --ui-screenshots=<Ordner> --ui-screenshots-pools-probe
##                                        Zwei-Instanzen-Probe (#79): Beide geben
##                                        die gezogenen Fähigkeiten aller Gegner
##                                        im Testgelände aus („Probe:“); der Host
##                                        tötet einen Wolf (schneller Respawn),
##                                        der neue Wolf zieht neu
##   --host --ui-screenshots=<Ordner> --ui-screenshots-einsatz
##                                        Einsatz der Gegner-Fähigkeiten (#85) auf
##                                        der Wolfswiese mit Overlay (F8): Wolf
##                                        sprintet und springt an, Schrei mit
##                                        Effekt, Grizzly wirft um, Overlay mit
##                                        „Zuletzt: …“. Dateien einsatz_*.png
##   --host --ui-screenshots=<Ordner> --ui-screenshots-einsatz-probe
##   --join <IP> --ui-screenshots=<Ordner> --ui-screenshots-einsatz-probe
##                                        Zwei-Instanzen-Probe (#85): Der Host
##                                        erzeugt einen Wolf (Anspringen, Schrei)
##                                        und einen Banditen (Wirbelhieb); beide
##                                        geben aus, welche Fähigkeiten sie sehen
##                                        (Ai:last_use, Sofort-Ereignisse, Auren)
##   --host --ui-screenshots=<Ordner> --ui-screenshots-zauber
##                                        Gegner-Zauberwirker (#86) auf der
##                                        Wolfswiese: Banditenhexer zaubert mit
##                                        Zauberleiste an Namensplakette und
##                                        Zielrahmen, Unterbrechen mit test_tritt,
##                                        Overlay (F8) mit gesperrter Schule,
##                                        Lebensentzug als Kanal. Dateien zauber_*.png
##   --host --ui-screenshots=<Ordner> --ui-screenshots-zauber-probe
##   --join <IP> --ui-screenshots=<Ordner> --ui-screenshots-zauber-probe
##                                        Zwei-Instanzen-Probe (#86): Der Host
##                                        erzeugt einen Banditenhexer und greift
##                                        ihn an, der Client unterbricht seinen
##                                        Schattenblitz mit test_tritt; beide geben
##                                        Zauber, Abbruch und Sperre aus („Probe:“)
##   --host --ui-screenshots=<Ordner> --ui-screenshots-warnung
##                                        Warnflächen (#81) auf der Wolfswiese:
##                                        Bandit kündigt Wirbelhieb an (Fläche
##                                        beim Füllen), Spieler läuft heraus
##                                        (kein Treffer), Spieler bleibt drin
##                                        (Treffer), „Effekte reduzieren“ an.
##                                        Dateien warnung_*.png
##   --host --ui-screenshots=<Ordner> --ui-screenshots-warnung-probe
##   --join <IP> --ui-screenshots=<Ordner> --ui-screenshots-warnung-probe
##                                        Zwei-Instanzen-Probe (#81): Der Host
##                                        erzeugt einen Banditen (Wirbelhieb) und
##                                        greift ihn an; A (Host) bleibt in der
##                                        Fläche, B (Client) läuft heraus. Beide
##                                        geben Fläche und Leben aus („Probe:“)
##   --host --ui-screenshots=<Ordner> --ui-screenshots-formen
##                                        Warnflächen-Formen (#90): Grizzly
##                                        kündigt Umwerfen als Kegel an (Füllen,
##                                        Treffer, Spieler seitlich heraus = kein
##                                        Treffer), Bandit zeigt Testlinie und
##                                        Testzielpunkt. Dateien formen_*.png
##   --host --ui-screenshots=<Ordner> --ui-screenshots-formen-probe
##   --join <IP> --ui-screenshots=<Ordner> --ui-screenshots-formen-probe
##                                        Zwei-Instanzen-Probe (#90): Grizzly wirkt
##                                        Umwerfen auf A (Host), A bleibt im
##                                        Kegel, B (Client) geht seitlich heraus.
##                                        Beide geben Fläche, Lage und
##                                        „umgeworfen“ aus („Probe:“)
##   --host --class warrior --ui-screenshots=<Ordner> --ui-screenshots-boss
##                                        Bosskampf (#82) auf der Wolfswiese mit
##                                        Overlay (F8): Banditenhauptmann in
##                                        Phase 1, Wuchtiger Hieb als Kegel, Phase 2
##                                        unter 50 %, Wutanfall nach 240 s
##                                        Kampfzeit (vorgespult), Spieler verlässt
##                                        den Raum: Zurücklaufen und Zurücksetzen.
##                                        Dateien boss_*.png
##   --host --class warrior --ui-screenshots=<Ordner> --ui-screenshots-boss-probe
##   --join <IP> --class warrior --ui-screenshots=<Ordner> --ui-screenshots-boss-probe
##                                        Zwei-Instanzen-Probe (#82): Der Host
##                                        erzeugt den Hauptmann, beide kämpfen; der
##                                        Client fotografiert Kegel, Phase 2 und
##                                        Wutanfall. Beide geben Phase, Zeiten,
##                                        Auren und Flächen aus („Probe:“)
##   --host --class warrior --ui-screenshots=<Ordner> --ui-screenshots-helfer
##                                        Phase 2 des Hauptmanns (#95) auf der
##                                        Wolfswiese mit Overlay (F8): Phasenwechsel
##                                        mit zwei erscheinenden Banditen,
##                                        Rundumschlag mit Kreis-Warnfläche, Helfer
##                                        nach dem Wipe verschwunden, Helfer nach
##                                        dem Tod des Bosses verschwunden.
##                                        Dateien helfer_*.png
##   --host --class warrior --ui-screenshots=<Ordner> --ui-screenshots-helfer-probe
##   --join <IP> --class warrior --ui-screenshots=<Ordner> --ui-screenshots-helfer-probe
##                                        Zwei-Instanzen-Probe (#95): Der Host
##                                        erzeugt den Hauptmann, beide kämpfen, der
##                                        Host bringt ihn in Phase 2, dann verlassen
##                                        beide den Raum (Wipe). Beide geben aus,
##                                        wann sie die Helfer sehen und wann sie
##                                        verschwinden (Host-Zeit, „Probe:“); der
##                                        Client fotografiert beides
##   --host --class warrior --ui-screenshots=<Ordner> --ui-screenshots-bossbalken
##                                        Boss-Lebensbalken (#75) auf der
##                                        Wolfswiese: kein Balken vor dem Kampf,
##                                        Balken mit Name und Prozent, Zauberleiste
##                                        des Bosses, Wutanfall-Symbol, zwei Bosse
##                                        mit Fehlermeldung darunter, Balken weg
##                                        nach Wipe und nach Tod. Dateien
##                                        bossbalken_<Breite>x<Höhe>_*.png
##   --host --class warrior --ui-screenshots=<Ordner> --ui-screenshots-bossbalken-probe
##   --join <IP> --class warrior --ui-screenshots=<Ordner> --ui-screenshots-bossbalken-probe
##                                        Zwei-Instanzen-Probe (#75): Der Host
##                                        erzeugt den Hauptmann und kämpft, beide
##                                        geben Prozent und Sichtbarkeit des
##                                        Balkens mit Host-Zeit aus („Probe:“);
##                                        Wipe, neuer Kampf nur des Hosts, Tod.
##                                        Der Client fotografiert seine Sicht
##   --host --class warrior --ui-screenshots=<Ordner> --ui-screenshots-zielrahmen
##                                        Zielrahmen (#100) auf der Wolfswiese:
##                                        Boss mit „greift Euch an“ und
##                                        Zauberleiste, Wutanfall, Elite und Selten
##                                        mit Bedrohung, normaler Gegner ohne
##                                        Bedrohung, Spieler (16 Zeichen) als Ziel.
##                                        Dateien zielrahmen_<Breite>x<Höhe>_*.png
##   --host --class warrior --ui-screenshots=<Ordner> --ui-screenshots-zielrahmen-probe
##   --join <IP> --class warrior --ui-screenshots=<Ordner> --ui-screenshots-zielrahmen-probe
##                                        Zwei-Instanzen-Probe (#100): Der Host
##                                        erzeugt Hauptmann und Grizzly, beide
##                                        stehen auf der Liste, der Client hat die
##                                        Aufmerksamkeit („greift Euch an“), der
##                                        Host sieht seine eigene (grün/gelb).
##                                        Beide fotografieren ihren Zielrahmen und
##                                        geben Texte und Maße aus („Probe:“)
##   --host --class warrior --ui-screenshots=<Ordner> --ui-screenshots-beute
##                                        Beute (#38) auf der Wolfswiese: Bandit
##                                        getötet, Leiche glitzert, Rechtsklick
##                                        plündert (Log), Wolf mit vollem Inventar
##                                        (Meldung, glitzert weiter), Boss-Beute.
##                                        Dateien beute_<Breite>x<Höhe>_*.png
##   --host --class warrior --ui-screenshots=<Ordner> --ui-screenshots-beute-probe
##   --join <IP> --class mage --ui-screenshots=<Ordner> --ui-screenshots-beute-probe
##                                        Zwei-Instanzen-Probe (#38): Der Host
##                                        tötet einen Banditen, beide haben
##                                        getrennt gewürfelte Beute und sehen nur
##                                        ihr eigenes Glitzern; erst plündert der
##                                        Client, dann der Host (Leichenzeit
##                                        danach höchstens 30 s). Beide geben
##                                        Beute, Glitzern und Inventar aus („Probe:“)
##   --host --ui-screenshots=<Ordner> --ui-screenshots-npc
##                                        NPCs (#28) im Startdorf: Dorfbewohnerin
##                                        mit Titel auf der Plakette und Mauszeiger
##                                        „Sprechen“ (als Bild eingeblendet, der
##                                        echte Zeiger fehlt im Foto), „Außer
##                                        Reichweite.“, Dialog mit Antworten, zweite
##                                        Seite mit {name}, dritte mit {klasse}.
##                                        Dateien npc_<Breite>x<Höhe>_*.png
##   --host --ui-screenshots=<Ordner> --ui-screenshots-npc-probe
##   --join <IP> --ui-screenshots=<Ordner> --ui-screenshots-npc-probe
##                                        Zwei-Instanzen-Probe (#28): Beide stehen
##                                        bei der Dorfbewohnerin; erst spricht der
##                                        Host, dann der Client sie an (sie dreht
##                                        sich zu ihm), der Client geht außer
##                                        Reichweite (Dialog schließt, Meldung beim
##                                        erneuten Ansprechen). Beide geben Dialog,
##                                        Blickrichtung und Gesprächsliste aus („Probe:“)
##   --host --class warrior --ui-screenshots=<Ordner> --ui-screenshots-quests
##                                        Quests (#102) auf der Wolfswiese:
##                                        Entwickler-Panel „Quests“ und Log beim
##                                        Annehmen, bei Kills, mit vollem Inventar,
##                                        bei der Abgabe und beim Sammeln.
##                                        Dateien quest_<Breite>x<Höhe>_*.png
##   --host --class warrior --ui-screenshots=<Ordner> --ui-screenshots-quests-probe
##   --join <IP> --class mage --ui-screenshots=<Ordner> --ui-screenshots-quests-probe
##                                        Zwei-Instanzen-Probe (#102): Der Client
##                                        nimmt Wolfsplage an, der Host tötet
##                                        Wölfe (erst ohne, dann mit eigener
##                                        Quest), der Client gibt ab (voll, dann
##                                        mit Platz) und sammelt. Beide geben den
##                                        Stand aus („Probe:“), der Host auch den
##                                        des Clients
##   --host --class warrior --ui-screenshots=<Ordner> --ui-screenshots-questgeber
##                                        Questgeber (#120) im Startdorf: Zeichen
##                                        über Alma und dem Schmied (verfügbar,
##                                        in Arbeit, abgebbar), Quest-Dialog mit
##                                        Belohnungsauswahl, In-Arbeit-Seite,
##                                        Abgabe mit vollem Inventar, Abgabe beim
##                                        Schmied, Folgequest ab Stufe 2.
##                                        Dateien questgeber_<Breite>x<Höhe>_*.png
##   --host --class warrior --ui-screenshots=<Ordner> --ui-screenshots-questgeber-probe
##   --join <IP> --class mage --ui-screenshots=<Ordner> --ui-screenshots-questgeber-probe
##                                        Zwei-Instanzen-Probe (#120): Der Client
##                                        nimmt bei Alma beide Quests im Dialog
##                                        an, erfüllt Wolfsplage und gibt mit
##                                        Auswahl ab, sammelt Zähne und gibt beim
##                                        Schmied ab; der Host nimmt Wolfsplage
##                                        an. Beide geben ihre eigenen Zeichen
##                                        aus („Probe:“), die sich unterscheiden
##   --host --class warrior --ui-screenshots=<Ordner> --ui-screenshots-questlog
##                                        Questlog und Zielverfolgung (#121) auf
##                                        der Wolfswiese: Questlog leer, zwei
##                                        Quests mit Fortschritt, Zielverfolgung
##                                        unter den Auren, Rückfrage „Quest
##                                        abbrechen“, Questlog und Talente
##                                        abwechselnd, „+N weitere“.
##                                        Dateien questlog_<Breite>x<Höhe>_*.png
##   --host --class warrior --ui-screenshots=<Ordner> --ui-screenshots-questlog-probe
##   --join <IP> --class mage --ui-screenshots=<Ordner> --ui-screenshots-questlog-probe
##                                        Zwei-Instanzen-Probe (#121): Der Client
##                                        nimmt zwei Quests an, der Host tötet
##                                        Wölfe, der Client bricht eine Quest ab
##                                        (erst „Abbrechen“, dann bestätigt) und
##                                        wechselt Questlog und Talente. Beide
##                                        geben Questlog und Zielverfolgung aus
##                                        („Probe:“); beim Host bleiben sie leer
##   --host --class warrior --ui-screenshots=<Ordner> --ui-screenshots-questbeute
##                                        Questgegenstände und Questbeute (#103)
##                                        auf der Wolfswiese: ohne Quest kein
##                                        Wolfszahn, mit Quest Zähne bis 4, danach
##                                        keine mehr, Abgabe, „!“ beim Schmied,
##                                        Folgequest mit zähen Fellen.
##                                        Dateien questbeute_<Breite>x<Höhe>_*.png
##   --host --class warrior --ui-screenshots=<Ordner> --ui-screenshots-questbeute-probe
##   --join <IP> --class mage --ui-screenshots=<Ordner> --ui-screenshots-questbeute-probe
##                                        Zwei-Instanzen-Probe (#103): Nur der
##                                        Client nimmt Zähne fürs Dorf an, der Host
##                                        tötet Wölfe neben ihm; nur der Client
##                                        bekommt Zähne, ab 4 keine mehr; nach der
##                                        Abgabe ist die Folgequest beim Client
##                                        verfügbar, beim Host gesperrt („Probe:“)
##   --host --class druid --ui-screenshots=<Ordner> --ui-screenshots-gruppe
##   --join <IP> --class mage --ui-screenshots=<Ordner> --ui-screenshots-gruppe
##                                        Zwei-Instanzen-Probe mit Bildern (#104):
##                                        Gruppenrahmen bei beiden, Auren und
##                                        Schaden am Mitglied, Klick und F2
##                                        wählen, Mitglied außer Reichweite
##                                        (abgedunkelt), Erfahrung nah/fern, tot
##                                        (grau), Verlassen mit Log-Meldung.
##                                        Weitere Clients (bis 4) füllen nur die
##                                        Rahmen. Dateien gruppe_<Breite>x<Höhe>_*.png
##   --host --ui-screenshots=<Ordner> --ui-screenshots-haendler
##                                        Händler (#116): Zeiger, Dialog, Händler-
##                                        fenster mit Tooltip, Kauf, Menge kaufen,
##                                        „Nicht genug Geld.“, Verkauf per Rechts-
##                                        klick, nicht verkäuflich, Plunder, Rückkauf,
##                                        Ausverkauft, Nachfüllen, Weggehen.
##                                        Dateien haendler_<Breite>x<Höhe>_*.png
##   --host --ui-screenshots=<Ordner> --ui-screenshots-haendler-probe
##   --join <IP> --ui-screenshots=<Ordner> --ui-screenshots-haendler-probe
##                                        Zwei-Instanzen-Probe (#116): gemeinsamer
##                                        Vorrat sinkt bei beiden, letzte Ware nur
##                                        einmal, Nachfüllen; der Client verkauft,
##                                        kauft zurück, verkauft Plunder, „Nicht
##                                        genug Geld.“, Menge kaufen, geht weg
##   --host --class warrior --ui-screenshots=<Ordner> --ui-screenshots-lehrer
##                                        Klassenlehrer (#117): Zeiger „trainer“,
##                                        Dialog, „Was werde ich noch lernen?“ mit
##                                        Tooltip, nichts mehr zu lernen, Abweisung
##                                        bei der Magierlehrerin, Talentfenster mit
##                                        spezialisierung_nur_beim_lehrer = 1 fern
##                                        vom Lehrer (deaktiviert, Ablehnung des
##                                        Hosts) und am Lehrer (Wahl). Dateien
##                                        lehrer_<Breite>x<Höhe>_*.png
##   --host --class warrior --ui-screenshots=<Ordner> --ui-screenshots-lehrer-probe
##   --join <IP> --class warrior --ui-screenshots=<Ordner> --ui-screenshots-lehrer-probe
##                                        Zwei-Instanzen-Probe (#117), beide mit
##                                        Konstante 1: Der Client wünscht die
##                                        Spezialisierung fern vom Lehrer
##                                        (abgelehnt), sieht „Was werde ich noch
##                                        lernen?“, wählt am Kriegerlehrer, wird
##                                        bei der Magierlehrerin abgewiesen und
##                                        will fern vom Lehrer wechseln
##                                        (abgelehnt); der Host gibt den
##                                        übertragenen Stand aus („Probe:“)
##   --host --class warrior --ui-screenshots=<Ordner> --ui-screenshots-sammeln
##                                        Sammelobjekte (#125) auf der Wolfswiese:
##                                        Kräuterbusch ohne Quest (kein Glitzern,
##                                        Zeiger Standard), mit Quest (Glitzern,
##                                        Zeiger „Plündern“), „Inventar ist voll.“,
##                                        Rechtsklick mit Log „Ihr sammelt: …“ und
##                                        ausgeblendetem Busch, Wiedererscheinen
##                                        nach respawn_s (Uhr vorgestellt), Ziel
##                                        erfüllt ohne Glitzern. Dateien
##                                        sammeln_<Breite>x<Höhe>_*.png
##   --host --class warrior --ui-screenshots=<Ordner> --ui-screenshots-sammeln-probe
##   --join <IP> --class mage --ui-screenshots=<Ordner> --ui-screenshots-sammeln-probe
##                                        Zwei-Instanzen-Probe (#125): Nur der
##                                        Client nimmt Kräuter für Alma an und
##                                        sammelt einen Busch (bei ihm weg, beim
##                                        Host sichtbar), der Host kann ihn ohne
##                                        Quest nicht sammeln, nimmt die Quest an
##                                        und sammelt denselben Busch; nach 120 s
##                                        sammelt der Client ihn erneut und
##                                        verlässt die Sitzung („Probe:“)
##   --host --ui-screenshots=<Ordner> --ui-screenshots-bau
##                                        Bau-Modus (#105, Editor-Start): F12 in der
##                                        Sitzung zeigt „gesperrt“; danach verlässt
##                                        die Instanz die Sitzung (offline) und
##                                        schaltet ein: Werkzeugleiste mit pausierter
##                                        Welt, Flugkamera an anderer Stelle (schräg
##                                        über dem Dorf); seit #131 Haus im Dorf
##                                        ausgewählt (Umriss, Infofeld), gezogen,
##                                        verschoben und gedreht, Markierungen der
##                                        unsichtbaren Punkte, Zustand nach
##                                        Rückgängig; seit #132 Speichern-Button
##                                        aktiv, Ergebnis mit Dateiliste, Meldung
##                                        bei veralteter Datei (geschrieben wird
##                                        nur in Kopien unter user://bau_tour/,
##                                        nie in die echten Gebiets-Szenen); seit
##                                        #106 Katalog mit Kategorien und
##                                        Vorschaubildern, Hüllbox-Vorschau, Zaun
##                                        und drei Bäume auf der Wolfswiese,
##                                        Zustand nach Löschen und Rückgängig,
##                                        Speichern in die Kopie; seit #107
##                                        Spawner im Trainingsgelände; seit #139
##                                        Werkzeug „Spawner“ in der Wolfswiese:
##                                        Gegner-Auswahl, gesetzter Spawner mit
##                                        Panel, Kopie, nach Löschen und
##                                        Rückgängig; zurück
##                                        im Spiel mit der Spielerkamera, dann die
##                                        Rückfrage „Speichern / Verwerfen /
##                                        Abbrechen“ bei „Spiel beenden“.
##                                        Dateien bau_<Breite>x<Höhe>_*.png
##   --host --ui-screenshots=<Ordner> --ui-screenshots-bau-probe
##   --join <IP> --ui-screenshots=<Ordner> --ui-screenshots-bau-probe
##                                        Zwei-Instanzen-Probe (#105): Der Host
##                                        wartet auf den Client; beide drücken F12
##                                        in der Sitzung (gesperrt, Meldung), der
##                                        Client verlässt die Sitzung, danach
##                                        läuft beim Host die Tour wie oben weiter
##   --host --ui-screenshots=<Ordner> --ui-screenshots-startzone
##   --join <IP> --ui-screenshots=<Ordner> --ui-screenshots-startzone
##                                        Gegner der Startzone (#140): Der Host
##                                        fotografiert Spawnbereiche (Umriss an) und
##                                        Gegner in Wolfswiese, Dunklem Wald,
##                                        Banditenstraße, Banditenlager und
##                                        Boss-Arena von oben; Host und Client geben
##                                        je Gebiet Anzahl, Arten und Stufen der
##                                        Gegner aus, die sie sehen („Probe:“).
##                                        Dateien startzone_<Breite>x<Höhe>_*.png
##   --host --ui-screenshots=<Ordner> --ui-screenshots-flucht
##                                        Hilferuf, Flucht und Sprechblasen (#80)
##                                        auf der Wolfswiese: Bandit ruft mit
##                                        Sprechblase, Nachbarn derselben Familie
##                                        kommen (Wolf und ferner Bandit nicht),
##                                        fliehender Bandit mit Sprechblase und
##                                        „Flucht“ im Overlay (F8), Rückkehr in
##                                        den Kampf, Boss-Phasensprüche als
##                                        Sprechblase. Dateien ki80_<Breite>x<Höhe>_*.png
##   --host --ui-screenshots=<Ordner> --ui-screenshots-flucht-probe
##   --join <IP> --ui-screenshots=<Ordner> --ui-screenshots-flucht-probe
##                                        Zwei-Instanzen-Probe (#80): A (Host)
##                                        greift einen Banditen an und bringt ihn
##                                        unter 70 % und 15 %; B (Client) sieht
##                                        Hilferuf, Flucht und Sprechblasen und
##                                        fotografiert sie. Beide geben jeden
##                                        Spruch und Zustand aus („Probe:“)
##   --host --ui-screenshots=<Ordner> --ui-screenshots-patrouille
##                                        Patrouille (#145) im Banditenlager:
##                                        unterwegs mit Route (Umriss) und
##                                        Overlay (F8), Pause am Wegpunkt, Kampf
##                                        (Leine ab Kampfbeginn), Rückkehr zum
##                                        nächsten Wegpunkt, Fortsetzen, Route im
##                                        Bau-Modus. Dateien ki145_<Breite>x<Höhe>_*.png
##   --host --ui-screenshots=<Ordner> --ui-screenshots-patrouille-probe
##   --join <IP> --ui-screenshots=<Ordner> --ui-screenshots-patrouille-probe
##                                        Zwei-Instanzen-Probe (#145): A und B
##                                        beobachten die Patrouille und geben
##                                        alle 2 s ihre Positionen aus
##                                        („Probe:“); A lässt sich angreifen und
##                                        verschwindet, B fotografiert
##   --host --ui-screenshots=<Ordner> --ui-screenshots-kolonne
##                                        Patrouille als Kolonne (#148) im
##                                        Banditenlager mit Overlay (F8):
##                                        unterwegs, an der Wende, Kampf, nach
##                                        dem Kampf wieder in Formation, nach
##                                        dem Tod des Anführers. Dateien
##                                        ki148_<Breite>x<Höhe>_*.png
##   --host --ui-screenshots=<Ordner> --ui-screenshots-kolonne-probe
##   --join <IP> --ui-screenshots=<Ordner> --ui-screenshots-kolonne-probe
##                                        Zwei-Instanzen-Probe (#148): A und B
##                                        geben alle 2 s die Positionen der
##                                        Kolonne aus („Probe:“, Host-Zeit), A
##                                        tötet den Anführer, B fotografiert
##   --host --ui-screenshots=<Ordner> --ui-screenshots-route
##                                        Werkzeug „Route“ (#146) im Banditenlager
##                                        (offline, Bau-Modus): vier nummerierte
##                                        Wegpunkte an Gruppe1, Panel mit
##                                        Auswahlliste „Laufweise“, Rundlauf,
##                                        ein einzelner Wegpunkt (Speichern
##                                        gesperrt), Patrouille geändert und in
##                                        eine Kopie unter user://bau_tour/
##                                        gespeichert. Dateien
##                                        bau146_<Breite>x<Höhe>_*.png
##   --host --ui-screenshots=<Ordner> --ui-screenshots-route-komfort
##                                        Werkzeug „Route“ (#151) im Banditenlager
##                                        (offline, Bau-Modus): Klick auf die
##                                        Linie der Patrouille fügt einen
##                                        Wegpunkt ein, Panel mit „Früher“,
##                                        „Später“ und „Route entfernen“, Route
##                                        entfernt; jeweils in eine Kopie unter
##                                        user://bau_tour/ gespeichert. Dateien
##                                        bau151_<Breite>x<Höhe>_*.png
##   --host --ui-screenshots=<Ordner> --ui-screenshots-spawner-vorschau
##                                        Spawner-Vorschau (#142) im
##                                        Banditenlager (offline, Bau-Modus):
##                                        Vorschau an Gruppe1 (Kreis), an der
##                                        Patrouille (Kolonne), neue Vorschau
##                                        nach geänderter Anzahl, Meldung ohne
##                                        Gegner (nachgestellt). Nichts wird
##                                        gespeichert. Dateien
##                                        bau142_<Breite>x<Höhe>_*.png
##   --host --ui-screenshots=<Ordner> --ui-screenshots-skalieren
##                                        Skalieren und Zahlenfeld (#136) im
##                                        Startdorf (offline, Bau-Modus): Haus
##                                        mit − verkleinert und mit + vergrößert,
##                                        Zahlenfeld mit eingetipptem Wert,
##                                        Stand nach dem Speichern (in eine Kopie
##                                        unter user://bau_tour/). Dateien
##                                        bau136_<Breite>x<Höhe>_*.png
##   --host --ui-screenshots=<Ordner> --ui-screenshots-raster-zufall
##                                        Raster und Zufall beim Setzen (#155)
##                                        auf der Wolfswiese (offline,
##                                        Bau-Modus): Katalog mit beiden
##                                        Schaltern, zufällig gedrehte und
##                                        große Bäume und Steine, Zäune auf
##                                        dem Raster, gerastetes Verschieben
##                                        und Pfeiltasten, Speichern (in eine
##                                        Kopie unter user://bau_tour/).
##                                        Dateien bau155_<Breite>x<Höhe>_*.png
##   --host --ui-screenshots=<Ordner> --ui-screenshots-mehrfachauswahl
##                                        Mehrfachauswahl (#156) auf der
##                                        Wolfswiese (offline, Bau-Modus):
##                                        Rahmen beim Aufziehen, Gruppe
##                                        gewählt mit Infofeld, Gruppe
##                                        verschoben, Meldung bei teilweisem
##                                        Löschen, Speichern (in eine Kopie
##                                        unter user://bau_tour/). Dateien
##                                        bau156_<Breite>x<Höhe>_*.png
##   --host --ui-screenshots=<Ordner> --ui-screenshots-gruppe-transform
##                                        Gruppe drehen, skalieren, kopieren
##                                        (#159) auf der Wolfswiese (offline,
##                                        Bau-Modus): Gruppe vor und nach R,
##                                        mit + vergrößert, mit Strg+D kopiert
##                                        (Kopien gewählt), abgelehntes Drehen
##                                        am Gebietsrand (Meldung). Dateien
##                                        bau159_<Breite>x<Höhe>_*.png
##   --host --ui-screenshots=<Ordner> --ui-screenshots-asset-manager
##                                        Asset-Manager (#162) auf der
##                                        Wolfswiese (offline, Bau-Modus):
##                                        Werkzeug „Assets“ mit Liste (ein
##                                        Modell „noch nicht importiert“) und
##                                        ausgefülltem Formular, doppelte ID
##                                        gesperrt, neues Asset im Katalog,
##                                        zweimal in der Welt gesetzt. Modelle
##                                        und Zielordner nur unter
##                                        user://bau_tour/ (Kopien der
##                                        training_dummy.glb), nichts gespeichert.
##                                        Dateien bau162_<Breite>x<Höhe>_*.png
##   --host --ui-screenshots=<Ordner> --ui-screenshots-asset-verwendung
##                                        Asset-Liste, „Wo benutzt?“ und
##                                        Löschen (#163) auf der Wolfswiese
##                                        (offline, Bau-Modus): Zaun und
##                                        Übungspuppe mehrfach gesetzt und in
##                                        Kopien der Gebiets-Szenen
##                                        gespeichert, Liste, Zaun je Gebiet,
##                                        Löschen gesperrt (benutzt), Rückfrage
##                                        und Löschen eines ungenutzten
##                                        Wrappers. Alles unter
##                                        user://bau_tour/. Dateien
##                                        bau163_<Breite>x<Höhe>_*.png
##   --host --ui-screenshots=<Ordner> --ui-screenshots-asset-austauschen
##                                        Asset austauschen (#170) auf der
##                                        Wolfswiese (offline, Bau-Modus):
##                                        Zäune in Kopien der Gebiets-Szenen
##                                        gespeichert, Vorschau „Alle Gebiete“
##                                        und „Ein Gebiet“, Abbruch mit
##                                        Fundstellen, Zäune durch
##                                        Übungspuppen ersetzt, Rückgängig.
##                                        Alles unter user://bau_tour/.
##   --host --ui-screenshots=<Ordner> --ui-screenshots-asset-bearbeiten
##                                        Asset bearbeiten (#167) auf der
##                                        Wolfswiese (offline, Bau-Modus):
##                                        Testwrapper „Übungspuppe“ zweimal
##                                        gesetzt und in Kopien der
##                                        Gebiets-Szenen gespeichert, Bereich
##                                        „Bearbeiten“ vorbelegt, doppelter
##                                        Name gesperrt, geändert (Kollision
##                                        keine, neuer Name, Boden aus),
##                                        übernommen (Hinweis, neuer Name im
##                                        Katalog), „Erst speichern“, Handszene
##                                        gesperrt. Alles unter
##                                        user://bau_tour/. Dateien
##                                        bau167_<Breite>x<Höhe>_*.png
##   --host --ui-screenshots=<Ordner> --ui-screenshots-asset-genau
##                                        Kollision „Genau“ (#168) auf der
##                                        Wolfswiese (offline, Bau-Modus):
##                                        Formular mit „Genau“ und „Hülle: n
##                                        Punkte“, angelegt und gesetzt (mit
##                                        sichtbaren Kollisionsformen, Strahl-
##                                        Probe an der Hülle), Bereich
##                                        „Bearbeiten“ mit „Genau“ vorbelegt,
##                                        Wechsel zu „Kiste“. Alles unter
##                                        user://bau_tour/. Dateien
##                                        bau168_<Breite>x<Höhe>_*.png
##   --host --ui-screenshots=<Ordner> --ui-screenshots-asset-kategorie
##                                        Kategorie wechseln (#169) auf der
##                                        Wolfswiese (offline, Bau-Modus):
##                                        Testwrapper „Übungspuppe“ und
##                                        „Strohpuppe“, Übungspuppe dreimal
##                                        gesetzt und in Kopien der
##                                        Gebiets-Szenen gespeichert, Bereich
##                                        „Kategorie“ vorbelegt, Vorschau neue
##                                        und bestehende Kategorie, Handszene
##                                        gesperrt, verschoben (Infofeld,
##                                        Verlauf geleert), Kopie mit Strg+D,
##                                        „Erst speichern“. Alles unter
##                                        user://bau_tour/. Dateien
##                                        bau169_<Breite>x<Höhe>_*.png
##   --host --ui-screenshots=<Ordner> --ui-screenshots-npc-setzen
##                                        NPCs setzen (#164) im Startdorf
##                                        (offline, Bau-Modus): Werkzeug
##                                        „NPCs“ mit Panel und Vorschau,
##                                        Marta Kesselbach zweimal gesetzt,
##                                        einmal kopiert, Schmied gelöscht,
##                                        Vorschau außerhalb der Gebiete,
##                                        gespeichert in eine Kopie unter
##                                        user://bau_tour/ (danach
##                                        aufgeräumt). Dateien
##                                        bau164_<Breite>x<Höhe>_*.png
##   --host --ui-screenshots=<Ordner> --ui-screenshots-npc-bearbeiten
##                                        NPC-Eintrag anlegen und bearbeiten
##                                        (#176) im Startdorf (offline,
##                                        Bau-Modus): „Neu …“ mit Namensfeld,
##                                        neuer NPC ohne Begrüßung (Fehler am
##                                        Feld, Setzen abgelehnt), Begrüßung,
##                                        zweimal gesetzt, umbenannt (alle
##                                        Beschriftungen), „|“ abgelehnt,
##                                        gespeichert in Kopien unter
##                                        user://bau_tour/, danach im Spiel
##                                        angesprochen (Dialog ohne Rolle mit
##                                        Begrüßung). Danach aufgeräumt.
##                                        Dateien bau176_<Breite>x<Höhe>_*.png
##   --host --ui-screenshots=<Ordner> --ui-screenshots-npc-rollen
##                                        NPC-Rollen bearbeiten (#179) im
##                                        Startdorf (offline, Bau-Modus):
##                                        Panel unter der Werkzeugleiste,
##                                        neuer NPC mit Händler- und
##                                        Gesprächsrolle, Früher/Später,
##                                        Lehrer mit Ablehnungstext,
##                                        Scrollbereich bei vielen Rollen,
##                                        „questgeber“ bleibt (Schmied),
##                                        zweimal gesetzt, gespeichert in
##                                        Kopien unter user://bau_tour/,
##                                        danach im Spiel angesprochen und
##                                        Händlerfenster mit Kauf. Danach
##                                        aufgeräumt. Lage im Log („Probe:“).
##                                        Dateien bau179_<Breite>x<Höhe>_*.png
##   --host --ui-screenshots=<Ordner> --ui-screenshots-npc-vorlagen
##                                        NPC-Vorlagen und „Eintrag löschen“
##                                        (#181) im Startdorf (offline,
##                                        Bau-Modus): Anlegebereich mit
##                                        geöffneter Vorlagenauswahl,
##                                        „Warenverkäufer“ mit fokussierter
##                                        Händler-Auswahl, Löschen abgelehnt
##                                        (Punkte, Quests, Gesprächsseiten),
##                                        gelöscht ohne Rückfrage, Rückgängig,
##                                        Vorlage „Lehrer“, gespeichert in
##                                        Kopien unter user://bau_tour/. Danach
##                                        aufgeräumt. Stand im Log („Probe:“).
##                                        Dateien bau181_<Breite>x<Höhe>_*.png
##   --ui-screenshots=<Ordner> --ui-screenshots-allein-spielen
##                                        „Allein spielen“ (#183), ohne --host:
##                                        Hauptmenü mit Fokus auf „Allein
##                                        spielen“, Klick darauf, Charakterauswahl
##                                        (legt einen Beispielcharakter an, falls
##                                        keiner da ist), „Welt betreten“ ohne
##                                        Dialog, Welt offline, F12 öffnet den
##                                        Bau-Modus. Stand im Log („Probe:“).
##                                        Dateien allein_*.png
##                                        Dateien bau170_<Breite>x<Höhe>_*.png
## Optional --ui-screenshots-prefix=<Text> vor jedem Dateinamen (z. B. „1080p_“).
## Fenstergröße über Godots --resolution (z. B. --resolution 2560x1440).
## Gestartet vom Hauptmenü (MainMenu._ready); die Szene bleibt bei
## Szenenwechseln erhalten (hängt an der Wurzel).

const ARG_DIR := "--ui-screenshots"
const ARG_PREFIX := "--ui-screenshots-prefix"
const ARG_ICONS := "--ui-screenshots-icons"
const ARG_EQUIPMENT := "--ui-screenshots-equipment"
const ARG_ENEMIES := "--ui-screenshots-enemies"
const ARG_ENEMIES_PROBE := "--ui-screenshots-enemies-probe"
const ARG_VFX := "--ui-screenshots-vfx"
const ARG_VFX_PROBE := "--ui-screenshots-vfx-probe"
const ARG_AI := "--ui-screenshots-ai"
const ARG_AI_PROBE := "--ui-screenshots-ai-probe"
const ARG_POOLS := "--ui-screenshots-pools"
const ARG_POOLS_PROBE := "--ui-screenshots-pools-probe"
const ARG_USE := "--ui-screenshots-einsatz"
const ARG_USE_PROBE := "--ui-screenshots-einsatz-probe"
const ARG_SPELL := "--ui-screenshots-zauber"
const ARG_SPELL_PROBE := "--ui-screenshots-zauber-probe"
const ARG_WARN := "--ui-screenshots-warnung"
const ARG_WARN_PROBE := "--ui-screenshots-warnung-probe"
const ARG_FORM := "--ui-screenshots-formen"
const ARG_FORM_PROBE := "--ui-screenshots-formen-probe"
const ARG_BOSS := "--ui-screenshots-boss"
const ARG_BOSS_PROBE := "--ui-screenshots-boss-probe"
const ARG_HELPER := "--ui-screenshots-helfer"
const ARG_HELPER_PROBE := "--ui-screenshots-helfer-probe"
const ARG_BOSS_BAR := "--ui-screenshots-bossbalken"
const ARG_BOSS_BAR_PROBE := "--ui-screenshots-bossbalken-probe"
const ARG_FRAME := "--ui-screenshots-zielrahmen"
const ARG_FRAME_PROBE := "--ui-screenshots-zielrahmen-probe"
const ARG_LOOT := "--ui-screenshots-beute"
const ARG_LOOT_PROBE := "--ui-screenshots-beute-probe"
const ARG_NPC := "--ui-screenshots-npc"
const ARG_NPC_PROBE := "--ui-screenshots-npc-probe"
const ARG_QUEST := "--ui-screenshots-quests"
const ARG_QUEST_PROBE := "--ui-screenshots-quests-probe"
const ARG_GIVER := "--ui-screenshots-questgeber"
const ARG_GIVER_PROBE := "--ui-screenshots-questgeber-probe"
const ARG_QUEST_LOG := "--ui-screenshots-questlog"
const ARG_QUEST_LOG_PROBE := "--ui-screenshots-questlog-probe"
const ARG_QUEST_LOOT := "--ui-screenshots-questbeute"
const ARG_QUEST_LOOT_PROBE := "--ui-screenshots-questbeute-probe"
const ARG_PARTY := "--ui-screenshots-gruppe"
const ARG_MERCHANT := "--ui-screenshots-haendler"
const ARG_MERCHANT_PROBE := "--ui-screenshots-haendler-probe"
const ARG_TRAINER := "--ui-screenshots-lehrer"
const ARG_TRAINER_PROBE := "--ui-screenshots-lehrer-probe"
const ARG_GATHER := "--ui-screenshots-sammeln"
const ARG_GATHER_PROBE := "--ui-screenshots-sammeln-probe"
const ARG_BUILD := "--ui-screenshots-bau"
const ARG_BUILD_PROBE := "--ui-screenshots-bau-probe"
const ARG_STARTZONE := "--ui-screenshots-startzone"
const ARG_FLIGHT := "--ui-screenshots-flucht"
const ARG_FLIGHT_PROBE := "--ui-screenshots-flucht-probe"
const ARG_PATROL := "--ui-screenshots-patrouille"
const ARG_PATROL_PROBE := "--ui-screenshots-patrouille-probe"
const ARG_COLUMN := "--ui-screenshots-kolonne"
const ARG_COLUMN_PROBE := "--ui-screenshots-kolonne-probe"
const ARG_ROUTE := "--ui-screenshots-route"
const ARG_ROUTE_COMFORT := "--ui-screenshots-route-komfort"
const ARG_SPAWNER_PREVIEW := "--ui-screenshots-spawner-vorschau"
const ARG_SCALE := "--ui-screenshots-skalieren"
const ARG_GRID_RANDOM := "--ui-screenshots-raster-zufall"
const ARG_MULTI_SELECT := "--ui-screenshots-mehrfachauswahl"
const ARG_GROUP_TRANSFORM := "--ui-screenshots-gruppe-transform"
const ARG_ASSET_MANAGER := "--ui-screenshots-asset-manager"
const ARG_ASSET_USAGE := "--ui-screenshots-asset-verwendung"
const ARG_ASSET_REPLACE := "--ui-screenshots-asset-austauschen"
const ARG_ASSET_EDIT := "--ui-screenshots-asset-bearbeiten"
const ARG_ASSET_HULL := "--ui-screenshots-asset-genau"
const ARG_ASSET_CATEGORY := "--ui-screenshots-asset-kategorie"
const ARG_NPC_PLACE := "--ui-screenshots-npc-setzen"
const ARG_NPC_EDIT := "--ui-screenshots-npc-bearbeiten"
const ARG_NPC_ROLES := "--ui-screenshots-npc-rollen"
const ARG_NPC_TEMPLATES := "--ui-screenshots-npc-vorlagen"
const ARG_OFFLINE := "--ui-screenshots-allein-spielen"
## Zielrahmen (#100): Spielername mit der höchsten erlaubten Länge (16).
const FRAME_LONG_NAME := "Morgensternwache"
## Gegner-KI (#37): Mitte des Bildausschnitts auf der Wolfswiese (lokal).
const AI_SPOT := Vector3(-25, 0, 25)
## Zwei-Instanzen-Probe (#36): So lange steht der Client bei den Wölfen, so
## lange läuft die Probe insgesamt (länger als leiche_dauer).
const PROBE_STAY_NEAR := 35.0
const PROBE_DURATION := 135.0
const CHARACTER_SELECT_SCENE := "res://scenes/ui/character_select.tscn"
const CHARACTER_CREATION_SCENE := "res://scenes/ui/character_creation.tscn"

var _dir := ""
var _prefix := ""
var _hud_tour := false
var _icon_tour := false
var _equipment_tour := false
var _client_tour := false
var _enemy_tour := false
var _enemy_probe := false
var _vfx_tour := false
var _vfx_probe := false
var _ai_tour := false
var _ai_probe := false
var _pools_tour := false
var _pools_probe := false
var _use_tour := false
var _use_probe := false
var _spell_tour := false
var _spell_probe := false
var _warn_tour := false
var _warn_probe := false
var _form_tour := false
var _form_probe := false
var _boss_tour := false
var _boss_probe := false
var _helper_tour := false
var _helper_probe := false
var _boss_bar_tour := false
var _boss_bar_probe := false
var _frame_tour := false
var _frame_probe := false
var _loot_tour := false
var _loot_probe := false
var _npc_tour := false
var _npc_probe := false
var _quest_tour := false
var _quest_probe := false
var _giver_tour := false
var _giver_probe := false
var _quest_log_tour := false
var _quest_log_probe := false
var _quest_loot_tour := false
var _quest_loot_probe := false
var _party_probe := false
var _merchant_tour := false
var _merchant_probe := false
var _trainer_tour := false
var _trainer_probe := false
var _gather_tour := false
var _gather_probe := false
var _build_tour := false
var _build_probe := false
var _startzone := false
var _flight_tour := false
var _flight_probe := false
var _patrol_tour := false
var _patrol_probe := false
var _column_tour := false
var _column_probe := false
var _route_tour := false
var _route_comfort_tour := false
var _spawner_preview_tour := false
var _scale_tour := false
var _grid_random_tour := false
var _multi_select_tour := false
var _group_transform_tour := false
var _asset_manager_tour := false
var _asset_usage_tour := false
var _asset_replace_tour := false
var _asset_edit_tour := false
var _asset_hull_tour := false
var _asset_category_tour := false
var _npc_place_tour := false
var _npc_edit_tour := false
var _npc_roles_tour := false
var _npc_templates_tour := false
var _offline_tour := false
var _is_client := false


## Startet die Tour, wenn der Startparameter gesetzt ist.
static func start_if_requested(tree: SceneTree) -> void:
	if not OS.is_debug_build() or tree.root.has_node(^"UiScreenshots"):
		return
	var args := PackedStringArray()
	args.append_array(OS.get_cmdline_args())
	args.append_array(OS.get_cmdline_user_args())
	var dir := ""
	var prefix := ""
	var hud := false
	var icons := false
	var equipment := false
	var enemies := false
	var enemy_probe := false
	var vfx := false
	var vfx_probe := false
	var ai := false
	var ai_probe := false
	var pools := false
	var pools_probe := false
	var use := false
	var use_probe := false
	var spell := false
	var spell_probe := false
	var warn := false
	var warn_probe := false
	var form := false
	var form_probe := false
	var boss := false
	var boss_probe := false
	var helper := false
	var helper_probe := false
	var boss_bar := false
	var boss_bar_probe := false
	var frame := false
	var frame_probe := false
	var loot := false
	var loot_probe := false
	var npc := false
	var npc_probe := false
	var quest := false
	var quest_probe := false
	var giver := false
	var giver_probe := false
	var quest_log := false
	var quest_log_probe := false
	var quest_loot := false
	var quest_loot_probe := false
	var party := false
	var merchant := false
	var merchant_probe := false
	var trainer := false
	var trainer_probe := false
	var gather := false
	var gather_probe := false
	var build := false
	var build_probe := false
	var startzone := false
	var flight := false
	var flight_probe := false
	var patrol := false
	var patrol_probe := false
	var column := false
	var column_probe := false
	var route := false
	var route_comfort := false
	var spawner_preview := false
	var scaling := false
	var grid_random := false
	var multi_select := false
	var group_transform := false
	var asset_manager := false
	var asset_usage := false
	var asset_replace := false
	var asset_edit := false
	var asset_hull := false
	var asset_category := false
	var npc_place := false
	var npc_edit := false
	var npc_roles := false
	var npc_templates := false
	var offline := false
	var join := false
	for arg in args:
		if arg.begins_with(ARG_PREFIX + "="):
			prefix = arg.get_slice("=", 1)
		elif arg.begins_with(ARG_DIR + "="):
			dir = arg.get_slice("=", 1)
		elif arg == "--host":
			hud = true
		elif arg == "--join":
			join = true
		elif arg == ARG_ICONS:
			icons = true
		elif arg == ARG_EQUIPMENT:
			equipment = true
		elif arg == ARG_ENEMIES:
			enemies = true
		elif arg == ARG_ENEMIES_PROBE:
			enemy_probe = true
		elif arg == ARG_VFX:
			vfx = true
		elif arg == ARG_VFX_PROBE:
			vfx_probe = true
		elif arg == ARG_AI:
			ai = true
		elif arg == ARG_AI_PROBE:
			ai_probe = true
		elif arg == ARG_POOLS:
			pools = true
		elif arg == ARG_USE:
			use = true
		elif arg == ARG_USE_PROBE:
			use_probe = true
		elif arg == ARG_SPELL:
			spell = true
		elif arg == ARG_SPELL_PROBE:
			spell_probe = true
		elif arg == ARG_WARN:
			warn = true
		elif arg == ARG_WARN_PROBE:
			warn_probe = true
		elif arg == ARG_FORM:
			form = true
		elif arg == ARG_FORM_PROBE:
			form_probe = true
		elif arg == ARG_BOSS:
			boss = true
		elif arg == ARG_BOSS_PROBE:
			boss_probe = true
		elif arg == ARG_HELPER:
			helper = true
		elif arg == ARG_HELPER_PROBE:
			helper_probe = true
		elif arg == ARG_BOSS_BAR:
			boss_bar = true
		elif arg == ARG_BOSS_BAR_PROBE:
			boss_bar_probe = true
		elif arg == ARG_FRAME:
			frame = true
		elif arg == ARG_FRAME_PROBE:
			frame_probe = true
		elif arg == ARG_LOOT:
			loot = true
		elif arg == ARG_LOOT_PROBE:
			loot_probe = true
		elif arg == ARG_NPC:
			npc = true
		elif arg == ARG_NPC_PROBE:
			npc_probe = true
		elif arg == ARG_QUEST:
			quest = true
		elif arg == ARG_QUEST_PROBE:
			quest_probe = true
		elif arg == ARG_GIVER:
			giver = true
		elif arg == ARG_GIVER_PROBE:
			giver_probe = true
		elif arg == ARG_QUEST_LOG:
			quest_log = true
		elif arg == ARG_QUEST_LOG_PROBE:
			quest_log_probe = true
		elif arg == ARG_QUEST_LOOT:
			quest_loot = true
		elif arg == ARG_QUEST_LOOT_PROBE:
			quest_loot_probe = true
		elif arg == ARG_PARTY:
			party = true
		elif arg == ARG_MERCHANT:
			merchant = true
		elif arg == ARG_MERCHANT_PROBE:
			merchant_probe = true
		elif arg == ARG_TRAINER:
			trainer = true
		elif arg == ARG_TRAINER_PROBE:
			trainer_probe = true
		elif arg == ARG_GATHER:
			gather = true
		elif arg == ARG_GATHER_PROBE:
			gather_probe = true
		elif arg == ARG_BUILD:
			build = true
		elif arg == ARG_BUILD_PROBE:
			build_probe = true
		elif arg == ARG_STARTZONE:
			startzone = true
		elif arg == ARG_FLIGHT:
			flight = true
		elif arg == ARG_FLIGHT_PROBE:
			flight_probe = true
		elif arg == ARG_PATROL:
			patrol = true
		elif arg == ARG_PATROL_PROBE:
			patrol_probe = true
		elif arg == ARG_COLUMN:
			column = true
		elif arg == ARG_COLUMN_PROBE:
			column_probe = true
		elif arg == ARG_ROUTE:
			route = true
		elif arg == ARG_ROUTE_COMFORT:
			route_comfort = true
		elif arg == ARG_SCALE:
			scaling = true
		elif arg == ARG_GRID_RANDOM:
			grid_random = true
		elif arg == ARG_MULTI_SELECT:
			multi_select = true
		elif arg == ARG_GROUP_TRANSFORM:
			group_transform = true
		elif arg == ARG_ASSET_MANAGER:
			asset_manager = true
		elif arg == ARG_ASSET_USAGE:
			asset_usage = true
		elif arg == ARG_ASSET_REPLACE:
			asset_replace = true
		elif arg == ARG_ASSET_EDIT:
			asset_edit = true
		elif arg == ARG_ASSET_HULL:
			asset_hull = true
		elif arg == ARG_ASSET_CATEGORY:
			asset_category = true
		elif arg == ARG_NPC_PLACE:
			npc_place = true
		elif arg == ARG_NPC_EDIT:
			npc_edit = true
		elif arg == ARG_NPC_ROLES:
			npc_roles = true
		elif arg == ARG_NPC_TEMPLATES:
			npc_templates = true
		elif arg == ARG_OFFLINE:
			offline = true
		elif arg == ARG_SPAWNER_PREVIEW:
			spawner_preview = true
		elif arg == ARG_POOLS_PROBE:
			pools_probe = true
	if dir == "":
		return
	var node := UiScreenshots.new()
	node.name = "UiScreenshots"
	node._dir = dir
	node._prefix = prefix
	node._hud_tour = hud
	node._icon_tour = hud and icons
	node._equipment_tour = hud and equipment
	node._client_tour = join and equipment
	node._enemy_tour = hud and enemies
	node._enemy_probe = enemy_probe and (hud or join)
	node._vfx_tour = hud and vfx
	node._vfx_probe = vfx_probe and (hud or join)
	node._ai_tour = hud and ai
	node._ai_probe = ai_probe and (hud or join)
	node._pools_tour = hud and pools
	node._pools_probe = pools_probe and (hud or join)
	node._use_tour = hud and use
	node._use_probe = use_probe and (hud or join)
	node._spell_tour = hud and spell
	node._spell_probe = spell_probe and (hud or join)
	node._warn_tour = hud and warn
	node._warn_probe = warn_probe and (hud or join)
	node._form_tour = hud and form
	node._form_probe = form_probe and (hud or join)
	node._boss_tour = hud and boss
	node._boss_probe = boss_probe and (hud or join)
	node._helper_tour = hud and helper
	node._helper_probe = helper_probe and (hud or join)
	node._boss_bar_tour = hud and boss_bar
	node._boss_bar_probe = boss_bar_probe and (hud or join)
	node._frame_tour = hud and frame
	node._frame_probe = frame_probe and (hud or join)
	node._loot_tour = hud and loot
	node._loot_probe = loot_probe and (hud or join)
	node._npc_tour = hud and npc
	node._npc_probe = npc_probe and (hud or join)
	node._quest_tour = hud and quest
	node._quest_probe = quest_probe and (hud or join)
	node._giver_tour = hud and giver
	node._giver_probe = giver_probe and (hud or join)
	node._quest_log_tour = hud and quest_log
	node._quest_log_probe = quest_log_probe and (hud or join)
	node._quest_loot_tour = hud and quest_loot
	node._quest_loot_probe = quest_loot_probe and (hud or join)
	node._party_probe = party and (hud or join)
	node._merchant_tour = merchant and hud
	node._merchant_probe = merchant_probe and (hud or join)
	node._trainer_tour = trainer and hud
	node._trainer_probe = trainer_probe and (hud or join)
	node._gather_tour = gather and hud
	node._gather_probe = gather_probe and (hud or join)
	node._build_tour = build and hud
	node._build_probe = build_probe and (hud or join)
	node._startzone = startzone and (hud or join)
	node._flight_tour = flight and hud
	node._flight_probe = flight_probe and (hud or join)
	node._patrol_tour = patrol and hud
	node._patrol_probe = patrol_probe and (hud or join)
	node._column_tour = column and hud
	node._column_probe = column_probe and (hud or join)
	node._route_tour = route and hud
	node._route_comfort_tour = route_comfort and hud
	node._spawner_preview_tour = spawner_preview and hud
	node._scale_tour = scaling and hud
	node._grid_random_tour = grid_random and hud
	node._multi_select_tour = multi_select and hud
	node._group_transform_tour = group_transform and hud
	node._asset_manager_tour = asset_manager and hud
	node._asset_usage_tour = asset_usage and hud
	node._asset_replace_tour = asset_replace and hud
	node._asset_edit_tour = asset_edit and hud
	node._asset_hull_tour = asset_hull and hud
	node._asset_category_tour = asset_category and hud
	node._npc_place_tour = npc_place and hud
	node._npc_edit_tour = npc_edit and hud
	node._npc_roles_tour = npc_roles and hud
	node._npc_templates_tour = npc_templates and hud
	# Startet bewusst ohne --host/--join: der Weg führt über das Hauptmenü.
	node._offline_tour = offline and not hud and not join
	node._is_client = join
	node.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.add_child.call_deferred(node)


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(_dir)
	if _offline_tour:
		_run_offline_tour()
	elif _npc_templates_tour:
		_run_npc_templates_tour()
	elif _npc_roles_tour:
		_run_npc_roles_tour()
	elif _npc_edit_tour:
		_run_npc_edit_tour()
	elif _npc_place_tour:
		_run_npc_place_tour()
	elif _asset_category_tour:
		_run_asset_category_tour()
	elif _asset_hull_tour:
		_run_asset_hull_tour()
	elif _asset_edit_tour:
		_run_asset_edit_tour()
	elif _asset_replace_tour:
		_run_asset_replace_tour()
	elif _asset_usage_tour:
		_run_asset_usage_tour()
	elif _asset_manager_tour:
		_run_asset_manager_tour()
	elif _group_transform_tour:
		_run_group_transform_tour()
	elif _multi_select_tour:
		_run_multi_select_tour()
	elif _grid_random_tour:
		_run_grid_random_tour()
	elif _scale_tour:
		_run_scale_tour()
	elif _spawner_preview_tour:
		_run_spawner_preview_tour()
	elif _route_comfort_tour:
		_run_route_comfort_tour()
	elif _route_tour:
		_run_route_tour()
	elif _column_probe:
		if _is_client:
			_run_column_probe_client()
		else:
			_run_column_probe_host()
	elif _column_tour:
		_run_column_tour()
	elif _patrol_probe:
		if _is_client:
			_run_patrol_probe_client()
		else:
			_run_patrol_probe_host()
	elif _patrol_tour:
		_run_patrol_tour()
	elif _flight_probe:
		if _is_client:
			_run_flight_probe_client()
		else:
			_run_flight_probe_host()
	elif _flight_tour:
		_run_flight_tour()
	elif _startzone:
		_run_startzone_tour()
	elif _build_probe and _is_client:
		_run_build_probe_client()
	elif _build_tour or _build_probe:
		_run_build_tour()
	elif _gather_probe:
		if _is_client:
			_run_gather_probe_client()
		else:
			_run_gather_probe_host()
	elif _gather_tour:
		_run_gather_tour()
	elif _trainer_probe:
		if _is_client:
			_run_trainer_probe_client()
		else:
			_run_trainer_probe_host()
	elif _trainer_tour:
		_run_trainer_tour()
	elif _merchant_probe:
		if _is_client:
			_run_merchant_probe_client()
		else:
			_run_merchant_probe_host()
	elif _merchant_tour:
		_run_merchant_tour()
	elif _party_probe:
		if _is_client:
			_run_party_probe_client()
		else:
			_run_party_probe_host()
	elif _quest_loot_probe:
		if _is_client:
			_run_quest_loot_probe_client()
		else:
			_run_quest_loot_probe_host()
	elif _quest_loot_tour:
		_run_quest_loot_tour()
	elif _quest_log_probe:
		if _is_client:
			_run_quest_log_probe_client()
		else:
			_run_quest_log_probe_host()
	elif _quest_log_tour:
		_run_quest_log_tour()
	elif _giver_probe:
		if _is_client:
			_run_giver_probe_client()
		else:
			_run_giver_probe_host()
	elif _giver_tour:
		_run_giver_tour()
	elif _quest_probe:
		if _is_client:
			_run_quest_probe_client()
		else:
			_run_quest_probe_host()
	elif _quest_tour:
		_run_quest_tour()
	elif _npc_probe:
		if _is_client:
			_run_npc_probe_client()
		else:
			_run_npc_probe_host()
	elif _npc_tour:
		_run_npc_tour()
	elif _loot_probe:
		if _is_client:
			_run_loot_probe_client()
		else:
			_run_loot_probe_host()
	elif _loot_tour:
		_run_loot_tour()
	elif _frame_probe:
		if _is_client:
			_run_frame_probe_client()
		else:
			_run_frame_probe_host()
	elif _frame_tour:
		_run_frame_tour()
	elif _boss_bar_probe:
		if _is_client:
			_run_boss_bar_probe_client()
		else:
			_run_boss_bar_probe_host()
	elif _boss_bar_tour:
		_run_boss_bar_tour()
	elif _helper_probe:
		if _is_client:
			_run_helper_probe_client()
		else:
			_run_helper_probe_host()
	elif _helper_tour:
		_run_helper_tour()
	elif _boss_probe:
		if _is_client:
			_run_boss_probe_client()
		else:
			_run_boss_probe_host()
	elif _boss_tour:
		_run_boss_tour()
	elif _form_probe:
		if _is_client:
			_run_form_probe_client()
		else:
			_run_form_probe_host()
	elif _form_tour:
		_run_form_tour()
	elif _warn_probe:
		if _is_client:
			_run_warn_probe_client()
		else:
			_run_warn_probe_host()
	elif _warn_tour:
		_run_warn_tour()
	elif _spell_probe:
		if _is_client:
			_run_spell_probe_client()
		else:
			_run_spell_probe_host()
	elif _spell_tour:
		_run_spell_tour()
	elif _use_probe:
		if _is_client:
			_run_use_probe_client()
		else:
			_run_use_probe_host()
	elif _use_tour:
		_run_use_tour()
	elif _pools_probe:
		_run_pools_probe()
	elif _pools_tour:
		_run_pools_tour()
	elif _ai_probe:
		if _is_client:
			_run_ai_probe_client()
		else:
			_run_ai_probe_host()
	elif _ai_tour:
		_run_ai_tour()
	elif _vfx_probe:
		if _is_client:
			_run_vfx_probe_client()
		else:
			_run_vfx_probe_host()
	elif _vfx_tour:
		_run_vfx_tour()
	elif _enemy_probe:
		if _is_client:
			_run_enemy_probe_client()
		else:
			_run_enemy_probe_host()
	elif _enemy_tour:
		_run_enemy_tour()
	elif _client_tour:
		_run_equipment_client_tour()
	elif _equipment_tour:
		_run_equipment_tour()
	elif _icon_tour:
		_run_icon_tour()
	elif _hud_tour:
		_run_hud_tour()
	else:
		_run_menu_tour()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := _dir.path_join(_prefix + file_name + ".png")
	image.save_png(path)
	print("UiScreenshots: %s (%d × %d)" % [path, image.get_width(), image.get_height()])


func _run_menu_tour() -> void:
	await _wait(1.5)
	await _shot("hauptmenue")
	var menu := get_tree().current_scene
	var dialog := menu.get_node_or_null(^"%MessageDialog") as MessageDialog
	if dialog != null:
		dialog.open("Sitzung beendet", "Der Host hat die Sitzung beendet. Ihr seid zurück im Hauptmenü.")
		await _wait(0.5)
		await _shot("dialog")
		dialog.visible = false
	get_tree().change_scene_to_file(CHARACTER_SELECT_SCENE)
	await _wait(2.0)
	await _shot("charakterauswahl")
	get_tree().change_scene_to_file(CHARACTER_CREATION_SCENE)
	await _wait(2.0)
	await _shot("charaktererstellung")
	get_tree().quit()


## „Allein spielen“ (#183): Hauptmenü → Charakterauswahl → Welt ohne
## Sitzung → F12 (Bau-Modus). Klicks als pressed-Signal, F12 als echte
## Taste über Input.parse_input_event.
func _run_offline_tour() -> void:
	await _wait(1.5)
	var menu := get_tree().current_scene
	var offline_button := menu.get_node_or_null(^"%OfflineButton") as Button
	if offline_button == null:
		push_error("UiScreenshots: „Allein spielen“ fehlt im Hauptmenü")
		get_tree().quit(1)
		return
	print("Probe: Hauptmenü [%s], Fokus auf „%s“" % [
			", ".join(offline_button.get_parent().get_children().map(func(b: Node) -> String: return (b as Button).text)),
			offline_button.text if offline_button.has_focus() else "(anderer Button)"])
	await _shot("allein_01_hauptmenue")
	if CharacterStore.count() == 0:
		SampleCharacters.add_samples(1)
	offline_button.pressed.emit()
	await _wait(2.0)
	var select := get_tree().current_scene
	print("Probe: Charakterauswahl, Modus %s" % GameSession.Mode.keys()[GameSession.mode])
	await _shot("allein_02_charakterauswahl")
	var enter := select.get_node_or_null(^"%EnterWorldButton") as Button
	var connect_dialog := select.get_node_or_null(^"%ConnectDialog") as Control
	if enter == null:
		push_error("UiScreenshots: „Welt betreten“ fehlt")
		get_tree().quit(1)
		return
	enter.pressed.emit()
	print("Probe: Verbindungsdialog nach „Welt betreten“ %s" % [
			"offen" if connect_dialog != null and connect_dialog.visible else "nicht offen"])
	var world := await _await_world()
	if world == null:
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	await _wait(2.0)
	print("Probe: Welt geladen, is_online %s, is_host %s, Spieler %d" % [
			Network.is_online(), Network.is_host(), Network.get_players().size()])
	await _shot("allein_03_welt_offline")
	var mode: BuildMode = world.get_build_mode() if world.has_method(&"get_build_mode") else null
	var key := InputEventKey.new()
	key.keycode = KEY_F12
	key.physical_keycode = KEY_F12
	key.pressed = true
	Input.parse_input_event(key)
	var release := key.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)
	await _wait(1.0)
	var active := mode != null and mode.is_active()
	print("Probe: F12 – Bau-Modus %s%s" % [
			"aktiv" if active else "nicht aktiv",
			"" if mode == null or mode.get_blocked_reason() == "" else " (%s)" % mode.get_blocked_reason()])
	await _shot("allein_04_bau_modus")
	if active:
		mode.stop()
	await _wait(0.5)
	get_tree().quit(0 if active else 1)


func _run_hud_tour() -> void:
	var world: Node = null
	for i in 120:
		await _wait(0.25)
		world = get_tree().current_scene
		if world != null and world.has_method(&"get_local_player") and world.get_local_player() != null:
			break
	if world == null or not world.has_method(&"get_hud"):
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	await _wait(2.0)
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	var inventory: Inventory = world.get_local_inventory()
	if inventory != null:
		for id: StringName in [&"wolfsfell", &"schwert_rostig", &"lederkappe", &"tasche_mittel",
				&"tasche_gross", &"leuchtkristall", &"brot_hart", &"zahn_zerbrochen", &"brief_versiegelt"]:
			inventory.add_item(id, 7 if ItemInfo.stack_size(id) > 1 else 1)
		inventory.add_item(&"tasche_klein")
		inventory.add_money(12345)
	# Ziel: nächster Kandidat der Tab-Auswahl.
	var targeting := player.get_targeting()
	var target: Unit = null
	if targeting != null:
		var candidates := targeting.get_tab_candidates()
		if candidates.is_empty():
			# Nächsten Feind suchen und die eigene Figur davor stellen (nur für
			# das Bild, wie ein Teleport im Entwickler-Panel).
			var best: Unit = null
			for node in get_tree().get_nodes_in_group(Unit.GROUP):
				var unit := node as Unit
				if unit == null or unit == player or unit.is_dead() or not Combat.is_hostile(player, unit):
					continue
				if best == null or unit.global_position.distance_to(player.global_position) \
						< best.global_position.distance_to(player.global_position):
					best = unit
			if best != null:
				var away := (player.global_position - best.global_position)
				away.y = 0.0
				away = away.normalized() if away.length() > 0.01 else Vector3.BACK
				player.global_position = best.global_position + away * 12.0
				player.look_at(Vector3(best.global_position.x, player.global_position.y, best.global_position.z))
				await _wait(1.0)
				candidates = targeting.get_tab_candidates()
		if not candidates.is_empty():
			target = candidates[0]
			targeting.select(target)
	# Auren (nur zur Ansicht, wie die Testauren im Entwickler-Panel).
	for aura_id in ["magischer_schild", "kampfschrei"]:
		var data := load("res://data/auras/%s.tres" % aura_id) as AuraData
		if data != null:
			player.get_combat().apply_aura(data, player)
	if target != null:
		for aura_id in ["magische_fessel", "erfrierung", "geschwaecht"]:
			var data := load("res://data/auras/%s.tres" % aura_id) as AuraData
			if data != null and target.get_combat() != null:
				target.get_combat().apply_aura(data, player)
	await _wait(0.5)
	# Zauber mit Zauberzeit wirken, damit die Zauberleiste zu sehen ist.
	var abilities := player.get_abilities()
	for ability in abilities.get_learned_abilities():
		if ability.get_cast_time() > 0.5:
			abilities.use_ability(ability)
			break
	await _wait(0.6)
	await _shot("hud_ziel")
	await _wait(3.0)
	hud.open_window(&"bags")
	await _wait(0.5)
	await _shot("inventar")
	# Tooltip eines Gegenstands wie beim Überfahren mit der Maus.
	var tip := PanelContainer.new()
	tip.theme_type_variation = &"TooltipPanel"
	tip.add_child(ItemTooltip.create(&"leuchtkristall", 7))
	hud.add_child(tip)
	tip.position = Vector2(get_viewport().get_visible_rect().size.x - 760.0, 420.0)
	await _wait(0.3)
	await _shot("tooltip")
	tip.queue_free()
	hud.close_window(&"bags")
	hud.open_window(&"character")
	await _wait(0.5)
	await _shot("charakterfenster")
	hud.open_window(&"spellbook")
	await _wait(0.5)
	await _shot("zauberbuch")
	hud.close_window(&"character")
	hud.close_window(&"spellbook")
	hud.open_window(&"talents")
	await _wait(0.5)
	await _shot("talente")
	hud.close_window(&"talents")
	hud.open_window(&"map")
	await _wait(1.0)
	await _shot("karte")
	hud.close_window(&"map")
	# Esc schließt erst Ziel bzw. Fenster, dann öffnet es das Spielmenü.
	var game_menu: Control = hud.get_node(^"%GameMenu")
	for i in 4:
		if game_menu.visible:
			break
		hud.handle_cancel()
		await _wait(0.2)
	await _wait(0.5)
	await _shot("spielmenue")
	get_tree().quit()


## Wartet auf die Spielwelt mit eigener Figur (null, wenn sie nicht kommt).
func _await_world() -> Node:
	for i in 120:
		await _wait(0.25)
		var world := get_tree().current_scene
		if world != null and world.has_method(&"get_local_player") and world.get_local_player() != null:
			return world
	return null


## Zauber-Icons einer Klasse (Magier bzw. Krieger über --class): Stufe 30,
## alle Fähigkeiten auf der Leiste, dann Talentfenster, Zauberbuch und
## Aktionsleiste ohne und mit jeder Spezialisierung, zuletzt die Auren.
func _run_icon_tour() -> void:
	var world := await _await_world()
	if world == null or not world.has_method(&"get_hud"):
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	await _wait(2.0)
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	var class_id := String(player.get_talents().get_class_data().id)
	player.get_experience().request_dev("set_level", 30)
	await _wait(1.0)
	player.get_talents().request_dev("unlock", "")
	await _wait(0.5)
	hud.get_level_up_banner().visible = false
	await _icon_shots(hud, "%s_basis" % class_id)
	for spec in player.get_talents().get_specializations():
		if spec.transformations.is_empty():
			continue
		player.get_talents().request_clear_spec()
		await _wait(0.3)
		player.get_talents().request_choose_spec(spec.id)
		await _wait(0.8)
		await _icon_shots(hud, String(spec.id))
	# Auren der Klasse an sich selbst (wie die Testauren im Entwickler-Panel).
	var count := 0
	for file in ResourceLoader.list_directory("res://data/auras/"):
		var data := load("res://data/auras/" + file) as AuraData
		if data == null or data.icon == null or data.hidden:
			continue
		if not data.icon.resource_path.contains("/abilities/%s/" % class_id):
			continue
		player.get_combat().apply_aura(data, player)
		count += 1
	print("UiScreenshots: %d Auren mit Icon angewendet" % count)
	await _wait(0.5)
	await _shot("icons_%s_hud_auren" % class_id)
	get_tree().quit()


func _icon_shots(hud: Hud, label: String) -> void:
	await _shot("icons_%s_aktionsleiste" % label)
	hud.open_window(&"spellbook")
	var books := hud.find_children("*", "SpellbookPanel", true, false)
	if not books.is_empty():
		(books[0] as SpellbookPanel).show_tab(1)  # Reiter der Klasse
	await _wait(0.5)
	await _shot("icons_%s_zauberbuch" % label)
	hud.close_window(&"spellbook")
	hud.open_window(&"talents")
	await _wait(0.5)
	await _shot("icons_%s_talente" % label)
	hud.close_window(&"talents")
	await _wait(0.2)


## Ausrüstung (#29), gedacht für den Krieger (--class warrior): Stufe 15,
## Satz der Stufe 15 mit Schmuck, Siegel und Talismanen anlegen (wie mit
## Rechtsklick, der Host prüft), dann Bilder vom Charakterfenster, vom
## Tooltip mit Vergleich, vom roten Schleier, vom Aufleuchten beim Ziehen und
## von der Meldung beim verbotenen Anlegen.
func _run_equipment_tour() -> void:
	var world := await _await_world()
	if world == null or not world.has_method(&"get_hud"):
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	await _wait(2.0)
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	var inventory: Inventory = world.get_local_inventory()
	var equipment := player.get_equipment()
	player.get_experience().request_dev("set_level", 15)
	await _wait(1.0)
	hud.get_level_up_banner().visible = false
	for bag_slot in range(1, Inventory.BAG_SLOT_COUNT + 1):
		inventory.add_item(&"tasche_gross")
		var at := inventory.find_item(&"tasche_gross")
		inventory.equip_bag(at.x, at.y, bag_slot)
	var worn: Array[StringName] = [&"eisen_helm", &"stahl_schulter", &"stahl_brust", &"stahl_guertel", &"stahl_beine",
			&"stahl_schuhe", &"stahl_handschuhe", &"stahl_armschienen", &"umhang_faehrte", &"kette_perlen",
			&"ring_wachsamkeit", &"ring_kupfer", &"schwert_kriegs", &"schild_eisen", &"siegel_glut",
			&"talisman_wolfszahn", &"talisman_banditenmuenze", &"talisman_eberhauer"]
	for id in worn:
		inventory.add_item(id)
		var at := inventory.find_item(id)
		equipment.request_equip_from_bag(at.x, at.y)
		await _wait(0.05)
	for id: StringName in [&"stahl_helm", &"zweihandaxt_eisen", &"stab_runen", &"zauberstab_glut", &"klinge_veteran",
			&"bogen_jagd", &"wildleder_helm", &"leinen_brust", &"ring_kupfer", &"schild_holz"]:
		inventory.add_item(id)
	await _wait(0.5)
	hud.open_window(&"character")
	await _wait(0.6)
	await _shot("ausruestung_charakterfenster")
	hud.open_window(&"bags")
	await _wait(0.6)
	await _shot("ausruestung_schleier")
	# Tooltip mit Vergleich wie beim Überfahren (Inhalt aus dem echten Platz).
	var panel := hud.find_children("*", "InventoryPanel", true, false)[0] as InventoryPanel
	var at := inventory.find_item(&"stahl_helm")
	var slot := panel.get_item_slot(at.x, at.y)
	var tip := await _show_tooltip(hud, slot._make_custom_tooltip("") as Control, slot)
	await _wait(0.4)
	await _shot("ausruestung_tooltip_vergleich")
	tip.queue_free()
	at = inventory.find_item(&"klinge_veteran")
	slot = panel.get_item_slot(at.x, at.y)
	tip = await _show_tooltip(hud, slot._make_custom_tooltip("") as Control, slot)
	await _wait(0.4)
	await _shot("ausruestung_tooltip_nicht_nutzbar")
	tip.queue_free()
	# Aufleuchten passender Plätze beim Ziehen (wie NOTIFICATION_DRAG_BEGIN).
	at = inventory.find_item(&"ring_kupfer")
	var drag := ItemDragData.from_slot(inventory, at.x, at.y)
	var character := hud.find_children("*", "CharacterPanel", true, false)[0] as CharacterPanel
	for place in EquipmentRules.all_places():
		var eq_slot := character.get_equipment_slot(place)
		if eq_slot != null:
			eq_slot._update_highlight(drag)
	await _wait(0.3)
	await _shot("ausruestung_ziehen_ringe")
	for place in EquipmentRules.all_places():
		var eq_slot := character.get_equipment_slot(place)
		if eq_slot != null:
			eq_slot._update_highlight(null)
	# Verbotenes Anlegen: Runenstab (nur Magier) per Rechtsklick.
	at = inventory.find_item(&"stab_runen")
	equipment.request_equip_from_bag(at.x, at.y)
	await _wait(0.3)
	await _shot("ausruestung_fehlermeldung")
	get_tree().quit()


func _show_tooltip(hud: Hud, content: Control, near: Control) -> PanelContainer:
	var tip := PanelContainer.new()
	tip.theme_type_variation = &"TooltipPanel"
	tip.add_child(content)
	hud.add_child(tip)
	await get_tree().process_frame
	var rect := near.get_global_rect()
	var size := tip.get_combined_minimum_size()
	var view := get_viewport().get_visible_rect().size
	tip.position = Vector2(clampf(rect.position.x - size.x - 12.0, 8.0, view.x - size.x - 8.0),
			clampf(rect.position.y - size.y * 0.5, 8.0, view.y - size.y - 8.0))
	return tip


## Zwei-Instanzen-Probe (#29) als Client: Jeder Schritt ist ein Wunsch an den
## Host; danach steht der vom Host übertragene Stand im Log.
func _run_equipment_client_tour() -> void:
	var world := await _await_world()
	if world == null or not world.has_method(&"get_hud"):
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	await _wait(2.0)
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	var inventory: Inventory = world.get_local_inventory()
	var equipment := player.get_equipment()
	var errors: PackedStringArray = []
	equipment.request_failed.connect(func(reason: String) -> void: errors.append(reason))
	_probe("Start", world, player)
	for id: StringName in [&"eisen_helm", &"eisen_brust", &"schwert_eisen", &"schild_holz", &"zweihandschwert_eisen",
			&"stab_runen", &"talisman_wolfszahn"]:
		inventory.add_item(id)
	for id: StringName in [&"eisen_helm", &"eisen_brust", &"schwert_eisen", &"schild_holz", &"talisman_wolfszahn"]:
		var at := inventory.find_item(id)
		equipment.request_equip_from_bag(at.x, at.y)
		await _wait(0.4)
	_probe("Nach Anlegen", world, player)
	var at := inventory.find_item(&"zweihandschwert_eisen")
	equipment.request_equip_from_bag(at.x, at.y)
	await _wait(0.6)
	_probe("Nach Zweihand", world, player)
	at = inventory.find_item(&"stab_runen")
	equipment.request_equip_from_bag(at.x, at.y)
	await _wait(0.6)
	print("Probe: Meldungen: %s" % ", ".join(errors))
	hud.open_window(&"character")
	hud.open_window(&"bags")
	await _wait(0.6)
	await _shot("ausruestung_client")
	equipment.request_unequip(&"talisman_1")
	await _wait(0.6)
	_probe("Nach Ablegen Talisman", world, player)
	# Etwas warten, damit eine zweite Probe-Instanz diese Figur sieht.
	await _wait(8.0)
	_probe("Ende", world, player)
	get_tree().quit()


func _probe(label: String, world: Node, player: PlayerCharacter) -> void:
	var inventory: Inventory = world.get_local_inventory()
	var bag: PackedStringArray = []
	for container in inventory.get_container_count():
		for index in inventory.get_container_size(container):
			var slot := inventory.get_slot(container, index)
			if not slot.is_empty():
				bag.append(String(slot["id"]))
	var auras: PackedStringArray = []
	for inst in player.get_combat().get_auras():
		auras.append(String(inst.data.id))
	print("Probe: %s – eigene Ausrüstung %s, Tasche %s, Rüstung %d, Waffen-Zustände %s, Auren %s" % [label,
			player.get_equipment().equipment_state, bag, int(player.get_stats().get_value(&"armor")),
			_flags_text(player.get_stats()), auras])
	for other: PlayerCharacter in world.get_all_players():
		if other != player:
			print("Probe: %s – Figur %s sieht Ausrüstung %s" % [label, other.display_name,
					other.get_equipment().equipment_state])


func _flags_text(stats: CharacterStats) -> String:
	var parts: PackedStringArray = []
	for entry: Array in [[StatBlock.FLAG_MELEE_WEAPON, "Nahkampfwaffe"], [StatBlock.FLAG_SHIELD, "Schild"],
			[StatBlock.FLAG_OFFHAND_WEAPON, "Nebenhandwaffe"], [StatBlock.FLAG_RANGED_WEAPON, "Fernkampfwaffe"]]:
		if stats.has_flag(entry[0]):
			parts.append(entry[1])
	return ", ".join(parts) if not parts.is_empty() else "keine"


# --- Gegner (#36) --------------------------------------------------------------

## Wartet, bis der Host die Spawnbereiche gefüllt hat (NavMesh gebacken).
func _await_enemies() -> EnemySpawnManager:
	for i in 160:
		var manager := EnemySpawnManager.get_instance(get_tree())
		if manager != null and not manager.get_enemies().is_empty():
			return manager
		await _wait(0.25)
	return EnemySpawnManager.get_instance(get_tree())


func _training_zone() -> Node3D:
	for node in get_tree().get_nodes_in_group(WorldZone.GROUP):
		var zone := node as WorldZone
		if zone != null and zone.data != null and zone.data.id == &"trainingsgelaende":
			return zone
	return null


func _spawn_area(area_name: String) -> EnemySpawnArea:
	for node in get_tree().get_nodes_in_group(EnemySpawnArea.GROUP):
		if node.name == area_name:
			return node as EnemySpawnArea
	return null


## Erster lebender Gegner des Typs (oder null).
func _enemy_of(manager: EnemySpawnManager, enemy_id: StringName) -> Enemy:
	for enemy in manager.get_enemies():
		if enemy.enemy_id == enemy_id and not enemy.is_dead():
			return enemy
	return null


## Eigene Figur an eine Stelle im Testgelände (lokal), Blick nach Osten (+X).
func _place_in_training(world: Node, local: Vector3) -> void:
	var zone := _training_zone()
	var origin := (zone.global_position if zone != null else Vector3.ZERO) + local
	world.teleport_local_player(Transform3D(Basis(Vector3.UP, -PI / 2.0), origin + Vector3.UP * 0.3))


func _run_enemy_tour() -> void:
	var world := await _await_world()
	if world == null or not world.has_method(&"get_hud"):
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var manager := await _await_enemies()
	if manager == null or manager.get_enemies().is_empty():
		push_error("UiScreenshots: keine Gegner erschienen")
		get_tree().quit(1)
		return
	var player: PlayerCharacter = world.get_local_player()
	var targeting := player.get_targeting()
	var zone := _training_zone()
	# Grauschnauze für das Bild sicher dabei, über den Weg des Entwickler-Panels
	# („am Mauszeiger“: Typ und Stufe wählen, Wunsch an den Host).
	var dev := world.get_node_or_null(^"EnemyDev") as EnemyDevSection
	if dev != null and _enemy_of(manager, &"grauschnauze") == null:
		var before := manager.get_enemies().size()
		dev._type_index = dev._ids.find(&"grauschnauze")
		dev._level = 6
		dev.request_spawn_at(Transform3D(Basis(Vector3.UP, PI / 2.0), zone.global_position + Vector3(44, 0, -13)))
		await _wait(0.2)
		print("UiScreenshots: Entwickler-Panel hat Grauschnauze erzeugt: %s (%d → %d Gegner)" % [
				_enemy_of(manager, &"grauschnauze") != null, before, manager.get_enemies().size()])
	_place_in_training(world, Vector3(37, 0, 0))
	# Namensplaketten der Gegner zeigen (nur für die Bilder, nicht gespeichert).
	for node in world.get_hud().find_children("*", "NameplateLayer", true, false):
		(node as NameplateLayer).show_enemies = true
	var cameras := player.find_children("*", "PlayerCamera", true, false)
	var camera := cameras[0] as PlayerCamera if not cameras.is_empty() else null
	if camera != null:
		camera.zoom(1.0)
		camera.add_pitch(deg_to_rad(-8.0))
	await _wait(2.5)
	var lines: PackedStringArray = []
	for enemy in manager.get_enemies():
		lines.append("%s (%s, Stufe %d, %s)" % [enemy.get_unit_name(), enemy.enemy_id, enemy.level,
				enemy.get_rank_id()])
	print("UiScreenshots: Gegner: %s" % ", ".join(lines))
	await _shot("gegner_trainingsgelaende")
	for entry: Array in [[&"grizzly_alt", "gegner_zielrahmen_elite"], [&"grauschnauze", "gegner_zielrahmen_selten"],
			[&"banditenhauptmann", "gegner_zielrahmen_boss"], [&"banditenhexer", "gegner_zielrahmen_normal"]]:
		var enemy := _enemy_of(manager, entry[0])
		if enemy == null:
			continue
		targeting.select(enemy)
		await _wait(0.6)
		await _shot(entry[1])
	# Tod: Bandit durch die eigene Figur (Erfahrung), Leiche kippt.
	var bandit := _enemy_of(manager, &"bandit")
	if bandit != null:
		targeting.select(bandit)
		await _wait(0.3)
		Combat.deal_damage(player, bandit, bandit.get_stats().health + 1.0, &"physisch")
		await _wait(0.8)
		await _shot("gegner_leiche")
	targeting.clear()
	# Spawnbereiche mit Respawnzeiten und Entwickler-Panel (ohne Plaketten,
	# damit die Beschriftungen lesbar sind).
	for node in world.get_hud().find_children("*", "NameplateLayer", true, false):
		(node as NameplateLayer).show_enemies = false
	manager.set_debug_visible(true)
	await _wait(1.0)
	await _shot("gegner_spawnbereiche")
	var panel := DevPanel.find_in(get_tree())
	if panel != null:
		panel.get_node(^"%Panel").visible = true
		await _wait(0.3)
		var scroll := panel.get_node(^"%Panel/Rows/Scroll") as ScrollContainer
		for child in panel.find_children("*", "Label", true, false):
			var label := child as Label
			if label.text == "Gegner" and label.theme_type_variation == &"Subtitle":
				scroll.scroll_vertical = int(label.position.y)
				break
		await _wait(0.6)
		await _shot("gegner_entwickler_panel")
	get_tree().quit()


## Stand der Gegner im Log (beide Instanzen gleich formatiert).
func _log_enemy_state(label: String) -> void:
	var manager := EnemySpawnManager.get_instance(get_tree())
	if manager == null:
		return
	var alive: PackedStringArray = []
	var dead: PackedStringArray = []
	for enemy in manager.get_enemies():
		var text := "%s/%s/St%d" % [enemy.name, enemy.enemy_id, enemy.level]
		if enemy.is_dead():
			dead.append(text)
		else:
			alive.append(text)
	alive.sort()
	dead.sort()
	print("Probe: %s – %d lebend, Leichen %s" % [label, alive.size(), dead])
	print("Probe: %s – lebend %s" % [label, alive])


## Host der Zwei-Instanzen-Probe: wartet auf den Client, schaltet schnellen
## Respawn ein, tötet einen Jungen Wolf und einen Banditen und gibt alle zwei
## Sekunden den Stand des Wolf-Platzes aus.
func _run_enemy_probe_host() -> void:
	var world := await _await_world()
	var manager := await _await_enemies()
	if world == null or manager == null:
		push_error("UiScreenshots: Spielwelt oder Gegner fehlen")
		get_tree().quit(1)
		return
	for i in 240:
		if world.get_all_players().size() >= 2:
			break
		await _wait(0.5)
	print("Probe: Client ist da")
	await _wait(3.0)
	manager.request_dev("fast", true)
	var wolves := _spawn_area("Woelfe")
	var slot: EnemySpawnManager.Slot = null
	for s in manager.get_slots():
		if s.area == wolves and s.get_enemy() != null and s.get_enemy().enemy_id == &"wolf_jung":
			slot = s
			break
	var wolf := slot.get_enemy()
	print("Probe: Host tötet %s (%s)" % [wolf.name, wolf.get_unit_name()])
	Combat.deal_damage(world.get_local_player(), wolf, wolf.get_stats().health + 1.0, &"physisch")
	var bandit := _enemy_of(manager, &"bandit")
	if bandit != null:
		print("Probe: Host tötet %s (Bandit)" % bandit.name)
		Combat.deal_damage(null, bandit, bandit.get_stats().health + 1.0, &"physisch")
	_log_enemy_state("Host nach dem Töten")
	manager.set_debug_visible(true)
	var start := Time.get_ticks_msec() / 1000.0
	var shot_taken := false
	while Time.get_ticks_msec() / 1000.0 - start < PROBE_DURATION:
		await _wait(2.0)
		var t := Time.get_ticks_msec() / 1000.0 - start
		var enemy := slot.get_enemy()
		print("Probe: Host t=%d s – Wolf-Platz: %s, verschoben ×%d, Leiche %s noch da: %s" % [t,
				("%s lebt" % enemy.name) if enemy != null else "leer", slot.delays, wolf.name if is_instance_valid(wolf) else "?",
				"ja" if is_instance_valid(wolf) and not wolf.is_queued_for_deletion() else "nein"])
		if not shot_taken and slot.delays >= 2:
			# Mehr als 15 m vom Bereich entfernt, damit nur der Client verschiebt.
			_place_in_training(world, Vector3(30, 0, -17))
			await _wait(1.0)
			await _shot("gegner_probe_host_verschoben")
			shot_taken = true
	_log_enemy_state("Host Ende")
	get_tree().quit()


## Client der Zwei-Instanzen-Probe: steht bei den Wölfen (verschiebt den
## Respawn), geht dann 40 m weg und gibt alle zwei Sekunden aus, was er sieht.
func _run_enemy_probe_client() -> void:
	var world := await _await_world()
	if world == null:
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var wolves := _spawn_area("Woelfe")
	var zone := _training_zone()
	_place_in_training(world, wolves.position if wolves != null else Vector3(56, 0, -17))
	await _wait(2.0)
	_log_enemy_state("Client Start")
	var start := Time.get_ticks_msec() / 1000.0
	var moved := false
	var corpse_shot := false
	while Time.get_ticks_msec() / 1000.0 - start < PROBE_DURATION:
		await _wait(2.0)
		var t := Time.get_ticks_msec() / 1000.0 - start
		if not moved and t >= PROBE_STAY_NEAR:
			_place_in_training(world, Vector3(10, 0, 20))
			moved = true
			print("Probe: Client geht weg (t=%d s)" % t)
		_log_enemy_state("Client t=%d s" % t)
		var manager := EnemySpawnManager.get_instance(get_tree())
		if not corpse_shot and manager != null:
			for enemy in manager.get_enemies():
				if enemy.is_dead():
					await _shot("gegner_probe_client_leiche")
					corpse_shot = true
					break
	print("Probe: Client Zone %s" % (zone.name if zone != null else "?"))
	get_tree().quit()


# --- Zaubereffekte (#77) -------------------------------------------------------

## Übungspuppen (Schaden) im Trainingsgelände, nach x sortiert.
func _vfx_dummies() -> Array[TrainingDummy]:
	var result: Array[TrainingDummy] = []
	for node in get_tree().get_nodes_in_group(Unit.GROUP):
		var dummy := node as TrainingDummy
		if dummy != null and dummy.get_kind() == TrainingDummy.Kind.DAMAGE \
				and String(dummy.dummy_id).begins_with("schadenspuppe"):
			result.append(dummy)
	result.sort_custom(func(a: TrainingDummy, b: TrainingDummy) -> bool:
		return a.global_position.x < b.global_position.x)
	return result


## Eigene Figur dist Meter vor die Puppe stellen (Blick auf die Puppe), Ziel wählen.
func _vfx_face(world: Node, player: PlayerCharacter, target: Unit, dist: float, approach := Vector3.LEFT) -> void:
	var pos := target.global_position + approach.normalized() * dist
	var look := target.global_position - pos
	look.y = 0.0
	world.teleport_local_player(Transform3D(Basis.looking_at(look.normalized(), Vector3.UP), pos + Vector3.UP * 0.3))
	player.get_targeting().select(target)
	await _wait(0.4)


var _vfx_cam: Camera3D = null


## Eigene Kamera für die Bilder (die Spielerkamera ruht so lange).
func _vfx_look(from: Vector3, at: Vector3) -> void:
	if _vfx_cam == null or not is_instance_valid(_vfx_cam):
		_vfx_cam = Camera3D.new()
		_vfx_cam.name = "VfxShotCamera"
		_vfx_cam.fov = 55.0
		get_tree().current_scene.add_child(_vfx_cam)
		for node in get_tree().current_scene.find_children("*", "PlayerCamera", true, false):
			node.process_mode = Node.PROCESS_MODE_DISABLED
	_vfx_cam.global_position = from
	_vfx_cam.look_at(at, Vector3.UP)
	_vfx_cam.current = true


## Seitlicher Blick auf Wirker a und Ziel b (b = null: vor a).
func _vfx_side(a: Unit, b: Unit, extra := 1.0, height := 2.0, side := 1.0) -> void:
	var pa := a.global_position
	var pb := b.global_position if b != null else pa + a.get_facing() * 3.0
	var axis := pb - pa
	axis.y = 0.0
	var dist := axis.length()
	var dir := axis.normalized() if dist > 0.1 else Vector3.FORWARD
	var mid := (pa + pb) * 0.5 + Vector3.UP * 1.0
	var perp := dir.cross(Vector3.UP) * side
	var back := maxf(4.5, dist * 0.7) * extra
	_vfx_look(mid + perp * back + Vector3.UP * height, mid)


## Blick schräg von vorn auf die Hände des Wirkers (Richtung Ziel).
func _vfx_caster_view(player: Unit, target: Unit) -> void:
	var dir := target.global_position - player.global_position
	dir.y = 0.0
	dir = dir.normalized()
	var perp := dir.cross(Vector3.UP)
	var at := player.global_position + dir * 0.5 + Vector3.UP * player.get_body_height() * 0.6
	_vfx_look(at + dir * 1.6 + perp * 2.4 + Vector3.UP * 0.6, at)


## Blick auf das Ziel von der Seite des Wirkers (Einschlag).
func _vfx_target_view(player: Unit, target: Unit, distance := 4.2, height := 1.2) -> void:
	var dir := target.global_position - player.global_position
	dir.y = 0.0
	dir = dir.normalized()
	var perp := dir.cross(Vector3.UP)
	var at := target.global_position + Vector3.UP * target.get_body_height() * 0.6
	_vfx_look(at - dir * distance * 0.55 + perp * distance * 0.85 + Vector3.UP * height, at)


## Nahaufnahme einer Einheit.
func _vfx_close(unit: Unit, distance := 3.4) -> void:
	var at := unit.global_position + Vector3.UP * unit.get_body_height() * 0.6
	_vfx_look(at + Vector3(0.35, 0.25, 1.0).normalized() * distance, at)


## Spezialisierung wechseln geht nur außerhalb des Kampfes: so lange warten.
func _vfx_leave_combat(player: PlayerCharacter) -> void:
	# Automatischen Angriff beenden (Nahkampffähigkeiten starten ihn), sonst
	# bleibt die Figur im Kampf.
	player.auto_attacking = false
	player.get_targeting().clear()
	var start := Time.get_ticks_msec()
	while player.get_talents().is_in_combat() and Time.get_ticks_msec() - start < 30000:
		await _wait(0.25)


## Mana/Wut auffüllen und Abklingzeiten zurücksetzen (wie das Entwickler-Panel).
func _vfx_refill(player: PlayerCharacter) -> void:
	var stats := player.get_stats()
	stats.refill()
	stats.gain_resource(&"rage", 100.0)
	player.get_caster_node().host_reset_cooldowns()


func _vfx_cast(player: PlayerCharacter, ability_id: StringName, target: Unit) -> AbilityData:
	_vfx_refill(player)
	var base := GameData.get_ability(ability_id)
	if base == null:
		push_warning("UiScreenshots: Fähigkeit %s fehlt" % ability_id)
		return null
	var ability := base.get_replacement_for(player)
	var caster := player.get_caster_node()
	var errors: Array = []
	var on_fail := func(code: int, param: String, _a: AbilityData) -> void: errors.append([code, param])
	caster.failed.connect(on_fail)
	caster.request_use(base, target)
	caster.failed.disconnect(on_fail)
	print("UiScreenshots: wirke %s (%s)%s" % [ability.display_name, ability.id,
			(" – Fehler %s" % [errors]) if not errors.is_empty() else ""])
	return ability


func _vfx_projectiles() -> Array[Projectile]:
	var result: Array[Projectile] = []
	var container := GroundArea.find_container(get_tree())
	if container != null:
		for child in container.get_children():
			if child is Projectile and not child.is_queued_for_deletion():
				result.append(child)
	return result


## Wartet bis zum Ende der Zauberzeit (höchstens limit Sekunden).
func _vfx_wait_cast(player: PlayerCharacter, limit := 4.0) -> void:
	var caster := player.get_caster_node()
	var start := Time.get_ticks_msec()
	while caster.is_casting() and Time.get_ticks_msec() - start < limit * 1000.0:
		await get_tree().process_frame


func _vfx_choose_spec(player: PlayerCharacter, spec_id: StringName) -> void:
	await _vfx_leave_combat(player)
	var talents := player.get_talents()
	var log_fail := func(reason: String) -> void: print("UiScreenshots: Spezialisierung abgelehnt: %s" % reason)
	talents.request_failed.connect(log_fail)
	talents.request_clear_spec()
	await _wait(0.3)
	if spec_id != &"":
		talents.request_choose_spec(spec_id)
		await _wait(0.6)
	talents.request_failed.disconnect(log_fail)


func _run_vfx_tour() -> void:
	var world := await _await_world()
	if world == null or not world.has_method(&"get_hud"):
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	await _wait(2.0)
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	var class_id := String(player.get_talents().get_class_data().id)
	var reduced_before := GameSettings.is_effects_reduced()
	GameSettings.set_effects_reduced(false)
	player.get_experience().request_dev("set_level", 30)
	await _wait(1.0)
	player.get_talents().request_dev("unlock", "")
	await _wait(0.5)
	hud.get_level_up_banner().visible = false
	hud.visible = false
	var dummies := _vfx_dummies()
	var names: PackedStringArray = []
	for dummy in dummies:
		names.append("%s@%s" % [dummy.dummy_id, dummy.global_position.round()])
	print("UiScreenshots: %d Übungspuppen: %s" % [dummies.size(), ", ".join(names)])
	if dummies.is_empty():
		push_error("UiScreenshots: keine Übungspuppen")
		GameSettings.set_effects_reduced(reduced_before)
		get_tree().quit(1)
		return
	if class_id == "mage":
		await _vfx_mage(world, player, dummies)
	else:
		await _vfx_warrior(world, player, dummies)
	print("UiScreenshots: höchstens %d Partikel gleichzeitig" % _vfx_peak)
	GameSettings.set_effects_reduced(reduced_before)
	get_tree().quit()


var _vfx_peak := 0


func _process(_delta: float) -> void:
	if _vfx_tour:
		_vfx_peak = maxi(_vfx_peak, Vfx.get_active_particles())


## Projektil bis kurz vor dem Ziel verfolgen (Flug) und den Einschlag fotografieren.
func _vfx_projectile_shots(player: Unit, target: Unit, flight_name: String, impact_name: String) -> void:
	var flight_shot := false
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 5000:
		await get_tree().process_frame
		var projectiles := _vfx_projectiles()
		if not projectiles.is_empty() and not flight_shot:
			if projectiles[0].global_position.distance_to(target.global_position) < 7.5:
				await _shot(flight_name)
				flight_shot = true
				if impact_name != "":
					_vfx_target_view(player, target)
		elif projectiles.is_empty() and flight_shot:
			if impact_name != "":
				await _wait(0.06)
				print("UiScreenshots: %d Effekte in der Welt, %d Partikel" % [
						Vfx.get_world_container().get_child_count(), Vfx.get_active_particles()])
				await _shot(impact_name)
			return


func _vfx_mage(world: Node, player: PlayerCharacter, dummies: Array[TrainingDummy]) -> void:
	var target: Unit = dummies[0]
	var schools := [[&"", "arkan"], [&"mage_feuer", "feuer"], [&"mage_frost", "frost"], [&"mage_blitz", "blitz"]]
	for entry: Array in schools:
		var label: String = entry[1]
		await _vfx_choose_spec(player, entry[0])
		var spec_name := player.get_talents().get_spec().display_name if player.get_talents().get_spec() != null else "–"
		print("UiScreenshots: Spezialisierung %s" % spec_name)
		# Geschoss: Wirken an den Händen, Flug, Einschlag.
		await _vfx_face(world, player, target, 14.0)
		_vfx_caster_view(player, target)
		await _wait(0.4)
		_vfx_cast(player, &"magisches_geschoss", target)
		await _wait(0.65)
		await _shot("vfx_%s_wirken" % label)
		_vfx_side(player, target, 0.75, 1.2)
		await _vfx_wait_cast(player)
		await _vfx_projectile_shots(player, target, "vfx_%s_flug" % label, "vfx_%s_einschlag" % label)
		# Einschlag-Zauber (Zauberzeit, großer Treffer am Ziel).
		await _wait(0.8)
		_vfx_target_view(player, target, 7.0, 2.5)
		var big := _vfx_cast(player, &"magischer_einschlag", target)
		await _vfx_wait_cast(player)
		await _wait(0.36 if big != null and big.id == &"meteor" else 0.12)
		await _shot("vfx_%s_einschlagzauber" % label)
		# Fläche: Nova neben der Puppe.
		await _wait(1.0)
		await _vfx_face(world, player, target, 3.0)
		_vfx_side(player, target, 1.5, 5.0)
		await _wait(0.4)
		_vfx_cast(player, &"magische_nova", null)
		await _wait(0.22)
		await _shot("vfx_%s_flaeche" % label)
		await _wait(1.2)
	# Fessel und Schild (Frost), Schritt (Feuer).
	await _vfx_choose_spec(player, &"mage_frost")
	await _vfx_face(world, player, target, 12.0)
	_vfx_side(player, target, 1.0, 1.5)
	await _wait(0.3)
	_vfx_cast(player, &"magische_fessel", target)
	await _vfx_wait_cast(player)
	await _wait(0.15)
	await _shot("vfx_frost_fessel")
	await _wait(1.0)
	_vfx_close(player, 4.0)
	_vfx_cast(player, &"magischer_schild", null)
	await _wait(0.8)
	await _shot("vfx_frost_schild")
	await _vfx_choose_spec(player, &"mage_feuer")
	await _vfx_face(world, player, target, 18.0, Vector3.RIGHT)
	_vfx_side(player, target, 0.85, 2.5)
	await _wait(0.3)
	_vfx_cast(player, &"magischer_schritt", null)
	await _wait(0.32)
	await _shot("vfx_feuer_schritt")
	await _wait(1.0)
	await _vfx_states_mage(world, player, dummies)
	await _vfx_reduced(world, player, target)


## Zustände am Ziel (wie die Testauren im Entwickler-Panel, vom Host angewendet).
func _vfx_states_mage(world: Node, player: PlayerCharacter, dummies: Array[TrainingDummy]) -> void:
	var states := [["brand", 5], ["kaelte", 1], ["ladung", 5], ["magische_fessel", 1]]
	for i in states.size():
		var dummy: Unit = dummies[mini(i, dummies.size() - 1)]
		var data := load("res://data/auras/%s.tres" % states[i][0]) as AuraData
		if data != null:
			dummy.get_combat().apply_aura(data, player, null, int(states[i][1]))
	var first: Unit = dummies[0]
	var last: Unit = dummies[mini(states.size() - 1, dummies.size() - 1)]
	var middle := (first.global_position + last.global_position) * 0.5
	var spread := first.global_position.distance_to(last.global_position)
	var approach := Vector3.BACK if absf(last.global_position.x - first.global_position.x) > 1.0 else Vector3.LEFT
	world.teleport_local_player(Transform3D(Basis.looking_at(-approach, Vector3.UP),
			middle + approach * 30.0 + Vector3.UP * 0.3))
	player.get_targeting().clear()
	_vfx_look(middle + approach * maxf(6.0, spread * 0.75) + Vector3.UP * 2.2, middle + Vector3.UP * 0.9)
	await _wait(1.5)
	for dummy in dummies:
		var watcher := dummy.get_node_or_null(^"UnitVfx") as UnitVfx
		var auras: PackedStringArray = []
		for inst in dummy.get_combat().get_auras():
			auras.append("%s×%d" % [inst.data.id, inst.stacks])
		print("UiScreenshots: %s Auren %s, Effekte %s" % [dummy.dummy_id, auras,
				watcher.get_aura_effect_keys() if watcher != null else "ohne UnitVfx"])
	await _shot("vfx_zustaende_magier")
	for entry: Array in [[0, "brand"], [1, "verlangsamung"], [2, "ladung"], [3, "fessel"]]:
		await _vfx_face(world, player, dummies[mini(entry[0], dummies.size() - 1)], 6.0, Vector3.BACK)
		player.get_targeting().clear()
		_vfx_close(dummies[mini(entry[0], dummies.size() - 1)])
		await _wait(1.0)
		await _shot("vfx_zustand_%s_nah" % entry[1])


## Vergleich „Effekte reduzieren“: dieselben Zauber normal und reduziert.
func _vfx_reduced(world: Node, player: PlayerCharacter, target: Unit) -> void:
	await _vfx_choose_spec(player, &"mage_feuer")
	for reduced: bool in [false, true]:
		GameSettings.set_effects_reduced(reduced)
		var suffix := "reduziert" if reduced else "normal"
		await _vfx_face(world, player, target, 3.0)
		_vfx_side(player, target, 1.5, 5.0)
		await _wait(0.6)
		_vfx_cast(player, &"magische_nova", null)
		await _wait(0.22)
		await _shot("vfx_vergleich_nova_%s" % suffix)
		await _wait(1.2)
		await _vfx_face(world, player, target, 14.0)
		_vfx_side(player, target, 0.75, 1.2)
		await _wait(0.4)
		_vfx_cast(player, &"magisches_geschoss", target)
		await _vfx_wait_cast(player)
		await _vfx_projectile_shots(player, target, "vfx_vergleich_flug_%s" % suffix, "")
		await _wait(1.5)
	GameSettings.set_effects_reduced(false)


func _vfx_warrior(world: Node, player: PlayerCharacter, dummies: Array[TrainingDummy]) -> void:
	var target: Unit = dummies[0]
	# Schild und Waffe für Schildschlag (wie Rechtsklick, der Host prüft).
	var inventory: Inventory = world.get_local_inventory()
	for id: StringName in [&"schwert_kriegs", &"schild_eisen"]:
		inventory.add_item(id)
		var at := inventory.find_item(id)
		player.get_equipment().request_equip_from_bag(at.x, at.y)
		await _wait(0.1)
	var specs := [[&"", "basis", &"hieb"], [&"warrior_bollwerk", "bollwerk", &"schildschlag"],
			[&"warrior_berserker", "berserker", &"hieb"], [&"warrior_schlachtmeister", "schlachtmeister", &"hieb"]]
	for entry: Array in specs:
		var label: String = entry[1]
		await _vfx_choose_spec(player, entry[0])
		await _vfx_face(world, player, target, 2.6)
		_vfx_side(player, target, 0.75, 1.3)
		await _wait(0.5)
		_vfx_cast(player, entry[2], target)
		await _wait(0.13)
		await _shot("vfx_krieger_%s_schlag" % label)
		await _wait(1.6)
		_vfx_cast(player, &"zerschmettern", target)
		await _wait(0.17)
		await _shot("vfx_krieger_%s_zerschmettern" % label)
		await _wait(1.6)
		_vfx_side(player, target, 1.5, 5.0)
		await _wait(0.3)
		_vfx_cast(player, &"donnerknall", null)
		await _wait(0.25)
		await _shot("vfx_krieger_%s_schockwelle" % label)
		await _wait(1.0)
		await _vfx_face(world, player, target, 16.0)
		_vfx_target_view(player, target, 6.5, 1.8)
		await _wait(0.5)
		_vfx_cast(player, &"sturmangriff", target)
		await _wait(0.34)
		await _shot("vfx_krieger_%s_ansturm" % label)
		await _wait(1.5)
	await _vfx_states_warrior(world, player, dummies)


func _vfx_states_warrior(world: Node, player: PlayerCharacter, dummies: Array[TrainingDummy]) -> void:
	await _vfx_choose_spec(player, &"warrior_bollwerk")
	var target: Unit = dummies[0]
	var deep := load("res://data/auras/tiefe_wunde.tres") as AuraData
	target.get_combat().apply_aura(deep, player, null, 3)
	await _vfx_face(world, player, target, 3.5)
	player.get_targeting().clear()
	_vfx_side(player, target, 1.0, 1.2)
	for entry: Array in [["bollwerk_haltung", 1], ["rache", 1]]:
		var data := load("res://data/auras/%s.tres" % entry[0]) as AuraData
		player.get_combat().apply_aura(data, player, null, int(entry[1]))
	await _wait(1.2)
	await _shot("vfx_zustaende_bollwerk_rache_tiefe_wunde")
	player.get_combat().remove_aura(&"bollwerk_haltung")
	player.get_combat().remove_aura(&"rache")
	await _vfx_choose_spec(player, &"warrior_berserker")
	var frenzy := load("res://data/auras/raserei.tres") as AuraData
	player.get_combat().apply_aura(frenzy, player, null, 5)
	_vfx_close(player, 4.0)
	await _wait(1.2)
	await _shot("vfx_zustand_raserei")
	var bloodlust := load("res://data/auras/blutrausch.tres") as AuraData
	player.get_combat().apply_aura(bloodlust, player, null, 1)
	await _wait(1.2)
	await _shot("vfx_zustand_blutrausch")
	player.get_combat().remove_aura(&"blutrausch")
	player.get_combat().remove_aura(&"raserei")
	await _wait(1.0)
	await _shot("vfx_zustand_entfernt")


## Zwei-Instanzen-Probe (#77), Host: wartet auf den Client, stellt beide an die
## erste Übungspuppe und wirkt dort Zauber.
func _run_vfx_probe_host() -> void:
	var world := await _await_world()
	if world == null:
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	for i in 240:
		if world.get_all_players().size() >= 2:
			break
		await _wait(0.5)
	print("Probe: Client ist da")
	var player: PlayerCharacter = world.get_local_player()
	player.get_experience().request_dev("set_level", 30)
	await _wait(1.0)
	player.get_talents().request_dev("unlock", "")
	await _wait(0.5)
	var dummies := _vfx_dummies()
	var target: Unit = dummies[0]
	await _vfx_choose_spec(player, &"mage_feuer")
	await _vfx_face(world, player, target, 12.0)
	await _wait(6.0)
	for ability_id: StringName in [&"magisches_geschoss", &"magische_beruehrung", &"magisches_geschoss"]:
		_vfx_cast(player, ability_id, target)
		await _vfx_wait_cast(player)
		await _wait(2.0)
	await _vfx_face(world, player, target, 3.0)
	_vfx_cast(player, &"magische_nova", null)
	await _wait(3.0)
	print("Probe: Host fertig, Puppe hat Auren %s" % [_aura_ids(target)])
	await _wait(20.0)
	get_tree().quit()


## Zwei-Instanzen-Probe (#77), Client: steht neben der Puppe und zählt die
## Zaubereffekte, die er selbst aus den übertragenen Ereignissen baut.
func _run_vfx_probe_client() -> void:
	var world := await _await_world()
	if world == null:
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var dummies := _vfx_dummies()
	var target: Unit = dummies[0] if not dummies.is_empty() else null
	if target == null:
		get_tree().quit(1)
		return
	await _vfx_face(world, world.get_local_player(), target, 6.0, Vector3.BACK)
	var host: PlayerCharacter = null
	for other: PlayerCharacter in world.get_all_players():
		if other != world.get_local_player():
			host = other
	var seen := {"projektile_mit_effekt": 0, "treffer_und_ausbrueche": 0, "zustaende": {}}
	var counted_projectiles := {}
	var shot_flight := false
	var shot_state := false
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 40000:
		await get_tree().process_frame
		if not is_instance_valid(target) or not target.is_inside_tree():
			print("Probe: Client – Puppe nicht mehr da (Sitzung beendet)")
			break
		for projectile in _vfx_projectiles():
			if counted_projectiles.has(projectile.get_instance_id()):
				continue
			counted_projectiles[projectile.get_instance_id()] = true
			var has_vfx := projectile.find_children("*", "VfxEffect", true, false).size() > 0
			print("Probe: Client sieht Projektil %s, Effekt gebaut: %s" % [projectile.vfx_ability, has_vfx])
			if has_vfx:
				seen["projektile_mit_effekt"] += 1
			if not shot_flight and host != null:
				_vfx_side(host, target, 0.75, 1.2)
				await _wait(0.12)
				await _shot("vfx_probe_client_flug")
				shot_flight = true
		seen["treffer_und_ausbrueche"] = maxi(int(seen["treffer_und_ausbrueche"]),
				Vfx.get_world_container().get_child_count())
		var watcher := target.get_node_or_null(^"UnitVfx") as UnitVfx
		if watcher != null:
			for key: String in watcher.get_aura_effect_keys():
				(seen["zustaende"] as Dictionary)[key.get_slice("|", 0)] = true
			if not shot_state and not watcher.get_aura_effect_keys().is_empty():
				await _wait(0.5)
				_vfx_close(target, 4.0)
				await _wait(0.3)
				await _shot("vfx_probe_client_zustand")
				shot_state = true
	print("Probe: Client Ergebnis – Projektile mit Effekt %d, gleichzeitige Welt-Effekte bis %d, Zustände %s" % [
			seen["projektile_mit_effekt"], seen["treffer_und_ausbrueche"], (seen["zustaende"] as Dictionary).keys()])
	get_tree().quit()


func _aura_ids(unit: Unit) -> PackedStringArray:
	var ids: PackedStringArray = []
	for inst in unit.get_combat().get_auras():
		ids.append("%s×%d" % [inst.data.id, inst.stacks])
	return ids


# --- Gegner-KI (#37) -----------------------------------------------------------

func _zone(zone_id: StringName) -> Node3D:
	for node in get_tree().get_nodes_in_group(WorldZone.GROUP):
		var zone := node as WorldZone
		if zone != null and zone.data != null and zone.data.id == zone_id:
			return zone
	return null


## Punkt auf der Wolfswiese relativ zu AI_SPOT (Welt).
func _ai_point(offset: Vector3) -> Vector3:
	var zone := _zone(&"wolfswiese")
	return (zone.global_position if zone != null else Vector3.ZERO) + AI_SPOT + offset


## Eigene Figur an eine Stelle, Blick auf look_at.
func _ai_place(world: Node, at: Vector3, look_at: Vector3) -> void:
	var dir := look_at - at
	world.teleport_local_player(Transform3D(Basis(Vector3.UP, atan2(-dir.x, -dir.z)), at + Vector3.UP * 0.3))


## Übersichtskamera von oben schräg auf center (eigene Camera3D).
func _ai_overview(center: Vector3, height: float, back: float) -> void:
	var camera := get_tree().root.get_node_or_null(^"KiUebersicht") as Camera3D
	if camera == null:
		camera = Camera3D.new()
		camera.name = "KiUebersicht"
		camera.far = 600.0
		get_tree().root.add_child(camera)
	camera.global_position = center + Vector3(0, height, back)
	camera.look_at(center, Vector3.UP)
	# Die Spielerkamera macht sich sonst jedes Bild wieder zur aktuellen.
	for node in get_tree().get_nodes_in_group(Unit.GROUP):
		for player_camera in (node as Node).find_children("*", "PlayerCamera", true, false):
			player_camera.set_process(false)
	camera.make_current()


func _ai_player_camera(player: PlayerCharacter) -> void:
	var overview := get_tree().root.get_node_or_null(^"KiUebersicht") as Camera3D
	if overview != null:
		overview.queue_free()
	for player_camera in player.find_children("*", "PlayerCamera", true, false):
		player_camera.set_process(true)
	for node in player.find_children("*", "Camera3D", true, false):
		(node as Camera3D).make_current()


func _ai_spawn(manager: EnemySpawnManager, enemy_id: StringName, level: int, at: Vector3, group := 0) -> Enemy:
	var enemy := manager.spawn_free(enemy_id, level, Transform3D(Basis.IDENTITY, at))
	if enemy != null and enemy.get_ai() != null:
		enemy.get_ai().group_id = group
	return enemy


func _ai_log(label: String, enemies: Array) -> void:
	var parts: PackedStringArray = []
	for enemy: Enemy in enemies:
		if not is_instance_valid(enemy):
			continue
		var ai := enemy.get_ai()
		var target := enemy.get_combat().get_threat_target()
		var model := enemy.get_node_or_null(^"Model") as Node3D
		parts.append("%s %s Ziel=%s Leben=%d/%d Abstand-Heim=%.1f Weg=%d Modellversatz=%.2f" % [enemy.name,
				ai.get_state_name(), target.get_unit_name() if target != null else "–",
				int(enemy.get_stats().health), int(enemy.get_stats().max_health),
				Vector2(enemy.global_position.x - ai.home.x, enemy.global_position.z - ai.home.z).length(),
				ai.path.size(), model.position.length() if model != null else 0.0])
	print("Probe: %s – %s" % [label, " | ".join(parts)])


func _ai_wait_state(enemies: Array, state: int, limit: float) -> bool:
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < limit * 1000.0:
		for enemy: Enemy in enemies:
			if is_instance_valid(enemy) and enemy.get_ai().state == state:
				return true
		await _wait(0.1)
	return false


## Bildschirmfoto-Tour der Gegner-KI auf der Wolfswiese (freie Fläche).
func _run_ai_tour() -> void:
	var world := await _await_world()
	if world == null or not world.has_method(&"get_hud"):
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var manager := await _await_enemies()
	var player: PlayerCharacter = world.get_local_player()
	var overlay := world.find_children("*", "EnemyAiOverlay", true, false)
	if manager == null or overlay.is_empty():
		push_error("UiScreenshots: Gegner oder KI-Overlay fehlen")
		get_tree().quit(1)
		return
	var ai_overlay := overlay[0] as EnemyAiOverlay
	player.get_experience().request_dev("set_level", 3)
	await _wait(0.5)
	(world.get_hud() as Hud).get_level_up_banner().visible = false
	var center := _ai_point(Vector3.ZERO)
	_ai_place(world, _ai_point(Vector3(0, 0, 45)), center)
	await _wait(0.5)
	var pack: Array = []
	for offset: Vector3 in [Vector3(0, 0, 0), Vector3(3, 0, 2.5), Vector3(-3, 0, 2)]:
		pack.append(_ai_spawn(manager, &"wolf_jung", 3, _ai_point(offset), 4711))
	var archer := _ai_spawn(manager, &"banditenschuetze", 3, _ai_point(Vector3(45, 0, -20)))
	ai_overlay.set_overlay_visible(true)
	# 1. Ruhe: Rudel wandert, Aggro-Kreis und Leine.
	await _wait(4.0)
	_ai_log("Tour Ruhe", pack)
	_ai_overview(_ai_point(Vector3(0, 0, 10)), 42.0, 40.0)
	await _wait(0.4)
	await _shot("ki_overlay_ruhe")
	# 2. Spieler kommt in den Aggro-Radius: das Rudel greift an.
	_ai_place(world, _ai_point(Vector3(0, 0, 15)), center)
	await _ai_wait_state(pack, EnemyAi.State.COMBAT, 3.0)
	await _wait(0.6)
	_ai_log("Tour Kampf", pack)
	_ai_overview(_ai_point(Vector3(0, 0, 10)), 22.0, 22.0)
	await _wait(0.2)
	await _shot("ki_verfolgt_spieler")
	# 3. Bedrohungsliste des eigenen Ziels.
	player.get_targeting().select(pack[0])
	Combat.add_threat(player, pack[0], 25.0, false)
	await _wait(1.0)
	_ai_player_camera(player)
	await _wait(0.4)
	await _shot("ki_bedrohungsliste")
	# 4. Leine: Spieler weit weg, das Rudel folgt bis über 40 m und läuft zurück.
	player.get_targeting().clear()
	_ai_place(world, _ai_point(Vector3(0, 0, 60)), center)
	var returned: bool = await _ai_wait_state(pack, EnemyAi.State.RETURN, 15.0)
	_ai_log("Tour Leine (zurück: %s)" % returned, pack)
	_ai_overview(_ai_point(Vector3(0, 0, 35)), 45.0, 30.0)
	await _wait(0.3)
	await _shot("ki_zuruecklaufen_leine")
	# Treffer beim Zurücklaufen: „Ausgewichen“.
	for enemy: Enemy in pack:
		if enemy.get_ai().state == EnemyAi.State.RETURN:
			player.get_targeting().select(enemy)
			_ai_place(world, enemy.global_position + Vector3(0, 0, 4), enemy.global_position)
			for i in 3:
				var hit := Combat.roll_damage(player, enemy, 20.0, &"physisch", HitFormulas.AttackKind.MELEE)
				print("Probe: Tour Treffer beim Zurücklaufen: %s" % (
						HitFormulas.Outcome.keys()[hit.outcome] if hit != null else "–"))
			break
	_ai_player_camera(player)
	# Ohne Overlay, damit der Kampftext lesbar ist.
	ai_overlay.set_overlay_visible(false)
	await _wait(0.35)
	await _shot("ki_zuruecklaufen_ausgewichen")
	ai_overlay.set_overlay_visible(true)
	await _ai_wait_state(pack, EnemyAi.State.IDLE, 10.0)
	await _wait(1.0)
	_ai_log("Tour zurückgesetzt", pack)
	player.get_targeting().clear()
	_ai_place(world, _ai_point(Vector3(0, 0, 34)), center)
	await _wait(0.8)
	_ai_overview(_ai_point(Vector3(0, 0, 10)), 30.0, 32.0)
	await _wait(0.3)
	await _shot("ki_zurueckgesetzt")
	# 5. Fernkämpfer: Abstand halten, dann Nahkampf.
	if archer != null:
		var archer_home := archer.global_position
		_ai_place(world, archer_home + Vector3(0, 0, -36), archer_home)
		await _wait(0.6)
		Combat.deal_damage(player, archer, 1.0, &"physisch")
		await _wait(5.0)
		print("Probe: Tour Fernkampf – Abstand %.1f m, Zustand %s, schießt %s" % [archer.distance_to_unit(player),
				archer.get_ai().get_state_name(), archer.auto_attacking])
		_ai_overview((archer.global_position + player.global_position) / 2.0, 30.0, 26.0)
		await _wait(0.3)
		await _shot("ki_fernkampf_abstand")
		_ai_place(world, archer.global_position + Vector3(2.0, 0, 0), archer.global_position)
		await _wait(2.0)
		print("Probe: Tour Nahkampfwechsel – Abstand %.1f m, Weg %d" % [archer.distance_to_unit(player),
				archer.get_ai().path.size()])
		_ai_overview(archer.global_position, 12.0, 12.0)
		await _wait(0.3)
		await _shot("ki_fernkampf_nahkampf")
	# 6. Ruhe der KI: Spieler weit weg (über 100 m).
	_ai_place(world, _ai_point(Vector3(0, 0, 160)), center)
	await _wait(3.0)
	var active := 0
	for enemy in manager.get_enemies():
		if enemy.get_ai() != null and enemy.get_ai().active:
			active += 1
	print("Probe: Tour Spieler weit weg – aktive KI %d von %d" % [active, manager.get_enemies().size()])
	get_tree().quit()


## Zwei-Instanzen-Probe (#37), Host: erzeugt ein Rudel auf der Wolfswiese,
## sobald der Client da ist, und gibt jede Sekunde den KI-Stand aus. Beendet
## sich der Client im Kampf, muss das Rudel zurücklaufen.
func _run_ai_probe_host() -> void:
	var world := await _await_world()
	var manager := await _await_enemies()
	if world == null or manager == null:
		push_error("UiScreenshots: Spielwelt oder Gegner fehlen")
		get_tree().quit(1)
		return
	for i in 240:
		if world.get_all_players().size() >= 2:
			break
		await _wait(0.5)
	print("Probe: Client ist da")
	_ai_place(world, _ai_point(Vector3(30, 0, 30)), _ai_point(Vector3.ZERO))
	var pack: Array = []
	for offset: Vector3 in [Vector3(0, 0, 0), Vector3(3, 0, 2.5), Vector3(-3, 0, 2)]:
		pack.append(_ai_spawn(manager, &"wolf_jung", 1, _ai_point(offset), 4711))
	var start := Time.get_ticks_msec() / 1000.0
	var client_left := false
	while Time.get_ticks_msec() / 1000.0 - start < 70.0:
		await _wait(1.0)
		var t := Time.get_ticks_msec() / 1000.0 - start
		_ai_log("Host t=%d s" % t, pack)
		if not client_left and world.get_all_players().size() < 2:
			client_left = true
			print("Probe: Host – Client hat die Welt verlassen (t=%d s)" % t)
		if client_left:
			var all_idle := true
			for enemy: Enemy in pack:
				all_idle = all_idle and enemy.get_ai().state == EnemyAi.State.IDLE
			if all_idle:
				print("Probe: Host – Rudel ist zurückgelaufen und ruht")
				break
	_ai_log("Host Ende", pack)
	get_tree().quit()


## Zwei-Instanzen-Probe (#37), Client: läuft in das Rudel, gibt aus, was er
## vom Host bekommt (Zustand, Ziel, Laufweg, Modell-Interpolation), macht ein
## Bild mit Overlay und beendet sich mitten im Kampf.
func _run_ai_probe_client() -> void:
	var world := await _await_world()
	if world == null:
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var player: PlayerCharacter = world.get_local_player()
	var center := _ai_point(Vector3.ZERO)
	_ai_place(world, _ai_point(Vector3(0, 0, 45)), center)
	var pack: Array = []
	for i in 80:
		await _wait(0.25)
		pack.clear()
		for unit in Unit.all_units(get_tree()):
			var enemy := unit as Enemy
			if enemy != null and enemy.enemy_id == &"wolf_jung" \
					and Vector2(enemy.global_position.x - center.x, enemy.global_position.z - center.z).length() < 12.0:
				pack.append(enemy)
		if pack.size() >= 3:
			break
	print("Probe: Client sieht %d Wölfe des Rudels" % pack.size())
	await _wait(3.0)
	_ai_log("Client Ruhe", pack)
	var overlays := world.find_children("*", "EnemyAiOverlay", true, false)
	if not overlays.is_empty():
		(overlays[0] as EnemyAiOverlay).set_overlay_visible(true)
	_ai_place(world, _ai_point(Vector3(0, 0, 14)), center)
	var max_offset := 0.0
	var start := Time.get_ticks_msec() / 1000.0
	var shot := false
	while Time.get_ticks_msec() / 1000.0 - start < 8.0:
		await get_tree().process_frame
		for enemy: Enemy in pack:
			var model := enemy.get_node_or_null(^"Model") as Node3D
			if model != null:
				max_offset = maxf(max_offset, model.position.length())
		if not shot and Time.get_ticks_msec() / 1000.0 - start > 1.5:
			_ai_overview(_ai_point(Vector3(0, 0, 10)), 20.0, 20.0)
			await _wait(0.2)
			await _shot("ki_probe_client_overlay")
			_ai_player_camera(player)
			shot = true
	_ai_log("Client Kampf", pack)
	print("Probe: Client – größter Modellversatz durch Interpolation %.2f m" % max_offset)
	print("Probe: Client beendet sich im Kampf")
	get_tree().quit()


# --- Fähigkeits-Pools (#79) ---------------------------------------------------

## Bildschirmfoto-Tour der Fähigkeits-Pools: Gegner auf der Wolfswiese mit
## Overlay (F8). Die eigene Figur ist Stufe 20, damit die Gegner grau sind und
## nicht angreifen.
func _run_pools_tour() -> void:
	var world := await _await_world()
	if world == null or not world.has_method(&"get_hud"):
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var manager := await _await_enemies()
	var player: PlayerCharacter = world.get_local_player()
	var overlay := world.find_children("*", "EnemyAiOverlay", true, false)
	if manager == null or overlay.is_empty():
		push_error("UiScreenshots: Gegner oder KI-Overlay fehlen")
		get_tree().quit(1)
		return
	var ai_overlay := overlay[0] as EnemyAiOverlay
	player.get_experience().request_dev("set_level", 20)
	await _wait(0.5)
	(world.get_hud() as Hud).get_level_up_banner().visible = false
	var center := _ai_point(Vector3.ZERO)
	_ai_place(world, _ai_point(Vector3(0, 0, 16)), center)
	await _wait(0.5)
	# Mauszeiger aus der Aktionsleiste nehmen (sonst steht ein Tooltip im Bild).
	get_viewport().warp_mouse(Vector2(get_viewport().get_visible_rect().size.x / 2.0, 60.0))
	ai_overlay.set_overlay_visible(true)
	# Je Bild nur eine Gruppe: Wölfe, dann Grizzly und Grauschnauze, dann Banditen.
	var wolves := _pools_group(manager, [[&"wolf_jung", 3, Vector3(-7.5, 0, 2)], [&"wolf_jung", 3, Vector3(-2.5, 0, -2)],
			[&"wolf_jung", 3, Vector3(2.5, 0, 2)], [&"wolf_jung", 3, Vector3(7.5, 0, -2)]])
	await _wait(3.0)
	_pools_log("Tour", wolves)
	_ai_overview(center, 7.0, 13.0)
	await _wait(0.5)
	await _shot("pools_woelfe")
	# Neue Ziehung (wie beim Respawn): dieselben Wölfe ziehen erneut.
	for enemy: Enemy in wolves:
		enemy.draw_abilities()
	await _wait(0.6)
	_pools_log("Tour neu gezogen", wolves)
	await _shot("pools_woelfe_neu_gezogen")
	_pools_free(wolves)
	var big := _pools_group(manager, [[&"grizzly_alt", 5, Vector3(-4, 0, 0)], [&"grauschnauze", 6, Vector3(4, 0, 0)]])
	await _wait(0.8)
	_pools_log("Tour", big)
	_ai_overview(center, 7.0, 11.0)
	await _wait(0.5)
	await _shot("pools_grizzly_grauschnauze")
	_pools_free(big)
	var bandits := _pools_group(manager, [[&"bandit", 3, Vector3(-7, 0, 2)], [&"banditenschuetze", 3, Vector3(0, 0, -2)],
			[&"banditenhexer", 3, Vector3(7, 0, 2)]])
	await _wait(0.8)
	_pools_log("Tour", bandits)
	_ai_overview(center, 7.0, 13.0)
	await _wait(0.5)
	await _shot("pools_banditen")
	get_tree().quit()


## Gruppe für die Tour erzeugen: [[Typ, Stufe, Versatz zu AI_SPOT], …]; die
## KI steht still, damit die Beschriftung im Bild bleibt.
func _pools_group(manager: EnemySpawnManager, entries: Array) -> Array:
	var result: Array = []
	for entry: Array in entries:
		var enemy := _ai_spawn(manager, entry[0], entry[1], _ai_point(entry[2]))
		if enemy != null:
			enemy.get_ai().set_physics_process(false)
			result.append(enemy)
	return result


func _pools_free(enemies: Array) -> void:
	for enemy: Enemy in enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()


## Ausgabe: Name, Typ und gezogene Fähigkeiten je Gegner.
func _pools_log(label: String, enemies: Array) -> void:
	for enemy: Enemy in enemies:
		if is_instance_valid(enemy):
			print("Probe: %s – %s (%s%s): %s" % [label, enemy.name, enemy.enemy_id, ", tot" if enemy.is_dead() else "",
					",".join(enemy.get_ability_ids())])


## Alle Gegner (auch Leichen), nach Namen sortiert.
func _pools_training_enemies() -> Array:
	var result: Array = []
	for unit in Unit.all_units(get_tree()):
		var enemy := unit as Enemy
		if enemy != null:
			result.append(enemy)
	result.sort_custom(func(a: Enemy, b: Enemy) -> bool: return String(a.name) < String(b.name))
	return result


## Zwei-Instanzen-Probe (#79): Host und Client geben die Fähigkeiten aller
## Gegner aus; der Host tötet einen Wolf (schneller Respawn), beide geben den
## neuen Wolf aus. Der Client macht ein Bild mit Overlay bei den Wölfen.
func _run_pools_probe() -> void:
	var world := await _await_world()
	if world == null:
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var side := "Client" if _is_client else "Host"
	var wolves := _spawn_area("Woelfe")
	# Stufe 20: Die Gegner sind grau und greifen nicht an.
	(world.get_local_player() as PlayerCharacter).get_experience().request_dev("set_level", 20)
	if _is_client:
		_place_in_training(world, (wolves.position if wolves != null else Vector3(56, 0, -17)) + Vector3(-17, 0, 0))
		await _wait(3.0)
	else:
		var manager := await _await_enemies()
		manager.request_dev("fast", true)
		for i in 240:
			if world.get_all_players().size() >= 2:
				break
			await _wait(0.5)
		print("Probe: Client ist da")
		_place_in_training(world, Vector3(10, 0, 20))
	await _wait(4.0)
	_pools_log("%s Start" % side, _pools_training_enemies())
	if _is_client:
		var overlays := world.find_children("*", "EnemyAiOverlay", true, false)
		if not overlays.is_empty():
			(overlays[0] as EnemyAiOverlay).set_overlay_visible(true)
		await _wait(1.0)
		await _shot("pools_probe_client")
	else:
		var victim: Enemy = null
		for enemy: Enemy in _pools_training_enemies():
			if enemy.enemy_id == &"wolf_jung" and not enemy.is_dead():
				victim = enemy
				break
		if victim != null:
			print("Probe: Host tötet %s (%s)" % [victim.name, ",".join(victim.get_ability_ids())])
			Combat.deal_damage(null, victim, victim.get_stats().health + 1.0, &"physisch")
	# Schneller Respawn nach 10 s; der Host bleibt länger, damit der Client
	# den neuen Wolf noch sieht.
	await _wait(18.0)
	_pools_log("%s nach Respawn" % side, _pools_training_enemies())
	if _is_client:
		await _shot("pools_probe_client_respawn")
	await _wait(1.0 if _is_client else 15.0)
	get_tree().quit()


# --- Einsatz der Gegner-Fähigkeiten (#85) ------------------------------------

## Gegner mit festen Fähigkeiten (statt gezogener) erzeugen (Host).
func _use_spawn(manager: EnemySpawnManager, enemy_id: StringName, level: int, at: Vector3,
		abilities: Array) -> Enemy:
	var enemy := _ai_spawn(manager, enemy_id, level, at)
	if enemy != null:
		enemy.ability_ids = PackedStringArray(abilities)
	return enemy


## Warten, bis der Gegner eine Fähigkeit einsetzt, deren „Zuletzt“-Text mit
## prefix beginnt. Gibt true zurück, wenn das innerhalb von limit Sekunden geschah.
func _use_wait(enemy: Enemy, prefix: String, limit: float) -> bool:
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < limit * 1000.0:
		if not is_instance_valid(enemy):
			return false
		if enemy.get_ai().last_use.begins_with(prefix):
			return true
		await get_tree().process_frame
	return false


func _use_log(label: String, enemy: Enemy, player: Unit) -> void:
	if not is_instance_valid(enemy):
		return
	print("Probe: %s – %s (%s) Zuletzt=„%s“ Abstand=%.1f m | %s Auren: %s" % [label, enemy.name, enemy.enemy_id,
			enemy.get_ai().last_use, enemy.distance_to_unit(player) if player != null else -1.0,
			player.get_unit_name() if player != null else "–", ",".join(_aura_ids(player)) if player != null else "–"])


## Seitlicher Blick auf Gegner und Spieler (Übersichtskamera), Overlay sofort
## neu zeichnen, damit „Zuletzt: …“ zum Bild passt.
func _use_side(enemy: Unit, player: Unit, overlay: Variant, scale: float) -> void:
	var a := enemy.global_position
	var b := player.global_position
	var axis := b - a
	axis.y = 0.0
	var dir := axis.normalized() if axis.length() > 0.1 else Vector3.FORWARD
	var mid := (a + b) * 0.5 + Vector3.UP
	var back := maxf(6.0, axis.length() * 0.9) * scale
	_ai_overview(mid, 1.0, 1.0)
	var camera := get_tree().root.get_node_or_null(^"KiUebersicht") as Camera3D
	if camera != null:
		camera.global_position = mid + dir.cross(Vector3.UP) * back + Vector3.UP * back * 0.35
		camera.look_at(mid + Vector3.UP * 0.8, Vector3.UP)
	if overlay is EnemyAiOverlay:
		(overlay as EnemyAiOverlay).refresh()


## Bildschirmfoto-Tour (#85): Gegner setzen Fähigkeiten nach der
## Prioritätenliste ein. Die Gegner bekommen feste Fähigkeiten, damit jedes
## Bild die gewünschte zeigt.
func _run_use_tour() -> void:
	var world := await _await_world()
	if world == null or not world.has_method(&"get_hud"):
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var manager := await _await_enemies()
	var player: PlayerCharacter = world.get_local_player()
	var overlay := world.find_children("*", "EnemyAiOverlay", true, false)
	if manager == null or overlay.is_empty():
		push_error("UiScreenshots: Gegner oder KI-Overlay fehlen")
		get_tree().quit(1)
		return
	var ai_overlay := overlay[0] as EnemyAiOverlay
	player.get_experience().request_dev("set_level", 3)
	await _wait(0.5)
	(world.get_hud() as Hud).get_level_up_banner().visible = false
	var center := _ai_point(Vector3.ZERO)
	_ai_place(world, _ai_point(Vector3(0, 0, 18)), center)
	await _wait(4.0)
	get_viewport().warp_mouse(Vector2(get_viewport().get_visible_rect().size.x / 2.0, 60.0))
	ai_overlay.set_overlay_visible(true)
	# 1. Wolf: Sprint (Ziel über 10 m), Anspringen (8–20 m), Schrei (Spieler in 10 m).
	var wolf := _use_spawn(manager, &"wolf_jung", 3, _ai_point(Vector3(0, 0, -8)),
			["gegner_sprint", "gegner_anspringen", "gegner_schrei"])
	await _wait(1.0)
	player.get_stats().refill()
	Combat.deal_damage(player, wolf, 1.0, &"physisch")
	var sprint: bool = await _use_wait(wolf, "Sprint", 3.0)
	_use_log("Tour Sprint (%s)" % sprint, wolf, player)
	# Nah am Wolf, damit der Sprint-Effekt zu sehen ist.
	await _wait(0.2)
	_use_side(wolf, wolf, ai_overlay, 0.9)
	await _shot("einsatz_wolf_sprint")
	var jump: bool = await _use_wait(wolf, "Anspringen", 4.0)
	_use_log("Tour Anspringen (%s)" % jump, wolf, player)
	_use_side(wolf, player, ai_overlay, 0.9)
	await _shot("einsatz_wolf_anspringen")
	var shout: bool = await _use_wait(wolf, "Schrei", 4.0)
	_use_log("Tour Schrei (%s)" % shout, wolf, player)
	await _wait(0.1)
	_use_side(wolf, player, ai_overlay, 0.9)
	await _shot("einsatz_wolf_schrei")
	# Schrei am Spieler: Aura oben rechts im HUD (eigene Kamera).
	player.get_targeting().select(wolf)
	_ai_player_camera(player)
	await _wait(0.6)
	_use_log("Tour Schrei Spieler", wolf, player)
	await _shot("einsatz_wolf_schrei_spieler")
	player.get_targeting().clear()
	wolf.queue_free()
	await _wait(0.5)
	# 2. Grizzly (Elite): wirft um, solange das Ziel nicht umgeworfen ist.
	player.get_stats().refill()
	player.get_combat().remove_all_auras()
	_ai_place(world, _ai_point(Vector3(0, 0, 18)), center)
	await _wait(0.5)
	var grizzly := _use_spawn(manager, &"grizzly_alt", 5, _ai_point(Vector3(0, 0, 15)), ["gegner_umwerfen"])
	await _wait(0.8)
	Combat.deal_damage(player, grizzly, 1.0, &"physisch")
	var down: bool = await _use_wait(grizzly, "Umwerfen", 5.0)
	_use_log("Tour Umwerfen (%s)" % down, grizzly, player)
	await _wait(0.15)
	_use_side(grizzly, player, ai_overlay, 0.9)
	await _shot("einsatz_grizzly_umwerfen")
	# 3. Overlay aus der Nähe: Bereitschaft/Abklingzeit und „Zuletzt: …“.
	await _wait(0.6)
	_ai_overview(grizzly.global_position + Vector3(0, 2.5, 0), 1.0, 5.0)
	await _wait(0.3)
	_use_log("Tour Overlay", grizzly, player)
	print("Probe: Tour Overlay-Text\n%s" % EnemyAiOverlay.describe(grizzly, null))
	await _shot("einsatz_overlay_begruendung")
	get_tree().quit()


## Zwei-Instanzen-Probe (#85), Host: Sobald der Client da ist, stehen beide
## Spieler nebeneinander; ein Wolf (Anspringen, Schrei) und danach ein Bandit
## (Wirbelhieb, braucht 2 Spieler in 5 m) greifen an. Gibt jede halbe Sekunde
## aus, was die Gegner einsetzen.
func _run_use_probe_host() -> void:
	var world := await _await_world()
	var manager := await _await_enemies()
	if world == null or manager == null:
		push_error("UiScreenshots: Spielwelt oder Gegner fehlen")
		get_tree().quit(1)
		return
	for i in 240:
		if world.get_all_players().size() >= 2:
			break
		await _wait(0.5)
	print("Probe: Client ist da")
	var player: PlayerCharacter = world.get_local_player()
	player.get_experience().request_dev("set_level", 3)
	var center := _ai_point(Vector3.ZERO)
	_ai_place(world, _ai_point(Vector3(0, 0, 16)), center)
	await _wait(4.0)
	var wolf := _use_spawn(manager, &"wolf_jung", 3, _ai_point(Vector3(0, 0, 3)), ["gegner_anspringen", "gegner_schrei"])
	await _wait(1.0)
	Combat.deal_damage(player, wolf, 1.0, &"physisch")
	var bandit: Enemy = null
	var start := Time.get_ticks_msec() / 1000.0
	while Time.get_ticks_msec() / 1000.0 - start < 22.0:
		await _wait(0.5)
		for unit in world.get_all_players():
			unit.get_stats().refill()
		var t := Time.get_ticks_msec() / 1000.0 - start
		_use_log("Host t=%.1f s" % t, wolf, player)
		if bandit == null and t > 6.0:
			bandit = _use_spawn(manager, &"bandit", 3, _ai_point(Vector3(1, 0, 13)), ["gegner_wirbelhieb"])
			await _wait(0.5)
			Combat.deal_damage(player, bandit, 1.0, &"physisch")
		if bandit != null:
			_use_log("Host t=%.1f s" % t, bandit, player)
	get_tree().quit()


## Zwei-Instanzen-Probe (#85), Client: stellt sich neben den Host, gibt aus,
## was er vom Host bekommt (Ai:last_use, Sofort-Ereignisse aus CastSync,
## eigene Auren) und macht Bilder mit Overlay.
func _run_use_probe_client() -> void:
	var world := await _await_world()
	if world == null:
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var player: PlayerCharacter = world.get_local_player()
	var center := _ai_point(Vector3.ZERO)
	_ai_place(world, _ai_point(Vector3(2, 0, 16)), center)
	await _wait(2.0)
	var overlays := world.find_children("*", "EnemyAiOverlay", true, false)
	if not overlays.is_empty():
		(overlays[0] as EnemyAiOverlay).set_overlay_visible(true)
	var watched := {}
	var seen := {}
	var shots := {}
	# Sofort-Ereignisse aus CastSync (UnitCaster.instant_used): [Name, Gegner].
	var events: Array = []
	var start := Time.get_ticks_msec() / 1000.0
	while Time.get_ticks_msec() / 1000.0 - start < 24.0:
		await get_tree().process_frame
		for unit in Unit.all_units(get_tree()):
			var enemy := unit as Enemy
			if enemy == null or enemy.global_position.distance_to(center) > 30.0 or watched.has(enemy):
				continue
			watched[enemy] = true
			var caster := enemy.get_caster_node()
			if caster != null:
				caster.instant_used.connect(func(ability: AbilityData, target: Unit) -> void:
					print("Probe: Client sieht Sofort-Fähigkeit %s von %s auf %s" % [ability.display_name, enemy.name,
							target.get_unit_name() if target != null else "–"])
					events.append([ability.display_name, enemy]))
		# Bild im Moment des Ereignisses (Effekt sichtbar); das Overlay zeigt
		# „Zuletzt“, sobald ServerSync den Text gebracht hat.
		while not events.is_empty():
			var event: Array = events.pop_front()
			var key := str(event[0])
			if shots.has(key) or not is_instance_valid(event[1]):
				continue
			shots[key] = true
			_use_side(event[1], player, overlays[0] if not overlays.is_empty() else null, 1.0)
			await _wait(0.12)
			await _shot("einsatz_probe_client_%s" % key.to_lower())
			_ai_player_camera(player)
		for key_enemy: Variant in watched.keys():
			if not is_instance_valid(key_enemy):
				continue
			var enemy := key_enemy as Enemy
			var text := enemy.get_ai().last_use
			if text != "" and seen.get(enemy, "") != text:
				seen[enemy] = text
				_use_log("Client neu", enemy, player)
	for key_enemy: Variant in watched.keys():
		if is_instance_valid(key_enemy):
			_use_log("Client Ende", key_enemy as Enemy, player)
	get_tree().quit()


# --- Gegner-Zauberwirker (#86) -------------------------------------------------

## Warten, bis der Gegner die Fähigkeit wirkt (Zauberzeit oder Kanal; auf
## Clients aus CastSync). Gibt true zurück, wenn das innerhalb von limit
## Sekunden geschah.
func _spell_wait_cast(enemy: Enemy, ability_id: StringName, limit: float) -> bool:
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < limit * 1000.0:
		if not is_instance_valid(enemy):
			return false
		if _spell_casting(enemy) == ability_id:
			return true
		await get_tree().process_frame
	return false


## Namensplaketten feindlicher Einheiten ein-/ausblenden (nur für die Bilder,
## nicht gespeichert). Gibt den vorherigen Zustand zurück.
func _spell_enemy_plates(world: Node, on: bool) -> bool:
	var before := true
	for node in world.get_hud().find_children("*", "NameplateLayer", true, false):
		before = (node as NameplateLayer).show_enemies
		(node as NameplateLayer).show_enemies = on
	return before


## Fähigkeit, die der Gegner gerade wirkt (leer = keine).
func _spell_casting(enemy: Enemy) -> StringName:
	var info := enemy.get_caster_node().get_cast_info()
	return (info["ability"] as AbilityData).id if not info.is_empty() else &""


func _spell_log(label: String, enemy: Enemy) -> void:
	if not is_instance_valid(enemy):
		return
	var caster := enemy.get_caster_node()
	var info := caster.get_cast_info()
	var cast_text := "–"
	if not info.is_empty():
		cast_text = "%s %s, Rest %.1f s, unterbrechbar=%s" % [(info["ability"] as AbilityData).display_name,
				"Kanal" if bool(info["channel"]) else "Zauberzeit", float(info["end"]) - Network.host_time(),
				info["interruptible"]]
	print("Probe: %s – %s Zauber=%s Ende=%s Sperre(schatten)=%.1f s auto_attacking=%s Leben=%d/%d Zuletzt=„%s“" % [
			label, enemy.name, cast_text, str(caster.cast_end), caster.get_school_lock(&"schatten"),
			enemy.auto_attacking, int(enemy.get_stats().health), int(enemy.get_stats().max_health),
			enemy.get_ai().last_use])


## Bildschirmfoto-Tour (#86): Banditenhexer mit echten Schattenzaubern.
func _run_spell_tour() -> void:
	var world := await _await_world()
	if world == null or not world.has_method(&"get_hud"):
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var manager := await _await_enemies()
	var player: PlayerCharacter = world.get_local_player()
	var overlay := world.find_children("*", "EnemyAiOverlay", true, false)
	if manager == null or overlay.is_empty():
		push_error("UiScreenshots: Gegner oder KI-Overlay fehlen")
		get_tree().quit(1)
		return
	var ai_overlay := overlay[0] as EnemyAiOverlay
	player.get_experience().request_dev("set_level", 3)
	player.get_abilities().request_learn(PlayerAbilities.LEARN_TEST, true)
	await _wait(0.5)
	(world.get_hud() as Hud).get_level_up_banner().visible = false
	var center := _ai_point(Vector3.ZERO)
	_ai_place(world, _ai_point(Vector3(0, 0, 9)), center)
	var plates := _spell_enemy_plates(world, true)
	await _wait(4.0)
	get_viewport().warp_mouse(Vector2(get_viewport().get_visible_rect().size.x / 2.0, 60.0))
	# 1. Schattenblitz: Zauberleiste an Namensplakette und im Zielrahmen.
	var hexer := _use_spawn(manager, &"banditenhexer", 3, center, ["gegner_schattenblitz"])
	await _wait(1.0)
	player.get_targeting().select(hexer)
	Combat.deal_damage(player, hexer, 1.0, &"physisch")
	var casting: bool = await _spell_wait_cast(hexer, &"gegner_schattenblitz", 4.0)
	await _wait(1.0)
	_spell_log("Tour Schattenblitz (%s)" % casting, hexer)
	await _shot("zauber_hexer_zauberleiste")
	# 2. Unterbrechen mit test_tritt beim nächsten Schattenblitz.
	player.get_stats().refill()
	while _spell_casting(hexer) == &"gegner_schattenblitz":
		await get_tree().process_frame
	casting = await _spell_wait_cast(hexer, &"gegner_schattenblitz", 4.0)
	await _wait(0.8)
	player.get_caster_node().request_use(GameData.get_ability(&"test_tritt"), hexer)
	await get_tree().process_frame
	_spell_log("Tour unterbrochen (%s)" % casting, hexer)
	await _shot("zauber_hexer_unterbrochen")
	# 3. F8-Overlay: Schule gesperrt, Hexer wartet ohne Schuss (ohne
	# Plaketten, die sonst den Overlay-Text verdecken).
	_spell_enemy_plates(world, false)
	ai_overlay.set_overlay_visible(true)
	await _wait(1.0)
	_spell_log("Tour gesperrt", hexer)
	print("Probe: Tour Overlay-Text\n%s" % EnemyAiOverlay.describe(hexer, null))
	_use_side(hexer, player, ai_overlay, 0.9)
	await _wait(0.1)
	ai_overlay.refresh()
	await _shot("zauber_overlay_gesperrt")
	# 4. Lebensentzug als Kanal (Leiste leert sich).
	_ai_player_camera(player)
	ai_overlay.set_overlay_visible(false)
	_spell_enemy_plates(world, true)
	hexer.queue_free()
	player.get_stats().refill()
	await _wait(0.5)
	var drainer := _use_spawn(manager, &"banditenhexer", 3, center, ["gegner_lebensentzug", "gegner_schattenblitz"])
	await _wait(1.0)
	drainer.get_stats().health = drainer.get_stats().max_health * 0.6
	player.get_targeting().select(drainer)
	Combat.deal_damage(player, drainer, 1.0, &"physisch")
	casting = await _spell_wait_cast(drainer, &"gegner_lebensentzug", 4.0)
	await _wait(1.2)
	_spell_log("Tour Lebensentzug (%s)" % casting, drainer)
	await _shot("zauber_hexer_lebensentzug")
	_spell_enemy_plates(world, plates)
	get_tree().quit()


## Zwei-Instanzen-Probe (#86), Host: Sobald der Client da ist, erzeugt der
## Host einen Banditenhexer (nur Schattenblitz) und greift ihn an. Gibt jede
## halbe Sekunde aus, was der Hexer wirkt, wie Zauber enden und ob die
## Schule gesperrt ist.
func _run_spell_probe_host() -> void:
	var world := await _await_world()
	var manager := await _await_enemies()
	if world == null or manager == null:
		push_error("UiScreenshots: Spielwelt oder Gegner fehlen")
		get_tree().quit(1)
		return
	for i in 240:
		if world.get_all_players().size() >= 2:
			break
		await _wait(0.5)
	print("Probe: Client ist da")
	var player: PlayerCharacter = world.get_local_player()
	player.get_experience().request_dev("set_level", 3)
	var center := _ai_point(Vector3.ZERO)
	_ai_place(world, _ai_point(Vector3(0, 0, 9)), center)
	await _wait(4.0)
	var hexer := _use_spawn(manager, &"banditenhexer", 3, center, ["gegner_schattenblitz"])
	hexer.get_caster_node().cast_ended.connect(func(result: int, ability_id: StringName) -> void:
		print("Probe: Host Zauberende %s Ergebnis=%s" % [ability_id, CastBar.RESULT_TEXTS.get(result, "fertig")]))
	await _wait(1.0)
	Combat.deal_damage(player, hexer, 1.0, &"physisch")
	var start := Time.get_ticks_msec() / 1000.0
	while Time.get_ticks_msec() / 1000.0 - start < 24.0:
		await _wait(0.5)
		for unit in world.get_all_players():
			unit.get_stats().refill()
		_spell_log("Host t=%.1f s" % (Time.get_ticks_msec() / 1000.0 - start), hexer)
	get_tree().quit()


## Zwei-Instanzen-Probe (#86), Client: stellt sich neben den Host, wählt den
## Hexer als Ziel, fotografiert die Zauberleiste, unterbricht den
## Schattenblitz mit test_tritt (Wunsch an den Host) und fotografiert den
## Abbruch. Gibt aus, was er vom Host bekommt (CastSync).
func _run_spell_probe_client() -> void:
	var world := await _await_world()
	if world == null:
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var player: PlayerCharacter = world.get_local_player()
	player.get_abilities().request_learn(PlayerAbilities.LEARN_TEST, true)
	var center := _ai_point(Vector3.ZERO)
	_ai_place(world, _ai_point(Vector3(3, 0, 9)), center)
	var plates := _spell_enemy_plates(world, true)
	await _wait(2.0)
	get_viewport().warp_mouse(Vector2(get_viewport().get_visible_rect().size.x / 2.0, 60.0))
	var hexer: Enemy = null
	var start := Time.get_ticks_msec() / 1000.0
	while hexer == null and Time.get_ticks_msec() / 1000.0 - start < 30.0:
		await _wait(0.2)
		for unit in Unit.all_units(get_tree()):
			if unit is Enemy and (unit as Enemy).enemy_id == &"banditenhexer" \
					and unit.global_position.distance_to(center) < 10.0:
				hexer = unit as Enemy
	if hexer == null:
		print("Probe: Client findet keinen Hexer")
		get_tree().quit(1)
		return
	player.get_targeting().select(hexer)
	var ends: Array = []
	hexer.get_caster_node().cast_ended.connect(func(result: int, ability_id: StringName) -> void:
		print("Probe: Client sieht Zauberende %s Ergebnis=%s" % [ability_id, CastBar.RESULT_TEXTS.get(result, "fertig")])
		ends.append(result))
	var casting: bool = await _spell_wait_cast(hexer, &"gegner_schattenblitz", 15.0)
	await _wait(0.8)
	_spell_log("Client sieht Zauber (%s)" % casting, hexer)
	await _shot("zauber_probe_client_zauberleiste")
	# Nächsten Schattenblitz unterbrechen.
	while _spell_casting(hexer) == &"gegner_schattenblitz":
		await get_tree().process_frame
	casting = await _spell_wait_cast(hexer, &"gegner_schattenblitz", 6.0)
	await _wait(0.7)
	ends.clear()
	player.get_caster_node().request_use(GameData.get_ability(&"test_tritt"), hexer)
	var waited := 0
	while not ends.has(UnitCaster.Result.INTERRUPTED) and waited < 60:
		await get_tree().process_frame
		waited += 1
	_spell_log("Client nach test_tritt (Abbruch gesehen: %s)" % ends.has(UnitCaster.Result.INTERRUPTED), hexer)
	await _shot("zauber_probe_client_unterbrochen")
	for i in 8:
		await _wait(0.5)
		_spell_log("Client t+%.1f s" % (0.5 * (i + 1)), hexer)
	_spell_enemy_plates(world, plates)
	get_tree().quit()


# --- Warnflächen (#81) ---------------------------------------------------------

## Aktive Warnfläche (Host und Clients) oder null.
func _warn_area() -> WarningArea:
	var container := GroundArea.find_container(get_tree())
	if container == null:
		return null
	for node in container.get_children():
		if node is WarningArea and not node.is_queued_for_deletion():
			return node as WarningArea
	return null


## Warten, bis eine Warnfläche da ist (null nach limit Sekunden).
func _warn_wait_area(limit: float) -> WarningArea:
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < limit * 1000.0:
		var area := _warn_area()
		if area != null:
			return area
		await get_tree().process_frame
	return null


## Warten, bis die Warnfläche verschwunden ist (höchstens limit Sekunden).
func _warn_wait_gone(area: WarningArea, limit: float) -> void:
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < limit * 1000.0:
		if not is_instance_valid(area) or area.is_queued_for_deletion() or not area.is_inside_tree():
			return
		await get_tree().process_frame


## Warten, bis der Füllstand fill erreicht ist (oder die Fläche weg ist; als
## Object, weil der Client sie beim Auslösen schon freigegeben haben kann).
func _warn_wait_fill(area: Object, fill: float) -> void:
	while _form_alive(area) and (area as WarningArea).get_fill() < fill:
		await get_tree().process_frame


func _warn_log(label: String, area: WarningArea, players: Array) -> void:
	var parts: PackedStringArray = []
	for unit: Unit in players:
		if is_instance_valid(unit):
			parts.append("%s Leben=%d/%d" % [unit.get_unit_name(), int(unit.get_stats().health),
					int(unit.get_stats().max_health)])
	var area_text := "keine Fläche"
	if area != null and is_instance_valid(area):
		var caster := area.get_caster()
		var inside: PackedStringArray = []
		for unit: Unit in players:
			if not is_instance_valid(unit):
				continue
			var offset := unit.global_position - area.global_position
			var edge := Vector2(offset.x, offset.z).length() - unit.get_body_radius()
			inside.append("%s %s (Rand %.1f m)" % [unit.get_unit_name(), "drin" if edge <= area.radius else "draußen",
					edge])
		area_text = "Fläche %s Radius=%.1f m Mitte=(%.1f, %.1f) Start=%.2f Ende=%.2f Dauer=%.2f s Füllung=%.2f Host-Zeit=%.2f Wirker=%s Farbe=%s | %s" % [
				area.name, area.radius, area.global_position.x, area.global_position.z, area.start, area.end,
				area.end - area.start, area.get_fill(), Network.host_time(),
				caster.get_unit_name() if caster != null else "–", area.palette, ", ".join(inside)]
	print("Probe: %s – %s | %s" % [label, area_text, ", ".join(parts)])


## Kamera schräg von oben auf die Fläche (Übersichtskamera).
func _warn_view(center: Vector3, back := 9.0) -> void:
	_ai_overview(center + Vector3.UP * 0.5, back * 1.05, back)


## Host: Wirbelhieb des Gegners direkt starten (Abklingzeit vorher frei).
func _warn_cast(enemy: Enemy, ability_id: StringName) -> bool:
	var caster := enemy.get_caster_node()
	caster.host_reset_cooldowns()
	var result := caster.host_use(GameData.get_ability(ability_id), null)
	if int(result[0]) != AbilityError.Code.OK:
		print("Probe: %s nicht gestartet (%s)" % [ability_id, str(result)])
		return false
	return true


## Bildschirmfoto-Tour (#81): Bandit kündigt Wirbelhieb mit einer Warnfläche an.
func _run_warn_tour() -> void:
	var world := await _await_world()
	if world == null or not world.has_method(&"get_hud"):
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var manager := await _await_enemies()
	var player: PlayerCharacter = world.get_local_player()
	if manager == null:
		push_error("UiScreenshots: Gegner fehlen")
		get_tree().quit(1)
		return
	player.get_experience().request_dev("set_level", 3)
	await _wait(0.5)
	(world.get_hud() as Hud).get_level_up_banner().visible = false
	var center := _ai_point(Vector3.ZERO)
	var reduced_before := GameSettings.is_effects_reduced()
	GameSettings.set_effects_reduced(false)
	_ai_place(world, center + Vector3(0, 0, 3), center)
	await _wait(4.0)
	get_viewport().warp_mouse(Vector2(get_viewport().get_visible_rect().size.x / 2.0, 60.0))
	# Bandit ohne eigene Fähigkeiten (nur automatischer Angriff); den
	# Wirbelhieb startet die Tour selbst, damit jedes Bild passt.
	var bandit := _use_spawn(manager, &"bandit", 3, center, [])
	await _wait(1.0)
	Combat.deal_damage(player, bandit, 1.0, &"physisch")
	await _wait(1.5)
	var players: Array = [player]
	# 1. Fläche beim Füllen.
	player.get_stats().refill()
	_ai_place(world, bandit.global_position + Vector3(0, 0, 2.5), bandit.global_position)
	await _wait(0.6)
	_warn_cast(bandit, &"gegner_wirbelhieb")
	var area: WarningArea = await _warn_wait_area(1.0)
	if area == null:
		print("Probe: keine Warnfläche")
		get_tree().quit(1)
		return
	_warn_view(area.global_position)
	await _warn_wait_fill(area, 0.5)
	_warn_log("Tour Füllen", area, players)
	await _shot("warnung_fuellen")
	await _warn_wait_gone(area, 3.0)
	await _wait(0.2)
	_warn_log("Tour nach Füllen", null, players)
	# 2. Spieler läuft heraus: kein Treffer.
	await _wait(1.0)
	player.get_stats().refill()
	_ai_player_camera(player)
	_ai_place(world, bandit.global_position + Vector3(0, 0, 2.5), bandit.global_position)
	await _wait(0.6)
	_warn_cast(bandit, &"gegner_wirbelhieb")
	area = await _warn_wait_area(1.0)
	if area != null:
		var at := area.global_position
		_warn_view(at + Vector3(4.0, 0, 0), 13.0)
		await _warn_wait_fill(area, 0.35)
		_ai_place(world, at + Vector3(9, 0, 0), at)
		await _warn_wait_fill(area, 0.85)
		var health := player.get_stats().health
		_warn_log("Tour raus vor dem Auslösen", area, players)
		await _shot("warnung_spieler_raus")
		await _warn_wait_gone(area, 3.0)
		await _wait(0.15)
		_warn_log("Tour raus nach dem Auslösen (Leben vorher %d, Schaden %d)" % [int(health),
				int(health - player.get_stats().health)], null, players)
		await _shot("warnung_spieler_raus_danach")
	# 3. Spieler bleibt drin: Treffer (bei Ausweichen/Parieren bis zu dreimal).
	for attempt in 3:
		await _wait(1.0)
		player.get_stats().refill()
		_ai_player_camera(player)
		_ai_place(world, bandit.global_position + Vector3(0, 0, 2.5), bandit.global_position)
		await _wait(0.6)
		_warn_cast(bandit, &"gegner_wirbelhieb")
		area = await _warn_wait_area(1.0)
		if area == null:
			continue
		_warn_view(area.global_position)
		await _warn_wait_fill(area, 0.9)
		var health := player.get_stats().health
		_warn_log("Tour drin vor dem Auslösen (Versuch %d)" % (attempt + 1), area, players)
		await _shot("warnung_spieler_drin")
		await _warn_wait_gone(area, 3.0)
		await get_tree().process_frame
		await _wait(0.12)
		var damage := health - player.get_stats().health
		_warn_log("Tour drin nach dem Auslösen (Versuch %d, Schaden %d)" % [attempt + 1, int(damage)], null, players)
		await _shot("warnung_spieler_drin_treffer")
		if damage > 0.0:
			break
	# 4. „Effekte reduzieren“: Fläche bleibt vollständig.
	await _wait(1.0)
	GameSettings.set_effects_reduced(true)
	player.get_stats().refill()
	_ai_player_camera(player)
	_ai_place(world, bandit.global_position + Vector3(0, 0, 2.5), bandit.global_position)
	await _wait(0.6)
	_warn_cast(bandit, &"gegner_wirbelhieb")
	area = await _warn_wait_area(1.0)
	if area != null:
		_warn_view(area.global_position)
		await _warn_wait_fill(area, 0.6)
		_warn_log("Tour Effekte reduzieren (an=%s)" % GameSettings.is_effects_reduced(), area, players)
		await _shot("warnung_effekte_reduziert")
		await _warn_wait_gone(area, 3.0)
	GameSettings.set_effects_reduced(reduced_before)
	get_tree().quit()


## Zwei-Instanzen-Probe (#81), Host: Sobald der Client da ist, stehen beide
## neben einem Banditen (nur Wirbelhieb, braucht 2 Spieler in 5 m), den der
## Host angreift. Gibt jede Warnfläche (Werte, wer drin steht) und den
## Schaden beider Spieler beim Auslösen aus. A (Host) bleibt stehen.
func _run_warn_probe_host() -> void:
	var world := await _await_world()
	var manager := await _await_enemies()
	if world == null or manager == null:
		push_error("UiScreenshots: Spielwelt oder Gegner fehlen")
		get_tree().quit(1)
		return
	for i in 240:
		if world.get_all_players().size() >= 2:
			break
		await _wait(0.5)
	print("Probe: Client ist da")
	var player: PlayerCharacter = world.get_local_player()
	player.get_experience().request_dev("set_level", 3)
	var center := _ai_point(Vector3.ZERO)
	_ai_place(world, center + Vector3(0, 0, 2.5), center)
	await _wait(4.0)
	var bandit := _use_spawn(manager, &"bandit", 3, center, ["gegner_wirbelhieb"])
	bandit.get_caster_node().cast_ended.connect(func(result: int, ability_id: StringName) -> void:
		print("Probe: Host Zauberende %s Ergebnis=%s" % [ability_id, CastBar.RESULT_TEXTS.get(result, "fertig")]))
	await _wait(1.0)
	for unit in world.get_all_players():
		unit.get_stats().refill()
	Combat.deal_damage(player, bandit, 1.0, &"physisch")
	var start := Time.get_ticks_msec() / 1000.0
	var rounds := 0
	while Time.get_ticks_msec() / 1000.0 - start < 40.0 and rounds < 2:
		var area: WarningArea = await _warn_wait_area(0.5)
		if area == null:
			continue
		rounds += 1
		var players: Array = world.get_all_players()
		var before := {}
		for unit: PlayerCharacter in players:
			before[unit] = unit.get_stats().health
		_warn_log("Host Runde %d Beginn" % rounds, area, players)
		await _warn_wait_fill(area, 0.5)
		_warn_log("Host Runde %d halb" % rounds, area, players)
		await _warn_wait_fill(area, 0.97)
		_warn_log("Host Runde %d kurz vor dem Auslösen" % rounds, area, players)
		await _warn_wait_gone(area, 3.0)
		await get_tree().process_frame
		var parts: PackedStringArray = []
		for unit: PlayerCharacter in players:
			if is_instance_valid(unit):
				parts.append("%s Schaden=%d" % [unit.get_unit_name(), int(float(before[unit]) - unit.get_stats().health)])
		print("Probe: Host Runde %d Ergebnis – %s" % [rounds, ", ".join(parts)])
		for unit: PlayerCharacter in players:
			unit.get_stats().refill()
	await _wait(3.0)
	get_tree().quit()


## Zwei-Instanzen-Probe (#81), Client: stellt sich neben den Host, gibt jede
## Warnfläche aus, die er vom Host bekommt, fotografiert sie und läuft
## heraus (B). In der zweiten Runde ist „Effekte reduzieren“ an.
func _run_warn_probe_client() -> void:
	var world := await _await_world()
	if world == null:
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var player: PlayerCharacter = world.get_local_player()
	var center := _ai_point(Vector3.ZERO)
	var reduced_before := GameSettings.is_effects_reduced()
	_ai_place(world, center + Vector3(1.5, 0, 2.5), center)
	await _wait(2.0)
	get_viewport().warp_mouse(Vector2(get_viewport().get_visible_rect().size.x / 2.0, 60.0))
	var start := Time.get_ticks_msec() / 1000.0
	var rounds := 0
	while Time.get_ticks_msec() / 1000.0 - start < 45.0 and rounds < 2:
		var area: WarningArea = await _warn_wait_area(0.5)
		if area == null:
			continue
		rounds += 1
		var host_unit: Unit = null
		for unit in world.get_all_players():
			if unit != player:
				host_unit = unit
		var players: Array = [player, host_unit] if host_unit != null else [player]
		var health := player.get_stats().health
		if rounds == 2:
			GameSettings.set_effects_reduced(true)
		_warn_log("Client Runde %d Beginn" % rounds, area, players)
		var at := area.global_position
		_warn_view(at + Vector3(4.0, 0, 0), 13.0)
		await _warn_wait_fill(area, 0.5)
		_warn_log("Client Runde %d halb" % rounds, area, players)
		await _shot("warnung_probe_client_fuellen" if rounds == 1 else "warnung_probe_client_reduziert")
		# B läuft heraus (Teleport als Wunsch an den Host).
		_ai_place(world, at + Vector3(10, 0, 1.5), at)
		await _warn_wait_fill(area, 0.9)
		_warn_log("Client Runde %d draußen" % rounds, area, players)
		if rounds == 1:
			await _shot("warnung_probe_client_raus")
		await _warn_wait_gone(area, 3.0)
		await _wait(0.2)
		print("Probe: Client Runde %d Ergebnis – eigener Schaden=%d (Leben %d → %d)" % [rounds,
				int(health - player.get_stats().health), int(health), int(player.get_stats().health)])
		GameSettings.set_effects_reduced(reduced_before)
		_ai_player_camera(player)
		# Zurück zum Host, damit der Bandit wieder 2 Spieler in 5 m sieht.
		await _wait(2.0)
		if host_unit != null:
			_ai_place(world, host_unit.global_position + Vector3(1.5, 0, 0), host_unit.global_position)
	GameSettings.set_effects_reduced(reduced_before)
	await _wait(1.0)
	get_tree().quit()


# --- Warnflächen: Kegel, Linie, Zielpunkt (#90) --------------------------------

## Host: Fähigkeit mit Warnfläche eines Gegners auf target starten
## (laufenden Zauber und Abklingzeit vorher frei).
func _form_cast(enemy: Enemy, ability_id: StringName, target: Unit) -> bool:
	var caster := enemy.get_caster_node()
	if caster.is_casting():
		caster.host_cancel()
	caster.host_reset_cooldowns()
	var result := caster.host_use(GameData.get_ability(ability_id), target)
	if int(result[0]) != AbilityError.Code.OK:
		print("Probe: %s nicht gestartet (%s)" % [ability_id, str(result)])
		return false
	return true


## Vorne der Fläche (aus yaw, wie Unit.get_facing).
func _form_forward(area: WarningArea) -> Vector3:
	return WarningArea.direction(0.0).rotated(Vector3.UP, area.yaw)


## Steht unit in der Form (nur zur Ausgabe; getroffen wird über resolve_targets)?
func _form_inside(area: WarningArea, unit: Unit) -> bool:
	var offset := unit.global_position - area.global_position
	offset.y = 0.0
	var body := unit.get_body_radius()
	if offset.length() - body > area.radius:
		return false
	var forward := _form_forward(area)
	match area.shape:
		WarningData.Shape.CONE:
			return offset.length() < 0.01 \
					or rad_to_deg(forward.angle_to(offset.normalized())) <= area.cone_angle / 2.0
		WarningData.Shape.LINE:
			var right := Vector3(-forward.z, 0.0, forward.x)
			return offset.dot(forward) >= -body and absf(offset.dot(right)) - body <= area.line_width / 2.0
	return true


## Fläche noch da (beim Client entfernt der Spawner sie beim Auslösen)?
func _form_alive(area: Object) -> bool:
	return area != null and is_instance_valid(area) and (area as Node).is_inside_tree() 			and not (area as Node).is_queued_for_deletion()


## Warten, bis die Fläche weg ist; verträgt eine schon freigegebene Fläche.
func _form_wait_gone(area: Object, limit: float) -> void:
	if _form_alive(area):
		await _warn_wait_gone(area as WarningArea, limit)


func _form_knocked(unit: Unit) -> bool:
	return unit.get_combat() != null and unit.get_combat().get_stacks(&"gegner_umgeworfen") > 0


func _form_log(label: String, area_obj: Object, players: Array) -> void:
	var area: WarningArea = area_obj as WarningArea if _form_alive(area_obj) else null
	var parts: PackedStringArray = []
	for unit: Unit in players:
		if is_instance_valid(unit):
			var where := ""
			if _form_alive(area):
				where = " %s" % ("drin" if _form_inside(area, unit) else "draußen")
			parts.append("%s%s Pos=(%.1f, %.1f) Leben=%d/%d umgeworfen=%s" % [unit.get_unit_name(), where,
					unit.global_position.x, unit.global_position.z, int(unit.get_stats().health),
					int(unit.get_stats().max_health), _form_knocked(unit)])
	var area_text := "keine Fläche"
	if _form_alive(area):
		var caster := area.get_caster()
		area_text = "Fläche %s Form=%s Länge/Radius=%.1f m Winkel=%.0f Breite=%.1f Richtung=%.0f Grad Ort=(%.1f, %.1f) Dauer=%.2f s Füllung=%.2f Wirker=%s Wirker-Richtung=%.0f Grad" % [
				area.name, WarningData.Shape.keys()[area.shape], area.radius, area.cone_angle, area.line_width,
				rad_to_deg(area.yaw), area.global_position.x, area.global_position.z, area.end - area.start,
				area.get_fill(), caster.get_unit_name() if caster != null else "–",
				rad_to_deg(caster.rotation.y) if caster != null else 0.0]
	print("Probe: %s – %s | %s" % [label, area_text, ", ".join(parts)])


## Bildschirmfoto-Tour (#90): Grizzly kündigt Umwerfen als Kegel an (Füllen,
## Treffer, seitlich heraus = kein Treffer), Bandit zeigt Testlinie und
## Testzielpunkt.
func _run_form_tour() -> void:
	var world := await _await_world()
	if world == null or not world.has_method(&"get_hud"):
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var manager := await _await_enemies()
	var player: PlayerCharacter = world.get_local_player()
	if manager == null:
		push_error("UiScreenshots: Gegner fehlen")
		get_tree().quit(1)
		return
	player.get_experience().request_dev("set_level", 7)
	await _wait(0.5)
	(world.get_hud() as Hud).get_level_up_banner().visible = false
	var center := _ai_point(Vector3.ZERO)
	var reduced_before := GameSettings.is_effects_reduced()
	GameSettings.set_effects_reduced(false)
	_ai_place(world, center + Vector3(0, 0, 3), center)
	await _wait(4.0)
	get_viewport().warp_mouse(Vector2(get_viewport().get_visible_rect().size.x / 2.0, 60.0))
	var grizzly := _use_spawn(manager, &"grizzly_alt", 7, center, [])
	await _wait(1.0)
	Combat.deal_damage(player, grizzly, 1.0, &"physisch")
	await _wait(1.5)
	var players: Array = [player]
	# 1. Kegel beim Füllen, dann Treffer (umgeworfen).
	player.get_stats().refill()
	_ai_place(world, grizzly.global_position + Vector3(0, 0, 3.2), grizzly.global_position)
	await _wait(0.6)
	_form_cast(grizzly, &"gegner_umwerfen", player)
	var area: WarningArea = await _warn_wait_area(1.0)
	if area == null:
		print("Probe: kein Kegel")
		get_tree().quit(1)
		return
	_warn_view(area.global_position + Vector3(0, 0, 1.5), 7.0)
	await _warn_wait_fill(area, 0.55)
	_form_log("Tour Kegel Füllen", area, players)
	await _shot("formen_kegel_fuellen")
	await _form_wait_gone(area, 3.0)
	await _wait(0.25)
	_form_log("Tour Kegel nach dem Auslösen", null, players)
	await _shot("formen_kegel_treffer")
	# 2. Spieler geht seitlich heraus: kein Treffer, der Kegel dreht nicht mit.
	await _wait(2.5)
	player.get_stats().refill()
	_ai_player_camera(player)
	_ai_place(world, grizzly.global_position + Vector3(0, 0, 3.2), grizzly.global_position)
	await _wait(0.6)
	_form_cast(grizzly, &"gegner_umwerfen", player)
	area = await _warn_wait_area(1.0)
	if area != null:
		var at := area.global_position
		var forward := _form_forward(area)
		var right := Vector3(-forward.z, 0.0, forward.x)
		_warn_view(at + Vector3(0, 0, 1.5), 8.0)
		await _warn_wait_fill(area, 0.3)
		_ai_place(world, at + forward * 2.5 + right * 4.5, at)
		await _warn_wait_fill(area, 0.85)
		_form_log("Tour seitlich raus vor dem Auslösen", area, players)
		await _shot("formen_kegel_seitlich_raus")
		await _form_wait_gone(area, 3.0)
		await _wait(0.25)
		_form_log("Tour seitlich raus nach dem Auslösen", null, players)
		await _shot("formen_kegel_seitlich_raus_danach")
	# Grizzly aus dem Weg (tot), damit Linie und Zielpunkt frei stehen.
	grizzly.get_stats().health = 0.0
	grizzly.get_combat().check_death()
	await _wait(1.0)
	# 3. Linie: Bandit zielt auf den Spieler.
	# Bandit erst nach dem Platzieren und sofort wirken lassen, damit er nicht
	# vorher zum Spieler läuft.
	var spot := center + Vector3(14, 0, -6)
	player.get_stats().refill()
	_ai_player_camera(player)
	_ai_place(world, spot + Vector3(0, 0, 9), spot)
	await _wait(1.5)
	var bandit := _use_spawn(manager, &"bandit", 7, spot, [])
	await _wait(0.5)
	_form_cast(bandit, &"gegner_test_linie", player)
	area = await _warn_wait_area(1.0)
	if area != null:
		_warn_view(area.global_position + _form_forward(area) * 7.0, 12.0)
		await _warn_wait_fill(area, 0.55)
		_form_log("Tour Linie", area, players)
		await _shot("formen_linie")
		await _form_wait_gone(area, 4.0)
		await _wait(0.25)
		_form_log("Tour Linie nach dem Auslösen", null, players)
	# 4. Zielpunkt: Kreis bleibt, wo der Spieler beim Start stand.
	await _wait(1.0)
	player.get_stats().refill()
	_ai_player_camera(player)
	_ai_place(world, bandit.global_position + Vector3(0, 0, 9), bandit.global_position)
	await _wait(0.3)
	_form_cast(bandit, &"gegner_test_zielpunkt", player)
	area = await _warn_wait_area(1.0)
	if area != null:
		var at := area.global_position
		_warn_view(at + Vector3(2.5, 0, 0), 10.0)
		await _warn_wait_fill(area, 0.25)
		_ai_place(world, at + Vector3(7, 0, 0), at)
		await _warn_wait_fill(area, 0.8)
		_form_log("Tour Zielpunkt (Spieler weitergelaufen)", area, players)
		await _shot("formen_zielpunkt")
		await _form_wait_gone(area, 4.0)
		await _wait(0.25)
		_form_log("Tour Zielpunkt nach dem Auslösen", null, players)
	GameSettings.set_effects_reduced(reduced_before)
	get_tree().quit()


## Zwei-Instanzen-Probe (#90), Host: Sobald der Client da ist, stehen beide vor
## einem Grizzly, der Umwerfen auf A (Host) wirkt. A bleibt im Kegel, B
## (Client) geht seitlich heraus. Gibt Fläche, Lage und „umgeworfen“ beider
## Spieler vor und nach dem Auslösen aus.
func _run_form_probe_host() -> void:
	var world := await _await_world()
	var manager := await _await_enemies()
	if world == null or manager == null:
		push_error("UiScreenshots: Spielwelt oder Gegner fehlen")
		get_tree().quit(1)
		return
	for i in 240:
		if world.get_all_players().size() >= 2:
			break
		await _wait(0.5)
	print("Probe: Client ist da")
	var player: PlayerCharacter = world.get_local_player()
	player.get_experience().request_dev("set_level", 7)
	var center := _ai_point(Vector3.ZERO)
	_ai_place(world, center + Vector3(0, 0, 3.2), center)
	await _wait(4.0)
	var grizzly := _use_spawn(manager, &"grizzly_alt", 7, center, [])
	grizzly.get_caster_node().cast_ended.connect(func(result: int, ability_id: StringName) -> void:
		print("Probe: Host Zauberende %s Ergebnis=%s" % [ability_id, CastBar.RESULT_TEXTS.get(result, "fertig")]))
	await _wait(1.0)
	Combat.deal_damage(player, grizzly, 1.0, &"physisch")
	var rounds := 0
	var start := Time.get_ticks_msec() / 1000.0
	while Time.get_ticks_msec() / 1000.0 - start < 60.0 and rounds < 2:
		var players: Array = world.get_all_players()
		for unit: PlayerCharacter in players:
			unit.get_stats().refill()
		# Warten, bis B (Client) wieder vor dem Grizzly steht.
		var ready := false
		for i in 40:
			ready = true
			for unit: PlayerCharacter in players:
				if unit.distance_to_unit(grizzly) > 2.5:
					ready = false
			if ready:
				break
			await _wait(0.25)
		_ai_place(world, grizzly.global_position + Vector3(0, 0, 3.2), grizzly.global_position)
		await _wait(0.5)
		if not _form_cast(grizzly, &"gegner_umwerfen", player):
			await _wait(1.0)
			continue
		var area: WarningArea = await _warn_wait_area(1.0)
		if area == null:
			continue
		rounds += 1
		_form_log("Host Runde %d Beginn" % rounds, area, players)
		await _warn_wait_fill(area, 0.5)
		_form_log("Host Runde %d halb" % rounds, area, players)
		await _warn_wait_fill(area, 0.95)
		_form_log("Host Runde %d kurz vor dem Auslösen" % rounds, area, players)
		if rounds == 1:
			_warn_view(area.global_position + Vector3(0, 0, 1.5), 8.0)
			await _shot("formen_probe_host_kegel")
		await _form_wait_gone(area, 3.0)
		await get_tree().process_frame
		await _wait(0.2)
		_form_log("Host Runde %d Ergebnis" % rounds, null, players)
		_ai_player_camera(player)
		await _wait(3.0)
	await _wait(3.0)
	get_tree().quit()


## Zwei-Instanzen-Probe (#90), Client: stellt sich neben den Host in den
## Kegel, gibt jede Warnfläche aus, die er vom Host bekommt, fotografiert
## sie und geht seitlich heraus (B).
func _run_form_probe_client() -> void:
	var world := await _await_world()
	if world == null:
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var player: PlayerCharacter = world.get_local_player()
	var center := _ai_point(Vector3.ZERO)
	_ai_place(world, center + Vector3(1.3, 0, 3.0), center)
	await _wait(2.0)
	get_viewport().warp_mouse(Vector2(get_viewport().get_visible_rect().size.x / 2.0, 60.0))
	var start := Time.get_ticks_msec() / 1000.0
	var rounds := 0
	while Time.get_ticks_msec() / 1000.0 - start < 70.0 and rounds < 2:
		var area: WarningArea = await _warn_wait_area(0.5)
		if area == null:
			continue
		rounds += 1
		var host_unit: Unit = null
		for unit in world.get_all_players():
			if unit != player:
				host_unit = unit
		var players: Array = [player, host_unit] if host_unit != null else [player]
		_form_log("Client Runde %d Beginn" % rounds, area, players)
		var at := area.global_position
		var forward := _form_forward(area)
		var right := Vector3(-forward.z, 0.0, forward.x)
		_warn_view(at + Vector3(0, 0, 1.5), 8.0)
		await _warn_wait_fill(area, 0.35)
		_form_log("Client Runde %d vor dem Herausgehen" % rounds, area, players)
		if rounds == 1:
			await _shot("formen_probe_client_kegel")
		# B geht seitlich heraus (Teleport als Wunsch an den Host).
		_ai_place(world, at + forward * 2.5 + right * 4.5, at)
		await _warn_wait_fill(area, 0.6)
		_form_log("Client Runde %d draußen" % rounds, area, players)
		if rounds == 1:
			await _shot("formen_probe_client_raus")
		await _form_wait_gone(area, 3.0)
		await _wait(0.3)
		_form_log("Client Runde %d Ergebnis" % rounds, null, players)
		if rounds == 1:
			await _shot("formen_probe_client_danach")
		_ai_player_camera(player)
		# Zurück neben den Host in den Kegel.
		await _wait(2.5)
		if host_unit != null:
			_ai_place(world, host_unit.global_position + Vector3(1.3, 0, -0.2), center)
	await _wait(1.0)
	get_tree().quit()


# --- Bosskampf (#82) ------------------------------------------------------------

## Kämpfender bzw. lebender Boss mit Phasen in der Nähe der Wolfswiese (nicht
## der Hauptmann im Trainingsgelände) oder null.
func _boss_find() -> Enemy:
	var center := _ai_point(Vector3.ZERO)
	for unit in Unit.all_units(get_tree()):
		var enemy := unit as Enemy
		if enemy != null and enemy.is_boss_encounter() and not enemy.is_dead() \
				and _boss_flat(enemy.global_position, center) < 45.0:
			return enemy
	return null


static func _boss_flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _boss_log(label: String, boss: Enemy, players: Array) -> void:
	if boss == null or not is_instance_valid(boss):
		print("Probe: %s – kein Boss" % label)
		return
	var encounter := boss.get_boss()
	var data := encounter.get_phase_data()
	var parts: PackedStringArray = []
	for entry: Variant in players:
		var unit := entry as Unit if is_instance_valid(entry) else null
		if unit != null:
			parts.append("%s Leben=%d/%d Abstand-Heim=%.1f" % [unit.get_unit_name(), int(unit.get_stats().health),
					int(unit.get_stats().max_health), _boss_flat(unit.global_position, boss.get_ai().home)])
	var area := _warn_area()
	var area_text := "keine Fläche"
	if area != null:
		area_text = "Fläche %s Länge=%.1f m Winkel=%.0f Richtung=%.0f Grad Füllung=%.2f" % [
				WarningData.Shape.keys()[area.shape], area.radius, area.cone_angle, rad_to_deg(area.yaw),
				area.get_fill()]
	print("Probe: %s – %s Zustand=%s Phase=%d/%d (%s) Phasenzeit=%.1f s Kampfzeit=%.1f s Leben=%d/%d Abstand-Heim=%.1f Auren=%s Zauber=%s Zuletzt=„%s“ | %s | %s" % [
			label, boss.name, boss.get_ai().get_state_name(), encounter.phase + 1, encounter.get_phases().size(),
			data.id if data != null else "–", encounter.get_phase_time(), encounter.get_fight_time(),
			int(boss.get_stats().health), int(boss.get_stats().max_health),
			_boss_flat(boss.global_position, boss.get_ai().home), ",".join(_aura_ids(boss)), _spell_casting(boss),
			boss.get_ai().last_use, area_text, ", ".join(parts)])


## Host: seconds warten und die Spieler dabei am Leben halten (Testwerkzeug).
func _boss_wait_alive(players: Array, seconds: float) -> void:
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < seconds * 1000.0:
		if Network.is_host():
			for entry: Variant in players:
				var unit := entry as Unit if is_instance_valid(entry) else null
				if unit != null and not unit.is_dead():
					unit.get_stats().refill()
		await _wait(0.25)


## Host: warten, bis eine Warnfläche erscheint (Spieler am Leben halten).
func _boss_wait_area(players: Array, limit: float) -> WarningArea:
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < limit * 1000.0:
		var area := _warn_area()
		if area != null:
			return area
		if Network.is_host():
			for entry: Variant in players:
				var unit := entry as Unit if is_instance_valid(entry) else null
				if unit != null and not unit.is_dead():
					unit.get_stats().refill()
		await get_tree().process_frame
	return null


## Warten, bis die KI des Bosses im Zustand state ist (Spieler am Leben halten).
func _boss_wait_state(boss: Enemy, players: Array, state: int, limit: float) -> bool:
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < limit * 1000.0:
		if is_instance_valid(boss) and boss.get_ai().state == state:
			return true
		await _boss_wait_alive(players, 0.1)
	return false


## Bildschirmfoto-Tour (#82): Banditenhauptmann auf der Wolfswiese mit
## Overlay (F8). Der Hieb, die Phase und der Wutanfall kommen aus den Daten;
## die Tour bringt den Boss nur unter 50 % (Leben setzen) und spult die
## Kampfzeit vor (Entwickler-Aktion „Kampfzeit +60 s“).
func _run_boss_tour() -> void:
	var world := await _await_world()
	if world == null or not world.has_method(&"get_hud"):
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var manager := await _await_enemies()
	var player: PlayerCharacter = world.get_local_player()
	var overlays := world.find_children("*", "EnemyAiOverlay", true, false)
	if manager == null or overlays.is_empty():
		push_error("UiScreenshots: Gegner oder KI-Overlay fehlen")
		get_tree().quit(1)
		return
	var overlay := overlays[0] as EnemyAiOverlay
	player.get_experience().request_dev("set_level", 10)
	await _wait(0.5)
	(world.get_hud() as Hud).get_level_up_banner().visible = false
	var center := _ai_point(Vector3.ZERO)
	var reduced_before := GameSettings.is_effects_reduced()
	GameSettings.set_effects_reduced(false)
	_ai_place(world, center + Vector3(0, 0, -2.3), center)
	await _wait(4.0)
	get_viewport().warp_mouse(Vector2(get_viewport().get_visible_rect().size.x / 2.0, 60.0))
	overlay.set_overlay_visible(true)
	# Blick nach −Z, also zum Spieler.
	var boss := manager.spawn_free(&"banditenhauptmann", 10, Transform3D(Basis.IDENTITY, center))
	if boss == null:
		push_error("UiScreenshots: Hauptmann nicht erzeugt")
		get_tree().quit(1)
		return
	await _wait(1.0)
	var players: Array = [player]
	player.get_stats().refill()
	Combat.deal_damage(player, boss, 1.0, &"physisch")
	# 1. Phase 1 mit Kampfzeit im Overlay.
	await _boss_wait_alive(players, 5.0)
	_use_side(boss, player, overlay, 1.2)
	_boss_log("Tour Phase 1", boss, players)
	await _shot("boss_phase1_overlay")
	# 2. Wuchtiger Hieb als Kegel (frühestens 12 s nach Phasenbeginn).
	var area: WarningArea = await _boss_wait_area(players, 12.0)
	if area != null:
		_boss_log("Tour Hieb Beginn", boss, players)
		_warn_view(area.global_position + _form_forward(area) * 2.5, 9.0)
		# Overlay kurz aus, damit die Beschriftung den Kegel nicht verdeckt.
		overlay.set_overlay_visible(false)
		await _warn_wait_fill(area, 0.55)
		_boss_log("Tour Hieb halb", boss, players)
		await _shot("boss_hieb_kegel")
		overlay.set_overlay_visible(true)
		await _form_wait_gone(area, 3.0)
		await _wait(0.2)
		_boss_log("Tour Hieb nach dem Auslösen", boss, players)
	else:
		print("Probe: kein Wuchtiger Hieb")
	# 3. Phase 2 unter 50 %.
	boss.get_stats().set_health(boss.get_stats().max_health * 0.45)
	await _boss_wait_alive(players, 1.5)
	_use_side(boss, player, overlay, 1.2)
	_boss_log("Tour Phase 2", boss, players)
	await _shot("boss_phase2_overlay")
	# 4. Wutanfall: Kampfzeit auf über 240 s vorspulen.
	for i in 4:
		manager.request_dev("boss_time", 60.0)
	var start := Time.get_ticks_msec()
	while boss.get_combat().get_stacks(&"boss_wutanfall") <= 0 and Time.get_ticks_msec() - start < 5000:
		await _boss_wait_alive(players, 0.1)
	await _boss_wait_alive(players, 0.6)
	_use_side(boss, player, overlay, 0.9)
	_boss_log("Tour Wutanfall", boss, players)
	await _shot("boss_wutanfall")
	# 5. Raum verlassen: Erst zieht der Spieler den Boss an den Rand des
	# Raums, dann geht er hinaus. Der Boss läuft zurück und wird zurückgesetzt.
	var home := boss.get_ai().home
	_ai_place(world, home + Vector3(0, 0, -26), home)
	await _boss_wait_alive(players, 5.0)
	_boss_log("Tour am Rand", boss, players)
	_ai_place(world, home + Vector3(0, 0, -38), home)
	await _boss_wait_state(boss, players, EnemyAi.State.RETURN, 3.0)
	await _wait(0.3)
	# Übersicht: Raum (Kreis 30 m), Spieler draußen, Boss auf dem Rückweg.
	_ai_overview(home + Vector3(0, 0, -16), 40.0, 22.0)
	overlay.refresh()
	_boss_log("Tour Zurücklaufen Übersicht", boss, players)
	await _shot("boss_raum_verlassen_uebersicht")
	# Nah am Boss: Zustand „Zurücklaufen“ im Overlay.
	_ai_overview(boss.global_position + Vector3(0, 1.0, 0), 2.0, 9.0)
	overlay.refresh()
	_boss_log("Tour Zurücklaufen", boss, players)
	await _shot("boss_raum_verlassen_zuruecklaufen")
	await _boss_wait_state(boss, players, EnemyAi.State.IDLE, 10.0)
	await _wait(0.5)
	_ai_overview(boss.global_position + Vector3.UP, 2.5, 8.0)
	overlay.refresh()
	_boss_log("Tour zurückgesetzt", boss, players)
	await _shot("boss_zurueckgesetzt")
	GameSettings.set_effects_reduced(reduced_before)
	get_tree().quit()


## Zwei-Instanzen-Probe (#82), Host: Sobald der Client da ist, erzeugt der
## Host den Hauptmann und greift ihn an. Nach dem ersten Wuchtigen Hieb setzt
## er ihn unter 50 % (Phase 2), dann spult er die Kampfzeit auf über 240 s
## (Wutanfall). Gibt den Stand des Bosses regelmäßig aus.
func _run_boss_probe_host() -> void:
	var world := await _await_world()
	var manager := await _await_enemies()
	if world == null or manager == null:
		push_error("UiScreenshots: Spielwelt oder Gegner fehlen")
		get_tree().quit(1)
		return
	for i in 240:
		if world.get_all_players().size() >= 2:
			break
		await _wait(0.5)
	print("Probe: Client ist da")
	var player: PlayerCharacter = world.get_local_player()
	player.get_experience().request_dev("set_level", 10)
	var center := _ai_point(Vector3.ZERO)
	_ai_place(world, center + Vector3(0, 0, -2.3), center)
	await _wait(5.0)
	var boss := manager.spawn_free(&"banditenhauptmann", 10, Transform3D(Basis.IDENTITY, center))
	boss.get_caster_node().cast_ended.connect(func(result: int, ability_id: StringName) -> void:
		print("Probe: Host Zauberende %s Ergebnis=%s" % [ability_id, CastBar.RESULT_TEXTS.get(result, "fertig")]))
	boss.get_boss().phase_changed.connect(func(index: int) -> void:
		print("Probe: Host Phasenwechsel → Phase %d" % (index + 1)))
	await _wait(1.0)
	var players: Array = world.get_all_players()
	Combat.deal_damage(player, boss, 1.0, &"physisch")
	_boss_log("Host Kampfbeginn", boss, players)
	# Phase 1 bis zum ersten Hieb.
	var area: WarningArea = await _boss_wait_area(players, 15.0)
	_boss_log("Host Hieb Beginn", boss, players)
	if area != null:
		await _warn_wait_fill(area, 0.5)
		_boss_log("Host Hieb halb", boss, players)
		await _form_wait_gone(area, 3.0)
	await _boss_wait_alive(players, 3.0)
	# Phase 2.
	boss.get_stats().set_health(boss.get_stats().max_health * 0.45)
	await _boss_wait_alive(players, 1.0)
	_boss_log("Host Phase 2", boss, players)
	await _boss_wait_alive(players, 5.0)
	# Wutanfall.
	for i in 4:
		manager.request_dev("boss_time", 60.0)
	var start := Time.get_ticks_msec()
	while boss.get_combat().get_stacks(&"boss_wutanfall") <= 0 and Time.get_ticks_msec() - start < 5000:
		await _boss_wait_alive(players, 0.1)
	_boss_log("Host Wutanfall", boss, players)
	await _boss_wait_alive(players, 6.0)
	# Wipe: Beide ziehen den Boss an den Rand und verlassen dann den Raum
	# (der Client geht von selbst).
	var home := boss.get_ai().home
	_ai_place(world, home + Vector3(-1, 0, -26), home)
	await _boss_wait_alive(players, 5.0)
	_boss_log("Host am Rand", boss, players)
	_ai_place(world, home + Vector3(-4, 0, -38), home)
	var returned := await _boss_wait_state(boss, players, EnemyAi.State.RETURN, 10.0)
	_boss_log("Host Zurücklaufen (%s)" % returned, boss, players)
	var reset := await _boss_wait_state(boss, players, EnemyAi.State.IDLE, 10.0)
	_boss_log("Host zurückgesetzt (%s)" % reset, boss, players)
	await _wait(6.0)
	get_tree().quit()


## Zwei-Instanzen-Probe (#82), Client: steht neben dem Host vor dem Boss,
## schaltet das Overlay ein und fotografiert, was er vom Host bekommt: Kegel,
## Phase 2 und Wutanfall. Gibt dabei den Stand des Bosses aus.
func _run_boss_probe_client() -> void:
	var world := await _await_world()
	if world == null:
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var player: PlayerCharacter = world.get_local_player()
	var overlays := world.find_children("*", "EnemyAiOverlay", true, false)
	var overlay: EnemyAiOverlay = overlays[0] as EnemyAiOverlay if not overlays.is_empty() else null
	player.get_experience().request_dev("set_level", 10)
	var center := _ai_point(Vector3.ZERO)
	_ai_place(world, center + Vector3(1.4, 0, -2.6), center)
	await _wait(2.0)
	get_viewport().warp_mouse(Vector2(get_viewport().get_visible_rect().size.x / 2.0, 60.0))
	if overlay != null:
		overlay.set_overlay_visible(true)
	var boss: Enemy = null
	for i in 240:
		boss = _boss_find()
		if boss != null:
			break
		await _wait(0.25)
	if boss == null:
		print("Probe: Client sieht keinen Boss")
		get_tree().quit(1)
		return
	var players: Array = world.get_all_players()
	_boss_log("Client Boss gesehen", boss, players)
	var shot_cone := false
	var shot_phase := false
	var shot_rage := false
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 90000 and not (shot_cone and shot_phase and shot_rage):
		if not is_instance_valid(boss):
			break
		var area := _warn_area()
		if not shot_cone and area != null:
			shot_cone = true
			_warn_view(area.global_position + _form_forward(area) * 2.5, 9.0)
			# Overlay kurz aus, damit die Beschriftung den Kegel nicht verdeckt.
			if overlay != null:
				overlay.set_overlay_visible(false)
			await _warn_wait_fill(area, 0.5)
			_boss_log("Client Kegel", boss, players)
			await _shot("boss_probe_client_kegel")
			if overlay != null:
				overlay.set_overlay_visible(true)
			await _form_wait_gone(area, 3.0)
			_ai_player_camera(player)
		elif not shot_phase and boss.get_boss().phase == 1:
			shot_phase = true
			await _wait(0.6)
			_use_side(boss, player, overlay, 1.2)
			_boss_log("Client Phase 2", boss, players)
			await _shot("boss_probe_client_phase2")
			_ai_player_camera(player)
		elif not shot_rage and boss.get_combat().get_stacks(&"boss_wutanfall") > 0:
			shot_rage = true
			await _wait(0.6)
			_use_side(boss, player, overlay, 0.9)
			_boss_log("Client Wutanfall", boss, players)
			await _shot("boss_probe_client_wutanfall")
			_ai_player_camera(player)
		await get_tree().process_frame
	_boss_log("Client nach den Bildern (Kegel %s, Phase 2 %s, Wutanfall %s)" % [shot_cone, shot_phase, shot_rage],
			boss, players)
	# Wipe: Raum verlassen; Zurücklaufen und Zurücksetzen kommen vom Host.
	if is_instance_valid(boss):
		var home := boss.get_ai().home
		await _wait(4.0)
		_ai_place(world, home + Vector3(1, 0, -26), home)
		await _wait(5.0)
		_ai_place(world, home + Vector3(4, 0, -38), home)
		var returned := await _ai_wait_state([boss], EnemyAi.State.RETURN, 10.0)
		await _wait(0.3)
		_ai_overview(boss.global_position + Vector3(0, 1.0, 0), 2.0, 9.0)
		if overlay != null:
			overlay.refresh()
		_boss_log("Client Zurücklaufen (%s)" % returned, boss, players)
		await _shot("boss_probe_client_zuruecklaufen")
		var reset := await _ai_wait_state([boss], EnemyAi.State.IDLE, 10.0)
		await _wait(0.5)
		_ai_overview(boss.global_position + Vector3(0, 1.0, 0), 2.0, 9.0)
		if overlay != null:
			overlay.refresh()
		_boss_log("Client zurückgesetzt (%s)" % reset, boss, players)
		await _shot("boss_probe_client_zurueckgesetzt")
	await _wait(1.0)
	get_tree().quit()


# --- Bosskampf Phase 2: Helfer und Rundumschlag (#95) -------------------------

## Stufe der Helfer des Hauptmanns (Stufe 10 − 2, gegner_helfer_rufen).
const HELPER_LEVEL := 8


## Lebende Banditen der Stufe HELPER_LEVEL im Umkreis von 40 m um center (die
## Helfer; auf Clients nur das, was der Spawner überträgt).
func _helper_find(center: Vector3) -> Array[Enemy]:
	var result: Array[Enemy] = []
	for unit in Unit.all_units(get_tree()):
		var enemy := unit as Enemy
		if enemy == null or enemy.enemy_id != &"bandit" or enemy.is_dead() or enemy.is_queued_for_deletion():
			continue
		if enemy.get_level() == HELPER_LEVEL and _boss_flat(enemy.global_position, center) < 40.0:
			result.append(enemy)
	return result


func _helper_log(label: String, boss: Enemy, center: Vector3) -> void:
	var helpers := _helper_find(center)
	var parts: PackedStringArray = []
	var alive := is_instance_valid(boss)
	for helper in helpers:
		var target := helper.get_combat().get_threat_target()
		parts.append("%s Stufe %d Zustand=%s Ziel=%s Abstand-Boss=%.1f" % [helper.name, helper.get_level(),
				helper.get_ai().get_state_name(), target.get_unit_name() if target != null else "–",
				_boss_flat(helper.global_position, boss.global_position) if alive else -1.0])
	var host_count := "–"
	if Network.is_host() and alive:
		host_count = str(boss.get_boss().get_helper_count())
	print("Probe: %s – Host-Zeit=%.2f Helfer sichtbar=%d (Liste Host=%s) Boss=%s Phase=%s Leben=%s | %s" % [label,
			Network.host_time(), helpers.size(), host_count,
			boss.get_ai().get_state_name() if alive else "–", str(boss.get_boss().phase + 1) if alive else "–",
			"%d/%d" % [int(boss.get_stats().health), int(boss.get_stats().max_health)] if alive else "–",
			", ".join(parts)])


## Host: warten, bis mindestens bzw. höchstens count Helfer zu sehen sind.
func _helper_wait_count(center: Vector3, players: Array, count: int, at_least: bool, limit: float) -> bool:
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < limit * 1000.0:
		var n := _helper_find(center).size()
		if (at_least and n >= count) or (not at_least and n <= count):
			return true
		if Network.is_host():
			for entry: Variant in players:
				var unit := entry as Unit if is_instance_valid(entry) else null
				if unit != null and not unit.is_dead():
					unit.get_stats().refill()
		await get_tree().process_frame
	return false


## Host: Phase 2 auslösen wie im Entwickler-Panel („Leben auf 51 %“), dann
## ein Treffer des Spielers unter 50 %.
func _helper_enter_phase_2(manager: EnemySpawnManager, boss: Enemy, player: Unit) -> void:
	manager.request_dev("boss_health", 51.0)
	Combat.deal_damage(player, boss, boss.get_stats().max_health * 0.02, &"physisch")


## Bildschirmfoto-Tour (#95): Phase 2 des Hauptmanns. Die Tour senkt das
## Leben mit der Entwickler-Aktion „Leben auf 51 %“ und einem Treffer, spult
## für den Rundumschlag die Kampfzeit vor („Kampfzeit +60 s“) und verlässt
## für den Wipe den Raum; Helfer, Rundumschlag und Aufräumen kommen aus den
## Daten bzw. von BossEncounter.
func _run_helper_tour() -> void:
	var world := await _await_world()
	if world == null or not world.has_method(&"get_hud"):
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var manager := await _await_enemies()
	var player: PlayerCharacter = world.get_local_player()
	var overlays := world.find_children("*", "EnemyAiOverlay", true, false)
	if manager == null or overlays.is_empty():
		push_error("UiScreenshots: Gegner oder KI-Overlay fehlen")
		get_tree().quit(1)
		return
	var overlay := overlays[0] as EnemyAiOverlay
	player.get_experience().request_dev("set_level", 10)
	await _wait(0.5)
	(world.get_hud() as Hud).get_level_up_banner().visible = false
	var center := _ai_point(Vector3.ZERO)
	var reduced_before := GameSettings.is_effects_reduced()
	GameSettings.set_effects_reduced(false)
	_ai_place(world, center + Vector3(0, 0, -2.3), center)
	await _wait(4.0)
	get_viewport().warp_mouse(Vector2(get_viewport().get_visible_rect().size.x / 2.0, 60.0))
	overlay.set_overlay_visible(true)
	var boss := manager.spawn_free(&"banditenhauptmann", 10, Transform3D(Basis.IDENTITY, center))
	if boss == null:
		push_error("UiScreenshots: Hauptmann nicht erzeugt")
		get_tree().quit(1)
		return
	boss.get_caster_node().cast_ended.connect(func(result: int, ability_id: StringName) -> void:
		print("Probe: Zauberende %s Ergebnis=%s" % [ability_id, CastBar.RESULT_TEXTS.get(result, "fertig")]))
	await _wait(1.0)
	var players: Array = [player]
	player.get_stats().refill()
	Combat.deal_damage(player, boss, 1.0, &"physisch")
	await _boss_wait_alive(players, 2.0)
	_helper_log("Tour Phase 1", boss, center)
	# 1. Phasenwechsel mit zwei erscheinenden Banditen.
	_helper_enter_phase_2(manager, boss, player)
	await _helper_wait_count(center, players, 2, true, 3.0)
	_helper_log("Tour Helfer erschienen", boss, center)
	await _boss_wait_alive(players, 0.6)
	# Von der Seite: Boss, Spieler und die beiden Banditen nebeneinander, erst
	# ohne, dann mit Overlay („Helfer: 2“).
	overlay.set_overlay_visible(false)
	_use_side(boss, player, overlay, 1.5)
	_boss_log("Tour Phase 2", boss, players)
	await _shot("helfer_phasenwechsel")
	overlay.set_overlay_visible(true)
	overlay.refresh()
	await _shot("helfer_phasenwechsel_overlay")
	# 2. Rundumschlag (erste Nutzung nach 20 s Phasenzeit): vorspulen und auf
	# die Kreis-Warnfläche warten.
	manager.request_dev("boss_time", 60.0)
	var circle: WarningArea = null
	var start := Time.get_ticks_msec()
	while circle == null and Time.get_ticks_msec() - start < 15000:
		var area := _warn_area()
		if area != null and area.shape == WarningData.Shape.CIRCLE:
			circle = area
		else:
			await _boss_wait_alive(players, 0.05)
	if circle != null:
		overlay.set_overlay_visible(false)
		_ai_overview(circle.global_position + Vector3.UP * 0.5, 10.0, 11.0)
		await _warn_wait_fill(circle, 0.55)
		_boss_log("Tour Rundumschlag halb", boss, players)
		await _shot("helfer_rundumschlag_kreis")
		overlay.set_overlay_visible(true)
		await _form_wait_gone(circle, 3.0)
		await _wait(0.2)
		_boss_log("Tour Rundumschlag nach dem Auslösen", boss, players)
	else:
		print("Probe: kein Rundumschlag")
	# 3. Wipe: Raum verlassen. Sobald der Boss zurückläuft, verschwinden die Helfer.
	var home := boss.get_ai().home
	_ai_place(world, home + Vector3(0, 0, -26), home)
	await _boss_wait_alive(players, 4.0)
	_helper_log("Tour am Rand", boss, center)
	_ai_place(world, home + Vector3(0, 0, -38), home)
	await _boss_wait_state(boss, players, EnemyAi.State.RETURN, 6.0)
	await _wait(0.4)
	_helper_log("Tour Wipe", boss, center)
	_ai_overview(home + Vector3(0, 0, -16), 34.0, 20.0)
	overlay.refresh()
	await _shot("helfer_wipe_verschwunden")
	await _boss_wait_state(boss, players, EnemyAi.State.IDLE, 10.0)
	await _wait(0.5)
	_helper_log("Tour zurückgesetzt", boss, center)
	# 4. Neuer Kampf, Phase 2 ruft erneut; dann stirbt der Boss.
	_ai_place(world, home + Vector3(0, 0, -2.3), home)
	await _wait(1.5)
	player.get_stats().refill()
	Combat.deal_damage(player, boss, 1.0, &"physisch")
	await _boss_wait_alive(players, 1.0)
	_helper_enter_phase_2(manager, boss, player)
	await _helper_wait_count(center, players, 2, true, 3.0)
	await _boss_wait_alive(players, 1.0)
	_helper_log("Tour zweite Phase 2", boss, center)
	Combat.deal_damage(player, boss, boss.get_stats().health + 1000.0, &"physisch")
	await _wait(0.8)
	_helper_log("Tour Boss tot", boss, center)
	_use_side(boss, player, overlay, 1.5)
	overlay.refresh()
	await _shot("helfer_tod_boss_verschwunden")
	GameSettings.set_effects_reduced(reduced_before)
	get_tree().quit()


## Zwei-Instanzen-Probe (#95), Host: Sobald der Client da ist, erzeugt der
## Host den Hauptmann, beide greifen an, der Host bringt ihn in Phase 2 (zwei
## Helfer). Dann verlassen beide den Raum (Wipe): Die Helfer verschwinden.
func _run_helper_probe_host() -> void:
	var world := await _await_world()
	var manager := await _await_enemies()
	if world == null or manager == null:
		push_error("UiScreenshots: Spielwelt oder Gegner fehlen")
		get_tree().quit(1)
		return
	for i in 240:
		if world.get_all_players().size() >= 2:
			break
		await _wait(0.5)
	print("Probe: Client ist da")
	var player: PlayerCharacter = world.get_local_player()
	player.get_experience().request_dev("set_level", 10)
	var center := _ai_point(Vector3.ZERO)
	_ai_place(world, center + Vector3(0, 0, -2.3), center)
	await _wait(5.0)
	var boss := manager.spawn_free(&"banditenhauptmann", 10, Transform3D(Basis.IDENTITY, center))
	boss.get_boss().phase_changed.connect(func(index: int) -> void:
		print("Probe: Host Phasenwechsel → Phase %d, Host-Zeit=%.2f" % [index + 1, Network.host_time()]))
	await _wait(1.0)
	var players: Array = world.get_all_players()
	Combat.deal_damage(player, boss, 1.0, &"physisch")
	await _boss_wait_alive(players, 5.0)
	_helper_log("Host Phase 1", boss, center)
	_helper_enter_phase_2(manager, boss, player)
	await _helper_wait_count(center, players, 2, true, 3.0)
	_helper_log("Host Helfer erschienen", boss, center)
	await _boss_wait_alive(players, 8.0)
	_helper_log("Host Phase 2 nach 8 s", boss, center)
	# Wipe: Beide verlassen den Raum (der Client geht von selbst).
	var home := boss.get_ai().home
	_ai_place(world, home + Vector3(-1, 0, -26), home)
	await _boss_wait_alive(players, 5.0)
	_ai_place(world, home + Vector3(-4, 0, -38), home)
	var returned := await _boss_wait_state(boss, players, EnemyAi.State.RETURN, 10.0)
	_helper_log("Host Zurücklaufen (%s)" % returned, boss, center)
	await _helper_wait_count(center, players, 0, false, 3.0)
	_helper_log("Host Helfer verschwunden", boss, center)
	var reset := await _boss_wait_state(boss, players, EnemyAi.State.IDLE, 10.0)
	_helper_log("Host zurückgesetzt (%s)" % reset, boss, center)
	await _wait(6.0)
	get_tree().quit()


## Zwei-Instanzen-Probe (#95), Client: steht neben dem Host vor dem Boss,
## meldet, wann die Helfer bei ihm erscheinen und wann sie verschwinden
## (Host-Zeit), und fotografiert beides mit Overlay.
func _run_helper_probe_client() -> void:
	var world := await _await_world()
	if world == null:
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var player: PlayerCharacter = world.get_local_player()
	var overlays := world.find_children("*", "EnemyAiOverlay", true, false)
	var overlay: EnemyAiOverlay = overlays[0] as EnemyAiOverlay if not overlays.is_empty() else null
	player.get_experience().request_dev("set_level", 10)
	var center := _ai_point(Vector3.ZERO)
	_ai_place(world, center + Vector3(1.4, 0, -2.6), center)
	await _wait(2.0)
	get_viewport().warp_mouse(Vector2(get_viewport().get_visible_rect().size.x / 2.0, 60.0))
	if overlay != null:
		overlay.set_overlay_visible(true)
	var boss: Enemy = null
	for i in 240:
		boss = _boss_find()
		if boss != null:
			break
		await _wait(0.25)
	if boss == null:
		print("Probe: Client sieht keinen Boss")
		get_tree().quit(1)
		return
	boss.get_boss().phase_changed.connect(func(index: int) -> void:
		print("Probe: Client Phasenwechsel → Phase %d, Host-Zeit=%.2f" % [index + 1, Network.host_time()]))
	_helper_log("Client Boss gesehen", boss, center)
	var seen := await _helper_wait_count(center, [], 2, true, 60.0)
	_helper_log("Client Helfer erschienen (%s)" % seen, boss, center)
	await _wait(0.6)
	_use_side(boss, player, overlay, 1.5)
	if overlay != null:
		overlay.refresh()
	await _shot("helfer_client_phase2")
	_ai_player_camera(player)
	# Wipe: Raum verlassen; Zurücklaufen und Aufräumen kommen vom Host.
	var home := boss.get_ai().home
	await _wait(5.0)
	_ai_place(world, home + Vector3(1, 0, -26), home)
	await _wait(5.0)
	_ai_place(world, home + Vector3(4, 0, -38), home)
	var gone := await _helper_wait_count(center, [], 0, false, 20.0)
	_helper_log("Client Helfer verschwunden (%s)" % gone, boss, center)
	await _wait(0.4)
	_ai_overview(home + Vector3(0, 0, -16), 34.0, 20.0)
	if overlay != null:
		overlay.refresh()
	_helper_log("Client Wipe", boss, center)
	await _shot("helfer_client_wipe")
	await _ai_wait_state([boss], EnemyAi.State.IDLE, 10.0)
	_helper_log("Client zurückgesetzt", boss, center)
	await _wait(1.0)
	get_tree().quit()


# --- Boss-Lebensbalken (#75) ----------------------------------------------------

## Dateiname mit Fenstergröße: bossbalken_1280x720_<label>.
func _bar_name(label: String) -> String:
	var size := get_tree().root.size
	return "bossbalken_%dx%d_%s" % [size.x, size.y, label]


## Maus mitten ins Bild unterhalb der Balken (kein Tooltip im Foto).
func _bar_mouse() -> void:
	var rect := get_viewport().get_visible_rect().size
	get_viewport().warp_mouse(Vector2(rect.x * 0.5, rect.y * 0.62))


## Stand der Boss-Balken im eigenen HUD („Probe:“, mit Host-Zeit).
func _bar_log(label: String, hud: Hud) -> void:
	var parts: PackedStringArray = []
	for bar in hud.get_boss_bars():
		var cast := bar.get_node(^"%CastBar") as CastBar
		var auras := bar.get_node(^"%AuraBar") as AuraBar
		parts.append("%s %s (Zauber %s, Auren %d)" % [bar.get_name_text(), bar.get_percent_text(),
				"sichtbar" if cast.visible else "–", auras.get_child_count() if auras.visible else 0])
	var stack := hud.get_boss_bar_stack()
	print("Probe: %s – Host-Zeit=%.2f Balken=%s Anzahl=%d [%s] Breite=%.0f Fehlermeldungen-oben=%.0f" % [label,
			Network.host_time(), "sichtbar" if stack.visible else "weg", parts.size(), ", ".join(parts),
			stack.get_bar_width(), hud.get_error_messages().offset_top])


## seconds warten; der Host hält die Spieler dabei am Leben (Testwerkzeug).
## Prüft jedes Bild (feiner als _boss_wait_alive).
func _bar_alive(players: Array, seconds: float) -> void:
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < seconds * 1000.0:
		_bar_refill(players)
		await get_tree().process_frame


func _bar_refill(players: Array) -> void:
	if not Network.is_host():
		return
	for entry: Variant in players:
		var unit := entry as Unit if is_instance_valid(entry) else null
		if unit != null and not unit.is_dead():
			unit.get_stats().refill()


## Warten, bis das eigene HUD count Boss-Balken zeigt (true) oder limit um ist.
func _bar_wait(hud: Hud, count: int, players: Array, limit: float) -> bool:
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < limit * 1000.0:
		if hud.get_boss_bars().size() == count:
			return true
		_bar_refill(players)
		await get_tree().process_frame
	return hud.get_boss_bars().size() == count


## Host: Boss töten wie „Alle Gegner töten“ im Entwickler-Panel.
func _bar_kill(enemy: Enemy, killer: Unit) -> void:
	Combat.deal_damage(killer, enemy, enemy.get_stats().health, &"physisch")
	if not enemy.is_dead():
		enemy.get_stats().set_health(0.0)
	enemy.get_combat().check_death()


## Linksklick auf den ersten Boss-Balken (wie mit der Maus).
func _bar_click(hud: Hud) -> void:
	var bars := hud.get_boss_bars()
	if bars.is_empty():
		return
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	bars[0].gui_input.emit(click)


## Bildschirmfoto-Tour (#75): Banditenhauptmann auf der Wolfswiese. Leben,
## Kampfzeit (Wutanfall) und Tod setzt die Tour wie das Entwickler-Panel;
## Zauber, Auren und Wipe kommen aus den Daten bzw. der KI.
func _run_boss_bar_tour() -> void:
	var world := await _await_world()
	if world == null or not world.has_method(&"get_hud"):
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var manager := await _await_enemies()
	if manager == null:
		push_error("UiScreenshots: Gegner fehlen")
		get_tree().quit(1)
		return
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	player.get_experience().request_dev("set_level", 10)
	await _wait(0.5)
	hud.get_level_up_banner().visible = false
	var center := _ai_point(Vector3.ZERO)
	# Weit genug weg, dass der Boss den Spieler noch nicht bemerkt.
	_ai_place(world, center + Vector3(0, 0, -22), center)
	await _wait(4.0)
	_bar_mouse()
	var boss := manager.spawn_free(&"banditenhauptmann", 10, Transform3D(Basis.IDENTITY, center))
	if boss == null:
		push_error("UiScreenshots: Hauptmann nicht erzeugt")
		get_tree().quit(1)
		return
	var players: Array = [player]
	await _bar_alive(players, 1.5)
	# 1. Vor dem Kampf: kein Balken.
	_bar_log("Tour vor dem Kampf (KI %s)" % boss.get_ai().get_state_name(), hud)
	await _shot(_bar_name("1_kein_kampf"))
	# 2. Kampfbeginn: Balken mit Name und Prozent (73 %).
	_ai_place(world, center + Vector3(0, 0, -7), center)
	await _bar_alive(players, 0.3)
	Combat.deal_damage(player, boss, 1.0, &"physisch")
	await _bar_wait(hud, 1, players, 3.0)
	boss.get_stats().set_health(boss.get_stats().max_health * 0.73 - 1.0)
	await _bar_alive(players, 1.0)
	_bar_log("Tour Balken", hud)
	await _shot(_bar_name("2_balken"))
	# 3. Klick auf den Balken wählt den Boss (Zielrahmen links daneben).
	_bar_click(hud)
	await _bar_alive(players, 0.5)
	var target := player.get_targeting().target
	print("Probe: Tour Klick – Ziel=%s" % (target.get_unit_name() if target != null else "–"))
	await _shot(_bar_name("3_klick_ziel"))
	# 4. Zauberleiste des Bosses (Wuchtiger Hieb) unter dem Balken.
	var start := Time.get_ticks_msec()
	while _spell_casting(boss) == &"" and Time.get_ticks_msec() - start < 20000:
		await _bar_alive(players, 0.05)
	await _bar_alive(players, 0.5)
	_bar_log("Tour Zauberleiste (%s)" % _spell_casting(boss), hud)
	await _shot(_bar_name("4_zauberleiste"))
	# 5. Wutanfall: Kampfzeit auf über 240 s vorspulen.
	for i in 4:
		manager.request_dev("boss_time", 60.0)
	start = Time.get_ticks_msec()
	while boss.get_combat().get_stacks(&"boss_wutanfall") <= 0 and Time.get_ticks_msec() - start < 5000:
		await _bar_alive(players, 0.1)
	await _bar_alive(players, 0.6)
	_bar_log("Tour Wutanfall", hud)
	await _shot(_bar_name("5_wutanfall"))
	# 6. Zweiter Boss: zwei Balken, Fehlermeldung rückt unter den Stapel.
	var second := manager.spawn_free(&"banditenhauptmann", 10,
			Transform3D(Basis.IDENTITY, center + Vector3(4, 0, 0)))
	await _bar_alive(players, 0.5)
	Combat.deal_damage(player, second, 1.0, &"physisch")
	await _bar_wait(hud, 2, players, 3.0)
	await _bar_alive(players, 0.5)
	hud.show_error("Außer Reichweite")
	await _bar_alive(players, 0.3)
	_bar_log("Tour zwei Bosse", hud)
	await _shot(_bar_name("6_zwei_bosse_fehlermeldung"))
	# 7. Der zweite stirbt: sein Balken verschwindet sofort, der erste bleibt.
	_bar_kill(second, player)
	await _bar_wait(hud, 1, players, 2.0)
	await _bar_alive(players, 0.3)
	_bar_log("Tour zweiter Boss tot", hud)
	await _shot(_bar_name("7_zweiter_tot"))
	# 8. Wipe: an den Rand des Raums, dann hinaus. Der Boss läuft zurück.
	var home := boss.get_ai().home
	_ai_place(world, home + Vector3(0, 0, -26), home)
	await _bar_alive(players, 5.0)
	_bar_log("Tour am Rand", hud)
	_ai_place(world, home + Vector3(0, 0, -38), home)
	var gone := await _bar_wait(hud, 0, players, 6.0)
	await _bar_alive(players, 0.3)
	_bar_log("Tour Wipe (weg %s, KI %s)" % [gone, boss.get_ai().get_state_name()], hud)
	await _shot(_bar_name("8_wipe"))
	await _boss_wait_state(boss, players, EnemyAi.State.IDLE, 12.0)
	# 9. Neuer Kampf, dann Tod: Balken weg.
	_ai_place(world, home + Vector3(0, 0, -7), home)
	await _bar_alive(players, 1.0)
	Combat.deal_damage(player, boss, 1.0, &"physisch")
	await _bar_wait(hud, 1, players, 3.0)
	await _bar_alive(players, 1.0)
	_bar_log("Tour neuer Kampf", hud)
	_bar_kill(boss, player)
	gone = await _bar_wait(hud, 0, players, 2.0)
	await _bar_alive(players, 0.5)
	_bar_log("Tour Tod (weg %s)" % gone, hud)
	await _shot(_bar_name("9_tod"))
	get_tree().quit()


## Zwei-Instanzen-Probe (#75), Host: Sobald der Client da ist, erzeugt der
## Host den Hauptmann, greift ihn an und setzt ihn auf 73 %. Dann Wutanfall,
## Wipe (beide verlassen den Raum), neuer Kampf nur des Hosts (der Client
## bleibt draußen) und Tod. Gibt den eigenen Balken mit Host-Zeit aus.
func _run_boss_bar_probe_host() -> void:
	var world := await _await_world()
	var manager := await _await_enemies()
	if world == null or manager == null:
		push_error("UiScreenshots: Spielwelt oder Gegner fehlen")
		get_tree().quit(1)
		return
	for i in 240:
		if world.get_all_players().size() >= 2:
			break
		await _wait(0.5)
	print("Probe: Client ist da")
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	player.get_experience().request_dev("set_level", 10)
	var center := _ai_point(Vector3.ZERO)
	_ai_place(world, center + Vector3(0, 0, -7), center)
	await _wait(6.0)
	var boss := manager.spawn_free(&"banditenhauptmann", 10, Transform3D(Basis.IDENTITY, center))
	await _wait(1.0)
	var players: Array = world.get_all_players()
	_bar_log("Host vor dem Kampf", hud)
	Combat.deal_damage(player, boss, 1.0, &"physisch")
	await _bar_wait(hud, 1, players, 3.0)
	_bar_log("Host Kampfbeginn", hud)
	boss.get_stats().set_health(boss.get_stats().max_health * 0.73 - 1.0)
	for i in 4:
		await _bar_alive(players, 1.0)
		_bar_log("Host 73 %% (%d)" % i, hud)
	# Zauberleiste.
	var start := Time.get_ticks_msec()
	while _spell_casting(boss) == &"" and Time.get_ticks_msec() - start < 20000:
		await _bar_alive(players, 0.05)
	await _bar_alive(players, 0.5)
	_bar_log("Host Zauber %s" % _spell_casting(boss), hud)
	await _bar_alive(players, 3.0)
	# Wutanfall.
	for i in 4:
		manager.request_dev("boss_time", 60.0)
	start = Time.get_ticks_msec()
	while boss.get_combat().get_stacks(&"boss_wutanfall") <= 0 and Time.get_ticks_msec() - start < 5000:
		await _bar_alive(players, 0.1)
	_bar_log("Host Wutanfall", hud)
	await _bar_alive(players, 6.0)
	# Wipe: Host an den Rand und hinaus (der Client geht von selbst).
	var home := boss.get_ai().home
	_ai_place(world, home + Vector3(-1, 0, -26), home)
	await _bar_alive(players, 5.0)
	_ai_place(world, home + Vector3(-4, 0, -38), home)
	var gone := await _bar_wait(hud, 0, players, 10.0)
	_bar_log("Host Wipe (weg %s, KI %s)" % [gone, boss.get_ai().get_state_name()], hud)
	await _boss_wait_state(boss, players, EnemyAi.State.IDLE, 12.0)
	await _bar_alive(players, 3.0)
	# Neuer Kampf nur des Hosts; der Client steht draußen und sieht ihn trotzdem.
	_ai_place(world, home + Vector3(-1, 0, -7), home)
	await _bar_alive(players, 1.0)
	Combat.deal_damage(player, boss, 1.0, &"physisch")
	await _bar_wait(hud, 1, players, 3.0)
	_bar_log("Host neuer Kampf", hud)
	await _bar_alive(players, 5.0)
	_bar_kill(boss, player)
	gone = await _bar_wait(hud, 0, players, 3.0)
	_bar_log("Host Tod (weg %s)" % gone, hud)
	await _wait(6.0)
	get_tree().quit()


## Zwei-Instanzen-Probe (#75), Client: steht neben dem Host, fotografiert und
## protokolliert seinen eigenen Balken (Prozent, Zauber, Wutanfall), wählt
## den Boss per Klick, verlässt für den Wipe den Raum und sieht von draußen,
## wie der Balken beim neuen Kampf des Hosts kommt und beim Tod verschwindet.
func _run_boss_bar_probe_client() -> void:
	var world := await _await_world()
	if world == null:
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	player.get_experience().request_dev("set_level", 10)
	var center := _ai_point(Vector3.ZERO)
	_ai_place(world, center + Vector3(1.6, 0, -7.5), center)
	await _wait(2.0)
	_bar_mouse()
	var players: Array = []
	if not await _bar_wait(hud, 1, players, 120.0):
		print("Probe: Client sieht keinen Balken")
		get_tree().quit(1)
		return
	_bar_log("Client Balken erschienen", hud)
	var boss := hud.get_boss_bars()[0].get_unit() as Enemy
	# Gleicher Prozentwert wie beim Host (73 %, kommt über StatsSync).
	var start := Time.get_ticks_msec()
	while hud.get_boss_bars().size() == 1 and hud.get_boss_bars()[0].get_percent_text() != "73 %" \
			and Time.get_ticks_msec() - start < 5000:
		await get_tree().process_frame
	_bar_log("Client 73 %", hud)
	await _wait(0.5)
	await _shot(_bar_name("client_1_balken"))
	_bar_click(hud)
	await _wait(0.3)
	var target := player.get_targeting().target
	print("Probe: Client Klick – Ziel=%s" % (target.get_unit_name() if target != null else "–"))
	for i in 3:
		await _wait(1.0)
		_bar_log("Client 73 %% (%d)" % i, hud)
	# Zauberleiste.
	start = Time.get_ticks_msec()
	while is_instance_valid(boss) and _spell_casting(boss) == &"" and Time.get_ticks_msec() - start < 25000:
		await get_tree().process_frame
	await _wait(0.5)
	_bar_log("Client Zauber", hud)
	await _shot(_bar_name("client_2_zauberleiste"))
	# Wutanfall.
	start = Time.get_ticks_msec()
	while is_instance_valid(boss) and boss.get_combat().get_stacks(&"boss_wutanfall") <= 0 \
			and Time.get_ticks_msec() - start < 30000:
		await get_tree().process_frame
	await _wait(0.6)
	_bar_log("Client Wutanfall", hud)
	await _shot(_bar_name("client_3_wutanfall"))
	# Wipe: Raum verlassen; Zurücklaufen kommt vom Host.
	var home := boss.get_ai().home
	await _wait(2.0)
	_ai_place(world, home + Vector3(1, 0, -26), home)
	await _wait(5.0)
	_ai_place(world, home + Vector3(4, 0, -38), home)
	var gone := await _bar_wait(hud, 0, players, 12.0)
	_bar_log("Client Wipe (weg %s)" % gone, hud)
	await _wait(0.3)
	await _shot(_bar_name("client_4_wipe"))
	# Neuer Kampf des Hosts: Der Client steht draußen und sieht den Balken.
	var again := await _bar_wait(hud, 1, players, 40.0)
	_bar_log("Client neuer Kampf von draußen (%s)" % again, hud)
	await _wait(0.5)
	await _shot(_bar_name("client_5_neuer_kampf_von_draussen"))
	gone = await _bar_wait(hud, 0, players, 15.0)
	_bar_log("Client Tod (weg %s)" % gone, hud)
	await _wait(0.5)
	await _shot(_bar_name("client_6_tod"))
	await _wait(1.0)
	get_tree().quit()


# --- Zielrahmen (#100) ---------------------------------------------------------

## Dateiname mit Fenstergröße: zielrahmen_1280x720_<label>.
func _frame_name(label: String) -> String:
	var size := get_tree().root.size
	return "zielrahmen_%dx%d_%s" % [size.x, size.y, label]


## Texte und Maße des eigenen Zielrahmens im Log („Probe:“): Name (Text,
## Breite, gekürzt), Rang, Stufe, rechte Kante der Kopfzeile, Bedrohung,
## Rahmen und Boss-Balken (Überlappung, Nebenbefund aus #100).
func _frame_log(label: String, hud: Hud) -> void:
	var frame := hud.get_target_frame()
	var header := frame.get_node(^"%Header") as Control
	var name_label := frame.get_node(^"%NameLabel") as Label
	var threat := frame.get_node(^"%ThreatLabel") as Label
	var right := 0.0
	for child in header.get_children():
		var part := child as Control
		if part != null and part.visible:
			right = maxf(right, part.position.x + part.size.x)
	var name_width := name_label.get_theme_font(&"font").get_string_size(name_label.text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, name_label.get_theme_font_size(&"font_size")).x
	var rank := frame.get_node(^"%RankLabel") as Label
	var stack := hud.get_boss_bar_stack()
	var frame_rect := frame.get_global_rect()
	var bar_rect := stack.get_global_rect() if stack.visible else Rect2()
	print(("Probe: %s – Ziel %s, Name „%s“ (%.0f px, braucht %.0f, gekürzt %s), Rang %s, Stufe %s, "
			+ "Kopfzeile bis %.0f von %.0f · Bedrohung „%s“ (%s, Zeile %.0f × %.0f) · Rahmen %s · "
			+ "Boss-Balken %s · Überlappung %s") % [label, "sichtbar" if frame.visible else "weg",
			name_label.text, name_label.size.x, name_width, "ja" if name_width > name_label.size.x + 0.5 else "nein",
			rank.text if (frame.get_node(^"%RankBadge") as Control).visible else "–",
			(frame.get_node(^"%LevelLabel") as Label).text, right, header.size.x, threat.text,
			threat.theme_type_variation, threat.size.x, threat.size.y, frame_rect,
			str(bar_rect) if stack.visible else "–",
			"JA" if stack.visible and frame.visible and bar_rect.intersects(frame_rect) else "nein"])


## Lebender Gegner des Typs höchstens 8 m von near (Host und Client); die
## Startzone hat eigene Grizzlys, die nicht gemeint sind.
func _frame_find(enemy_id: StringName, near: Vector3) -> Enemy:
	for node in get_tree().get_nodes_in_group(Unit.GROUP):
		var enemy := node as Enemy
		if enemy != null and enemy.enemy_id == enemy_id and not enemy.is_dead() \
				and enemy.global_position.distance_to(near) <= 8.0:
			return enemy
	return null


## Warten, bis die Bedrohungszeile des eigenen Zielrahmens text enthält.
func _frame_wait_threat(hud: Hud, text: String, players: Array, limit: float) -> bool:
	var label := hud.get_target_frame().get_node(^"%ThreatLabel") as Label
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < limit * 1000.0:
		if label.text.contains(text):
			return true
		_bar_refill(players)
		await get_tree().process_frame
	return label.text.contains(text)


## Spielername mit 16 Zeichen, nur lokal für das Bild: auch im eigenen
## Eintrag der Spielerliste, sonst setzt setup_from_info ihn zurück.
func _frame_rename(player: PlayerCharacter) -> void:
	var info := Network.get_player(player.peer_id)
	if info != null:
		info.display_name = FRAME_LONG_NAME
	player.display_name = FRAME_LONG_NAME


## Host: Gegner erzeugen, angreifen (eigene Figur auf der Liste) und wählen.
func _frame_engage(manager: EnemySpawnManager, player: PlayerCharacter, enemy_id: StringName,
		at: Vector3) -> Enemy:
	var enemy := manager.spawn_free(enemy_id, 10, Transform3D(Basis.IDENTITY, at))
	if enemy == null:
		return null
	await _bar_alive([player], 0.3)
	Combat.deal_damage(player, enemy, 1.0, &"physisch")
	player.get_targeting().select(enemy)
	return enemy


## Bildschirmfoto-Tour (#100): Zielrahmen mit Boss, Elite, Selten, normalem
## Gegner ohne Bedrohung und Spieler als Ziel. Kampfzeit und Tod setzt die
## Tour wie das Entwickler-Panel.
func _run_frame_tour() -> void:
	var world := await _await_world()
	if world == null or not world.has_method(&"get_hud"):
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var manager := await _await_enemies()
	if manager == null:
		push_error("UiScreenshots: Gegner fehlen")
		get_tree().quit(1)
		return
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	var players: Array = [player]
	player.get_experience().request_dev("set_level", 10)
	await _wait(0.5)
	hud.get_level_up_banner().visible = false
	var center := _ai_point(Vector3.ZERO)
	_ai_place(world, center + Vector3(0, 0, -7), center)
	await _wait(4.0)
	_bar_mouse()
	# 1. Boss mit „greift Euch an“ und Zauberleiste (Wuchtiger Hieb).
	var boss := await _frame_engage(manager, player, &"banditenhauptmann", center)
	if boss == null:
		push_error("UiScreenshots: Hauptmann nicht erzeugt")
		get_tree().quit(1)
		return
	await _frame_wait_threat(hud, "greift Euch an", players, 5.0)
	var start := Time.get_ticks_msec()
	while _spell_casting(boss) == &"" and Time.get_ticks_msec() - start < 20000:
		await _bar_alive(players, 0.05)
	await _bar_alive(players, 0.4)
	_frame_log("Tour Boss Zauber (%s)" % _spell_casting(boss), hud)
	await _shot(_frame_name("1_boss_aggro"))
	# 2. Wutanfall: Aura des Bosses unter der Bedrohungszeile.
	for i in 4:
		manager.request_dev("boss_time", 60.0)
	start = Time.get_ticks_msec()
	while boss.get_combat().get_stacks(&"boss_wutanfall") <= 0 and Time.get_ticks_msec() - start < 5000:
		await _bar_alive(players, 0.1)
	await _bar_alive(players, 0.6)
	_frame_log("Tour Boss Wutanfall", hud)
	await _shot(_frame_name("2_boss_wutanfall"))
	_bar_kill(boss, player)
	await _bar_alive(players, 1.0)
	# 3. und 4. Elite und Selten mit Bedrohung.
	for entry: Array in [[&"grizzly_alt", "3_elite"], [&"grauschnauze", "4_selten"]]:
		var enemy := await _frame_engage(manager, player, entry[0], center + Vector3(2, 0, -2))
		if enemy == null:
			continue
		await _frame_wait_threat(hud, "greift Euch an", players, 5.0)
		await _bar_alive(players, 0.6)
		_frame_log("Tour %s" % entry[1], hud)
		await _shot(_frame_name(String(entry[1])))
		_bar_kill(enemy, player)
		await _bar_alive(players, 1.0)
	# 5. Normaler Gegner ohne Bedrohung (weit weg, hat den Spieler nicht bemerkt).
	var archer := manager.spawn_free(&"banditenschuetze", 10,
			Transform3D(Basis.IDENTITY, center + Vector3(0, 0, 18)))
	await _bar_alive(players, 0.5)
	if archer != null:
		player.get_targeting().select(archer)
		await _bar_alive(players, 0.6)
		_frame_log("Tour normal ohne Bedrohung", hud)
		await _shot(_frame_name("5_normal_ohne_bedrohung"))
	# 6. Spieler als Ziel: längster erlaubter Name (nur für das Bild, lokal).
	_frame_rename(player)
	player.get_targeting().select(player)
	hud.get_target_frame().refresh()
	await _bar_alive(players, 0.6)
	_frame_log("Tour Spieler als Ziel", hud)
	await _shot(_frame_name("6_spieler_ziel"))
	get_tree().quit()


## Zwei-Instanzen-Probe (#100), Host: Sobald der Client da ist, erzeugt der
## Host den Hauptmann, beide stehen auf der Liste, der Client bekommt mehr
## Bedrohung (er hat die Aufmerksamkeit), der Host knapp darunter (gelb) und
## fotografiert seine eigene Anzeige. Danach dasselbe mit dem Alten Grizzly.
func _run_frame_probe_host() -> void:
	var world := await _await_world()
	var manager := await _await_enemies()
	if world == null or manager == null:
		push_error("UiScreenshots: Spielwelt oder Gegner fehlen")
		get_tree().quit(1)
		return
	for i in 240:
		if world.get_all_players().size() >= 2:
			break
		await _wait(0.5)
	print("Probe: Client ist da")
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	player.get_experience().request_dev("set_level", 10)
	var center := _ai_point(Vector3.ZERO)
	_ai_place(world, center + Vector3(-1.5, 0, -4), center)
	await _wait(6.0)
	hud.get_level_up_banner().visible = false
	_bar_mouse()
	var players: Array = world.get_all_players()
	var client: PlayerCharacter = null
	for other: PlayerCharacter in players:
		if other != player:
			client = other
	for entry: Array in [[&"banditenhauptmann", "host_1_boss", center],
			[&"grizzly_alt", "host_2_elite", center + Vector3(3, 0, -1)]]:
		var enemy := await _frame_engage(manager, player, entry[0], entry[2])
		if enemy == null:
			continue
		# Der Client hat die Aufmerksamkeit (viel Bedrohung), der Host knapp darunter.
		if client != null:
			enemy.get_combat().add_threat(client, 5000.0)
		await _bar_alive(players, 0.5)
		enemy.get_combat().add_threat(player, 4500.0)
		await _bar_alive(players, 1.5)
		_frame_log("Host %s" % entry[1], hud)
		await _shot(_frame_name(String(entry[1])))
		# Zeit für die Bilder des Clients.
		await _bar_alive(players, 12.0)
		_bar_kill(enemy, player)
		await _bar_alive(players, 2.0)
	await _bar_alive(players, 15.0)
	get_tree().quit()


## Zwei-Instanzen-Probe (#100), Client: wählt den Hauptmann bzw. den Grizzly,
## wartet auf „greift Euch an“ (übertragener threat_state) und fotografiert,
## dann den Host als Ziel (Name lokal auf 16 Zeichen, nur für das Bild).
func _run_frame_probe_client() -> void:
	var world := await _await_world()
	if world == null:
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	var center := _ai_point(Vector3.ZERO)
	_ai_place(world, center + Vector3(1.5, 0, -4), center)
	await _wait(2.0)
	_bar_mouse()
	var none: Array = []
	for entry: Array in [[&"banditenhauptmann", "client_1_boss_aggro", center],
			[&"grizzly_alt", "client_2_elite_aggro", center + Vector3(3, 0, -1)]]:
		var enemy: Enemy = null
		var start := Time.get_ticks_msec()
		while enemy == null and Time.get_ticks_msec() - start < 120000:
			enemy = _frame_find(entry[0], entry[2])
			await get_tree().process_frame
		if enemy == null:
			print("Probe: Client sieht %s nicht" % entry[0])
			continue
		player.get_targeting().select(enemy)
		var ok: bool = await _frame_wait_threat(hud, "greift Euch an", none, 10.0)
		await _wait(0.5)
		_frame_log("Client %s (rot %s)" % [entry[1], ok], hud)
		if is_instance_valid(enemy):
			print("Probe: Client %s – übertragene Liste %s, eigene Figur %s" % [entry[1],
					enemy.get_combat().threat_state, player.get_path()])
		await _shot(_frame_name(String(entry[1])))
		# Warten, bis der Host ihn tötet.
		start = Time.get_ticks_msec()
		while is_instance_valid(enemy) and not enemy.is_dead() and Time.get_ticks_msec() - start < 30000:
			await get_tree().process_frame
	# Der Host als Ziel (Spielername mit 16 Zeichen, nur lokal für das Bild).
	for other: PlayerCharacter in world.get_all_players():
		if other != player:
			_frame_rename(other)
			player.get_targeting().select(other)
			hud.get_target_frame().refresh()
			await _wait(0.6)
			_frame_log("Client Spieler als Ziel", hud)
			await _shot(_frame_name("client_3_spieler_ziel"))
			break
	await _wait(1.0)
	get_tree().quit()


# --- Beute (#38) -----------------------------------------------------------------

## Dateiname mit Fenstergröße: beute_1280x720_<label>.
func _loot_name(label: String) -> String:
	var size := get_tree().root.size
	return "beute_%dx%d_%s" % [size.x, size.y, label]


## Stand der eigenen Beute im Log („Probe:“): Leichen mit eigener Beute,
## Glitzern in der Szene (nur eigenes), Geld und Gegenstände im Inventar,
## auf dem Host zusätzlich die Beute je Peer und die Restzeit der Leiche.
func _loot_log(label: String, world: Node, corpse: Unit = null) -> void:
	var player: PlayerCharacter = world.get_local_player()
	var loot := player.get_loot()
	var sparkles := 0
	for node in get_tree().get_nodes_in_group(Unit.GROUP):
		if (node as Node).get_node_or_null(^"LootSparkle") != null:
			sparkles += 1
	var inventory: Inventory = world.get_local_inventory()
	var items: PackedStringArray = []
	for container in inventory.get_container_count():
		for index in inventory.get_container_size(container):
			var slot := inventory.get_slot(container, index)
			if not slot.is_empty() and slot["id"] != &"zahn_zerbrochen":
				items.append("%s ×%d" % [slot["id"], slot["count"]])
	var host_side := ""
	if Network.is_host() and corpse != null and is_instance_valid(corpse):
		var service: LootService = world.get_loot_service()
		var corpse_loot := service.get_corpse_loot(corpse.get_path())
		var peers: PackedStringArray = []
		if corpse_loot != null:
			for peer in corpse_loot.get_peers():
				var entries: PackedStringArray = []
				for entry in corpse_loot.get_items(peer):
					entries.append("%s ×%d" % [entry["id"], entry["count"]])
				peers.append("Peer %d: %d Kupfer [%s]" % [peer, corpse_loot.get_money(peer), ", ".join(entries)])
		host_side = " · Host: Leiche %s, Restzeit %.0f s" % ["; ".join(peers) if not peers.is_empty() else "leer",
				corpse.get_combat().get_corpse_time_left()]
	print("Probe: %s – Leichen mit eigener Beute %d, Glitzern in der Szene %d, Geld %s, Taschen [%s]%s" % [label,
			loot.get_lootable_corpses().size(), sparkles, ItemInfo.money_text(inventory.money),
			", ".join(items), host_side])


## Eigene Meldungen der Beute auch in der Konsole ausgeben.
func _loot_watch(player: PlayerCharacter) -> void:
	var loot := player.get_loot()
	loot.loot_received.connect(func(items: Array, money: int) -> void:
		for line in GameWorld.loot_messages(items, money):
			print("Probe: Log „%s“" % line))
	loot.loot_failed.connect(func(message: String) -> void: print("Probe: Meldung „%s“" % message))
	loot.loot_state_changed.connect(func(path: NodePath, has_loot: bool) -> void:
		print("Probe: Glitzern %s für %s" % ["an" if has_loot else "aus", path]))


## Wie ein Rechtsklick auf die Leiche: Position auf dem Bildschirm über PlayerInput.
func _loot_right_click(player: PlayerCharacter, corpse: Unit) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null or corpse == null or not is_instance_valid(corpse):
		return false
	var at := camera.unproject_position(corpse.global_position + Vector3.UP * 0.9)
	var input := player.get_node(^"PlayerInput") as PlayerInput
	var used: bool = input._try_loot_at(at)
	print("Probe: Rechtsklick auf %s bei %s – %s" % [corpse.get_unit_name(), at,
			"geplündert" if used else "nicht getroffen"])
	return used


## Host: Gegner erzeugen und durch den Spieler töten (Beute wie bei einem Kill).
func _loot_kill(manager: EnemySpawnManager, player: PlayerCharacter, enemy_id: StringName, level: int,
		at: Vector3) -> Enemy:
	var enemy := manager.spawn_free(enemy_id, level, Transform3D(Basis.IDENTITY, at))
	if enemy == null:
		return null
	await _bar_alive([player], 0.4)
	_bar_kill(enemy, player)
	await _bar_alive([player], 0.6)
	return enemy


## Inventar mit vollen Stapeln Plunder füllen (wie im Entwickler-Panel).
func _loot_fill(inventory: Inventory) -> void:
	var stack := ItemInfo.stack_size(&"zahn_zerbrochen")
	while inventory.get_free_slots() > 0 \
			and inventory.add_item(&"zahn_zerbrochen", stack) == Inventory.AddResult.ADDED:
		pass


## Bildschirmfoto-Tour (#38): Glitzern, Plündern mit Log, volles Inventar,
## Boss-Beute.
func _run_loot_tour() -> void:
	var world := await _await_world()
	var manager := await _await_enemies()
	if world == null or manager == null:
		push_error("UiScreenshots: Spielwelt oder Gegner fehlen")
		get_tree().quit(1)
		return
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	var players: Array = [player]
	var input := player.get_node(^"PlayerInput") as PlayerInput
	_loot_watch(player)
	player.get_experience().request_dev("set_level", 3)
	await _wait(0.5)
	hud.get_level_up_banner().visible = false
	var center := _ai_point(Vector3(0, 0, 12))
	_ai_place(world, center + Vector3(1.6, 0, -3.4), center + Vector3(1.6, 0, 4))
	await _bar_alive(players, 3.0)
	_bar_mouse()
	# 1. Bandit getötet: Leiche glitzert (Beute für die eigene Figur).
	var bandit := await _loot_kill(manager, player, &"bandit", 3, center)
	await _bar_alive(players, 1.0)
	_loot_log("Tour Bandit tot", world, bandit)
	await _shot(_loot_name("1_glitzern"))
	# 2. Rechtsklick plündert alles: Log mit Beute und Geld, Glitzern weg.
	_loot_right_click(player, bandit)
	await _bar_alive(players, 1.0)
	_loot_log("Tour Bandit geplündert", world, bandit)
	await _shot(_loot_name("2_gepluendert_log"))
	# 3. Volles Inventar: Wolf mit Beute, Taste F, Meldung, glitzert weiter.
	var inventory: Inventory = world.get_local_inventory()
	_loot_fill(inventory)
	var wolf: Enemy = null
	for i in 10:
		wolf = await _loot_kill(manager, player, &"wolf_jung", 3, center + Vector3(-0.6, 0, 0.8))
		if wolf != null and player.get_loot().has_loot_on(wolf):
			break
	input._interact()
	await _bar_alive(players, 0.4)
	_loot_log("Tour Wolf, Inventar voll", world, wolf)
	await _shot(_loot_name("3_inventar_voll"))
	inventory.clear()
	input._interact()
	await _bar_alive(players, 1.0)
	_loot_log("Tour Wolf nach Platz", world, wolf)
	# 4. Boss: garantiert seltene Beute, Geld, mehrere Zeilen im Log.
	player.get_experience().request_dev("set_level", 10)
	await _bar_alive(players, 0.5)
	hud.get_level_up_banner().visible = false
	var boss := await _loot_kill(manager, player, &"banditenhauptmann", 10, center + Vector3(-1.0, 0, 0.5))
	await _bar_alive(players, 0.8)
	_loot_log("Tour Boss tot", world, boss)
	await _shot(_loot_name("4_boss_glitzern"))
	_loot_right_click(player, boss)
	hud.open_window(&"bags")
	await _bar_alive(players, 1.0)
	_loot_log("Tour Boss geplündert", world, boss)
	await _shot(_loot_name("5_boss_beute_taschen"))
	get_tree().quit()


## Zwei-Instanzen-Probe (#38), Host: tötet einen Banditen, sobald der Client
## da ist; beide haben getrennte Beute. Wartet, bis der Client geplündert hat,
## plündert dann selbst und gibt die Leichenzeit aus.
func _run_loot_probe_host() -> void:
	var world := await _await_world()
	var manager := await _await_enemies()
	if world == null or manager == null:
		push_error("UiScreenshots: Spielwelt oder Gegner fehlen")
		get_tree().quit(1)
		return
	for i in 240:
		if world.get_all_players().size() >= 2:
			break
		await _wait(0.5)
	print("Probe: Client ist da")
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	_loot_watch(player)
	var center := _ai_point(Vector3(0, 0, 12))
	_ai_place(world, center + Vector3(1.6, 0, -3.4), center + Vector3(1.6, 0, 4))
	await _wait(6.0)
	hud.get_level_up_banner().visible = false
	_bar_mouse()
	var players: Array = world.get_all_players()
	var client: PlayerCharacter = null
	for other: PlayerCharacter in players:
		if other != player:
			client = other
	var bandit := await _loot_kill(manager, player, &"bandit", 3, center)
	var service: LootService = world.get_loot_service()
	var corpse_loot := service.get_corpse_loot(bandit.get_path()) if bandit != null else null
	print("Probe: Host – Bandit tot, Peers mit Beute %s, Client-Abstand %.1f m" % [
			corpse_loot.get_peers() if corpse_loot != null else [],
			client.global_position.distance_to(bandit.global_position) if client != null else -1.0])
	await _bar_alive(players, 1.0)
	_loot_log("Host Bandit tot", world, bandit)
	await _shot(_loot_name("host_1_glitzern"))
	# Warten, bis der Client seine Beute genommen hat.
	var start := Time.get_ticks_msec()
	while corpse_loot != null and client != null and corpse_loot.has_loot_for(client.peer_id) \
			and Time.get_ticks_msec() - start < 60000:
		await _bar_alive(players, 0.2)
	_loot_log("Host nach dem Plündern des Clients", world, bandit)
	await _shot(_loot_name("host_2_client_hat_gepluendert"))
	_loot_right_click(player, bandit)
	await _bar_alive(players, 1.0)
	_loot_log("Host selbst geplündert", world, bandit)
	await _shot(_loot_name("host_3_gepluendert_log"))
	# Zeit für die letzten Bilder des Clients.
	await _bar_alive(players, 8.0)
	get_tree().quit()


## Zwei-Instanzen-Probe (#38), Client: stellt sich neben den Host, wartet auf
## eigene Beute (Glitzern), plündert per Rechtsklick und fotografiert.
func _run_loot_probe_client() -> void:
	var world := await _await_world()
	if world == null:
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var player: PlayerCharacter = world.get_local_player()
	_loot_watch(player)
	var center := _ai_point(Vector3(0, 0, 12))
	_ai_place(world, center + Vector3(-1.6, 0, -3.4), center + Vector3(-1.6, 0, 4))
	await _wait(2.0)
	_bar_mouse()
	var loot := player.get_loot()
	var start := Time.get_ticks_msec()
	while is_instance_valid(loot) and loot.get_lootable_corpses().is_empty() \
			and Time.get_ticks_msec() - start < 120000:
		await get_tree().process_frame
	if not is_instance_valid(loot) or loot.get_lootable_corpses().is_empty():
		print("Probe: Client hat keine Beute bekommen")
		await _shot(_loot_name("client_1_ohne_beute"))
		get_tree().quit()
		return
	var corpse := loot.get_lootable_corpses()[0]
	await _wait(1.0)
	_loot_log("Client Leiche mit eigener Beute", world, corpse)
	await _shot(_loot_name("client_1_glitzern"))
	_loot_right_click(player, corpse)
	await _wait(1.2)
	_loot_log("Client geplündert", world, corpse)
	await _shot(_loot_name("client_2_gepluendert_log"))
	# Der Host plündert danach; das ändert beim Client nichts mehr.
	await _wait(6.0)
	_loot_log("Client nach dem Host", world, corpse if is_instance_valid(corpse) else null)
	await _shot(_loot_name("client_3_nach_host"))
	get_tree().quit()


# --- NPCs (#28) --------------------------------------------------------------------

## Dateiname mit Fenstergröße: npc_1280x720_<label>.
func _npc_name(label: String) -> String:
	var size := get_tree().root.size
	return "npc_%dx%d_%s" % [size.x, size.y, label]


## Den NPC npc_id suchen; wartet bis zu limit Sekunden (Clients bekommen ihn
## vom Host über den UnitSpawner).
func _npc_find(npc_id: StringName, limit := 20.0) -> Npc:
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < limit * 1000.0:
		for node in get_tree().get_nodes_in_group(Unit.GROUP):
			var npc := node as Npc
			if npc != null and npc.npc_id == npc_id and npc.is_inside_tree():
				return npc
		await _wait(0.2)
	return null


## Waagerechte Blickrichtung des NPCs (Modelle blicken nach -Z).
func _npc_forward(npc: Npc) -> Vector3:
	var forward := -npc.global_basis.z
	forward.y = 0.0
	return forward.normalized() if forward.length() > 0.01 else Vector3.FORWARD


## Eigene Figur vor den NPC stellen (side: 1 rechts, -1 links, 0 genau davor),
## mit Blick auf ihn. look_shift > 0 blickt etwas links am NPC vorbei, damit
## die eigene Figur ihn im Bild nicht verdeckt.
func _npc_place(world: Node, npc: Npc, distance: float, side: float, look_shift := 0.0) -> void:
	var forward := _npc_forward(npc)
	var right := forward.cross(Vector3.UP)
	var offset := (forward * (1.0 - absf(side)) + right * side).normalized() * distance
	var at := npc.global_position + offset
	at.y = npc.global_position.y
	var view := (npc.global_position - at).normalized()
	_ai_place(world, at, npc.global_position - view.cross(Vector3.UP) * look_shift)


## Bildschirmposition des NPCs (Brusthöhe).
func _npc_screen(npc: Npc) -> Vector2:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return Vector2.ZERO
	return camera.unproject_position(npc.global_position + Vector3.UP * 1.0)


## Maus auf den NPC. Der echte Mauszeiger fehlt im Viewport-Bild; deshalb
## zeigt ein Bild aus dem Theme (MouseCursor/<form>_32 bzw. _48) an der
## Mausposition, welcher Zeiger gerade gesetzt ist. Nur dieses Werkzeug.
func _npc_mouse_on(npc: Npc, input: PlayerInput) -> void:
	var at := _npc_screen(npc)
	get_viewport().warp_mouse(at)
	for i in 4:
		await get_tree().process_frame
	# Ohne Fokus (zweites Fenster) kommt die Mausbewegung nicht immer an; dann
	# zeigt das Bild den Zeiger, den PlayerInput für den NPC setzen würde.
	var shape := input.get_world_cursor()
	if shape == &"standard":
		shape = input.cursor_for(npc)
		print("Probe: Zeiger aus cursor_for (Fenster ohne Fokus): %s" % shape)
	_npc_cursor_overlay(shape, at)


func _npc_cursor_overlay(shape: StringName, at: Vector2) -> void:
	var layer := get_tree().root.get_node_or_null(^"NpcZeigerFoto") as CanvasLayer
	if layer == null:
		layer = CanvasLayer.new()
		layer.name = "NpcZeigerFoto"
		layer.layer = 128
		get_tree().root.add_child(layer)
		var new_rect := TextureRect.new()
		new_rect.name = "Zeiger"
		new_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(new_rect)
	var rect := layer.get_node(^"Zeiger") as TextureRect
	var theme := ThemeDB.get_project_theme()
	var large := get_tree().root.size.y >= theme.get_constant(&"large_from_height", MouseCursors.THEME_TYPE)
	var suffix := "_48" if large else "_32"
	var icon_name := StringName(String(shape) + suffix)
	if not theme.has_icon(icon_name, MouseCursors.THEME_TYPE):
		layer.visible = false
		return
	var hotspot := float(theme.get_constant(StringName("hotspot" + suffix), MouseCursors.THEME_TYPE))
	rect.texture = theme.get_icon(icon_name, MouseCursors.THEME_TYPE)
	rect.position = at - Vector2(hotspot, hotspot)
	layer.visible = true


func _npc_cursor_hide() -> void:
	var layer := get_tree().root.get_node_or_null(^"NpcZeigerFoto") as CanvasLayer
	if layer != null:
		layer.visible = false


## Stand von NPC und eigenem Dialog im Log („Probe:“).
func _npc_log(label: String, world: Node, npc: Npc) -> void:
	var player: PlayerCharacter = world.get_local_player()
	var interaction := player.get_interaction()
	var hud: Hud = world.get_hud()
	var dialog := hud.get_npc_dialog()
	var dialog_text := ""
	if interaction.is_talking():
		dialog_text = " · Dialog „%s“ Seite %s, Antworten [%s]" % [dialog.get_title_text(), dialog.get_page(),
				" | ".join(dialog.get_button_texts())]
	var host_side := ""
	if Network.is_host():
		host_side = " · Host: Gesprächspartner %s, Blick zu Peer %d, beschäftigt %s" % [npc.get_talker_peers(),
				npc.get_face_peer(), npc.busy]
	print("Probe: %s – Peer %d, Abstand %.1f m, NPC-Drehung %.0f°, Dialog %s%s%s" % [label,
			Network.get_local_peer_id(), player.global_position.distance_to(npc.global_position),
			rad_to_deg(npc.rotation.y), "offen" if interaction.is_talking() else "zu", dialog_text, host_side])


## Eigene Meldungen der Interaktion auch in der Konsole ausgeben.
func _npc_watch(player: PlayerCharacter) -> void:
	var interaction := player.get_interaction()
	interaction.interact_failed.connect(func(message: String) -> void:
		print("Probe: Meldung „%s“" % message))
	interaction.dialog_opened.connect(func(npc: Npc) -> void:
		print("Probe: Dialog geöffnet mit %s" % npc.get_unit_name()))
	interaction.dialog_closed.connect(func(_npc: Npc) -> void:
		print("Probe: Dialog geschlossen"))


## Wie ein Rechtsklick auf den NPC (über PlayerInput).
func _npc_right_click(player: PlayerCharacter, npc: Npc) -> bool:
	var input := player.get_node(^"PlayerInput") as PlayerInput
	var at := _npc_screen(npc)
	var hit: bool = input._try_talk_at(at)
	print("Probe: Rechtsklick auf %s bei %s – %s" % [npc.get_unit_name(), at,
			"getroffen" if hit else "nicht getroffen"])
	return hit


## Bildschirmfoto-Tour (#28): Plakette mit Titel und Zeiger „Sprechen“,
## „Außer Reichweite.“, Dialog mit Antworten und Platzhaltern, Verabschieden.
func _run_npc_tour() -> void:
	var world := await _await_world()
	if world == null:
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var npc := await _npc_find(&"dorfbewohnerin")
	if npc == null:
		push_error("UiScreenshots: NPC dorfbewohnerin nicht gefunden")
		get_tree().quit(1)
		return
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	var players: Array = [player]
	var input := player.get_node(^"PlayerInput") as PlayerInput
	_npc_watch(player)
	var rng := RandomNumberGenerator.new()
	rng.seed = 28
	hud.get_npc_dialog().set_rng(rng)
	# 1. Aus 9 m: Plakette mit Name und Titel, Zeiger „Sprechen“ über dem NPC.
	_npc_place(world, npc, 9.0, 0.0)
	await _bar_alive(players, 3.0)
	hud.get_level_up_banner().visible = false
	await _npc_mouse_on(npc, input)
	print("Probe: Zeiger über dem NPC: %s" % input.get_world_cursor())
	_npc_log("Tour 9 m vor dem NPC", world, npc)
	await _shot(_npc_name("1_plakette_titel_zeiger"))
	# 2. Rechtsklick aus 9 m: „Außer Reichweite.“
	_npc_right_click(player, npc)
	await _bar_alive(players, 0.3)
	_npc_log("Tour Rechtsklick aus 9 m", world, npc)
	await _shot(_npc_name("2_ausser_reichweite"))
	# 3. Von der Seite nah heran: Dialog auf der Startseite, NPC dreht sich.
	_npc_cursor_hide()
	_npc_place(world, npc, 4.0, 0.8, 1.6)
	await _bar_alive(players, 2.5)
	_npc_right_click(player, npc)
	await _bar_alive(players, 1.0)
	_bar_mouse()
	_npc_log("Tour Dialog Startseite", world, npc)
	await _shot(_npc_name("3_dialog_start"))
	# 4. Antwort mit {name} im Text.
	hud.get_npc_dialog().choose_text("Was gibt es Neues im Dorf?")
	await _bar_alive(players, 0.3)
	_npc_log("Tour Seite Neuigkeiten", world, npc)
	await _shot(_npc_name("4_neuigkeiten"))
	# 5. Antwort mit {klasse} im Text.
	hud.get_npc_dialog().choose_text("Und die Banditen?")
	await _bar_alive(players, 0.3)
	_npc_log("Tour Seite Banditen", world, npc)
	await _shot(_npc_name("5_banditen"))
	# 6. „Auf Wiedersehen.“ schließt; der NPC dreht sich zurück.
	hud.get_npc_dialog().choose_text(NpcDialog.GOODBYE_TEXT)
	await _bar_alive(players, 1.5)
	_npc_log("Tour verabschiedet", world, npc)
	await _shot(_npc_name("6_verabschiedet"))
	get_tree().quit()


## Zwei-Instanzen-Probe (#28), Host: spricht die Dorfbewohnerin an, sobald der
## Client da ist; danach spricht der Client sie an und sie dreht sich zu ihm.
## Gibt den Stand aus, bis der Client außer Reichweite ist.
func _run_npc_probe_host() -> void:
	var world := await _await_world()
	if world == null:
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	for i in 240:
		if world.get_all_players().size() >= 2:
			break
		await _wait(0.5)
	print("Probe: Client ist da")
	var npc := await _npc_find(&"dorfbewohnerin")
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	var players: Array = world.get_all_players()
	_npc_watch(player)
	_npc_place(world, npc, 4.0, 0.8, 1.6)
	await _bar_alive(players, 3.0)
	hud.get_level_up_banner().visible = false
	_npc_right_click(player, npc)
	await _bar_alive(players, 1.0)
	_bar_mouse()
	_npc_log("Host spricht", world, npc)
	await _shot(_npc_name("host_1_dialog"))
	# Warten, bis der Client ebenfalls spricht (zwei Gesprächspartner).
	var start := Time.get_ticks_msec()
	while npc.get_talker_peers().size() < 2 and Time.get_ticks_msec() - start < 60000:
		await _bar_alive(players, 0.2)
	await _bar_alive(players, 1.0)
	_npc_log("Host, Client spricht auch", world, npc)
	await _shot(_npc_name("host_2_npc_dreht_zum_client"))
	# Warten, bis der Client gegangen ist (nur noch der Host im Gespräch).
	start = Time.get_ticks_msec()
	while npc.get_talker_peers().size() > 1 and Time.get_ticks_msec() - start < 60000:
		await _bar_alive(players, 0.2)
	await _bar_alive(players, 1.0)
	_npc_log("Host, Client außer Reichweite", world, npc)
	await _shot(_npc_name("host_3_client_gegangen"))
	await _bar_alive(players, 8.0)
	get_tree().quit()


## Zwei-Instanzen-Probe (#28), Client: wartet auf den NPC, spricht ihn nach
## dem Host an, geht dann weg (Dialog schließt) und erhält beim erneuten
## Rechtsklick „Außer Reichweite.“.
func _run_npc_probe_client() -> void:
	var world := await _await_world()
	if world == null:
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var npc := await _npc_find(&"dorfbewohnerin")
	if npc == null:
		print("Probe: Client sieht keinen NPC")
		await _shot(_npc_name("client_0_ohne_npc"))
		get_tree().quit(1)
		return
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	var input := player.get_node(^"PlayerInput") as PlayerInput
	_npc_watch(player)
	var rng := RandomNumberGenerator.new()
	rng.seed = 28
	hud.get_npc_dialog().set_rng(rng)
	_npc_place(world, npc, 4.0, -0.8, 1.6)
	await _wait(6.0)
	hud.get_level_up_banner().visible = false
	await _npc_mouse_on(npc, input)
	print("Probe: Client-Zeiger über dem NPC: %s" % input.get_world_cursor())
	_npc_log("Client vor dem NPC (Host spricht)", world, npc)
	await _shot(_npc_name("client_1_npc_zum_host"))
	_npc_cursor_hide()
	_npc_right_click(player, npc)
	await _wait(1.5)
	_bar_mouse()
	_npc_log("Client spricht", world, npc)
	await _shot(_npc_name("client_2_dialog_npc_dreht"))
	hud.get_npc_dialog().choose_text("Erzählt mir von Eurem Dorf.")
	await _wait(0.5)
	await _shot(_npc_name("client_3_seite_dorf"))
	# Weggehen: ab 8 m schließt der Dialog von selbst.
	_npc_place(world, npc, 10.0, -0.3)
	await _wait(1.5)
	_npc_log("Client 10 m entfernt", world, npc)
	await _shot(_npc_name("client_4_weg_dialog_zu"))
	_npc_right_click(player, npc)
	await _wait(0.3)
	_npc_log("Client Rechtsklick aus 10 m", world, npc)
	await _shot(_npc_name("client_5_ausser_reichweite"))
	await _wait(3.0)
	get_tree().quit()


# --- Quests (#102) -----------------------------------------------------------------

## Dateiname mit Fenstergröße: quest_1280x720_<label>.
func _quest_name(label: String) -> String:
	var size := get_tree().root.size
	return "quest_%dx%d_%s" % [size.x, size.y, label]


## Entwickler-Panel öffnen und zum Abschnitt „Quests“ blättern. Gibt die
## Liste der Einträge des Abschnitts zurück (null, wenn es ihn nicht gibt).
func _quest_panel() -> Container:
	var panel := DevPanel.find_in(get_tree())
	if panel == null:
		return null
	(panel.get_node(^"Panel") as Control).visible = true
	var sections := panel.get_node(^"Panel/Rows/Scroll/Sections")
	var children := sections.get_children()
	for i in children.size():
		var heading := children[i] as Label
		if heading != null and heading.text == "Quests" and i + 1 < children.size():
			await get_tree().process_frame
			await get_tree().process_frame
			var scroll := panel.get_node(^"Panel/Rows/Scroll") as ScrollContainer
			scroll.scroll_vertical = int(heading.position.y)
			return children[i + 1] as Container
	return null


## Button im Abschnitt „Quests“ drücken (wie ein Klick).
func _quest_press(box: Container, text: String) -> void:
	for child in box.get_children():
		var button := child as Button
		if button != null and button.text == text:
			print("Probe: Entwickler-Panel „%s“" % text)
			button.pressed.emit()
			return
	print("Probe: Button „%s“ fehlt" % text)


## Quest im Regler des Abschnitts wählen (Reihenfolge wie quests.csv).
func _quest_select(box: Container, quest_id: StringName) -> void:
	var index := 0
	for row in Data.quests():
		if StringName(row.id()) == quest_id:
			break
		index += 1
	for child in box.get_children():
		if child is HSlider:
			(child as HSlider).value = index
			return


## Stand der eigenen Quests im Log („Probe:“); auf dem Host zusätzlich der
## Stand aller Figuren, den nur er kennt, und auf dem Client, was die
## Spielerliste über fremde Quests verrät (nichts).
func _quest_log(label: String, world: Node) -> void:
	var player: PlayerCharacter = world.get_local_player()
	var quests := player.get_quests()
	var lines: PackedStringArray = []
	for id in quests.get_active_ids():
		lines.append("%s [%s]" % [id, ", ".join(quests.get_goal_lines(id))])
	var c := Network.get_local_character()
	print("Probe: %s – Peer %d aktiv {%s}, abgeschlossen %s, gespeichert im Charakter %s" % [label,
			Network.get_local_peer_id(), "; ".join(lines), quests.get_done_ids(), c.quests if c != null else {}])
	if Network.is_host():
		for other: PlayerCharacter in world.get_all_players():
			if other != player:
				print("Probe: %s – Host kennt Quests von Peer %d: %s" % [label, other.peer_id,
						other.get_quests().get_state()])
	else:
		for info in Network.get_players():
			if info.peer_id != Network.get_local_peer_id():
				print("Probe: %s – Spielerliste zu Peer %d enthält Quests: %s" % [label, info.peer_id,
						not info.quests.is_empty()])


## Eigene Quest-Meldungen wie im Log auch in der Konsole ausgeben.
func _quest_watch(player: PlayerCharacter) -> void:
	var quests := player.get_quests()
	quests.quest_accepted.connect(func(id: StringName) -> void:
		print("Probe: Log „Quest angenommen: %s“" % QuestRules.quest_name(id)))
	quests.quest_progress.connect(func(id: StringName, index: int, value: int, _needed: int) -> void:
		print("Probe: Log „%s“" % QuestRules.goal_text(Data.quest_ziele(id)[index], value)))
	quests.quest_completed.connect(func(id: StringName) -> void:
		print("Probe: Log „Quest abgeschlossen: %s“" % QuestRules.quest_name(id)))
	quests.rewards_received.connect(func(items: Array, money: int) -> void:
		for line in GameWorld.quest_reward_messages(items, money):
			print("Probe: Log „%s“" % line))
	quests.request_failed.connect(func(message: String) -> void: print("Probe: Meldung „%s“" % message))
	player.get_experience().experience_gained.connect(func(amount: int, source: StringName, source_name: String) -> void:
		print("Probe: Erfahrung +%d (%s, %s)" % [amount, source, source_name]))


## Bildschirmfoto-Tour (#102): Entwickler-Panel „Quests“ und Log-Meldungen
## beim Annehmen, bei Kills, mit vollem Inventar, bei der Abgabe und beim
## Sammeln.
func _run_quest_tour() -> void:
	var world := await _await_world()
	var manager := await _await_enemies()
	if world == null or manager == null:
		push_error("UiScreenshots: Spielwelt oder Gegner fehlen")
		get_tree().quit(1)
		return
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	var players: Array = [player]
	_quest_watch(player)
	player.get_experience().request_dev("set_level", 3)
	await _wait(0.5)
	hud.get_level_up_banner().visible = false
	var center := _ai_point(Vector3(0, 0, 12))
	_ai_place(world, center + Vector3(1.6, 0, -3.4), center + Vector3(1.6, 0, 4))
	await _bar_alive(players, 3.0)
	_bar_mouse()
	var box := await _quest_panel()
	if box == null:
		push_error("UiScreenshots: Abschnitt „Quests“ fehlt")
		get_tree().quit(1)
		return
	# 1. Wolfsplage annehmen.
	_quest_select(box, &"wolfsplage")
	_quest_press(box, "Annehmen")
	await _bar_alive(players, 1.0)
	_quest_log("Tour angenommen", world)
	await _shot(_quest_name("1_angenommen"))
	# 2. Zwei Junge Wölfe töten: „Junge Wölfe: 1/6“, „2/6“.
	for i in 2:
		await _loot_kill(manager, player, &"wolf_jung", 3, center + Vector3(-0.6 + i, 0, 0.8))
	await _bar_alive(players, 1.0)
	_quest_log("Tour zwei Wölfe", world)
	await _shot(_quest_name("2_fortschritt_kills"))
	# 3. Ziele erfüllen, Abgabe mit vollem Inventar: „Inventar ist voll.“
	_quest_press(box, "Kill-Ziele erfüllen")
	var inventory: Inventory = world.get_local_inventory()
	_loot_fill(inventory)
	await _bar_alive(players, 0.5)
	_quest_press(box, "Abgeben (erste Auswahlbelohnung)")
	await _bar_alive(players, 0.4)
	_quest_log("Tour Abgabe mit vollem Inventar", world)
	await _shot(_quest_name("3_inventar_voll"))
	# 4. Platz schaffen und abgeben: Belohnung, Geld, Erfahrung.
	inventory.clear()
	_quest_press(box, "Abgeben (erste Auswahlbelohnung)")
	await _bar_alive(players, 1.2)
	hud.get_level_up_banner().visible = false
	_quest_log("Tour abgegeben", world)
	await _shot(_quest_name("4_abgeschlossen"))
	# 5. Zähne fürs Dorf: Zähne ins Inventar, Fortschritt, Abgabe.
	_quest_select(box, &"zaehne_fuers_dorf")
	_quest_press(box, "Annehmen")
	await _bar_alive(players, 0.4)
	inventory.add_item(&"wolfszahn", 2)
	await _bar_alive(players, 0.4)
	_quest_press(box, "Sammelgegenstände ins Inventar")
	await _bar_alive(players, 0.6)
	_quest_log("Tour Zähne gesammelt", world)
	await _shot(_quest_name("5_sammeln"))
	_quest_press(box, "Abgeben (erste Auswahlbelohnung)")
	await _bar_alive(players, 1.2)
	hud.get_level_up_banner().visible = false
	_quest_log("Tour Zähne abgegeben", world)
	# 6. Folgequest jetzt verfügbar (Vorgänger erledigt, Stufe 3).
	_quest_select(box, &"spuren_im_gras")
	await _bar_alive(players, 0.8)
	_quest_log("Tour Folgequest", world)
	await _shot(_quest_name("6_folgequest_verfuegbar"))
	get_tree().quit()


## Zwei-Instanzen-Probe (#102), Host: wartet, bis der Client Wolfsplage
## angenommen hat, tötet zwei Wölfe ohne eigene Quest (nur der Client zählt),
## nimmt die Quest dann selbst an und tötet einen dritten (beide zählen).
## Gibt den Stand aller Figuren aus, bis der Client fertig ist.
func _run_quest_probe_host() -> void:
	var world := await _await_world()
	var manager := await _await_enemies()
	if world == null or manager == null:
		push_error("UiScreenshots: Spielwelt oder Gegner fehlen")
		get_tree().quit(1)
		return
	for i in 240:
		if world.get_all_players().size() >= 2:
			break
		await _wait(0.5)
	print("Probe: Client ist da")
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	_quest_watch(player)
	var center := _ai_point(Vector3(0, 0, 12))
	_ai_place(world, center + Vector3(1.6, 0, -3.4), center + Vector3(1.6, 0, 4))
	var players: Array = world.get_all_players()
	var client: PlayerCharacter = null
	for other: PlayerCharacter in players:
		if other != player:
			client = other
	await _bar_alive(players, 3.0)
	hud.get_level_up_banner().visible = false
	_bar_mouse()
	var box := await _quest_panel()
	var start := Time.get_ticks_msec()
	while client != null and is_instance_valid(client) and not client.get_quests().is_active(&"wolfsplage") \
			and Time.get_ticks_msec() - start < 60000:
		await _bar_alive(players, 0.2)
	_quest_log("Host, Client hat angenommen", world)
	for i in 2:
		await _loot_kill(manager, player, &"wolf_jung", 3, center + Vector3(-0.6 + i, 0, 0.8))
	await _bar_alive(players, 1.0)
	_quest_log("Host hat zwei Wölfe getötet (ohne eigene Quest)", world)
	await _shot(_quest_name("host_1_kills_ohne_quest"))
	_quest_select(box, &"wolfsplage")
	_quest_press(box, "Annehmen")
	await _bar_alive(players, 0.5)
	await _loot_kill(manager, player, &"wolf_jung", 3, center + Vector3(0.4, 0, -0.6))
	await _bar_alive(players, 1.0)
	_quest_log("Host dritter Wolf (beide mit Quest)", world)
	await _shot(_quest_name("host_2_beide_zaehlen"))
	# Warten, bis der Client beide Quests abgegeben oder die Sitzung verlassen hat.
	start = Time.get_ticks_msec()
	while client != null and is_instance_valid(client) and client.get_quests().get_done_ids().size() < 2 \
			and Time.get_ticks_msec() - start < 90000:
		await _bar_alive(players, 0.2)
	await _bar_alive(players, 1.0)
	_quest_log("Host, Client hat abgegeben", world)
	await _shot(_quest_name("host_3_client_fertig"))
	start = Time.get_ticks_msec()
	while world.get_all_players().size() > 1 and Time.get_ticks_msec() - start < 30000:
		await _bar_alive(players, 0.2)
	_quest_log("Host, Client hat die Sitzung verlassen", world)
	get_tree().quit()


## Zwei-Instanzen-Probe (#102), Client: nimmt Wolfsplage über das
## Entwickler-Panel an (Wunsch an den Host), wartet auf drei Kills des Hosts,
## gibt mit vollem und dann mit leerem Inventar ab, sammelt und gibt Zähne
## fürs Dorf ab.
func _run_quest_probe_client() -> void:
	var world := await _await_world()
	if world == null:
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	_quest_watch(player)
	var center := _ai_point(Vector3(0, 0, 12))
	_ai_place(world, center + Vector3(-1.6, 0, -3.4), center + Vector3(-1.6, 0, 4))
	await _wait(3.0)
	hud.get_level_up_banner().visible = false
	_bar_mouse()
	var box := await _quest_panel()
	if box == null:
		push_error("UiScreenshots: Abschnitt „Quests“ fehlt")
		get_tree().quit(1)
		return
	var quests := player.get_quests()
	_quest_select(box, &"wolfsplage")
	_quest_press(box, "Annehmen")
	await _wait(1.0)
	_quest_log("Client angenommen", world)
	await _shot(_quest_name("client_1_angenommen"))
	var start := Time.get_ticks_msec()
	while quests.get_progress(&"wolfsplage", 0) < 3 and Time.get_ticks_msec() - start < 60000:
		await get_tree().process_frame
	await _wait(1.0)
	_quest_log("Client nach Kills des Hosts", world)
	await _shot(_quest_name("client_2_fortschritt_durch_host"))
	_quest_press(box, "Kill-Ziele erfüllen")
	var inventory: Inventory = world.get_local_inventory()
	_loot_fill(inventory)
	await _wait(0.6)
	_quest_press(box, "Abgeben (erste Auswahlbelohnung)")
	await _wait(0.8)
	_quest_log("Client Abgabe mit vollem Inventar", world)
	await _shot(_quest_name("client_3_inventar_voll"))
	inventory.clear()
	_quest_press(box, "Abgeben (erste Auswahlbelohnung)")
	await _wait(1.5)
	hud.get_level_up_banner().visible = false
	_quest_log("Client abgegeben", world)
	await _shot(_quest_name("client_4_abgeschlossen"))
	_quest_select(box, &"zaehne_fuers_dorf")
	_quest_press(box, "Annehmen")
	await _wait(0.8)
	_quest_press(box, "Sammelgegenstände ins Inventar")
	await _wait(0.6)
	_quest_press(box, "Abgeben (erste Auswahlbelohnung)")
	await _wait(1.5)
	hud.get_level_up_banner().visible = false
	_quest_log("Client Zähne abgegeben", world)
	await _shot(_quest_name("client_5_sammeln_abgegeben"))
	await _wait(3.0)
	get_tree().quit()


# --- Questgeber (#120) -------------------------------------------------------------

## Dateiname mit Fenstergröße: questgeber_1280x720_<label>.
func _giver_name(label: String) -> String:
	var size := get_tree().root.size
	return "questgeber_%dx%d_%s" % [size.x, size.y, label]


## Eigene Zeichen über Alma und dem Schmied, Dialog und eigene Quests im Log
## („Probe:“). Jede Instanz rechnet nur aus ihrem eigenen Stand.
func _giver_log(label: String, world: Node, alma: Npc, smith: Npc) -> void:
	var player: PlayerCharacter = world.get_local_player()
	var marks: PackedStringArray = []
	for npc: Npc in [alma, smith]:
		var shown := npc.get_marker_label()
		marks.append("%s „%s“ (%s, sichtbar %s)" % [npc.get_unit_name(), shown.text if shown != null else "",
				shown.get_marker() if shown != null else &"", shown.visible if shown != null else false])
	var dialog := (world.get_hud() as Hud).get_npc_dialog()
	var dialog_text := "zu"
	if player.get_interaction().is_talking():
		dialog_text = "Seite %s, Antworten [%s]" % [dialog.get_page(), " | ".join(dialog.get_button_texts())]
	print("Probe: %s – Peer %d, Stufe %d, Zeichen: %s; Dialog %s" % [label, Network.get_local_peer_id(),
			player.level, ", ".join(marks), dialog_text])
	_quest_log(label, world)


## Mit dem NPC sprechen (wie Rechtsklick in Reichweite) und auf den Dialog warten.
func _giver_talk(player: PlayerCharacter, npc: Npc, players: Array) -> void:
	var interaction := player.get_interaction()
	if interaction.is_talking():
		interaction.close_dialog()
		await _bar_alive(players, 0.3)
	var reason := interaction.request_interact(npc)
	if reason != "":
		print("Probe: Ansprechen abgelehnt: %s" % reason)
	var start := Time.get_ticks_msec()
	while not interaction.is_talking() and Time.get_ticks_msec() - start < 5000:
		await _bar_alive(players, 0.1)
	await _bar_alive(players, 0.3)


## Option im offenen Dialog wählen (wie ein Klick); meldet fehlende Optionen.
func _giver_choose(hud: Hud, text: String) -> void:
	if hud.get_npc_dialog().choose_text(text):
		print("Probe: Dialog „%s“" % text)
	else:
		print("Probe: Option „%s“ fehlt (vorhanden: %s)" % [text, " | ".join(hud.get_npc_dialog().get_button_texts())])


## Bildschirmfoto-Tour (#120): Zeichen, Quest-Dialog, Abgabe mit Auswahl,
## Abgabe beim Schmied und Folgequest.
func _run_giver_tour() -> void:
	var world := await _await_world()
	var alma := await _npc_find(&"dorfbewohnerin")
	var smith := await _npc_find(&"schmied")
	if world == null or alma == null or smith == null:
		push_error("UiScreenshots: Spielwelt, Alma oder Schmied fehlen")
		get_tree().quit(1)
		return
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	var players: Array = [player]
	var quests := player.get_quests()
	var inventory: Inventory = world.get_local_inventory()
	_quest_watch(player)
	_npc_watch(player)
	var rng := RandomNumberGenerator.new()
	rng.seed = 120
	hud.get_npc_dialog().set_rng(rng)
	quests.request_dev("reset", "")
	player.get_experience().request_dev("set_level", 1)
	await _bar_alive(players, 0.5)
	hud.get_level_up_banner().visible = false
	# 1. Alma aus 7 m: „!“ über dem Kopf.
	_npc_place(world, alma, 7.0, 0.3, 1.2)
	await _bar_alive(players, 3.0)
	_bar_mouse()
	_giver_log("Tour Alma verfügbar", world, alma, smith)
	await _shot(_giver_name("01_alma_verfuegbar"))
	# 2. Der Schmied ohne Zeichen.
	_npc_place(world, smith, 7.0, 0.3, 1.2)
	await _bar_alive(players, 2.0)
	_giver_log("Tour Schmied ohne Zeichen", world, alma, smith)
	await _shot(_giver_name("02_schmied_ohne_zeichen"))
	# 3. Dialog bei Alma: Startseite mit Questoptionen.
	_npc_place(world, alma, 3.5, 0.8, 1.6)
	await _bar_alive(players, 2.0)
	await _giver_talk(player, alma, players)
	_giver_log("Tour Dialog Startseite", world, alma, smith)
	await _shot(_giver_name("03_dialog_start"))
	# 4. Questseite Wolfsplage mit Zielen und Belohnungsauswahl.
	_giver_choose(hud, "Neue Quest: Wolfsplage")
	await _bar_alive(players, 0.4)
	_giver_log("Tour Questseite", world, alma, smith)
	await _shot(_giver_name("04_questseite_wolfsplage"))
	# 5. Annehmen: Dialog zu, Alma zeigt weiter „!“ (Zähne verfügbar).
	_giver_choose(hud, "Annehmen")
	await _bar_alive(players, 0.8)
	_giver_log("Tour Wolfsplage angenommen", world, alma, smith)
	await _shot(_giver_name("05_angenommen_weiter_verfuegbar"))
	# 6. Zähne fürs Dorf annehmen: Alma graues „?“.
	await _giver_talk(player, alma, players)
	_giver_choose(hud, "Neue Quest: Zähne fürs Dorf")
	await _bar_alive(players, 0.3)
	await _shot(_giver_name("06_questseite_zaehne"))
	_giver_choose(hud, "Annehmen")
	await _bar_alive(players, 0.8)
	_giver_log("Tour beide angenommen", world, alma, smith)
	await _shot(_giver_name("07_alma_in_arbeit"))
	# 8. In-Arbeit-Seite.
	await _giver_talk(player, alma, players)
	_giver_choose(hud, "In Arbeit: Wolfsplage")
	await _bar_alive(players, 0.3)
	_giver_log("Tour In-Arbeit-Seite", world, alma, smith)
	await _shot(_giver_name("08_in_arbeit_seite"))
	player.get_interaction().close_dialog()
	# 9. Ziele erfüllt: helles „?“.
	quests.request_dev("fill", "wolfsplage")
	await _bar_alive(players, 0.8)
	_giver_log("Tour Wolfsplage erfüllt", world, alma, smith)
	await _shot(_giver_name("09_alma_abgebbar"))
	# 10. Abgabeseite mit drei Auswahlgegenständen (längste Seite).
	await _giver_talk(player, alma, players)
	_giver_choose(hud, "Abgabe: Wolfsplage")
	await _bar_alive(players, 0.4)
	var window := hud.get_hud_window(&"npc_dialog")
	print("Probe: Dialogfenster %s bei %s, Bildschirm %s" % [window.size, window.global_position,
			get_tree().root.size])
	_giver_log("Tour Abgabeseite", world, alma, smith)
	await _shot(_giver_name("10_abgabe_auswahl"))
	# 11. Mit vollem Inventar wählen: „Inventar ist voll.“, nichts geht verloren.
	_loot_fill(inventory)
	await _bar_alive(players, 0.3)
	_giver_choose(hud, "Wählen: %s" % ItemInfo.display_name(&"eisen_schuhe"))
	await _bar_alive(players, 0.5)
	_giver_log("Tour Abgabe mit vollem Inventar", world, alma, smith)
	await _shot(_giver_name("11_inventar_voll"))
	# 12. Platz schaffen und abgeben: Belohnung im Log, kein Zeichen (Stufe 1).
	inventory.clear()
	await _giver_talk(player, alma, players)
	_giver_choose(hud, "Abgabe: Wolfsplage")
	await _bar_alive(players, 0.3)
	_giver_choose(hud, "Wählen: %s" % ItemInfo.display_name(&"eisen_schuhe"))
	await _bar_alive(players, 1.5)
	hud.get_level_up_banner().visible = false
	_giver_log("Tour Wolfsplage abgegeben", world, alma, smith)
	await _shot(_giver_name("12_abgegeben_kein_zeichen"))
	# 13. Schmied: graues „?“, mit vier Zähnen helles „?“.
	_npc_place(world, smith, 5.0, 0.3, 1.2)
	await _bar_alive(players, 2.0)
	_giver_log("Tour Schmied in Arbeit", world, alma, smith)
	await _shot(_giver_name("13_schmied_in_arbeit"))
	inventory.add_item(&"wolfszahn", 4)
	await _bar_alive(players, 0.6)
	_giver_log("Tour Schmied abgebbar", world, alma, smith)
	await _shot(_giver_name("14_schmied_abgebbar"))
	# 15. Abgabe beim Schmied.
	_npc_place(world, smith, 3.5, 0.8, 1.6)
	await _bar_alive(players, 1.5)
	await _giver_talk(player, smith, players)
	_giver_choose(hud, "Abgabe: Zähne fürs Dorf")
	await _bar_alive(players, 0.4)
	_giver_log("Tour Abgabeseite Schmied", world, alma, smith)
	await _shot(_giver_name("15_schmied_abgabeseite"))
	_giver_choose(hud, "Quest abschließen")
	await _bar_alive(players, 1.5)
	hud.get_level_up_banner().visible = false
	_giver_log("Tour Zähne abgegeben", world, alma, smith)
	await _shot(_giver_name("16_schmied_abgegeben"))
	# 17. Stufe 2: Folgequest bei Alma verfügbar.
	player.get_experience().request_dev("set_level", 2)
	_npc_place(world, alma, 7.0, 0.3, 1.2)
	await _bar_alive(players, 2.5)
	hud.get_level_up_banner().visible = false
	_giver_log("Tour Stufe 2", world, alma, smith)
	await _shot(_giver_name("17_folgequest_verfuegbar"))
	get_tree().quit()


## Zwei-Instanzen-Probe (#120), Host: steht bei Alma, wartet, bis der Client
## beide Quests angenommen hat (eigenes Zeichen bleibt „!“), nimmt Wolfsplage
## dann selbst im Dialog an und wartet, bis der Client beide abgegeben hat.
func _run_giver_probe_host() -> void:
	var world := await _await_world()
	if world == null:
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	for i in 240:
		if world.get_all_players().size() >= 2:
			break
		await _wait(0.5)
	print("Probe: Client ist da")
	var alma := await _npc_find(&"dorfbewohnerin")
	var smith := await _npc_find(&"schmied")
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	var players: Array = world.get_all_players()
	_quest_watch(player)
	_npc_watch(player)
	player.get_quests().request_dev("reset", "")
	player.get_experience().request_dev("set_level", 1)
	var client: PlayerCharacter = null
	for other: PlayerCharacter in players:
		if other != player:
			client = other
	_npc_place(world, alma, 4.5, 0.8, 1.6)
	await _bar_alive(players, 3.0)
	hud.get_level_up_banner().visible = false
	_bar_mouse()
	_giver_log("Host bei Alma", world, alma, smith)
	await _shot(_giver_name("host_1_alma_verfuegbar"))
	var start := Time.get_ticks_msec()
	while client != null and is_instance_valid(client) and not client.get_quests().is_active(&"zaehne_fuers_dorf") \
			and Time.get_ticks_msec() - start < 60000:
		await _bar_alive(players, 0.2)
	await _bar_alive(players, 0.5)
	_giver_log("Host, Client hat beide Quests angenommen", world, alma, smith)
	await _shot(_giver_name("host_2_client_angenommen_host_weiter_verfuegbar"))
	# Host nimmt Wolfsplage selbst an (der Client spricht evtl. gleichzeitig mit Alma).
	await _giver_talk(player, alma, players)
	print("Probe: Host – Gesprächspartner von Alma: %s" % [alma.get_talker_peers()])
	_giver_choose(hud, "Neue Quest: Wolfsplage")
	await _bar_alive(players, 0.3)
	_giver_choose(hud, "Annehmen")
	await _bar_alive(players, 0.8)
	_giver_log("Host hat Wolfsplage angenommen", world, alma, smith)
	await _shot(_giver_name("host_3_host_angenommen"))
	start = Time.get_ticks_msec()
	while client != null and is_instance_valid(client) and client.get_quests().get_done_ids().size() < 2 \
			and Time.get_ticks_msec() - start < 120000:
		await _bar_alive(players, 0.2)
	await _bar_alive(players, 1.0)
	_giver_log("Host, Client hat beide Quests abgegeben", world, alma, smith)
	await _shot(_giver_name("host_4_client_fertig"))
	start = Time.get_ticks_msec()
	while world.get_all_players().size() > 1 and Time.get_ticks_msec() - start < 30000:
		await _bar_alive(players, 0.2)
	_giver_log("Host, Client hat die Sitzung verlassen", world, alma, smith)
	get_tree().quit()


## Zwei-Instanzen-Probe (#120), Client: nimmt bei Alma beide Quests im Dialog
## an (Wunsch an den Host), erfüllt Wolfsplage über das Entwickler-Panel,
## gibt mit vollem und dann leerem Inventar mit Auswahl ab, sammelt vier Zähne
## (einer wird weggeworfen und wieder aufgenommen) und gibt beim Schmied ab.
func _run_giver_probe_client() -> void:
	var world := await _await_world()
	if world == null:
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var alma := await _npc_find(&"dorfbewohnerin")
	var smith := await _npc_find(&"schmied")
	if alma == null or smith == null:
		print("Probe: Client sieht Alma oder den Schmied nicht")
		get_tree().quit(1)
		return
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	var players: Array = [player]
	var quests := player.get_quests()
	var inventory: Inventory = world.get_local_inventory()
	_quest_watch(player)
	_npc_watch(player)
	var rng := RandomNumberGenerator.new()
	rng.seed = 120
	hud.get_npc_dialog().set_rng(rng)
	quests.request_dev("reset", "")
	_npc_place(world, alma, 4.5, -0.8, 1.6)
	await _wait(5.0)
	hud.get_level_up_banner().visible = false
	_bar_mouse()
	_giver_log("Client bei Alma", world, alma, smith)
	await _shot(_giver_name("client_1_alma_verfuegbar"))
	await _giver_talk(player, alma, players)
	_giver_choose(hud, "Neue Quest: Wolfsplage")
	await _wait(0.4)
	await _shot(_giver_name("client_2_questseite"))
	_giver_choose(hud, "Annehmen")
	await _wait(1.0)
	await _giver_talk(player, alma, players)
	_giver_choose(hud, "Neue Quest: Zähne fürs Dorf")
	await _wait(0.3)
	_giver_choose(hud, "Annehmen")
	await _wait(1.0)
	_giver_log("Client hat beide Quests angenommen", world, alma, smith)
	await _shot(_giver_name("client_3_alma_in_arbeit"))
	# Der Host nimmt in dieser Zeit selbst Wolfsplage bei Alma an.
	await _wait(6.0)
	quests.request_dev("fill", "wolfsplage")
	await _wait(1.0)
	_giver_log("Client Wolfsplage erfüllt", world, alma, smith)
	await _shot(_giver_name("client_4_alma_abgebbar"))
	await _giver_talk(player, alma, players)
	_giver_choose(hud, "Abgabe: Wolfsplage")
	await _wait(0.4)
	await _shot(_giver_name("client_5_abgabe_auswahl"))
	_loot_fill(inventory)
	await _wait(0.3)
	_giver_choose(hud, "Wählen: %s" % ItemInfo.display_name(&"leinen_schuhe"))
	await _wait(1.0)
	_giver_log("Client Abgabe mit vollem Inventar", world, alma, smith)
	await _shot(_giver_name("client_6_inventar_voll"))
	inventory.clear()
	await _giver_talk(player, alma, players)
	_giver_choose(hud, "Abgabe: Wolfsplage")
	await _wait(0.3)
	_giver_choose(hud, "Wählen: %s" % ItemInfo.display_name(&"leinen_schuhe"))
	await _wait(1.5)
	hud.get_level_up_banner().visible = false
	_giver_log("Client Wolfsplage abgegeben", world, alma, smith)
	await _shot(_giver_name("client_7_abgegeben"))
	_npc_place(world, smith, 4.5, -0.8, 1.6)
	await _wait(2.0)
	_giver_log("Client beim Schmied (in Arbeit)", world, alma, smith)
	await _shot(_giver_name("client_8_schmied_in_arbeit"))
	inventory.add_item(&"wolfszahn", 4)
	await _wait(0.6)
	_giver_log("Client vier Zähne", world, alma, smith)
	await _shot(_giver_name("client_9_schmied_abgebbar"))
	inventory.remove_item(&"wolfszahn", 1)
	await _wait(0.4)
	_giver_log("Client Zahn weggeworfen", world, alma, smith)
	inventory.add_item(&"wolfszahn", 1)
	await _wait(0.4)
	await _giver_talk(player, smith, players)
	_giver_choose(hud, "Abgabe: Zähne fürs Dorf")
	await _wait(0.3)
	_giver_choose(hud, "Quest abschließen")
	await _wait(1.5)
	hud.get_level_up_banner().visible = false
	_giver_log("Client Zähne beim Schmied abgegeben", world, alma, smith)
	await _shot(_giver_name("client_10_schmied_abgegeben"))
	await _wait(3.0)
	get_tree().quit()


# --- Questlog und Zielverfolgung (#121) --------------------------------------------

## Dateiname mit Fenstergröße: questlog_1280x720_<label>.
func _quest_log_name(label: String) -> String:
	var size := get_tree().root.size
	return "questlog_%dx%d_%s" % [size.x, size.y, label]


## Eigenes Questlog und eigene Zielverfolgung im Log („Probe:“): Fenster,
## Liste, gewählte Quest mit Zielen, Zielverfolgung mit Platz auf dem
## Bildschirm. Jede Instanz zeigt nur ihren eigenen Stand.
func _quest_log_state(label: String, world: Node) -> void:
	var hud: Hud = world.get_hud()
	var quest_log := hud.get_quest_log()
	var tracker := hud.get_quest_tracker()
	var window := hud.get_hud_window(&"questlog")
	print("Probe: %s – Peer %d, Questlog %s [%s], gewählt %s, Ziele „%s“, %s; Talente %s" % [label,
			Network.get_local_peer_id(), "offen" if window.visible else "zu",
			" | ".join(quest_log.get_list_texts()), quest_log.get_selected_id(),
			quest_log.get_goals_text().replace("\n", " "), quest_log.get_count_text(),
			"offen" if hud.is_window_open(&"talents") else "zu"])
	var rect := tracker.get_global_rect()
	print("Probe: %s – Zielverfolgung %s [%s] bei %s, Größe %s; Fenster %s bei %s" % [label,
			"sichtbar" if tracker.is_visible_in_tree() else "unsichtbar", " | ".join(tracker.get_lines()),
			rect.position.round(), rect.size.round(), window.size.round(), window.global_position.round()])
	_quest_log(label, world)


## Rückfrage „Quest abbrechen“ des HUD (MessageDialog), null ohne Dialog.
func _quest_log_dialog(hud: Hud) -> MessageDialog:
	for child in hud.get_children():
		if child is MessageDialog and not child.is_queued_for_deletion():
			return child
	return null


## Button der offenen Rückfrage drücken (wie ein Klick).
func _quest_log_answer(hud: Hud, confirm: bool) -> void:
	var dialog := _quest_log_dialog(hud)
	if dialog == null:
		print("Probe: keine Rückfrage offen")
		return
	var button := dialog.get_node(^"%ConfirmButton" if confirm else ^"%CancelButton") as Button
	print("Probe: Rückfrage „%s“" % button.text)
	button.pressed.emit()


## Taste wie vom Spieler gedrückt (z. B. L), über die Eingabe des Spiels.
func _quest_log_key(action: StringName) -> void:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			var down := (event as InputEventKey).duplicate() as InputEventKey
			down.pressed = true
			Input.parse_input_event(down)
			var up := down.duplicate() as InputEventKey
			up.pressed = false
			Input.parse_input_event(up)
			print("Probe: Taste %s (%s)" % [InputLabels.for_action(action), action])
			return


## Bildschirmfoto-Tour (#121): Questlog leer, zwei Quests mit Fortschritt,
## Zielverfolgung (auch unter Auren), Rückfrage beim Abbrechen, Questlog und
## Talente abwechselnd, Hinweis „+N weitere“.
func _run_quest_log_tour() -> void:
	var world := await _await_world()
	var manager := await _await_enemies()
	if world == null or manager == null:
		push_error("UiScreenshots: Spielwelt oder Gegner fehlen")
		get_tree().quit(1)
		return
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	var players: Array = [player]
	var quests := player.get_quests()
	var inventory: Inventory = world.get_local_inventory()
	_quest_watch(player)
	quests.request_dev("reset", "")
	player.get_experience().request_dev("set_level", 3)
	await _bar_alive(players, 0.5)
	hud.get_level_up_banner().visible = false
	var center := _ai_point(Vector3(0, 0, 12))
	_ai_place(world, center + Vector3(1.6, 0, -3.4), center + Vector3(1.6, 0, 4))
	# Warten, bis die Gebietsnamen-Einblendung (über den Fenstern) weg ist.
	await _bar_alive(players, 7.0)
	_bar_mouse()
	# 1. Questlog (Taste L) ohne Quests, keine Zielverfolgung.
	_quest_log_key(&"toggle_quest_log")
	await _bar_alive(players, 0.5)
	_quest_log_state("Tour leer", world)
	await _shot(_quest_log_name("01_questlog_leer"))
	_quest_log_key(&"toggle_quest_log")
	# 2. Zwei Quests mit Fortschritt: zwei Wölfe, zwei Zähne.
	quests.request_dev("accept", "wolfsplage")
	quests.request_dev("accept", "zaehne_fuers_dorf")
	await _bar_alive(players, 0.5)
	for i in 2:
		await _loot_kill(manager, player, &"wolf_jung", 3, center + Vector3(-0.6 + i, 0, 0.8))
	inventory.add_item(&"wolfszahn", 2)
	await _bar_alive(players, 1.0)
	hud.get_level_up_banner().visible = false
	_quest_log_state("Tour Zielverfolgung", world)
	await _shot(_quest_log_name("02_zielverfolgung_fortschritt"))
	# 3. Questlog mit beiden Quests (die erste gewählt), dann die zweite.
	_quest_log_key(&"toggle_quest_log")
	await _bar_alive(players, 0.5)
	_quest_log_state("Tour Questlog zwei Quests", world)
	await _shot(_quest_log_name("03_questlog_zwei_quests"))
	hud.get_quest_log().select(&"zaehne_fuers_dorf")
	inventory.add_item(&"wolfszahn", 2)
	await _bar_alive(players, 0.5)
	_quest_log_state("Tour Questlog Zähne erfüllt", world)
	await _shot(_quest_log_name("04_questlog_zaehne_erfuellt"))
	# 5. Rückfrage „Quest abbrechen“; „Abbrechen“ ändert nichts.
	hud.get_quest_log().select(&"wolfsplage")
	await _bar_alive(players, 0.2)
	hud.get_quest_log().get_abandon_button().pressed.emit()
	await _bar_alive(players, 0.4)
	_quest_log_state("Tour Rückfrage", world)
	await _shot(_quest_log_name("05_rueckfrage_abbrechen"))
	_quest_log_answer(hud, false)
	await _bar_alive(players, 0.4)
	_quest_log_state("Tour Rückfrage abgelehnt", world)
	# 6. Bestätigen: Quest weg aus Questlog und Zielverfolgung, Log-Meldung.
	hud.get_quest_log().get_abandon_button().pressed.emit()
	await _bar_alive(players, 0.3)
	_quest_log_answer(hud, true)
	await _bar_alive(players, 0.8)
	_quest_log_state("Tour abgebrochen", world)
	await _shot(_quest_log_name("06_abgebrochen"))
	# 7. Talente (N) schließen das Questlog, L schließt die Talente.
	quests.request_dev("accept", "wolfsplage")
	await _bar_alive(players, 0.4)
	_quest_log_key(&"toggle_talents")
	await _bar_alive(players, 0.5)
	_quest_log_state("Tour Talente statt Questlog", world)
	await _shot(_quest_log_name("07_talente_schliessen_questlog"))
	_quest_log_key(&"toggle_quest_log")
	await _bar_alive(players, 0.5)
	_quest_log_state("Tour Questlog statt Talente", world)
	await _shot(_quest_log_name("08_questlog_schliesst_talente"))
	# 9. Questlog mit Charakterfenster und Zauberbuch (kein Überlappen).
	hud.open_window(&"character")
	hud.open_window(&"spellbook")
	await _bar_alive(players, 0.5)
	_quest_log_state("Tour mit Charakter und Zauberbuch", world)
	await _shot(_quest_log_name("09_questlog_mit_charakter_zauberbuch"))
	hud.close_all_windows()
	# 10. Zielverfolgung rückt unter Buffs und Debuffs.
	for aura_id in ["magischer_schild", "kampfschrei", "geschwaecht"]:
		var data := load("res://data/auras/%s.tres" % aura_id) as AuraData
		if data != null:
			player.get_combat().apply_aura(data, player)
	await _bar_alive(players, 0.6)
	_quest_log_state("Tour unter Auren", world)
	await _shot(_quest_log_name("10_zielverfolgung_unter_auren"))
	# 11. Mehr Quests als Platz: hier mit Grenze 1 (nur drei Test-Quests).
	var tracker := hud.get_quest_tracker()
	tracker.limit = 1
	tracker.refresh()
	await _bar_alive(players, 0.4)
	_quest_log_state("Tour weitere im Questlog", world)
	await _shot(_quest_log_name("11_zielverfolgung_weitere"))
	tracker.limit = QuestTracker.MAX_QUESTS
	get_tree().quit()


## Zwei-Instanzen-Probe (#121), Host: wartet, bis der Client zwei Quests hat,
## tötet zwei Junge Wölfe neben ihm (nur der Client zählt) und gibt dabei sein
## eigenes, leeres Questlog und seine Zielverfolgung aus. Wartet, bis der
## Client abgebrochen hat und gegangen ist.
func _run_quest_log_probe_host() -> void:
	var world := await _await_world()
	var manager := await _await_enemies()
	if world == null or manager == null:
		push_error("UiScreenshots: Spielwelt oder Gegner fehlen")
		get_tree().quit(1)
		return
	for i in 240:
		if world.get_all_players().size() >= 2:
			break
		await _wait(0.5)
	print("Probe: Client ist da")
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	var players: Array = world.get_all_players()
	_quest_watch(player)
	player.get_quests().request_dev("reset", "")
	var client: PlayerCharacter = null
	for other: PlayerCharacter in players:
		if other != player:
			client = other
	var center := _ai_point(Vector3(0, 0, 12))
	_ai_place(world, center + Vector3(1.6, 0, -3.4), center + Vector3(1.6, 0, 4))
	await _bar_alive(players, 3.0)
	hud.get_level_up_banner().visible = false
	_bar_mouse()
	var start := Time.get_ticks_msec()
	while client != null and is_instance_valid(client) and client.get_quests().get_active_ids().size() < 2 \
			and Time.get_ticks_msec() - start < 60000:
		await _bar_alive(players, 0.2)
	await _bar_alive(players, 0.5)
	hud.open_window(&"questlog")
	await _bar_alive(players, 0.4)
	_quest_log_state("Host, Client hat zwei Quests", world)
	await _shot(_quest_log_name("host_1_questlog_leer"))
	hud.close_window(&"questlog")
	for i in 2:
		await _loot_kill(manager, player, &"wolf_jung", 3, center + Vector3(-0.6 + i, 0, 0.8))
	await _bar_alive(players, 1.0)
	_quest_log_state("Host hat zwei Wölfe getötet", world)
	await _shot(_quest_log_name("host_2_nach_kills_ohne_anzeige"))
	start = Time.get_ticks_msec()
	while client != null and is_instance_valid(client) and client.get_quests().is_active(&"wolfsplage") \
			and Time.get_ticks_msec() - start < 60000:
		await _bar_alive(players, 0.2)
	await _bar_alive(players, 0.5)
	_quest_log_state("Host, Client hat Wolfsplage abgebrochen", world)
	await _shot(_quest_log_name("host_3_client_abgebrochen"))
	start = Time.get_ticks_msec()
	while world.get_all_players().size() > 1 and Time.get_ticks_msec() - start < 60000:
		await _bar_alive(players, 0.2)
	_quest_log_state("Host, Client hat die Sitzung verlassen", world)
	get_tree().quit()


## Zwei-Instanzen-Probe (#121), Client: nimmt Wolfsplage und Zähne fürs Dorf
## an (Wunsch an den Host), öffnet das Questlog mit L, wartet auf zwei Kills
## des Hosts, sammelt Zähne, bricht Wolfsplage ab (erst „Abbrechen“, dann
## bestätigt) und wechselt zwischen Questlog und Talenten.
func _run_quest_log_probe_client() -> void:
	var world := await _await_world()
	if world == null:
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	var quests := player.get_quests()
	var inventory: Inventory = world.get_local_inventory()
	_quest_watch(player)
	var center := _ai_point(Vector3(0, 0, 12))
	_ai_place(world, center + Vector3(-1.6, 0, -3.4), center + Vector3(-1.6, 0, 4))
	await _wait(3.0)
	hud.get_level_up_banner().visible = false
	_bar_mouse()
	quests.request_dev("reset", "")
	await _wait(0.5)
	_quest_log_state("Client vor der Annahme", world)
	quests.request_dev("accept", "wolfsplage")
	quests.request_dev("accept", "zaehne_fuers_dorf")
	await _wait(1.0)
	_quest_log_key(&"toggle_quest_log")
	await _wait(0.5)
	_quest_log_state("Client zwei Quests", world)
	await _shot(_quest_log_name("client_1_questlog_zwei_quests"))
	var start := Time.get_ticks_msec()
	while quests.get_progress(&"wolfsplage", 0) < 2 and Time.get_ticks_msec() - start < 60000:
		await get_tree().process_frame
	inventory.add_item(&"wolfszahn", 3)
	await _wait(1.0)
	_quest_log_state("Client nach Kills des Hosts und drei Zähnen", world)
	await _shot(_quest_log_name("client_2_fortschritt_durch_host"))
	hud.get_quest_log().select(&"wolfsplage")
	hud.get_quest_log().get_abandon_button().pressed.emit()
	await _wait(0.4)
	_quest_log_state("Client Rückfrage", world)
	await _shot(_quest_log_name("client_3_rueckfrage"))
	_quest_log_answer(hud, false)
	await _wait(1.0)
	_quest_log_state("Client Rückfrage abgelehnt", world)
	hud.get_quest_log().get_abandon_button().pressed.emit()
	await _wait(0.3)
	_quest_log_answer(hud, true)
	await _wait(1.0)
	_quest_log_state("Client Wolfsplage abgebrochen", world)
	await _shot(_quest_log_name("client_4_abgebrochen"))
	_quest_log_key(&"toggle_talents")
	await _wait(0.5)
	_quest_log_state("Client Talente statt Questlog", world)
	await _shot(_quest_log_name("client_5_talente"))
	_quest_log_key(&"toggle_quest_log")
	await _wait(0.5)
	_quest_log_state("Client Questlog statt Talente", world)
	await _shot(_quest_log_name("client_6_questlog"))
	hud.close_all_windows()
	await _wait(3.0)
	get_tree().quit()


# --- Questgegenstände und Questbeute (#103) ------------------------------------------

## Dateiname mit Fenstergröße: questbeute_1280x720_<label>.
func _quest_loot_name(label: String) -> String:
	var size := get_tree().root.size
	return "questbeute_%dx%d_%s" % [size.x, size.y, label]


## Eigener Stand im Log („Probe:“): Zähne und Felle im Inventar, Status der
## Kette, auf dem Host zusätzlich Questkontext und gemeldeter Bestand je Peer.
func _quest_loot_log(label: String, world: Node) -> void:
	var player: PlayerCharacter = world.get_local_player()
	var quests := player.get_quests()
	var inventory: Inventory = world.get_local_inventory()
	print("Probe: %s – Peer %d: Wolfszahn %d, Zähes Wolfsfell %d; Status Zähne %s, Felle %s; Zahn verkaufbar %s" % [
			label, Network.get_local_peer_id(), inventory.count_item(&"wolfszahn"),
			inventory.count_item(&"wolfsfell_zaeh"), QuestRules.Status.keys()[quests.get_status(&"zaehne_fuers_dorf")],
			QuestRules.Status.keys()[quests.get_status(&"felle_fuer_den_schmied")],
			ItemInfo.is_sellable(&"wolfszahn")])
	if Network.is_host():
		for other: PlayerCharacter in world.get_all_players():
			print("Probe: %s – Host: Peer %d Questkontext %s, gemeldeter Bestand %s" % [label, other.peer_id,
					other.get_quests().host_loot_context(), other.get_quests().get_reported_stock()])
	_quest_log(label, world)


## Alle eigenen Leichen mit Beute in Reichweite plündern (wie Rechtsklick).
func _quest_loot_take(player: PlayerCharacter) -> int:
	var taken := 0
	for corpse in player.get_loot().get_lootable_corpses():
		if player.get_loot().is_in_loot_range(corpse) and player.get_loot().request_take_all(corpse) == "":
			taken += 1
	return taken


## Host: Wolf töten und die Beute je Peer zählen: {Peer: {Gegenstand: Anzahl}}.
func _quest_loot_kill(manager: EnemySpawnManager, world: Node, player: PlayerCharacter, at: Vector3) -> Dictionary:
	var wolf := await _loot_kill(manager, player, &"wolf_jung", 2, at)
	var result: Dictionary = {}
	if wolf == null:
		return result
	var corpse_loot: CorpseLoot = (world.get_loot_service() as LootService).get_corpse_loot(wolf.get_path())
	if corpse_loot != null:
		for peer in corpse_loot.get_peers():
			var items: Dictionary = {}
			for entry in corpse_loot.get_items(peer):
				items[entry["id"]] = int(items.get(entry["id"], 0)) + int(entry["count"])
			result[peer] = items
	return result


## Bildschirmfoto-Tour (#103): ohne Quest kein Zahn, mit Quest Zähne, ab 4
## keine mehr, Abgabe beim Schmied, Folgequest mit Fellen.
func _run_quest_loot_tour() -> void:
	var world := await _await_world()
	var manager := await _await_enemies()
	var smith := await _npc_find(&"schmied")
	if world == null or manager == null or smith == null:
		push_error("UiScreenshots: Spielwelt, Gegner oder Schmied fehlen")
		get_tree().quit(1)
		return
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	var players: Array = [player]
	var quests := player.get_quests()
	var inventory: Inventory = world.get_local_inventory()
	_quest_watch(player)
	_loot_watch(player)
	(world.get_loot_service() as LootService).set_seed(103)
	quests.request_dev("reset", "")
	inventory.clear()
	player.get_experience().request_dev("set_level", 3)
	await _bar_alive(players, 0.5)
	hud.get_level_up_banner().visible = false
	var center := _ai_point(Vector3(0, 0, 12))
	_ai_place(world, center + Vector3(1.6, 0, -3.4), center + Vector3(1.6, 0, 4))
	await _bar_alive(players, 7.0)
	_bar_mouse()
	# 1. Ohne Quest: fünf Wölfe, kein Wolfszahn.
	for i in 5:
		await _quest_loot_kill(manager, world, player, center + Vector3(-1.0 + i * 0.5, 0, 0.8))
		_quest_loot_take(player)
	await _bar_alive(players, 0.8)
	hud.open_window(&"bags")
	await _bar_alive(players, 0.5)
	_quest_loot_log("Tour ohne Quest", world)
	await _shot(_quest_loot_name("01_ohne_quest_kein_zahn"))
	hud.close_all_windows()
	# 2. Mit Quest: Wölfe, bis 4 Zähne da sind.
	quests.request_dev("accept", "zaehne_fuers_dorf")
	await _bar_alive(players, 0.5)
	var kills := 0
	while inventory.count_item(&"wolfszahn") < 4 and kills < 30:
		await _quest_loot_kill(manager, world, player, center + Vector3(-1.0 + (kills % 5) * 0.5, 0, 0.8))
		_quest_loot_take(player)
		await _bar_alive(players, 0.3)
		kills += 1
	print("Probe: Tour %d Kills bis %d Zähne" % [kills, inventory.count_item(&"wolfszahn")])
	hud.open_window(&"bags")
	await _bar_alive(players, 0.8)
	hud.get_level_up_banner().visible = false
	_quest_loot_log("Tour Zähne gesammelt", world)
	await _shot(_quest_loot_name("02_mit_quest_zaehne"))
	hud.close_all_windows()
	# 3. Ziel erfüllt: acht weitere Wölfe ohne Zahn.
	var before := inventory.count_item(&"wolfszahn")
	for i in 8:
		await _quest_loot_kill(manager, world, player, center + Vector3(-1.0 + (i % 5) * 0.5, 0, 0.8))
		_quest_loot_take(player)
	await _bar_alive(players, 0.8)
	print("Probe: Tour nach erfülltem Ziel %d → %d Zähne" % [before, inventory.count_item(&"wolfszahn")])
	hud.open_window(&"bags")
	await _bar_alive(players, 0.5)
	_quest_loot_log("Tour Ziel erfüllt", world)
	await _shot(_quest_loot_name("03_ziel_erfuellt_kein_zahn"))
	hud.close_all_windows()
	# 4. Abgabe beim Schmied (Dialog), danach „!“ für die Folgequest.
	_npc_place(world, smith, 3.5, 0.8, 1.6)
	await _bar_alive(players, 2.0)
	await _giver_talk(player, smith, players)
	_giver_choose(hud, "Abgabe: Zähne fürs Dorf")
	await _bar_alive(players, 0.4)
	_giver_choose(hud, "Quest abschließen")
	await _bar_alive(players, 1.5)
	hud.get_level_up_banner().visible = false
	player.get_interaction().close_dialog()
	_npc_place(world, smith, 7.0, 0.3, 1.2)
	await _bar_alive(players, 2.0)
	_quest_loot_log("Tour Zähne abgegeben", world)
	await _shot(_quest_loot_name("04_schmied_folgequest"))
	# 5. Questseite der Folgequest, annehmen.
	_npc_place(world, smith, 3.5, 0.8, 1.6)
	await _bar_alive(players, 1.5)
	await _giver_talk(player, smith, players)
	_giver_choose(hud, "Neue Quest: Felle für den Schmied")
	await _bar_alive(players, 0.4)
	await _shot(_quest_loot_name("05_questseite_felle"))
	_giver_choose(hud, "Annehmen")
	await _bar_alive(players, 0.8)
	# 6. Zurück zu den Wölfen: Felle bis 3.
	_ai_place(world, center + Vector3(1.6, 0, -3.4), center + Vector3(1.6, 0, 4))
	await _bar_alive(players, 2.0)
	kills = 0
	while inventory.count_item(&"wolfsfell_zaeh") < 3 and kills < 30:
		await _quest_loot_kill(manager, world, player, center + Vector3(-1.0 + (kills % 5) * 0.5, 0, 0.8))
		_quest_loot_take(player)
		await _bar_alive(players, 0.3)
		kills += 1
	print("Probe: Tour %d Kills bis %d Felle" % [kills, inventory.count_item(&"wolfsfell_zaeh")])
	hud.open_window(&"bags")
	await _bar_alive(players, 0.8)
	hud.get_level_up_banner().visible = false
	_quest_loot_log("Tour Felle gesammelt", world)
	await _shot(_quest_loot_name("06_felle_gesammelt"))
	hud.close_all_windows()
	quests.request_dev("turn_in", "felle_fuer_den_schmied")
	await _bar_alive(players, 1.0)
	hud.get_level_up_banner().visible = false
	_quest_loot_log("Tour Kette abgeschlossen", world)
	await _shot(_quest_loot_name("07_kette_abgeschlossen"))
	get_tree().quit()


## Zwei-Instanzen-Probe (#103), Host: hat selbst keine Quest, tötet Wölfe
## neben dem Client, bis dieser 4 Zähne gemeldet hat, dann acht weitere, und
## gibt die Beute je Peer aus. Wartet auf die Abgabe des Clients.
func _run_quest_loot_probe_host() -> void:
	var world := await _await_world()
	var manager := await _await_enemies()
	if world == null or manager == null:
		push_error("UiScreenshots: Spielwelt oder Gegner fehlen")
		get_tree().quit(1)
		return
	for i in 240:
		if world.get_all_players().size() >= 2:
			break
		await _wait(0.5)
	print("Probe: Client ist da")
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	var players: Array = world.get_all_players()
	var inventory: Inventory = world.get_local_inventory()
	_quest_watch(player)
	_loot_watch(player)
	(world.get_loot_service() as LootService).set_seed(103)
	# Beute je Peer direkt beim Würfeln (der Client plündert sofort).
	(world.get_loot_service() as LootService).loot_rolled.connect(
			func(_corpse: Unit, peer: int, _money: int, items: Array) -> void:
				var entries: PackedStringArray = []
				for entry: Dictionary in items:
					entries.append("%s ×%d" % [entry["id"], entry["count"]])
				print("Probe: Host würfelt für Peer %d: [%s]" % [peer, ", ".join(entries)]))
	player.get_quests().request_dev("reset", "")
	inventory.clear()
	var client: PlayerCharacter = null
	for other: PlayerCharacter in players:
		if other != player:
			client = other
	var center := _ai_point(Vector3(0, 0, 12))
	_ai_place(world, center + Vector3(1.6, 0, -3.4), center + Vector3(1.6, 0, 4))
	await _bar_alive(players, 3.0)
	hud.get_level_up_banner().visible = false
	_bar_mouse()
	var start := Time.get_ticks_msec()
	while client != null and is_instance_valid(client) and not client.get_quests().is_active(&"zaehne_fuers_dorf") \
			and Time.get_ticks_msec() - start < 60000:
		await _bar_alive(players, 0.2)
	await _bar_alive(players, 1.0)
	_quest_loot_log("Host, Client hat Zähne fürs Dorf", world)
	var totals := {}
	var kills := 0
	while client != null and is_instance_valid(client) \
			and int(client.get_quests().get_reported_stock().get("wolfszahn", 0)) < 4 and kills < 40:
		var rolled := await _quest_loot_kill(manager, world, player, center + Vector3(-1.0 + (kills % 5) * 0.5, 0, 0.8))
		for peer: int in rolled:
			var items: Dictionary = rolled[peer]
			print("Probe: Host Kill %d – Peer %d bekommt %s" % [kills + 1, peer, items])
			for id: StringName in items:
				var key := "%d:%s" % [peer, id]
				totals[key] = int(totals.get(key, 0)) + int(items[id])
		kills += 1
		await _bar_alive(players, 1.0)
	print("Probe: Host nach %d Kills bis Ziel erfüllt – Summen %s" % [kills, totals])
	_quest_loot_log("Host, Client hat 4 Zähne", world)
	await _shot(_quest_loot_name("host_1_kein_zahn_ohne_quest"))
	var after := {}
	for i in 8:
		var rolled := await _quest_loot_kill(manager, world, player, center + Vector3(-1.0 + (i % 5) * 0.5, 0, 0.8))
		for peer: int in rolled:
			var items: Dictionary = rolled[peer]
			print("Probe: Host Kill nach Ziel %d – Peer %d bekommt %s" % [i + 1, peer, items])
			for id: StringName in items:
				var key := "%d:%s" % [peer, id]
				after[key] = int(after.get(key, 0)) + int(items[id])
		await _bar_alive(players, 0.6)
	print("Probe: Host acht Kills nach erfülltem Ziel – Summen %s" % [after])
	start = Time.get_ticks_msec()
	while client != null and is_instance_valid(client) and not client.get_quests().is_done(&"zaehne_fuers_dorf") \
			and Time.get_ticks_msec() - start < 60000:
		await _bar_alive(players, 0.2)
	await _bar_alive(players, 1.0)
	_quest_loot_log("Host, Client hat abgegeben", world)
	await _shot(_quest_loot_name("host_2_client_abgegeben"))
	start = Time.get_ticks_msec()
	while world.get_all_players().size() > 1 and Time.get_ticks_msec() - start < 60000:
		await _bar_alive(players, 0.2)
	_quest_loot_log("Host, Client hat die Sitzung verlassen", world)
	get_tree().quit()


## Zwei-Instanzen-Probe (#103), Client: nimmt Zähne fürs Dorf an, plündert
## seine Leichen, bis 4 Zähne da sind, plündert danach weiter (keine Zähne
## mehr) und gibt ab; die Folgequest ist danach verfügbar.
func _run_quest_loot_probe_client() -> void:
	var world := await _await_world()
	if world == null:
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	var quests := player.get_quests()
	var inventory: Inventory = world.get_local_inventory()
	_quest_watch(player)
	_loot_watch(player)
	var center := _ai_point(Vector3(0, 0, 12))
	_ai_place(world, center + Vector3(-1.6, 0, -3.4), center + Vector3(-1.6, 0, 4))
	await _wait(3.0)
	hud.get_level_up_banner().visible = false
	_bar_mouse()
	quests.request_dev("reset", "")
	inventory.clear()
	await _wait(0.5)
	_quest_loot_log("Client vor der Annahme", world)
	quests.request_dev("accept", "zaehne_fuers_dorf")
	await _wait(1.0)
	var start := Time.get_ticks_msec()
	while inventory.count_item(&"wolfszahn") < 4 and Time.get_ticks_msec() - start < 120000:
		_quest_loot_take(player)
		await _wait(0.3)
	await _wait(1.0)
	hud.get_level_up_banner().visible = false
	hud.open_window(&"bags")
	await _wait(0.5)
	_quest_loot_log("Client hat 4 Zähne", world)
	await _shot(_quest_loot_name("client_1_vier_zaehne"))
	hud.close_all_windows()
	# Weiter plündern, während der Host acht Wölfe tötet: keine Zähne mehr.
	var teeth := inventory.count_item(&"wolfszahn")
	start = Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 14000:
		_quest_loot_take(player)
		await _wait(0.3)
	print("Probe: Client nach erfülltem Ziel %d → %d Zähne" % [teeth, inventory.count_item(&"wolfszahn")])
	_quest_loot_log("Client nach weiteren Kills", world)
	quests.request_dev("turn_in", "zaehne_fuers_dorf")
	await _wait(1.5)
	hud.get_level_up_banner().visible = false
	_quest_loot_log("Client hat abgegeben", world)
	await _shot(_quest_loot_name("client_2_abgegeben_folgequest_verfuegbar"))
	await _wait(3.0)
	get_tree().quit()


# --- Gruppe (#104) ---------------------------------------------------------------

## Dateiname mit Fenstergröße: gruppe_1280x720_<label>.
func _party_name(label: String) -> String:
	var size := get_tree().root.size
	return "gruppe_%dx%d_%s" % [size.x, size.y, label]


## Eigener Stand im Log („Probe:“): Gruppenrahmen (Name, Stufe, Leben,
## Ressource, Auren, tot, in Reichweite, Tönung), Ziel und die letzten Zeilen
## des Log-Bereichs.
func _party_log(label: String, world: Node) -> void:
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	var parts: PackedStringArray = []
	for frame in hud.get_party_frames().get_frames():
		var unit := frame.get_unit()
		var bar := frame.get_node(^"%ResourceBar") as ProgressBar
		var auras := frame.get_node(^"%AuraSlot") as AuraBar
		var text := "%s St.%s Leben %s, %s, Auren %d%s%s, Tönung %s" % [
				(frame.get_node(^"%NameLabel") as Label).text, (frame.get_node(^"%LevelLabel") as Label).text,
				(frame.get_node(^"%HealthText") as Label).text,
				bar.tooltip_text if bar.visible else "ohne Ressource",
				auras.get_child_count() if auras.visible else 0,
				", TOT" if frame.is_party_dead() else "",
				"" if frame.is_party_in_range() else ", AUSSER REICHWEITE",
				frame.modulate]
		if unit != null and player != null:
			text += " (%.0f m)" % player.global_position.distance_to(unit.global_position)
		parts.append(text)
	var targeting := player.get_targeting() if player != null else null
	var target := targeting.target if targeting != null else null
	var lines: PackedStringArray = []
	var general := hud.get_node(^"MessageLog").get_node(^"%GeneralLines")
	for line in general.get_children():
		if line is Label:
			lines.append((line as Label).text)
	if lines.size() > 4:
		lines = lines.slice(lines.size() - 4)
	print("Probe: %s – Peer %d: Gruppenrahmen %d sichtbar=%s [%s]; Ziel %s; Log [%s]" % [label,
			Network.get_local_peer_id(), parts.size(), hud.get_party_frames().visible, " | ".join(parts),
			target.get_unit_name() if target != null else "–", " | ".join(lines)])


## Linksklick auf einen Gruppenrahmen wie mit der Maus (über die Eingabe des
## Fensters); kommt er nicht an, direkt über gui_input.
func _party_click(world: Node, frame: UnitFrame) -> void:
	var targeting: Targeting = (world.get_local_player() as PlayerCharacter).get_targeting()
	var before := targeting.target
	var at := get_viewport().get_final_transform() * frame.get_global_rect().get_center()
	get_viewport().warp_mouse(at)
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = at
		click.global_position = at
		Input.parse_input_event(click)
	await get_tree().process_frame
	await get_tree().process_frame
	if targeting.target == before:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		frame.gui_input.emit(click)
		print("Probe: Klick über gui_input (Fenstereingabe kam nicht an)")
	else:
		print("Probe: Klick über die Fenstereingabe angekommen")


## Taste drücken und loslassen wie auf der Tastatur (z. B. F2).
func _party_key(key: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
	await get_tree().process_frame
	await get_tree().process_frame


## Eigene Erfahrung im Log ausgeben („Probe:“).
func _party_watch(player: PlayerCharacter) -> void:
	player.get_experience().experience_gained.connect(func(amount: int, source: StringName, source_name: String) -> void:
		print("Probe: Peer %d Erfahrung +%d (%s, %s)" % [Network.get_local_peer_id(), amount, source, source_name]))


## Zwei-Instanzen-Probe (#104), Host: zeigt die Gruppenrahmen, gibt dem
## ersten Mitglied Auren und Schaden, wählt es per Klick und F2, setzt es
## außer Reichweite (Teleport des Hosts), tötet Wölfe mit dem Mitglied nah
## bzw. fern, tötet das Mitglied (grau) und belebt es wieder. Wartet, bis es
## die Sitzung verlässt (Log-Meldung, Rahmen weg). Weitere Clients (bis 4)
## stehen nur daneben und füllen die Rahmen.
func _run_party_probe_host() -> void:
	var world := await _await_world()
	var manager := await _await_enemies()
	if world == null or manager == null:
		push_error("UiScreenshots: Spielwelt oder Gegner fehlen")
		get_tree().quit(1)
		return
	for i in 240:
		if world.get_all_players().size() >= 2:
			break
		await _wait(0.5)
	# Kurz auf weitere Clients warten (für das Bild mit mehreren Rahmen).
	await _wait(6.0)
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	var targeting := player.get_targeting()
	_party_watch(player)
	var members := Party.get_members(get_tree())
	print("Probe: Host sieht %d Mitglieder" % members.size())
	if members.is_empty():
		push_error("UiScreenshots: kein Mitglied")
		get_tree().quit(1)
		return
	var first: PlayerCharacter = members[0]
	var center := _ai_point(Vector3(0, 0, 12))
	_ai_place(world, center + Vector3(1.6, 0, -3.4), center + Vector3(1.6, 0, 4))
	for i in members.size():
		members[i].server_teleport(world._on_ground(Transform3D(Basis.IDENTITY, center + Vector3(-1.4 - i * 1.4, 0.3, -3.4))))
	await _bar_alive([player], 3.0)
	hud.get_level_up_banner().visible = false
	_bar_mouse()
	# Auren (Buffs und Debuffs) und Schaden beim ersten Mitglied.
	for aura_id: StringName in [&"blutrausch", &"flammenschild", &"gegner_verlangsamung", &"gegner_blutung"]:
		var data := load("res://data/auras/%s.tres" % aura_id) as AuraData
		if data != null:
			first.get_combat().apply_aura(data, null if data.is_debuff else player)
	first.get_stats().set_health(first.get_stats().max_health * 0.62)
	await _bar_alive([player], 1.0)
	_party_log("Host, alle nah", world)
	await _shot(_party_name("host_01_gruppenrahmen"))
	# Klick auf den Rahmen wählt das Mitglied.
	targeting.select(null)
	await _party_click(world, hud.get_party_frames().get_frames()[0])
	await _bar_alive([player], 0.6)
	_bar_mouse()
	_party_log("Host, nach Klick", world)
	await _shot(_party_name("host_02_klick_waehlt_mitglied"))
	# F2 wählt Mitglied 1.
	targeting.select(null)
	await _party_key(KEY_F2)
	await _bar_alive([player], 0.3)
	_party_log("Host, nach F2", world)
	targeting.select(null)
	# Außer Reichweite: Mitglied 70 m weg.
	first.server_teleport(world._on_ground(Transform3D(Basis.IDENTITY, center + Vector3(-1.4, 0.3, -73.4))))
	var start := Time.get_ticks_msec()
	while Party.is_in_range(player, first) and Time.get_ticks_msec() - start < 8000:
		await _bar_alive([player], 0.2)
	await _bar_alive([player], 1.0)
	_party_log("Host, Mitglied außer Reichweite", world)
	await _shot(_party_name("host_03_ausser_reichweite"))
	# Wolf töten, während das Mitglied weit weg ist: es bekommt nichts.
	var own_before := player.get_experience().experience
	var first_before := first.get_experience().experience
	await _loot_kill(manager, player, &"wolf_jung", 3, center + Vector3(0, 0, 0.8))
	print("Probe: Host Kill mit Mitglied fern – Host +%d, Mitglied 1 +%d" % [
			player.get_experience().experience - own_before, first.get_experience().experience - first_before])
	# Zurückholen und gemeinsam töten.
	first.server_teleport(world._on_ground(Transform3D(Basis.IDENTITY, center + Vector3(-1.4, 0.3, -3.4))))
	start = Time.get_ticks_msec()
	while not Party.is_in_range(player, first) and Time.get_ticks_msec() - start < 8000:
		await _bar_alive([player], 0.2)
	await _bar_alive([player], 1.0)
	own_before = player.get_experience().experience
	first_before = first.get_experience().experience
	await _loot_kill(manager, player, &"wolf_jung", 3, center + Vector3(0, 0, 0.8))
	print("Probe: Host Kill mit Mitglied nah – Host +%d, Mitglied 1 +%d (Gruppe %d)" % [
			player.get_experience().experience - own_before, first.get_experience().experience - first_before,
			Party.get_members(get_tree()).size() + 1])
	hud.get_level_up_banner().visible = false
	# Tot: Rahmen grau.
	Combat.deal_damage(null, first, first.get_stats().health + 1.0, &"physisch")
	await _bar_alive([player], 1.5)
	_party_log("Host, Mitglied tot", world)
	await _shot(_party_name("host_04_tot_grau"))
	# Tot und weit weg zugleich.
	first.server_teleport(world._on_ground(Transform3D(Basis.IDENTITY, center + Vector3(-1.4, 0.3, -73.4))))
	await _bar_alive([player], 2.0)
	_party_log("Host, Mitglied tot und fern", world)
	first.server_teleport(world._on_ground(Transform3D(Basis.IDENTITY, center + Vector3(-1.4, 0.3, -3.4))))
	await _bar_alive([player], 1.5)
	(world.get_revival() as RevivalService).host_revive(first, 100.0, 100.0, false)
	await _bar_alive([player], 1.5)
	_party_log("Host, Mitglied wiederbelebt", world)
	# Warten, bis das erste Mitglied die Sitzung verlässt.
	start = Time.get_ticks_msec()
	while is_instance_valid(first) and first.is_inside_tree() and Time.get_ticks_msec() - start < 90000:
		await _bar_alive([player], 0.2)
	await _bar_alive([player], 1.5)
	_bar_mouse()
	_party_log("Host, Mitglied hat die Sitzung verlassen", world)
	await _shot(_party_name("host_05_verlassen_log"))
	get_tree().quit()


## Zwei-Instanzen-Probe (#104), Client: wartet auf die Gruppenrahmen und
## fotografiert, was der Host tut (Host außer Reichweite, eigener Tod),
## wählt den Host mit F2 und verlässt dann die Sitzung. Weitere Clients
## (nicht als Erster beigetreten) warten nur, bis die Sitzung endet.
func _run_party_probe_client() -> void:
	var world := await _await_world()
	if world == null:
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	_party_watch(player)
	var start := Time.get_ticks_msec()
	while not hud.get_party_frames().visible and Time.get_ticks_msec() - start < 60000:
		await _wait(0.2)
	var own := Network.get_local_player_info()
	var main_client := true
	for info in Network.get_players():
		if info.peer_id != 1 and info.peer_id != own.peer_id and info.join_order < own.join_order:
			main_client = false
	if not main_client:
		print("Probe: weiterer Client (Beitritt %d), wartet" % own.join_order)
		while Network.is_online():
			await _wait(0.5)
		get_tree().quit()
		return
	await _wait(9.0)
	hud.get_level_up_banner().visible = false
	_bar_mouse()
	_party_log("Client, alle nah", world)
	await _shot(_party_name("client_01_gruppenrahmen"))
	var host := world.get_player(1) as PlayerCharacter
	start = Time.get_ticks_msec()
	while Party.is_in_range(player, host) and Time.get_ticks_msec() - start < 60000:
		await _wait(0.2)
	await _wait(1.0)
	_party_log("Client, Host außer Reichweite", world)
	await _shot(_party_name("client_02_host_ausser_reichweite"))
	start = Time.get_ticks_msec()
	while not player.is_dead() and Time.get_ticks_msec() - start < 60000:
		await _wait(0.2)
	await _wait(1.2)
	_party_log("Client, selbst tot", world)
	await _shot(_party_name("client_03_selbst_tot"))
	start = Time.get_ticks_msec()
	while player.is_dead() and Time.get_ticks_msec() - start < 60000:
		await _wait(0.2)
	await _wait(1.5)
	player.get_targeting().select(null)
	await _party_key(KEY_F2)
	await _wait(0.5)
	hud.get_level_up_banner().visible = false
	_party_log("Client, nach F2", world)
	await _shot(_party_name("client_04_f2_waehlt_host"))
	Network.leave_session()
	await _wait(0.5)
	get_tree().quit()


# --- Händler (#116) ----------------------------------------------------------------

const MERCHANT_NPC := &"haendlerin"
const MERCHANT_TRADE_TEXT := "Zeigt mir Eure Waren."


## Dateiname mit Fenstergröße: haendler_1280x720_<label>.
func _merchant_name(label: String) -> String:
	var size := get_tree().root.size
	return "haendler_%dx%d_%s" % [size.x, size.y, label]


## Stand von Vorrat, Geld, Rückkauf und Fenster im Log („Probe:“).
func _merchant_log(label: String, world: Node, npc: Npc) -> void:
	var player: PlayerCharacter = world.get_local_player()
	var merchant := player.get_merchant()
	var hud: Hud = world.get_hud()
	var stock := npc.get_stock()
	var inventory := merchant.get_inventory()
	print("Probe: %s – Peer %d, Vorrat %s, Geld %s, Rückkauf %d, Fenster %s, Zeilen [%s]" % [label,
			Network.get_local_peer_id(), Array(stock.stock) if stock != null else [],
			ItemInfo.money_text(inventory.money if inventory != null else 0), merchant.get_buyback().size(),
			"offen" if hud.is_window_open(&"merchant") else "zu", " | ".join(hud.get_merchant_panel().get_row_texts())])


## Meldungen und Log-Zeilen des Handels auch in der Konsole ausgeben.
func _merchant_watch(player: PlayerCharacter) -> void:
	var merchant := player.get_merchant()
	merchant.merchant_failed.connect(func(message: String) -> void:
		print("Probe: Peer %d Meldung „%s“" % [Network.get_local_peer_id(), message]))
	merchant.trade_done.connect(func(message: String) -> void:
		print("Probe: Peer %d Log „%s“" % [Network.get_local_peer_id(), message]))


## Händlerin ansprechen und „Zeigt mir Eure Waren.“ wählen.
func _merchant_open(world: Node, npc: Npc, side: float) -> void:
	var player: PlayerCharacter = world.get_local_player()
	_npc_place(world, npc, 3.2, side, 1.4)
	await _wait(2.0)
	_npc_right_click(player, npc)
	await _wait(1.0)
	(world.get_hud() as Hud).get_npc_dialog().choose_text(MERCHANT_TRADE_TEXT)
	await _wait(0.5)


## Taschenfenster des HUD.
func _merchant_bag_panel(hud: Hud) -> InventoryPanel:
	var area := hud.get_hud_window(&"bags").get_content_area()
	return area.get_child(0) as InventoryPanel if area.get_child_count() > 0 else null


## Rechtsklick auf den ersten Stapel des Gegenstands in der Tasche (wie mit der Maus).
func _merchant_right_click_item(hud: Hud, inventory: Inventory, item_id: StringName) -> void:
	var place := inventory.find_item(item_id)
	var slot := _merchant_bag_panel(hud).get_item_slot(place.x, place.y) if place.x >= 0 else null
	if slot == null:
		print("Probe: %s nicht in der Tasche" % item_id)
		return
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = true
	slot._gui_input(event)


## Bildschirmfoto-Tour (#116): Zeiger, Dialog, Händlerfenster mit Tooltip,
## Kauf, Menge kaufen, „Nicht genug Geld.“, Verkauf per Rechtsklick,
## nicht verkäuflich, Plunder verkaufen, Rückkauf, Ausverkauft, Nachfüllen,
## Weggehen.
func _run_merchant_tour() -> void:
	var world := await _await_world()
	var npc: Npc = (await _npc_find(MERCHANT_NPC)) if world != null else null
	if world == null or npc == null:
		push_error("UiScreenshots: Spielwelt oder Händlerin nicht gefunden")
		get_tree().quit(1)
		return
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	var merchant := player.get_merchant()
	var inventory := merchant.get_inventory()
	var input := player.get_node(^"PlayerInput") as PlayerInput
	var players: Array = [player]
	_merchant_watch(player)
	var rng := RandomNumberGenerator.new()
	rng.seed = 116
	hud.get_npc_dialog().set_rng(rng)
	inventory.clear()
	inventory.money = 100
	inventory.add_item(&"wolfsfell", 3)
	inventory.add_item(&"zahn_zerbrochen", 4)
	inventory.add_item(&"wolfspelz_zerrissen", 2)
	inventory.add_item(&"brief_versiegelt", 1)
	# 1. Zeiger „merchant“ über der Händlerin.
	_npc_place(world, npc, 6.0, 0.3, 1.0)
	await _bar_alive(players, 3.0)
	hud.get_level_up_banner().visible = false
	await _npc_mouse_on(npc, input)
	print("Probe: Zeiger über der Händlerin: %s" % input.get_world_cursor())
	await _shot(_merchant_name("01_zeiger_merchant"))
	_npc_cursor_hide()
	# 2. Dialog mit „Zeigt mir Eure Waren.“
	_npc_place(world, npc, 3.2, 0.5, 1.4)
	await _bar_alive(players, 2.0)
	_npc_right_click(player, npc)
	await _bar_alive(players, 1.0)
	_bar_mouse()
	await _shot(_merchant_name("02_dialog_option"))
	# 3. Händlerfenster statt Dialog, Taschen offen.
	hud.get_npc_dialog().choose_text(MERCHANT_TRADE_TEXT)
	await _bar_alive(players, 0.6)
	_merchant_log("Tour Fenster offen", world, npc)
	await _shot(_merchant_name("03_haendlerfenster"))
	# 4. Tooltip einer Ware.
	var panel := hud.get_merchant_panel()
	var slot := panel.get_row_slot(1)
	var tip := await _show_tooltip(hud, slot._make_custom_tooltip("") as Control, slot)
	tip.position.x = slot.get_global_rect().end.x + 12.0
	await _bar_alive(players, 0.3)
	await _shot(_merchant_name("04_tooltip_ware"))
	tip.queue_free()
	# 5. Klick kauft ein Schwert: Vorrat sinkt, Log-Zeile.
	panel.click_row(1)
	await _bar_alive(players, 0.6)
	_merchant_log("Tour Schwert gekauft", world, npc)
	await _shot(_merchant_name("05_kauf_vorrat_sinkt"))
	# 6. Umschalt + Klick: Menge kaufen.
	panel.click_row(0, true)
	await _bar_alive(players, 0.3)
	var dialog := panel.get_quantity_dialog()
	if dialog != null:
		dialog.set_amount(5)
	await _bar_alive(players, 0.3)
	await _shot(_merchant_name("06_menge_kaufen"))
	if dialog != null:
		dialog._on_confirm()
	await _bar_alive(players, 0.6)
	_merchant_log("Tour 5 Brot gekauft", world, npc)
	await _shot(_merchant_name("07_menge_gekauft"))
	# 7. Nicht genug Geld für die Lederkappe (Preis rot).
	panel.click_row(2)
	await _bar_alive(players, 0.3)
	_merchant_log("Tour zu wenig Geld", world, npc)
	await _shot(_merchant_name("08_nicht_genug_geld"))
	# 8. Rechtsklick in der Tasche verkauft den ganzen Stapel.
	_merchant_right_click_item(hud, inventory, &"wolfsfell")
	await _bar_alive(players, 0.6)
	_merchant_log("Tour Wolfsfell verkauft", world, npc)
	await _shot(_merchant_name("09_verkauf_rechtsklick"))
	# 9. Questgegenstand: nicht verkäuflich.
	_merchant_right_click_item(hud, inventory, &"brief_versiegelt")
	await _bar_alive(players, 0.3)
	await _shot(_merchant_name("10_nicht_verkaeuflich"))
	# 10. Plunder verkaufen.
	panel.sell_junk()
	await _bar_alive(players, 0.6)
	_merchant_log("Tour Plunder verkauft", world, npc)
	await _shot(_merchant_name("11_plunder_verkauft"))
	# 11. Reiter Rückkauf, dann zurückkaufen.
	panel.show_tab(MerchantPanel.TAB_BUYBACK)
	await _bar_alive(players, 0.6)
	await _shot(_merchant_name("12_rueckkauf"))
	panel.click_row(panel.get_row_texts().size() - 1)
	await _bar_alive(players, 0.6)
	_merchant_log("Tour zurückgekauft", world, npc)
	await _shot(_merchant_name("13_zurueckgekauft"))
	# 12. Letztes Schwert: ausverkauft, nach 30 s +1.
	panel.show_tab(MerchantPanel.TAB_BUY)
	inventory.money = 500
	panel.click_row(1)
	await _bar_alive(players, 0.5)
	panel.click_row(1)
	await _bar_alive(players, 0.5)
	_merchant_log("Tour ausverkauft", world, npc)
	await _shot(_merchant_name("14_ausverkauft"))
	var sword := npc.get_stock().index_of(&"schwert_rostig")
	var start := Time.get_ticks_msec()
	while npc.get_stock().get_amount(sword) < 1 and Time.get_ticks_msec() - start < 70000:
		await _bar_alive(players, 0.5)
	await _bar_alive(players, 0.5)
	_merchant_log("Tour nachgefüllt", world, npc)
	await _shot(_merchant_name("15_nachgefuellt"))
	# 13. Weggehen: Fenster schließt ab 8 m.
	_npc_place(world, npc, 11.0, 0.3, 1.0)
	await _bar_alive(players, 1.5)
	_merchant_log("Tour weggegangen", world, npc)
	await _shot(_merchant_name("16_weg_fenster_zu"))
	get_tree().quit()


## Zwei-Instanzen-Probe (#116), Host: öffnet das Händlerfenster, sobald der
## Client da ist, kauft ein Schwert (Vorrat 2 → 1 bei beiden), kauft
## gleichzeitig mit dem Client das letzte (nur einer bekommt es) und wartet
## auf das Nachfüllen. Gibt den Vorrat aus, bis der Client geht.
func _run_merchant_probe_host() -> void:
	var world := await _await_world()
	if world == null:
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	for i in 240:
		if world.get_all_players().size() >= 2:
			break
		await _wait(0.5)
	print("Probe: Client ist da")
	var npc := await _npc_find(MERCHANT_NPC)
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	var inventory := player.get_merchant().get_inventory()
	var players: Array = world.get_all_players()
	_merchant_watch(player)
	inventory.money = 500
	await _merchant_open(world, npc, 0.6)
	hud.get_level_up_banner().visible = false
	_bar_mouse()
	# Warten, bis auch der Client mit der Händlerin spricht.
	var start := Time.get_ticks_msec()
	while npc.get_talker_peers().size() < 2 and Time.get_ticks_msec() - start < 60000:
		await _bar_alive(players, 0.2)
	await _bar_alive(players, 2.0)
	_merchant_log("Host, beide beim Händler", world, npc)
	await _shot(_merchant_name("host_1_fenster"))
	var panel := hud.get_merchant_panel()
	var sword := npc.get_stock().index_of(&"schwert_rostig")
	panel.click_row(1)
	await _bar_alive(players, 2.0)
	_merchant_log("Host hat ein Schwert gekauft", world, npc)
	await _shot(_merchant_name("host_2_vorrat_1"))
	# Gleichzeitig mit dem Client (beide 2 s nach Vorrat 1) das letzte kaufen.
	panel.click_row(1)
	await _bar_alive(players, 1.5)
	_merchant_log("Host nach dem Kauf der letzten Ware", world, npc)
	await _shot(_merchant_name("host_3_letzte_ware"))
	start = Time.get_ticks_msec()
	while npc.get_stock().get_amount(sword) < 1 and Time.get_ticks_msec() - start < 70000:
		await _bar_alive(players, 0.5)
	await _bar_alive(players, 0.5)
	_merchant_log("Host nachgefüllt", world, npc)
	await _shot(_merchant_name("host_4_nachgefuellt"))
	# Warten, bis der Client die Sitzung verlässt.
	start = Time.get_ticks_msec()
	while world.get_all_players().size() > 1 and Time.get_ticks_msec() - start < 120000:
		await _bar_alive(players, 0.5)
	await _bar_alive(players, 1.0)
	_merchant_log("Host, Client hat verlassen", world, npc)
	get_tree().quit()


## Zwei-Instanzen-Probe (#116), Client: öffnet das Fenster, sieht den Vorrat
## nach dem Kauf des Hosts sinken, wünscht gleichzeitig die letzte Ware
## („Ausverkauft.“), verkauft, kauft zurück, verkauft Plunder, „Nicht genug
## Geld.“, Menge kaufen, wartet auf das Nachfüllen, geht weg und verlässt
## die Sitzung.
func _run_merchant_probe_client() -> void:
	var world := await _await_world()
	var npc: Npc = (await _npc_find(MERCHANT_NPC)) if world != null else null
	if world == null or npc == null:
		print("Probe: Client sieht keine Händlerin")
		get_tree().quit(1)
		return
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	var merchant := player.get_merchant()
	var inventory := merchant.get_inventory()
	_merchant_watch(player)
	var rng := RandomNumberGenerator.new()
	rng.seed = 116
	hud.get_npc_dialog().set_rng(rng)
	# Eigenes Geld und Gegenstände wie über das Entwickler-Panel (nur die
	# eigene Tasche; der Host sieht sie nicht).
	inventory.clear()
	inventory.money = 200
	inventory.add_item(&"wolfsfell", 3)
	inventory.add_item(&"zahn_zerbrochen", 4)
	await _wait(5.0)
	await _merchant_open(world, npc, -0.6)
	hud.get_level_up_banner().visible = false
	_bar_mouse()
	var stock := npc.get_stock()
	var sword := stock.index_of(&"schwert_rostig")
	_merchant_log("Client, Fenster offen", world, npc)
	await _shot(_merchant_name("client_1_fenster"))
	var start := Time.get_ticks_msec()
	while stock.get_amount(sword) != 1 and Time.get_ticks_msec() - start < 60000:
		await get_tree().process_frame
	await _wait(0.5)
	_merchant_log("Client sieht den Kauf des Hosts", world, npc)
	await _shot(_merchant_name("client_2_vorrat_sinkt"))
	# Gleichzeitig mit dem Host die letzte Ware (beide 2 s nach Vorrat 1).
	await _wait(1.5)
	var panel := hud.get_merchant_panel()
	panel.click_row(1)
	await _wait(1.5)
	_merchant_log("Client nach dem Wunsch auf die letzte Ware", world, npc)
	await _shot(_merchant_name("client_3_letzte_ware"))
	# Verkauf per Rechtsklick, Rückkauf, Plunder.
	_merchant_right_click_item(hud, inventory, &"wolfsfell")
	await _wait(1.0)
	_merchant_log("Client hat verkauft", world, npc)
	await _shot(_merchant_name("client_4_verkauf"))
	panel.show_tab(MerchantPanel.TAB_BUYBACK)
	await _wait(0.5)
	await _shot(_merchant_name("client_5_rueckkauf"))
	panel.click_row(0)
	await _wait(1.0)
	_merchant_log("Client hat zurückgekauft", world, npc)
	await _shot(_merchant_name("client_6_zurueckgekauft"))
	panel.show_tab(MerchantPanel.TAB_BUY)
	panel.sell_junk()
	await _wait(1.0)
	_merchant_log("Client hat Plunder verkauft", world, npc)
	await _shot(_merchant_name("client_7_plunder"))
	inventory.money = 10
	panel.click_row(2)
	await _wait(0.5)
	_merchant_log("Client zu wenig Geld", world, npc)
	await _shot(_merchant_name("client_8_nicht_genug_geld"))
	inventory.money = 200
	panel.click_row(0, true)
	await _wait(0.3)
	var dialog := panel.get_quantity_dialog()
	if dialog != null:
		dialog.set_amount(3)
	await _wait(0.3)
	await _shot(_merchant_name("client_9_menge_kaufen"))
	if dialog != null:
		dialog._on_confirm()
	await _wait(1.0)
	_merchant_log("Client hat 3 Brot gekauft", world, npc)
	start = Time.get_ticks_msec()
	while stock.get_amount(sword) < 1 and Time.get_ticks_msec() - start < 70000:
		await _wait(0.5)
	await _wait(0.5)
	_merchant_log("Client nachgefüllt", world, npc)
	await _shot(_merchant_name("client_10_nachgefuellt"))
	# Weggehen: Fenster schließt; dann die Sitzung verlassen.
	_npc_place(world, npc, 11.0, -0.3, 1.0)
	await _wait(1.5)
	_merchant_log("Client weggegangen", world, npc)
	await _shot(_merchant_name("client_11_weg_fenster_zu"))
	Network.leave_session()
	await _wait(0.5)
	get_tree().quit()


# --- Klassenlehrer (#117) ----------------------------------------------------------

const TRAINER_WARRIOR := &"kriegerlehrer"
const TRAINER_MAGE := &"magierlehrerin"
const TRAINER_LEARN_TEXT := "Was werde ich noch lernen?"
const TRAINER_CHOOSE_TEXT := "Spezialisierung wählen"


## Dateiname mit Fenstergröße: lehrer_1280x720_<label>.
func _trainer_name(label: String) -> String:
	var size := get_tree().root.size
	return "lehrer_%dx%d_%s" % [size.x, size.y, label]


## Spielkonstante spezialisierung_nur_beim_lehrer für diese Instanz setzen
## (wie eine geänderte spielkonstanten.csv; nur dieses Werkzeug).
func _trainer_constant(value: float) -> void:
	var row := Data.row("spielkonstanten", TrainerRules.SPEC_ONLY_CONSTANT)
	if row != null:
		row.values["wert"] = value
	print("Probe: Peer %d setzt %s = %d" % [Network.get_local_peer_id(), TrainerRules.SPEC_ONLY_CONSTANT, int(value)])


## Inhalt des Talentfensters.
func _trainer_panel(hud: Hud) -> TalentPanel:
	var area := hud.get_hud_window(&"talents").get_content_area()
	return area.get_child(0) as TalentPanel if area.get_child_count() > 0 else null


## Offene Rückfrage (MessageDialog) des HUD oder null.
func _trainer_message(hud: Hud) -> MessageDialog:
	for child in hud.get_children():
		if child is MessageDialog and not child.is_queued_for_deletion():
			return child
	return null


## Stand von Dialog, Talenten und Talentfenster im Log („Probe:“).
func _trainer_log(label: String, world: Node) -> void:
	var player: PlayerCharacter = world.get_local_player()
	var hud: Hud = world.get_hud()
	var talents := player.get_talents()
	var interaction := player.get_interaction()
	var dialog := hud.get_npc_dialog()
	var dialog_text := "zu"
	if interaction.is_talking():
		var rows: PackedStringArray = []
		for entry in dialog.get_ability_entries():
			rows.append("%s (%s)" % [entry.get_ability().display_name, (entry.get_node(^"%InfoLabel") as Label).text])
		dialog_text = "„%s“ Seite %s, Text „%s“, Zeilen [%s], Antworten [%s]" % [
				interaction.get_npc().get_unit_name(), dialog.get_page(), dialog.get_text(), ", ".join(rows),
				" | ".join(dialog.get_button_texts())]
	var panel := _trainer_panel(hud)
	var panel_text := "zu"
	if panel != null and hud.is_window_open(&"talents"):
		var buttons := panel.get_buttons()
		var choose: Button = buttons["choose"]
		var switch: Button = buttons["switch"]
		panel_text = "Wählen %s%s, Wechseln %s%s, Hinweise „%s“" % [
				"sichtbar" if choose.visible else "–", " (aus: %s)" % choose.tooltip_text if choose.disabled else "",
				"sichtbar" if switch.visible else "–", " (aus: %s)" % switch.tooltip_text if switch.disabled else "",
				panel.get_status_text().replace("\n", " / ")]
	print("Probe: %s – Peer %d, Stufe %d, Spezialisierung „%s“, Konstante %d, Dialog %s, Talentfenster %s" % [label,
			Network.get_local_peer_id(), player.get_level(), talents.get_spec_id(),
			int(Data.konstante(TrainerRules.SPEC_ONLY_CONSTANT)), dialog_text, panel_text])


## Meldungen des Hosts zu Talenten auch in der Konsole ausgeben.
func _trainer_watch(player: PlayerCharacter) -> void:
	player.get_talents().request_failed.connect(func(reason: String) -> void:
		print("Probe: Peer %d Ablehnung des Hosts „%s“" % [Network.get_local_peer_id(), reason]))
	_npc_watch(player)


## Lehrer ansprechen (Rechtsklick wie mit der Maus).
func _trainer_talk(world: Node, npc: Npc, side: float, players: Array) -> void:
	var player: PlayerCharacter = world.get_local_player()
	_npc_place(world, npc, 3.0, side, 1.4)
	await _bar_alive(players, 1.5)
	_npc_right_click(player, npc)
	await _bar_alive(players, 0.8)


## Tooltip-Text an einem Button zeigen (wie beim Überfahren mit der Maus).
func _trainer_tip(hud: Hud, button: Button) -> PanelContainer:
	var label := Label.new()
	label.theme_type_variation = &"BodyText"
	label.text = button.tooltip_text
	var tip := await _show_tooltip(hud, label, button)
	var rect := button.get_global_rect()
	tip.position = Vector2(rect.position.x, rect.position.y - tip.size.y - 8.0)
	return tip


## Bildschirmfoto-Tour (#117): Zeiger, Dialog, „Was werde ich noch lernen?“
## mit Tooltip, nichts mehr zu lernen, Abweisung bei der Magierlehrerin,
## Talentfenster mit Konstante 1 fern vom Lehrer und am Lehrer.
func _run_trainer_tour() -> void:
	var world := await _await_world()
	var npc: Npc = (await _npc_find(TRAINER_WARRIOR)) if world != null else null
	var mage_npc: Npc = (await _npc_find(TRAINER_MAGE)) if world != null else null
	if world == null or npc == null or mage_npc == null:
		push_error("UiScreenshots: Spielwelt oder Lehrer nicht gefunden")
		get_tree().quit(1)
		return
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	var talents := player.get_talents()
	var input := player.get_node(^"PlayerInput") as PlayerInput
	var players: Array = [player]
	var dialog := hud.get_npc_dialog()
	_trainer_watch(player)
	var rng := RandomNumberGenerator.new()
	rng.seed = 117
	dialog.set_rng(rng)
	talents.request_dev("reset_spec")
	player.get_experience().request_dev("set_level", 1)
	await _bar_alive(players, 0.5)
	hud.get_level_up_banner().visible = false
	# 1. Zeiger „trainer“ über dem Kriegerlehrer.
	_npc_place(world, npc, 6.0, 0.3, 1.0)
	await _bar_alive(players, 3.0)
	await _npc_mouse_on(npc, input)
	print("Probe: Zeiger über dem Kriegerlehrer: %s" % input.get_world_cursor())
	await _shot(_trainer_name("01_zeiger_trainer"))
	_npc_cursor_hide()
	# 2. Dialog: Begrüßung und „Was werde ich noch lernen?“ (Stufe 1).
	await _trainer_talk(world, npc, 0.5, players)
	_bar_mouse()
	_trainer_log("Tour Dialog Stufe 1", world)
	await _shot(_trainer_name("02_dialog_start"))
	# 3. Seite mit den kommenden Fähigkeiten.
	dialog.choose_text(TRAINER_LEARN_TEXT)
	await _bar_alive(players, 0.5)
	_trainer_log("Tour Was werde ich noch lernen", world)
	await _shot(_trainer_name("03_was_werde_ich_lernen"))
	# 4. Tooltip der ersten Fähigkeit.
	var entries := dialog.get_ability_entries()
	if not entries.is_empty():
		var entry := entries[0]
		var entry_tip := await _show_tooltip(hud, entry._make_custom_tooltip("") as Control, entry)
		entry_tip.position.x = entry.get_global_rect().end.x + 12.0
		await _bar_alive(players, 0.3)
		await _shot(_trainer_name("04_tooltip_faehigkeit"))
		entry_tip.queue_free()
	# 5. Stufe 9: nichts mehr zu lernen.
	player.get_experience().request_dev("set_level", 9)
	await _bar_alive(players, 0.5)
	hud.get_level_up_banner().visible = false
	dialog.choose_text("Zurück")
	dialog.choose_text(TRAINER_LEARN_TEXT)
	await _bar_alive(players, 0.5)
	_trainer_log("Tour nichts mehr zu lernen", world)
	await _shot(_trainer_name("05_nichts_mehr_zu_lernen"))
	dialog.choose_text("Auf Wiedersehen.")
	# 6. Magierlehrerin weist den Krieger ab.
	await _trainer_talk(world, mage_npc, -0.5, players)
	_bar_mouse()
	_trainer_log("Tour Abweisung", world)
	await _shot(_trainer_name("06_abweisung_fremde_klasse"))
	dialog.choose_text("Auf Wiedersehen.")
	# 7. Stufe 12, Konstante 1, fern vom Lehrer: Talentfenster deaktiviert.
	player.get_experience().request_dev("set_level", 12)
	_trainer_constant(1.0)
	_npc_place(world, npc, 16.0, 0.2, 1.0)
	await _bar_alive(players, 1.5)
	hud.get_level_up_banner().visible = false
	hud.open_window(&"talents")
	var panel := _trainer_panel(hud)
	panel._refresh_state()
	await _bar_alive(players, 0.5)
	_trainer_log("Tour fern vom Lehrer", world)
	var choose: Button = panel.get_buttons()["choose"]
	var tip := await _trainer_tip(hud, choose)
	await _bar_alive(players, 0.3)
	await _shot(_trainer_name("07_talente_nur_beim_lehrer"))
	tip.queue_free()
	# 8. Wunsch trotzdem an den Host: abgelehnt.
	talents.request_choose_spec(&"warrior_bollwerk")
	await _bar_alive(players, 0.3)
	_trainer_log("Tour Ablehnung fern vom Lehrer", world)
	await _shot(_trainer_name("08_ablehnung_fern"))
	hud.close_window(&"talents")
	# 9. Am Lehrer: „Spezialisierung wählen“ öffnet das Talentfenster.
	await _bar_alive(players, 2.0)
	await _trainer_talk(world, npc, 0.5, players)
	_bar_mouse()
	await _shot(_trainer_name("09_dialog_spezialisierung"))
	dialog.choose_text(TRAINER_CHOOSE_TEXT)
	await _bar_alive(players, 0.5)
	_trainer_log("Tour Talentfenster am Lehrer", world)
	await _shot(_trainer_name("10_talente_am_lehrer"))
	# 10. Wählen mit Rückfrage, dann gewählt.
	panel.press_choose()
	await _bar_alive(players, 0.4)
	await _shot(_trainer_name("11_rueckfrage"))
	var message := _trainer_message(hud)
	if message != null:
		(message.get_node(^"%ConfirmButton") as Button).pressed.emit()
	await _bar_alive(players, 0.6)
	_trainer_log("Tour gewählt", world)
	await _shot(_trainer_name("12_gewaehlt"))
	# Aufräumen: Wahl aufheben (am Lehrer), Konstante zurück.
	talents.request_clear_spec()
	await _bar_alive(players, 0.3)
	_trainer_constant(0.0)
	get_tree().quit()


## Zwei-Instanzen-Probe (#117), Host (Krieger): Konstante 1, steht beim
## Kriegerlehrer und gibt aus, was er vom Client sieht (Gesprächspartner,
## übertragene Spezialisierung), bis der Client geht.
func _run_trainer_probe_host() -> void:
	var world := await _await_world()
	if world == null:
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	_trainer_constant(1.0)
	for i in 240:
		if world.get_all_players().size() >= 2:
			break
		await _wait(0.5)
	print("Probe: Client ist da")
	var npc := await _npc_find(TRAINER_WARRIOR)
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	var players: Array = world.get_all_players()
	_trainer_watch(player)
	player.get_experience().request_dev("set_level", 12)
	player.get_talents().request_dev("reset_spec")
	await _trainer_talk(world, npc, 0.7, players)
	hud.get_level_up_banner().visible = false
	_bar_mouse()
	var last := ""
	var start := Time.get_ticks_msec()
	var shots := 0
	while world.get_all_players().size() > 1 and Time.get_ticks_msec() - start < 180000:
		var parts: PackedStringArray = []
		for other in world.get_all_players():
			if other != player:
				parts.append("Peer %d Stufe %d Spezialisierung „%s“, am Lehrer (Host) %s" % [other.peer_id,
						other.get_level(), other.get_talents().get_spec_id(), TrainerRules.host_is_at_trainer(other)])
		var line := "; ".join(parts) + " · Gesprächspartner %s" % [npc.get_talker_peers()]
		if line != last:
			print("Probe: Host sieht %s" % line)
			last = line
			if shots < 6:
				shots += 1
				await _shot(_trainer_name("host_%d" % shots))
		await _bar_alive(players, 0.2)
	print("Probe: Host, Client hat verlassen")
	_trainer_constant(0.0)
	get_tree().quit()


## Zwei-Instanzen-Probe (#117), Client (Krieger): Konstante 1; sieht „Was
## werde ich noch lernen?“, wünscht die Spezialisierung fern vom Lehrer
## (abgelehnt), wählt am Kriegerlehrer, wird bei der Magierlehrerin
## abgewiesen, will fern vom Lehrer wechseln (abgelehnt) und verlässt die
## Sitzung.
func _run_trainer_probe_client() -> void:
	var world := await _await_world()
	var npc: Npc = (await _npc_find(TRAINER_WARRIOR)) if world != null else null
	var mage_npc: Npc = (await _npc_find(TRAINER_MAGE)) if world != null else null
	if world == null or npc == null or mage_npc == null:
		print("Probe: Client sieht keine Lehrer")
		get_tree().quit(1)
		return
	_trainer_constant(1.0)
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	var talents := player.get_talents()
	var dialog := hud.get_npc_dialog()
	var players: Array = [player]
	_trainer_watch(player)
	var rng := RandomNumberGenerator.new()
	rng.seed = 117
	dialog.set_rng(rng)
	await _wait(3.0)
	talents.request_dev("reset_spec")
	player.get_experience().request_dev("set_level", 4)
	await _wait(1.5)
	hud.get_level_up_banner().visible = false
	# 1. „Was werde ich noch lernen?“ auf Stufe 4.
	await _trainer_talk(world, npc, -0.6, players)
	dialog.choose_text(TRAINER_LEARN_TEXT)
	await _wait(0.5)
	_bar_mouse()
	_trainer_log("Client Was werde ich noch lernen", world)
	await _shot(_trainer_name("client_1_was_werde_ich_lernen"))
	dialog.choose_text("Auf Wiedersehen.")
	# 2. Stufe 12, fern vom Lehrer: Wunsch abgelehnt.
	player.get_experience().request_dev("set_level", 12)
	_npc_place(world, npc, 16.0, -0.2, 1.0)
	await _wait(2.0)
	hud.get_level_up_banner().visible = false
	hud.open_window(&"talents")
	await _wait(0.3)
	talents.request_choose_spec(&"warrior_berserker")
	await _wait(1.0)
	_trainer_log("Client fern vom Lehrer", world)
	await _shot(_trainer_name("client_2_ablehnung_fern"))
	hud.close_window(&"talents")
	# 3. Am Lehrer wählen.
	await _trainer_talk(world, npc, -0.6, players)
	dialog.choose_text(TRAINER_CHOOSE_TEXT)
	await _wait(0.5)
	_trainer_log("Client Talentfenster am Lehrer", world)
	talents.request_choose_spec(&"warrior_berserker")
	await _wait(1.0)
	_trainer_log("Client gewählt", world)
	await _shot(_trainer_name("client_3_gewaehlt_am_lehrer"))
	hud.close_window(&"talents")
	dialog.choose_text("Auf Wiedersehen.")
	# 4. Magierlehrerin weist ab.
	await _trainer_talk(world, mage_npc, -0.6, players)
	_bar_mouse()
	_trainer_log("Client Abweisung", world)
	await _shot(_trainer_name("client_4_abweisung"))
	dialog.choose_text("Auf Wiedersehen.")
	# 5. Fern vom Lehrer wechseln: abgelehnt.
	_npc_place(world, npc, 16.0, -0.2, 1.0)
	await _wait(1.5)
	talents.request_clear_spec()
	await _wait(1.0)
	_trainer_log("Client Wechseln fern vom Lehrer", world)
	await _shot(_trainer_name("client_5_wechseln_abgelehnt"))
	# Aufräumen am Lehrer, dann die Sitzung verlassen.
	await _trainer_talk(world, npc, -0.6, players)
	talents.request_clear_spec()
	await _wait(1.0)
	_trainer_log("Client aufgeräumt", world)
	Network.leave_session()
	await _wait(0.5)
	get_tree().quit()


# --- Sammelobjekte (#125) ----------------------------------------------------------

const GATHER_QUEST := &"kraeuter_fuer_alma"
const GATHER_ITEM := &"wiesenkraut"


## Dateiname mit Fenstergröße: sammeln_1280x720_<label>.
func _gather_name(label: String) -> String:
	var size := get_tree().root.size
	return "sammeln_%dx%d_%s" % [size.x, size.y, label]


## Die Kräuterbüsche der Wolfswiese, nach Namen sortiert.
func _gather_bushes() -> Array[GatherNode]:
	var result: Array[GatherNode] = []
	for node in get_tree().get_nodes_in_group(GatherNode.GROUP):
		if node is GatherNode:
			result.append(node)
	result.sort_custom(func(a: GatherNode, b: GatherNode) -> bool: return String(a.name) < String(b.name))
	return result


## Eigene Figur 2,2 m hinter und side × 1,3 m neben den Busch stellen, Blick
## nach Norden (-Z): Der Busch steht dann neben der eigenen Figur im Bild
## statt hinter ihr (in Sammelreichweite, rund 2,6 m).
func _gather_place(world: Node, bush: GatherNode, side: float) -> void:
	var at := bush.global_position + Vector3(side * 1.3, 0, 2.2)
	_ai_place(world, at, at + Vector3(0, 0, -6.0))


## Bildschirmposition des Buschs (Mitte der Kugel).
func _gather_screen(bush: GatherNode) -> Vector2:
	var camera := get_viewport().get_camera_3d()
	return camera.unproject_position(bush.global_position + Vector3.UP * 0.35) if camera != null else Vector2.ZERO


## Maus auf den Busch und den Zeiger, den PlayerInput dort setzt, ins Bild
## legen (der echte Zeiger fehlt im Viewport-Bild).
func _gather_mouse_on(bush: GatherNode, input: PlayerInput) -> StringName:
	var at := _gather_screen(bush)
	get_viewport().warp_mouse(at)
	for i in 3:
		await get_tree().physics_frame
	var shape := input.cursor_at(at)
	_npc_cursor_overlay(shape, at)
	print("Probe: Zeiger über %s: %s" % [bush.name, shape])
	return shape


## Rechtsklick auf den Busch (wie mit der Maus über PlayerInput).
func _gather_right_click(player: PlayerCharacter, bush: GatherNode) -> bool:
	var input := player.get_node(^"PlayerInput") as PlayerInput
	var used: bool = input._try_gather_at(_gather_screen(bush))
	print("Probe: Rechtsklick auf %s – %s" % [bush.name, "gesammelt" if used else "nicht getroffen"])
	return used


## Eigene Meldungen des Sammelns auch in der Konsole ausgeben.
func _gather_watch(player: PlayerCharacter) -> void:
	var gather := player.get_gather()
	gather.gather_received.connect(func(items: Array) -> void:
		for line in GameWorld.gather_messages(items):
			print("Probe: Log „%s“" % line))
	gather.gather_failed.connect(func(message: String) -> void: print("Probe: Meldung „%s“" % message))


## Stand im Log („Probe:“): Kräuter im Inventar, Questfortschritt, Zustand
## jedes Buschs für die eigene Figur; auf dem Host zusätzlich die Sperren je
## Peer und ob der Host dem Peer das Sammeln laut Quest erlauben würde.
func _gather_log(label: String, world: Node) -> void:
	var player: PlayerCharacter = world.get_local_player()
	var gather := player.get_gather()
	var quests := player.get_quests()
	var inventory: Inventory = world.get_local_inventory()
	var bushes: PackedStringArray = []
	for bush in _gather_bushes():
		bushes.append("%s %s%s%s %.1f m" % [bush.name, "sichtbar" if bush.is_mesh_visible() else "ausgeblendet",
				", glitzert" if bush.has_sparkle() else "",
				(", gesperrt %.0f s" % gather.lock_time_left(bush)) if gather.is_locked(bush) else "",
				bush.horizontal_distance_to(player)])
	var status := "nicht angenommen"
	if quests.is_active(GATHER_QUEST):
		status = "aktiv"
	elif quests.is_done(GATHER_QUEST):
		status = "abgeschlossen"
	print("Probe: %s – Peer %d: Wiesenkraut %d, Quest %s [%s], Büsche [%s]" % [label, Network.get_local_peer_id(),
			inventory.count_item(GATHER_ITEM), status, ", ".join(quests.get_goal_lines(GATHER_QUEST)),
			"; ".join(bushes)])
	if Network.is_host():
		var service: GatherService = world.get_gather_service()
		for other: PlayerCharacter in world.get_all_players():
			var locks: PackedStringArray = []
			var locked: Dictionary = service.get_locks(other.peer_id)
			for path: NodePath in locked:
				locks.append("%s %.0f s" % [String(path).get_file(), locked[path]])
			print("Probe: %s – Host: Peer %d Sperren [%s], braucht Kraut %s, Bestand %s" % [label, other.peer_id,
					", ".join(locks), GatherService.host_needs_item(other, _gather_bushes()[0]),
					other.get_quests().get_reported_stock()])


## Bildschirmfoto-Tour (#125): ohne Quest, mit Quest, Inventar voll,
## gesammelt mit Log, wieder erschienen, Ziel erfüllt.
func _run_gather_tour() -> void:
	var world := await _await_world()
	if world == null or _gather_bushes().size() < 3:
		push_error("UiScreenshots: Spielwelt oder Sammelobjekte fehlen")
		get_tree().quit(1)
		return
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	var players: Array = [player]
	var input := player.get_node(^"PlayerInput") as PlayerInput
	var gather := player.get_gather()
	var service: GatherService = world.get_gather_service()
	var quests := player.get_quests()
	var inventory: Inventory = world.get_local_inventory()
	var bushes := _gather_bushes()
	_gather_watch(player)
	_quest_watch(player)
	quests.request_dev("reset", "")
	inventory.clear()
	player.get_experience().request_dev("set_level", 3)
	await _bar_alive(players, 0.5)
	hud.get_level_up_banner().visible = false
	_gather_place(world, bushes[0], 1.0)
	await _bar_alive(players, 4.0)
	# 1. Ohne Quest: sichtbar, kein Glitzern, Zeiger Standard.
	await _gather_mouse_on(bushes[0], input)
	_gather_log("Tour ohne Quest", world)
	await _shot(_gather_name("01_ohne_quest"))
	_npc_cursor_hide()
	# 2. Quest angenommen: Glitzern, Zeiger „Plündern“.
	quests.request_dev("accept", String(GATHER_QUEST))
	await _bar_alive(players, 1.0)
	await _gather_mouse_on(bushes[0], input)
	_gather_log("Tour mit Quest", world)
	await _shot(_gather_name("02_mit_quest_glitzern"))
	_npc_cursor_hide()
	# 3. Inventar voll: Meldung oben in der Mitte, der Busch bleibt.
	_loot_fill(inventory)
	_gather_right_click(player, bushes[0])
	await _bar_alive(players, 0.5)
	_bar_mouse()
	_gather_log("Tour Inventar voll", world)
	await _shot(_gather_name("03_inventar_voll"))
	inventory.clear()
	await _bar_alive(players, 2.5)
	# 4. Rechtsklick sammelt: Log, Zielzeile, Busch ausgeblendet.
	_gather_right_click(player, bushes[0])
	await _bar_alive(players, 1.0)
	_bar_mouse()
	_gather_log("Tour gesammelt", world)
	await _shot(_gather_name("04_gesammelt_log"))
	# 5. Nach respawn_s (Uhr vorgestellt) wieder da.
	var respawn := bushes[0].get_respawn_s() + 1.0
	service.time_offset += respawn
	gather.time_offset += respawn
	await _bar_alive(players, 0.5)
	_gather_log("Tour nach respawn_s", world)
	await _shot(_gather_name("05_wiedererschienen"))
	# 6. Taste F an zwei weiteren Büschen: Ziel erfüllt, nichts glitzert mehr.
	for bush: GatherNode in [bushes[1], bushes[2]]:
		_gather_place(world, bush, 0.6)
		await _bar_alive(players, 1.5)
		input._interact()
		await _bar_alive(players, 0.8)
	_gather_place(world, bushes[0], 1.0)
	await _bar_alive(players, 1.5)
	_bar_mouse()
	_gather_log("Tour Ziel erfüllt", world)
	await _shot(_gather_name("06_ziel_erfuellt"))
	quests.request_dev("reset", "")
	inventory.clear()
	await _bar_alive(players, 0.5)
	get_tree().quit()


## Zwei-Instanzen-Probe (#125), Host: ohne Quest am selben Busch wie der
## Client; sieht, dass der Busch bei ihm sichtbar bleibt, kann ihn ohne
## Quest nicht sammeln, nimmt dann die Quest an und sammelt ihn selbst.
## Wartet, bis der Client die Sitzung verlässt.
func _run_gather_probe_host() -> void:
	var world := await _await_world()
	if world == null or _gather_bushes().is_empty():
		push_error("UiScreenshots: Spielwelt oder Sammelobjekte fehlen")
		get_tree().quit(1)
		return
	for i in 240:
		if world.get_all_players().size() >= 2:
			break
		await _wait(0.5)
	print("Probe: Client ist da")
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	var players: Array = world.get_all_players()
	var service: GatherService = world.get_gather_service()
	var inventory: Inventory = world.get_local_inventory()
	var bush := _gather_bushes()[0]
	var path := bush.get_path()
	var client: PlayerCharacter = null
	for other: PlayerCharacter in players:
		if other != player:
			client = other
	var client_peer := client.peer_id if client != null else 0
	_gather_watch(player)
	_quest_watch(player)
	service.gathered.connect(func(p: PlayerCharacter, node_path: NodePath, item: StringName, count: int) -> void:
		print("Probe: Host – Peer %d hat %s ×%d an %s gesammelt" % [p.peer_id, item, count,
				String(node_path).get_file()]))
	player.get_quests().request_dev("reset", "")
	inventory.clear()
	_gather_place(world, bush, 1.0)
	await _bar_alive(players, 3.0)
	hud.get_level_up_banner().visible = false
	_bar_mouse()
	_gather_log("Host Start", world)
	# Warten, bis der Client die Quest hat.
	var start := Time.get_ticks_msec()
	while is_instance_valid(client) and not client.get_quests().is_active(GATHER_QUEST) \
			and Time.get_ticks_msec() - start < 90000:
		await _bar_alive(players, 0.2)
	await _bar_alive(players, 0.5)
	print("Probe: Host ohne Quest – Prüfung des Hosts für sich selbst: „%s“, eigene Anzeige: sammelbar %s" % [
			service.host_gather(player, path), player.get_gather().can_gather(bush)])
	_gather_log("Host, Client hat die Quest", world)
	await _shot(_gather_name("host_1_client_hat_quest"))
	# Warten, bis der Client den Busch gesammelt hat.
	start = Time.get_ticks_msec()
	while is_instance_valid(client) and not service.is_locked(client_peer, path) \
			and Time.get_ticks_msec() - start < 90000:
		await _bar_alive(players, 0.2)
	await _bar_alive(players, 0.5)
	_gather_log("Host, Client hat gesammelt", world)
	await _shot(_gather_name("host_2_busch_beim_host_sichtbar"))
	# Host nimmt die Quest an und sammelt denselben Busch.
	player.get_quests().request_dev("accept", String(GATHER_QUEST))
	await _bar_alive(players, 1.0)
	_gather_right_click(player, bush)
	await _bar_alive(players, 1.0)
	_bar_mouse()
	_gather_log("Host hat denselben Busch gesammelt", world)
	await _shot(_gather_name("host_3_selbst_gesammelt"))
	# Warten, bis der Client geht (er sammelt nach respawn_s noch einmal).
	start = Time.get_ticks_msec()
	var logged_again := false
	while world.get_all_players().size() > 1 and Time.get_ticks_msec() - start < 300000:
		if not logged_again and service.get_locks(client_peer).is_empty():
			logged_again = true
			print("Probe: Host – Sperre des Clients abgelaufen (nach %.0f s)" % ((Time.get_ticks_msec() - start) / 1000.0))
		await _bar_alive(players, 0.5)
	await _bar_alive(players, 1.0)
	print("Probe: Host, Client hat verlassen – Sperren des Clients %s, ausstehend %s" % [
			service.get_locks(client_peer), service.is_pending(client_peer)])
	_gather_log("Host Ende", world)
	player.get_quests().request_dev("reset", "")
	inventory.clear()
	await _bar_alive(players, 0.5)
	get_tree().quit()


## Zwei-Instanzen-Probe (#125), Client: ohne Quest nicht sammelbar, nimmt
## Kräuter für Alma an, sammelt per Rechtsklick (Busch bei ihm weg), wartet
## respawn_s, sammelt erneut und verlässt die Sitzung.
func _run_gather_probe_client() -> void:
	var world := await _await_world()
	if world == null or _gather_bushes().is_empty():
		print("Probe: Client sieht keine Sammelobjekte")
		get_tree().quit(1)
		return
	var hud: Hud = world.get_hud()
	var player: PlayerCharacter = world.get_local_player()
	var input := player.get_node(^"PlayerInput") as PlayerInput
	var gather := player.get_gather()
	var quests := player.get_quests()
	var inventory: Inventory = world.get_local_inventory()
	var bush := _gather_bushes()[0]
	_gather_watch(player)
	_quest_watch(player)
	_gather_place(world, bush, -1.0)
	await _wait(3.0)
	hud.get_level_up_banner().visible = false
	quests.request_dev("reset", "")
	inventory.clear()
	await _wait(1.0)
	# 1. Ohne Quest: nicht sammelbar, Zeiger Standard.
	print("Probe: Client ohne Quest – Wunsch: „%s“" % gather.request_gather(bush))
	await _gather_mouse_on(bush, input)
	_gather_log("Client ohne Quest", world)
	await _shot(_gather_name("client_1_ohne_quest"))
	_npc_cursor_hide()
	# 2. Quest annehmen: Glitzern, Zeiger „Plündern“.
	quests.request_dev("accept", String(GATHER_QUEST))
	await _wait(1.5)
	await _gather_mouse_on(bush, input)
	_gather_log("Client mit Quest", world)
	await _shot(_gather_name("client_2_mit_quest_glitzern"))
	_npc_cursor_hide()
	# 3. Rechtsklick: gesammelt, Busch bei ihm ausgeblendet.
	_gather_right_click(player, bush)
	await _wait(1.5)
	_bar_mouse()
	_gather_log("Client hat gesammelt", world)
	await _shot(_gather_name("client_3_gesammelt_log"))
	print("Probe: Client erneut am gesperrten Busch – Wunsch: „%s“" % gather.request_gather(bush))
	# Zeit für den Host (Quest annehmen, selbst sammeln).
	await _wait(6.0)
	_gather_log("Client nach dem Host", world)
	await _shot(_gather_name("client_4_nach_dem_host"))
	# 4. Nach respawn_s wieder sammelbar.
	var start := Time.get_ticks_msec()
	while gather.is_locked(bush) and Time.get_ticks_msec() - start < 180000:
		await _wait(0.5)
	await _wait(1.0)
	_gather_log("Client nach respawn_s", world)
	await _shot(_gather_name("client_5_wiedererschienen"))
	_gather_right_click(player, bush)
	await _wait(1.5)
	_bar_mouse()
	_gather_log("Client hat erneut gesammelt", world)
	await _shot(_gather_name("client_6_erneut_gesammelt"))
	quests.request_dev("reset", "")
	inventory.clear()
	await _wait(1.0)
	Network.leave_session()
	await _wait(0.5)
	get_tree().quit()


# --- Bau-Modus (#105) ----------------------------------------------------------------

## Dateiname mit Fenstergröße: bau_1280x720_<label>.
func _build_name(label: String) -> String:
	var size := get_tree().root.size
	return "bau_%dx%d_%s" % [size.x, size.y, label]


## Stand im Log („Probe:“): Sitzung, Bau-Modus, Pause, aktive Kamera, Figur.
func _build_log(label: String, world: Node, mode: BuildMode) -> void:
	var camera := get_viewport().get_camera_3d()
	var player: PlayerCharacter = world.get_local_player()
	print("Probe: %s – online %s, Bau-Modus %s, pausiert %s, Kamera %s %s, Figur %s, Status „%s“" % [label,
			Network.is_online(), mode.is_active(), get_tree().paused, camera.name if camera != null else "–",
			camera.global_position if camera != null else Vector3.ZERO,
			player.global_position if player != null else Vector3.ZERO, mode.get_status_text()])


## Bildschirmfoto-Tour (#105): gesperrt in der Sitzung, Bau-Modus mit
## Werkzeugleiste, Flugkamera an anderer Stelle, zurück im Spiel.
func _run_build_tour() -> void:
	var world := await _await_world()
	var mode: BuildMode = world.get_build_mode() if world != null and world.has_method(&"get_build_mode") else null
	if mode == null:
		push_error("UiScreenshots: Spielwelt oder Bau-Modus fehlen")
		get_tree().quit(1)
		return
	var player: PlayerCharacter = world.get_local_player()
	var players: Array = [player]
	var hud: Hud = world.get_hud()
	mode.message_shown.connect(func(message: String) -> void: print("Probe: Meldung „%s“" % message))
	if _build_probe:
		# Zwei-Instanzen-Probe: auf den Client warten.
		for i in 240:
			if world.get_all_players().size() >= 2:
				break
			await _wait(0.5)
		print("Probe: Client ist da (%d Spieler)" % world.get_all_players().size())
	await _bar_alive(players, 3.0)
	hud.get_level_up_banner().visible = false
	_bar_mouse()
	# 1. In der Sitzung (gehostet): F12 zeigt nur die Meldung.
	var f12 := InputEventAction.new()
	f12.action = BuildMode.TOGGLE_ACTION
	f12.pressed = true
	Input.parse_input_event(f12)
	await _bar_alive(players, 0.6)
	_build_log("Tour in der Sitzung", world, mode)
	await _shot(_build_name("01_gesperrt_in_sitzung"))
	if _build_probe:
		# Warten, bis der Client die Sitzung verlassen hat.
		for i in 240:
			if world.get_all_players().size() < 2:
				break
			await _wait(0.5)
		_build_log("Host, Client hat verlassen", world, mode)
	# Sitzung verlassen: offline, dieselbe Welt läuft weiter.
	Network.leave_session()
	await _bar_alive(players, 3.5)
	var start_position := player.global_position
	var player_camera := get_viewport().get_camera_3d()
	# 2. F12 offline: Bau-Modus mit Werkzeugleiste, Welt pausiert.
	Input.parse_input_event(f12)
	await _wait(0.6)
	_build_log("Tour Bau-Modus an", world, mode)
	await _shot(_build_name("02_bau_modus_werkzeugleiste"))
	# 3. Flugkamera an anderer Stelle: schräg über dem Dorf, Blick auf die
	# pausierte Figur; dann eine Sekunde vorwärts geflogen.
	var camera := mode.get_camera()
	var from := start_position + Vector3(34, 26, 30)
	var dir := start_position - from
	camera.set_pose(from, atan2(-dir.x, -dir.z), atan2(dir.y, Vector2(dir.x, dir.z).length()))
	camera.fly(1.0, Vector3(0, 0, -1), false, false)
	await _wait(0.6)
	_build_log("Tour Flugkamera", world, mode)
	await _shot(_build_name("03_flugkamera_andere_stelle"))
	# 4.–7. Auswahl, Verschieben, Drehen, Markierungen, Rückgängig (#131).
	await _build_edit_shots(mode)
	# 9.–11. Speichern in Kopien unter user:// (#132).
	if not await _build_save_shots(mode):
		get_tree().quit(1)
		return
	# 13.–18. Asset-Katalog, Setzen, Löschen, Rückgängig (#106).
	if not await _build_catalog_shots(mode):
		get_tree().quit(1)
		return
	# 19.–22. Spawner im Trainingsgelände bearbeiten und speichern (#107).
	if not await _build_spawner_shots(mode):
		get_tree().quit(1)
		return
	# 23.–27. Spawner in der Wolfswiese anlegen, kopieren, löschen (#139).
	if not await _build_spawner_create_shots(mode):
		get_tree().quit(1)
		return
	# 8. F12: zurück im Spiel, Spielerkamera, Figur unverändert.
	Input.parse_input_event(f12)
	await _bar_alive(players, 0.8)
	_build_log("Tour zurück im Spiel", world, mode)
	print("Probe: Spielerkamera wieder aktiv %s, Figur bewegt %.2f m" % [
			get_viewport().get_camera_3d() == player_camera, player.global_position.distance_to(start_position)])
	await _shot(_build_name("08_zurueck_im_spiel"))
	# 12. Spielmenü → „Spiel beenden“ mit Ungespeichertem: Rückfrage (#132).
	await _build_leave_shot(hud, mode, players)
	get_tree().quit()


## Flugkamera auf at richten, von at + offset aus.
func _build_look(mode: BuildMode, at: Vector3, offset: Vector3) -> void:
	var from := at + offset
	var dir := at - from
	mode.get_camera().set_pose(from, atan2(-dir.x, -dir.z), atan2(dir.y, Vector2(dir.x, dir.z).length()))


## Stand der Auswahl im Log („Probe:“).
func _build_edit_log(label: String, mode: BuildMode) -> void:
	var node := mode.get_selected()
	print("Probe: %s – Auswahl %s, Wert %s, Verlauf %d (Rückgängig %s, Wiederholen %s), Ungespeichert %s, Markierungen %d" % [
			label, BuildSelection.node_path_of(node) if node != null else "–",
			BuildSelection.get_value(node) if node != null else {}, mode.history.undo_count(),
			not mode.get_undo_button().disabled, not mode.get_redo_button().disabled,
			mode.changes.get_dirty_zones(), mode.get_overlay().get_marker_count()])


## Bildschirmfotos zu #131 im Startdorf: Auswahl mit Infofeld, verschoben
## und gedreht, Markierungen unsichtbarer Punkte, Zustand nach Rückgängig.
func _build_edit_shots(mode: BuildMode) -> void:
	var village: WorldZone = null
	for zone in get_tree().get_nodes_in_group(WorldZone.GROUP):
		if zone.name == "Startdorf":
			village = zone
	var tool := mode.get_active_tool() as BuildSelectTool
	if village == null or tool == null:
		push_error("UiScreenshots: Startdorf oder Werkzeug „Auswahl“ fehlen")
		return
	var house := village.get_node(^"Buildings/House2") as Node3D
	var camera := mode.get_camera()
	# 4. Haus anklicken: Umriss und Infofeld.
	var house_center := house.global_position + Vector3(0, 3, 0)
	_build_look(mode, house_center, Vector3(-6, 14, 24))
	await _wait(0.3)
	var at_house := camera.unproject_position(house_center)
	tool.press(at_house)
	tool.release(at_house)
	await _wait(0.4)
	_build_edit_log("Tour Haus ausgewählt", mode)
	await _shot(_build_name("04_auswahl_infofeld"))
	# 5. Ziehen (4 m), zwei Pfeiltasten (1 m) und zweimal R (30° nach rechts).
	var grab := mode.ray_hit_box(at_house, house)
	tool.press(at_house)
	tool.drag_to(camera.unproject_position(grab + Vector3(-4, 0, 0)))
	tool.release(camera.unproject_position(grab + Vector3(-4, 0, 0)))
	mode.nudge_selected(Vector2(0, 1))
	mode.nudge_selected(Vector2(0, 1))
	mode.rotate_selected(1)
	mode.rotate_selected(1)
	await _wait(0.4)
	_build_edit_log("Tour Haus verschoben und gedreht", mode)
	await _shot(_build_name("05_verschoben_gedreht"))
	# 6. Unsichtbare Punkte: Markierungen am Dorfplatz, Teleportpunkt gewählt.
	var teleport := village.get_node(^"Points/Teleport") as Node3D
	_build_look(mode, village.global_position + Vector3(0, 0, -6), Vector3(-3, 8, 12))
	mode.select_node(teleport)
	await _wait(0.4)
	_build_edit_log("Tour Markierungen", mode)
	await _shot(_build_name("06_markierungen_punkte"))
	# 7. Alles rückgängig: Haus wieder an der alten Stelle, nichts ungespeichert.
	while mode.undo():
		pass
	_build_look(mode, house_center, Vector3(-6, 14, 24))
	await _wait(0.4)
	_build_edit_log("Tour nach Rückgängig", mode)
	await _shot(_build_name("07_nach_rueckgaengig"))


## Ablage der Tour (#132): Kopien der Gebiets-Szenen, Sicherungen, ein
## gestelltes Editor-Layout. Die echten Gebiets-Szenen werden nie geschrieben.
const BUILD_TOUR_DIR := "user://bau_tour"


## Ordner unter user://bau_tour samt Inhalt löschen.
func _build_remove_dir(path: String) -> void:
	if not path.begins_with(BUILD_TOUR_DIR) or not DirAccess.dir_exists_absolute(path):
		return
	for sub in DirAccess.get_directories_at(path):
		_build_remove_dir(path.path_join(sub))
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)


## Speichern der Tour umleiten: Jede Gebiets-Szene wird beim ersten
## Speichern nach user://bau_tour/<Pfad> kopiert und nur die Kopie
## geschrieben. Dazu ein Editor-Layout, in dem dorf.tscn „offen“ ist (Hinweis).
func _build_redirect_saves(mode: BuildMode) -> void:
	_build_remove_dir(BUILD_TOUR_DIR)
	DirAccess.make_dir_recursive_absolute(BUILD_TOUR_DIR)
	var saver := mode.saver
	saver.backup_dir = BUILD_TOUR_DIR.path_join("sicherung")
	saver.check_dir = BUILD_TOUR_DIR.path_join("pruefung")
	saver.editor_layout_path = BUILD_TOUR_DIR.path_join("editor_layout.cfg")
	var layout := ConfigFile.new()
	layout.set_value("EditorNode", "open_scenes", PackedStringArray(["res://scenes/world/zones/dorf.tscn"]))
	layout.save(saver.editor_layout_path)
	saver.path_resolver = func(zone_path: String) -> String:
		var copy := BUILD_TOUR_DIR.path_join(zone_path.trim_prefix("res://"))
		if not FileAccess.file_exists(copy):
			DirAccess.make_dir_recursive_absolute(copy.get_base_dir())
			var f := FileAccess.open(copy, FileAccess.WRITE)
			f.store_buffer(FileAccess.get_file_as_bytes(zone_path))
			f.close()
		return copy


## Prüfsummen der echten Gebiets-Szenen (vorher/nachher vergleichen).
func _build_zone_hashes() -> Dictionary:
	var result := {}
	for f in DirAccess.get_files_at("res://scenes/world/zones"):
		result[f] = FileAccess.get_md5("res://scenes/world/zones".path_join(f))
	return result


## Bildschirmfotos zu #132 im Startdorf: Speichern-Button aktiv (Haus
## verschoben und gedreht, ein Spawn auf der Wolfswiese verschoben),
## Ergebnis mit Dateiliste, Meldung bei veralteter Datei. false bei Fehler.
func _build_save_shots(mode: BuildMode) -> bool:
	var hashes := _build_zone_hashes()
	_build_redirect_saves(mode)
	var village: WorldZone = null
	var meadow: WorldZone = null
	for zone in get_tree().get_nodes_in_group(WorldZone.GROUP):
		if zone.name == "Startdorf":
			village = zone
		elif zone.name == "Wolfswiese":
			meadow = zone
	if village == null or meadow == null:
		push_error("UiScreenshots: Startdorf oder Wolfswiese fehlen")
		return false
	var house := village.get_node(^"Buildings/House2") as Node3D
	var house_center := house.global_position + Vector3(0, 3, 0)
	# 9. Wiederholen (Haus verschoben und gedreht) und ein Spawn auf der
	# Wolfswiese: zwei Gebiete ungespeichert, Button „Speichern“ aktiv.
	mode.redo()
	mode.redo()
	var spawn := meadow.get_node(^"Enemies/JungeWoelfe2") as Node3D
	var before := BuildSelection.get_value(spawn)
	mode.commit_value(spawn, before, BuildChanges.make_value(float(before["x"]) + 5.0, before["z"], before["yaw"]))
	mode.select_node(house)
	_build_look(mode, house.global_position + Vector3(0, 3, 0), Vector3(-6, 14, 24))
	await _wait(0.4)
	_build_edit_log("Tour Speichern aktiv", mode)
	print("Probe: Speichern-Button aktiv %s" % (not mode.get_save_button().disabled))
	await _shot(_build_name("09_speichern_aktiv"))
	# 10. Speichern: Ergebnis mit Dateiliste und Hinweisen im Infofeld.
	var report := mode.save()
	print("Probe: Speichern ok %s, Zeilen %s" % [report["ok"], report["lines"]])
	await _wait(0.4)
	_build_edit_log("Tour gespeichert", mode)
	await _shot(_build_name("10_gespeichert_dateiliste"))
	# 11. Veraltete Datei: Haus weiter verschieben, die Kopie ändert sich
	# „von außen“ (wie nach einem Git-Wechsel), Speichern verweigert.
	mode.nudge_selected(Vector2(1, 0))
	var copy: String = mode.saver.path_resolver.call(village.scene_file_path)
	var lines := FileAccess.get_file_as_string(copy).split("\n")
	var block := SceneTextPatcher.find_block(lines, "Buildings/House2")
	lines[block["property_line"]] = "transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 30, 0, -43)"
	var f := FileAccess.open(copy, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	var stale := mode.save()
	print("Probe: Speichern bei veralteter Datei ok %s, Zeilen %s" % [stale["ok"], stale["lines"]])
	_build_look(mode, house_center, Vector3(-6, 14, 24))
	await _wait(0.4)
	_build_edit_log("Tour veraltete Datei", mode)
	await _shot(_build_name("11_veraltete_datei"))
	# Seit #107 speichert der Bau-Modus alles oder nichts: die abgelehnte
	# Änderung zurücknehmen, damit die folgenden Schritte speichern können.
	mode.undo()
	print("Probe: echte Gebiets-Szenen unverändert %s" % (_build_zone_hashes() == hashes))
	return true


## Bildschirmfotos zu #106 auf der Wolfswiese: Werkzeug „Objekte“ mit dem
## Katalog (Kategorien, Vorschaubilder), Hüllbox-Vorschau beim Setzen, ein
## Zaun und drei kleine Bäume, Zustand nach Löschen und nach Rückgängig,
## Speichern (nur in die Kopie unter user://bau_tour/). false bei Fehler.
func _build_catalog_shots(mode: BuildMode) -> bool:
	var hashes := _build_zone_hashes()
	var meadow: WorldZone = null
	for zone in get_tree().get_nodes_in_group(WorldZone.GROUP):
		if zone.name == "Wolfswiese":
			meadow = zone
	mode.select_tool(&"objekte")
	var tool := mode.get_active_tool() as BuildPlaceTool
	if meadow == null or tool == null:
		push_error("UiScreenshots: Wolfswiese oder Werkzeug „Objekte“ fehlen")
		return false
	var at := func(x: float, z: float) -> Vector3:
		var p := meadow.global_transform * Vector3(x, 0, z)
		return Vector3(p.x, mode.ground_height(p.x, p.z), p.z)
	var center: Vector3 = at.call(-40, 32)
	_build_look(mode, center + Vector3(0, 1, 0), Vector3(-5, 13, 21))
	mode.clear_selection()
	# 13. Katalog mit Kategorien und Vorschaubildern (zur Laufzeit gerendert).
	var catalog := mode.get_catalog()
	var thumbs := mode.get_thumbnails()
	for i in 60:
		var missing := 0
		for item in catalog.get_items():
			if thumbs.get_thumbnail(item["path"]) == null:
				missing += 1
		if missing == 0:
			break
		await _wait(0.25)
	var rendered := 0
	for item in catalog.get_items():
		if thumbs.get_thumbnail(item["path"]) != null:
			rendered += 1
	tool.get_panel().refresh()
	await _wait(0.4)
	print("Probe: Katalog – %d Einträge, Kategorien %s, Vorschaubilder %d, Zwischenspeicher %s" % [
			catalog.get_items().size(), catalog.get_categories().map(func(c: Dictionary) -> String: return c["name"]),
			rendered, ProjectSettings.globalize_path(thumbs.cache_dir)])
	await _shot(_build_name("13_katalog_vorschaubilder"))
	# 14. Zaun gewählt, Vorschau 30° gedreht unter dem Mauszeiger.
	var zaun := "res://assets/welt/zaeune/zaun.tscn"
	var baum := "res://assets/welt/baeume/baum_klein.tscn"
	tool.choose(zaun)
	tool.rotate_preview(-2)
	var camera := mode.get_camera()
	tool.update_mouse(camera.unproject_position(center))
	await _wait(0.6)
	tool.update_mouse(camera.unproject_position(center))
	print("Probe: Vorschau sichtbar %s, Ziel %s, Hüllbox %s, Info „%s“" % [mode.get_overlay().is_placement_visible(),
			tool.get_target(), tool.get_preview_box(), tool.get_info_text()])
	await _wait(0.3)
	await _shot(_build_name("14_huellbox_vorschau"))
	# 15. Zaun und drei kleine Bäume gesetzt.
	tool.click(camera.unproject_position(center))
	tool.choose(baum)
	for p: Vector2 in [Vector2(-47, 36), Vector2(-40, 39), Vector2(-33, 36)]:
		tool.click(camera.unproject_position(at.call(p.x, p.y)))
	tool.clear_choice()
	await _wait(0.5)
	_build_edit_log("Tour Objekte gesetzt", mode)
	print("Probe: Props der Wolfswiese: %s" % [meadow.get_node(^"Props").get_children().map(
			func(n: Node) -> String: return "%s %s" % [n.name, (n as Node3D).position])])
	await _shot(_build_name("15_gesetzte_objekte"))
	# 16. Mittleren Baum löschen (Entf).
	mode.select_node(meadow.get_node(^"Props/BaumKlein2"))
	mode.delete_selected()
	await _wait(0.4)
	_build_edit_log("Tour Baum gelöscht", mode)
	print("Probe: BaumKlein2 noch da %s" % meadow.has_node(^"Props/BaumKlein2"))
	await _shot(_build_name("16_nach_loeschen"))
	# 17. Rückgängig: Baum wieder da und ausgewählt.
	mode.undo()
	await _wait(0.4)
	_build_edit_log("Tour Löschen rückgängig", mode)
	print("Probe: BaumKlein2 wieder da %s" % meadow.has_node(^"Props/BaumKlein2"))
	await _shot(_build_name("17_nach_rueckgaengig"))
	# 18. Speichern (Kopie): neue Blöcke in der Kopie der Wolfswiese.
	var report := mode.save()
	var copy: String = mode.saver.path_resolver.call(meadow.scene_file_path)
	var text := FileAccess.get_file_as_string(copy)
	print("Probe: Speichern %s, Zeilen %s, Kopie enthält Props %s, Zaun %s, BaumKlein3 %s" % [report["ok"],
			report["lines"], text.contains("[node name=\"Props\""), text.contains("[node name=\"Zaun\""),
			text.contains("[node name=\"BaumKlein3\"")])
	await _wait(0.4)
	await _shot(_build_name("18_gespeichert_objekte"))
	mode.select_tool(&"auswahl")
	print("Probe: echte Gebiets-Szenen unverändert %s" % (_build_zone_hashes() == hashes))
	return true


## Prüfsummen der echten Tabellen (vorher/nachher vergleichen).
func _build_table_hashes() -> Dictionary:
	var result := {}
	for f in DirAccess.get_files_at("res://data/tables"):
		result[f] = FileAccess.get_md5("res://data/tables".path_join(f))
	return result


## Stand des Spawner-Panels im Log („Probe:“).
func _build_spawner_log(label: String, mode: BuildMode) -> void:
	var panel := mode.get_spawner_editor().get_panel()
	var area := mode.get_spawner_editor().get_area()
	print("Probe: %s – Panel sichtbar %s, Bereich %s, Radius %s, Kreise %d, Griff %s, ungültig %d, Prüfung „%s“, Speichern aktiv %s, Ungespeichert „%s“" % [
			label, panel.visible, BuildSelection.node_path_of(area) if area != null else "–",
			area.radius if area != null else 0.0, mode.get_overlay().get_spawn_ring_count(),
			mode.get_overlay().is_radius_handle_visible(), mode.get_input_errors(),
			panel.get_check_text(), not mode.get_save_button().disabled,
			mode.unsaved_text() if mode.changes.has_dirty() else "nichts"])


## Bildschirmfotos zu #107 im Trainingsgelände: Spawnkreise, ausgewählter
## Spawner mit Panel (Radius und Werte geändert), ungültige Eingabe rot,
## nach dem Speichern. Szene und spawngruppen.csv werden nur als Kopien
## unter user://bau_tour/ geschrieben, die Daten nicht neu geladen. false
## bei Fehler.
func _build_spawner_shots(mode: BuildMode) -> bool:
	var zone_hashes := _build_zone_hashes()
	var table_hashes := _build_table_hashes()
	var training: WorldZone = null
	for zone in get_tree().get_nodes_in_group(WorldZone.GROUP):
		if zone.name == "Trainingsgelaende":
			training = zone
	if training == null or not training.has_node(^"Enemies/Woelfe"):
		push_error("UiScreenshots: Trainingsgelände oder Spawnbereich Woelfe fehlen")
		return false
	var table_copy := BUILD_TOUR_DIR.path_join("data/tables/spawngruppen.csv")
	DirAccess.make_dir_recursive_absolute(table_copy.get_base_dir())
	var f := FileAccess.open(table_copy, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes("res://data/tables/spawngruppen.csv"))
	f.close()
	mode.table_saver.path_resolver = func(_file: String) -> String: return table_copy
	mode.table_saver.backup_dir = BUILD_TOUR_DIR.path_join("sicherung")
	mode.table_saver.check_dir = BUILD_TOUR_DIR.path_join("pruefung")
	mode.table_saver.reload_after_save = false
	mode.select_tool(&"auswahl")
	mode.clear_selection()
	var woelfe := training.get_node(^"Enemies/Woelfe") as EnemySpawnArea
	var banditen := training.get_node(^"Enemies/Banditen") as EnemySpawnArea
	# 19. Spawnkreise von oben: Wölfe, Banditen, Schützen, Hexer, Grizzly, Hauptmann.
	var middle := (woelfe.global_position + banditen.global_position) * 0.5
	_build_look(mode, middle, Vector3(-10, 34, 26))
	await _wait(0.5)
	_build_spawner_log("Tour Spawnkreise", mode)
	await _shot(_build_name("19_spawnkreise"))
	# 20. Wölfe ausgewählt, Radius über den Griff auf 8 m, Respawn 120 s,
	# ein zweiter Gegnertyp: Panel mit den Werten.
	var camera := mode.get_camera()
	_build_look(mode, woelfe.global_position, Vector3(-4, 22, 18))
	await _wait(0.3)
	var tool := mode.get_active_tool() as BuildSelectTool
	var at_center := camera.unproject_position(BuildSelection.marker_position(woelfe) + Vector3(0, 0.3, 0))
	tool.press(at_center)
	tool.release(at_center)
	var at_handle := camera.unproject_position(BuildSelection.radius_handle_position(woelfe))
	var at_target := camera.unproject_position(woelfe.global_position + Vector3(8.1, 0, 0))
	tool.press(at_handle)
	tool.drag_to(at_target)
	tool.release(at_target)
	var panel := mode.get_spawner_editor().get_panel()
	(panel.get_field("respawn_s") as TableTextField).enter_text("120")
	(panel.get_field("gegner") as TablePairsField).add_pair()
	await _wait(0.5)
	_build_spawner_log("Tour Spawner ausgewählt", mode)
	await _shot(_build_name("20_spawner_panel"))
	# 21. Ungültige Eingabe: Stufe min „drei“ – rot, nicht übernommen,
	# Speichern gesperrt.
	(panel.get_field("stufe_min") as TableTextField).enter_text("drei")
	await _wait(0.4)
	_build_spawner_log("Tour ungültige Eingabe", mode)
	await _shot(_build_name("21_ungueltige_eingabe"))
	# 22. Behoben (Stufe min 2) und gespeichert: Ergebnis im Infofeld.
	(panel.get_field("stufe_min") as TableTextField).enter_text("2")
	var report := mode.save()
	print("Probe: Spawner gespeichert %s, Zeilen %s" % [report["ok"], report["lines"]])
	var row := ""
	for line in FileAccess.get_file_as_string(table_copy).split("\n"):
		if line.begins_with("training_woelfe;"):
			row = line
	var scene_copy: String = mode.saver.path_resolver.call(training.scene_file_path)
	var scene_text := FileAccess.get_file_as_string(scene_copy)
	print("Probe: Kopie spawngruppen.csv: „%s“, Kopie training.tscn mit radius = 8.0 %s" % [row,
			scene_text.contains("radius = 8.0")])
	await _wait(0.4)
	_build_spawner_log("Tour Spawner gespeichert", mode)
	await _shot(_build_name("22_nach_speichern"))
	# Eine ungespeicherte Änderung für die Rückfrage beim Beenden (12).
	(panel.get_field("respawn_s") as TableTextField).enter_text("150")
	mode.clear_selection()
	print("Probe: echte Gebiets-Szenen unverändert %s, echte Tabellen unverändert %s" % [
			_build_zone_hashes() == zone_hashes, _build_table_hashes() == table_hashes])
	return true


## Bildschirmfotos zu #139 in der Wolfswiese: Werkzeug „Spawner“ mit
## offener Gegner-Auswahl und Vorschaukreis, neu gesetzter Spawner (4 junge
## Wölfe, Stufe 2–4, Respawn 60) mit Panel, gespeichert in die Kopien, die
## Kopie (Strg+D), Zustand nach dem Löschen der Kopie und nach Rückgängig.
## Geschrieben wird wie bei #107 nur unter user://bau_tour/. false bei Fehler.
func _build_spawner_create_shots(mode: BuildMode) -> bool:
	var zone_hashes := _build_zone_hashes()
	var table_hashes := _build_table_hashes()
	var wiese: WorldZone = null
	for zone in get_tree().get_nodes_in_group(WorldZone.GROUP):
		if zone.scene_file_path.ends_with("/wolfswiese.tscn"):
			wiese = zone
	if wiese == null:
		push_error("UiScreenshots: Wolfswiese fehlt")
		return false
	mode.clear_selection()
	mode.select_tool(&"spawner")
	var tool := mode.get_active_tool() as BuildSpawnTool
	var panel := mode.get_spawner_editor().get_panel()
	var camera := mode.get_camera()
	var target := wiese.global_transform * Vector3(180, 0, 70)
	_build_look(mode, target, Vector3(-6, 26, 20))
	await _wait(0.3)
	# 23. Werkzeug „Spawner“: Gegner-Auswahl offen, Kreis unter dem Mauszeiger.
	tool.choose("wolf_jung")
	tool.update_mouse(camera.unproject_position(target))
	var button := (panel.get_enemy_field() as TableChoiceField).get_option_button()
	button.show_popup()
	await _wait(0.5)
	print("Probe: Werkzeug %s, Gegner %s, Vorschaukreis %s, Infofeld „%s“" % [mode.get_active_tool().tool_id,
			tool.get_enemy(), mode.get_overlay().is_spawn_preview_visible(), mode.info_text()])
	_build_spawner_log("Tour Werkzeug Spawner", mode)
	await _shot(_build_name("23_werkzeug_spawner"))
	button.get_popup().hide()
	# 24. Gesetzt, Werte im Panel: 4 Wölfe, Stufe 2–4, Respawn 60; gespeichert.
	var area := tool.click(camera.unproject_position(target))
	if area == null:
		push_error("UiScreenshots: Spawner nicht gesetzt")
		return false
	panel.get_field("stufe_min").submit("2")
	panel.get_field("stufe_max").submit("4")
	panel.get_field("anzahl").submit("4")
	panel.get_field("respawn_s").submit("60")
	var report := mode.save()
	var table_copy := BUILD_TOUR_DIR.path_join("data/tables/spawngruppen.csv")
	var row := ""
	for line in FileAccess.get_file_as_string(table_copy).split("\n"):
		if line.begins_with("%s;" % area.spawn_group):
			row = line
	print("Probe: Spawner %s gesetzt und gespeichert %s, Zeile in der Kopie „%s“" % [
			BuildSelection.node_path_of(area), report["ok"], row])
	tool.update_mouse(camera.unproject_position(target + Vector3(14, 0, -6)))
	await _wait(0.5)
	_build_spawner_log("Tour Spawner gesetzt", mode)
	await _shot(_build_name("24_spawner_gesetzt"))
	# 25. Strg+D: Kopie mit eigener Zeile, daneben.
	var copy := mode.duplicate_selected() as EnemySpawnArea
	if copy == null:
		push_error("UiScreenshots: Kopie fehlt")
		return false
	print("Probe: Kopie %s, Gruppe %s, Zeile %s" % [BuildSelection.node_path_of(copy), copy.spawn_group,
			mode.current_row_cells("spawngruppen", String(copy.spawn_group))])
	await _wait(0.5)
	_build_spawner_log("Tour Kopie", mode)
	await _shot(_build_name("25_kopie"))
	# 26. Entf: Kopie samt ihrer Zeile gelöscht.
	var deleted := mode.delete_selected()
	print("Probe: gelöscht %s, Zeile noch da %s" % [deleted,
			not mode.current_row_cells("spawngruppen", String(copy.spawn_group)).is_empty()])
	await _wait(0.5)
	_build_spawner_log("Tour nach Löschen", mode)
	await _shot(_build_name("26_nach_loeschen"))
	# 27. Rückgängig: Kopie wieder da (bleibt ungespeichert für die Rückfrage).
	mode.history.undo()
	await _wait(0.5)
	_build_spawner_log("Tour Löschen rückgängig", mode)
	await _shot(_build_name("27_rueckgaengig"))
	mode.clear_selection()
	mode.select_tool(&"auswahl")
	print("Probe: echte Gebiets-Szenen unverändert %s, echte Tabellen unverändert %s" % [
			_build_zone_hashes() == zone_hashes, _build_table_hashes() == table_hashes])
	return true


## Bildschirmfoto zu #132: Spielmenü, „Spiel beenden“ mit ungespeicherter
## Änderung öffnet die Rückfrage „Speichern / Verwerfen / Abbrechen“; die
## Tour bricht ab (Abbrechen) und verwirft danach.
func _build_leave_shot(hud: Hud, mode: BuildMode, players: Array) -> void:
	hud.handle_cancel()
	await _bar_alive(players, 0.4)
	var menu := hud.get_node(^"%GameMenu") as GameMenu
	menu._on_quit_pressed()
	await _bar_alive(players, 0.5)
	var dialog := mode.get_leave_dialog()
	print("Probe: Rückfrage offen %s, Text „%s“, Fenster schließen sofort %s" % [dialog.visible,
			(dialog.get_node(^"%MessageLabel") as Label).text, get_tree().auto_accept_quit])
	await _shot(_build_name("12_rueckfrage_beenden"))
	(dialog.get_node(^"%CancelButton") as Button).pressed.emit()
	menu.close()
	mode.changes.clear()
	await _bar_alive(players, 0.3)


## Zwei-Instanzen-Probe (#105), Client: F12 in der Sitzung ist gesperrt
## (Meldung, Welt läuft, keine Flugkamera), dann Sitzung verlassen.
func _run_build_probe_client() -> void:
	var world := await _await_world()
	var mode: BuildMode = world.get_build_mode() if world != null and world.has_method(&"get_build_mode") else null
	if mode == null:
		print("Probe: Client hat keinen Bau-Modus")
		get_tree().quit(1)
		return
	mode.message_shown.connect(func(message: String) -> void: print("Probe: Client-Meldung „%s“" % message))
	await _wait(3.0)
	world.get_hud().get_level_up_banner().visible = false
	_bar_mouse()
	var f12 := InputEventAction.new()
	f12.action = BuildMode.TOGGLE_ACTION
	f12.pressed = true
	Input.parse_input_event(f12)
	await _wait(0.6)
	_build_log("Client F12 in der Sitzung", world, mode)
	print("Probe: Client – start() direkt: %s" % mode.start())
	await _shot(_build_name("client_01_gesperrt"))
	await _wait(1.0)
	Network.leave_session()
	await _wait(0.5)
	get_tree().quit()


# --- Gegner der Startzone (#140) -------------------------------------------------

## Gebiet, Spawnbereich für das Bild (Knotenname) und Kamera (Höhe, Abstand).
const STARTZONE_SHOTS := [
	[&"wolfswiese", "JungeWoelfe3", 16.0, 20.0],
	[&"dunkler_wald", "Woelfe2", 14.0, 16.0],
	[&"dunkler_wald", "Grizzly", 9.0, 12.0],
	[&"banditenstrasse", "Paar", 12.0, 16.0],
	[&"banditenlager", "Gruppe1", 22.0, 26.0],
	[&"boss_arena", "Hauptmann", 14.0, 22.0],
]


func _startzone_name(label: String) -> String:
	var size := get_tree().root.size
	return "startzone_%dx%d_%s" % [size.x, size.y, label]


## Lebende Gegner je Gebiet (Ort über das Gelände, auf Host und Client gleich):
## {Gebiets-ID: [Gegner, …]}.
func _startzone_enemies() -> Dictionary:
	var result: Dictionary = {}
	var terrain := WorldTerrain.find_in(get_tree())
	for node in get_tree().get_nodes_in_group(Unit.GROUP):
		var enemy := node as Enemy
		if enemy == null or enemy.is_dead() or terrain == null:
			continue
		var zone := terrain.get_zone_at(enemy.global_position.x, enemy.global_position.z)
		var zone_id := zone.data.id if zone != null and zone.data != null else &"?"
		result.get_or_add(zone_id, []).append(enemy)
	return result


func _startzone_log(role: String) -> void:
	var by_zone := _startzone_enemies()
	for zone_id: StringName in [&"wolfswiese", &"dunkler_wald", &"banditenstrasse", &"banditenlager", &"boss_arena"]:
		var kinds: Dictionary = {}
		for enemy: Enemy in by_zone.get(zone_id, []):
			var key := "%s %d" % [enemy.enemy_id, enemy.level]
			kinds[key] = int(kinds.get(key, 0)) + 1
		var parts := PackedStringArray()
		var keys := kinds.keys()
		keys.sort()
		for key: String in keys:
			parts.append("%s×%d" % [key, kinds[key]])
		print("Probe: %s %s: %d Gegner (%s)" % [role, zone_id, (by_zone.get(zone_id, []) as Array).size(),
				", ".join(parts)])


func _run_startzone_tour() -> void:
	var world := await _await_world()
	if world == null:
		push_error("UiScreenshots: Spielwelt fehlt")
		get_tree().quit(1)
		return
	if _is_client:
		# Client: warten, bis der Host die Gegner übertragen hat.
		for i in 80:
			if _startzone_enemies().size() >= 5:
				break
			await _wait(0.25)
		await _wait(2.0)
		_startzone_log("Client")
		await _shot(_startzone_name("client_ansicht"))
		await _wait(0.5)
		Network.leave_session()
		await _wait(0.5)
		get_tree().quit()
		return
	var manager := await _await_enemies()
	if manager == null:
		push_error("UiScreenshots: keine Gegner")
		get_tree().quit(1)
		return
	await _wait(1.0)
	_startzone_log("Host")
	manager.set_debug_visible(true)
	for shot: Array in STARTZONE_SHOTS:
		var zone := _zone(shot[0])
		var area: EnemySpawnArea = null
		if zone != null:
			area = zone.find_child(String(shot[1]), true, false) as EnemySpawnArea
		if area == null:
			push_error("UiScreenshots: Spawnbereich %s/%s fehlt" % [shot[0], shot[1]])
			continue
		var center := area.global_position
		var near: Array = []
		for enemy: Enemy in manager.get_enemies():
			if enemy.global_position.distance_to(center) < maxf(area.radius, 2.0) + 4.0:
				near.append("%s %d" % [enemy.enemy_id, enemy.level])
		print("Probe: Bild %s/%s: %s" % [shot[0], shot[1], ", ".join(near)])
		_ai_overview(center, float(shot[2]), float(shot[3]))
		await _wait(0.6)
		await _shot(_startzone_name("%s_%s" % [shot[0], String(shot[1]).to_snake_case()]))
	get_tree().quit()


# --- Hilferuf, Flucht und Sprechblasen (#80) ----------------------------------

## Stufe der Banditen in der Tour; der Spieler ist so hoch, dass sie für ihn
## grau sind und ihn nicht von selbst bemerken (nur der Hilferuf holt sie).
const FLIGHT_ENEMY_LEVEL := 5
const FLIGHT_PLAYER_LEVEL := 15


func _flight_name(label: String) -> String:
	var size := get_tree().root.size
	return "ki80_%dx%d_%s" % [size.x, size.y, label]


func _flight_log(label: String, enemies: Array) -> void:
	var parts: PackedStringArray = []
	for entry: Variant in enemies:
		var enemy := entry as Enemy if is_instance_valid(entry) else null
		if enemy == null:
			continue
		var ai := enemy.get_ai()
		var stats := enemy.get_stats()
		parts.append("%s (%s) %s Leben=%d%% Sprechblase=„%s“ Abstand-Heim=%.1f%s" % [enemy.name, enemy.enemy_id,
				ai.get_state_name(), roundi(stats.health / maxf(1.0, stats.max_health) * 100.0), enemy.get_speech(),
				_boss_flat(enemy.global_position, ai.home),
				" gerufen=%s geflohen=%s" % [ai.help_called, ai.has_fled] if Network.is_host() else ""])
	print("Probe: %s – %s" % [label, " | ".join(parts)])


## Warten, bis enemy etwas sagt (Sprechblase), Spieler am Leben halten.
## Gibt den Text zurück (leer = nichts gesagt).
func _flight_wait_speech(enemy: Enemy, players: Array, limit: float) -> String:
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < limit * 1000.0:
		if is_instance_valid(enemy) and enemy.get_speech() != "":
			return enemy.get_speech()
		await _boss_wait_alive(players, 0.05)
	return ""


## Bild aufnehmen, nachdem ein paar Bilder gelaufen sind: Namensplaketten
## und Sprechblasen stehen dann schon für die neue Kamera.
func _flight_shot(label: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await _shot(_flight_name(label))


## Bildschirmfoto-Tour (#80) auf der Wolfswiese: Bandit ruft um Hilfe,
## Nachbarn derselben Familie kommen (Wolf und ferner Bandit nicht), Flucht
## mit Sprechblase, Rückkehr in den Kampf, Boss-Phasensprüche.
func _run_flight_tour() -> void:
	var world := await _await_world()
	if world == null or not world.has_method(&"get_hud"):
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var manager := await _await_enemies()
	var player: PlayerCharacter = world.get_local_player()
	var overlays := world.find_children("*", "EnemyAiOverlay", true, false)
	if manager == null or overlays.is_empty():
		push_error("UiScreenshots: Gegner oder KI-Overlay fehlen")
		get_tree().quit(1)
		return
	var overlay := overlays[0] as EnemyAiOverlay
	# Namensplaketten der Gegner an (die Blase steht darüber), am Ende wie vorher.
	var plates_before := _spell_enemy_plates(world, true)
	player.get_experience().request_dev("set_level", FLIGHT_PLAYER_LEVEL)
	await _wait(0.5)
	(world.get_hud() as Hud).get_level_up_banner().visible = false
	var center := _ai_point(Vector3.ZERO)
	_ai_place(world, center + Vector3(0, 0, 5), center)
	await _wait(4.0)
	get_viewport().warp_mouse(Vector2(get_viewport().get_visible_rect().size.x / 2.0, 60.0))
	var players: Array = [player]
	# Rufer, zwei Nachbarn (andere Spawngruppen, auch ein Schütze), ein Wolf
	# und ein Bandit außerhalb von 12 m.
	var caller := _ai_spawn(manager, &"bandit", FLIGHT_ENEMY_LEVEL, center, 1)
	var helper := _ai_spawn(manager, &"bandit", FLIGHT_ENEMY_LEVEL, center + Vector3(-8, 0, -4), 2)
	var archer := _ai_spawn(manager, &"banditenschuetze", FLIGHT_ENEMY_LEVEL, center + Vector3(7, 0, -5), 3)
	var wolf := _ai_spawn(manager, &"wolf_jung", 3, center + Vector3(5, 0, 3), 0)
	var far := _ai_spawn(manager, &"bandit", FLIGHT_ENEMY_LEVEL, center + Vector3(-3, 0, -16), 4)
	var all: Array = [caller, helper, archer, wolf, far]
	for enemy: Enemy in all:
		enemy.ability_ids = PackedStringArray()
	await _wait(1.0)
	_flight_log("Tour vor dem Kampf", all)
	# 1. Hilferuf unter 70 %.
	Combat.deal_damage(player, caller, 1.0, &"physisch")
	await _boss_wait_alive(players, 0.6)
	caller.get_stats().set_health(caller.get_stats().max_health * 0.65)
	var help_text: String = await _flight_wait_speech(caller, players, 2.0)
	await _boss_wait_alive(players, 0.4)
	_flight_log("Tour Hilferuf („%s“)" % help_text, all)
	_use_side(caller, player, null, 0.8)
	await _flight_shot("hilferuf_sprechblase")
	# Übersicht mit Overlay: wer kommt, wer bleibt in Ruhe.
	overlay.set_overlay_visible(true)
	_ai_overview(center + Vector3(0, 0, -5), 11.0, 18.0)
	overlay.refresh()
	await _boss_wait_alive(players, 0.3)
	_flight_log("Tour Hilferuf Übersicht", all)
	await _flight_shot("hilferuf_nachbarn_kommen")
	overlay.set_overlay_visible(false)
	# Die Nachbarn verschwinden, damit die Flucht frei zu sehen ist.
	await _boss_wait_alive(players, 1.5)
	for enemy: Enemy in [helper, archer]:
		enemy.queue_free()
	all = [caller, wolf, far]
	await _boss_wait_alive(players, 0.5)
	# 2. Flucht unter 15 %.
	caller.get_stats().set_health(caller.get_stats().max_health * 0.12)
	var fled: bool = await _boss_wait_state(caller, players, EnemyAi.State.FLEE, 2.0)
	await _boss_wait_alive(players, 0.7)
	_flight_log("Tour Flucht (%s, Dauer %.1f s)" % [fled, caller.get_ai().get_flee_limit()], all)
	_use_side(caller, player, null, 0.8)
	await _flight_shot("flucht_sprechblase")
	overlay.set_overlay_visible(true)
	_use_side(caller, caller, overlay, 0.9)
	await _boss_wait_alive(players, 0.2)
	_flight_log("Tour Flucht Overlay", all)
	await _flight_shot("flucht_overlay")
	# 3. Zurück in den Kampf.
	var back: bool = await _boss_wait_state(caller, players, EnemyAi.State.COMBAT, 8.0)
	await _boss_wait_alive(players, 1.0)
	_use_side(caller, player, overlay, 1.0)
	_flight_log("Tour zurück im Kampf (%s)" % back, all)
	await _flight_shot("flucht_zurueck_im_kampf")
	overlay.set_overlay_visible(false)
	for enemy: Variant in all:
		if is_instance_valid(enemy):
			(enemy as Enemy).queue_free()
	await _wait(1.0)
	player.get_stats().refill()
	# 4. Boss-Phasensprüche.
	var boss := manager.spawn_free(&"banditenhauptmann", 10, Transform3D(Basis.IDENTITY, center))
	await _wait(1.0)
	Combat.deal_damage(player, boss, 1.0, &"physisch")
	var phase_one: String = await _flight_wait_speech(boss, players, 2.0)
	await _boss_wait_alive(players, 0.5)
	_flight_log("Tour Boss Phase 1 („%s“)" % phase_one, [boss])
	_use_side(boss, player, null, 0.9)
	await _flight_shot("boss_spruch_phase1")
	await _boss_wait_alive(players, 3.5)
	boss.get_stats().set_health(boss.get_stats().max_health * 0.45)
	await _boss_wait_alive(players, 0.8)
	_flight_log("Tour Boss Phase 2 („%s“)" % boss.get_speech(), [boss])
	_use_side(boss, player, null, 0.9)
	await _flight_shot("boss_spruch_phase2")
	_spell_enemy_plates(world, plates_before)
	get_tree().quit()


## Zwei-Instanzen-Probe (#80), Host (A): Sobald der Client da ist, stehen
## beide vor zwei Banditen. A greift den ersten an, bringt ihn unter 70 %
## (Hilferuf, der zweite kommt) und unter 15 % (Flucht). Gibt jeden Spruch
## und Zustand mit Host-Zeit aus.
func _run_flight_probe_host() -> void:
	var world := await _await_world()
	var manager := await _await_enemies()
	if world == null or manager == null:
		push_error("UiScreenshots: Spielwelt oder Gegner fehlen")
		get_tree().quit(1)
		return
	for i in 240:
		if world.get_all_players().size() >= 2:
			break
		await _wait(0.5)
	print("Probe: Client ist da")
	var player: PlayerCharacter = world.get_local_player()
	player.get_experience().request_dev("set_level", FLIGHT_PLAYER_LEVEL)
	var center := _ai_point(Vector3.ZERO)
	_ai_place(world, center + Vector3(-1, 0, 4), center)
	await _wait(6.0)
	var caller := _ai_spawn(manager, &"bandit", FLIGHT_ENEMY_LEVEL, center, 1)
	var helper := _ai_spawn(manager, &"bandit", FLIGHT_ENEMY_LEVEL, center + Vector3(-8, 0, -4), 2)
	var enemies: Array = [caller, helper]
	for enemy: Enemy in enemies:
		enemy.ability_ids = PackedStringArray()
		enemy.speech_shown.connect(func(text: String) -> void:
			print("Probe: Host %.2f s %s sagt „%s“" % [Network.host_time(), enemy.name, text]))
		enemy.get_ai().state_changed.connect(func(state: int) -> void:
			print("Probe: Host %.2f s %s Zustand %s" % [Network.host_time(), enemy.name,
					EnemyAi.STATE_NAMES.get(state, "?")]))
	await _wait(4.0)
	var players: Array = world.get_all_players()
	_flight_log("Host vor dem Angriff", enemies)
	Combat.deal_damage(player, caller, 1.0, &"physisch")
	await _boss_wait_alive(players, 2.0)
	caller.get_stats().set_health(caller.get_stats().max_health * 0.65)
	await _boss_wait_alive(players, 4.0)
	_flight_log("Host nach dem Hilferuf", enemies)
	caller.get_stats().set_health(caller.get_stats().max_health * 0.12)
	await _boss_wait_state(caller, players, EnemyAi.State.FLEE, 2.0)
	_flight_log("Host Flucht (Dauer %.1f s)" % caller.get_ai().get_flee_limit(), enemies)
	await _boss_wait_state(caller, players, EnemyAi.State.COMBAT, 8.0)
	_flight_log("Host zurück im Kampf", enemies)
	await _boss_wait_alive(players, 6.0)
	get_tree().quit()


## Zwei-Instanzen-Probe (#80), Client (B): steht neben A und schaut zu. Gibt
## jede Sprechblase und jeden Zustand aus, die er vom Host bekommt, und
## fotografiert Hilferuf und Flucht.
func _run_flight_probe_client() -> void:
	var world := await _await_world()
	if world == null:
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var player: PlayerCharacter = world.get_local_player()
	player.get_experience().request_dev("set_level", FLIGHT_PLAYER_LEVEL)
	_spell_enemy_plates(world, true)
	var center := _ai_point(Vector3.ZERO)
	_ai_place(world, center + Vector3(2, 0, 5), center)
	await _wait(2.0)
	get_viewport().warp_mouse(Vector2(get_viewport().get_visible_rect().size.x / 2.0, 60.0))
	var watched: Dictionary = {}
	var enemies: Array = []
	var help_shot := false
	var flight_shot := false
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 90000 and not (help_shot and flight_shot):
		for unit in Unit.all_units(get_tree()):
			var enemy := unit as Enemy
			if enemy == null or watched.has(enemy.get_instance_id()) or enemy.enemy_id != &"bandit" \
					or _boss_flat(enemy.global_position, center) > 12.0:
				continue
			watched[enemy.get_instance_id()] = true
			enemies.append(enemy)
			print("Probe: Client sieht %s" % enemy.name)
			enemy.speech_shown.connect(func(text: String) -> void:
				print("Probe: Client %.2f s %s sagt „%s“" % [Network.host_time(), enemy.name, text]))
			enemy.get_ai().state_changed.connect(func(state: int) -> void:
				print("Probe: Client %.2f s %s Zustand %s" % [Network.host_time(), enemy.name,
						EnemyAi.STATE_NAMES.get(state, "?")]))
		for entry: Variant in enemies:
			var enemy := entry as Enemy if is_instance_valid(entry) else null
			if enemy == null:
				continue
			if not help_shot and enemy.get_speech() != "" and enemy.get_ai().state == EnemyAi.State.COMBAT:
				help_shot = true
				await _wait(0.4)
				_flight_log("Client Hilferuf", enemies)
				await _flight_shot("probe_client_hilferuf")
			elif not flight_shot and enemy.get_ai().state == EnemyAi.State.FLEE:
				flight_shot = true
				await _wait(0.6)
				_flight_log("Client Flucht", enemies)
				await _flight_shot("probe_client_flucht")
		await get_tree().process_frame
	_flight_log("Client nach den Bildern (Hilferuf %s, Flucht %s)" % [help_shot, flight_shot], enemies)
	await _wait(8.0)
	_flight_log("Client Ende", enemies)
	Network.leave_session()
	await _wait(0.5)
	get_tree().quit()


# --- Patrouille (#145) ---------------------------------------------------------

## Spieler-Stufen der Tour: hoch = die Banditen (Stufe 4–6) sind grau und
## bemerken ihn nicht; niedrig = die Patrouille bemerkt ihn unterwegs.
const PATROL_HIGH_LEVEL := 15
const PATROL_LOW_LEVEL := 5
const PATROL_GROUP := &"banditenlager_patrouille"
## Zuschauerplatz (lokal) am Südtor neben der Route.
const PATROL_WATCH := Vector3(20, 0, 42)
## Platz (lokal), an dem die Patrouille den Spieler bemerkt: so weit von den
## Lagergruppen, dass sie ihn nicht auch bemerken (Abstand > Aggro-Radius +
## Radius der Gruppe).
const PATROL_AMBUSH := Vector3(14, 0, 33)
## Mindestabstand des herankommenden Banditen, bevor die Stufe sinkt (größer
## als der Aggro-Radius, damit er den Spieler erst unterwegs bemerkt).
const PATROL_NOTICE_MIN := 24.0


func _patrol_name(label: String) -> String:
	var size := get_tree().root.size
	return "ki145_%dx%d_%s" % [size.x, size.y, label]


## Punkt im Banditenlager (lokale Gebietskoordinaten → Welt).
func _patrol_point(local: Vector3) -> Vector3:
	var zone := _zone(&"banditenlager")
	return zone.to_global(local) if zone != null else local


## Gegner der Patrouille: beim Host nach Spawngruppe, beim Client alle
## lebenden Gegner nahe der Route (x = 9, z zwischen −37 und 37, lokal).
func _patrol_enemies() -> Array:
	var result: Array = []
	var zone := _zone(&"banditenlager")
	for unit in Unit.all_units(get_tree()):
		var enemy := unit as Enemy
		if enemy == null or enemy.is_dead():
			continue
		if Network.is_host():
			if enemy.spawn_group_id == PATROL_GROUP:
				result.append(enemy)
		elif zone != null:
			var local := zone.to_local(enemy.global_position)
			if absf(local.x - 9.0) < 2.5 and absf(local.z) < 37.0:
				result.append(enemy)
	result.sort_custom(func(a: Enemy, b: Enemy) -> bool: return String(a.name) < String(b.name))
	return result


func _patrol_log(label: String, enemies: Array) -> void:
	var zone := _zone(&"banditenlager")
	var parts: PackedStringArray = []
	for entry: Variant in enemies:
		var enemy := entry as Enemy if is_instance_valid(entry) else null
		if enemy == null:
			continue
		var ai := enemy.get_ai()
		var local := zone.to_local(enemy.global_position) if zone != null else enemy.global_position
		var text := "%s (%s) %s lokal=(%.1f, %.1f)" % [enemy.name, enemy.enemy_id, ai.get_state_name(), local.x, local.z]
		if Network.is_host():
			var leash := zone.to_local(ai.leash_center) if zone != null else ai.leash_center
			text += " Wegpunkt=%d Richtung=%+d läuft=%s Leine-Mitte=(%.1f, %.1f)" % [ai.route_index, ai.route_dir,
					ai.is_patrolling(), leash.x, leash.z]
			if ai.column_role >= 0:
				text += " Kolonne=%s" % ("Anführer" if ai.column_role == 0 else "Folger %d" % ai.column_role)
		parts.append(text)
	print("Probe: %.2f s %s – %s" % [Network.host_time(), label, " | ".join(parts)])


## Wartet (Spieler am Leben halten), bis ein Bandit der Patrouille nach
## Süden zum Wegpunkt 0 läuft und zwischen PATROL_NOTICE_MIN und distance
## Metern vom Hinterhalt entfernt ist (noch außerhalb des Aggro-Radius).
## Gibt ihn zurück (oder null).
func _patrol_wait_southbound(patrol: Array, players: Array, distance: float, limit: float) -> Enemy:
	var ambush := _patrol_point(PATROL_AMBUSH)
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < limit * 1000.0:
		for entry: Variant in patrol:
			var enemy := entry as Enemy if is_instance_valid(entry) else null
			if enemy == null:
				continue
			var ai := enemy.get_ai()
			var away := _boss_flat(enemy.global_position, ambush)
			if ai.is_patrolling() and ai.route_index == 1 and ai.route_dir == -1 \
					and away >= PATROL_NOTICE_MIN and away <= distance:
				return enemy
		await _boss_wait_alive(players, 0.1)
	return null


## Bild aufnehmen, nachdem ein paar Bilder gelaufen sind.
func _patrol_shot(label: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await _shot(_patrol_name(label))


## Bildschirmfoto-Tour (#145) im Banditenlager: Patrouille unterwegs (Umriss
## der Route und Overlay), Pause am Wegpunkt, Kampf mit Leine ab
## Kampfbeginn, Rückkehr zum nächsten Wegpunkt und Fortsetzen, Route im
## Bau-Modus. Speichert nichts.
func _run_patrol_tour() -> void:
	var world := await _await_world()
	if world == null or not world.has_method(&"get_hud"):
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var manager := await _await_enemies()
	var player: PlayerCharacter = world.get_local_player()
	var overlays := world.find_children("*", "EnemyAiOverlay", true, false)
	if manager == null or overlays.is_empty() or _zone(&"banditenlager") == null:
		push_error("UiScreenshots: Gegner, KI-Overlay oder Banditenlager fehlen")
		get_tree().quit(1)
		return
	var overlay := overlays[0] as EnemyAiOverlay
	var plates_before := _spell_enemy_plates(world, true)
	player.get_experience().request_dev("set_level", PATROL_HIGH_LEVEL)
	await _wait(0.5)
	(world.get_hud() as Hud).get_level_up_banner().visible = false
	get_viewport().warp_mouse(Vector2(get_viewport().get_visible_rect().size.x / 2.0, 60.0))
	var players: Array = [player]
	# Zuschauer am Südtor neben der Route, für die Banditen grau.
	_ai_place(world, _patrol_point(PATROL_WATCH), _patrol_point(Vector3(9, 0, 0)))
	await _boss_wait_alive(players, 4.0)
	var patrol := _patrol_enemies()
	if patrol.size() < 2:
		push_error("UiScreenshots: Patrouille fehlt (%d Gegner)" % patrol.size())
		get_tree().quit(1)
		return
	_patrol_log("Tour Start", patrol)
	# 1. Unterwegs: Umriss der Spawnbereiche (Route), ohne KI-Overlay.
	manager.set_debug_visible(true)
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 15000:
		var walking := 0
		for enemy: Enemy in patrol:
			# Kolonne (#148): Folger laufen ihrem Platz nach, nicht der Route.
			if enemy.get_ai().is_patrolling() or (enemy.get_ai().is_following() and enemy.get_ai().is_moving()):
				walking += 1
		if walking == patrol.size():
			break
		await _boss_wait_alive(players, 0.2)
	await _boss_wait_alive(players, 3.0)
	_ai_overview(_patrol_point(Vector3(9, 0, 0)), 62.0, 38.0)
	_patrol_log("Tour unterwegs", patrol)
	await _patrol_shot("01_patrouille_unterwegs")
	# 2. Nah dran mit Overlay: ein Bandit wartet an einem Wegpunkt.
	overlay.set_overlay_visible(true)
	var first := patrol[0] as Enemy
	var paused := false
	start = Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 40000:
		if not first.get_ai().is_moving():
			paused = true
			break
		await _boss_wait_alive(players, 0.1)
	_ai_overview(first.global_position, 9.0, 10.0)
	overlay.refresh()
	_patrol_log("Tour Wegpunkt (Pause %s)" % paused, patrol)
	await _patrol_shot("02_pause_am_wegpunkt")
	# 3. Kampf: Der Spieler wartet (grau) abseits am Südtor; kommt ein Bandit
	# der Patrouille heran, sinkt seine Stufe und der Bandit bemerkt ihn.
	_ai_place(world, _patrol_point(PATROL_AMBUSH), _patrol_point(Vector3(9, 0, 0)))
	var coming: Enemy = await _patrol_wait_southbound(patrol, players, 34.0, 60.0)
	if coming != null:
		first = coming
	player.get_experience().request_dev("set_level", PATROL_LOW_LEVEL)
	await _wait(0.3)
	(world.get_hud() as Hud).get_level_up_banner().visible = false
	var fighting: bool = await _boss_wait_state(first, players, EnemyAi.State.COMBAT, 8.0)
	await _boss_wait_alive(players, 2.0)
	_use_side(first, player, overlay, 1.0)
	_patrol_log("Tour Kampf (%s)" % fighting, patrol)
	await _patrol_shot("03_kampf_leine_ab_kampfbeginn")
	# 4. Der Spieler verschwindet (weiter als ki_aktiv_radius): Rückkehr zum
	# nächsten Wegpunkt, unverwundbar.
	_ai_place(world, _patrol_point(Vector3(120, 0, 0)), _patrol_point(Vector3.ZERO))
	var returning: bool = await _boss_wait_state(first, [], EnemyAi.State.RETURN, 6.0)
	# Ohne HUD (der Gebietsname des Ziels der Teleportation stünde im Bild).
	var hud_node := world.get_hud() as Node
	hud_node.set(&"visible", false)
	var waypoint := first.get_ai().return_point()
	_ai_overview((first.global_position + waypoint) * 0.5, 16.0, 12.0)
	overlay.refresh()
	_patrol_log("Tour Rückkehr (%s, Ziel lokal %s)" % [returning,
			_zone(&"banditenlager").to_local(waypoint)], patrol)
	await _patrol_shot("04_rueckkehr_zum_wegpunkt")
	hud_node.set(&"visible", true)
	var idle: bool = await _boss_wait_state(first, [], EnemyAi.State.IDLE, 15.0)
	_patrol_log("Tour am Wegpunkt (Ruhe %s)" % idle, patrol)
	# 5. Zuschauer zurück (grau): die Patrouille setzt die Route fort.
	player.get_experience().request_dev("set_level", PATROL_HIGH_LEVEL)
	await _wait(0.5)
	_ai_place(world, _patrol_point(PATROL_WATCH), _patrol_point(Vector3(9, 0, 0)))
	await _boss_wait_alive(players, 5.0)
	(world.get_hud() as Hud).get_level_up_banner().visible = false
	_ai_overview(_patrol_point(Vector3(9, 0, 0)), 62.0, 38.0)
	overlay.refresh()
	_patrol_log("Tour fortgesetzt", patrol)
	await _patrol_shot("05_route_fortgesetzt")
	overlay.set_overlay_visible(false)
	manager.set_debug_visible(false)
	_spell_enemy_plates(world, plates_before)
	# 6. Bau-Modus (offline): Route mit Kreisen je Wegpunkt, ohne Radius-Griff.
	var mode: BuildMode = world.get_build_mode() if world.has_method(&"get_build_mode") else null
	if mode != null:
		_ai_player_camera(player)
		Network.leave_session()
		await _wait(2.0)
		if mode.start():
			await _wait(0.5)
			var area := _zone(&"banditenlager").get_node_or_null(^"Enemies/Patrouille") as EnemySpawnArea
			if area != null:
				mode.select_tool(&"auswahl")
				mode.select_node(area)
				_build_look(mode, area.global_position, Vector3(-30, 48, 40))
				await _wait(0.8)
				print("Probe: Bau-Modus – %s · Griff %s · Kreise %d · Strecken %d" % [
						" / ".join(BuildSelection.describe(area)), mode.get_overlay().is_radius_handle_visible(),
						mode.get_overlay().get_rings_for(area).size(), mode.get_overlay().get_route_lines_for(area).size()])
				await _shot(_patrol_name("06_bau_modus_route"))
			mode.stop()
		else:
			print("Probe: Bau-Modus gesperrt – %s" % mode.get_blocked_reason())
	get_tree().quit()


## Zwei-Instanzen-Probe (#145), Host (A): Sobald der Client da ist, stehen
## beide am Rand des Banditenlagers (für die Banditen grau) und beobachten
## die Patrouille; A gibt alle 2 s Stand und Wegpunkt aus. Danach senkt A
## seine Stufe und stellt sich vor einen Banditen (Kampf), dann verschwindet
## er (Rückkehr zum Wegpunkt).
func _run_patrol_probe_host() -> void:
	var world := await _await_world()
	var manager := await _await_enemies()
	if world == null or manager == null:
		push_error("UiScreenshots: Spielwelt oder Gegner fehlen")
		get_tree().quit(1)
		return
	for i in 240:
		if world.get_all_players().size() >= 2:
			break
		await _wait(0.5)
	print("Probe: Client ist da")
	var player: PlayerCharacter = world.get_local_player()
	player.get_experience().request_dev("set_level", PATROL_HIGH_LEVEL)
	_ai_place(world, _patrol_point(PATROL_WATCH), _patrol_point(Vector3(9, 0, 0)))
	await _wait(4.0)
	var patrol := _patrol_enemies()
	for entry: Variant in patrol:
		var enemy := entry as Enemy
		enemy.get_ai().state_changed.connect(func(state: int) -> void:
			print("Probe: Host %.2f s %s Zustand %s" % [Network.host_time(), enemy.name,
					EnemyAi.STATE_NAMES.get(state, "?")]))
	var players: Array = world.get_all_players()
	for i in 10:
		_patrol_log("Host beobachtet", patrol)
		await _boss_wait_alive(players, 2.0)
	var first := patrol[0] as Enemy
	_ai_place(world, _patrol_point(PATROL_AMBUSH), _patrol_point(Vector3(9, 0, 0)))
	var coming: Enemy = await _patrol_wait_southbound(patrol, players, 34.0, 60.0)
	if coming != null:
		first = coming
	player.get_experience().request_dev("set_level", PATROL_LOW_LEVEL)
	_patrol_log("Host Stufe %d am Südtor, %s kommt" % [PATROL_LOW_LEVEL, first.name], patrol)
	await _boss_wait_state(first, players, EnemyAi.State.COMBAT, 8.0)
	_patrol_log("Host Kampf", patrol)
	await _boss_wait_alive(players, 3.0)
	_ai_place(world, _patrol_point(Vector3(120, 0, 0)), _patrol_point(Vector3.ZERO))
	await _boss_wait_state(first, [], EnemyAi.State.RETURN, 6.0)
	_patrol_log("Host Rückkehr", patrol)
	await _boss_wait_state(first, [], EnemyAi.State.IDLE, 15.0)
	_patrol_log("Host wieder in Ruhe", patrol)
	await _wait(6.0)
	_patrol_log("Host Ende", patrol)
	await _wait(2.0)
	get_tree().quit()


## Zwei-Instanzen-Probe (#145), Client (B): steht am Rand des Lagers, gibt
## alle 2 s aus, wo er die Patrouille sieht (Host-Zeit wie beim Host), und
## fotografiert sie unterwegs und im Kampf.
func _run_patrol_probe_client() -> void:
	var world := await _await_world()
	if world == null:
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var player: PlayerCharacter = world.get_local_player()
	player.get_experience().request_dev("set_level", PATROL_HIGH_LEVEL)
	_spell_enemy_plates(world, true)
	_ai_place(world, _patrol_point(PATROL_WATCH + Vector3(4, 0, 0)), _patrol_point(Vector3(9, 0, 0)))
	await _wait(5.0)
	get_viewport().warp_mouse(Vector2(get_viewport().get_visible_rect().size.x / 2.0, 60.0))
	var patrol := _patrol_enemies()
	for entry: Variant in patrol:
		var enemy := entry as Enemy
		enemy.get_ai().state_changed.connect(func(state: int) -> void:
			print("Probe: Client %.2f s %s Zustand %s" % [Network.host_time(), enemy.name,
					EnemyAi.STATE_NAMES.get(state, "?")]))
	_ai_overview(_patrol_point(Vector3(9, 0, 0)), 62.0, 38.0)
	var combat_shot := false
	var start := Time.get_ticks_msec()
	var next_log := 0
	while Time.get_ticks_msec() - start < 110000:
		var elapsed := Time.get_ticks_msec() - start
		# Host beendet: die Patrouille verschwindet, dann gibt es nichts mehr zu sehen.
		if not patrol.any(func(e: Variant) -> bool: return is_instance_valid(e)):
			print("Probe: Client – Patrouille nicht mehr da (Host beendet)")
			break
		if elapsed >= next_log:
			_patrol_log("Client sieht", patrol)
			if next_log == 4000:
				await _patrol_shot("probe_client_unterwegs")
			next_log += 2000
		for entry: Variant in patrol:
			var enemy := entry as Enemy if is_instance_valid(entry) else null
			if enemy != null and not combat_shot and enemy.get_ai().state == EnemyAi.State.COMBAT:
				combat_shot = true
				await _wait(1.5)
				_ai_overview(enemy.global_position, 16.0, 14.0)
				_patrol_log("Client Kampf", patrol)
				await _patrol_shot("probe_client_kampf")
				_ai_overview(_patrol_point(Vector3(9, 0, 0)), 62.0, 38.0)
		await get_tree().process_frame
	_patrol_log("Client Ende", patrol)
	Network.leave_session()
	await _wait(0.5)
	get_tree().quit()


# --- Kolonne (#148) ------------------------------------------------------------

func _column_name(label: String) -> String:
	var size := get_tree().root.size
	return "ki148_%dx%d_%s" % [size.x, size.y, label]


## Kolonne der Lagerpatrouille (nur Host) oder null.
func _column_patrol(manager: EnemySpawnManager) -> EnemyPatrol:
	var zone := _zone(&"banditenlager")
	var area := zone.get_node_or_null(^"Enemies/Patrouille") as EnemySpawnArea if zone != null else null
	return manager.get_patrol(area) if manager != null and area != null else null


## Warten (Spieler am Leben halten), bis condition wahr ist. Gibt zurück, ob
## sie eintrat.
func _column_wait(condition: Callable, players: Array, limit: float) -> bool:
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < limit * 1000.0:
		if condition.call():
			return true
		await _boss_wait_alive(players, 0.1)
	return condition.call()


## Stehen alle drei in der Kolonne und die Folger höchstens tolerance Meter
## von ihrem Platz?
static func _column_formed(patrol: EnemyPatrol, size: int, tolerance: float) -> bool:
	if patrol == null or patrol.get_leader() == null:
		return false
	var column := patrol.get_column()
	if column.size() < size:
		return false
	for k in range(1, column.size()):
		var slot: Variant = column[k].get_ai().get_follow_target()
		if slot == null or _boss_flat(column[k].global_position, slot) > tolerance:
			return false
	return true


## Kamera schräg hinter den Anführer, Blick auf die Kolonne.
func _column_camera(patrol: EnemyPatrol) -> void:
	var leader := patrol.get_leader() if patrol != null else null
	if leader == null:
		return
	var column := patrol.get_column()
	var center := leader.global_position
	for enemy in column:
		center += enemy.global_position
	center /= float(column.size() + 1)
	_ai_overview(center, 9.0, 9.0)


## Bildschirmfoto-Tour (#148) im Banditenlager: Kolonne unterwegs, an der
## Wende (Nordtor), Kampf, nach dem Kampf wieder in Formation, nach dem Tod
## des Anführers. Overlay (F8) zeigt Anführer und Folger. Speichert nichts.
func _run_column_tour() -> void:
	var world := await _await_world()
	if world == null or not world.has_method(&"get_hud"):
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var manager := await _await_enemies()
	var player: PlayerCharacter = world.get_local_player()
	var overlays := world.find_children("*", "EnemyAiOverlay", true, false)
	var patrol := _column_patrol(manager)
	if manager == null or overlays.is_empty() or patrol == null:
		push_error("UiScreenshots: Gegner, KI-Overlay oder Kolonne fehlen")
		get_tree().quit(1)
		return
	var overlay := overlays[0] as EnemyAiOverlay
	var plates_before := _spell_enemy_plates(world, true)
	player.get_experience().request_dev("set_level", PATROL_HIGH_LEVEL)
	await _wait(0.5)
	(world.get_hud() as Hud).get_level_up_banner().visible = false
	get_viewport().warp_mouse(Vector2(get_viewport().get_visible_rect().size.x / 2.0, 60.0))
	var players: Array = [player]
	_ai_place(world, _patrol_point(PATROL_WATCH), _patrol_point(Vector3(9, 0, 0)))
	overlay.set_overlay_visible(true)
	# 1. Unterwegs nach Norden: in Formation, Anführer vorn.
	var formed: bool = await _column_wait(func() -> bool:
		var leader := patrol.get_leader()
		return leader != null and leader.get_ai().is_patrolling() and _column_formed(patrol, 3, 1.0) \
				and _zone(&"banditenlager").to_local(leader.global_position).z < 20.0, players, 40.0)
	_column_camera(patrol)
	overlay.refresh()
	_patrol_log("Kolonne unterwegs (%s)" % formed, patrol.get_column())
	await _patrol_shot_named(_column_name("01_kolonne_unterwegs"))
	# 2. Wende am Nordtor: Der Anführer läuft zurück an den Folgern vorbei.
	var nord := _patrol_point(Vector3(9, 0, -35))
	_ai_place(world, _patrol_point(Vector3(20, 0, -30)), nord)
	var turned: bool = await _column_wait(func() -> bool:
		var leader := patrol.get_leader()
		return leader != null and leader.get_ai().route_dir == -1 and leader.get_ai().is_patrolling() \
				and _boss_flat(leader.global_position, nord) > 3.0, players, 60.0)
	_column_camera(patrol)
	overlay.refresh()
	_patrol_log("Kolonne an der Wende (%s)" % turned, patrol.get_column())
	await _patrol_shot_named(_column_name("02_wende"))
	# 3. Kampf: Spieler am Südtor, die Kolonne kommt heran und greift an.
	_ai_place(world, _patrol_point(PATROL_AMBUSH), _patrol_point(Vector3(9, 0, 0)))
	var ambush := _patrol_point(PATROL_AMBUSH)
	await _column_wait(func() -> bool:
		var leader := patrol.get_leader()
		return leader != null and _boss_flat(leader.global_position, ambush) < 30.0, players, 60.0)
	var members := patrol.get_members()
	player.get_experience().request_dev("set_level", PATROL_LOW_LEVEL)
	await _wait(0.3)
	(world.get_hud() as Hud).get_level_up_banner().visible = false
	var fighting: bool = await _column_wait(func() -> bool:
		return members.any(func(e: Enemy) -> bool: return is_instance_valid(e) and e.get_ai().state == EnemyAi.State.COMBAT),
		players, 10.0)
	await _boss_wait_alive(players, 2.0)
	_ai_overview(player.global_position, 12.0, 10.0)
	overlay.refresh()
	_patrol_log("Kolonne im Kampf (%s)" % fighting, members)
	await _patrol_shot_named(_column_name("03_kampf"))
	# 4. Spieler verschwindet: alle kehren zurück, hängen sich an und gehen
	# wieder in Formation.
	player.get_experience().request_dev("set_level", PATROL_HIGH_LEVEL)
	_ai_place(world, _patrol_point(Vector3(120, 0, 0)), _patrol_point(Vector3.ZERO))
	await _column_wait(func() -> bool: return patrol.get_column().size() == members.size(), [], 30.0)
	_ai_place(world, _patrol_point(PATROL_WATCH), _patrol_point(Vector3(9, 0, 0)))
	(world.get_hud() as Hud).get_level_up_banner().visible = false
	var again: bool = await _column_wait(func() -> bool:
		var leader := patrol.get_leader()
		return leader != null and leader.get_ai().is_patrolling() and _column_formed(patrol, members.size(), 1.0),
		players, 60.0)
	await _boss_wait_alive(players, 1.0)
	_column_camera(patrol)
	overlay.refresh()
	_patrol_log("Kolonne nach dem Kampf (%s)" % again, patrol.get_column())
	await _patrol_shot_named(_column_name("04_nach_dem_kampf_in_formation"))
	# 5. Tod des Anführers: der Nächste führt, die Kolonne läuft weiter.
	var old := patrol.get_leader()
	if old == null:
		push_error("UiScreenshots: kein Anführer")
		get_tree().quit(1)
		return
	if old != null:
		Combat.deal_damage(null, old, old.get_stats().health, &"physisch")
		if not old.is_dead():
			old.get_stats().set_health(0.0)
		old.get_combat().check_death()
	await _column_wait(func() -> bool:
		var leader := patrol.get_leader()
		return leader != null and leader != old and leader.get_ai().is_patrolling() \
				and _boss_flat(leader.global_position, old.global_position) > 4.0, players, 20.0)
	var leader_now := patrol.get_leader()
	if leader_now != null:
		_ai_overview((leader_now.global_position + old.global_position) * 0.5, 10.0, 9.0)
	overlay.refresh()
	_patrol_log("Kolonne nach dem Tod des Anführers %s" % old.name, patrol.get_column())
	await _patrol_shot_named(_column_name("05_nach_dem_tod_des_anfuehrers"))
	overlay.set_overlay_visible(false)
	_spell_enemy_plates(world, plates_before)
	get_tree().quit()


func _patrol_shot_named(file_name: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await _shot(file_name)


## Zwei-Instanzen-Probe (#148), Host (A): Sobald der Client da ist, steht A
## (grau) am Rand des Lagers und gibt alle 2 s die Kolonne aus; nach 20 s
## tötet er den Anführer und beobachtet weiter.
func _run_column_probe_host() -> void:
	var world := await _await_world()
	var manager := await _await_enemies()
	var patrol := _column_patrol(manager)
	if world == null or patrol == null:
		push_error("UiScreenshots: Spielwelt oder Kolonne fehlen")
		get_tree().quit(1)
		return
	for i in 240:
		if world.get_all_players().size() >= 2:
			break
		await _wait(0.5)
	print("Probe: Client ist da")
	var player: PlayerCharacter = world.get_local_player()
	player.get_experience().request_dev("set_level", PATROL_HIGH_LEVEL)
	_ai_place(world, _patrol_point(PATROL_WATCH), _patrol_point(Vector3(9, 0, 0)))
	var players: Array = world.get_all_players()
	for i in 12:
		_patrol_log("Host Kolonne", _patrol_enemies())
		await _boss_wait_alive(players, 2.0)
	var old := patrol.get_leader()
	if old != null:
		print("Probe: Host %.2f s tötet Anführer %s" % [Network.host_time(), old.name])
		old.get_stats().set_health(0.0)
		old.get_combat().check_death()
	for i in 10:
		_patrol_log("Host Kolonne", _patrol_enemies())
		await _boss_wait_alive(players, 2.0)
	get_tree().quit()


## Zwei-Instanzen-Probe (#148), Client (B): steht neben A, gibt alle 2 s aus,
## wo er die Kolonne sieht (Host-Zeit), und fotografiert sie.
func _run_column_probe_client() -> void:
	var world := await _await_world()
	if world == null:
		push_error("UiScreenshots: Spielwelt nicht gefunden")
		get_tree().quit(1)
		return
	var player: PlayerCharacter = world.get_local_player()
	player.get_experience().request_dev("set_level", PATROL_HIGH_LEVEL)
	_spell_enemy_plates(world, true)
	_ai_place(world, _patrol_point(PATROL_WATCH + Vector3(4, 0, 0)), _patrol_point(Vector3(9, 0, 0)))
	await _wait(4.0)
	get_viewport().warp_mouse(Vector2(get_viewport().get_visible_rect().size.x / 2.0, 60.0))
	var start := Time.get_ticks_msec()
	var shots := 0
	while Time.get_ticks_msec() - start < 60000:
		var column := _patrol_enemies()
		if column.is_empty() and Time.get_ticks_msec() - start > 10000:
			print("Probe: Client – Kolonne nicht mehr da (Host beendet)")
			break
		_patrol_log("Client Kolonne", column)
		if not column.is_empty() and shots < 3 and Time.get_ticks_msec() - start > 6000 * (shots + 1):
			var center := Vector3.ZERO
			for enemy: Enemy in column:
				center += enemy.global_position
			_ai_overview(center / float(column.size()), 9.0, 9.0)
			await _patrol_shot_named(_column_name("probe_client_%d" % (shots + 1)))
			shots += 1
		await _wait(2.0)
	Network.leave_session()
	await _wait(0.5)
	get_tree().quit()


# --- Werkzeug „Route“ (#146) ---------------------------------------------------------

func _route_name(label: String) -> String:
	var size := get_tree().root.size
	return "bau146_%dx%d_%s" % [size.x, size.y, label]


## Stand im Log („Probe:“): Werkzeug, Auswahl, Wegpunkte, Infofeld, Panel.
func _route_log(label: String, mode: BuildMode) -> void:
	var area := mode.get_selected() as EnemySpawnArea
	var names := PackedStringArray()
	if area != null:
		for marker in BuildSelection.route_markers(area):
			names.append("%s (%.1f, %.1f)" % [marker.name, marker.position.x, marker.position.z])
	var panel := mode.get_spawner_editor().get_panel()
	print("Probe: %s – Werkzeug %s, Auswahl %s, Wegpunkte [%s], Nummern %s, Laufweise sichtbar %s, Hinweis „%s“, Speichern gesperrt %s, Infofeld „%s“" % [
			label, mode.get_active_tool().tool_id, BuildSelection.node_path_of(area) if area != null else "–",
			", ".join(names), mode.get_overlay().get_route_label_texts(), panel.is_route_mode_visible(),
			panel.get_radius_hint(), mode.get_save_button().disabled, mode.info_text().replace("\n", " | ")])


## Bildschirmfoto-Tour (#146): Werkzeug „Route“ im Banditenlager. Speichert
## nur in Kopien unter user://bau_tour/.
func _run_route_tour() -> void:
	var world := await _await_world()
	var mode: BuildMode = world.get_build_mode() if world != null and world.has_method(&"get_build_mode") else null
	var camp := _zone(&"banditenlager")
	if mode == null or camp == null:
		push_error("UiScreenshots: Bau-Modus oder Banditenlager fehlen")
		get_tree().quit(1)
		return
	var players: Array = [world.get_local_player()]
	await _bar_alive(players, 2.0)
	(world.get_hud() as Hud).get_level_up_banner().visible = false
	_bar_mouse()
	Network.leave_session()
	await _wait(2.0)
	if not mode.start():
		print("Probe: Bau-Modus gesperrt – %s" % mode.get_blocked_reason())
		get_tree().quit(1)
		return
	var hashes := _build_zone_hashes()
	_build_redirect_saves(mode)
	mode.select_tool(&"route")
	var tool := mode.get_active_tool() as BuildRouteTool
	var group := camp.get_node(^"Enemies/Gruppe1") as EnemySpawnArea
	mode.select_node(group)
	# 1. Vier Wegpunkte an Gruppe1, Wegpunkt 2 aktiv.
	var c := group.global_position
	for offset: Vector2 in [Vector2(-10, -9), Vector2(10, -9), Vector2(10, 9), Vector2(-10, 9)]:
		tool.add_point_at(Vector2(c.x + offset.x, c.z + offset.y))
	tool._set_active(1)
	_build_look(mode, c, Vector3(-4, 34, 26))
	await _wait(0.6)
	_route_log("Tour vier Wegpunkte", mode)
	await _shot(_route_name("01_werkzeug_route_nummern"))
	# 2. Panel: Auswahlliste „Laufweise“ offen.
	var panel := mode.get_spawner_editor().get_panel()
	var button := panel.get_route_mode_field().get_option_button()
	button.show_popup()
	await _wait(0.5)
	_route_log("Tour Laufweise offen", mode)
	await _shot(_route_name("02_panel_laufweise"))
	button.get_popup().hide()
	# 3. Rundlauf gewählt: eine Strecke mehr.
	panel.get_route_mode_field().choose("1")
	await _wait(0.5)
	_route_log("Tour Rundlauf", mode)
	await _shot(_route_name("03_rundlauf"))
	# 4. Gruppe2 mit nur einem Wegpunkt: Hinweis, Speichern gesperrt.
	var second := camp.get_node(^"Enemies/Gruppe2") as EnemySpawnArea
	mode.select_node(second)
	tool.add_point_at(Vector2(second.global_position.x + 9, second.global_position.z - 4))
	_build_look(mode, second.global_position, Vector3(-4, 30, 24))
	var blocked := mode.save()
	print("Probe: Speichern mit einem Wegpunkt – ok %s, Zeilen %s" % [blocked["ok"], blocked["lines"]])
	await _wait(0.6)
	_route_log("Tour ein Wegpunkt", mode)
	await _shot(_route_name("04_ein_wegpunkt_gesperrt"))
	# 5. Einzelnen Wegpunkt löschen, an der Patrouille Nord verschieben und
	# einen Wegpunkt anhängen, in die Kopie speichern.
	tool._set_active(0)
	tool.delete_active()
	var patrol := camp.get_node(^"Enemies/Patrouille") as EnemySpawnArea
	mode.select_node(patrol)
	var north := BuildSelection.route_markers(patrol)[1].global_position
	tool.move_point_to(1, Vector2(north.x + 6, north.z))
	tool.add_point_at(Vector2(north.x + 20, north.z + 10))
	var report := mode.save()
	print("Probe: gespeichert %s – %s" % [report["ok"], report["lines"]])
	var copy := BUILD_TOUR_DIR.path_join("scenes/world/zones/banditenlager.tscn")
	var lines := PackedStringArray()
	for line in FileAccess.get_file_as_string(copy).split("\n"):
		if line.contains("Route") or line.contains("route_modus"):
			lines.append(line)
	print("Probe: Kopie banditenlager.tscn – %s" % " | ".join(lines))
	_build_look(mode, patrol.global_position, Vector3(-8, 70, 50))
	await _wait(0.6)
	_route_log("Tour gespeichert", mode)
	await _shot(_route_name("05_gespeichert"))
	print("Probe: echte Gebiets-Szenen unverändert %s" % (_build_zone_hashes() == hashes))
	mode.stop()
	mode.changes.clear()
	get_tree().quit()


# --- Werkzeug „Route“: Einfügen, Reihenfolge, Route entfernen (#151) ----------------

func _route_comfort_name(label: String) -> String:
	var size := get_tree().root.size
	return "bau151_%dx%d_%s" % [size.x, size.y, label]


## Wegpunkte der Kopie banditenlager.tscn unter user://bau_tour/ im Log.
func _route_comfort_copy_log(label: String) -> void:
	var copy := BUILD_TOUR_DIR.path_join("scenes/world/zones/banditenlager.tscn")
	var lines := PackedStringArray()
	for line in FileAccess.get_file_as_string(copy).split("\n"):
		if line.contains("Patrouille/Route") or line.contains("route_modus") or line.contains("name=\"Route\""):
			lines.append(line)
	print("Probe: %s – Kopie banditenlager.tscn: %s" % [label, " | ".join(lines)])


## Bildschirmfoto-Tour (#151): an der Patrouille im Banditenlager einen
## Wegpunkt per Klick auf die Linie einfügen, mit „Später“ umsortieren und die
## Route entfernen; jeweils speichern (nur in Kopien unter user://bau_tour/).
func _run_route_comfort_tour() -> void:
	var world := await _await_world()
	var mode: BuildMode = world.get_build_mode() if world != null and world.has_method(&"get_build_mode") else null
	var camp := _zone(&"banditenlager")
	if mode == null or camp == null:
		push_error("UiScreenshots: Bau-Modus oder Banditenlager fehlen")
		get_tree().quit(1)
		return
	var players: Array = [world.get_local_player()]
	await _bar_alive(players, 2.0)
	(world.get_hud() as Hud).get_level_up_banner().visible = false
	_bar_mouse()
	Network.leave_session()
	await _wait(2.0)
	if not mode.start():
		print("Probe: Bau-Modus gesperrt – %s" % mode.get_blocked_reason())
		get_tree().quit(1)
		return
	var hashes := _build_zone_hashes()
	_build_redirect_saves(mode)
	mode.select_tool(&"route")
	var tool := mode.get_active_tool() as BuildRouteTool
	var patrol := camp.get_node(^"Enemies/Patrouille") as EnemySpawnArea
	mode.select_node(patrol)
	_build_look(mode, patrol.global_position, Vector3(-30, 60, 30))
	await _wait(0.6)
	# 1. Klick auf die Linie Sued → Nord (echter Klick über die Kamera).
	var markers := BuildSelection.route_markers(patrol)
	var on_line := BuildSelection.marker_position(markers[0]).lerp(BuildSelection.marker_position(markers[1]), 0.3)
	var screen := get_viewport().get_camera_3d().unproject_position(on_line + Vector3.UP * 0.1)
	print("Probe: Linie unter dem Klick – %s" % [tool.pick_segment(screen)])
	tool.press(screen)
	tool.release(screen)
	# Eingefügten Punkt zur Seite ziehen, damit die neue Ecke sichtbar ist.
	var inserted := tool.get_active_point()
	var side := BuildSelection.marker_position(BuildSelection.route_markers(patrol)[inserted])
	tool.move_point_to(inserted, Vector2(side.x + 12, side.z))
	await _wait(0.6)
	_route_log("Tour eingefügt", mode)
	await _shot(_route_comfort_name("01_eingefuegt"))
	var report := mode.save()
	print("Probe: gespeichert (eingefügt) %s – %s" % [report["ok"], report["lines"]])
	_route_comfort_copy_log("eingefügt")
	# 2. Panel: Wegpunkt 2 aktiv, „Später“ gedrückt (Nummer 3).
	var panel := mode.get_spawner_editor().get_panel()
	panel.get_later_button().pressed.emit()
	await _wait(0.6)
	print("Probe: Früher frei %s, Später frei %s, Route entfernen sichtbar %s, Verlauf „%s“" % [
			not panel.get_earlier_button().disabled, not panel.get_later_button().disabled,
			panel.is_route_edit_visible(), mode.history.get_undo_name()])
	_route_log("Tour später", mode)
	await _shot(_route_comfort_name("02_panel_frueher_spaeter"))
	report = mode.save()
	print("Probe: gespeichert (umsortiert) %s – %s" % [report["ok"], report["lines"]])
	_route_comfort_copy_log("umsortiert")
	# 3. „Route entfernen“: wieder ein Kreis.
	panel.get_remove_route_button().pressed.emit()
	await _wait(0.6)
	print("Probe: Route entfernt – Route-Knoten %s, Radius-Griff %s, route_modus %d, Verlauf „%s“" % [
			patrol.get_route_node() != null, BuildSelection.has_radius_handle(patrol), patrol.route_modus,
			mode.history.get_undo_name()])
	_route_log("Tour entfernt", mode)
	await _shot(_route_comfort_name("03_route_entfernt"))
	report = mode.save()
	print("Probe: gespeichert (entfernt) %s – %s" % [report["ok"], report["lines"]])
	_route_comfort_copy_log("entfernt")
	print("Probe: echte Gebiets-Szenen unverändert %s" % (_build_zone_hashes() == hashes))
	mode.stop()
	mode.changes.clear()
	get_tree().quit()


# --- Spawner-Vorschau (#142) ---------------------------------------------------------

func _spawner_preview_name(label: String) -> String:
	var size := get_tree().root.size
	return "bau142_%dx%d_%s" % [size.x, size.y, label]


## Stand der Vorschau im Log („Probe:“): Bereich, Kapseln mit Label und
## Stelle, Zeile des Zeit-Seltenen, Button, Hinweis, Infofeld.
func _spawner_preview_log(label: String, mode: BuildMode) -> void:
	var editor := mode.get_spawner_editor()
	var preview := editor.get_preview()
	var panel := editor.get_panel()
	var capsules := PackedStringArray()
	for entry in preview.get_entries():
		var at: Transform3D = entry["transform"]
		capsules.append("%s @ (%.1f, %.1f, %.1f)" % [entry["text"], at.origin.x, at.origin.y, at.origin.z])
	var area := editor.get_area()
	print("Probe: %s – Bereich %s, %d Kapseln [%s], Zeit-Selten „%s“, Button aktiv %s, Hinweis „%s“, Infofeld „%s“" % [
			label, BuildSelection.node_path_of(area) if area != null else "–", capsules.size(),
			"; ".join(capsules), panel.get_preview_rare_text(), not panel.get_preview_button().disabled,
			panel.get_preview_hint(), mode.info_text().replace("\n", " | ")])


## Bildschirmfoto-Tour (#142): Spawner-Vorschau im Banditenlager (Kreis,
## Kolonne, geänderte Anzahl, Meldung ohne Gegner). Speichert nichts.
func _run_spawner_preview_tour() -> void:
	var world := await _await_world()
	var mode: BuildMode = world.get_build_mode() if world != null and world.has_method(&"get_build_mode") else null
	var camp := _zone(&"banditenlager")
	if mode == null or camp == null:
		push_error("UiScreenshots: Bau-Modus oder Banditenlager fehlen")
		get_tree().quit(1)
		return
	var players: Array = [world.get_local_player()]
	await _bar_alive(players, 2.0)
	(world.get_hud() as Hud).get_level_up_banner().visible = false
	_bar_mouse()
	Network.leave_session()
	await _wait(2.0)
	if not mode.start():
		print("Probe: Bau-Modus gesperrt – %s" % mode.get_blocked_reason())
		get_tree().quit(1)
		return
	var hashes := _build_zone_hashes()
	var table_hashes := _build_table_hashes()
	_build_redirect_saves(mode)
	var editor := mode.get_spawner_editor()
	var panel := editor.get_panel()
	var preview := editor.get_preview()
	# 1. Gruppe1 (Kreis, Radius 7): Vorschau mit drei Banditen.
	var group := camp.get_node(^"Enemies/Gruppe1") as EnemySpawnArea
	mode.select_node(group)
	_build_look(mode, group.global_position + Vector3(0, 0, -5), Vector3(-3, 18, 18))
	panel.get_preview_button().pressed.emit()
	await _wait(0.6)
	_spawner_preview_log("Tour Kreis", mode)
	await _shot(_spawner_preview_name("01_vorschau_kreis"))
	# 2. Patrouille (Route, Kolonne): alle am ersten Wegpunkt.
	var patrol := camp.get_node(^"Enemies/Patrouille") as EnemySpawnArea
	mode.select_node(patrol)
	var first := patrol.get_route_positions()[0] if patrol.has_route() else patrol.global_position
	_build_look(mode, first + Vector3(0, 0, -2), Vector3(-4, 7, 10))
	panel.get_preview_button().pressed.emit()
	await _wait(0.6)
	_spawner_preview_log("Tour Patrouille", mode)
	await _shot(_spawner_preview_name("02_vorschau_patrouille"))
	# 3. Gruppe1: Anzahl 3 → 6 und Stufe 7–8 (ungespeichert), Vorschau weg,
	# neue Vorschau mit den neuen Werten.
	mode.select_node(group)
	(panel.get_field("anzahl") as TableTextField).enter_text("6")
	(panel.get_field("stufe_max") as TableTextField).enter_text("8")
	(panel.get_field("stufe_min") as TableTextField).enter_text("7")
	print("Probe: nach der Änderung %d Kapseln" % preview.get_capsule_count())
	panel.get_preview_button().pressed.emit()
	_build_look(mode, group.global_position + Vector3(0, 0, -5), Vector3(-3, 18, 18))
	await _wait(0.6)
	_spawner_preview_log("Tour geänderte Werte", mode)
	await _shot(_spawner_preview_name("03_neue_vorschau_geaenderte_werte"))
	# 4. Meldung ohne Gegner (fehlende IDs nachgestellt, die Datenprüfung
	# ließe sie nicht zu).
	preview.enemy_row = func(_id: StringName) -> TableRow: return null
	panel.get_preview_button().pressed.emit()
	await _wait(0.6)
	_spawner_preview_log("Tour ohne Gegner", mode)
	await _shot(_spawner_preview_name("04_meldung_ohne_gegner"))
	print("Probe: echte Gebiets-Szenen unverändert %s, Tabellen unverändert %s" % [
			_build_zone_hashes() == hashes, _build_table_hashes() == table_hashes])
	mode.stop()
	mode.changes.clear()
	get_tree().quit()


# --- Skalieren und Zahlenfeld (#136) ----------------------------------------------------

func _scale_name(label: String) -> String:
	var size := get_tree().root.size
	return "bau136_%dx%d_%s" % [size.x, size.y, label]


## Stand im Log („Probe:“): Auswahl, Wert, Zahlenfeld, Verlauf, Infofeld.
func _scale_log(label: String, mode: BuildMode) -> void:
	var node := mode.get_selected()
	var toolbar := mode.get_toolbar()
	var fields := PackedStringArray()
	for field: StringName in BuildToolbar.VALUE_FIELDS:
		var edit := toolbar.get_value_edit(field)
		fields.append("%s=„%s“%s%s" % [field, edit.text, " (Fokus)" if edit.has_focus() else "",
				"" if edit.editable else " (aus)"])
	print("Probe: %s – Auswahl %s, Wert %s, Zahlenfeld [%s], Verlauf %d „%s“, Infofeld „%s“" % [
			label, BuildSelection.node_path_of(node) if node != null else "–",
			BuildSelection.get_value(node) if node != null else {}, ", ".join(fields),
			mode.history.undo_count(), mode.history.get_undo_name(), toolbar.get_info().replace("\n", " | ")])


## Bildschirmfoto-Tour (#136): Haus im Startdorf mit − verkleinern, mit +
## vergrößern, X im Zahlenfeld eintippen (Foto vor Enter), übernehmen und
## speichern (nur in eine Kopie unter user://bau_tour/).
func _run_scale_tour() -> void:
	var world := await _await_world()
	var mode: BuildMode = world.get_build_mode() if world != null and world.has_method(&"get_build_mode") else null
	var village: Node3D = null
	for zone in get_tree().get_nodes_in_group(WorldZone.GROUP):
		if zone.name == "Startdorf":
			village = zone
	if mode == null or village == null:
		push_error("UiScreenshots: Bau-Modus oder Startdorf fehlen")
		get_tree().quit(1)
		return
	var players: Array = [world.get_local_player()]
	await _bar_alive(players, 2.0)
	(world.get_hud() as Hud).get_level_up_banner().visible = false
	_bar_mouse()
	Network.leave_session()
	await _wait(2.0)
	if not mode.start():
		print("Probe: Bau-Modus gesperrt – %s" % mode.get_blocked_reason())
		get_tree().quit(1)
		return
	var hashes := _build_zone_hashes()
	_build_redirect_saves(mode)
	var house := village.get_node(^"Buildings/House2") as Node3D
	# Blick über das Haus hinweg: es steht unter der Werkzeugleiste, auch mit Faktor 2,5.
	var center := house.global_position + Vector3(0, 10, 0)
	mode.select_node(house)
	_build_look(mode, center, Vector3(-14, 16, 50))
	await _wait(0.6)
	_scale_log("Tour vorher", mode)
	# 1. Fünfmal − : Faktor 0,5 (ein Schritt im Verlauf).
	var minus := InputEventKey.new()
	minus.key_label = KEY_MINUS
	minus.keycode = KEY_MINUS
	minus.pressed = true
	for i in 5:
		mode._unhandled_input(minus)
	await _wait(0.6)
	_scale_log("Tour klein", mode)
	await _shot(_scale_name("01_klein"))
	# 2. + bis Faktor 2,5.
	var plus := InputEventKey.new()
	plus.key_label = KEY_PLUS
	plus.keycode = KEY_PLUS
	plus.pressed = true
	for i in 20:
		mode._unhandled_input(plus)
	await _wait(0.6)
	_scale_log("Tour groß", mode)
	await _shot(_scale_name("02_gross"))
	# 3. Zahlenfeld: Größe 1,5 übernehmen, X eintippen (Foto vor Enter).
	var toolbar := mode.get_toolbar()
	toolbar.enter_value(&"scale", "1,5")
	var x_edit := toolbar.get_value_edit(&"x")
	var new_x := BuildSelection.format_fixed(house.position.x + 8.0, 2)
	x_edit.grab_focus()
	x_edit.text = new_x
	x_edit.caret_column = new_x.length()
	await _wait(0.6)
	_scale_log("Tour Zahlenfeld getippt", mode)
	await _shot(_scale_name("03_zahlenfeld_eingabe"))
	toolbar.enter_value(&"x", new_x)
	await _wait(0.4)
	_scale_log("Tour Zahlenfeld übernommen", mode)
	# 4. Speichern: Ergebnis im Infofeld, Zeile der Kopie im Log.
	var report := mode.save()
	print("Probe: gespeichert %s – %s" % [report["ok"], report["lines"]])
	await _wait(0.6)
	_scale_log("Tour gespeichert", mode)
	await _shot(_scale_name("04_gespeichert"))
	var copy := BUILD_TOUR_DIR.path_join("scenes/world/zones/dorf.tscn")
	var lines := FileAccess.get_file_as_string(copy).split("\n")
	for i in lines.size() - 1:
		if lines[i].begins_with("[node name=\"House2\" "):
			print("Probe: Kopie dorf.tscn – %s | %s" % [lines[i], lines[i + 1]])
	print("Probe: echte Gebiets-Szenen unverändert %s" % (_build_zone_hashes() == hashes))
	mode.stop()
	mode.changes.clear()
	get_tree().quit()


# --- Raster und Zufall beim Setzen (#155) -------------------------------------------------

func _grid_random_name(label: String) -> String:
	var size := get_tree().root.size
	return "bau155_%dx%d_%s" % [size.x, size.y, label]


## Stand im Log („Probe:“): Raster, Schalter, nächstes Objekt, Auswahl, Infofeld.
func _grid_random_log(label: String, mode: BuildMode, tool: BuildPlaceTool) -> void:
	var node := mode.get_selected()
	print("Probe: %s – Raster %s, Zufall Drehung %s / Größe %s, nächstes Objekt %d° × %s, Auswahl %s %s, Verlauf %d „%s“, Infofeld „%s“" % [
			label, mode.is_grid_on(), tool.is_random_yaw(), tool.is_random_scale(),
			roundi(rad_to_deg(tool.get_yaw())), BuildSelection.format_fixed(tool.get_scale(), 2),
			BuildSelection.node_path_of(node) if node != null else "–",
			"Welt %s, Wert %s" % [node.global_position, BuildSelection.get_value(node)] if node != null else "",
			mode.history.undo_count(), mode.history.get_undo_name(), mode.get_toolbar().get_info().replace("\n", " | ")])


## Gesetztes Objekt im Log: Name, Welt-XZ, Drehung, Größe.
func _grid_random_placed(node: Node3D) -> void:
	if node == null:
		print("Probe: nichts gesetzt")
		return
	print("Probe: gesetzt %s bei %s / %s, Drehung %d°, Größe %s" % [node.name,
			BuildSelection.format_fixed(node.global_position.x, 2), BuildSelection.format_fixed(node.global_position.z, 2),
			roundi(rad_to_deg(BuildSelection.yaw_of(node.transform.basis))),
			BuildSelection.format_fixed(BuildSelection.scale_of(node.transform.basis), 2)])


## Bildschirmfoto-Tour (#155) auf der Wolfswiese: Katalog mit beiden
## Zufall-Schaltern und Vorschau, mehrere zufällig gedrehte und große Bäume
## und Steine, Zäune mit Raster in einer Reihe, gerastetes Verschieben und
## Pfeiltasten im Werkzeug „Auswahl“, Speichern (nur in eine Kopie unter
## user://bau_tour/).
func _run_grid_random_tour() -> void:
	var world := await _await_world()
	var mode: BuildMode = world.get_build_mode() if world != null and world.has_method(&"get_build_mode") else null
	var meadow: WorldZone = null
	for zone in get_tree().get_nodes_in_group(WorldZone.GROUP):
		if zone.name == "Wolfswiese":
			meadow = zone
	if mode == null or meadow == null:
		push_error("UiScreenshots: Bau-Modus oder Wolfswiese fehlen")
		get_tree().quit(1)
		return
	var players: Array = [world.get_local_player()]
	await _bar_alive(players, 2.0)
	(world.get_hud() as Hud).get_level_up_banner().visible = false
	_bar_mouse()
	Network.leave_session()
	await _wait(2.0)
	if not mode.start():
		print("Probe: Bau-Modus gesperrt – %s" % mode.get_blocked_reason())
		get_tree().quit(1)
		return
	var hashes := _build_zone_hashes()
	_build_redirect_saves(mode)
	mode.select_tool(&"objekte")
	var tool := mode.get_active_tool() as BuildPlaceTool
	tool.rng.seed = 155
	var at := func(x: float, z: float) -> Vector3:
		var p := meadow.global_transform * Vector3(x, 0, z)
		return Vector3(p.x, mode.ground_height(p.x, p.z), p.z)
	var center: Vector3 = at.call(-41, 25)
	_build_look(mode, center + Vector3(0, 1, 0), Vector3(-8, 24, 20))
	mode.clear_selection()
	var camera := mode.get_camera()
	# Vorschaubilder abwarten (zur Laufzeit gerendert).
	var catalog := mode.get_catalog()
	var thumbs := mode.get_thumbnails()
	for i in 60:
		var missing := 0
		for item in catalog.get_items():
			if thumbs.get_thumbnail(item["path"]) == null:
				missing += 1
		if missing == 0:
			break
		await _wait(0.25)
	tool.get_panel().refresh()
	var baum := "res://assets/welt/baeume/baum_klein.tscn"
	var stein := "res://assets/welt/steine/stein.tscn"
	var zaun := "res://assets/welt/zaeune/zaun.tscn"
	var click_at := func(x: float, z: float) -> Node3D:
		return tool.click(camera.unproject_position(at.call(x, z)))
	# 1. Katalog mit beiden Schaltern an, Baum gewählt, Vorschau gewürfelt.
	tool.get_panel().get_random_yaw_check().button_pressed = true
	tool.get_panel().get_random_scale_check().button_pressed = true
	tool.choose(baum)
	tool.update_mouse(camera.unproject_position(at.call(-46, 30)))
	await _wait(0.6)
	tool.update_mouse(camera.unproject_position(at.call(-46, 30)))
	await _wait(0.3)
	_grid_random_log("Tour Schalter an", mode, tool)
	await _shot(_grid_random_name("01_katalog_schalter_vorschau"))
	# 2. Fünf Bäume und vier Steine, zufällig gedreht und groß.
	for p: Vector2 in [Vector2(-46, 30), Vector2(-42, 27), Vector2(-37, 29), Vector2(-33, 26), Vector2(-49, 26)]:
		_grid_random_placed(click_at.call(p.x, p.y))
	tool.choose(stein)
	for p: Vector2 in [Vector2(-44, 34), Vector2(-40, 32), Vector2(-36, 34), Vector2(-31, 31)]:
		_grid_random_placed(click_at.call(p.x, p.y))
	tool.update_mouse(camera.unproject_position(at.call(-28, 28)))
	await _wait(0.6)
	_grid_random_log("Tour zufällig gesetzt", mode, tool)
	await _shot(_grid_random_name("02_zufaellig_gesetzt"))
	# 3. Zufall aus, Raster an (G): fünf Zäune in einer Reihe, leicht neben
	# dem Raster geklickt – sie rasten trotzdem auf ganze Meter ein.
	tool.get_panel().get_random_yaw_check().button_pressed = false
	tool.get_panel().get_random_scale_check().button_pressed = false
	var g := InputEventKey.new()
	g.physical_keycode = KEY_G
	g.keycode = KEY_G
	g.pressed = true
	mode._unhandled_input(g)
	tool.choose(zaun)
	tool.rotate_preview(roundi(rad_to_deg(tool.get_yaw()) / BuildMode.EDIT_SETTINGS.rotate_step_deg))
	for i in 5:
		_grid_random_placed(click_at.call(-47.3 + i * 3.0 + 0.15 * (i % 3), 39.4 - 0.2 * (i % 2)))
	tool.update_mouse(camera.unproject_position(at.call(-30.4, 40.3)))
	await _wait(0.6)
	_grid_random_log("Tour Raster gesetzt", mode, tool)
	await _shot(_grid_random_name("03_raster_zaeune"))
	# 4. Werkzeug „Auswahl“: Stein gerastet verschieben (wie beim Ziehen) und
	# mit Pfeil rechts zum nächsten Rasterpunkt.
	tool.clear_choice()
	mode.select_tool(&"auswahl")
	var rock := meadow.get_node_or_null(^"Props/Stein2") as Node3D
	if rock != null:
		mode.select_node(rock)
		var before := BuildSelection.get_value(rock)
		var target := rock.global_position + Vector3(2.3, 0, 1.6)
		mode.preview_value(rock, BuildSelection.value_at_world(rock, mode.grid_snap(Vector2(target.x, target.z))))
		mode.commit_value(rock, before, BuildSelection.get_value(rock))
		mode.nudge_selected(Vector2(1, 0))
	await _wait(0.6)
	_grid_random_log("Tour Raster Auswahl", mode, tool)
	await _shot(_grid_random_name("04_raster_auswahl"))
	# 5. Speichern (Kopie): Größen und Drehungen in der Datei.
	var report := mode.save()
	print("Probe: gespeichert %s – %s" % [report["ok"], report["lines"]])
	var copy: String = mode.saver.path_resolver.call(meadow.scene_file_path)
	var lines := FileAccess.get_file_as_string(copy).split("\n")
	for i in lines.size() - 1:
		if lines[i].begins_with("[node name=\"") and lines[i].contains("parent=\"Props\""):
			print("Probe: Kopie – %s | %s" % [lines[i], lines[i + 1]])
	await _wait(0.6)
	_grid_random_log("Tour gespeichert", mode, tool)
	await _shot(_grid_random_name("05_gespeichert"))
	print("Probe: echte Gebiets-Szenen unverändert %s" % (_build_zone_hashes() == hashes))
	mode.stop()
	mode.changes.clear()
	get_tree().quit()


# --- Mehrfachauswahl (#156) ----------------------------------------------------------

func _multi_select_name(label: String) -> String:
	var size := get_tree().root.size
	return "bau156_%dx%d_%s" % [size.x, size.y, label]


## Stand im Log („Probe:“): Auswahlmenge, Anker, Umrisse, Verlauf, Infofeld.
func _multi_select_log(label: String, mode: BuildMode) -> void:
	var names := PackedStringArray()
	for node in mode.get_selection():
		names.append("%s@%s/%s" % [BuildSelection.node_path_of(node), BuildSelection.format_fixed(node.global_position.x, 2),
				BuildSelection.format_fixed(node.global_position.z, 2)])
	var anchor := mode.get_selected()
	print("Probe: %s – Auswahl [%s], Anker %s, Umrisse %d, Verlauf %d „%s“, Infofeld „%s“" % [
			label, ", ".join(names), BuildSelection.node_path_of(anchor) if anchor != null else "–",
			mode.get_overlay().get_highlight_count(), mode.history.undo_count(), mode.history.get_undo_name(),
			mode.get_toolbar().get_info().replace("\n", " | ")])


## Bildschirmfoto-Tour (#156) auf der Wolfswiese: drei Zäune und ein Baum
## neben dem Teleport-Punkt, Rahmen beim Aufziehen, Gruppe gewählt mit
## Infofeld, Gruppe gezogen, teilweises Löschen (der Punkt bleibt) mit
## Meldung, Rückgängig und Speichern (nur in eine Kopie unter
## user://bau_tour/).
func _run_multi_select_tour() -> void:
	var world := await _await_world()
	var mode: BuildMode = world.get_build_mode() if world != null and world.has_method(&"get_build_mode") else null
	var meadow: WorldZone = null
	for zone in get_tree().get_nodes_in_group(WorldZone.GROUP):
		if zone.name == "Wolfswiese":
			meadow = zone
	if mode == null or meadow == null:
		push_error("UiScreenshots: Bau-Modus oder Wolfswiese fehlen")
		get_tree().quit(1)
		return
	var players: Array = [world.get_local_player()]
	await _bar_alive(players, 2.0)
	(world.get_hud() as Hud).get_level_up_banner().visible = false
	_bar_mouse()
	Network.leave_session()
	await _wait(2.0)
	if not mode.start():
		print("Probe: Bau-Modus gesperrt – %s" % mode.get_blocked_reason())
		get_tree().quit(1)
		return
	var hashes := _build_zone_hashes()
	_build_redirect_saves(mode)
	mode.select_tool(&"auswahl")
	var tool := mode.get_active_tool() as BuildSelectTool
	var at := func(x: float, z: float) -> Vector3:
		var p := meadow.global_transform * Vector3(x, 0, z)
		return Vector3(p.x, mode.ground_height(p.x, p.z), p.z)
	var zaun := "res://assets/welt/zaeune/zaun.tscn"
	var baum := "res://assets/welt/baeume/baum_klein.tscn"
	var placed: Array[Node3D] = []
	# x, z (lokal in der Wolfswiese), Drehung.
	for p: Vector3 in [Vector3(-47, 50, 0.0), Vector3(-42, 50, 0.0), Vector3(-37, 50, 0.0), Vector3(-44, 45, 0.6)]:
		var point: Vector3 = at.call(p.x, p.y)
		var node := mode.place_scene(zaun if placed.size() < 3 else baum, Vector2(point.x, point.z), p.z)
		if node != null:
			placed.append(node)
	var teleport := meadow.get_node_or_null(^"Points/Teleport") as Node3D
	mode.clear_selection()
	var center: Vector3 = at.call(-42, 52)
	_build_look(mode, center + Vector3(0, 1, 0), Vector3(0, 22, 18))
	var camera := mode.get_camera()
	await _wait(0.6)
	# 1. Rahmen beim Aufziehen (von links oben im Leeren bis rechts unten).
	var corners: Array[Vector2] = []
	for node in placed:
		corners.append(camera.unproject_position(node.global_position))
	if teleport != null:
		corners.append(camera.unproject_position(teleport.global_position))
	var lo := corners[0]
	var hi := corners[0]
	for c in corners:
		lo = Vector2(minf(lo.x, c.x), minf(lo.y, c.y))
		hi = Vector2(maxf(hi.x, c.x), maxf(hi.y, c.y))
	lo -= Vector2(140, 90)
	hi += Vector2(140, 90)
	print("Probe: Rahmen %s → %s, Objekt am Startpunkt %s" % [lo, hi, mode.pick_at(lo)])
	tool.press(lo)
	tool.drag_to(lo + (hi - lo) * 0.5)
	tool.drag_to(hi)
	await _wait(0.4)
	_multi_select_log("Tour Rahmen", mode)
	await _shot(_multi_select_name("01_rahmen_aufziehen"))
	tool.release(hi)
	await _wait(0.4)
	# 2. Gruppe gewählt mit Infofeld.
	_multi_select_log("Tour Gruppe gewählt", mode)
	await _shot(_multi_select_name("02_gruppe_gewaehlt"))
	# 3. Gruppe ziehen: am mittleren Zaun 6 m nach rechts und 3 m nach vorn.
	if placed.size() >= 2:
		var grab := placed[1]
		var from := camera.unproject_position(grab.global_position + Vector3(0, 0.5, 0))
		var hit := mode.ray_hit_box(from, grab)
		var to := camera.unproject_position(hit + Vector3(6, 0, 3))
		tool.press(from)
		tool.drag_to(from + (to - from) * 0.5)
		tool.drag_to(to)
		tool.release(to)
	await _wait(0.6)
	_multi_select_log("Tour Gruppe verschoben", mode)
	await _shot(_multi_select_name("03_gruppe_verschoben"))
	# 4. Entf: Zäune und Baum weg, der Teleport-Punkt bleibt gewählt.
	mode.delete_selected()
	await _wait(0.6)
	_multi_select_log("Tour teilweise gelöscht", mode)
	await _shot(_multi_select_name("04_teilweise_geloescht"))
	# 5. Rückgängig (Gruppe wieder da und gewählt), Speichern in die Kopie.
	mode.undo()
	var report := mode.save()
	print("Probe: gespeichert %s – %s" % [report["ok"], report["lines"]])
	var copy: String = mode.saver.path_resolver.call(meadow.scene_file_path)
	var lines := FileAccess.get_file_as_string(copy).split("\n")
	for i in lines.size() - 1:
		if lines[i].begins_with("[node name=\"") and (lines[i].contains("parent=\"Props\"") or lines[i].contains("\"Teleport\"")):
			print("Probe: Kopie – %s | %s" % [lines[i], lines[i + 1]])
	await _wait(0.6)
	_multi_select_log("Tour gespeichert", mode)
	await _shot(_multi_select_name("05_rueckgaengig_gespeichert"))
	print("Probe: echte Gebiets-Szenen unverändert %s" % (_build_zone_hashes() == hashes))
	mode.stop()
	mode.changes.clear()
	get_tree().quit()


# --- Gruppe drehen, skalieren, kopieren (#159) ---------------------------------------

func _group_transform_name(label: String) -> String:
	var size := get_tree().root.size
	return "bau159_%dx%d_%s" % [size.x, size.y, label]


## Bildschirmfoto-Tour (#159) auf der Wolfswiese: drei Zäune und ein Baum
## als Gruppe vor und nach zweimal R (um den Mittelpunkt), danach mit +
## vergrößert, mit Strg+D kopiert (nur die Kopien gewählt) und eine Gruppe am
## Gebietsrand, deren Drehung abgelehnt wird (Meldung). Speichern nur in eine
## Kopie unter user://bau_tour/.
func _run_group_transform_tour() -> void:
	var world := await _await_world()
	var mode: BuildMode = world.get_build_mode() if world != null and world.has_method(&"get_build_mode") else null
	var meadow: WorldZone = null
	for zone in get_tree().get_nodes_in_group(WorldZone.GROUP):
		if zone.name == "Wolfswiese":
			meadow = zone
	if mode == null or meadow == null:
		push_error("UiScreenshots: Bau-Modus oder Wolfswiese fehlen")
		get_tree().quit(1)
		return
	var players: Array = [world.get_local_player()]
	await _bar_alive(players, 2.0)
	(world.get_hud() as Hud).get_level_up_banner().visible = false
	_bar_mouse()
	Network.leave_session()
	await _wait(2.0)
	if not mode.start():
		print("Probe: Bau-Modus gesperrt – %s" % mode.get_blocked_reason())
		get_tree().quit(1)
		return
	var hashes := _build_zone_hashes()
	_build_redirect_saves(mode)
	mode.select_tool(&"auswahl")
	var at := func(x: float, z: float) -> Vector3:
		var p := meadow.global_transform * Vector3(x, 0, z)
		return Vector3(p.x, mode.ground_height(p.x, p.z), p.z)
	var zaun := "res://assets/welt/zaeune/zaun.tscn"
	var baum := "res://assets/welt/baeume/baum_klein.tscn"
	var placed: Array[Node3D] = []
	# x, z (lokal in der Wolfswiese), Drehung.
	for p: Vector3 in [Vector3(-47, 50, 0.0), Vector3(-42, 50, 0.0), Vector3(-37, 50, 0.0), Vector3(-42, 45, 0.6)]:
		var point: Vector3 = at.call(p.x, p.y)
		var node := mode.place_scene(zaun if placed.size() < 3 else baum, Vector2(point.x, point.z), p.z)
		if node != null:
			placed.append(node)
	mode.select_nodes(placed, placed[1])
	var center: Vector3 = at.call(-42, 50)
	_build_look(mode, center + Vector3(0, 1, 0), Vector3(0, 22, 18))
	await _wait(0.6)
	# 1. Gruppe vor dem Drehen.
	_multi_select_log("Tour Gruppe vor dem Drehen", mode)
	await _shot(_group_transform_name("01_vor_dem_drehen"))
	# 2. Zweimal R: 30° um den Mittelpunkt.
	mode.rotate_selected(1)
	mode.rotate_selected(1)
	await _wait(0.6)
	_multi_select_log("Tour Gruppe gedreht", mode)
	await _shot(_group_transform_name("02_gedreht"))
	# 3. Dreimal +: Abstände und Größe wachsen.
	for i in 3:
		mode.scale_selected(1)
	await _wait(0.6)
	_multi_select_log("Tour Gruppe skaliert", mode)
	await _shot(_group_transform_name("03_skaliert"))
	# 4. Strg+D: Kopie nach Kamera-rechts, nur die Kopien gewählt.
	mode.duplicate_selected()
	await _wait(0.6)
	_multi_select_log("Tour Gruppe kopiert", mode)
	await _shot(_group_transform_name("04_kopiert"))
	# 5. Zwei Zäune am Westrand untereinander: R würde einen hinausdrehen.
	var rect := meadow.get_rect()
	var edge: Array[Node3D] = []
	for z: float in [40.0, 48.0]:
		var world_z := (at.call(-42, z) as Vector3).z
		var node := mode.place_scene(zaun, Vector2(rect.position.x + 0.3, world_z), PI / 2.0)
		if node != null:
			edge.append(node)
	mode.select_nodes(edge)
	var edge_center := Vector3(rect.position.x + 0.3, 0, 0)
	edge_center.z = (edge[0].global_position.z + edge[edge.size() - 1].global_position.z) * 0.5
	edge_center.y = mode.ground_height(edge_center.x, edge_center.z)
	_build_look(mode, edge_center + Vector3(0, 1, 0), Vector3(14, 16, 12))
	print("Probe: Drehen am Rand – %s" % mode.rotate_selected(1))
	await _wait(0.6)
	_multi_select_log("Tour Drehen abgelehnt", mode)
	await _shot(_group_transform_name("05_drehen_abgelehnt"))
	var report := mode.save()
	print("Probe: gespeichert %s – %s" % [report["ok"], report["lines"]])
	print("Probe: echte Gebiets-Szenen unverändert %s" % (_build_zone_hashes() == hashes))
	mode.stop()
	mode.changes.clear()
	get_tree().quit()


# --- Asset-Manager (#162) ------------------------------------------------------------

func _asset_manager_name(label: String) -> String:
	var size := get_tree().root.size
	return "bau162_%dx%d_%s" % [size.x, size.y, label]


## Datei kopieren (Ordner wird angelegt); lines_without: Zeilen mit diesem
## Anfang auslassen (z. B. „uid=“ in einer .import-Kopie).
func _asset_manager_copy(from: String, to: String, lines_without := "") -> void:
	DirAccess.make_dir_recursive_absolute(to.get_base_dir())
	var f := FileAccess.open(to, FileAccess.WRITE)
	if lines_without == "":
		f.store_buffer(FileAccess.get_file_as_bytes(from))
	else:
		var kept := PackedStringArray()
		for line in FileAccess.get_file_as_string(from).split("\n"):
			if not line.begins_with(lines_without):
				kept.append(line)
		f.store_string("\n".join(kept))
	f.close()


## Stand im Log („Probe:“): Liste, Formular, Sperrgrund, Werkzeug, Infofeld.
func _asset_manager_log(label: String, mode: BuildMode, panel: BuildAssetPanel) -> void:
	var listed := PackedStringArray()
	for path in panel.get_listed_models():
		listed.append("%s%s" % [path.get_file(), " (nicht importiert)" if panel.get_model_button(path).disabled else ""])
	print("Probe: %s – Werkzeug %s, Liste [%s], Formular %s, %s, Sperrgrund „%s“, Anlegen %s, Infofeld „%s“" % [
			label, mode.get_active_tool().tool_id, ", ".join(listed), panel.get_form(), panel.get_file_text(),
			panel.get_error_text(), "frei" if not panel.get_create_button().disabled else "gesperrt",
			mode.get_toolbar().get_info().replace("\n", " | ")])


## Bildschirmfoto-Tour (#162) auf der Wolfswiese: Werkzeug „Assets“ mit zwei
## Modellen im Eingangsordner (eins importiert, eins „noch nicht
## importiert“), ausgefülltes Formular, gesperrtes Anlegen bei doppelter ID,
## nach „Anlegen“ das neue Asset im Katalog und zweimal in der Welt gesetzt.
## Eingangs- und Zielordner liegen unter user://bau_tour/ (Kopien der
## training_dummy.glb und der vorhandenen Assets); assets/welt/ und die
## Gebiets-Szenen bleiben unverändert, gespeichert wird nichts.
func _run_asset_manager_tour() -> void:
	var world := await _await_world()
	var mode: BuildMode = world.get_build_mode() if world != null and world.has_method(&"get_build_mode") else null
	var meadow: WorldZone = null
	for zone in get_tree().get_nodes_in_group(WorldZone.GROUP):
		if zone.name == "Wolfswiese":
			meadow = zone
	if mode == null or meadow == null:
		push_error("UiScreenshots: Bau-Modus oder Wolfswiese fehlen")
		get_tree().quit(1)
		return
	var players: Array = [world.get_local_player()]
	await _bar_alive(players, 2.0)
	(world.get_hud() as Hud).get_level_up_banner().visible = false
	_bar_mouse()
	Network.leave_session()
	await _wait(2.0)
	if not mode.start():
		print("Probe: Bau-Modus gesperrt – %s" % mode.get_blocked_reason())
		get_tree().quit(1)
		return
	var zone_hashes := _build_zone_hashes()
	var real_root := mode.catalog_data.root_dir
	var real_hashes := {}
	for scene in AssetWrapper.scenes_in(real_root):
		real_hashes[scene] = FileAccess.get_md5(scene)
	_build_redirect_saves(mode)
	# Umgeleitete Ordner: Kopie der vorhandenen Assets als Zielordner, zwei
	# Kopien der Übungspuppe als Eingangsordner (eine mit .import ohne uid,
	# eine ohne .import = noch nicht importiert).
	var root := BUILD_TOUR_DIR.path_join("welt")
	var inbox := BUILD_TOUR_DIR.path_join("modelle")
	for scene in AssetWrapper.scenes_in(real_root):
		_asset_manager_copy(scene, root.path_join(scene.trim_prefix(real_root + "/")))
	var dummy := "res://assets/models/training_dummy/training_dummy.glb"
	_asset_manager_copy(dummy, inbox.path_join("uebungspuppe.glb"))
	_asset_manager_copy(dummy + ".import", inbox.path_join("uebungspuppe.glb.import"), "uid=")
	_asset_manager_copy(dummy, inbox.path_join("holzkiste.glb"))
	var data := mode.catalog_data.duplicate() as AssetCatalogData
	data.root_dir = root
	data.inbox_dir = inbox
	mode.catalog_data = data
	mode.reload_catalog()
	var at := func(x: float, z: float) -> Vector3:
		var p := meadow.global_transform * Vector3(x, 0, z)
		return Vector3(p.x, mode.ground_height(p.x, p.z), p.z)
	var center: Vector3 = at.call(-36, 30)
	_build_look(mode, center + Vector3(0, 1, 0), Vector3(-6, 9, 13))
	mode.clear_selection()
	# 1. Werkzeug „Assets“: Liste, Modell gewählt, Formular ausgefüllt.
	mode.select_tool(&"assets")
	var tool := mode.get_active_tool() as BuildAssetTool
	var panel := tool.get_panel()
	var puppet := inbox.path_join("uebungspuppe.glb")
	panel.get_model_button(puppet).button_pressed = true
	panel.set_model_name("Übungspuppe")
	panel.set_category("Puppen")
	panel.set_collision(AssetWrapper.COLLISION_BOX)
	panel.set_ground_snap(true)
	await _wait(0.6)
	_asset_manager_log("Tour Formular", mode, panel)
	await _shot(_asset_manager_name("01_liste_formular"))
	# 2. Doppelte ID („Zaun“ gibt es schon): Anlegen gesperrt, Grund rot.
	panel.set_model_name("Zaun")
	await _wait(0.4)
	_asset_manager_log("Tour ID belegt", mode, panel)
	await _shot(_asset_manager_name("02_id_belegt"))
	# 3. Anlegen: Katalog neu, Werkzeug „Objekte“ mit dem neuen Asset.
	panel.set_model_name("Übungspuppe")
	panel.get_create_button().pressed.emit()
	var path := root.path_join("puppen/uebungspuppe.tscn")
	print("Probe: Wrapper-Szene %s angelegt %s" % [path, FileAccess.file_exists(path)])
	for line in FileAccess.get_file_as_string(path).split("\n"):
		if line != "":
			print("Probe: Wrapper – %s" % line)
	var place := mode.get_active_tool() as BuildPlaceTool
	var thumbs := mode.get_thumbnails()
	for i in 60:
		if thumbs.get_thumbnail(path) != null:
			break
		await _wait(0.25)
	if place != null:
		place.get_panel().select_category(&"puppen")
		place.update_mouse(mode.get_camera().unproject_position(at.call(-38, 30)))
	await _wait(0.6)
	if place != null:
		place.update_mouse(mode.get_camera().unproject_position(at.call(-38, 30)))
	await _wait(0.3)
	print("Probe: Katalog – Eintrag %s" % mode.get_catalog().find(path))
	_asset_manager_log("Tour angelegt", mode, panel)
	await _shot(_asset_manager_name("03_katalog_neues_asset"))
	# 4. Zweimal setzen (Klick in die Welt), das zweite ist ausgewählt.
	var placed: Array[Node3D] = []
	if place != null:
		var camera := mode.get_camera()
		for p: Vector2 in [Vector2(-38, 30), Vector2(-34, 31)]:
			var node := place.click(camera.unproject_position(at.call(p.x, p.y)))
			if node != null:
				placed.append(node)
		place.update_mouse(camera.unproject_position(at.call(-31, 34)))
	# Näher heran: die Übungspuppe ist etwa 1 m groß.
	var middle: Vector3 = at.call(-35, 31.5)
	_build_look(mode, middle + Vector3(0, 0.5, 0), Vector3(-1.5, 3, 6))
	if place != null:
		place.update_mouse(mode.get_camera().unproject_position(at.call(-32.5, 33)))
	await _wait(0.8)
	for node in placed:
		print("Probe: gesetzt %s (%s) bei %s, Kollision %s" % [node.name, node.scene_file_path,
				node.global_position, AssetCatalog.has_world_collision(node)])
	print("Probe: Verlauf %d „%s“" % [mode.history.undo_count(), mode.history.get_undo_name()])
	_asset_manager_log("Tour gesetzt", mode, panel)
	await _shot(_asset_manager_name("04_in_der_welt"))
	var after := {}
	for scene in AssetWrapper.scenes_in(real_root):
		after[scene] = FileAccess.get_md5(scene)
	print("Probe: assets/welt unverändert %s, echte Gebiets-Szenen unverändert %s" % [after == real_hashes,
			_build_zone_hashes() == zone_hashes])
	mode.stop()
	mode.changes.clear()
	get_tree().quit()


# --- Asset-Liste, „Wo benutzt?“, Löschen (#163) -------------------------------------

func _asset_usage_name(label: String) -> String:
	var size := get_tree().root.size
	return "bau163_%dx%d_%s" % [size.x, size.y, label]


## Stand im Log („Probe:“): Ansicht, Wahl, Wo benutzt, Sperrgrund, Infofeld.
func _asset_usage_log(label: String, mode: BuildMode, panel: BuildAssetPanel) -> void:
	print("Probe: %s – Ansicht %s, %d Assets, Wahl %s, Art „%s“, Wo benutzt „%s“ %s %s, Sperrgrund „%s“, Löschen %s, Infofeld „%s“" % [
			label, panel.get_view(), panel.get_listed_assets().size(), panel.get_chosen_asset(),
			panel.get_detail_kind_text(), panel.get_usage_text().replace("\n", " | "), panel.get_usage_sum_text(),
			panel.get_unsaved_usage_text(), panel.get_delete_error_text(),
			"frei" if not panel.get_delete_button().disabled else "gesperrt",
			mode.get_toolbar().get_info().replace("\n", " | ")])


## Bildschirmfoto-Tour (#163) auf der Wolfswiese: Wie die Tour zu #162 mit
## umgeleitetem Ziel- und Eingangsordner unter user://bau_tour/; zwei
## Wrapper („Übungspuppe“, „Holzkiste“) werden angelegt, Zaun (4× Wolfswiese,
## 3× Startdorf) und Übungspuppe (2× Wolfswiese) gesetzt und gespeichert –
## in Kopien der Gebiets-Szenen unter user://bau_tour/. Dann im Werkzeug
## „Assets“, Ansicht „Vorhandene“: Liste, „Wo benutzt?“ beim Zaun (mit einem
## ungespeicherten Exemplar), Löschen gesperrt bei der Übungspuppe, Rückfrage
## und Löschen der ungenutzten Holzkiste, danach die .glb wieder unter
## „Neues Asset“. assets/welt/ und die echten Gebiets-Szenen bleiben
## unverändert.
func _run_asset_usage_tour() -> void:
	var world := await _await_world()
	var mode: BuildMode = world.get_build_mode() if world != null and world.has_method(&"get_build_mode") else null
	var meadow: WorldZone = null
	var village: WorldZone = null
	for zone in get_tree().get_nodes_in_group(WorldZone.GROUP):
		if zone.name == "Wolfswiese":
			meadow = zone
		elif zone.name == "Startdorf":
			village = zone
	if mode == null or meadow == null or village == null:
		push_error("UiScreenshots: Bau-Modus, Wolfswiese oder Startdorf fehlen")
		get_tree().quit(1)
		return
	var players: Array = [world.get_local_player()]
	await _bar_alive(players, 2.0)
	(world.get_hud() as Hud).get_level_up_banner().visible = false
	_bar_mouse()
	Network.leave_session()
	await _wait(2.0)
	if not mode.start():
		print("Probe: Bau-Modus gesperrt – %s" % mode.get_blocked_reason())
		get_tree().quit(1)
		return
	var zone_hashes := _build_zone_hashes()
	var real_root := mode.catalog_data.root_dir
	var real_hashes := {}
	for scene in AssetWrapper.scenes_in(real_root):
		real_hashes[scene] = FileAccess.get_md5(scene)
	_build_redirect_saves(mode)
	mode.saver.backup_dir = BUILD_TOUR_DIR.path_join("sicherung")
	var root := BUILD_TOUR_DIR.path_join("welt")
	var inbox := BUILD_TOUR_DIR.path_join("modelle")
	for scene in AssetWrapper.scenes_in(real_root):
		_asset_manager_copy(scene, root.path_join(scene.trim_prefix(real_root + "/")))
	var dummy := "res://assets/models/training_dummy/training_dummy.glb"
	for file in ["uebungspuppe.glb", "holzkiste.glb"]:
		_asset_manager_copy(dummy, inbox.path_join(file))
		_asset_manager_copy(dummy + ".import", inbox.path_join(file + ".import"), "uid=")
	var data := mode.catalog_data.duplicate() as AssetCatalogData
	data.root_dir = root
	data.inbox_dir = inbox
	mode.catalog_data = data
	mode.reload_catalog()
	# Zwei Wrapper anlegen (wie im Formular).
	mode.select_tool(&"assets")
	var tool := mode.get_active_tool() as BuildAssetTool
	var panel := tool.get_panel()
	for form: Dictionary in [
			{"model": inbox.path_join("uebungspuppe.glb"), "name": "Übungspuppe", "category": "puppen",
				"category_name": "Puppen", "collision": AssetWrapper.COLLISION_BOX, "ground_snap": true},
			{"model": inbox.path_join("holzkiste.glb"), "name": "Holzkiste", "category": "puppen",
				"category_name": "", "collision": AssetWrapper.COLLISION_BOX, "ground_snap": true}]:
		var created := tool.create(form)
		print("Probe: angelegt %s – %s" % [created["path"], created["error"]])
	var zaun := root.path_join("zaeune/zaun.tscn")
	var puppe := root.path_join("puppen/uebungspuppe.tscn")
	var kiste := root.path_join("puppen/holzkiste.tscn")
	# Setzen und speichern (in Kopien der Gebiets-Szenen).
	var at := func(zone: WorldZone, x: float, z: float) -> Vector2:
		var p := zone.global_transform * Vector3(x, 0, z)
		return Vector2(p.x, p.z)
	for i in 4:
		mode.place_scene(zaun, at.call(meadow, -40 + i * 2.2, 34), 0.0)
	for i in 3:
		mode.place_scene(zaun, at.call(village, 20 + i * 2.2, 30), 0.0)
	for p: Vector2 in [Vector2(-37, 30), Vector2(-34, 31)]:
		mode.place_scene(puppe, at.call(meadow, p.x, p.y), 0.0)
	var report := mode.save()
	print("Probe: gespeichert %s – %s" % [report["ok"], " | ".join(report["lines"])])
	for zone_path in ["res://scenes/world/zones/wolfswiese.tscn", "res://scenes/world/zones/dorf.tscn"]:
		print("Probe: Kopie %s" % mode.saver.path_resolver.call(zone_path))
	# Steil von oben: Zäune und Puppen unterhalb der Werkzeugleiste.
	var center := meadow.global_transform * Vector3(-35, 0, 27)
	center.y = mode.ground_height(center.x, center.z)
	_build_look(mode, center + Vector3(0, 0.6, 0), Vector3(-2, 13, 11))
	mode.clear_selection()
	# 1. Werkzeug „Assets“, Ansicht „Vorhandene“: Liste ohne Wahl.
	mode.select_tool(&"objekte")
	mode.select_tool(&"assets")
	panel.set_view(BuildAssetPanel.VIEW_LIST)
	panel.choose_asset("")
	await _wait(0.6)
	_asset_usage_log("Tour Liste", mode, panel)
	await _shot(_asset_usage_name("01_liste"))
	# 2. Zaun: je Gebiet, dazu ein ungespeichertes Exemplar.
	mode.place_scene(zaun, at.call(meadow, -40 + 4 * 2.2, 34), 0.0)
	panel.choose_asset(zaun)
	await _wait(0.6)
	_asset_usage_log("Tour Zaun", mode, panel)
	await _shot(_asset_usage_name("02_wo_benutzt_zaun"))
	mode.undo()
	# 3. Übungspuppe: benutzt, Löschen gesperrt.
	panel.choose_asset(puppe)
	await _wait(0.6)
	_asset_usage_log("Tour benutzt", mode, panel)
	await _shot(_asset_usage_name("03_loeschen_gesperrt"))
	# 4. Holzkiste: ungenutzt, Rückfrage.
	panel.choose_asset(kiste)
	await _wait(0.3)
	_asset_usage_log("Tour ungenutzt", mode, panel)
	panel.get_delete_button().pressed.emit()
	await _wait(0.6)
	print("Probe: Rückfrage sichtbar %s" % tool.get_delete_dialog().visible)
	await _shot(_asset_usage_name("04_loeschen_rueckfrage"))
	# 5. Bestätigt: weg aus der Liste, Hinweis im Infofeld.
	(tool.get_delete_dialog().get_node(^"%ConfirmButton") as Button).pressed.emit()
	await _wait(0.6)
	print("Probe: Holzkiste gelöscht %s, Sicherungen %s" % [not FileAccess.file_exists(kiste),
			mode.saver.list_backups("holzkiste")])
	_asset_usage_log("Tour gelöscht", mode, panel)
	await _shot(_asset_usage_name("05_geloescht"))
	# 6. Die .glb ist wieder unter „Neues Asset“.
	panel.set_view(BuildAssetPanel.VIEW_NEW)
	await _wait(0.6)
	print("Probe: Neues Asset – Liste %s" % [panel.get_listed_models()])
	await _shot(_asset_usage_name("06_glb_wieder_da"))
	var after := {}
	for scene in AssetWrapper.scenes_in(real_root):
		after[scene] = FileAccess.get_md5(scene)
	print("Probe: assets/welt unverändert %s, echte Gebiets-Szenen unverändert %s" % [after == real_hashes,
			_build_zone_hashes() == zone_hashes])
	mode.stop()
	mode.changes.clear()
	get_tree().quit()


# --- Asset austauschen (#170) ---------------------------------------------------------

func _asset_replace_name(label: String) -> String:
	var size := get_tree().root.size
	return "bau170_%dx%d_%s" % [size.x, size.y, label]


## Stand im Log („Probe:“): Quelle, Ziel, Bereich, Vorschau, Gründe, Button,
## Infofeld.
func _asset_replace_log(label: String, mode: BuildMode, panel: BuildAssetPanel) -> void:
	print("Probe: %s – Quelle %s, Ziel %s, Bereich %s, Vorschau „%s“, Gründe „%s“, Austauschen %s, Wo benutzt „%s“ %s, Infofeld „%s“" % [
			label, panel.get_chosen_asset(), panel.get_replace_target(),
			"alle" if panel.is_replace_all() else panel.get_replace_zone(), panel.get_replace_preview_text(),
			panel.get_replace_error_text().replace("\n", " | "),
			"frei" if not panel.get_replace_button().disabled else "gesperrt",
			panel.get_usage_text().replace("\n", " | "), panel.get_unsaved_usage_text(),
			mode.get_toolbar().get_info().replace("\n", " | ")])


## Bildschirmfoto-Tour (#170) auf der Wolfswiese: wie die Tour zu #163 mit
## umgeleitetem Ziel- und Eingangsordner unter user://bau_tour/; der Wrapper
## „Übungspuppe“ wird angelegt, Zäune (4× Wolfswiese, 3× Startdorf) gesetzt
## und in Kopien der Gebiets-Szenen gespeichert. Dann im Werkzeug „Assets“
## beim Zaun: Vorschau für alle Gebiete und für ein Gebiet, Abbruch mit
## Fundstellen (zwei Zäune der Kopie bekommen kurz eine Gruppe bzw. eine
## Eigenschaft), Austauschen gegen die Übungspuppe und Rückgängig.
## assets/welt/ und die echten Gebiets-Szenen bleiben unverändert.
func _run_asset_replace_tour() -> void:
	var world := await _await_world()
	var mode: BuildMode = world.get_build_mode() if world != null and world.has_method(&"get_build_mode") else null
	var meadow: WorldZone = null
	var village: WorldZone = null
	for zone in get_tree().get_nodes_in_group(WorldZone.GROUP):
		if zone.name == "Wolfswiese":
			meadow = zone
		elif zone.name == "Startdorf":
			village = zone
	if mode == null or meadow == null or village == null:
		push_error("UiScreenshots: Bau-Modus, Wolfswiese oder Startdorf fehlen")
		get_tree().quit(1)
		return
	var players: Array = [world.get_local_player()]
	await _bar_alive(players, 2.0)
	(world.get_hud() as Hud).get_level_up_banner().visible = false
	_bar_mouse()
	Network.leave_session()
	await _wait(2.0)
	if not mode.start():
		print("Probe: Bau-Modus gesperrt – %s" % mode.get_blocked_reason())
		get_tree().quit(1)
		return
	var zone_hashes := _build_zone_hashes()
	var real_root := mode.catalog_data.root_dir
	var real_hashes := {}
	for scene in AssetWrapper.scenes_in(real_root):
		real_hashes[scene] = FileAccess.get_md5(scene)
	_build_redirect_saves(mode)
	mode.saver.backup_dir = BUILD_TOUR_DIR.path_join("sicherung")
	var root := BUILD_TOUR_DIR.path_join("welt")
	var inbox := BUILD_TOUR_DIR.path_join("modelle")
	for scene in AssetWrapper.scenes_in(real_root):
		_asset_manager_copy(scene, root.path_join(scene.trim_prefix(real_root + "/")))
	var dummy := "res://assets/models/training_dummy/training_dummy.glb"
	_asset_manager_copy(dummy, inbox.path_join("uebungspuppe.glb"))
	_asset_manager_copy(dummy + ".import", inbox.path_join("uebungspuppe.glb.import"), "uid=")
	var data := mode.catalog_data.duplicate() as AssetCatalogData
	data.root_dir = root
	data.inbox_dir = inbox
	mode.catalog_data = data
	mode.reload_catalog()
	mode.select_tool(&"assets")
	var tool := mode.get_active_tool() as BuildAssetTool
	var panel := tool.get_panel()
	var created := tool.create({"model": inbox.path_join("uebungspuppe.glb"), "name": "Übungspuppe", "category": "puppen",
			"category_name": "Puppen", "collision": AssetWrapper.COLLISION_BOX, "ground_snap": true})
	print("Probe: angelegt %s – %s" % [created["path"], created["error"]])
	var zaun := root.path_join("zaeune/zaun.tscn")
	var puppe := root.path_join("puppen/uebungspuppe.tscn")
	# Zäune setzen und speichern (in Kopien der Gebiets-Szenen).
	var at := func(zone: WorldZone, x: float, z: float) -> Vector2:
		var p := zone.global_transform * Vector3(x, 0, z)
		return Vector2(p.x, p.z)
	for i in 4:
		mode.place_scene(zaun, at.call(meadow, -40 + i * 2.2, 30 + i * 0.6), i * 0.25)
	for i in 3:
		mode.place_scene(zaun, at.call(village, 20 + i * 2.2, 30), 0.0)
	var report := mode.save()
	print("Probe: gespeichert %s – %s" % [report["ok"], " | ".join(report["lines"])])
	var meadow_copy := String(mode.saver.path_resolver.call(meadow.scene_file_path))
	print("Probe: Kopie %s" % meadow_copy)
	var center := meadow.global_transform * Vector3(-36.5, 0, 26.5)
	center.y = mode.ground_height(center.x, center.z)
	_build_look(mode, center + Vector3(0, 0.6, 0), Vector3(-2, 10, 9))
	mode.clear_selection()
	# 1. Zaun gewählt, Ziel Übungspuppe, alle Gebiete: Vorschau.
	mode.select_tool(&"objekte")
	mode.select_tool(&"assets")
	panel.set_view(BuildAssetPanel.VIEW_LIST)
	panel.choose_asset(zaun)
	panel.set_replace_all(true)
	panel.set_replace_target(puppe)
	await _wait(0.6)
	_asset_replace_log("Tour Vorschau", mode, panel)
	await _shot(_asset_replace_name("01_vorschau"))
	# 2. Ein Gebiet: Wolfswiese.
	panel.set_replace_zone(meadow.scene_file_path)
	await _wait(0.4)
	_asset_replace_log("Tour ein Gebiet", mode, panel)
	await _shot(_asset_replace_name("02_ein_gebiet"))
	panel.set_replace_all(true)
	# 3. Abbruch mit Gründen: in der Kopie bekommt ein Zaun eine Gruppe, ein
	# anderer eine Eigenschaft (nur kurz, danach zurück).
	var saved_text := FileAccess.get_file_as_string(meadow_copy)
	var lines := saved_text.split("\n")
	for i in lines.size():
		if lines[i].begins_with("[node name=\"Zaun2\" parent=\"Props\""):
			lines[i] = lines[i].replace("parent=\"Props\"", "parent=\"Props\" groups=[\"wache\"]")
		elif lines[i].begins_with("[node name=\"Zaun3\" parent=\"Props\""):
			lines[i] += "\nvisible = false"
	_asset_manager_copy_text(meadow_copy, "\n".join(lines))
	mode.rebuild_asset_usage()
	panel.set_replace_all(true)
	await _wait(0.6)
	_asset_replace_log("Tour Abbruch", mode, panel)
	await _shot(_asset_replace_name("03_abbruch_gruende"))
	var refused := tool.replace(zaun, puppe)
	print("Probe: Austauschen trotz Gründen – ok %s, ungespeichert %s" % [refused["ok"], mode.has_unsaved()])
	_asset_manager_copy_text(meadow_copy, saved_text)
	mode.rebuild_asset_usage()
	panel.update_detail()
	# 4. Austauschen: Zäune durch Übungspuppen ersetzt.
	panel.get_replace_button().pressed.emit()
	panel.set_replace_all(true)
	await _wait(1.0)
	_asset_replace_log("Tour getauscht", mode, panel)
	var names := PackedStringArray()
	for child in meadow.get_node(^"Props").get_children():
		if child.scene_file_path == puppe or child.scene_file_path == zaun:
			names.append("%s (%s, y %.2f)" % [child.name, child.scene_file_path.get_file(), (child as Node3D).position.y])
	print("Probe: Wolfswiese/Props – %s" % ", ".join(names))
	await _shot(_asset_replace_name("04_getauscht"))
	# 5. Rückgängig: wieder Zäune.
	mode.undo()
	panel.set_replace_all(true)
	await _wait(1.0)
	_asset_replace_log("Tour Rückgängig", mode, panel)
	await _shot(_asset_replace_name("05_rueckgaengig"))
	var after := {}
	for scene in AssetWrapper.scenes_in(real_root):
		after[scene] = FileAccess.get_md5(scene)
	print("Probe: assets/welt unverändert %s, echte Gebiets-Szenen unverändert %s" % [after == real_hashes,
			_build_zone_hashes() == zone_hashes])
	mode.stop()
	mode.changes.clear()
	get_tree().quit()


func _asset_manager_copy_text(to: String, text: String) -> void:
	var f := FileAccess.open(to, FileAccess.WRITE)
	f.store_string(text)
	f.close()


# --- Asset bearbeiten (#167) ----------------------------------------------------------

func _asset_edit_name(label: String) -> String:
	var size := get_tree().root.size
	return "bau167_%dx%d_%s" % [size.x, size.y, label]


## Stand im Log („Probe:“): Wahl, Felder, Sperrgrund, Button, Infofeld.
func _asset_edit_log(label: String, mode: BuildMode, panel: BuildAssetPanel) -> void:
	print("Probe: %s – Wahl %s, Formular %s, Name %s, Felder %s, Sperrgrund „%s“, Übernehmen %s, Infofeld „%s“" % [
			label, panel.get_chosen_asset(), panel.get_edit_form(),
			"frei" if panel.get_edit_name_edit().editable else "gesperrt",
			"gesperrt" if panel.get_edit_ground_check().disabled else "frei", panel.get_edit_error_text(),
			"frei" if not panel.get_edit_apply_button().disabled else "gesperrt",
			mode.get_toolbar().get_info().replace("\n", " | ")])


## Bildschirmfoto-Tour (#167) auf der Wolfswiese: wie die Tour zu #170 mit
## umgeleitetem Ziel- und Eingangsordner unter user://bau_tour/; der
## Testwrapper „Übungspuppe“ (aus training_dummy.glb, Kiste, Boden an) wird
## angelegt, zweimal gesetzt und in Kopien der Gebiets-Szenen gespeichert.
## Dann im Werkzeug „Assets“, Ansicht „Vorhandene“: Bereich „Bearbeiten“
## vorbelegt, doppelter Name gesperrt, Eingaben (keine Kollision, Name
## „Strohpuppe“, Boden aus), „Übernehmen“ (Infofeld, Katalog), ungespeichert
## gesetzt („Erst speichern“) und die Handszene Zaun (gesperrt).
## assets/welt/ und die echten Gebiets-Szenen bleiben unverändert.
func _run_asset_edit_tour() -> void:
	var world := await _await_world()
	var mode: BuildMode = world.get_build_mode() if world != null and world.has_method(&"get_build_mode") else null
	var meadow: WorldZone = null
	for zone in get_tree().get_nodes_in_group(WorldZone.GROUP):
		if zone.name == "Wolfswiese":
			meadow = zone
	if mode == null or meadow == null:
		push_error("UiScreenshots: Bau-Modus oder Wolfswiese fehlen")
		get_tree().quit(1)
		return
	var players: Array = [world.get_local_player()]
	await _bar_alive(players, 2.0)
	(world.get_hud() as Hud).get_level_up_banner().visible = false
	_bar_mouse()
	Network.leave_session()
	await _wait(2.0)
	if not mode.start():
		print("Probe: Bau-Modus gesperrt – %s" % mode.get_blocked_reason())
		get_tree().quit(1)
		return
	var zone_hashes := _build_zone_hashes()
	var real_root := mode.catalog_data.root_dir
	var real_hashes := {}
	for scene in AssetWrapper.scenes_in(real_root):
		real_hashes[scene] = FileAccess.get_md5(scene)
	_build_redirect_saves(mode)
	mode.saver.backup_dir = BUILD_TOUR_DIR.path_join("sicherung")
	var root := BUILD_TOUR_DIR.path_join("welt")
	var inbox := BUILD_TOUR_DIR.path_join("modelle")
	for scene in AssetWrapper.scenes_in(real_root):
		_asset_manager_copy(scene, root.path_join(scene.trim_prefix(real_root + "/")))
	var dummy := "res://assets/models/training_dummy/training_dummy.glb"
	_asset_manager_copy(dummy, inbox.path_join("uebungspuppe.glb"))
	_asset_manager_copy(dummy + ".import", inbox.path_join("uebungspuppe.glb.import"), "uid=")
	var data := mode.catalog_data.duplicate() as AssetCatalogData
	data.root_dir = root
	data.inbox_dir = inbox
	mode.catalog_data = data
	mode.reload_catalog()
	mode.select_tool(&"assets")
	var tool := mode.get_active_tool() as BuildAssetTool
	var panel := tool.get_panel()
	var created := tool.create({"model": inbox.path_join("uebungspuppe.glb"), "name": "Übungspuppe", "category": "puppen",
			"category_name": "Puppen", "collision": AssetWrapper.COLLISION_BOX, "ground_snap": true})
	print("Probe: angelegt %s – %s" % [created["path"], created["error"]])
	var zaun := root.path_join("zaeune/zaun.tscn")
	var puppe := root.path_join("puppen/uebungspuppe.tscn")
	var at := func(x: float, z: float) -> Vector2:
		var p := meadow.global_transform * Vector3(x, 0, z)
		return Vector2(p.x, p.z)
	for p: Vector2 in [Vector2(-37, 30), Vector2(-34, 31)]:
		mode.place_scene(puppe, at.call(p.x, p.y), 0.0)
	var report := mode.save()
	print("Probe: gespeichert %s – %s" % [report["ok"], " | ".join(report["lines"])])
	var center := meadow.global_transform * Vector3(-35.5, 0, 28)
	center.y = mode.ground_height(center.x, center.z)
	_build_look(mode, center + Vector3(0, 0.8, 0), Vector3(-2, 7, 8))
	mode.clear_selection()
	# 1. Übungspuppe gewählt: Bereich „Bearbeiten“ mit dem Stand der Datei.
	mode.select_tool(&"objekte")
	mode.select_tool(&"assets")
	panel.set_view(BuildAssetPanel.VIEW_LIST)
	panel.choose_asset(puppe)
	await _wait(0.3)
	panel._show_edit()
	await _wait(0.4)
	_asset_edit_log("Tour vorbelegt", mode, panel)
	await _shot(_asset_edit_name("01_vorbelegt"))
	# 2. Doppelter Name: gesperrt.
	panel.set_edit_name("Zaun")
	await _wait(0.4)
	_asset_edit_log("Tour Name doppelt", mode, panel)
	await _shot(_asset_edit_name("02_name_doppelt"))
	# 3. Eingaben: keine Kollision, neuer Name, Boden aus.
	panel.set_edit_name("Strohpuppe")
	panel.set_edit_collision(AssetWrapper.COLLISION_NONE)
	panel.set_edit_ground_snap(false)
	await _wait(0.4)
	_asset_edit_log("Tour geändert", mode, panel)
	await _shot(_asset_edit_name("03_geaendert"))
	# 4. Übernehmen: Infofeld, neuer Name in der Liste.
	panel.get_edit_apply_button().pressed.emit()
	await _wait(0.3)
	panel._show_edit()
	await _wait(0.5)
	_asset_edit_log("Tour übernommen", mode, panel)
	var info := AssetWrapper.read_wrapper(puppe)
	print("Probe: Datei – Name %s, Kollision %s, Boden %s, Versatz %.3f, Sicherungen %s, Katalog „%s“" % [
			info.get("name"), info.get("collision"), info.get("ground_snap"), float(info.get("model_offset", 0.0)),
			mode.saver.list_backups("uebungspuppe"), mode.get_catalog().find(puppe).get("name")])
	var placed := PackedStringArray()
	for child in meadow.get_node(^"Props").get_children():
		if child.scene_file_path == puppe:
			placed.append("%s (Kollision %s)" % [child.name, AssetCatalog.has_world_collision(child)])
	print("Probe: gesetzte Exemplare in der laufenden Welt – %s" % ", ".join(placed))
	await _shot(_asset_edit_name("04_uebernommen"))
	# 5. Ungespeichert gesetzt: „Erst speichern“; das neue Exemplar hat die
	# neue Form.
	var fresh := mode.place_scene(puppe, at.call(-31, 30), 0.0)
	print("Probe: neues Exemplar %s – Kollision %s" % [fresh.name if fresh != null else "–",
			AssetCatalog.has_world_collision(fresh) if fresh != null else false])
	mode.select_tool(&"assets")
	panel.choose_asset(puppe)
	panel.set_edit_ground_snap(true)
	await _wait(0.6)
	_asset_edit_log("Tour ungespeichert", mode, panel)
	await _shot(_asset_edit_name("05_erst_speichern"))
	mode.undo()
	# 6. Handszene Zaun: Felder gesperrt.
	panel.choose_asset(zaun)
	await _wait(0.3)
	panel._show_edit()
	await _wait(0.4)
	_asset_edit_log("Tour Handszene", mode, panel)
	await _shot(_asset_edit_name("06_handszene"))
	var after := {}
	for scene in AssetWrapper.scenes_in(real_root):
		after[scene] = FileAccess.get_md5(scene)
	print("Probe: assets/welt unverändert %s, echte Gebiets-Szenen unverändert %s" % [after == real_hashes,
			_build_zone_hashes() == zone_hashes])
	mode.stop()
	mode.changes.clear()
	get_tree().quit()


# --- Kollision „Genau“ (#168) --------------------------------------------------------

func _asset_hull_name(label: String) -> String:
	var size := get_tree().root.size
	return "bau168_%dx%d_%s" % [size.x, size.y, label]


## Senkrechter Strahl von oben an (x, z) des Exemplars node (lokal): trifft
## er dessen Kollision? Gibt „Treffer“/„frei“ zurück.
func _asset_hull_ray(node: Node3D, local: Vector3) -> String:
	var body := node.get_node_or_null(^"Kollision") as CollisionObject3D
	if body == null:
		return "ohne Körper"
	var top := node.global_transform * Vector3(local.x, 5, local.z)
	var bottom := node.global_transform * Vector3(local.x, 0.02, local.z)
	var query := PhysicsRayQueryParameters3D.create(top, bottom)
	var hit := node.get_world_3d().direct_space_state.intersect_ray(query)
	return "Treffer" if not hit.is_empty() and hit.get("collider") == body else "frei"


## Bildschirmfoto-Tour (#168) auf der Wolfswiese mit umgeleitetem Ziel- und
## Eingangsordner unter user://bau_tour/ wie die Tour zu #162: Formular mit
## „Genau“ und „Hülle: n Punkte“, „Anlegen“, zwei Exemplare gesetzt (mit
## sichtbaren Kollisionsformen) und eine Strahl-Probe (Mitte trifft, Ecke
## der Hüllbox ist frei: die Form folgt dem Modell statt einer Kiste), dann
## „Vorhandene“ mit „Genau“ vorbelegt und der Wechsel zu „Kiste“.
## assets/welt/ und die echten Gebiets-Szenen bleiben unverändert.
func _run_asset_hull_tour() -> void:
	var world := await _await_world()
	var mode: BuildMode = world.get_build_mode() if world != null and world.has_method(&"get_build_mode") else null
	var meadow: WorldZone = null
	for zone in get_tree().get_nodes_in_group(WorldZone.GROUP):
		if zone.name == "Wolfswiese":
			meadow = zone
	if mode == null or meadow == null:
		push_error("UiScreenshots: Bau-Modus oder Wolfswiese fehlen")
		get_tree().quit(1)
		return
	var players: Array = [world.get_local_player()]
	await _bar_alive(players, 2.0)
	(world.get_hud() as Hud).get_level_up_banner().visible = false
	_bar_mouse()
	Network.leave_session()
	await _wait(2.0)
	if not mode.start():
		print("Probe: Bau-Modus gesperrt – %s" % mode.get_blocked_reason())
		get_tree().quit(1)
		return
	var zone_hashes := _build_zone_hashes()
	var real_root := mode.catalog_data.root_dir
	var real_hashes := {}
	for scene in AssetWrapper.scenes_in(real_root):
		real_hashes[scene] = FileAccess.get_md5(scene)
	_build_redirect_saves(mode)
	mode.saver.backup_dir = BUILD_TOUR_DIR.path_join("sicherung")
	var root := BUILD_TOUR_DIR.path_join("welt")
	var inbox := BUILD_TOUR_DIR.path_join("modelle")
	for scene in AssetWrapper.scenes_in(real_root):
		_asset_manager_copy(scene, root.path_join(scene.trim_prefix(real_root + "/")))
	var dummy := "res://assets/models/training_dummy/training_dummy.glb"
	_asset_manager_copy(dummy, inbox.path_join("uebungspuppe.glb"))
	_asset_manager_copy(dummy + ".import", inbox.path_join("uebungspuppe.glb.import"), "uid=")
	var data := mode.catalog_data.duplicate() as AssetCatalogData
	data.root_dir = root
	data.inbox_dir = inbox
	mode.catalog_data = data
	mode.reload_catalog()
	var at := func(x: float, z: float) -> Vector3:
		var p := meadow.global_transform * Vector3(x, 0, z)
		return Vector3(p.x, mode.ground_height(p.x, p.z), p.z)
	_build_look(mode, at.call(-36, 30) + Vector3(0, 1, 0), Vector3(-6, 9, 13))
	mode.clear_selection()
	# 1. Formular: „Genau“ gewählt, Hinweis „Hülle: n Punkte“.
	mode.select_tool(&"assets")
	var tool := mode.get_active_tool() as BuildAssetTool
	var panel := tool.get_panel()
	var puppet_glb := inbox.path_join("uebungspuppe.glb")
	panel.get_model_button(puppet_glb).button_pressed = true
	panel.set_model_name("Übungspuppe")
	panel.set_category("Puppen")
	panel.set_collision(AssetWrapper.COLLISION_HULL)
	panel.set_ground_snap(true)
	await _wait(0.6)
	_asset_manager_log("Tour Genau", mode, panel)
	print("Probe: Hinweis „%s“, Hüllberechnungen %d" % [panel.get_hull_text(), panel.hull_computations])
	await _shot(_asset_hull_name("01_formular_genau"))
	# 2. Anlegen und zweimal setzen; Kollisionsformen sichtbar.
	get_tree().debug_collisions_hint = true
	panel.get_create_button().pressed.emit()
	var path := root.path_join("puppen/uebungspuppe.tscn")
	for line in FileAccess.get_file_as_string(path).split("\n"):
		if line != "":
			print("Probe: Wrapper – %s" % (line if line.length() < 160 else line.left(160) + " …"))
	var placed: Array[Node3D] = []
	for p: Vector2 in [Vector2(-37, 30), Vector2(-34, 31)]:
		var node := mode.place_scene(path, Vector2(at.call(p.x, p.y).x, at.call(p.x, p.y).z), 0.0)
		if node != null:
			placed.append(node)
	_build_look(mode, at.call(-35.5, 30.5) + Vector3(0, 0.5, 0), Vector3(-1.5, 2.5, 5))
	mode.clear_selection()
	await _wait(1.0)
	for node in placed:
		var box := AssetWrapper.local_mesh_aabb(node)
		var corner := box.end - Vector3(0.01, 0, 0.01)
		print("Probe: gesetzt %s, Kollision %s, Strahl Mitte %s, Strahl Ecke der Hüllbox %s" % [node.name,
				AssetCatalog.has_world_collision(node), _asset_hull_ray(node, box.get_center()),
				_asset_hull_ray(node, corner)])
	await _shot(_asset_hull_name("02_in_der_welt"))
	get_tree().debug_collisions_hint = false
	mode.undo()
	mode.undo()
	# 3. Vorhandene: „Genau“ vorbelegt mit der Punktzahl aus der Datei.
	mode.select_tool(&"assets")
	panel.set_view(BuildAssetPanel.VIEW_LIST)
	panel.choose_asset(path)
	await _wait(0.3)
	panel._show_edit()
	await _wait(0.4)
	_asset_edit_log("Tour Genau vorbelegt", mode, panel)
	print("Probe: Hinweis Bearbeiten „%s“" % panel.get_edit_hull_text())
	await _shot(_asset_hull_name("03_bearbeiten_genau"))
	# 4. Name geändert und übernommen: Punkte bleiben.
	var points_before := (AssetWrapper.read_wrapper(path)["points"] as PackedVector3Array).size()
	panel.set_edit_name("Strohpuppe")
	panel.get_edit_apply_button().pressed.emit()
	await _wait(0.3)
	panel._show_edit()
	await _wait(0.4)
	print("Probe: Punkte vorher %d, nachher %d" % [points_before,
			(AssetWrapper.read_wrapper(path)["points"] as PackedVector3Array).size()])
	_asset_edit_log("Tour Name übernommen", mode, panel)
	await _shot(_asset_hull_name("04_name_uebernommen"))
	# 5. Wechsel zu „Kiste“ gewählt (noch nicht übernommen).
	panel.set_edit_collision(AssetWrapper.COLLISION_BOX)
	await _wait(0.4)
	_asset_edit_log("Tour Kiste gewählt", mode, panel)
	await _shot(_asset_hull_name("05_wechsel_kiste"))
	var after := {}
	for scene in AssetWrapper.scenes_in(real_root):
		after[scene] = FileAccess.get_md5(scene)
	print("Probe: assets/welt unverändert %s, echte Gebiets-Szenen unverändert %s" % [after == real_hashes,
			_build_zone_hashes() == zone_hashes])
	mode.stop()
	mode.changes.clear()
	get_tree().quit()


# --- Kategorie wechseln (#169) --------------------------------------------------------

func _asset_category_name(label: String) -> String:
	var size := get_tree().root.size
	return "bau169_%dx%d_%s" % [size.x, size.y, label]


## Stand im Log („Probe:“): Wahl, Ziel, Vorschau, Sperrgrund, Button, Infofeld.
func _asset_category_log(label: String, mode: BuildMode, panel: BuildAssetPanel) -> void:
	print("Probe: %s – Wahl %s, Ziel „%s“/„%s“, Vorschau „%s“, Sperrgrund „%s“, Verschieben %s, Auswahl %s, Infofeld „%s“" % [
			label, panel.get_chosen_asset(), panel.get_move_category(), panel.get_move_category_name(),
			panel.get_move_preview_text().replace("\n", " | "), panel.get_move_error_text(),
			"frei" if not panel.get_move_button().disabled else "gesperrt",
			"gesperrt" if panel.get_move_option().disabled else "frei",
			mode.get_toolbar().get_info().replace("\n", " | ")])


## Bildschirmfoto-Tour (#169) auf der Wolfswiese mit umgeleitetem Ziel- und
## Eingangsordner unter user://bau_tour/ wie die Tour zu #167: Testwrapper
## „Übungspuppe“ (trägt den Kategorienamen „Puppen“) und „Strohpuppe“ aus
## Kopien der training_dummy.glb, die Übungspuppe zweimal auf der Wolfswiese
## und einmal im Startdorf gesetzt und in Kopien der Gebiets-Szenen
## gespeichert. Dann im Werkzeug „Assets“, Ansicht „Vorhandene“: Bereich
## „Kategorie“ vorbelegt, Vorschau für eine neue Kategorie „Figuren“ und die
## bestehende „Zäune“, Handszene Zaun gesperrt, „Verschieben“ nach
## „Figuren“ (Infofeld, Verlauf geleert, Exemplare zeigen auf den neuen
## Pfad), Kopie mit Strg+D und „Erst speichern“, zuletzt gespeichert.
## assets/welt/ und die echten Gebiets-Szenen bleiben unverändert.
func _run_asset_category_tour() -> void:
	var world := await _await_world()
	var mode: BuildMode = world.get_build_mode() if world != null and world.has_method(&"get_build_mode") else null
	var meadow: WorldZone = null
	var village: WorldZone = null
	for zone in get_tree().get_nodes_in_group(WorldZone.GROUP):
		if zone.name == "Wolfswiese":
			meadow = zone
		elif zone.name == "Startdorf":
			village = zone
	if mode == null or meadow == null or village == null:
		push_error("UiScreenshots: Bau-Modus, Wolfswiese oder Startdorf fehlen")
		get_tree().quit(1)
		return
	var players: Array = [world.get_local_player()]
	await _bar_alive(players, 2.0)
	(world.get_hud() as Hud).get_level_up_banner().visible = false
	_bar_mouse()
	Network.leave_session()
	await _wait(2.0)
	if not mode.start():
		print("Probe: Bau-Modus gesperrt – %s" % mode.get_blocked_reason())
		get_tree().quit(1)
		return
	var zone_hashes := _build_zone_hashes()
	var real_root := mode.catalog_data.root_dir
	var real_hashes := {}
	for scene in AssetWrapper.scenes_in(real_root):
		real_hashes[scene] = FileAccess.get_md5(scene)
	_build_redirect_saves(mode)
	mode.saver.backup_dir = BUILD_TOUR_DIR.path_join("sicherung")
	var root := BUILD_TOUR_DIR.path_join("welt")
	var inbox := BUILD_TOUR_DIR.path_join("modelle")
	for scene in AssetWrapper.scenes_in(real_root):
		_asset_manager_copy(scene, root.path_join(scene.trim_prefix(real_root + "/")))
	var dummy := "res://assets/models/training_dummy/training_dummy.glb"
	for file: String in ["uebungspuppe", "strohpuppe"]:
		_asset_manager_copy(dummy, inbox.path_join(file + ".glb"))
		_asset_manager_copy(dummy + ".import", inbox.path_join(file + ".glb.import"), "uid=")
	var data := mode.catalog_data.duplicate() as AssetCatalogData
	data.root_dir = root
	data.inbox_dir = inbox
	mode.catalog_data = data
	mode.reload_catalog()
	mode.select_tool(&"assets")
	var tool := mode.get_active_tool() as BuildAssetTool
	var panel := tool.get_panel()
	for entry: Array in [["uebungspuppe", "Übungspuppe", "Puppen"], ["strohpuppe", "Strohpuppe", ""]]:
		var created := tool.create({"model": inbox.path_join(String(entry[0]) + ".glb"), "name": entry[1],
				"category": "puppen", "category_name": entry[2], "collision": AssetWrapper.COLLISION_BOX,
				"ground_snap": true})
		print("Probe: angelegt %s – %s" % [created["path"], created["error"]])
	var zaun := root.path_join("zaeune/zaun.tscn")
	var puppe := root.path_join("puppen/uebungspuppe.tscn")
	var stroh := root.path_join("puppen/strohpuppe.tscn")
	var at := func(zone: WorldZone, x: float, z: float) -> Vector2:
		var p := zone.global_transform * Vector3(x, 0, z)
		return Vector2(p.x, p.z)
	for p: Vector2 in [Vector2(-37, 30), Vector2(-34, 31)]:
		mode.place_scene(puppe, at.call(meadow, p.x, p.y), 0.0)
	mode.place_scene(puppe, at.call(village, 20, 30), 0.0)
	mode.place_scene(stroh, at.call(meadow, -31, 30), 0.0)
	var report := mode.save()
	print("Probe: gespeichert %s – %s" % [report["ok"], " | ".join(report["lines"])])
	var center := meadow.global_transform * Vector3(-34, 0, 29)
	center.y = mode.ground_height(center.x, center.z)
	_build_look(mode, center + Vector3(0, 0.8, 0), Vector3(-2, 7, 9))
	mode.clear_selection()
	# 1. Übungspuppe gewählt: Bereich „Kategorie“ mit „Puppen“ vorbelegt.
	mode.select_tool(&"objekte")
	mode.select_tool(&"assets")
	panel.set_view(BuildAssetPanel.VIEW_LIST)
	panel.choose_asset(puppe)
	await _wait(0.3)
	panel._show_category()
	await _wait(0.4)
	_asset_category_log("Tour vorbelegt", mode, panel)
	await _shot(_asset_category_name("01_vorbelegt"))
	# 2. Neue Kategorie „Figuren“: Vorschau samt Kategoriename für die Strohpuppe.
	panel.set_move_category_name("Figuren")
	await _wait(0.4)
	_asset_category_log("Tour neue Kategorie", mode, panel)
	await _shot(_asset_category_name("02_vorschau_neu"))
	# 3. Bestehende Kategorie „Zäune“.
	panel.set_move_category("zaeune")
	await _wait(0.4)
	_asset_category_log("Tour bestehende Kategorie", mode, panel)
	await _shot(_asset_category_name("03_vorschau_bestehend"))
	# 4. Handszene Zaun: gesperrt.
	panel.choose_asset(zaun)
	await _wait(0.3)
	panel._show_category()
	await _wait(0.4)
	_asset_category_log("Tour Handszene", mode, panel)
	await _shot(_asset_category_name("04_handszene"))
	# 5. Übungspuppe nach „Figuren“ verschieben.
	panel.choose_asset(puppe)
	panel.set_move_category_name("Figuren")
	print("Probe: Verlauf vorher – Rückgängig %s" % mode.history.can_undo())
	panel.get_move_button().pressed.emit()
	await _wait(0.3)
	var target := root.path_join("figuren/uebungspuppe.tscn")
	panel._show_category()
	await _wait(0.5)
	_asset_category_log("Tour verschoben", mode, panel)
	print("Probe: Datei alt %s, neu %s, Ordner puppen %s, Kategoriename Strohpuppe „%s“, Verlauf Rückgängig %s" % [
			FileAccess.file_exists(puppe), FileAccess.file_exists(target),
			DirAccess.dir_exists_absolute(root.path_join("puppen")),
			AssetCatalog.scene_root_meta(stroh, AssetWrapper.META_CATEGORY_NAME), mode.history.can_undo()])
	var placed := PackedStringArray()
	for zone: WorldZone in [meadow, village]:
		for child in zone.get_node(^"Props").get_children():
			if child.scene_file_path == target or child.scene_file_path == puppe:
				placed.append("%s/%s → %s" % [zone.name, child.name, BuildSaver.display_path(child.scene_file_path)])
		var copy_file := String(mode.saver.path_resolver.call(zone.scene_file_path))
		var text := FileAccess.get_file_as_string(copy_file)
		print("Probe: Kopie %s – alter Pfad %s, neuer Pfad %s" % [zone.name, text.contains(puppe), text.contains(target)])
	print("Probe: Exemplare – %s" % ", ".join(placed))
	await _shot(_asset_category_name("05_verschoben"))
	# 6. Strg+D auf ein Exemplar: die Kopie ist eine Instanz des neuen Pfads;
	# danach ist „Verschieben“ bis zum Speichern gesperrt.
	var first: Node3D = null
	for child in meadow.get_node(^"Props").get_children():
		if child.scene_file_path == target:
			first = child
			break
	mode.select_tool(&"auswahl")
	mode.select_node(first)
	var copied := mode.duplicate_selected()
	print("Probe: Kopie %s – %s" % [copied.name if copied != null else "–",
			BuildSaver.display_path(copied.scene_file_path) if copied != null else "–"])
	mode.select_tool(&"assets")
	panel.choose_asset(target)
	panel.set_move_category("zaeune")
	await _wait(0.3)
	panel._show_category()
	await _wait(0.4)
	_asset_category_log("Tour ungespeichert", mode, panel)
	await _shot(_asset_category_name("06_erst_speichern"))
	report = mode.save()
	var meadow_text := FileAccess.get_file_as_string(String(mode.saver.path_resolver.call(meadow.scene_file_path)))
	print("Probe: gespeichert %s, Wolfswiese-Kopie alter Pfad %s, neuer Pfad %d×" % [report["ok"],
			meadow_text.contains(puppe), meadow_text.count(target)])
	var after := {}
	for scene in AssetWrapper.scenes_in(real_root):
		after[scene] = FileAccess.get_md5(scene)
	print("Probe: assets/welt unverändert %s, echte Gebiets-Szenen unverändert %s" % [after == real_hashes,
			_build_zone_hashes() == zone_hashes])
	mode.stop()
	mode.changes.clear()
	get_tree().quit()


# --- NPCs setzen (#164) ---------------------------------------------------------------

func _npc_place_name(label: String) -> String:
	var size := get_tree().root.size
	return "bau164_%dx%d_%s" % [size.x, size.y, label]


## Stand im Log („Probe:“): NPC-Punkte unter Npcs mit Beschriftung,
## Auswahl, Verlauf, Infofeld.
func _npc_place_log(label: String, mode: BuildMode, village: WorldZone) -> void:
	var points := PackedStringArray()
	for child in village.get_node(^"Npcs").get_children():
		if child is NpcSpawnPoint:
			points.append("%s=%s" % [child.name, mode.get_overlay().get_marker_text(child as Node3D)])
	var node := mode.get_selected()
	print("Probe: %s – Punkte [%s], Auswahl %s, Verlauf %d, Vorschau %s „%s“, Infofeld „%s“" % [label,
			", ".join(points), BuildSelection.node_path_of(node) if node != null else "–", mode.history.undo_count(),
			mode.get_overlay().is_npc_preview_visible(), mode.get_overlay().get_npc_preview_text(),
			mode.get_toolbar().get_info().replace("\n", " | ")])


## Bildschirmfoto-Tour (#164) im Startdorf: Werkzeug „NPCs“ mit Panel und
## Markierung unter dem Mauszeiger, Marta Kesselbach zweimal gesetzt (mit
## Namensbeschriftung), eine davon mit Strg+D kopiert, den Schmied
## gelöscht, die graue Vorschau außerhalb aller Gebiete und das Ergebnis
## des Speicherns. Geschrieben wird nur eine Kopie unter user://bau_tour/,
## die danach wieder gelöscht wird; Gebiets-Szenen und NPC-Tabellen bleiben
## unverändert (Prüfsummen im Log).
func _run_npc_place_tour() -> void:
	var world := await _await_world()
	var mode: BuildMode = world.get_build_mode() if world != null and world.has_method(&"get_build_mode") else null
	var village: WorldZone = null
	for zone in get_tree().get_nodes_in_group(WorldZone.GROUP):
		if zone.name == "Startdorf":
			village = zone
	if mode == null or village == null:
		push_error("UiScreenshots: Bau-Modus oder Startdorf fehlen")
		get_tree().quit(1)
		return
	var players: Array = [world.get_local_player()]
	await _bar_alive(players, 2.0)
	(world.get_hud() as Hud).get_level_up_banner().visible = false
	_bar_mouse()
	Network.leave_session()
	await _wait(2.0)
	if not mode.start():
		print("Probe: Bau-Modus gesperrt – %s" % mode.get_blocked_reason())
		get_tree().quit(1)
		return
	var hashes := _build_zone_hashes()
	var table_hashes := {}
	for table: String in ["npcs", "npc_rollen", "npc_gespraeche"]:
		var path := "res://data/tables/%s.csv" % table
		table_hashes[path] = FileAccess.get_md5(path)
	_build_redirect_saves(mode)
	var at := func(x: float, z: float) -> Vector3:
		var p := village.global_transform * Vector3(x, 0, z)
		return Vector3(p.x, mode.ground_height(p.x, p.z), p.z)
	var center: Vector3 = at.call(14, -10)
	_build_look(mode, center + Vector3(0, 1, 0), Vector3(0, 20, 22))
	var camera := mode.get_camera()
	await _wait(0.6)
	mode.select_tool(&"npcs")
	var tool := mode.get_active_tool() as BuildNpcTool
	tool.get_panel().get_npc_field().choose("haendlerin")
	# 1. Werkzeug mit Panel und Markierung unter dem Mauszeiger.
	tool.update_mouse(camera.unproject_position(at.call(8, -8)))
	await _wait(0.4)
	_npc_place_log("Tour Werkzeug", mode, village)
	await _shot(_npc_place_name("01_werkzeug_vorschau"))
	# 2. Marta Kesselbach zweimal setzen.
	var first := tool.click(camera.unproject_position(at.call(8, -8)))
	var second := tool.click(camera.unproject_position(at.call(22, -6)))
	tool.update_mouse(camera.unproject_position(at.call(4, -2)))
	await _wait(0.4)
	print("Probe: gesetzt %s, %s" % [first.name if first != null else "–", second.name if second != null else "–"])
	_npc_place_log("Tour zweimal gesetzt", mode, village)
	await _shot(_npc_place_name("02_zweimal_gesetzt"))
	# 3. Die zweite mit Strg+D kopieren (gleiche npc_id), Setzen aus.
	tool.handle_cancel()
	mode.select_node(second)
	var copy := mode.duplicate_selected()
	await _wait(0.4)
	print("Probe: Kopie %s mit npc_id %s" % [copy.name if copy != null else "–",
			(copy as NpcSpawnPoint).npc_id if copy != null else &""])
	_npc_place_log("Tour kopiert", mode, village)
	await _shot(_npc_place_name("03_kopiert"))
	# 4. Schmied auswählen und löschen.
	var smith := village.get_node_or_null(^"Npcs/Schmied") as Node3D
	mode.select_node(smith)
	await _wait(0.3)
	_npc_place_log("Tour Schmied gewählt", mode, village)
	await _shot(_npc_place_name("04_schmied_gewaehlt"))
	mode.delete_selected()
	await _wait(0.4)
	_npc_place_log("Tour Schmied gelöscht", mode, village)
	await _shot(_npc_place_name("05_schmied_geloescht"))
	# 5. Außerhalb aller Gebiete: graue Markierung, nichts gesetzt.
	tool.choose("haendlerin")
	# Erste Stelle knapp außerhalb des Dorfs, die in keinem Gebiet liegt.
	var outside_center: Vector3 = at.call(0, 160)
	var found := false
	for distance: float in [95.0, 105.0, 120.0, 140.0]:
		for angle_deg in range(0, 360, 45):
			var local := Vector2(distance, 0).rotated(deg_to_rad(angle_deg))
			var candidate: Vector3 = at.call(local.x, local.y)
			if not found and mode.zone_at(Vector2(candidate.x, candidate.z)) == null:
				outside_center = candidate
				found = true
	_build_look(mode, outside_center, Vector3(0, 18, 20))
	await _wait(0.3)
	tool.update_mouse(camera.unproject_position(outside_center))
	var none := tool.click(camera.unproject_position(outside_center))
	await _wait(0.4)
	print("Probe: außerhalb gesetzt %s, Zielgebiet %s" % [none != null, tool.get_target_zone()])
	_npc_place_log("Tour außerhalb", mode, village)
	await _shot(_npc_place_name("06_ausserhalb"))
	# 6. Speichern (nur in die Kopie) und Ergebnis im Infofeld.
	_build_look(mode, center + Vector3(0, 1, 0), Vector3(0, 20, 22))
	tool.handle_cancel()
	var report := mode.save()
	print("Probe: gespeichert %s – %s" % [report["ok"], report["lines"]])
	var copy_path := String(mode.saver.path_resolver.call(village.scene_file_path))
	var lines := FileAccess.get_file_as_string(copy_path).split("\n")
	for i in lines.size():
		if lines[i].contains("parent=\"Npcs\"") or lines[i].begins_with("npc_id = "):
			print("Probe: Kopie – %s" % lines[i])
	await _wait(0.6)
	_npc_place_log("Tour gespeichert", mode, village)
	await _shot(_npc_place_name("07_gespeichert"))
	var tables_same := true
	for path: String in table_hashes:
		tables_same = tables_same and FileAccess.get_md5(path) == table_hashes[path]
	print("Probe: echte Gebiets-Szenen unverändert %s, NPC-Tabellen unverändert %s" % [
			_build_zone_hashes() == hashes, tables_same])
	mode.stop()
	mode.changes.clear()
	_build_remove_dir(BUILD_TOUR_DIR)
	print("Probe: user://bau_tour aufgeräumt %s" % (not DirAccess.dir_exists_absolute(BUILD_TOUR_DIR)))
	get_tree().quit()


# --- Tour „NPC-Eintrag anlegen und bearbeiten“ (#176) -------------------------------------

func _npc_edit_name(label: String) -> String:
	var size := get_tree().root.size
	return "bau176_%dx%d_%s" % [size.x, size.y, label]


## Stand fürs Log: Punkte mit Beschriftung, gewählter NPC, Felder, Fehler,
## Verlauf und Infofeld.
func _npc_edit_log(label: String, mode: BuildMode, village: WorldZone, tool: BuildNpcTool) -> void:
	var points := PackedStringArray()
	for child in village.get_node(^"Npcs").get_children():
		if child is NpcSpawnPoint:
			points.append("%s=%s" % [child.name, mode.get_overlay().get_marker_text(child as Node3D)])
	var panel := tool.get_panel()
	var fields := PackedStringArray()
	for column in panel.get_field_names():
		var field := panel.get_field(column)
		fields.append("%s=„%s“%s" % [column, field.get_text(),
				" (Fehler: %s)" % field.get_error_text() if field.is_marked_invalid() else ""])
	print("Probe: %s – NPC %s, Liste [%s], Felder [%s], Punkte [%s], Verlauf %d, Speichern aktiv %s, Infofeld „%s“" % [
			label, tool.get_npc(), ", ".join(panel.get_npc_field().get_ids()), ", ".join(fields), ", ".join(points),
			mode.history.undo_count(), not mode.get_save_button().disabled,
			mode.get_toolbar().get_info().replace("\n", " | ")])


## Bildschirmfoto-Tour (#176) im Startdorf: „Neu …“ mit Namensfeld, neuer
## NPC „Test Zoë“ ohne Begrüßung (Feld rot, Setzen abgelehnt), Begrüßung
## eingetragen, zweimal gesetzt, in „Test Zoe“ umbenannt (Beschriftungen
## aller Punkte), „|“ in einer Begrüßung abgelehnt, gespeichert und danach
## im Spiel angesprochen (NPCs aus dem gespeicherten Stand, Dialog ohne
## Rolle mit Begrüßung). Geschrieben wird nur in Kopien unter
## user://bau_tour/ (Gebiets-Szene und npcs.csv), die danach gelöscht
## werden; Gebiets-Szenen und NPC-Tabellen bleiben unverändert
## (Prüfsummen im Log).
func _run_npc_edit_tour() -> void:
	var world := await _await_world()
	var mode: BuildMode = world.get_build_mode() if world != null and world.has_method(&"get_build_mode") else null
	var village: WorldZone = null
	for zone in get_tree().get_nodes_in_group(WorldZone.GROUP):
		if zone.name == "Startdorf":
			village = zone
	if mode == null or village == null:
		push_error("UiScreenshots: Bau-Modus oder Startdorf fehlen")
		get_tree().quit(1)
		return
	var player: PlayerCharacter = world.get_local_player()
	var players: Array = [player]
	await _bar_alive(players, 2.0)
	(world.get_hud() as Hud).get_level_up_banner().visible = false
	_bar_mouse()
	Network.leave_session()
	await _wait(2.0)
	if not mode.start():
		print("Probe: Bau-Modus gesperrt – %s" % mode.get_blocked_reason())
		get_tree().quit(1)
		return
	var hashes := _build_zone_hashes()
	var table_hashes := {}
	for table: String in ["npcs", "npc_rollen", "npc_gespraeche"]:
		var path := "res://data/tables/%s.csv" % table
		table_hashes[path] = FileAccess.get_md5(path)
	_build_redirect_saves(mode)
	# npcs.csv nur als Kopie unter user://bau_tour/ schreiben; Data lädt
	# nicht neu (die echten Tabellen bleiben aktiv).
	var table_copy := BUILD_TOUR_DIR.path_join("data/tables/npcs.csv")
	DirAccess.make_dir_recursive_absolute(table_copy.get_base_dir())
	var copy_file := FileAccess.open(table_copy, FileAccess.WRITE)
	copy_file.store_buffer(FileAccess.get_file_as_bytes("res://data/tables/npcs.csv"))
	copy_file.close()
	mode.table_saver.path_resolver = func(file: String) -> String:
		return table_copy if file.get_file() == "npcs.csv" else BUILD_TOUR_DIR.path_join("nicht_erlaubt").path_join(file.get_file())
	mode.table_saver.backup_dir = BUILD_TOUR_DIR.path_join("sicherung")
	mode.table_saver.check_dir = BUILD_TOUR_DIR.path_join("pruefung")
	mode.table_saver.reload_after_save = false
	var at := func(x: float, z: float) -> Vector3:
		var p := village.global_transform * Vector3(x, 0, z)
		return Vector3(p.x, mode.ground_height(p.x, p.z), p.z)
	var center: Vector3 = at.call(14, -10)
	_build_look(mode, center + Vector3(0, 1, 0), Vector3(0, 20, 22))
	var camera := mode.get_camera()
	await _wait(0.6)
	mode.select_tool(&"npcs")
	var tool := mode.get_active_tool() as BuildNpcTool
	var panel := tool.get_panel()
	# 1. „Neu …“: Namensfeld im Panel.
	panel.open_create()
	panel.get_name_edit().text = "Test Zoë"
	tool.update_mouse(camera.unproject_position(at.call(8, -8)))
	await _wait(0.4)
	_npc_edit_log("Tour Neu", mode, village, tool)
	await _shot(_npc_edit_name("01_neu_name"))
	# 2. Anlegen: sofort in der Liste, Begrüßung fehlt (Feld rot), Setzen
	# abgelehnt.
	var id := tool.create(panel.get_name_edit().text)
	# Seit #181 bringt die Vorlage „Normaler NPC“ die Rolle „einfach“ mit; die
	# Tour zeigt wie in #176 einen NPC ohne Rolle.
	tool.remove_role("einfach")
	panel.get_name_edit().release_focus()
	get_viewport().gui_release_focus()
	var refused := tool.click(camera.unproject_position(at.call(8, -8)))
	await _wait(0.4)
	print("Probe: angelegt %s, ohne Begrüßung gesetzt %s" % [id, refused != null])
	_npc_edit_log("Tour angelegt", mode, village, tool)
	await _shot(_npc_edit_name("02_angelegt_ohne_begruessung"))
	# 3. Begrüßung eintragen (eine pro Zeile).
	var greetings := panel.get_field("begruessungen") as TableLinesField
	greetings.enter_text("Hallo, {name}!\nSchön, Euch im Dorf zu sehen.")
	tool.update_mouse(camera.unproject_position(at.call(8, -8)))
	await _wait(0.4)
	_npc_edit_log("Tour Begrüßung", mode, village, tool)
	await _shot(_npc_edit_name("03_begruessung_vorschau"))
	# 4. Zweimal setzen.
	var first := tool.click(camera.unproject_position(at.call(8, -8)))
	var second := tool.click(camera.unproject_position(at.call(22, -6)))
	tool.update_mouse(camera.unproject_position(at.call(4, -2)))
	await _wait(0.4)
	print("Probe: gesetzt %s, %s" % [first.name if first != null else "–", second.name if second != null else "–"])
	_npc_edit_log("Tour zweimal gesetzt", mode, village, tool)
	await _shot(_npc_edit_name("04_zweimal_gesetzt"))
	# 5. Umbenennen: alle Beschriftungen sofort.
	(panel.get_field("name") as TableTextField).enter_text("Test Zoe")
	mode.select_node(first)
	tool.update_mouse(camera.unproject_position(at.call(4, -2)))
	await _wait(0.4)
	_npc_edit_log("Tour umbenannt", mode, village, tool)
	await _shot(_npc_edit_name("05_umbenannt"))
	# 6. „|“ in einer Begrüßung: abgelehnt, Speichern gesperrt.
	greetings.enter_text("Hallo|Tschüss")
	await _wait(0.4)
	_npc_edit_log("Tour ungültig", mode, village, tool)
	await _shot(_npc_edit_name("06_strich_abgelehnt"))
	tool.refresh()
	# 7. Speichern (nur in die Kopien).
	var report := mode.save()
	print("Probe: gespeichert %s – %s" % [report["ok"], report["lines"]])
	for line in FileAccess.get_file_as_string(table_copy).split("\n"):
		if line.begins_with(id + ";"):
			print("Probe: Kopie npcs.csv – %s" % line)
	var scene_copy := String(mode.saver.path_resolver.call(village.scene_file_path))
	for line in FileAccess.get_file_as_string(scene_copy).split("\n"):
		if line.contains("npc_id = &\"%s\"" % id) or (line.contains("parent=\"Npcs\"") and line.contains("TestZoe")):
			print("Probe: Kopie Szene – %s" % line)
	await _wait(0.6)
	_npc_edit_log("Tour gespeichert", mode, village, tool)
	await _shot(_npc_edit_name("07_gespeichert"))
	# 8. Im Spiel: NPCs aus dem gespeicherten Stand (Kopie von npcs.csv) an
	# den gesetzten Punkten erzeugen und einen ansprechen.
	var spots: Array[Transform3D] = []
	for child in village.get_node(^"Npcs").get_children():
		if child is NpcSpawnPoint and (child as NpcSpawnPoint).npc_id == StringName(id):
			spots.append((child as NpcSpawnPoint).get_spawn_transform())
	mode.stop()
	await _wait(0.4)
	var data := DataSet.load_all(Data.SCHEMA_DIR, Data.TABLE_DIR, {"npcs": table_copy})
	print("Probe: gespeicherter Stand gültig %s, Warnungen %s" % [data.is_valid(),
			data.warnings.filter(func(w: DataError) -> bool: return w.message.contains(id)).map(
				func(w: DataError) -> String: return w.message)])
	var real_data: DataSet = Data._data
	Data._data = data
	var manager := NpcSpawnManager.get_instance(get_tree())
	var spawned: Array[Npc] = []
	for spot in spots:
		var npc := manager.spawn(StringName(id), spot) if manager != null else null
		if npc != null:
			spawned.append(npc)
	print("Probe: im Spiel erzeugt %d (%s)" % [spawned.size(), ", ".join(spawned.map(func(n: Npc) -> String: return n.get_unit_name()))])
	if not spawned.is_empty():
		var hud: Hud = world.get_hud()
		var rng := RandomNumberGenerator.new()
		rng.seed = 176
		hud.get_npc_dialog().set_rng(rng)
		var npc := spawned[0]
		await _wait(0.5)
		_npc_place(world, npc, 4.0, 0.8, 1.6)
		await _bar_alive(players, 2.5)
		_npc_right_click(player, npc)
		await _bar_alive(players, 1.0)
		_bar_mouse()
		var dialog := hud.get_npc_dialog()
		print("Probe: Dialog offen %s, Text „%s“, Antworten %s, Zeiger %s" % [dialog.is_visible_in_tree(),
				dialog.get_text(), dialog.get_button_texts(), npc.get_cursor()])
		await _shot(_npc_edit_name("08_dialog_ohne_rolle"))
		hud.close_all_windows()
	for npc in spawned:
		npc.queue_free()
	await _wait(0.2)
	Data._data = real_data
	var tables_same := true
	for path: String in table_hashes:
		tables_same = tables_same and FileAccess.get_md5(path) == table_hashes[path]
	print("Probe: echte Gebiets-Szenen unverändert %s, NPC-Tabellen unverändert %s" % [
			_build_zone_hashes() == hashes, tables_same])
	mode.changes.clear()
	_build_remove_dir(BUILD_TOUR_DIR)
	print("Probe: user://bau_tour aufgeräumt %s" % (not DirAccess.dir_exists_absolute(BUILD_TOUR_DIR)))
	get_tree().quit()


# --- Tour „NPC-Rollen bearbeiten“ (#179) ---------------------------------------------------

func _npc_roles_name(label: String) -> String:
	var size := get_tree().root.size
	return "bau179_%dx%d_%s" % [size.x, size.y, label]


## Stand fürs Log: Lage von Werkzeugleiste, „Zurück ins Spiel“ und Panel
## (Überlappung, Rand unten, Bildlaufleiste), Rollen mit Parametern,
## Hinweise, Ablehnung, Verlauf und Speichern.
func _npc_roles_log(label: String, mode: BuildMode, tool: BuildNpcTool) -> void:
	var panel := tool.get_panel()
	var toolbar := mode.get_toolbar()
	var bar := toolbar.get_panel_rect()
	var close := (toolbar.get_node(^"%CloseButton") as Control).get_global_rect()
	var rect := panel.get_global_rect()
	var scroll := panel.get_scroll()
	var screen := get_viewport().get_visible_rect().size
	var roles := PackedStringArray()
	for role in panel.get_role_ids():
		var parameter := panel.get_role_parameter(role)
		var text := panel.get_role_text(role)
		roles.append("%s%s%s%s" % [panel.get_role_title(role),
				" [%s]" % parameter.get_text() if parameter != null else "",
				" Text „%s“" % text.get_text() if text != null else "",
				" (Fehler: %s)" % parameter.get_error_text() if parameter != null and parameter.is_marked_invalid() else ""])
	print("Probe: %s – Fenster %s, Leiste %s, „Zurück ins Spiel“ %s, Panel %s, überlappt Leiste %s, überlappt Knopf %s, unten frei %d px, Scrollhöhe %d, Bildlaufleiste %s" % [
			label, screen, bar, close, rect, rect.intersects(bar), rect.intersects(close),
			int(screen.y - rect.end.y), int(scroll.size.y), scroll.get_v_scroll_bar().visible])
	print("Probe: %s – NPC %s, Rollen [%s], Hinzufügen [%s], Hinweis „%s“, Meldung „%s“, Verlauf %d („%s“), Speichern aktiv %s, Infofeld „%s“" % [
			label, tool.get_npc(), " | ".join(roles), ", ".join(panel.get_add_roles()), panel.get_role_hint(),
			panel.get_role_error(), mode.history.undo_count(), mode.history.get_undo_name(),
			not mode.get_save_button().disabled, mode.get_toolbar().get_info().replace("\n", " | ")])


## Bildschirmfoto-Tour (#179) im Startdorf: Panel unter der Werkzeugleiste
## (Dorfbewohnerin mit zwei Rollen), neuer NPC „Test Händlerin“ mit
## Händler- und Gesprächsrolle, Früher/Später, Lehrer mit Ablehnungstext
## und Questgeber (Scrollbereich mit Bildlaufleiste), Fehler am Feld,
## „questgeber“ des Schmieds bleibt (Quest genannt), zweimal gesetzt,
## gespeichert und danach im Spiel angesprochen (Dialog mit „Zeigt mir Eure
## Waren.“, Händlerfenster, Kauf). Geschrieben wird nur in Kopien unter
## user://bau_tour/ (Szene, npcs.csv, npc_rollen.csv), die danach gelöscht
## werden; Gebiets-Szenen und NPC-Tabellen bleiben unverändert (Prüfsummen
## im Log).
func _run_npc_roles_tour() -> void:
	var world := await _await_world()
	var mode: BuildMode = world.get_build_mode() if world != null and world.has_method(&"get_build_mode") else null
	var village: WorldZone = null
	for zone in get_tree().get_nodes_in_group(WorldZone.GROUP):
		if zone.name == "Startdorf":
			village = zone
	if mode == null or village == null:
		push_error("UiScreenshots: Bau-Modus oder Startdorf fehlen")
		get_tree().quit(1)
		return
	var player: PlayerCharacter = world.get_local_player()
	var players: Array = [player]
	await _bar_alive(players, 2.0)
	(world.get_hud() as Hud).get_level_up_banner().visible = false
	_bar_mouse()
	Network.leave_session()
	await _wait(2.0)
	if not mode.start():
		print("Probe: Bau-Modus gesperrt – %s" % mode.get_blocked_reason())
		get_tree().quit(1)
		return
	var hashes := _build_zone_hashes()
	var table_hashes := {}
	for table: String in ["npcs", "npc_rollen", "npc_gespraeche", "quests", "haendler"]:
		var path := "res://data/tables/%s.csv" % table
		table_hashes[path] = FileAccess.get_md5(path)
	_build_redirect_saves(mode)
	# npcs.csv und npc_rollen.csv nur als Kopien unter user://bau_tour/
	# schreiben; Data lädt nicht neu (die echten Tabellen bleiben aktiv).
	var copies := {}
	for table: String in ["npcs", "npc_rollen"]:
		var copy := BUILD_TOUR_DIR.path_join("data/tables/%s.csv" % table)
		DirAccess.make_dir_recursive_absolute(copy.get_base_dir())
		var copy_file := FileAccess.open(copy, FileAccess.WRITE)
		copy_file.store_buffer(FileAccess.get_file_as_bytes("res://data/tables/%s.csv" % table))
		copy_file.close()
		copies[table + ".csv"] = copy
	mode.table_saver.path_resolver = func(file: String) -> String:
		return copies.get(file.get_file(), BUILD_TOUR_DIR.path_join("nicht_erlaubt").path_join(file.get_file()))
	mode.table_saver.backup_dir = BUILD_TOUR_DIR.path_join("sicherung")
	mode.table_saver.check_dir = BUILD_TOUR_DIR.path_join("pruefung")
	mode.table_saver.reload_after_save = false
	var at := func(x: float, z: float) -> Vector3:
		var p := village.global_transform * Vector3(x, 0, z)
		return Vector3(p.x, mode.ground_height(p.x, p.z), p.z)
	var center: Vector3 = at.call(14, -10)
	_build_look(mode, center + Vector3(0, 1, 0), Vector3(0, 20, 22))
	var camera := mode.get_camera()
	await _wait(0.6)
	mode.select_tool(&"npcs")
	var tool := mode.get_active_tool() as BuildNpcTool
	var panel := tool.get_panel()
	# 1. Panel unter der Werkzeugleiste: Dorfbewohnerin mit zwei Rollen.
	tool.choose("dorfbewohnerin")
	tool.update_mouse(camera.unproject_position(at.call(8, -8)))
	await _wait(0.5)
	_npc_roles_log("Tour Dorfbewohnerin", mode, tool)
	await _shot(_npc_roles_name("01_panel_unter_leiste"))
	# 2. Neuer NPC mit Begrüßung und der Rolle „Händler“ (ID vorbelegt).
	var id := tool.create("Test Händlerin")
	# Seit #181 bringt die Vorlage „Normaler NPC“ die Rolle „einfach“ mit; die
	# Tour fügt die Rollen wie in #179 selbst hinzu.
	tool.remove_role("einfach")
	get_viewport().gui_release_focus()
	(panel.get_field("begruessungen") as TableLinesField).enter_text("Willkommen, {name}! Frisches Brot, frische Ware.")
	panel.select_add_role("haendler")
	panel.get_add_button().pressed.emit()
	await _wait(0.5)
	_npc_roles_log("Tour Händler", mode, tool)
	await _shot(_npc_roles_name("02_haendler_hinzugefuegt"))
	# 3. Gespräch dazu, dann früher (Hauptrolle) und wieder zurück.
	tool.add_role("einfach")
	await _wait(0.4)
	_npc_roles_log("Tour Gespräch", mode, tool)
	await _shot(_npc_roles_name("03_gespraech_hinzugefuegt"))
	panel.get_role_button("einfach", "earlier").pressed.emit()
	await _wait(0.4)
	_npc_roles_log("Tour Gespräch früher", mode, tool)
	await _shot(_npc_roles_name("04_gespraech_frueher"))
	panel.get_role_button("einfach", "later").pressed.emit()
	await _wait(0.3)
	# 4. Lehrer (Ablehnungstext leer: Hinweis), dann Text und Questgeber:
	# langer Inhalt mit Bildlaufleiste.
	tool.add_role("lehrer")
	await _wait(0.4)
	_npc_roles_log("Tour Lehrer", mode, tool)
	await _shot(_npc_roles_name("05_lehrer_hinweis"))
	panel.get_role_text("lehrer").enter_text("Ich lehre nur meine eigene Zunft, {name}.")
	tool.add_role("questgeber")
	await _wait(0.5)
	_npc_roles_log("Tour vier Rollen", mode, tool)
	await _shot(_npc_roles_name("06_vier_rollen_scroll"))
	# 5. Händler-ID ungültig: Fehler am Feld, Speichern gesperrt.
	mode.commit_row(BuildMode.ROLE_TABLE, BuildMode.role_key(id, "haendler"), {"parameter": "gibt_es_nicht"})
	panel.scroll_to_role("haendler")
	await _wait(0.4)
	_npc_roles_log("Tour Fehler am Feld", mode, tool)
	await _shot(_npc_roles_name("07_fehler_am_feld"))
	mode.undo()
	# Lehrer und Questgeber wieder weg (Händler und Gespräch bleiben).
	tool.remove_role("questgeber")
	tool.remove_role("lehrer")
	# 6. Schmied: „questgeber“ bleibt (Quest genannt).
	tool.choose("schmied")
	tool.remove_role("questgeber")
	await _wait(0.4)
	_npc_roles_log("Tour Schmied", mode, tool)
	await _shot(_npc_roles_name("08_questgeber_bleibt"))
	# 7. Test Händlerin zweimal setzen, umbenennen und speichern.
	tool.choose(id)
	var first := tool.click(camera.unproject_position(at.call(8, -8)))
	var second := tool.click(camera.unproject_position(at.call(22, -6)))
	(panel.get_field("name") as TableTextField).enter_text("Test Haendlerin")
	tool.update_mouse(camera.unproject_position(at.call(4, -2)))
	print("Probe: gesetzt %s, %s" % [first.name if first != null else "–", second.name if second != null else "–"])
	var report := mode.save()
	print("Probe: gespeichert %s – %s" % [report["ok"], report["lines"]])
	for table: String in copies:
		for line in FileAccess.get_file_as_string(copies[table]).split("\n"):
			if line.begins_with(id + ";"):
				print("Probe: Kopie %s – %s" % [table, line])
	await _wait(0.6)
	_npc_roles_log("Tour gespeichert", mode, tool)
	await _shot(_npc_roles_name("09_gespeichert"))
	# 8. Im Spiel: NPCs aus dem gespeicherten Stand (Kopien) an den gesetzten
	# Punkten erzeugen, einen ansprechen und bei ihm kaufen.
	var spots: Array[Transform3D] = []
	for child in village.get_node(^"Npcs").get_children():
		if child is NpcSpawnPoint and (child as NpcSpawnPoint).npc_id == StringName(id):
			spots.append((child as NpcSpawnPoint).get_spawn_transform())
	mode.stop()
	await _wait(0.4)
	var data := DataSet.load_all(Data.SCHEMA_DIR, Data.TABLE_DIR,
			{"npcs": copies["npcs.csv"], "npc_rollen": copies["npc_rollen.csv"]})
	print("Probe: gespeicherter Stand gültig %s, Fehler %d, Warnungen zum NPC %s" % [data.is_valid(), data.errors.size(),
			data.warnings.filter(func(w: DataError) -> bool: return w.message.contains(id)).map(
				func(w: DataError) -> String: return w.message)])
	var real_data: DataSet = Data._data
	Data._data = data
	var manager := NpcSpawnManager.get_instance(get_tree())
	var spawned: Array[Npc] = []
	for spot in spots:
		var npc := manager.spawn(StringName(id), spot) if manager != null else null
		if npc != null:
			spawned.append(npc)
	print("Probe: im Spiel erzeugt %d (%s), Rollen %s, Zeiger %s" % [spawned.size(),
			", ".join(spawned.map(func(n: Npc) -> String: return n.get_unit_name())),
			spawned.map(func(n: Npc) -> Array: return n.get_roles().map(func(r: NpcRole) -> StringName: return r.role_id)),
			spawned.map(func(n: Npc) -> StringName: return n.get_cursor())])
	if not spawned.is_empty():
		var hud: Hud = world.get_hud()
		var rng := RandomNumberGenerator.new()
		rng.seed = 179
		hud.get_npc_dialog().set_rng(rng)
		var npc := spawned[0]
		await _wait(0.5)
		_npc_place(world, npc, 3.2, 0.5, 1.4)
		await _bar_alive(players, 2.5)
		_npc_right_click(player, npc)
		await _bar_alive(players, 1.0)
		_bar_mouse()
		var dialog := hud.get_npc_dialog()
		print("Probe: Dialog offen %s, Text „%s“, Antworten %s" % [dialog.is_visible_in_tree(), dialog.get_text(),
				dialog.get_button_texts()])
		await _shot(_npc_roles_name("10_dialog_haendler_gespraech"))
		dialog.choose_text(MERCHANT_TRADE_TEXT)
		await _bar_alive(players, 0.6)
		var merchant_panel := hud.get_merchant_panel()
		var inventory := player.get_merchant().get_inventory()
		# Neue Figur: etwas Geld für den Kauf (nur diese Sitzung).
		if inventory != null and inventory.money < 100:
			inventory.money = 100
		var before := inventory.count_item(&"brot_hart") if inventory != null else -1
		var money_before := inventory.money if inventory != null else -1
		merchant_panel.click_row(0)
		await _bar_alive(players, 0.6)
		print("Probe: Händlerfenster %s, Waren [%s], Brot vorher %d, nachher %d, Geld %d → %d" % [
				"offen" if hud.is_window_open(&"merchant") else "zu", " | ".join(merchant_panel.get_row_texts()),
				before, inventory.count_item(&"brot_hart") if inventory != null else -1, money_before,
				inventory.money if inventory != null else -1])
		await _shot(_npc_roles_name("11_haendlerfenster_kauf"))
		hud.close_all_windows()
	for npc in spawned:
		npc.queue_free()
	await _wait(0.2)
	Data._data = real_data
	var tables_same := true
	for path: String in table_hashes:
		tables_same = tables_same and FileAccess.get_md5(path) == table_hashes[path]
	print("Probe: echte Gebiets-Szenen unverändert %s, NPC-Tabellen unverändert %s" % [
			_build_zone_hashes() == hashes, tables_same])
	mode.changes.clear()
	_build_remove_dir(BUILD_TOUR_DIR)
	print("Probe: user://bau_tour aufgeräumt %s" % (not DirAccess.dir_exists_absolute(BUILD_TOUR_DIR)))
	get_tree().quit()


# --- Tour „NPC-Vorlagen und Eintrag löschen“ (#181) ---------------------------------------

func _npc_templates_name(label: String) -> String:
	var size := get_tree().root.size
	return "bau181_%dx%d_%s" % [size.x, size.y, label]


## Stand fürs Log: Lage von Panel und Werkzeugleiste, Vorlage, Fokus,
## Rollen, Ablehnung, „Eintrag löschen“, Verlauf und Infofeld.
func _npc_templates_log(label: String, mode: BuildMode, tool: BuildNpcTool) -> void:
	var panel := tool.get_panel()
	var bar := mode.get_toolbar().get_panel_rect()
	var rect := panel.get_global_rect()
	var screen := get_viewport().get_visible_rect().size
	var focus := get_viewport().gui_get_focus_owner()
	var focus_text := "–"
	if focus != null:
		focus_text = String(focus.name)
		var parameter := panel.get_role_parameter("haendler")
		var greetings := panel.get_field("begruessungen") as TableLinesField
		if parameter != null and focus == parameter.get_option_button():
			focus_text = "Händler-Auswahl"
		elif greetings != null and focus == greetings.get_text_edit():
			focus_text = "Begrüßungen"
	var roles := PackedStringArray()
	for role in panel.get_role_ids():
		var parameter := panel.get_role_parameter(role)
		roles.append("%s%s" % [panel.get_role_title(role), " [%s]" % parameter.get_text() if parameter != null else ""])
	print("Probe: %s – Fenster %s, Leiste %s, Panel %s, überlappt Leiste %s, unten frei %d px" % [
			label, screen, bar, rect, rect.intersects(bar), int(screen.y - rect.end.y)])
	print("Probe: %s – NPC %s, Anlegen offen %s (Vorlage %s), Fokus %s, Rollen [%s], „Eintrag löschen“ %s, Ablehnung „%s“, Verlauf %d („%s“), Infofeld „%s“" % [
			label, tool.get_npc(), panel.is_create_open(), panel.get_template(), focus_text, " | ".join(roles),
			"aus" if panel.get_delete_button().disabled else "an", panel.get_delete_error(), mode.history.undo_count(),
			mode.history.get_undo_name(), mode.get_toolbar().get_info().replace("\n", " | ")])


## Bildschirmfoto-Tour (#181) im Startdorf: Anlegebereich mit geöffneter
## Auswahl „Vorlage“, „Warenverkäufer“ mit fokussierter Händler-Auswahl,
## zweimal gesetzt, „Eintrag löschen“ abgelehnt (Punkte im Startdorf;
## Schmied: Quests; Dorfbewohnerin: alle drei Gründe), Punkte gelöscht und
## NPC ohne Rückfrage gelöscht, Rückgängig, Vorlage „Lehrer“ und Speichern
## beider Tabellen. Geschrieben wird nur in Kopien unter user://bau_tour/
## (Szene, npcs.csv, npc_rollen.csv), die danach gelöscht werden;
## Gebiets-Szenen und NPC-Tabellen bleiben unverändert (Prüfsummen im Log).
func _run_npc_templates_tour() -> void:
	var world := await _await_world()
	var mode: BuildMode = world.get_build_mode() if world != null and world.has_method(&"get_build_mode") else null
	var village: WorldZone = null
	for zone in get_tree().get_nodes_in_group(WorldZone.GROUP):
		if zone.name == "Startdorf":
			village = zone
	if mode == null or village == null:
		push_error("UiScreenshots: Bau-Modus oder Startdorf fehlen")
		get_tree().quit(1)
		return
	var player: PlayerCharacter = world.get_local_player()
	var players: Array = [player]
	await _bar_alive(players, 2.0)
	(world.get_hud() as Hud).get_level_up_banner().visible = false
	_bar_mouse()
	Network.leave_session()
	await _wait(2.0)
	if not mode.start():
		print("Probe: Bau-Modus gesperrt – %s" % mode.get_blocked_reason())
		get_tree().quit(1)
		return
	var hashes := _build_zone_hashes()
	var table_hashes := {}
	for table: String in ["npcs", "npc_rollen", "npc_gespraeche", "quests", "haendler"]:
		var path := "res://data/tables/%s.csv" % table
		table_hashes[path] = FileAccess.get_md5(path)
	_build_redirect_saves(mode)
	# npcs.csv und npc_rollen.csv nur als Kopien unter user://bau_tour/
	# schreiben; Data lädt nicht neu (die echten Tabellen bleiben aktiv).
	var copies := {}
	for table: String in ["npcs", "npc_rollen"]:
		var copy := BUILD_TOUR_DIR.path_join("data/tables/%s.csv" % table)
		DirAccess.make_dir_recursive_absolute(copy.get_base_dir())
		var copy_file := FileAccess.open(copy, FileAccess.WRITE)
		copy_file.store_buffer(FileAccess.get_file_as_bytes("res://data/tables/%s.csv" % table))
		copy_file.close()
		copies[table + ".csv"] = copy
	mode.table_saver.path_resolver = func(file: String) -> String:
		return copies.get(file.get_file(), BUILD_TOUR_DIR.path_join("nicht_erlaubt").path_join(file.get_file()))
	mode.table_saver.backup_dir = BUILD_TOUR_DIR.path_join("sicherung")
	mode.table_saver.check_dir = BUILD_TOUR_DIR.path_join("pruefung")
	mode.table_saver.reload_after_save = false
	var at := func(x: float, z: float) -> Vector3:
		var p := village.global_transform * Vector3(x, 0, z)
		return Vector3(p.x, mode.ground_height(p.x, p.z), p.z)
	var center: Vector3 = at.call(14, -10)
	_build_look(mode, center + Vector3(0, 1, 0), Vector3(0, 20, 22))
	var camera := mode.get_camera()
	await _wait(0.6)
	mode.select_tool(&"npcs")
	var tool := mode.get_active_tool() as BuildNpcTool
	var panel := tool.get_panel()
	tool.choose("haendlerin")
	# 1. „Neu …“: Anlegebereich mit der Auswahl „Vorlage“ (aufgeklappt).
	panel.get_new_button().pressed.emit()
	panel.get_name_edit().text = "Test Warenhändlerin"
	panel.get_name_edit().release_focus()
	var option := panel.get_template_option()
	# Erst nach dem Einpassen des Panels aufklappen (sonst sitzt die Liste
	# an der alten Stelle).
	await _wait(0.4)
	option.show_popup()
	await _wait(0.5)
	print("Probe: Vorlagen [%s], vorgewählt %s" % [", ".join(panel.get_template_labels()), panel.get_template()])
	_npc_templates_log("Tour Vorlagenauswahl", mode, tool)
	await _shot(_npc_templates_name("01_vorlage_auswahl"))
	option.get_popup().hide()
	# 2. „Warenverkäufer“ anlegen: Händler-Auswahl fokussiert.
	panel.select_template("warenverkaeufer")
	await _wait(0.3)
	_npc_templates_log("Tour Warenverkäufer gewählt", mode, tool)
	await _shot(_npc_templates_name("02_warenverkaeufer_gewaehlt"))
	panel.get_create_button().pressed.emit()
	var id := tool.get_npc()
	tool.update_mouse(camera.unproject_position(at.call(8, -8)))
	await _wait(0.6)
	_npc_templates_log("Tour Warenverkäufer angelegt", mode, tool)
	await _shot(_npc_templates_name("03_haendler_auswahl_fokussiert"))
	# 3. Begrüßung, zweimal setzen, „Eintrag löschen“: abgelehnt (Punkte).
	(panel.get_field("begruessungen") as TableLinesField).enter_text("Willkommen, {name}! Frische Ware aus dem Dorf.")
	get_viewport().gui_release_focus()
	var first := tool.click(camera.unproject_position(at.call(8, -8)))
	var second := tool.click(camera.unproject_position(at.call(22, -6)))
	print("Probe: gesetzt %s, %s" % [first.name if first != null else "–", second.name if second != null else "–"])
	tool.choose(id)
	panel.get_delete_button().pressed.emit()
	tool.update_mouse(camera.unproject_position(at.call(4, -2)))
	await _wait(0.5)
	_npc_templates_log("Tour abgelehnt Punkte", mode, tool)
	await _shot(_npc_templates_name("04_loeschen_abgelehnt_punkte"))
	# 4. Schmied (Punkt, Quests) und Dorfbewohnerin (alle drei Gründe).
	tool.choose("schmied")
	tool.delete_entry()
	await _wait(0.4)
	_npc_templates_log("Tour abgelehnt Schmied", mode, tool)
	await _shot(_npc_templates_name("05_loeschen_abgelehnt_schmied"))
	tool.choose("dorfbewohnerin")
	tool.delete_entry()
	await _wait(0.4)
	_npc_templates_log("Tour abgelehnt Dorfbewohnerin", mode, tool)
	await _shot(_npc_templates_name("06_loeschen_abgelehnt_dorfbewohnerin"))
	# Hinweis im Infofeld auslaufen lassen (die Ablehnung im Panel bleibt).
	await _wait(BuildMode.NOTICE_SECONDS + 0.3)
	# 5. Beide Punkte löschen (Entf), sofort den NPC löschen: ohne Rückfrage.
	for point: Node3D in [first, second]:
		if point != null:
			mode.select_node(point)
			mode.delete_selected()
	tool.choose(id)
	var deleted := tool.delete_entry()
	print("Probe: gelöscht %s, danach gewählt %s, NPC noch in der Liste %s" % [deleted, tool.get_npc(),
			mode.npc_ids().has(id)])
	await _wait(0.5)
	_npc_templates_log("Tour gelöscht", mode, tool)
	await _shot(_npc_templates_name("07_geloescht"))
	# 6. Rückgängig: NPC mit Rolle wieder da und gewählt; Wiederholen löscht.
	mode.undo()
	await _wait(0.4)
	_npc_templates_log("Tour Rückgängig", mode, tool)
	await _shot(_npc_templates_name("08_rueckgaengig"))
	mode.redo()
	print("Probe: Wiederholen – NPC in der Liste %s, Tabellen ungespeichert %s" % [mode.npc_ids().has(id),
			mode.changes.is_table_dirty("npcs") or mode.changes.is_table_dirty("npc_rollen")])
	# 7. Vorlage „Lehrer“: Fokus in „Begrüßungen“, Klasse vorbelegt; speichern.
	panel.get_new_button().pressed.emit()
	panel.get_name_edit().text = "Test Lehrling"
	panel.select_template("lehrer")
	panel.get_create_button().pressed.emit()
	var trainer := tool.get_npc()
	await _wait(0.5)
	_npc_templates_log("Tour Lehrer", mode, tool)
	await _shot(_npc_templates_name("09_vorlage_lehrer"))
	(panel.get_field("begruessungen") as TableLinesField).enter_text("Seid gegrüßt, {klasse}.")
	var report := mode.save()
	print("Probe: gespeichert %s – %s" % [report["ok"], report["lines"]])
	for table: String in copies:
		for line in FileAccess.get_file_as_string(copies[table]).split("\n"):
			if line.begins_with(trainer + ";") or line.begins_with(id + ";"):
				print("Probe: Kopie %s – %s" % [table, line])
	var data := DataSet.load_all(Data.SCHEMA_DIR, Data.TABLE_DIR,
			{"npcs": copies["npcs.csv"], "npc_rollen": copies["npc_rollen.csv"]})
	print("Probe: gespeicherter Stand gültig %s, Fehler %d, Warnungen zum NPC %s" % [data.is_valid(), data.errors.size(),
			data.warnings.filter(func(w: DataError) -> bool: return w.message.contains(trainer)).map(
				func(w: DataError) -> String: return w.message)])
	await _wait(0.6)
	_npc_templates_log("Tour gespeichert", mode, tool)
	await _shot(_npc_templates_name("10_gespeichert"))
	mode.stop()
	await _wait(0.3)
	var tables_same := true
	for path: String in table_hashes:
		tables_same = tables_same and FileAccess.get_md5(path) == table_hashes[path]
	print("Probe: echte Gebiets-Szenen unverändert %s, NPC-Tabellen unverändert %s" % [
			_build_zone_hashes() == hashes, tables_same])
	mode.changes.clear()
	_build_remove_dir(BUILD_TOUR_DIR)
	print("Probe: user://bau_tour aufgeräumt %s" % (not DirAccess.dir_exists_absolute(BUILD_TOUR_DIR)))
	get_tree().quit()
