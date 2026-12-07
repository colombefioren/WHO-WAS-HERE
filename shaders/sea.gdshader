shader_type spatial;
render_mode cull_disabled;

varying vec2 coast;
varying float crest;
varying vec3 sea_normal;

void swell(vec2 p, vec2 dir, float wavelength, float amplitude, float phase, inout vec3 offset, inout vec2 slope, inout float compression) {
	float k = TAU / wavelength;
	float a = dot(dir, p) * k - sqrt(9.81 * k) * TIME + phase;
	offset.xz += .68 * amplitude * cos(a) * dir;
	offset.y += amplitude * sin(a);
	slope += dir * k * amplitude * cos(a);
	compression += k * amplitude * sin(a);
}

void vertex() {
	// The inner grid resolves the near shore. The outer rings stretch into the fog.
	vec2 p = VERTEX.xz;
	p += sign(p) * pow(max(abs(p) - 66.0, vec2(0.0)) / 54.0, vec2(2.0)) * 520.0;
	VERTEX.xz = p;
	coast = p + MODEL_MATRIX[3].xz;
	vec3 surface = vec3(0.);
	vec2 slope = vec2(0.);
	float pinch = 0.;
	swell(coast, vec2(-.97,.24), 18.6, .58, .7, surface, slope, pinch);
	swell(coast, vec2(-.78,-.626), 11.1, .30, 2.1, surface, slope, pinch);
	swell(coast, vec2(.31,.951), 6.7, .13, 3.8, surface, slope, pinch);
	swell(coast, vec2(-.99,.14), 4.1, .092, .1, surface, slope, pinch);
	VERTEX += surface;
	sea_normal = normalize(vec3(-slope.x, 1. - .68 * pinch, -slope.y));
	crest = pinch;
}

float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7))) * 43758.5453); }
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
void fragment(){
	vec2 drift = coast + vec2(TIME*.53,-TIME*.19);
	float gust = noise2(drift*.48);
	float distance_fade = 1. - smoothstep(18.,135.,-VERTEX.z);
	vec2 ripple = vec2(cos(drift.x*4.2 + coast.y*1.7 + 4.*gust),sin(drift.y*3.4-drift.x*2.7+gust));
	vec3 n = normalize(sea_normal + vec3(ripple.x,0.,ripple.y) * (.045 + .048*gust) * distance_fade);
	NORMAL = normalize(mat3(VIEW_MATRIX) * n);
	float fleck = noise2(drift * vec2(1.1,2.9))*.55+noise2(drift*4.2)*.31+gust*.14;
	float shoal = max(1.-smoothstep(2.,6.8,length((coast-vec2(18.,4.))*vec2(.73,1.))),1.-smoothstep(2.,6.4,length(coast-vec2(27.,9.))));
	float froth = smoothstep(.37,.54,crest + (fleck-.51)*.78 + shoal*.37);
	vec2 eddy = vec2(noise2(drift*.77),noise2(drift*.91+8.))*1.3;
	float bubbles = noise2(drift*9.2 + eddy*6.)*.63 + noise2(drift*20. + eddy*3.)*.37;
	float lace = 1. - smoothstep(.07,.23,abs(bubbles-.47));
	float grain = noise2(drift * vec2(5.7, 3.2) + gust * 2.);
	float windrows = noise2(drift * vec2(.9, 4.6) + gust * 1.7);
	froth *= mix(1., .28 + .72 * lace, distance_fade) * mix(.48, 1., grain);
	float wake = shoal * smoothstep(.63,.83,windrows) * (.15 + .85*lace);
	vec3 depth = mix(vec3(.016,.050,.059),vec3(.067,.136,.140), clamp(.40+crest*.84+gust*.21,0.,1.));
	depth += (.030 * (grain-.44) + .040 * (windrows-.40)) * distance_fade;
	ALBEDO = mix(depth,vec3(.50,.60,.56),max(froth,wake));
	ROUGHNESS = mix(.17 + gust*.09,.64,froth);
	SPECULAR = .48;
}
