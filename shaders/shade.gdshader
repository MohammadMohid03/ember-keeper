// The shadow creatures: one near-black with a hard violet rim toward the camera's edge, so their silhouettes read
// against the plum night. They never take the warm colour; at the edge of a light they flicker thin.
shader_type spatial;
render_mode unshaded, cull_back;

global uniform vec3 fog_color;
global uniform float fog_near;
global uniform float fog_far;

uniform vec3 body : source_color = vec3(0.07, 0.04, 0.11);
uniform vec3 rim : source_color = vec3(0.36, 0.20, 0.46);
uniform float fade = 1.0;

void fragment() {
	float r = 1.0 - abs(dot(NORMAL, VIEW));
	vec3 col = r > 0.62 ? rim : body;
	float depth = -VERTEX.z;
	float f = clamp((depth - fog_near) / max(fog_far - fog_near, 0.01), 0.0, 1.0);
	f = floor(f * 5.0) / 5.0;
	col = mix(col, fog_color, f * 0.7);
	// A dither cut-out when fading (a scare, dawn): hard pixels, no blending.
	float d = fract(sin(dot(floor(FRAGCOORD.xy * 0.5), vec2(12.9898, 78.233))) * 43758.5453);
	if (d > fade) {
		discard;
	}
	ALBEDO = col;
}
