# Claude integration handoff — VFX texture pack

**Goal:** Add neutral VFX textures for all previously defined Mage and Warrior abilities without overwriting UI icons or changing game mechanics.

## Ordered checklist

1. Inspect `project.godot`, existing VFX scenes, shaders, particle materials, class data, and ability IDs. Verify actual Godot version and renderer. **Do not replace existing gameplay scripts blindly.**
2. Copy `game/assets/vfx/` to the same path in the game repository. Retain English snake_case names and folder structure.
3. Parse `docs/ability_vfx_manifest.json` (60 entries) and `docs/status_vfx_manifest.json` (8 entries). Use `ui_icon_path` and original metadata only as mapping aids; don't copy icon assets from this pack (they aren't included).
4. Create a small reusable effect system for emitter primitives: `cast`, `projectile`, `impact`, `persistent`, `ground`. Bind multiple textures where a recipe suggests layers. Keep radius, lifetime, particle counts, movement direction and spawning in game data/code.
5. Assign school tint at **runtime** from existing game color/style tokens. No colored sprite duplication.
6. Read FPS and grid size from texture index or names; animate 4×4 sheets in row-major order.
7. Set repeat sampling only for noise, and correct alpha blending for soft particles. Confirm opaque-noise exception.
8. Test one representative ability per family (Mage: Missile, Touch, Impact, Shield, Step, Nova, Bind; Warrior: Strike, Taunt, Shield Bash, Shout, Charge, Smash, Thunder Clap, Last Stand), then cover every specialization.
9. Verify shield-requirement UI, proc triggers, DoT/stack displays, movement and warning-area scale are handled by **gameplay code** and unaffected by VFX.
10. Capture screenshots or a short in-engine QA report for approval. List any deviations and do not silently invent mechanics.

## Technical invariants

- 67 grayscale RGBA PNG files in `game/assets/vfx`.
- Power-of-two square resolutions (64, 128, 256, 512 px only).
- sRGB ICC profile included in **every** PNG.
- Transparent outer margin and per-frame transparent bleed margin.
- 15 animated sheets are all 4×4 with 16 cells; loops have identical first and last frame.
- 3 opaque noise maps with matching tile boundaries.
- `docs/validation_report.json` contains automated preflight results.

## Intentional limitations

- These are **texture resources**, not completed Godot scenes, shaders or emitted gameplay effects.
- The original UI ability icons are not part of this ZIP; use the separate Mage and Warrior icon archives for buttons.
- No unique flipbook for every cast; 60 recipes intentionally reuse the 67 texture sources.
- The VFX preview contact sheets have dark backgrounds for inspection only. The game textures are transparent except noise.

## Do not

- Bake gold UI frames into effect textures.
- Include black or colored backgrounds in actual particle/ground textures.
- Bake school colors into PNGs.
- Export GIF/MP4 or separate frame folders.
- Alter ability ranges, stun durations, debuff stack rules or cooldowns based on animation.
