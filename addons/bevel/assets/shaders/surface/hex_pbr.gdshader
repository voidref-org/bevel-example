shader_type spatial;

#include "res://addons/bevel/assets/shaders/includes/hex_tiling.gdshaderinc"

uniform sampler2D albedo_texture : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_texture : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float roughness : hint_range(0.0, 1.0) = 1.0;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;

void fragment() {
    BevelHexSample tiles = bevel_hex_sample(
        UV,
        dFdx(UV),
        dFdy(UV),
        true
    );
    vec3 orm = bevel_hex_texture(orm_texture, tiles, false).rgb;

    ALBEDO = bevel_hex_texture(albedo_texture, tiles, false).rgb * tint.rgb;
    NORMAL_MAP = bevel_hex_texture(normal_texture, tiles, true).rgb;
    AO = orm.r;
    ROUGHNESS = orm.g * roughness;
    METALLIC = orm.b * metallic;
}
