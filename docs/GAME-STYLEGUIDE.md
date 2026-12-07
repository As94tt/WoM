# GAME-STYLEGUIDE – Visuelle Identität des High-Fantasy-Koop-RPGs

> **Status:** Arbeitsentwurf / Art Direction noch nicht freigegeben.  
> **Geltungsbereich:** Spielwelt, Charaktere, Völker, Klassen, Gegenstände, Kreaturen, Zauber, Effekte, Umgebungen und Illustrationen.  
> **Abhängigkeiten:** Vor Freigabe `docs/GDD.md` und `CLAUDE.md` lesen. Für HUD, Menüs, Tooltips und andere Bedienoberflächen gilt ergänzend `docs/UI-STYLEGUIDE.md`.

## 1. Vision

Ein klassisches **High-Fantasy-Koop-RPG im Comic-Stil**, das heroische Abenteuer, klare Charakter-Silhouetten und lebendige Fantasy-Welten verbindet. Die Welt darf an die Lesbarkeit und Zugänglichkeit klassischer MMORPGs erinnern, muss aber eine **eigene Formensprache, Kultur, Symbolik und visuelle Identität** entwickeln. Keine Übernahme von WoW-Assets, Fraktionssymbolen, Rüstungsdesigns, Icons, Rahmen oder markanten Motiven.

## 2. Art-Direction-Prinzipien

1. **Auf den ersten Blick erkennbar:** Völker, Klassen, Feinde und wichtige Gegenstände besitzen klare Silhouetten.
2. **Stilisierte Formen statt Fotorealismus:** Bewusst vereinfachte, ausdrucksstarke Proportionen, Materialien und Details.
3. **Konsistente Weltlogik:** Kultur, Klima, Handwerk und Magie erklären das Aussehen von Orten und Ausrüstung.
4. **Gameplay vor Detailreichtum:** Angriffe, Gegnerstatus, Interaktionsobjekte und Gefahren bleiben lesbar.
5. **Vielfalt innerhalb eines zusammenhängenden Looks:** Jede Region und Kultur hat eigene Motive, aber gemeinsame gestalterische Regeln.

## 3. Stilparameter (noch zu entscheiden)

| Dimension | Mögliche Richtungen | Entscheidung |
|---|---|---|
| Grundstimmung | heroisch-episch / warm-abenteuerlich / mystisch / düster | **OFFEN** |
| Comic-Stilisierung | leichte Überzeichnung / markant stilisiert / stark karikierend | **OFFEN** |
| Proportionen | bodenständig / heroisch / stark überzeichnet | **OFFEN** |
| Texturen und Materialien | malerisch / handgearbeitet / klar und flächig | **OFFEN** |
| Farbwelt | satt und freundlich / natürlich und erdig / kontrastreich und dramatisch | **OFFEN** |
| Magische Effekte | zurückhaltend / leuchtend / spektakulär | **leuchtend** (Ticket #77, vom Projektverantwortlichen entschieden): gut sichtbar, aber im Gruppenkampf mit 5 Spielern lesbar; Regeln in Abschnitt 9 |

Die finalen Vorgaben werden **nach Abstimmung** mit Farbpaletten, Referenzbildern und Positiv-/Negativbeispielen ergänzt.

## 4. Charaktere und spielbare Völker

- Alle spielbaren Völker müssen aus der Charakterauswahl und in typischer Spielkamera-Perspektive erkennbar sein.
- Unterscheide Völker nicht nur durch Hautfarbe: Körperform, Kopf- und Gesichtsmerkmale, Bewegungen, Kleidung und Kultur sind entscheidend.
- Rüstungssets sollen die Volksidentität ergänzen, aber Klassen und Qualität nicht unlesbar machen.
- Körperanpassungen (z. B. Tätowierungen, Narben, Schmuck, magische Male) sind als optionale Charaktergestaltung mitzudenken.
- Unterschiedliche Körpergrößen dürfen weder unfairen Sichtvorteil noch unklare Trefferflächen erzeugen.

**Mögliche Völker zur Diskussion, noch kein bestätigter Kanon:** Menschen, Hochelfen, Waldelfen, Zwerge, Orks, Goblins, Dunkelelfen, Halblinge sowie eigenständige Löwen-, Raben-, Echsen- und Steinwesen. Verbindlich ist ausschließlich die spätere Festlegung im GDD.

## 5. Klassenidentität

- Jede Grundklasse besitzt ein verständliches visuelles Versprechen – auch ohne eingeblendete UI.
- Erkennungsmerkmale: Körperhaltung, Rüstungskontur, Waffenhandhabung, Farb-/Effektfamilie und Animation.
- Spezialisierungen dürfen die Klassensilhouette variieren, aber nicht vollständig verwischen.
- Magiearten müssen sich in Form, Bewegung und Klang *unterscheiden*, nicht allein in der Farbe.

**Beispiele für Grundklassen, nicht als finale Liste zu verstehen:** Krieger, Magier, Schurke, Druide, Barde, Mönch, Priester, Jäger, Paladin, Schamane, Nekromant, Alchemist.

## 6. Ausrüstung, Seltenheit und Individualisierung

### Klassische Ausrüstung

Waffen, Schilde, Helme, Brust, Schultern, Handschuhe, Gürtel, Hosen, Schuhe, Umhänge, Schmuck und weitere im GDD festgelegte Slots. Wertigkeit entsteht durch Materialqualität, Konstruktion, Ornamentik und kontrollierte Spezialeffekte – **nicht nur durch visuelles Leuchten**.

### Zusätzliche Ausrüstungsideen

Diese Systeme sind optional und erst nach Gameplay-Freigabe verbindlich:

| System | Visuelle Richtung | Gameplay-/UX-Hinweis |
|---|---|---|
| Magische Tätowierungen | lesbare Motive, eventuell schwach leuchtende Linien | Sichtbarkeit trotz Rüstung berücksichtigen |
| Magische Narben/Male | charakterbezogene Muster | nicht mit Verletzungsstatus verwechseln |
| Talismane und Reliquien | sichtbare Anhänger, Siegel und kleine Artefakte | keine übermäßige Silhouetten-Unruhe |
| Seelenbindungen | geisterhafte Begleitmotive | im Koop-Kampf Effektmenge begrenzen |
| Körpermodifikationen | Kristall, Runenmetall oder Alchemie | Rüstungs- und Animationskompatibilität |
| Auren | Formen, Partikel, Lichtbögen | klare Unterscheidung von Buffs und Gefahren |

Die fünf Seltenheitsstufen sowie ihre exakten Farben definiert verbindlich `UI-STYLEGUIDE.md`. Im 3D-/2D-Artwork sollen Seltenheiten zusätzlich durch **Form, Details und Material** erfassbar sein.

## 7. Welt, Regionen und Architektur

Jede Region erhält einen kleinen **Biome-Baukasten**:

- **Silhouette:** Landschaftsformen, Skyline und markante Orientierungspunkte.
- **Palette:** dominierende Naturfarben plus regionale Akzentfarben.
- **Materialien:** lokale Steine, Hölzer, Metalle, Stoffe und magische Werkstoffe.
- **Kultur:** Bauweise, Ornamentik, Alltagsgegenstände und Schilder.
- **Stimmung:** Tageslicht, Wetter, Nebel, Sättigung und Kontrast.
- **Gameplay-Lesbarkeit:** Wege, Aufstiege, Deckung, Interaktionsobjekte und Gefahren klar erkennbar.

Kulturen erhalten eigenständige Bildsprachen. Nicht einfach bekannte WoW-Städte oder -Gebiete nachbauen.

### Graubox-Startwelt (Ticket #15)

Solange Graubox gilt, unterscheiden sich die Gebiete der Startwelt nur über ihre **Bodenfarbe**. Diese Farben sind Spielwelt-Platzhalter (keine UI-Farben, keine endgültige Palette) und stehen als Daten in der Gebiets-Resource (`ZoneData.ground_color` in `game/data/zones/*.tres`), nicht im Code. Farben für Gelände außerhalb der Gebiete, Berghänge und Wege stehen in `game/data/world/startwelt.tres`.

| Gebiet | Bodenfarbe (Graubox) |
|---|---|
| Startdorf | sandfarben |
| Trainingsgelände | helles Graubeige |
| Bewegungsparcours | bläuliches Grau (hebt sich von den grauen Testelementen ab) |
| Wolfswiese | hellgrün |
| Banditenstraße, Banditenlager | braun (Lager etwas dunkler) |
| Dunkler Wald | dunkelgrün |
| Boss-Arena | dunkelrot |

Platzhalter-Pfähle für fehlende Inhalte (NPC, Questgeber, Übungspuppe, Spawn, Gegner, Boss, Bereich) haben je Art eine eigene Farbe in `game/data/world/placeholders/*.tres` und tragen immer eine Beschriftung („NPC: Händlerin“), Farbe ist also nie das einzige Merkmal. Sie sind nur im Entwicklungsmodus sichtbar. Seit #140 stehen in der Startzone keine Pfähle für Spawn, Gegner und Boss mehr: Wolfswiese, Dunkler Wald, Banditenstraße, Banditenlager und Boss-Arena haben echte Spawnbereiche, deren Gegner als Graubox-Kapseln erscheinen (Umriss der Bereiche im Entwickler-Panel und im Bau-Modus). Pfähle für NPCs und Flächen bleiben, bis ihr System kommt.

Spielfiguren (#30) sind graue Kapseln mit „Nase“ (Blickrichtung), eingefärbt in der Klassenfarbe aus den Klassendaten (`ClassData.color`) und gleichmäßig mit dem Größenfaktor des Volks (`RaceData.height_factor`) skaliert, wie in der Charaktervorschau. Das Geschlecht ändert am Platzhalter nichts. Über fremden Figuren steht eine Namensplakette (Name in Klassenfarbe, darunter die Stufe; Werte im UI-Styleguide).

Questzeichen (#120, Graubox): Über NPCs mit der Rolle „questgeber“ steht für den eigenen Spieler ein Text-Zeichen über der Namensplakette – „!“ für eine verfügbare Quest, „?“ für eine abgebbare und ein gedämpftes, kleineres „?“ für eine angenommene, noch nicht erfüllte Quest. Die Farben sind neutrale Platzhalter aus dem UI-Theme (`UnitColors/quest_*`); endgültige Farben und eine eigene Zeichenform (nicht WoW-Gelb, eigenständige Silhouette) sind **OFFEN** beim Projektverantwortlichen. Bedeutung trägt immer auch die Form, nie nur die Farbe. Der Platzhalter-Pfahl „Questgeber“ im Startdorf ist durch den Schmied (Abgabe-NPC) ersetzt.

Wahrzeichen zur Orientierung: hoher Turm im Startdorf, großer einzelner Baum auf der Wolfswiese, Wachturm im Banditenlager. Diese Rollen bleiben, wenn die Graubox durch echte Grafik ersetzt wird.

## 8. Kreaturen und Gegner

- Pro Gegnertyp eine dominante Silhouette mit gut lesbarem Kopf-/Waffenbereich.
- Standardgegner, Elite und Boss müssen sich auch ohne Namensschild unterscheiden.
- Telegraphierten Angriffen eine eindeutige Formensprache geben; Farbe allein reicht nicht.
- In schnellen Kämpfen Partikeldichte und Nebenanimationen reduzieren, damit Warnsignale sichtbar bleiben.
- Bosse dürfen spektakulär sein, müssen aber Hitboxen, Angriffsradius und gefährliche Zonen verständlich kommunizieren.

## 9. Zauber, VFX und Animation

- Jede Magieschule erhält erkennbare Geometrie, Timing und Bewegungscharakteristik.
- Effekte folgen einer Hierarchie: Bossgefahr > eigene Aktion > wichtige Gruppenaktion > atmosphärische Effekte.
- Visuelle Rückmeldung für Treffer, Krit, Heilung, Buff, Debuff, Unterbrechung und Immunität eindeutig gestalten.
- Flashing und Screen-Shake begrenzen; Optionen zur Effekt- und Bewegungsreduktion vorsehen.
- Lesbarkeit mit mehreren Spielern, Beschwörungen und AoE-Effekten prüfen.
- **Zaubereffekte (VFX, Stand Ticket #77):**
  - **Stil „leuchtend“:** heller, leicht ins Weiße gehender Kern, Schulfarbe am Rand, weiches Glühen drumherum. Vor hellem Boden und Himmel sorgt ein dunkler, satter Schatten hinter dem Leuchten (Farbrolle `shade`) für Kontrast. Kein Dauerblitzen, keine bildschirmfüllenden Effekte.
  - **Schulen unterscheiden sich in Form und Bewegung, nicht nur in der Farbe:** Arkan = Ringe, glatte Bahnen, Bänder; Feuer = flackernde Flammen, Funken, Glut, aufsteigender Rauch; Frost = kantige Splitter, Schneeflocken, Nebel, Eisflächen; Blitz = zuckende Bögen, kurze Blitze, Funkenschlag; Krieger = Waffenspuren, Staub, Bodenrisse, Schockwellen. Spezialisierungen des Kriegers haben eigene Farbschemata (Bollwerk Stahl, Berserker Wut, Schlachtmeister Blut, Kampfrufe Gold).
  - **Phasen einer Fähigkeit:** Wirken an den Händen (passend zu den Zauber-Animationen aus #63), Ausbruch beim Auslösen, Waffenspur (Nahkampf), Flugobjekt, Treffer, Boden (einmalig), Band (Wirker → Ziel), Zone (solange eine Fläche besteht), Zustand am Träger (solange die Aura liegt). Spezialisierungs-Verwandlungen haben immer ein eigenes Set.
  - **Zustände** (Brand, Verlangsamung, Ladung, Bollwerk-Haltung, Rache, Raserei, Blutrausch, Tiefe Wunde …) entstehen außen am Körper (Körperradius) und zeigen Stapel über die Menge der Partikel; Buffs bleiben dezent (Ring an den Füßen, wenige Funken), damit fünf Spieler nicht überladen wirken.
  - **Warnflächen und Radien** (Novas, Donnerknall, Erdbeben, Zonen) werden auf den echten Spielradius skaliert (`faehigkeitswerte.csv`, z. B. `werte.radius`), bleiben auch bei „Effekte reduzieren“ vollständig und tragen eine Form (Ring mit Strichen, Zacken), nicht nur Farbe.
  - **Warnflächen von Gegnern (Stand Ticket #81, Graubox):** Kündigt ein Gegner einen Flächenangriff an (`AbilityData.warning`), liegt am Boden eine flache Fläche aus drei Teilen: Umriss in voller Größe (Ring mit Strichen, `ground_warning_ring.png`, Außenkante genau auf dem Trefferradius), ein schwacher Grund in voller Größe und eine kräftigere Füllung, die während der Vorwarnzeit (`zauberzeit`) von innen auf volle Größe wächst. Ist die Fläche voll, trifft der Angriff. Die Fläche liegt fest am Boden, nutzt keine Partikel und wird von „Effekte reduzieren“ nie gekürzt. Farbe aus dem Farbschema `warnung` in `farben.tres` (Rolle Leuchten); die Deckkraft der drei Teile steht in `warning_area.tscn`. Der Farbwert (derzeit Rot als Graubox-Platzhalter) ist **OFFEN** und wird bei der Art-Direction-Freigabe festgelegt. Kegel und Linie folgen mit #90 in derselben Formensprache.
  - **Kegel, Linie und Zielpunkt (Stand Ticket #90, Graubox):** Dieselben drei Teile (Umriss, schwacher Grund, wachsende Füllung), dieselbe Farbe und dieselben Regeln wie beim Kreis, nur mit anderer Geometrie (im Code erzeugt, kein Bild). Die Form trägt die Information, nicht die Farbe.
    - **Kegel:** Kreissektor mit der Spitze am Gegner, Länge = Trefferlänge (`werte.radius`), Öffnungswinkel aus dem Effekt (`cone_angle`, z. B. Umwerfen 90 Grad). Die Füllung wächst von der Spitze nach außen. Umriss: schmales durchgehendes Band (0,15 m) an Bogen und beiden Schenkeln; Striche wie beim Ring sind Verschönerung für später.
    - **Linie:** Rechteck ab dem Gegner, Länge = `werte.radius`, Breite aus dem Effekt (`line_width`). Die Füllung wächst vom Gegner aus entlang der Länge, die Breite bleibt. Umriss: schmales Band an allen vier Seiten.
    - **Zielpunkt:** Kreis wie oben, liegt aber dort, wo das Ziel beim Start stand, und bleibt dort.
    - Kegel und Linie zeigen in die Richtung, die beim Start festgelegt wurde, und drehen sich danach nicht mehr; der Gegner dreht sich während der Vorwarnzeit ebenfalls nicht. Die Farbe bleibt **OFFEN** (Schema `warnung`, wie beim Kreis).
  - **Blendmodi:** Leuchten, Funken und Magie mit dem Shader `vfx_add` (vormultipliziertes Alpha, `occlusion` regelt, wie stark der Hintergrund abgedunkelt wird); Rauch, Staub, Blut, Trümmer mit `vfx_mix` (gerades Alpha). Keine schwarzen Ränder: Texturen haben transparente Ränder, Import mit `fix_alpha_border`, keine Partikel ohne Alpha.
  - **Leistung:** Partikel-Obergrenze (`vfx_partikel_max`, reduziert `vfx_partikel_max_reduziert` in `spielkonstanten.csv`), kurze Lebensdauer statt Pool, Nebeneffekte (Rauch, Trümmer) als `optional` markiert. „Effekte reduzieren“ im Spielmenü: Partikelanteil `vfx_reduziert_anteil`, keine Nebeneffekte, kein Bildschirmwackeln. Bildschirmwackeln nur bei eigenen schweren Treffern und kurz (`vfx_wackeln_*`).
  - **Ablage:** Texturen `game/assets/vfx/` (`particles/`, `flipbooks/` 4×4 mit Bildrate im Namen, `noise/` kachelbar, `decals/` Draufsicht, `shaders/`), graustufig und erst zur Laufzeit eingefärbt; Bausteine `game/data/vfx/bausteine/*.tres` (`VfxLayer`), Sets je Fähigkeit/Aura `game/data/vfx/sets/*.tres` (`VfxSet`), Farben `game/data/vfx/farben.tres` (`VfxPalette`, Rollen Kern, Leuchten, Akzent, Rauch, Schatten). Zuordnung über `AbilityData.vfx` und `AuraData.vfx`. Manifeste des Texturpakets in `docs/vfx/`, Quelle in `game/assets/vfx/QUELLE.md`. Die Farbwerte sind vom Team gesetzte Startwerte und dürfen bei der Art-Direction-Freigabe angepasst werden.
- **Zauber-Animationen (Stand Ticket #63):** laufen nur im Oberkörper (ab Wirbelsäule: Brust, Hals, Kopf, Arme, Finger), Hüfte und Beine folgen weiter Stehen, Laufen oder Springen. Abläufe: Zauberzeit = Heben → Halten → Loslassen → Senken (ohne fremdes Ziel ohne Loslassen), Kanalisieren = Heben → Halten → Senken, Sofortzauber = Loslassen → Senken, Selbst-/Hilfszauber ohne fremdes Ziel = kurzes Heben → Senken, Abbruch/Unterbrechung = sofort Senken ohne Loslassen. Clips und Zeiten stehen im Animationssatz (`grundanimationen.tres`, Gruppe „Zauber“). Neue Zauber-Clips (eigene Buff-, Heil- oder Kanalisier-Animationen) müssen sich an diese Abschnitte halten, damit sie ohne Codeänderung passen.

## 10. Ikonografie und Symbole

- Neue Symbole und Piktogramme entwickeln, die zu den festgelegten Klassen, Kulturen und Materialien passen.
- Spielwelt-Symbole und Interface-Icons sollen eine gemeinsame Motivsprache teilen, aber unterschiedliche Lesbarkeitsanforderungen respektieren.
- In kleinem Format eindeutig; nicht aus WoW oder anderen Spielen übernehmen.
- Ikonische Fraktionszeichen, Klassenlogos und erkennbare Item-Designs aus Referenzspielen nicht nachzeichnen.

## 11. Technische Art-Regeln

- Godot ist die Zielengine; genaue Version und Rendering-Pipeline gemäß Projektdateien festhalten.
- Einheitliche Importvorgaben für Texturfilterung, Kompression, Alpha, Normalmaps und Animationen zentral dokumentieren, sobald der technische Stand bekannt ist.
- **Import von Modellen und Animationen (Stand Ticket #59):**
  - Jedes Modell mit Skelett und jede Animationsdatei wird beim Import per **BoneMap auf `SkeletonProfileHumanoid`** abgebildet; die Einstellung steht in der `.import`-Datei (`_subresources` → Skelettknoten → `retarget/bone_map`), nicht nur im Editor. BoneMaps liegen in `game/assets/rig/`: `humanoid_profile_bone_map.tres` für Skelette mit Profil-Knochennamen (unsere Rigs), eigene Maps für Fremdquellen (z. B. `ual_bone_map.tres`).
  - Dazu „Fix Silhouette“ einschalten, damit Animationen zwischen Modellen mit unterschiedlicher Ruhepose (A- oder T-Pose) gleich aussehen.
  - Reine Animationsdateien werden als **AnimationLibrary** importiert (ohne Root Motion; die Bewegung kommt aus dem Spielcode).
  - Modelle blicken nach glTF-Konvention nach +Z; die Drehung zur Spielfigur (-Z) steht in den Modelldaten (`CharacterModelData.yaw_offset_deg`), nicht im Modell.
  - Modelle werden nur gleichmäßig skaliert, nie verzerrt. Animationsquellen mit Lizenz und Herkunft stehen in `QUELLE.md` neben den Dateien.
- Zielplattform, Performancebudget, Kameradistanz, LOD und Asset-Auflösung aus `docs/GDD.md` übernehmen – **nicht raten**.
- Assets nach Klasse/Volk/Region und Typ konsistent benennen; Quellen und Lizenzen dokumentieren.
- Externe Referenzen nur als Inspiration; verwendete Assets müssen eigene Kreationen oder ordnungsgemäß lizenziert sein.

## 12. Verhältnis zwischen Game- und UI-Styleguide

| Thema | Zuständig |
|---|---|
| Welt, Charaktere, Völker, Klassen, Kreaturen | `GAME-STYLEGUIDE.md` |
| Rüstungsform, Tätowierungsmotive, Weltmaterialien | `GAME-STYLEGUIDE.md` |
| UI-Farbtoken, Typografie und Interaktionszustände | `UI-STYLEGUIDE.md` |
| HUD, Aktionsleisten, Charakterfenster und Tooltips | `UI-STYLEGUIDE.md` |
| Seltenheitsbedeutung und gemeinsame Farben | `UI-STYLEGUIDE.md` |
| Visuelle Integration von Gegenständen und Symbolen | Beide, mit abgestimmter Palette |

## 13. Abnahmekriterien

- [ ] Stilrichtung in Text und Referenzbildern freigegeben.
- [ ] Klare Silhouetten bei typischer Spielkamera.
- [ ] Regionale Architektur und Völker unterscheidbar.
- [ ] Klassen und Fähigkeiten in Gruppenkämpfen erkennbar.
- [ ] Items und Seltenheiten auch ohne Farbe unterscheidbar.
- [ ] Comic-Fantasy-Look durchgängig, aber keine Asset-/Icon-Kopien.
- [ ] Art-Vorgaben passen zum GDD und zu den technischen Grenzen.
- [ ] UI und Spielgrafik verwenden abgestimmte Designprinzipien.

## 14. Abstimmungsprozess

1. **Fragen:** Bis zu sechs kurze Entscheidungen zu Stimmung, Comic-Grad, Formen, Materialien, Referenzen und Effektdichte einholen; dann auf Feedback warten.
2. **Stilkonzepte:** Drei Alternativen mit Namen, kurzer Beschreibung, Beispielpalette (Hex), Materialien, Silhouettenregeln, Architektur- und Charakterrichtung ausarbeiten; dann auf Auswahl warten.
3. **Freigabe und Produktion:** Nach Auswahl diesen Styleguide konkretisieren, repräsentative Referenz- und Testassets anlegen, technische Vorgaben prüfen und erst dann verbindlich in die Asset-Pipeline übernehmen.

**Wichtig:** Dieser Styleguide ist die visuelle Leitlinie für das *Spiel*. Er ersetzt weder das Game Design Document noch den eigenständigen UI-Styleguide.
