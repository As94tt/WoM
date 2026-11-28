// Leuchtende Zaubereffekte (Ticket #77): vormultipliziertes Alpha, unbeleuchtet,
// schreibt keine Tiefe. occlusion = 0 wirkt rein additiv (Leuchten auf dunklem
// Grund), höhere Werte dunkeln den Hintergrund dahinter ab, damit die
// Schulfarbe auch vor hellem Boden und Himmel lesbar bleibt.
shader_type spatial;
render_mode blend_premul_alpha, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://assets/vfx/shaders/vfx_common.gdshaderinc"

uniform float occlusion = 0.6;
// Weiche Ränder etwas kräftiger, damit die Farbe auch halbtransparent satt wirkt.
uniform float alpha_gain = 1.5;

void fragment() {
	vec4 t = texture(tex, UV);
	vec4 c = COLOR * tint;
	float a = clamp(t.a * alpha_gain * c.a * vfx_noise() * vfx_soft(SCREEN_UV, VERTEX, INV_PROJECTION_MATRIX), 0.0, 1.0);
	// Heller Kern wird weiß („leuchtend“), Ränder behalten die Schulfarbe.
	vec3 rgb = mix(c.rgb, vec3(1.0), clamp(pow(t.r, 3.0) * hot_core, 0.0, 1.0));
	ALBEDO = rgb * mix(0.35, 1.0, t.r) * brightness * a;
	ALPHA = a * occlusion;
}
