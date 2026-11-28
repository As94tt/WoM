# Quelle: VFX-Texturen (Ticket #77)

- **Herkunft:** Texturpaket „WoM — Shared VFX Texture Pack for Mage & Warrior“, Version 1.0 (67 PNG).
- **Erstellung:** prozedural eigens für WoM erzeugt (Generator: `art-source/VFX/tools/generate_vfx.py`), ohne Bestandteile aus anderen Spielen oder fremden Schriften.
- **Lizenz/Nutzung:** frei zur Nutzung und Veränderung als Teil von WoM (laut README des Pakets, siehe `art-source/VFX/README.md`).
- **Format:** graustufiges RGBA (8 Bit, sRGB), quadratisch 64/128/256/512 px, transparenter Rand; Flipbooks als ein 512-px-Blatt mit 4×4 Bildern (zeilenweise, Bildrate im Dateinamen); Rauschmuster deckend und nahtlos kachelbar.
- **Einfärbung:** nur zur Laufzeit über `data/vfx/farben.tres` (keine Schulfarben in den Bildern).

## Ordner

| Ordner | Inhalt | Import |
|---|---|---|
| `particles/` | 36 Partikelformen | verlustfrei, Mipmaps, gerades Alpha (`fix_alpha_border`) |
| `flipbooks/` | 15 Animationen (4×4) | verlustfrei, Mipmaps; Raster und Bildrate liest `VfxLayer` aus dem Namen |
| `noise/` | 3 Rauschmuster | verlustfrei, Mipmaps; Wiederholung im Shader (`repeat_enable`) |
| `decals/` | 13 Bodenmarkierungen (Draufsicht) | verlustfrei, Mipmaps; als `Decal` projiziert |
| `shaders/` | `vfx_add.gdshader` (leuchtend, additiv), `vfx_mix.gdshader` (Rauch/Staub/Blut), `vfx_common.gdshaderinc` | – |

Manifeste und Integrationshinweise des Pakets liegen in `docs/vfx/`, Vorschaubilder in `art-source/VFX/previews/`.
