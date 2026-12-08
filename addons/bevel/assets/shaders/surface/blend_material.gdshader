shader_type spatial;

#include "res://addons/bevel/assets/shaders/includes/hex_tiling.gdshaderinc"
#include "res://addons/bevel/assets/shaders/includes/paint_blending.gdshaderinc"

const int BLEND_SMOOTH = 0;
const int BLEND_HEIGHT = 1;
const int BLEND_THRESHOLD = 3;

uniform int blend_type = 0;
uniform float blend_width = 0.2;
uniform vec4 mask_transitions[6];

// Reserve texture units for the Compatibility renderer's lighting and shadow maps.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
uniform sampler2DArray blend_albedo : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2DArray blend_normal : repeat_enable, filter_linear_mipmap;
uniform sampler2DArray blend_orm : repeat_enable, filter_linear_mipmap;
uniform sampler2DArray blend_transition : repeat_enable, filter_linear_mipmap;
#endif

// Layer 1: color, normal, occlusion/roughness/metallic, and transitions.
uniform vec4 layer_1_tint : source_color = vec4(1.0);
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
uniform sampler2D layer_1_albedo : source_color, hint_default_white, repeat_enable;
uniform sampler2D layer_1_normal : hint_normal, repeat_enable;
uniform sampler2D layer_1_orm : hint_default_white, repeat_enable;
uniform sampler2D layer_1_height : hint_default_white, repeat_enable;
uniform sampler2D layer_1_mask : hint_default_white, repeat_enable;
#endif
uniform float layer_1_scale = 1.0;
uniform vec2 layer_1_density_scale = vec2(1.0);
uniform bool layer_1_hex_tiling = false;
uniform float layer_1_roughness = 1.0;
uniform float layer_1_metallic = 0.0;

// Layer 2: color, normal, occlusion/roughness/metallic, and transitions.
uniform vec4 layer_2_tint : source_color = vec4(1.0);
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
uniform sampler2D layer_2_albedo : source_color, hint_default_white, repeat_enable;
uniform sampler2D layer_2_normal : hint_normal, repeat_enable;
uniform sampler2D layer_2_orm : hint_default_white, repeat_enable;
uniform sampler2D layer_2_height : hint_default_white, repeat_enable;
uniform sampler2D layer_2_mask : hint_default_white, repeat_enable;
#endif
uniform float layer_2_scale = 1.0;
uniform vec2 layer_2_density_scale = vec2(1.0);
uniform bool layer_2_hex_tiling = false;
uniform float layer_2_roughness = 1.0;
uniform float layer_2_metallic = 0.0;

// Layer 3: color, normal, occlusion/roughness/metallic, and transitions.
uniform vec4 layer_3_tint : source_color = vec4(1.0);
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
uniform sampler2D layer_3_albedo : source_color, hint_default_white, repeat_enable;
uniform sampler2D layer_3_normal : hint_normal, repeat_enable;
uniform sampler2D layer_3_orm : hint_default_white, repeat_enable;
uniform sampler2D layer_3_height : hint_default_white, repeat_enable;
uniform sampler2D layer_3_mask : hint_default_white, repeat_enable;
#endif
uniform float layer_3_scale = 1.0;
uniform vec2 layer_3_density_scale = vec2(1.0);
uniform bool layer_3_hex_tiling = false;
uniform float layer_3_roughness = 1.0;
uniform float layer_3_metallic = 0.0;

// Layer 4: color, normal, occlusion/roughness/metallic, and transitions.
uniform vec4 layer_4_tint : source_color = vec4(1.0);
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
uniform sampler2D layer_4_albedo : source_color, hint_default_white, repeat_enable;
uniform sampler2D layer_4_normal : hint_normal, repeat_enable;
uniform sampler2D layer_4_orm : hint_default_white, repeat_enable;
uniform sampler2D layer_4_height : hint_default_white, repeat_enable;
uniform sampler2D layer_4_mask : hint_default_white, repeat_enable;
#endif
uniform float layer_4_scale = 1.0;
uniform vec2 layer_4_density_scale = vec2(1.0);
uniform bool layer_4_hex_tiling = false;
uniform float layer_4_roughness = 1.0;
uniform float layer_4_metallic = 0.0;

struct LayerSample {
    vec3 albedo;
    vec3 orm;
    vec3 normal;
};

BevelHexSample prepare_layer_uv(
    vec2 uv,
    vec2 density_scale,
    float scale,
    bool hex_tiling
) {
    vec2 scaled_uv = uv * density_scale * scale;

    return bevel_hex_sample(
        scaled_uv,
        dFdx(scaled_uv),
        dFdy(scaled_uv),
        hex_tiling
    );
}

#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
vec3 sample_layer_texture(
    sampler2DArray image,
    BevelHexSample tiles,
    bool normal_map,
    float layer
) {
    if (!tiles.enabled) {
        return textureGrad(
            image,
            vec3(tiles.uv, layer),
            tiles.dx,
            tiles.dy
        ).rgb;
    }

    vec4 result = vec4(0.0);

    for (int i = 0; i < 3; i++) {
        mat2 rotation = tiles.rotations[i];
        vec4 value = textureGrad(
            image,
            vec3(tiles.coordinates[i], layer),
            rotation * tiles.dx,
            rotation * tiles.dy
        );
        result += bevel_hex_weighted_value(
            value,
            rotation,
            tiles.weights[i],
            normal_map
        );
    }

    return result.rgb;
}

#define LAYER_TEXTURE_ARGUMENTS float layer
#define LAYER_ALBEDO sample_layer_texture(blend_albedo, tiles, false, layer)
#define LAYER_ORM sample_layer_texture(blend_orm, tiles, false, layer)
#define LAYER_NORMAL sample_layer_texture(blend_normal, tiles, true, layer)
#else
#define LAYER_TEXTURE_ARGUMENTS sampler2D albedo, sampler2D orm, sampler2D normal
#define LAYER_ALBEDO bevel_hex_texture(albedo, tiles, false).rgb
#define LAYER_ORM bevel_hex_texture(orm, tiles, false).rgb
#define LAYER_NORMAL bevel_hex_texture(normal, tiles, true).rgb

float sample_transition(sampler2D image, BevelHexSample tiles) {
    return bevel_hex_texture(image, tiles, false).r;
}
#endif

LayerSample sample_layer(
    BevelHexSample tiles,
    LAYER_TEXTURE_ARGUMENTS,
    vec3 tint,
    float roughness,
    float metallic
) {
    LayerSample sample_data;
    sample_data.albedo = LAYER_ALBEDO * tint;
    sample_data.orm = LAYER_ORM * vec3(1.0, roughness, metallic);
    sample_data.normal = LAYER_NORMAL * 2.0 - 1.0;

    return sample_data;
}

// Meshes without a color channel supply white, outside normalized paint weights.
void vertex() {
    if (COLOR == vec4(1.0)) {
        COLOR = vec4(
            1.0,
            0.0,
            0.0,
            0.0
        );
    }
}

void fragment() {
    BevelHexSample tiles_1 = prepare_layer_uv(
        UV,
        layer_1_density_scale,
        layer_1_scale,
        layer_1_hex_tiling
    );
    BevelHexSample tiles_2 = prepare_layer_uv(
        UV,
        layer_2_density_scale,
        layer_2_scale,
        layer_2_hex_tiling
    );
    BevelHexSample tiles_3 = prepare_layer_uv(
        UV,
        layer_3_density_scale,
        layer_3_scale,
        layer_3_hex_tiling
    );
    BevelHexSample tiles_4 = prepare_layer_uv(
        UV,
        layer_4_density_scale,
        layer_4_scale,
        layer_4_hex_tiling
    );
    vec4 weights = bevel_normalized_paint_weights(COLOR);

    if (blend_type == BLEND_THRESHOLD) {
        for (int i = 0; i < 6; i++) {
            vec4 rule = mask_transitions[i];
            int from_layer = int(rule.x);
            int to_layer = int(rule.y);
            float pair_weight = weights[from_layer] + weights[to_layer];

            if (rule.w <= 0.0 || pair_weight <= BEVEL_WEIGHT_EPSILON) {
                continue;
            }

            int mask_layer = int(rule.z);
            float threshold;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
            BevelHexSample mask_tiles = tiles_1;

            if (mask_layer == 1) {
                mask_tiles = tiles_2;
            } else if (mask_layer == 2) {
                mask_tiles = tiles_3;
            } else if (mask_layer == 3) {
                mask_tiles = tiles_4;
            }

            threshold = sample_layer_texture(
                blend_transition,
                mask_tiles,
                false,
                float(mask_layer)
            ).r;
#else
            if (mask_layer == 0) {
                threshold = sample_transition(layer_1_mask, tiles_1);
            } else if (mask_layer == 1) {
                threshold = sample_transition(layer_2_mask, tiles_2);
            } else if (mask_layer == 2) {
                threshold = sample_transition(layer_3_mask, tiles_3);
            } else {
                threshold = sample_transition(layer_4_mask, tiles_4);
            }
#endif

            float to_weight = smoothstep(
                max(0.0, threshold - rule.w),
                min(1.0, threshold + rule.w),
                weights[to_layer] / pair_weight
            );
            weights[from_layer] = (1.0 - to_weight) * pair_weight;
            weights[to_layer] = to_weight * pair_weight;
        }
    } else if (blend_type != BLEND_SMOOTH) {
        vec4 heights;

#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
        heights = vec4(
            sample_layer_texture(blend_transition, tiles_1, false, 0.0).r,
            sample_layer_texture(blend_transition, tiles_2, false, 1.0).r,
            sample_layer_texture(blend_transition, tiles_3, false, 2.0).r,
            sample_layer_texture(blend_transition, tiles_4, false, 3.0).r
        );
#else
        if (blend_type == BLEND_HEIGHT) {
            heights = vec4(
                sample_transition(layer_1_height, tiles_1),
                sample_transition(layer_2_height, tiles_2),
                sample_transition(layer_3_height, tiles_3),
                sample_transition(layer_4_height, tiles_4)
            );
        } else {
            heights = vec4(
                sample_transition(layer_1_mask, tiles_1),
                sample_transition(layer_2_mask, tiles_2),
                sample_transition(layer_3_mask, tiles_3),
                sample_transition(layer_4_mask, tiles_4)
            );
        }

#endif

        weights = bevel_transition_weights(
            weights,
            heights,
            blend_width
        );
    }

    LayerSample sample_1 = sample_layer(
        tiles_1,
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
        0.0,
#else
        layer_1_albedo,
        layer_1_orm,
        layer_1_normal,
#endif
        layer_1_tint.rgb,
        layer_1_roughness,
        layer_1_metallic
    );

    LayerSample sample_2 = sample_layer(
        tiles_2,
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
        1.0,
#else
        layer_2_albedo,
        layer_2_orm,
        layer_2_normal,
#endif
        layer_2_tint.rgb,
        layer_2_roughness,
        layer_2_metallic
    );

    LayerSample sample_3 = sample_layer(
        tiles_3,
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
        2.0,
#else
        layer_3_albedo,
        layer_3_orm,
        layer_3_normal,
#endif
        layer_3_tint.rgb,
        layer_3_roughness,
        layer_3_metallic
    );

    LayerSample sample_4 = sample_layer(
        tiles_4,
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
        3.0,
#else
        layer_4_albedo,
        layer_4_orm,
        layer_4_normal,
#endif
        layer_4_tint.rgb,
        layer_4_roughness,
        layer_4_metallic
    );

    ALBEDO = sample_1.albedo * weights.r
        + sample_2.albedo * weights.g
        + sample_3.albedo * weights.b
        + sample_4.albedo * weights.a;

    vec3 blended_orm = sample_1.orm * weights.r
        + sample_2.orm * weights.g
        + sample_3.orm * weights.b
        + sample_4.orm * weights.a;
    AO = blended_orm.r;
    ROUGHNESS = blended_orm.g;
    METALLIC = blended_orm.b;

    // Blend decoded normals, then encode the unit vector for Godot's normal map.
    vec3 blended_normal = sample_1.normal * weights.r
        + sample_2.normal * weights.g
        + sample_3.normal * weights.b
        + sample_4.normal * weights.a;
    NORMAL_MAP = normalize(blended_normal) * 0.5 + 0.5;
}
