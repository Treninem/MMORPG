shader_type spatial;
uniform bool crypt;
uniform bool river=false;
uniform sampler2D grass : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dirt : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D paving : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool has_road_mask=false;
uniform sampler2D road_mask : repeat_disable, filter_linear_mipmap;
uniform vec2 road_origin;
uniform vec2 road_size=vec2(1.0);
varying float slope;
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
  float w=(8.5+2.4*sin((z+120.)*.076)+1.4*cos(z*.16)+smoothstep(-59.,25.,z)*37.)*(.25+.75*smoothstep(-300.,-235.,z))*(1.-smoothstep(42.,90.,z));
  float s=abs(UV.x-cx)-w;
  float edge=smoothstep(-301.,-273.,z)*(1.-smoothstep(61.,89.,z))*(1.-smoothstep(2.0,7.5,s+sin(z*1.73)*.63));
  vec3 clay=mix(earth*vec3(.85,.89,.76),texture(rock,UV/3.5).rgb*vec3(.63,.65,.53),.31);
  vec3 sand=mix(earth*vec3(1.11,1.08,.88),texture(rock,UV/3.5).rgb*vec3(.91,.90,.70),.26);
  ground=mix(ground,mix(clay,sand,smoothstep(-56.,7.,z)),edge*.88);
 }
 vec2 road_uv=(UV-road_origin)/road_size;
 if(!crypt && has_road_mask && all(greaterThanEqual(road_uv,vec2(0.0))) && all(lessThanEqual(road_uv,vec2(1.0)))){
  vec2 surface_mask=texture(road_mask,road_uv).rg;
  float road_edge=smoothstep(.08,.92,surface_mask.r);
  float cobbles=smoothstep(.12,.95,surface_mask.g);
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
