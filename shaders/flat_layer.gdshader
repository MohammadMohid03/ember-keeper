// Layered flat-colour wilderness, at night (Docs/ArtStyle.md, style 060).
// Unshaded: every surface is two or three hard flat tones. Outside any light the tones come from the cold night pair
// (split by the moon direction); inside a light (the campfire, a brand, torches) from the warm pair (split by the
// direction to that light), with a hard edge, so the safe zone is drawn as a disc of warm colour. A banded depth ramp
// stands in for fog, and the whole ramp warms at dawn.
shader_type spatial;
render_mode unshaded, cull_back;

// Light slots: xyz the light's position, w its radius in metres (0 = off). Slot 0 is the campfire.
global uniform vec4 light_0;
global uniform vec4 light_1;
global uniform vec4 light_2;
global uniform vec4 light_3;
global uniform vec4 light_4;
global uniform vec4 light_5;
global uniform vec4 light_6;
global uniform vec4 light_7;
global uniform vec3 moon_dir;
global uniform vec3 fog_color;
global uniform float fog_near;
global uniform float fog_far;
global uniform float dawn;
global uniform float storm;
global uniform float storm_flash;

uniform vec3 night_dark : source_color = vec3(0.17, 0.12, 0.25);
uniform vec3 night_lit : source_color = vec3(0.23, 0.21, 0.38);
uniform vec3 warm_dark : source_color = vec3(0.72, 0.27, 0.16);
uniform vec3 warm_lit : source_color = vec3(0.97, 0.65, 0.19);
// Below this world height the second colour set is used (the beach under the grass); off by default.
uniform float sand_height = -1000.0;
uniform vec3 sand_night_dark : source_color = vec3(0.23, 0.16, 0.29);
uniform vec3 sand_night_lit : source_color = vec3(0.35, 0.29, 0.42);
uniform vec3 sand_warm_dark : source_color = vec3(0.85, 0.46, 0.23);
uniform vec3 sand_warm_lit : source_color = vec3(0.98, 0.85, 0.63);
// How much the depth ramp may cover this surface (1 = all the way to the mist colour).
uniform float fog_amount = 1.0;
// Swaying (trees): metres of sway at the top of the mesh.
uniform float sway = 0.0;

varying vec3 world_pos;
varying vec3 world_nrm;

void vertex() {
	if (sway > 0.0) {
		float h = max(VERTEX.y, 0.0);
		float t = TIME * 0.6 + MODEL_MATRIX[3].x * 0.37 + MODEL_MATRIX[3].z * 0.21;
		// A storm throws the trees about.
		float gust = 1.0 + storm * (1.6 + 1.2 * sin(TIME * 2.6 + MODEL_MATRIX[3].x));
		VERTEX.x += sin(t) * sway * h * 0.15 * gust;
		VERTEX.z += cos(t * 0.8) * sway * h * 0.1 * gust;
	}
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// 1 well inside the light, 0.55 on its outer band, 0 outside; hard steps, no gradient.
float lit_by(vec4 l, out vec3 dir) {
	dir = vec3(0.0, 1.0, 0.0);
	if (l.w <= 0.05) {
		return 0.0;
	}
	vec3 d = l.xyz - world_pos;
	float dist = length(vec2(d.x, d.z)) + abs(d.y) * 0.35;
	dir = normalize(d + vec3(0.0, 0.6, 0.0));
	return step(dist, l.w * 0.82) * 0.45 + step(dist, l.w) * 0.55;
}

void fragment() {
	vec3 n = normalize(world_nrm);
	bool sand = world_pos.y < sand_height;
	vec3 nd = sand ? sand_night_dark : night_dark;
	vec3 nl = sand ? sand_night_lit : night_lit;
	vec3 wd = sand ? sand_warm_dark : warm_dark;
	vec3 wl = sand ? sand_warm_lit : warm_lit;

	// Night: three hard tones from the moon.
	float m = dot(n, normalize(-moon_dir));
	float tone = m > 0.55 ? 1.0 : (m > 0.05 ? 0.5 : 0.0);
	vec3 col = mix(nd, nl, tone);

	// Lightning: the cold tones jump to a pale one, so whatever is dark stands out against them.
	col = mix(col, mix(vec3(0.09, 0.075, 0.19), vec3(0.2, 0.18, 0.36), tone), storm_flash);

	// Warm: the strongest light reaching this point.
	float best = 0.0;
	vec3 best_dir = vec3(0.0, 1.0, 0.0);
	vec3 dir;
	float v;
	v = lit_by(light_0, dir); if (v > best) { best = v; best_dir = dir; }
	v = lit_by(light_1, dir); if (v > best) { best = v; best_dir = dir; }
	v = lit_by(light_2, dir); if (v > best) { best = v; best_dir = dir; }
	v = lit_by(light_3, dir); if (v > best) { best = v; best_dir = dir; }
	v = lit_by(light_4, dir); if (v > best) { best = v; best_dir = dir; }
	v = lit_by(light_5, dir); if (v > best) { best = v; best_dir = dir; }
	v = lit_by(light_6, dir); if (v > best) { best = v; best_dir = dir; }
	v = lit_by(light_7, dir); if (v > best) { best = v; best_dir = dir; }
	if (best > 0.0) {
		float w = dot(n, best_dir) > 0.25 ? 1.0 : 0.0;
		vec3 warm = mix(wd, wl, w);
		// The outer band is the warm dark tone pulled toward the night colour: a second hard ring.
		vec3 band = mix(col, wd, 0.75);
		col = best > 0.9 ? warm : band;
	}

	// Dawn: the cold ramp warms.
	col = mix(col, col * vec3(1.35, 1.1, 0.95) + vec3(0.2, 0.12, 0.08), dawn * (1.0 - best * 0.5));

	// Depth ramp in bands (in place of fog).
	float depth = -VERTEX.z;
	float f = clamp((depth - fog_near) / max(fog_far - fog_near, 0.01), 0.0, 1.0);
	f = floor(f * 5.0) / 5.0;
	col = mix(col, mix(fog_color, vec3(0.24, 0.2, 0.4), storm_flash), f * fog_amount);
	ALBEDO = col;
}
