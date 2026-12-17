shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, specular_disabled;
uniform sampler2D pattern : source_color, filter_linear_mipmap;
void fragment() {
 vec4 atlas=texture(pattern,UV);
 float v=max(atlas.r,max(atlas.g,atlas.b));
 ALBEDO=mix(vec3(.066,.081,.235),vec3(.23,.32,.72),v);
 ALPHA=atlas.a;
 ALPHA_SCISSOR_THRESHOLD=.43;
 ROUGHNESS=.9;
}
