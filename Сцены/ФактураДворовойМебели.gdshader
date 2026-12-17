shader_type spatial;
render_mode cull_disabled;
uniform sampler2D wood : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D stone : source_color, filter_linear_mipmap, repeat_enable;
uniform bool is_bench = false;
varying vec3 model_pos;
varying vec3 model_nrm;
void vertex() {
    model_pos = VERTEX;
    model_nrm = NORMAL;
}
void fragment() {
    vec3 n = abs(normalize(model_nrm));
    vec3 p = model_pos * vec3(1.45, 1.45, 0.9);
    vec3 side = texture(wood, p.zy).rgb * n.x;
    vec3 top = texture(wood, p.xz).rgb * n.y;
    vec3 end = texture(wood, p.xy).rgb * n.z;
    vec3 grain = (side + top + end) / max(n.x + n.y + n.z, 0.001);
    // The source's four fixed UV swatches separate legs, braces, apron and cap boards.
    vec3 frame = vec3(0.35, 0.23, 0.14);
    vec3 cap_boards = vec3(0.46, 0.34, 0.24);
    float cap = 1.0 - step(0.022, abs(UV.y - 0.825));
    ALBEDO = grain * mix(frame, cap_boards, cap);
    if (is_bench) {
        // Bench's atlas separates board faces from the carved feet at U=0.969.
        vec3 rock = (texture(stone, p.zy).rgb * n.x + texture(stone, p.xz).rgb * n.y + texture(stone, p.xy).rgb * n.z) / max(n.x + n.y + n.z, 0.001);
        ALBEDO = mix(grain * cap_boards, rock * vec3(0.35, 0.32, 0.28), step(0.6, UV.x));
    }
    ROUGHNESS = 0.94;
}
