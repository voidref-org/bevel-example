@tool
@icon("res://addons/bevel/assets/icons/settings.svg")
class_name BevelInstanceVisualsSettings extends BevelVisualsSettings
## Instance properties for the Godot editor and Bevel viewport.


func _validate_property(property: Dictionary) -> void:
	var name: String = property.name

	if name.trim_suffix("_override") in ["uv_scale", "uv_offset", "generate_uv2", "generate_tangents"]:
		property.usage &= ~(PROPERTY_USAGE_EDITOR | PROPERTY_USAGE_STORAGE)
