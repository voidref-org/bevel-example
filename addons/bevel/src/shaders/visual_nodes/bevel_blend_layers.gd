@tool
class_name BevelBlendLayers
extends VisualShaderNodeCustom

const INPUT_NAMES := ["weights", "layer_1", "layer_2", "layer_3", "layer_4"]


func _get_name() -> String:
	return "BlendLayers"


func _get_category() -> String:
	return "Bevel"


func _get_return_icon_type() -> PortType:
	return PORT_TYPE_VECTOR_4D


func _get_description() -> String:
	return (
		"Mixes up to four layer values using the RGBA output of PaintWeights. "
		+ "Choose Normal Map to blend and normalize tangent-space normals."
	)


func _is_available(mode: Shader.Mode, type: VisualShader.Type) -> bool:
	return mode == Shader.MODE_SPATIAL and type == VisualShader.TYPE_FRAGMENT


func _get_property_count() -> int:
	return 1


func _get_property_name(_index: int) -> String:
	return "Data"


func _get_property_options(_index: int) -> PackedStringArray:
	return ["Value", "Normal Map"]


func _get_property_default_index(_index: int) -> int:
	return 0


func _get_input_port_count() -> int:
	return INPUT_NAMES.size()


func _get_input_port_name(port: int) -> String:
	return INPUT_NAMES[port]


func _get_input_port_type(_port: int) -> PortType:
	return PORT_TYPE_VECTOR_4D


func _get_input_port_default_value(port: int) -> Variant:
	if port == 0:
		return Vector4(1.0, 0.0, 0.0, 0.0)

	# The shader supplies a default appropriate for the selected data type.
	return null


func _get_output_port_count() -> int:
	return 1


func _get_output_port_name(_port: int) -> String:
	return "blended"


func _get_output_port_type(_port: int) -> PortType:
	return PORT_TYPE_VECTOR_4D


func _get_code(
	input_vars: Array[String],
	output_vars: Array[String],
	_mode: Shader.Mode,
	_type: VisualShader.Type,
) -> String:
	var normal_map := get_option_index(0) == 1
	var default_layer := "vec4(0.5, 0.5, 1.0, 1.0)" if normal_map else "vec4(0.0)"
	var terms := PackedStringArray()
	var channels := "rgba"

	for layer_index in channels.length():
		var value := input_vars[layer_index + 1]

		if value.is_empty():
			value = default_layer

		if normal_map:
			value = "(%s.rgb * 2.0 - 1.0)" % value

		terms.append("%s * %s.%s" % [value, input_vars[0], channels[layer_index]])

	var weighted_sum := " + ".join(terms)
	var output := output_vars[0]

	if normal_map:
		return """
			vec3 blended_normal = %s;
			%s = vec4(dot(blended_normal, blended_normal) > 0.0
				? normalize(blended_normal) * 0.5 + 0.5 : vec3(0.5, 0.5, 1.0), 1.0);
		""" % [weighted_sum, output]

	return "%s = %s;" % [output, weighted_sum]
