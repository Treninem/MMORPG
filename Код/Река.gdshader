shader_type spatial;
#include "res://Код/МорскойКонтур.gdshaderinc"
render_mode cull_disabled, diffuse_burley;
varying vec3 world_p;
uniform bool mouth=false;
void vertex(){world_p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){
 vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
 return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);
}
void fragment(){
 vec2 q=world_p.xz;
 float d=UV.y;
 vec3 shoal=vec3(.243,.284,.221);
 vec3 green=vec3(.101,.205,.189);
 vec3 deep=vec3(.052,.125,.150);
 vec3 shade=mix(mix(shoal,green,smoothstep(.02,.63,d)),deep,smoothstep(.56,2.1,d));
 vec2 flow=vec2(q.x*.64,q.y*.19-TIME*.17);
 float mottling=n(flow*.6)+.45*n(flow*2.9+vec2(1.7,-TIME*.1));
 float r=n(vec2(q.x*.42,q.y*1.52-TIME*.6)+n(flow*.82)*3.1);
 float glints=smoothstep(.68,.87,r)*(.18+.82*n(flow*2.4))*.105;
 float foam=(1.-smoothstep(.0,.13,d))*smoothstep(.46,.79,n(vec2(q.x*4.,q.y*2.4-TIME*.54)))*.21;
 vec3 river_color=shade+(mottling-.73)*.066+glints+foam;
 float join=mouth?smoothstep(82.,112.,q.y):0.;
 vec2 flow2=vec2(q.x*.094,q.y*.31+TIME*.085);
 float swell=n(flow2+vec2(n(flow2*.43)*1.7,0.));
 float breaks=n(vec2(q.x*.25,q.y*.85+TIME*.27)+n(flow2*.8)*1.2);
 float sparkle=smoothstep(.79,.94,breaks)*smoothstep(.22,.62,swell)*.057;
 float distance_from_coast=max(0.,coast_distance(q));
 vec3 salt=mix(mix(vec3(.225,.285,.238),vec3(.087,.205,.194),smoothstep(0.,2.4,d)),vec3(.073,.151,.185),smoothstep(1.,31.,distance_from_coast));
 ALBEDO=mix(river_color,salt+(swell-.5)*.055+sparkle,join);
 ROUGHNESS=.53;
 SPECULAR=.26;
}
