// The opening of a scene: night outside a growing circle, with two flat rims of firelight.
shader_type canvas_item;

uniform float reach = 0.0;
uniform float aspect = 1.78;

void fragment() {
	vec2 d = (UV - 0.5) * vec2(aspect, 1.0);
	float r = length(d);
	vec3 col = vec3(0.949, 0.361, 0.165);
	col = mix(col, vec3(0.969, 0.647, 0.192), step(r, reach + 0.03));
	col = mix(col, vec3(0.07, 0.045, 0.11), step(reach + 0.07, r));
	COLOR = vec4(col, step(reach, r));
}
