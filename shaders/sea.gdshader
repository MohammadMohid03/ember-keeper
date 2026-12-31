// The sea around the island: flat bands of colour by depth, slow swell, a hard foam line where it meets the shore,
// and the warm colour of a light where one reaches the water.
shader_type spatial;
render_mode unshaded, cull_back;

global uniform vec4 light_0;
global uniform vec3 fog_color;
global uniform float fog_near;
global uniform float fog_far;
global uniform float dawn;
global uniform float storm;
global uniform float storm_flash;

uniform vec3 deep : source_color = vec3(0.07, 0.10, 0.20);
uniform vec3 swell : source_color = vec3(0.11, 0.20, 0.29);
uniform vec3 foam : source_color = vec3(0.55, 0.50, 0.66);
uniform vec3 warm : source_color = vec3(0.85, 0.40, 0.20);
// Distance from the island's centre where the shore foam sits (the coast is uneven, the foam is a hint).
uniform float shore_radius = 44.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(world_pos.x * 0.15 + TIME * 0.7) * 0.08 + cos(world_pos.z * 0.12 + TIME * 0.5) * 0.08;
}

void fragment() {
	float w = sin(world_pos.x * 0.35 + TIME * 0.6) * cos(world_pos.z * 0.3 - TIME * 0.4);
	vec3 col = w > 0.55 ? swell : deep;
	float r = length(world_pos.xz);
	float shore = abs(r - shore_radius + sin(atan(world_pos.z, world_pos.x) * 7.0 + TIME * 0.5) * 1.2);
	col = mix(col, foam, step(shore, 0.5) * 0.8);
	if (light_0.w > 0.05 && distance(world_pos.xz, light_0.xz) < light_0.w) {
		col = mix(col, warm, 0.5);
	}
	col = mix(col, col * vec3(1.6, 1.2, 1.0) + vec3(0.15, 0.1, 0.05), dawn);
	col = mix(col, vec3(0.1, 0.12, 0.26), storm_flash);
	float depth = -VERTEX.z;
	float f = clamp((depth - fog_near) / max(fog_far - fog_near, 0.01), 0.0, 1.0);
	f = floor(f * 5.0) / 5.0;
	ALBEDO = mix(col, mix(fog_color, vec3(0.24, 0.2, 0.4), storm_flash), f);
}
