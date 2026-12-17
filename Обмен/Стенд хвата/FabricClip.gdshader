shader_type spatial;
render_mode cull_disabled;
uniform sampler2D fabric : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D cuts : filter_nearest, repeat_disable;
varying vec3 world_pos;

void vertex() {
    world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

bool covered(vec3 p, int row) {
    vec3 lo = texelFetch(cuts, ivec2(0, row), 0).xyz;
    vec3 hi = texelFetch(cuts, ivec2(1, row), 0).xyz;
    if (any(lessThan(p, lo)) || any(greaterThan(p, hi))) return false;
    for (int i = 2; i < 28; i++) {
        vec4 plane = texelFetch(cuts, ivec2(i, row), 0);
        if (dot(p, plane.xyz) > plane.w) return false;
    }
    return true;
}

void fragment() {
    for (int i = 0; i < textureSize(cuts, 0).y; i++) {
        if (covered(world_pos, i)) discard;
    }
    ALBEDO = texture(fabric, UV).rgb;
}
