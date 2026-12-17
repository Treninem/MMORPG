shader_type spatial;
render_mode cull_disabled, depth_draw_never;

uniform sampler2D soil : source_color, filter_linear_mipmap, repeat_enable;

void fragment() {
 float ends = smoothstep(0.01, 0.17, UV.y) * (1.0-smoothstep(0.83,1.0,UV.y));
 float edge = smoothstep(0.0,0.3,UV.x) * (1.0-smoothstep(0.7,1.0,UV.x));
 vec3 dirt = texture(soil, UV2).rgb;
 float irregular = mix(0.55,0.94,smoothstep(0.18,0.66,dirt.r)) * mix(0.75,1.0,sin(UV.y*57.4)*0.5+0.5);
 ALBEDO = dirt * vec3(0.71,0.72,0.64);
 ROUGHNESS = 0.98;
 ALPHA = ends * edge * irregular * 0.59;
}
