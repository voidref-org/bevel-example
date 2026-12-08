@tool
class_name BevelPaintWeights
extends VisualShaderNodeCustom

const PAINT_BLENDING := preload("res://addons/bevel/assets/shaders/includes/paint_blending.gdshaderinc")
const INPUT_NAMES := ["paint_rgba", "height_or_mask", "width"]
const INPUT_TYPES := [PORT_TYPE_VECTOR_4D, PORT_TYPE_VECTOR_4D, PORT_TYPE_SCALAR]


func _get_name() -> String:
	return "PaintWeights"


func _get_category() -> String:
	return "Bevel"


func _get_return_icon_type() -> PortType:
	return PORT_TYPE_VECTOR_4D


func _get_description() -> String:
	return (
		"Turns vertex paint RGBA into weights for layers 1–4. Uses mesh vertex color by default. "
		+ "Unpainted areas use layer 1. "
		+ "For a sharper transition, choose Height or Mask and connect one value per layer as RGBA."
	)


func _is_available(mode: Shader.Mode, type: VisualShader.Type) -> bool:
	return mode == Shader.MODE_SPATIAL and type == VisualShader.TYPE_FRAGMENT


func _get_property_count() -> int:
	return 1


func _get_property_name(_index: int) -> String:
	return "Transition"


func _get_property_options(_index: int) -> PackedStringArray:
	return ["Smooth", "Height or Mask"]


func _get_property_default_index(_index: int) -> int:
	return 0


func _get_input_port_count() -> int:
	return INPUT_NAMES.size()


func _get_input_port_name(port: int) -> String:
	return INPUT_NAMES[port]


func _get_input_port_type(port: int) -> PortType:
	return INPUT_TYPES[port]


func _get_input_port_default_value(port: int) -> Variant:
	if port == 1:
		return Vector4.ZERO

	if port == 2:
		return 0.2

	return null


func _get_output_port_count() -> int:
	return 1


func _get_output_port_name(_port: int) -> String:
	return "weights"


func _get_output_port_type(_port: int) -> PortType:
	return PORT_TYPE_VECTOR_4D


func _get_global_code(_mode: Shader.Mode) -> String:
	return '#include "%s"' % PAINT_BLENDING.resource_path


func _get_code(
	input_vars: Array[String],
	output_vars: Array[String],
	_mode: Shader.Mode,
	_type: VisualShader.Type,
) -> String:
	var output := output_vars[0]
	var paint := input_vars[0]
	var code := ""

	if paint.is_empty():
		# Paint targets sum to one, while the unpainted white sentinel sums to four.
		# Recover the white contribution at interpolated edges and assign it to layer 1.
		code = """
			float unpainted = clamp((dot(COLOR, vec4(1.0)) - 1.0) / 3.0, 0.0, 1.0);
			vec4 paint = max(COLOR - vec4(unpainted), vec4(0.0));
			paint.r += unpainted;
		"""
		paint = "paint"

	code += "%s = bevel_normalized_paint_weights(%s);" % [output, paint]

	if get_option_index(0) == 1:
		code += "\n%s = bevel_transition_weights(%s, %s, clamp(%s, 0.01, 1.0));" % [
			output,
			output,
			input_vars[1],
			input_vars[2],
		]

	return code
