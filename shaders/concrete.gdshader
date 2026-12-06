shader_type spatial;
uniform vec4 pigment : source_color = vec4(0.3,0.33,0.32,1.0);
uniform sampler2D patina : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float wetness = 0.0;
uniform bool floor_tiles = false;
varying vec3 world;
varying vec3 normal_world;
float hash31(vec3 p){p=fract(p*.1031);p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z);}
float grain(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(mix(hash31(i),hash31(i+vec3(1,0,0)),f.x),mix(hash31(i+vec3(0,1,0)),hash31(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash31(i+vec3(0,0,1)),hash31(i+vec3(1,0,1)),f.x),mix(hash31(i+vec3(0,1,1)),hash31(i+vec3(1)),f.x),f.y),f.z);}
void vertex(){normal_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
 float stains=grain(world*vec3(2.8,.18,2.8));float pores=grain(world*24.0);
 float seam=1.0;
 if(floor_tiles){vec2 g=abs(fract(world.xz/1.2+.5)-.5);seam=mix(.56,1.,smoothstep(.003,.012,min(g.x,g.y)));}
 else{seam=mix(.79,1.,smoothstep(.004,.023,abs(fract(world.y/.78+.5)-.5)));}
 vec2 uv=abs(normal_world.y)>.7 ? world.xz*.21 : vec2(abs(normal_world.x)>.7?world.z:world.x,-world.y)*.235;
 float relief=dot(texture(patina,uv).rgb,vec3(.24,.66,.1));
 float dirt=smoothstep(-.35,1.5,world.y);
 ALBEDO=pigment.rgb*(.44+1.95*relief+.25*stains+.13*pores)*seam*mix(.76,1.,max(dirt,float(floor_tiles)));
 NORMAL_MAP=vec3(.5+(dFdx(relief)*.35),.5+(dFdy(relief)*.35),1.);
 ROUGHNESS=clamp(.91-wetness*.68*grain(world*1.5),.16,.96);
}
