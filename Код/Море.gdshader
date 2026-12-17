shader_type spatial;
#include "res://Код/МорскойКонтур.gdshaderinc"
render_mode cull_disabled, diffuse_burley;
varying vec3 world_p;
void vertex(){world_p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){
 vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
 return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);
}
void fragment(){
 vec2 q=world_p.xz;
 float offshore=coast_distance(q);
 if(offshore<0.) discard;
 float depth=4.1*smoothstep(0.,18.,offshore)+6.9*smoothstep(20.,100.,offshore);
 vec3 shallow=vec3(.225,.285,.238), tide=vec3(.087,.205,.194), deep=vec3(.073,.151,.185);
 vec3 wet=mix(mix(shallow,tide,smoothstep(0.,2.4,depth)),deep,smoothstep(1.,31.,offshore));
 vec2 adrift=vec2(q.x*.094,q.y*.31+TIME*.085);
 float swell=n(adrift+vec2(n(adrift*.43)*1.7,0.));
 float breaks=n(vec2(q.x*.25,q.y*.85+TIME*.27)+n(adrift*.8)*1.2);
 float sparkle=smoothstep(.79,.94,breaks)*smoothstep(.22,.62,swell)*.057;
 float wash=(1.-smoothstep(.20,1.35,depth))*smoothstep(.21,.88,n(vec2(q.x*.74,q.y*2.+TIME*.28)))*.21;
 float wave=smoothstep(.64,.82,sin(q.y*.69+TIME*.56+n(q*.091)*3.)*.5+.5)*(1.-smoothstep(5.,29.,offshore))*n(q*.34)*.058;
 ALBEDO=wet+(swell-.5)*.055+sparkle+wash+wave;
 ROUGHNESS=.52;
 SPECULAR=.27;
}
