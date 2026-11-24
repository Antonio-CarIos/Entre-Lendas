shader_type canvas_item;
render_mode unshaded;

uniform float strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 centered = UV * 2.0 - 1.0;
	float edge = smoothstep(0.28, 1.15, length(centered));
	COLOR = vec4(vec3(0.035, 0.04, 0.055), edge * strength * 0.86);
}
