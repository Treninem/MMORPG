shader_type spatial;
render_mode cull_disabled;
uniform vec4 tint : source_color;
uniform sampler2D diffuse_map : source_color, hint_default_white, filter_linear_mipmap;
uniform sampler2D surface_map : hint_default_white, filter_linear_mipmap;
uniform sampler2D detail : hint_normal, filter_linear_mipmap;
uniform float metal;
uniform float rough;
uniform float strength;
uniform vec4 glow : source_color;
uniform float energy;
uniform bool nearest_filter;

void fragment() {
    vec2 uv = UV;
    if (nearest_filter) {
        vec2 size = vec2(textureSize(diffuse_map, 0));
        uv = (floor(uv * size) + 0.5) / size;
    }
    ALBEDO = tint.rgb * texture(diffuse_map, uv).rgb;
    vec4 surface = texture(surface_map, uv);
    METALLIC = metal * surface.b;
    ROUGHNESS = rough * surface.g;
    NORMAL_MAP = texture(detail, UV).rgb;
    NORMAL_MAP_DEPTH = strength;
    EMISSION = glow.rgb * energy;
}
