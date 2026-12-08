shader_type spatial;
render_mode unshaded;

// Separate the overlay from the painted surface to prevent depth fighting.
const float SURFACE_OFFSET = 0.0002;
const vec3 FOURTH_LAYER_COLOR = vec3(0.6);
uniform bool show_vertex_color = false;
uniform int channel_mask = 1;

void vertex() {
    VERTEX += NORMAL * SURFACE_OFFSET;

    // Match the blend material's base layer for meshes without vertex colors.
    if (!show_vertex_color && COLOR == vec4(1.0)) {
        COLOR = vec4(
            1.0,
            0.0,
            0.0,
            0.0
        );
    }
}

void fragment() {
    if (show_vertex_color) {
        vec3 channels = vec3(
            float((channel_mask & 1) != 0),
            float((channel_mask & 2) != 0),
            float((channel_mask & 4) != 0)
        );

        if (channel_mask == 8) {
            ALBEDO = vec3(COLOR.a);
        } else if (channel_mask == 1 || channel_mask == 2 || channel_mask == 4) {
            ALBEDO = vec3(dot(COLOR.rgb, channels));
        } else {
            ALBEDO = COLOR.rgb * channels;
        }
    } else {
        // RGB identify the first three layers; neutral gray identifies the fourth.
        ALBEDO = COLOR.rgb + FOURTH_LAYER_COLOR * COLOR.a;
    }
}
