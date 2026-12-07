shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
// Scanned surfaces projected in world space, then aged the way a damp coastal building
// ages: dirt and rising damp along the foot of every wall, water streaks running down,
// soot on ceilings, trodden grime and standing wet patches on floors, and a slow drift
// in tone (plus a second, larger sampling of the scan) so the texture never visibly repeats.

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_map : hint_roughness_r, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float metres = 2.5;
uniform float normal_strength = 0.8;
uniform float roughness = 0.85;
uniform float metallic = 0.0;
uniform float grime = 1.0;
uniform float damp = 1.0;

varying vec3 wpos;
varying vec3 wnrm;
varying vec3 tri_w;

float hash31(vec3 p) {
	p = fract(p * .1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3. - 2. * f);
	return mix(
		mix(mix(hash31(i), hash31(i + vec3(1, 0, 0)), f.x), mix(hash31(i + vec3(0, 1, 0)), hash31(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash31(i + vec3(0, 0, 1)), hash31(i + vec3(1, 0, 1)), f.x), mix(hash31(i + vec3(0, 1, 1)), hash31(i + vec3(1)), f.x), f.y),
		f.z);
}

float fbm(vec3 p) {
	return .5 * vnoise(p) + .3 * vnoise(p * 2.03 + 7.1) + .2 * vnoise(p * 4.11 + 3.7);
}

vec4 tri(sampler2D t, vec3 p, vec3 w) {
	return texture(t, p.xy) * w.z + texture(t, p.xz) * w.y + texture(t, p.zy * vec2(-1., 1.)) * w.x;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	wnrm = normalize(mat3(MODEL_MATRIX) * NORMAL);
	// The same tangent frame Godot's own triplanar materials use.
	TANGENT = normalize(vec3(0., 0., -1.) * abs(NORMAL.x) + vec3(1., 0., 0.) * abs(NORMAL.y) + vec3(1., 0., 0.) * abs(NORMAL.z));
	BINORMAL = normalize(vec3(0., 1., 0.) * abs(NORMAL.x) + vec3(0., 0., -1.) * abs(NORMAL.y) + vec3(0., 1., 0.) * abs(NORMAL.z));
	tri_w = pow(abs(wnrm), vec3(6.));
	tri_w /= dot(tri_w, vec3(1.));
}

void fragment() {
	vec3 flip = vec3(1., -1., 1.);
	vec3 p = wpos * flip / metres;
	vec3 p2 = wpos * flip / (metres * 2.37) + vec3(.37, .11, .73);
	float swap = smoothstep(.38, .72, fbm(wpos * .42)) * .6;
	vec3 base = mix(tri(albedo_map, p, tri_w).rgb, tri(albedo_map, p2, tri_w).rgb, swap) * tint.rgb;
	vec3 nm = mix(tri(normal_map, p, tri_w).rgb, tri(normal_map, p2, tri_w).rgb, swap);
	float r = mix(tri(rough_map, p, tri_w).r, tri(rough_map, p2, tri_w).r, swap);

	// Tone drifts over metres: bleached in one place, stained in the next.
	base *= mix(.78, 1.12, fbm(wpos * .23 + 11.));
	base = mix(base, base * vec3(1.04, .96, .84), smoothstep(.5, .9, fbm(wpos * .61 + 4.)) * .6);

	float up = wnrm.y;
	float wall = 1. - abs(up);
	float h = wpos.y;
	float low = 1. - smoothstep(.05, .35, h);
	// Dirt and rising damp along the foot of walls and furniture, uneven in height.
	float tide = .45 + .75 * fbm(vec3(wpos.x, 0., wpos.z) * 1.3);
	float foot = (1. - smoothstep(0., tide, h)) * wall * grime;
	// Water that ran down from the roof and window sills.
	float streak = smoothstep(.55, .9, fbm(vec3(wpos.x * 4.1, wpos.y * .09, wpos.z * 4.1))) * wall * damp;
	streak *= smoothstep(.2, 1.6, h);
	// Floors: trodden grime and standing water.
	float ground = smoothstep(.6, .9, up) * low;
	float puddle = smoothstep(.66, .76, fbm(vec3(wpos.x, 0., wpos.z) * .55 + 2.)) * ground * damp;
	float trodden = fbm(wpos * 1.7) * ground * grime;
	// Ceilings and the undersides of things collect soot.
	float soot = smoothstep(.6, .95, -up) * (.4 + .6 * fbm(wpos * .8)) * grime;

	base = mix(base, base * .5 + vec3(.24, .21, .17) * .15, foot * .7);
	base *= 1. - streak * .32;
	base *= 1. - trodden * .2;
	base *= 1. - soot * .35;
	base *= 1. - puddle * .4;

	ALBEDO = base;
	NORMAL_MAP = mix(nm, vec3(.5, .5, 1.), puddle * .85);
	NORMAL_MAP_DEPTH = normal_strength;
	ROUGHNESS = clamp(r * roughness + foot * .1 - streak * .25 - puddle * .9, .09, 1.);
	METALLIC = metallic * (1. - foot * .5);
}
