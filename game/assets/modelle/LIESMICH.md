# Eingangsordner für eigene Modelle (Ticket #162)

Hier abgelegte `.glb`-Dateien erscheinen im Bau-Modus (F12, Werkzeug „Assets“)
in der Liste „Neue Modelle“, solange noch keine Wrapper-Szene unter
`assets/welt/` auf sie verweist.

1. `.glb` hierher kopieren.
2. Das Godot-Editor-Fenster kurz anklicken, damit Godot das Modell einliest
   (es entsteht `<datei>.glb.import`). Ohne Import bleibt „Anlegen“ gesperrt.
3. Im Spiel (Editor-Start, ohne Sitzung) Bau-Modus öffnen, Werkzeug „Assets“,
   Modell wählen, Name, Kategorie, Kollision und „Auf den Boden setzen“
   einstellen, „Anlegen“.

Die `.glb` bleibt hier liegen; die Wrapper-Szene unter `assets/welt/<kategorie>/`
verweist auf sie. `.glb`-Dateien laufen über Git LFS.
