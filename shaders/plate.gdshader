shader_type canvas_item;
uniform sampler2D view : hint_screen_texture, repeat_disable, filter_linear;
uniform float observer = 0.0;
void fragment() {
 vec3 col=texture(view,SCREEN_UV).rgb;
 vec2 p=UV-.5;
 float vignette=1.-.34*smoothstep(.17,.71,length(p));
 float lum=dot(col,vec3(.27,.60,.13));
 col=mix(col,vec3(lum*.83,lum,lum*.91),observer*.90);
 float contrast=mix(1.09,1.19,observer);
 col=(col-.29)*contrast+.29;
 float noise=fract(sin(dot(floor(FRAGCOORD.xy)+floor(TIME*9.),vec2(12.9898,78.233)))*43758.5453)-.5;
 col=col*vignette+(noise*.014)*(1.+observer*1.2);
 col*=1.-observer*.065*(.5+.5*cos(FRAGCOORD.y*3.14159));
 COLOR=vec4(col,1.);
}
