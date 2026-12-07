shader_type canvas_item;
// The in-game lens: a heavy vignette that slowly breathes and crushed cold shadows.
// No grain or fringing: the picture stays clean so nothing crawls over the scene.
uniform sampler2D view : hint_screen_texture, repeat_disable, filter_linear;
uniform float observer = 0.0;
uniform float dread = 1.0;

void fragment() {
	vec2 p = UV - .5;
	vec3 col = texture(view, SCREEN_UV).rgb;
	float lum = dot(col, vec3(.27, .60, .13));
	col = mix(col, vec3(lum * .83, lum, lum * .91), observer * .90);
	// Shadows drift toward a cold green-black; highlights stay bone.
	vec3 cold = vec3(.86, .97, .97);
	col *= mix(cold, vec3(1.), smoothstep(.05, .45, lum));
	float contrast = mix(1.12, 1.19, observer);
	col = (col - .26) * contrast + .26;
	float breath = .5 + .5 * sin(TIME * .55);
	float vignette = 1. - (.46 + .05 * breath * dread) * smoothstep(.12, .62, length(p * vec2(1.05, 1.25)));
	col *= vignette;
	col *= 1. - observer * .065 * (.5 + .5 * cos(FRAGCOORD.y * 3.14159));
	COLOR = vec4(max(col, 0.), 1.);
}
