shader_type spatial;
render_mode cull_disabled;
uniform sampler2D dirt:source_color,repeat_enable;
uniform sampler2D paving:source_color,repeat_enable;
void vertex(){
 VERTEX.y+=UV2.y*.012;
}
void fragment(){
 vec3 earth=texture(dirt,UV/4.).rgb;
 float d=abs(UV2.x-.5)*2.;
 ALBEDO=mix(earth*.6,texture(paving,UV/4.).rgb*.72,max(UV2.y, (1.-smoothstep(25.,33.,distance(UV,vec2(42.,-192.)))))*(1.-smoothstep(.62,1.,d)));
 ALPHA=1.-smoothstep(.62,1.,d+(earth.r-.36)*.24);
 ROUGHNESS=1.;
}
