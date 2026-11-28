# WoM — Shared VFX Texture Pack for Mage & Warrior

**Version:** 1.0 · **Assets:** 67 PNG textures · **Ability mappings:** 60 (Mage 28, Warrior 32) · **Extra state mappings:** 8

This pack contains **neutral, grayscale source textures** that Godot can tint at runtime and combine into effects. It is **not** a collection of 60 pre-rendered ability animations. Individual abilities are composed from shared particle forms, flipbooks, noise patterns and ground decals. The gameplay/scene code determines movement, size, timing, damage, debuffs and final coloring.

The pack follows the supplied export rules:

- PNG **RGBA, 8 bits per channel**, an embedded **sRGB ICC profile**.
- Pixel values **R = G = B**; the complete outside area is fully transparent on particle, flipbook and decal assets.
- Square, power-of-two textures of **64, 128, 256 or 512 px** only.
- Each non-noise texture has at least a **3 px fully transparent outer margin**; each animated frame has **4 px**.
- Noise patterns are the only **fully opaque** images, seamless/tileable on both axes.
- Animated sequences are **one 512×512 PNG per animation**, in a **4×4 grid of 128×128 cells**, read **row-major**, with the declared FPS encoded in the filename.
- Loops have matching start/end frames to avoid a jump. Non-looping bursts begin and end close to transparent.
- **No embedded gold borders, text or class color.** Those are handled by the HUD and materials/shaders at runtime.

## Layout

```text
WoM_VFX_Textures/
├── game/assets/vfx/
│   ├── particles/      36 reusable shapes (64 / 128 / 256 px)
│   ├── flipbooks/      15 animations (512 px; 4×4 frames)
│   ├── noise/           3 opaque seamless 512 px noise maps
│   └── decals/         13 top-down 256 / 512 px ground markers
├── docs/
│   ├── ability_vfx_manifest.json     exact 60 ability mappings
│   ├── ability_vfx_manifest.csv      same as a table
│   ├── status_vfx_manifest.json      8 class mechanic overlays/states
│   ├── texture_index.json           all 67 assets with properties
│   ├── GODOT_INTEGRATION.md         import, shaders and effect notes
│   ├── CLAUDE_HANDOFF.md            implementation checklist
│   ├── validation_report.json       automated technical checks
│   └── reference_ability_manifests/ original earlier icon-mapping metadata
├── previews/             PNG contact sheets only; not game assets
└── tools/generate_vfx.py regenerates every file offline from the source manifests
```

## Class coverage

**Mage / Magier:** 7 base Arcane spells and all 7 transformations each for Fire, Frost and Lightning (**28 recipes**). Includes status visuals for **Brand**, **Verlangsamung** and **Ladung**. Arcane baseline is violet, Fire orange, Frost cyan/blue, Lightning blue-violet **only when Godot tints the neutral graphics**.

**Warrior / Krieger:** 8 basic abilities and all 8 variants in **Bollwerk**, **Berserker** and **Schlachtmeister** (**32 recipes**). Unchanged abilities reuse a recipe. Includes **Bollwerk-Haltung**, **Rache/Vergeltung**, **Raserei**, **Blutrausch** and **Tiefe Wunde** visuals. All warrior sprites are grayscale; metallic/physical effect colors are set in game materials.

## How to integrate

1. Copy only `game/assets/vfx` into the matching Godot project path.
2. Read `docs/GODOT_INTEGRATION.md` and `docs/CLAUDE_HANDOFF.md`.
3. Read `docs/ability_vfx_manifest.json` for each spell's recommended **cast, projectile, impact, persistent, ground and noise** components.
4. Bind these textures to reusable VFX scenes and runtime tinting. Never treat this metadata as a replacement for the game's ability logic.
5. Test a **48 px HUD preview** and a real **3D in-world effect** to verify scale, contrast, sorting and blend modes.
6. Turn off extra particles and screen shake at low-VFX settings; preserve gameplay-readable telegraphs.

### Important distinction

The previously generated **Mage/Warrior skill icon ZIPs** are separate **UI icon assets**. This ZIP contains **effect textures**, not those colorful action bar icons. The `ui_icon_path` fields exist only to help Claude match the same ability.

All artwork in this VFX pack was procedurally created specifically for this request and has no dependency on copied game IP or third-party fonts. The PNG textures are intended to be used and modified as part of WoM.
