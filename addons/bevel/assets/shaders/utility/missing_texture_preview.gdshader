shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform sampler2D front_texture : source_color, filter_nearest, repeat_enable;
uniform sampler2D back_texture : source_color, filter_nearest, repeat_enable;
uniform float tiles_per_meter = 1.0;

varying vec3 world_position;
varying vec3 world_normal;

vec2 project_world_aligned(vec3 position, vec3 normal) {
	vec3 abs_normal = abs(normal);
	if (abs_normal.x >= abs_normal.y && abs_normal.x >= abs_normal.z) {
		return vec2(position.z * sign(normal.x), position.y);
	}
	if (abs_normal.y >= abs_normal.z) {
		return vec2(position.x, position.z * sign(normal.y));
	}
	return vec2(position.x * sign(normal.z), position.y);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 projected_uv = project_world_aligned(world_position, world_normal) * tiles_per_meter;
	vec4 color = FRONT_FACING ? texture(front_texture, projected_uv) : texture(back_texture, projected_uv);
	ALBEDO = color.rgb;
}
