shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
void fragment(){
 vec2 uv=UV;
 float fade=smoothstep(.03,.18,uv.x)*(1.-smoothstep(.82,.97,uv.x))*smoothstep(.02,.13,uv.y)*(1.-smoothstep(.8,1.,uv.y));
 float stratus=n(vec2(uv.x*10.,uv.y*13.))*.54+n(vec2(uv.x*23.,uv.y*34.))*.17;
 float high=smoothstep(.31,.60,stratus)*(.18+.82*(1.-smoothstep(.34,.75,uv.y)));
 float low=exp(-uv.y*uv.y*93.)*.19;
 ALBEDO=mix(vec3(.24,.33,.36),vec3(.39,.46,.47),high*.61);
 ALPHA=(.43*high+low)*fade;
}
