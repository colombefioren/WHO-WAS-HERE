shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
varying float amount;
void vertex() {
 float offset=INSTANCE_CUSTOM.r*12.;
 VERTEX.y+=6.-mod(TIME*(6.+INSTANCE_CUSTOM.g*2.)+offset,12.);
 VERTEX.x+=.1*VERTEX.y;
 amount=.13+.2*INSTANCE_CUSTOM.b;
}
void fragment(){ALBEDO=vec3(.51,.65,.66);ALPHA=amount;}
