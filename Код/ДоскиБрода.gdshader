shader_type spatial;
render_mode diffuse_burley;
uniform vec3 tint : source_color=vec3(.39,.30,.21);
varying vec3 world_p;
void vertex(){world_p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
float h(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float n(vec2 p){
 vec2 i=floor(p), f=fract(p);
 f=f*f*(3.-2.*f);
 return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);
}
void fragment(){
 vec3 grain=vec3(n(vec2(world_p.x*46.,world_p.z*.9)), n(vec2(world_p.x*41.,world_p.z*2.2)),n(vec2(world_p.x*20.,world_p.z*.52)));
 ALBEDO=tint*(.73+.26*grain.r+.17*grain.g+.13*grain.b);
 ROUGHNESS=.94;
}
