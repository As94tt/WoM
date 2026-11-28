// Gemeinsamer Teil der VFX-Shader (Ticket #77). Graustufige Texturen aus
// game/assets/vfx/ werden mit der Partikel- bzw. Instanzfarbe eingefärbt.
// Billboard, Ausrichtung entlang der Flugrichtung, Flipbook (4×4, zeilenweise),
// Rauschen (Wiederholung) und weiches Ausblenden an Geometrie.

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
// 0 = keins (flach bzw. vom Code ausgerichtet), 1 = zur Kamera, 2 = entlang Y (Flugrichtung)
uniform int billboard_mode = 1;
uniform int h_frames = 1;
uniform int v_frames = 1;
uniform bool anim_loop = false;
// Ohne Partikel (Band): Bildrate des Flipbooks über die Zeit.
uniform float frame_fps = 0.0;
uniform bool use_particle_anim = true;
uniform float texture_rotation = 0.0;
uniform float brightness = 1.5;
uniform float hot_core = 0.35;
uniform float noise_strength = 0.0;
uniform float noise_scale = 1.0;
uniform vec2 noise_scroll = vec2(0.0, -0.6);
uniform float soft_distance = 0.35;
// Farbe für Nicht-Partikel (Band); Partikel bringen ihre Farbe als COLOR mit.
instance uniform vec4 tint : source_color = vec4(1.0);
// Effekte an Einheiten: so weit (Meter) zur Kamera gezogen, damit sie nicht im
// Körper verschwinden.
instance uniform float camera_pull = 0.0;

varying float v_age;
varying vec2 v_noise_uv;

void vertex() {
	if (billboard_mode == 1) {
		mat4 mat_world = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]),
				normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
		mat_world = mat_world * mat4(vec4(cos(INSTANCE_CUSTOM.x), -sin(INSTANCE_CUSTOM.x), 0.0, 0.0),
				vec4(sin(INSTANCE_CUSTOM.x), cos(INSTANCE_CUSTOM.x), 0.0, 0.0),
				vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
		MODELVIEW_MATRIX = VIEW_MATRIX * mat_world;
		MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
				vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
				vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
		MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	} else if (billboard_mode == 2) {
		vec3 pos = MODEL_MATRIX[3].xyz;
		vec3 y_axis = MODEL_MATRIX[1].xyz;
		vec3 to_cam = normalize(INV_VIEW_MATRIX[3].xyz - pos);
		vec3 side = cross(y_axis, to_cam);
		if (length(side) < 0.0001) {
			side = INV_VIEW_MATRIX[0].xyz;
		}
		vec3 x_axis = normalize(side) * length(MODEL_MATRIX[0].xyz);
		vec3 z_axis = normalize(cross(x_axis, y_axis));
		mat4 mat_world = mat4(vec4(x_axis, 0.0), vec4(y_axis, 0.0), vec4(z_axis, 0.0), vec4(pos, 1.0));
		MODELVIEW_MATRIX = VIEW_MATRIX * mat_world;
		MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	}
	if (billboard_mode != 0 && camera_pull > 0.0) {
		MODELVIEW_MATRIX[3].z += camera_pull;
	}
	vec2 uv = UV;
	if (texture_rotation != 0.0) {
		float a = radians(texture_rotation);
		uv = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * (uv - 0.5) + 0.5;
	}
	float seed = float(INSTANCE_ID);
	v_noise_uv = UV * noise_scale + vec2(fract(seed * 0.618) * 7.31, fract(seed * 0.381) * 3.17);
	float total = float(h_frames * v_frames);
	if (total > 1.0) {
		float frame;
		if (use_particle_anim) {
			frame = floor(INSTANCE_CUSTOM.z * total);
		} else {
			frame = floor(TIME * frame_fps);
		}
		frame = anim_loop || !use_particle_anim ? mod(frame, total) : clamp(frame, 0.0, total - 1.0);
		float h = float(h_frames);
		float v = float(v_frames);
		uv = clamp(uv, vec2(0.0), vec2(1.0)) / vec2(h, v);
		uv += vec2(mod(frame, h) / h, floor((frame + 0.5) / h) / v);
	}
	UV = uv;
	v_age = use_particle_anim ? INSTANCE_CUSTOM.y : 0.0;
}

float vfx_soft(vec2 screen_uv, vec3 vertex, mat4 inv_proj) {
	if (soft_distance <= 0.0) {
		return 1.0;
	}
	float depth = textureLod(depth_tex, screen_uv, 0.0).r;
	vec4 world = inv_proj * vec4(screen_uv * 2.0 - 1.0, depth, 1.0);
	world.xyz /= world.w;
	return clamp(1.0 - smoothstep(world.z + soft_distance, world.z, vertex.z), 0.0, 1.0);
}

float vfx_noise() {
	if (noise_strength <= 0.0) {
		return 1.0;
	}
	float n = texture(noise_tex, v_noise_uv + TIME * noise_scroll).r;
	// Flackern bzw. Auflösen: mit dem Alter frisst das Rauschen mehr weg.
	float edge = v_age * noise_strength;
	return mix(1.0, smoothstep(edge, edge + 0.25, n) * (0.55 + n), noise_strength);
}
