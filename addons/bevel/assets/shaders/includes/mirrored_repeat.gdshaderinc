struct BevelMirroredSample {
    vec2 uv;
    vec2 dx;
    vec2 dy;
    vec2 direction;
};

BevelMirroredSample bevel_mirrored_sample(vec2 uv, vec2 dx, vec2 dy) {
    BevelMirroredSample sample_data;
    vec2 direction = vec2(1.0) - 2.0 * mod(floor(uv), vec2(2.0));
    sample_data.uv = fract(uv) * direction + max(-direction, vec2(0.0));
    sample_data.dx = dx * direction;
    sample_data.dy = dy * direction;
    sample_data.direction = direction;

    return sample_data;
}

vec2 bevel_mirrored_normal_xy(vec2 encoded_xy, BevelMirroredSample sample_data) {
    return (encoded_xy - vec2(0.5)) * sample_data.direction + vec2(0.5);
}
