shader_type spatial;
render_mode cull_disabled, depth_draw_never;

uniform sampler2D soil : source_color, filter_linear_mipmap, repeat_enable;
uniform float worn = 0.0;

float smoothed_sole(vec2 shape_p, vec2 center, vec2 radii) {
 return length((shape_p-center)/radii);
}

void fragment() {
 vec2 p = UV - 0.5;
 vec3 earth = texture(soil, UV2 * 1.6).rgb;
 // An asymmetrical worn leather boot: toe and heel, with a broken grass edge.
 float toe = smoothed_sole(p, vec2(-0.035,-0.17),vec2(0.35,0.26));
 float arch = smoothed_sole(p, vec2(0.055,0.02),vec2(0.22,0.24));
 float heel = smoothed_sole(p, vec2(0.025,0.25),vec2(0.26,0.19));
 float rim = min(toe,min(arch,heel));
 float crumb = sin(UV.x*91.0+UV.y*47.0) * sin(UV.y*79.0) * 0.07;
 float coverage = 1.0-smoothstep(0.72,1.04,rim+crumb);
 float soil_breakup = mix(0.55,0.96,smoothstep(0.12,0.59,earth.r));
 ALBEDO = earth * vec3(0.64,0.60,0.49);
 ROUGHNESS = 0.99;
 ALPHA = coverage * soil_breakup * (0.80-worn*0.31);
}
