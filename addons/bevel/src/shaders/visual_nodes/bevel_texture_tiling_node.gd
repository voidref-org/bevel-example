@tool
@abstract
class_name BevelTextureTilingNode extends VisualShaderNodeCustom

const INPUT_NAMES := ["texture", "uv", "scale", "normal_map"]
const INPUT_TYPES := [
	PORT_TYPE_SAMPLER,
	PORT_TYPE_VECTOR_2D,
	PORT_TYPE_VECTOR_2D,
	PORT_TYPE_BOOLEAN,
]


func _get_category() -> String:
	return "Bevel"


func _get_return_icon_type() -> PortType:
	return PORT_TYPE_VECTOR_4D


func _is_available(mode: Shader.Mode, type: VisualShader.Type) -> bool:
	return mode == Shader.MODE_SPATIAL and type == VisualShader.TYPE_FRAGMENT


func _get_input_port_count() -> int:
	return INPUT_NAMES.size() if _supports_normal_map() else 3


func _get_input_port_name(port: int) -> String:
	return INPUT_NAMES[port]


func _get_input_port_type(port: int) -> PortType:
	return INPUT_TYPES[port]


func _get_input_port_default_value(port: int) -> Variant:
	if port == 2:
		return Vector2.ONE

	if port == 3:
		return false

	return null


func _get_output_port_count() -> int:
	return 1


func _get_output_port_name(_port: int) -> String:
	return "rgba"


func _get_output_port_type(_port: int) -> PortType:
	return PORT_TYPE_VECTOR_4D


func _supports_normal_map() -> bool:
	return true


func _get_code(
	input_vars: Array[String],
	output_vars: Array[String],
	_mode: Shader.Mode,
	_type: VisualShader.Type,
) -> String:
	var sampler := input_vars[0]
	var output := output_vars[0]

	if sampler.is_empty():
		return "%s = vec4(1.0);" % output

	var uv := input_vars[1] if not input_vars[1].is_empty() else "UV"
	var scale := input_vars[2] if not input_vars[2].is_empty() else "vec2(1.0)"
	var normal_map := "false"

	if _supports_normal_map() and not input_vars[3].is_empty():
		normal_map = input_vars[3]

	var uv_code := "vec2 scaled_uv = %s * %s;\n" % [uv, scale]

	return uv_code + _get_sampling_code(sampler, normal_map) + "%s = sampled;" % output


@abstract func _get_sampling_code(sampler: String, normal_map: String) -> String
