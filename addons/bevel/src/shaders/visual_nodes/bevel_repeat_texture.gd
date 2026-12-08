@tool
class_name BevelRepeatTexture
extends BevelTextureTilingNode


func _get_name() -> String:
	return "RepeatTexture"


func _get_description() -> String:
	return "Repeats a Texture2D. Enable repeat on the sampler."


func _supports_normal_map() -> bool:
	return false


func _get_sampling_code(sampler: String, _normal_map: String) -> String:
	return "vec4 sampled = texture(%s, scaled_uv);\n" % sampler
