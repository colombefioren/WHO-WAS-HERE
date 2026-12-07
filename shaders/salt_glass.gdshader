shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
uniform float opacity = 0.22;
varying vec3 point;
void vertex(){point=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
 vec2 uv=UV;
 float run=sin(uv.x*142.+2.2*sin(uv.y*7.3+uv.x*17.));
 float rivulet=smoothstep(.93,.999,run)*(.5+.5*sin(uv.y*18.+TIME*.65));
 float rim=pow(1.-abs(dot(NORMAL,VIEW)),2.);
 ALBEDO=mix(vec3(.24,.34,.32),vec3(.72,.82,.78),rim*.6+rivulet*.26);
 ROUGHNESS=.18+rivulet*.22;
 METALLIC=.12;
 ALPHA=opacity*(.45+rim+rivulet*.7);
}
