// Fire as two or three flat orange shapes that flicker (style 060: effects stay flat and hard-edged).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec3 color : source_color = vec3(0.95, 0.36, 0.16);
uniform float brightness = 1.3;
uniform float flicker = 1.0;

void vertex() {
	float t = TIME * 9.0 + MODEL_MATRIX[3].x * 3.1;
	float s = 1.0 + (step(0.5, fract(t * 0.37)) * 0.12 - 0.06) * flicker;
	VERTEX.xz *= s;
	VERTEX.y *= 1.0 + (step(0.5, fract(t * 0.23 + 0.3)) * 0.18 - 0.09) * flicker;
}

void fragment() {
	ALBEDO = color * brightness;
}
