shader_type spatial;
uniform bool crypt;
uniform bool river=false;
uniform bool sea=false;
uniform sampler2D grass : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dirt : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D paving : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool has_road_mask=false;
uniform sampler2D road_mask : repeat_disable, filter_linear_mipmap;
uniform vec2 road_origin;
uniform vec2 road_size=vec2(1.0);
varying float slope;
float shore_hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float shore_noise(vec2 p){
 vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
 return mix(mix(shore_hash(i),shore_hash(i+vec2(1,0)),f.x),mix(shore_hash(i+vec2(0,1)),shore_hash(i+vec2(1,1)),f.x),f.y);
}
void vertex(){ slope=1.0-NORMAL.y; }
uniform vec2 eye;
uniform float limits[360];
void fragment(){
 if(crypt){
  vec2 rel=UV-eye;
  int i=int(mod(round(degrees(atan(rel.y,rel.x)))+360.,360.));
  if(length(rel)>limits[i]) discard;
 }
 vec3 turf=texture(grass,UV/9.).rgb*vec3(.42,.64,.48);
 vec3 earth=texture(dirt,UV/4.).rgb*.62;
 vec3 stone=texture(paving,UV/4.).rgb*.62;
 vec3 ground=mix(turf,texture(rock,UV/6.).rgb,smoothstep(.04,.19,slope));
 if(river){
  float z=UV.y;
  float cx=156.+sin((z+124.)*.051)*7.+sin((z+124.)*.021)*9.+smoothstep(-52.,10.,z)*25.;
  float w=(8.5+2.4*sin((z+120.)*.076)+1.4*cos(z*.16)+smoothstep(-59.,25.,z)*37.)*(.25+.75*smoothstep(-300.,-235.,z))*(1.-smoothstep(sea?107.:42.,sea?126.:90.,z));
  float s=abs(UV.x-cx)-w;
  float edge=smoothstep(-301.,-273.,z)*(1.-smoothstep(sea?104.:61.,sea?124.:89.,z))*(1.-smoothstep(2.0,7.5,s+sin(z*1.73)*.63));
  vec3 clay=mix(earth*vec3(.85,.89,.76),texture(rock,UV/3.5).rgb*vec3(.63,.65,.53),.31);
  vec3 sand=mix(earth*vec3(1.11,1.08,.88),texture(rock,UV/3.5).rgb*vec3(.91,.90,.70),.26);
  ground=mix(ground,mix(clay,sand,smoothstep(-56.,7.,z)),edge*.88);
 }
 if(sea && UV.x>83. && UV.y>84.){
  float x=UV.x;
  float coast=116.+sin((x-250.)*.039)*8.+sin((x-250.)*.013)*10.+pow(1.-smoothstep(84.,162.,x),2.)*233.;
  float off=UV.y-coast;
  float dunes=8.*(shore_noise(UV*.17)-.5)+3.*(shore_noise(UV*.67)-.5);
  float dune=smoothstep(-18.,-3.,off+dunes);
  vec3 sand=texture(dirt,UV/3.2).rgb*vec3(.91,.83,.68);
  sand*=.9+.20*shore_noise(UV*.21)+.085*shore_noise(UV*.94);
  vec3 wet=texture(rock,UV/4.2).rgb*vec3(.56,.51,.41);
  ground=mix(ground,mix(sand,wet,smoothstep(-2.,6.,off)),dune*.97);
 }
 vec2 road_uv=(UV-road_origin)/road_size;
 if(!crypt && has_road_mask && all(greaterThanEqual(road_uv,vec2(0.0))) && all(lessThanEqual(road_uv,vec2(1.0)))){
  vec2 surface_mask=texture(road_mask,road_uv).rg;
  float road_edge=smoothstep(.08,.92,surface_mask.r);
  float cobbles=smoothstep(.12,.95,surface_mask.g);
  // At the authored (0,0) start only, worn soil disperses into the training clearing.
  if(abs(UV.x)<4.0 && UV.y>-4.0 && UV.y<4.2){
   float edge_grass=shore_noise(UV*1.35);
   float path_tail=1.0-smoothstep(-3.2,1.65,UV.y+(edge_grass-.5)*1.8);
   float worn_patches=(1.0-smoothstep(.22,2.4,abs(UV.x+.24*sin(UV.y*1.2))))
      *smoothstep(.26,.69,edge_grass)*smoothstep(-2.2,-.55,UV.y)
      *(1.0-smoothstep(.3,4.0,UV.y))*.34;
   road_edge=max(road_edge*path_tail,worn_patches);
  }
  ground=mix(ground,mix(earth,stone,cobbles),road_edge);
 }
 vec3 crypt_stone=stone;
 if(crypt){
  // Foot traffic polishes the existing central cobbles near the entrance.
  float entry=smoothstep(1.0,7.0,UV.y);
  float tread=1.0-smoothstep(0.9,1.9,abs(UV.x));
  vec3 cool_edge=vec3(0.85,0.89,0.96);
  vec3 worn_center=vec3(1.18,1.11,1.01);
  crypt_stone*=mix(vec3(1.0),mix(cool_edge,worn_center,tread),entry);
 }
 ALBEDO=crypt?crypt_stone:ground;
 ROUGHNESS=1.;
}
