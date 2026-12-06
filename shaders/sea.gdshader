shader_type spatial;
varying vec3 w;
void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){float a=sin(w.x*1.4+w.z*1.8+TIME*.8+sin(w.z*.4))+sin(w.z*.62+TIME*.52);ALBEDO=mix(vec3(.035,.060,.064),vec3(.20,.26,.25),smoothstep(1.58,2.,a));ROUGHNESS=.35+.12*sin(w.z);}
