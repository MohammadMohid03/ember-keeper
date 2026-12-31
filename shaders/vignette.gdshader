// The hurt flash: a hard-edged plum frame around the screen (flat, no soft gradient).
shader_type canvas_item;

uniform float strength = 0.0;
uniform vec4 tint : source_color = vec4(0.48, 0.18, 0.35, 1.0);

void fragment() {
	vec2 d = abs(UV - 0.5) * 2.0;
	float edge = max(d.x * 0.9, d.y);
	float band = step(1.0 - 0.22 * strength, edge) * 0.75 + step(1.0 - 0.1 * strength, edge) * 0.25;
	COLOR = vec4(tint.rgb, band * strength);
}
