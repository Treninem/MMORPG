shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_lambert, specular_disabled;
uniform sampler2D grass : source_color, filter_linear_mipmap, repeat_disable;
varying vec4 tint;
void vertex() {
 tint = COLOR;
 vec3 anchor = MODEL_MATRIX[3].xyz;
 VERTEX.x += sin(TIME * 1.65 + anchor.x * 0.39 + anchor.z * .25) * pow(1.0 - UV.y, 2.0) * .047;
}
void fragment() {
 vec4 blade = texture(grass, UV);
 ALBEDO = tint.rgb * mix(.65, 1.28, dot(blade.rgb,vec3(.35,.52,.13)));
 ALPHA = blade.a;
 ALPHA_SCISSOR_THRESHOLD = .43;
 ROUGHNESS = 1.0;
}
