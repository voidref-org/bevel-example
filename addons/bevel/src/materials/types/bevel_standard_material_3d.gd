@tool
class_name BevelStandardMaterial3D extends StandardMaterial3D
## Standard material with a texture density override for Bevel authoring.


## Uses this material's texture density for faces without their own override.
@export var density_override_enabled := false:
	set(value):
		if density_override_enabled != value:
			density_override_enabled = value
			emit_changed()

## Texture pixels per meter. Higher values make textures appear smaller.
@export_range(1, 16384, 1, "or_greater", "suffix:px/m") var density_override := BevelMaterialMetadata.DEFAULT_DENSITY:
	set(value):
		var density := BevelMaterialMetadata.density_override(value)

		if density_override != density:
			density_override = density
			emit_changed()

## Reusable normalized atlas layout used when fitting hotspot UVs.
@export var hotspot_layout: BevelHotspotLayout:
	set(value):
		if hotspot_layout == value:
			return

		BevelMaterialMetadata.observe_layout(hotspot_layout, value, emit_changed)
		hotspot_layout = value
		emit_changed()


func get_material_texture() -> Texture2D:
	return albedo_texture
