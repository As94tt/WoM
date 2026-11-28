# Godot integration notes — WoM VFX

The pack is renderer-agnostic. Exact scene/shader code depends on the Godot version and the existing project; inspect `project.godot` rather than assuming.

## Texture groups and expected use

| Group | Example | Typical use | Notes |
|---|---|---|---|
| `particles/` | `spark_soft.png` | 2D/3D particle quad, beam/glow sprite | R/G/B are equal; tint using scene/material color |
| `flipbooks/` | `flame_loop_4x4_16fps.png` | Animated particle quad | 4 columns, 4 rows, 16 frames, row-major; 128 px/frame |
| `noise/` | `cloud_noise_tile.png` | UV distortion, opacity modulation | Opaque 512²; enable *repeat* on sample, not transparency |
| `decals/` | `ground_warning_ring.png` | Top-down footprint plane / projected indicator | White-on-transparent; top view, centered and circular |

## Flipbooks

- One sheet contains **all** frames. Do not extract and store frames separately.
- 512 × 512 total, 4×4 cells of exactly 128 × 128 pixels each.
- Frames numbered `0..15` in **row-major order**: top-left to top-right, then next row.
- For `*_loop_*`: loop playback; last frame matches first frame.
- For `*_burst_*`, `slash_swipe`, `chain_snap`, `blood_spray`, `ground_wave`, `ice_burst`: play once, then free or hide emitter.
- Respect the `fps` from each filename; do not assume they all use the same rate.
- For `Sprite2D`, cell selection can be driven via `hframes=4`, `vframes=4`, and `frame` 0..15. 3D billboard/particle materials require equivalent atlas UV logic.

```gdscript
# Illustration only: a Sprite2D that already uses a 4x4 atlas.
# Godot version/project may require adapting type names and scene paths.
@onready var effect_sprite: Sprite2D = $EffectSprite

func show_flipbook_frame(frame_index: int) -> void:
    effect_sprite.hframes = 4
    effect_sprite.vframes = 4
    effect_sprite.frame = clampi(frame_index, 0, 15)
```

## Runtime tinting

The texture color is **white/gray only** by design. Apply colors from the existing theme/class/element systems; examples, **not authoritative palette tokens**:

- Arcane: violet
- Fire: orange
- Frost: icy blue
- Lightning: cool blue / violet
- Physical / Warrior: neutral steel, warm impact, or spec-tinted

Keep identical component sprites where only specialization visuals differ (Flammensprung, Frostschritt, Blitzsprung, etc). Avoid building a separately colored PNG for each school.

**Blend modes:** for bright sparks/glows additive blending can be appropriate; for smoke/dust use alpha blending. Grayscale RGB is not premultiplied; import/shader settings should preserve straight alpha.

## Ground markers

- Use a mesh or decal projection oriented horizontally (top-down art). In 3D, test depth fighting and scale in the real world scene.
- The center of the PNG corresponds to the center of the target position.
- Markings indicate *gameplay radii* only after the scene scales them to the ability radius. Pixels themselves do not encode meters.
- `ground_warning_ring` and other warning markers must remain readable for color-blind users: preserve ring/tick/shape signals.
- Do not change damage radii or attack timings to match a graphic.

## Noise maps

- R/G/B equal; alpha is **255 everywhere**; this is intentional.
- For shaders use repeating UVs. First/last rows and columns are matched exactly, including wrap-blended boundaries.
- `cloud_noise_tile`: wisps, smoke, diffuse opacity.
- `cellular_noise_tile`: shield breakup, magic, lightning irregularity.
- `streak_noise_tile`: flame, motion trails, directional distortion.

## Recipes and ability logic

`ability_vfx_manifest.json` contains one object per user-supplied ability/variant with arrays:

- `cast`: charge/start visuals
- `projectile`: travel visuals (empty for no projectile)
- `impact`: hit/burst visuals
- `persistent`: aura, DoT or maintained status visuals
- `ground`: top-down area decals (empty if no ground effect)
- `noise`: optional shader modulation
- `implementation_notes_de`: behavior that belongs in game code

Several effects share visuals deliberately; not every gameplay ability needs a unique texture. Not all arrays must be spawned at every cast. Keep particle counts modest for multiplayer readability.

### Required gameplay gates (not encoded in pixels)

- Warrior Shield Bash requires shield; otherwise ability button disabled and error `Benötigt einen Schild`.
- Warrior Revenge/Vergeltung is only usable in the 5-second proc window after dodge/parry/block.
- Warrior Execute/Hinrichten only when the target is below 20% HP; bonus rage is implemented in code.
- Fire Brand (max 5) stacks/refreshes and some casts detonate it.
- Frost slow does not stack; stronger slows supersede weaker.
- Lightning Charge stacks to 5, lasts 8 s, and is consumed for Thunder Strike's bonus and cleave.
- Warrior Frenzy stacks to 5 and activates Bloodlust for 8 s; Warrior Deep Wound stacks to 3 and lasts 12 s.

## Testing recommendations

Test at 1920×1080 and scaled HUD, 3D world player camera, under dim and bright environments; both normal and minimum VFX settings. Test collision/targeting separately from art.
