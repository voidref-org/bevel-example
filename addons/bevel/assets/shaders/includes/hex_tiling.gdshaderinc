// Stochastic sampling on a triangular lattice, the dual of the hexagonal tiling.
struct BevelHexSample {
    vec3 weights;
    vec2 coordinates[3];
    mat2 rotations[3];
    bool enabled;
    vec2 uv;
    vec2 dx;
    vec2 dy;
};

// lowbias32 from Chris Wellons' hash-prospector (Unlicense).
// https://github.com/skeeto/hash-prospector
uint bevel_hex_hash(uint value) {
    value ^= value >> 16u;
    value *= 0x7FEB352Du;
    value ^= value >> 15u;
    value *= 0x846CA68Bu;

    return value ^ (value >> 16u);
}

vec3 bevel_hex_random(vec2 cell) {
    uvec2 key = uvec2(ivec2(cell));
    uint seed = bevel_hex_hash(key.x) ^ (key.y * 0x9E3779B9u);
    uvec3 bits = uvec3(
        bevel_hex_hash(seed),
        bevel_hex_hash(seed + 1u),
        bevel_hex_hash(seed + 2u)
    );

    return vec3(bits >> 8u) / 16777216.0;
}

BevelHexSample bevel_hex_sample(vec2 uv, vec2 dx, vec2 dy, bool enabled) {
    BevelHexSample sample_data;
    sample_data.enabled = enabled;
    sample_data.uv = uv;
    sample_data.dx = dx;
    sample_data.dy = dy;

    if (enabled) {
        const float ROW_HEIGHT = 0.8660254;
        vec2 grid = vec2(uv.x - uv.y * 0.5 / ROW_HEIGHT, uv.y / ROW_HEIGHT);
        vec2 cell = floor(grid);
        vec2 local = fract(grid);
        vec2 centers[3];
        centers[1] = cell + vec2(1.0, 0.0);
        centers[2] = cell + vec2(0.0, 1.0);

        if (local.x + local.y < 1.0) {
            centers[0] = cell;
            sample_data.weights = vec3(1.0 - local.x - local.y, local);
        } else {
            centers[0] = cell + vec2(1.0);
            sample_data.weights = vec3(local.x + local.y - 1.0, 1.0 - local.y, 1.0 - local.x);
        }

        // Bias toward each tile center and give the blend a smooth slope at its edge.
        vec3 weights = sample_data.weights * sample_data.weights;
        sample_data.weights = weights / dot(weights, vec3(1.0));

        for (int i = 0; i < 3; i++) {
            vec2 center = vec2(
                centers[i].x + centers[i].y * 0.5,
                centers[i].y * ROW_HEIGHT
            );
            vec3 random_values = bevel_hex_random(centers[i]);
            float angle = TAU * random_values.z;
            float cosine = cos(angle);
            float sine = sin(angle);
            mat2 rotation = mat2(vec2(cosine, sine), vec2(-sine, cosine));
            sample_data.rotations[i] = rotation;
            sample_data.coordinates[i] = rotation * (uv - center) + random_values.xy;
        }
    }

    return sample_data;
}

vec4 bevel_hex_weighted_value(
    vec4 value,
    mat2 rotation,
    float weight,
    bool normal_map
) {
    if (normal_map) {
        // Pull the normal back through the UV transform.
        value.xy = transpose(rotation) * (value.xy * 2.0 - 1.0) * 0.5 + 0.5;
    }

    return value * weight;
}

vec4 bevel_hex_texture(
    sampler2D image,
    BevelHexSample sample_data,
    bool normal_map
) {
    if (!sample_data.enabled) {
        return textureGrad(
            image,
            sample_data.uv,
            sample_data.dx,
            sample_data.dy
        );
    }

    vec4 result = vec4(0.0);

    for (int i = 0; i < 3; i++) {
        mat2 rotation = sample_data.rotations[i];
        vec4 value = textureGrad(
            image,
            sample_data.coordinates[i],
            rotation * sample_data.dx,
            rotation * sample_data.dy
        );

        result += bevel_hex_weighted_value(
            value,
            rotation,
            sample_data.weights[i],
            normal_map
        );
    }

    return result;
}
