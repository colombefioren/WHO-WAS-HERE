shader_type sky;
// A storm sky over the island: a low ceiling of rain cloud drifting with the wind, a moon
// that only shows as a pale patch where the cloud thins, a bright band low over the sea, and
// lightning that lights the cloud from inside. "dawn" turns the same sky to first light.

uniform vec3 zenith : source_color = vec3(0.012, 0.016, 0.022);
uniform vec3 horizon : source_color = vec3(0.05, 0.065, 0.075);
uniform vec3 cloud_lit : source_color = vec3(0.15, 0.17, 0.2);
uniform vec3 cloud_dark : source_color = vec3(0.012, 0.014, 0.018);
uniform vec3 moon_dir = vec3(-0.45, 0.42, -0.79);
uniform float cover : hint_range(0.0, 1.0) = 0.82;
uniform float wind = 0.010;
uniform float flash : hint_range(0.0, 4.0) = 0.0;
uniform vec3 flash_dir = vec3(0.3, 0.3, -0.9);
uniform float dawn : hint_range(0.0, 1.0) = 0.0;
uniform float exposure = 1.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	mat2 turn = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < 6; i++) {
		v += a * noise(p);
		p = turn * p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

// How thick the cloud is at a point on its ceiling.
float density(vec2 uv, float drift) {
	float body = fbm(uv * 0.55 + vec2(drift, drift * 0.4));
	float detail = fbm(uv * 2.1 - vec2(drift * 2.3, 0.0));
	return smoothstep(1.0 - cover - 0.15, 1.0 - cover + 0.35, body * 0.78 + detail * 0.32);
}

void sky() {
	vec3 dir = EYEDIR;
	float up = max(dir.y, 0.0);
	// Clouds sit on a flat ceiling, so they crowd together towards the horizon.
	vec2 uv = dir.xz / (up + 0.08) * 0.9;
	float drift = TIME * wind;
	float d = density(uv, drift);
	// Light from the moon reaches into the side of the cloud facing it: sample a step towards it.
	vec2 toward = normalize(moon_dir.xz + 1e-4) * 0.35;
	float shade = clamp(d - density(uv + toward, drift), 0.0, 1.0);
	float moon_glow = pow(max(dot(dir, normalize(moon_dir)), 0.0), 18.0);
	float moon_halo = pow(max(dot(dir, normalize(moon_dir)), 0.0), 4.0);

	vec3 night_sky = mix(horizon, zenith, pow(up, 0.45));
	vec3 dawn_sky = mix(vec3(0.62, 0.48, 0.42), vec3(0.20, 0.27, 0.36), pow(up, 0.5));
	vec3 base = mix(night_sky, dawn_sky, dawn);
	base += vec3(0.5, 0.55, 0.6) * moon_halo * 0.06 * (1.0 - dawn);

	vec3 lit = mix(cloud_lit, vec3(0.55, 0.5, 0.5), dawn);
	vec3 dark = mix(cloud_dark, vec3(0.18, 0.19, 0.22), dawn);
	vec3 cloud = mix(dark, lit, clamp(0.35 + shade * 1.6 + moon_glow * 0.8, 0.0, 1.0));
	// Thin patches let the moon through.
	vec3 col = mix(base + vec3(0.75, 0.8, 0.85) * moon_glow * 0.35 * (1.0 - d), cloud, d);

	// Lightning lights the cloud from within, strongest around where it struck.
	float near_flash = pow(max(dot(dir, normalize(flash_dir)), 0.0), 3.0);
	col += vec3(0.62, 0.68, 0.85) * flash * (0.12 + near_flash * 0.9) * (0.35 + d * 0.9);

	// The cloud ceiling fades into the haze over the sea.
	float haze = 1.0 - smoothstep(0.0, 0.22, up);
	col = mix(col, mix(horizon * 1.15, vec3(0.5, 0.45, 0.42), dawn) + vec3(0.6, 0.65, 0.8) * flash * 0.08, haze * 0.85);
	if (dir.y < 0.0) {
		col = mix(horizon, vec3(0.006, 0.009, 0.011), clamp(-dir.y * 6.0, 0.0, 1.0));
	}
	COLOR = col * exposure;
}
