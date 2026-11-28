// Leuchtende Zaubereffekte (Ticket #77): additiv, unbeleuchtet, schreibt keine
// Tiefe. Für Funken, Glühen, Magie, Blitze, Ringe.
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://assets/vfx/shaders/vfx_common.gdshaderinc"

void fragment() {
	vec4 t = texture(tex, UV);
	vec4 c = COLOR * tint;
	// Heller Kern wird weiß („leuchtend“), Ränder behalten die Schulfarbe.
	vec3 rgb = mix(c.rgb, vec3(1.0), clamp(pow(t.r, 3.0) * hot_core, 0.0, 1.0));
	ALBEDO = rgb * t.r * brightness;
	ALPHA = clamp(t.a * c.a * vfx_noise() * vfx_soft(SCREEN_UV, VERTEX, INV_PROJECTION_MATRIX), 0.0, 1.0);
}
