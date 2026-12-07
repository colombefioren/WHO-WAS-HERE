shader_type spatial;
render_mode cull_disabled;
uniform sampler2D cloth_map : source_color, repeat_enable;
uniform float phase;
void vertex() {
	float loose = UV.y;
	VERTEX.z += loose * (0.095 * sin(UV.x * 16.0 + phase) + 0.026 * sin(TIME * 0.62 + UV.y * 4.0 + phase));
	VERTEX.y -= 0.07 * sin(UV.x * 3.14159);
}
void fragment() {
	vec3 weave = texture(cloth_map, UV * 0.65).rgb;
	ALBEDO = mix(vec3(0.26, 0.31, 0.27), vec3(0.65, 0.60, 0.45), weave.r);
	ROUGHNESS = 0.96;
	BACKLIGHT = vec3(0.29, 0.23, 0.14);
}
