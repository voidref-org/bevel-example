@tool
class_name BevelMirroredRepeatTexture
extends BevelTextureTilingNode

const MIRRORED_REPEAT := preload(
	"res://addons/bevel/assets/shaders/includes/mirrored_repeat.gdshaderinc"
)


func _get_name() -> String:
	return "MirroredRepeatTexture"


func _get_description() -> String:
	return (
		"Mirrors alternating tiles across each UV axis. "
		+ "Enable normal_map for tangent-space normals."
	)


func _get_global_code(_mode: Shader.Mode) -> String:
	return '#include "%s"' % MIRRORED_REPEAT.resource_path


func _get_sampling_code(sampler: String, normal_map: String) -> String:
	return """
		BevelMirroredSample tiles = bevel_mirrored_sample(
			scaled_uv,
			dFdx(scaled_uv),
			dFdy(scaled_uv)
		);
		vec4 sampled = textureGrad(%s, tiles.uv, tiles.dx, tiles.dy);

		if (%s) {
			sampled.xy = bevel_mirrored_normal_xy(sampled.xy, tiles);
		}
	""" % [sampler, normal_map]
