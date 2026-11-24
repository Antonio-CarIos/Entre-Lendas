shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform float saturation = 1.0;
void fragment() {
	vec4 sample_color = texture(screen_texture, SCREEN_UV);
	float grey = dot(sample_color.rgb, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(mix(vec3(grey), sample_color.rgb, saturation), sample_color.a);
}
