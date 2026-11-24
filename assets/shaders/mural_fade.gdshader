shader_type canvas_item;
void fragment() {
	vec4 paint = texture(TEXTURE, UV);
	float grey = dot(paint.rgb, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(mix(mix(vec3(grey), paint.rgb, 0.25), vec3(0.86, 0.80, 0.69), 0.25), paint.a);
}
