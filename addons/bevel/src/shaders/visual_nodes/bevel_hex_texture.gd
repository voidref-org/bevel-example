@tool
class_name BevelHexTexture
extends BevelTextureTilingNode

const HEX_TILING := preload(
	"res://addons/bevel/assets/shaders/includes/hex_tiling.gdshaderinc"
)


func _get_name() -> String:
	return "HexTexture"


func _get_description() -> String:
	return (
		"Breaks up repetition in a seamless Texture2D. Enable repeat on the sampler. "
		+ "Enable normal_map for tangent-space normals."
	)


func _get_global_code(_mode: Shader.Mode) -> String:
	return '#include "%s"' % HEX_TILING.resource_path


func _get_sampling_code(sampler: String, normal_map: String) -> String:
	# Sampling inline allows different sampler hints in the same graph.
	return """
		BevelHexSample tiles = bevel_hex_sample(scaled_uv, dFdx(scaled_uv), dFdy(scaled_uv), true);
		vec4 sampled = vec4(0.0);

		for (int i = 0; i < 3; i++) {
			mat2 rotation = tiles.rotations[i];
			vec4 value = textureGrad(
				%s,
				tiles.coordinates[i],
				rotation * tiles.dx,
				rotation * tiles.dy
			);
			sampled += bevel_hex_weighted_value(
				value,
				rotation,
				tiles.weights[i],
				%s
			);
		}
	""" % [sampler, normal_map]
