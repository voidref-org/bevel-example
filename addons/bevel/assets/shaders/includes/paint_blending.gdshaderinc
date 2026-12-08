const float BEVEL_WEIGHT_EPSILON = 0.0001;

vec4 bevel_normalized_paint_weights(vec4 vertex_color) {
    vec4 weights = max(vertex_color, vec4(0.0));
    float total_weight = dot(weights, vec4(1.0));

    if (total_weight > BEVEL_WEIGHT_EPSILON) {
        return weights / total_weight;
    }

    return vec4(
        1.0,
        0.0,
        0.0,
        0.0
    );
}

vec4 bevel_transition_weights(
    vec4 weights,
    vec4 heights,
    float width
) {
    vec4 scores = heights + weights;

    // Unpainted layers must not suppress painted layers with lower heights.
    float score_1 = weights.r > 0.0 ? scores.r : -2.0;
    float score_2 = weights.g > 0.0 ? scores.g : -2.0;
    float score_3 = weights.b > 0.0 ? scores.b : -2.0;
    float score_4 = weights.a > 0.0 ? scores.a : -2.0;
    float peak_score = max(max(score_1, score_2), max(score_3, score_4));
    float cutoff = peak_score - width;
    vec4 influence = max(scores - vec4(cutoff), vec4(0.0));
    vec4 adjusted_weights = weights * influence;
    float total_weight = dot(adjusted_weights, vec4(1.0));

    return total_weight > 0.0 ? adjusted_weights / total_weight : weights;
}
