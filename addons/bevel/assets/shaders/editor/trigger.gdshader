shader_type spatial;
render_mode unshaded;

uniform sampler2D trigger_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float checker_size_meters : hint_range(0.01, 32.0, 0.01) = 2.0;
uniform float opacity : hint_range(0.0, 1.0) = 0.49019608;

const float CHECKERS_PER_TEXTURE = 8.0;

varying vec3 position_from_instance_origin;
varying flat vec3 projection_normal;

void vertex() {
    position_from_instance_origin = (MODEL_MATRIX * vec4(VERTEX, 0.0)).xyz;
    projection_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
    // Keep the projection basis constant within each triangle at grazing angles.
    vec3 reference_axis = abs(projection_normal.y) < 0.9
        ? vec3(0.0, 1.0, 0.0)
        : vec3(0.0, 0.0, 1.0);
    vec3 tangent = normalize(cross(reference_axis, projection_normal));
    vec3 bitangent = cross(projection_normal, tangent);
    vec2 face_position = vec2(
        dot(position_from_instance_origin, tangent),
        dot(position_from_instance_origin, bitangent)
    );
    float texture_size_meters = CHECKERS_PER_TEXTURE * checker_size_meters;
    vec4 texel = texture(trigger_texture, face_position / texture_size_meters);

    ALBEDO = texel.rgb;
    ALPHA = texel.a * opacity;
}
