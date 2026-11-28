// Deckende Zaubereffekte (Ticket #77): normale Alpha-Mischung (gerades Alpha),
// unbeleuchtet. Für Rauch, Staub, Blut, Trümmer.
shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://assets/vfx/shaders/vfx_common.gdshaderinc"

void fragment() {
	vec4 t = texture(tex, UV);
	vec4 c = COLOR * tint;
	ALBEDO = c.rgb * mix(0.55, 1.0, t.r) * brightness;
	ALPHA = clamp(t.a * c.a * vfx_noise() * vfx_soft(SCREEN_UV, VERTEX, INV_PROJECTION_MATRIX), 0.0, 1.0);
}
