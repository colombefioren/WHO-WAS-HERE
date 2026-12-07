shader_type canvas_item;
// Behind every menu: the world blurred and pushed into the dark, grain crawling over it,
// and a weak light that occasionally falters.
uniform sampler2D view : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float depth = .72;
uniform float blur = 2.6;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 p = UV - .5;
	vec3 col = textureLod(view, SCREEN_UV, blur).rgb;
	float lum = dot(col, vec3(.27, .60, .13));
	col = mix(vec3(lum) * vec3(.86, .97, .95), col, .25);
	// A failing supply: mostly steady, now and then a short sag.
	float tick = floor(TIME * 7.);
	float sag = step(.93, hash(vec2(tick, 3.1))) * .35;
	float vignette = smoothstep(.95, .18, length(p * vec2(1.1, 1.35)));
	col *= (1. - depth) * vignette * (1. - sag) + .015;
	col += (hash(floor(FRAGCOORD.xy * .5) + floor(TIME * 16.)) - .5) * .05;
	COLOR = vec4(max(col, 0.), 1.);
}
