@tool
class_name BevelORMPaintLayer extends BevelPaintLayer
## Texture inputs for one ORM blend layer. ORM packs occlusion, roughness, and metallic in RGB.

@export_color_no_alpha var tint: Color = Color.WHITE:
	set(value):
		tint = value
		emit_changed()

@export var albedo: Texture2D:
	set(value):
		albedo = value
		emit_changed()

@export var normal: Texture2D:
	set(value):
		normal = value
		emit_changed()

@export var orm: Texture2D:
	set(value):
		orm = value
		emit_changed()

@export var height: Texture2D:
	set(value):
		height = value
		emit_changed()

## Grayscale transition mask for Custom Mask blending.
@export var blend_mask: Texture2D:
	set(value):
		blend_mask = value
		emit_changed()

@export_range(0.01, 100.0, 0.01, "or_greater") var texture_scale := 1.0:
	set(value):
		if is_finite(value) and value > 0.0:
			texture_scale = value
			emit_changed()

@export var hex_tiling := false:
	set(value):
		hex_tiling = value
		emit_changed()

@export_range(0.0, 1.0, 0.01) var roughness := 1.0:
	set(value):
		if value >= 0.0 and value <= 1.0:
			roughness = value
			emit_changed()

@export_range(0.0, 1.0, 0.01) var metallic := 0.0:
	set(value):
		if value >= 0.0 and value <= 1.0:
			metallic = value
			emit_changed()


func _get_uv_reference_texture() -> Texture2D:
	return albedo
