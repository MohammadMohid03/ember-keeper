// The sky is the top of the night ramp: mist at the horizon, deep plum overhead, a few hard stars and a low moon.
// At dawn the ramp warms toward orange and pale yellow.
shader_type sky;

global uniform vec3 moon_dir;
global uniform float dawn;
global uniform float storm;
global uniform float storm_flash;

uniform vec3 zenith : source_color = vec3(0.07, 0.04, 0.13);
uniform vec3 mid : source_color = vec3(0.17, 0.10, 0.27);
uniform vec3 horizon : source_color = vec3(0.30, 0.17, 0.34);
uniform vec3 dawn_zenith : source_color = vec3(0.30, 0.18, 0.36);
uniform vec3 dawn_mid : source_color = vec3(0.95, 0.36, 0.17);
uniform vec3 dawn_horizon : source_color = vec3(0.98, 0.85, 0.63);
uniform vec3 moon_color : source_color = vec3(0.98, 0.90, 0.72);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void sky() {
	float y = EYEDIR.y;
	// Hard bands, not a smooth gradient.
	vec3 n = y > 0.32 ? zenith : (y > 0.1 ? mid : horizon);
	vec3 d = y > 0.32 ? dawn_zenith : (y > 0.1 ? dawn_mid : dawn_horizon);
	vec3 col = mix(n, d, dawn);
	// Stars: a fixed grid of cells on the sky dome, one star in a few of them.
	if (y > 0.12) {
		vec2 uv = vec2(atan(EYEDIR.x, EYEDIR.z) * 40.0, y * 60.0);
		vec2 cell = floor(uv);
		float h = hash(cell);
		vec2 pos = fract(uv) - vec2(hash(cell + 3.1), hash(cell + 7.7));
		float star = step(0.93, h) * step(length(pos), 0.06);
		col = mix(col, vec3(0.98, 0.92, 0.80), star * (1.0 - dawn) * (1.0 - storm));
	}
	// The moon: a hard disc.
	float m = dot(EYEDIR, normalize(-moon_dir));
	col = mix(col, moon_color * 1.4, step(0.9985, m) * (1.0 - dawn * 0.7));
	col = mix(col, mix(n, moon_color, 0.25), step(0.995, m) * step(m, 0.9985) * 0.6);
	// Storm cloud: the moon and the bands sink under a flat dark lid; lightning lights it from inside.
	float lid = step(0.18 + 0.05 * sin(atan(EYEDIR.x, EYEDIR.z) * 9.0 + TIME * 0.25), y);
	col = mix(col, mix(vec3(0.036, 0.022, 0.06), vec3(0.012, 0.008, 0.024), lid), storm * 0.85 * (1.0 - dawn * 0.6));
	col = mix(col, mix(vec3(0.3, 0.24, 0.46), vec3(0.17, 0.13, 0.31), lid), storm_flash);
	COLOR = col;
}
