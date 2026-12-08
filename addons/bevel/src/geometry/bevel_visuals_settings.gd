@tool
@icon("res://addons/bevel/assets/icons/settings.svg")
class_name BevelVisualsSettings extends Resource
## Per-field render overrides for a mesh or an ancestor settings provider.
## Unchecked fields inherit within the mesh's scene. Disabled values remain saved.

## Sets the mesh's native visibility flag; hidden ancestors still hide it.
@export var visible: bool = true:
	set(value):
		if visible != value:
			visible = value
			_notify_change()

@export_group("Mesh Generation")
## Scales primary UVs after material texel density is applied.
@export var uv_scale: Vector2 = Vector2.ONE:
	set(value):
		if not value.is_finite():
			return

		if uv_scale != value:
			uv_scale = value
			_notify_change()

## Offsets primary UVs after scaling, in texture coordinates.
@export var uv_offset: Vector2 = Vector2.ZERO:
	set(value):
		if not value.is_finite():
			return

		if uv_offset != value:
			uv_offset = value
			_notify_change()

## Includes secondary lightmap UVs in generated meshes.
@export var generate_uv2: bool = true:
	set(value):
		if generate_uv2 != value:
			generate_uv2 = value
			_notify_change()

## Generates tangent frames from final normals and primary UVs.
@export var generate_tangents: bool = false:
	set(value):
		if generate_tangents != value:
			generate_tangents = value
			_notify_change()

@export_group("Geometry")
## Replaces all surface materials. An enabled empty value clears inherited overrides.
@export var material_override: Material:
	set(value):
		if material_override != value:
			material_override = value
			_notify_change()

## Draws an additional material over every surface. An enabled empty value clears it.
@export var material_overlay: Material:
	set(value):
		if material_overlay != value:
			material_overlay = value
			_notify_change()

## Fades the mesh from opaque at zero to invisible at one.
@export_range(0.0, 1.0, 0.01) var transparency: float = 0.0:
	set(value):
		if not is_finite(value) or value < 0.0 or value > 1.0:
			return

		if transparency != value:
			transparency = value
			_notify_change()

## Controls whether and how the mesh casts shadows.
@export_enum("Off", "On", "DoubleSided", "ShadowsOnly") var cast_shadow: int = 1:
	set(value):
		if value < 0 or value > 3:
			return

		if cast_shadow != value:
			cast_shadow = value
			_notify_change()

@export_group("Global Illumination")
## Selects how this mesh participates in global illumination.
@export_enum("Disabled", "Static", "Dynamic") var gi_mode: int = 1:
	set(value):
		if value < 0 or value > 2:
			return

		if gi_mode != value:
			gi_mode = value
			_notify_change()

## Scales lightmap texel density when baking this mesh.
@export_range(0.01, 100.0, 0.01, "or_greater") var lightmap_texel_scale: float = 1.0:
	set(value):
		if not is_finite(value) or value <= 0.0:
			return

		if lightmap_texel_scale != value:
			lightmap_texel_scale = value
			_notify_change()

@export_group("Visibility Range", "visibility_range_")
## Minimum visibility distance. Zero disables the near distance limit.
@export_range(0.0, 1000.0, 0.1, "or_greater") var visibility_range_begin: float = 0.0:
	set(value):
		if not is_finite(value) or value < 0.0:
			return

		if visibility_range_begin != value:
			visibility_range_begin = value
			_notify_change()

## Fade or hysteresis margin around the near visibility distance.
@export_range(0.0, 1000.0, 0.1, "or_greater") var visibility_range_begin_margin: float = 0.0:
	set(value):
		if not is_finite(value) or value < 0.0:
			return

		if visibility_range_begin_margin != value:
			visibility_range_begin_margin = value
			_notify_change()

## Maximum visibility distance. Zero disables the far distance limit.
@export_range(0.0, 1000.0, 0.1, "or_greater") var visibility_range_end: float = 0.0:
	set(value):
		if not is_finite(value) or value < 0.0:
			return

		if visibility_range_end != value:
			visibility_range_end = value
			_notify_change()

## Fade or hysteresis margin around the far visibility distance.
@export_range(0.0, 1000.0, 0.1, "or_greater") var visibility_range_end_margin: float = 0.0:
	set(value):
		if not is_finite(value) or value < 0.0:
			return

		if visibility_range_end_margin != value:
			visibility_range_end_margin = value
			_notify_change()

## Selects hysteresis, self fading, or dependency fading at visibility limits.
@export_enum("Disabled", "SelfFade", "Dependencies") var visibility_range_fade_mode: int = 0:
	set(value):
		if value < 0 or value > 2:
			return

		if visibility_range_fade_mode != value:
			visibility_range_fade_mode = value
			_notify_change()

@export_storage var visible_override := false:
	set(value):
		if visible_override != value:
			visible_override = value
			_notify_change()

@export_storage var uv_scale_override := false:
	set(value):
		if uv_scale_override != value:
			uv_scale_override = value
			_notify_change()

@export_storage var uv_offset_override := false:
	set(value):
		if uv_offset_override != value:
			uv_offset_override = value
			_notify_change()

@export_storage var generate_uv2_override := false:
	set(value):
		if generate_uv2_override != value:
			generate_uv2_override = value
			_notify_change()

@export_storage var generate_tangents_override := false:
	set(value):
		if generate_tangents_override != value:
			generate_tangents_override = value
			_notify_change()

@export_storage var material_override_override := false:
	set(value):
		if material_override_override != value:
			material_override_override = value
			_notify_change()

@export_storage var material_overlay_override := false:
	set(value):
		if material_overlay_override != value:
			material_overlay_override = value
			_notify_change()

@export_storage var transparency_override := false:
	set(value):
		if transparency_override != value:
			transparency_override = value
			_notify_change()

@export_storage var cast_shadow_override := false:
	set(value):
		if cast_shadow_override != value:
			cast_shadow_override = value
			_notify_change()

@export_storage var gi_mode_override := false:
	set(value):
		if gi_mode_override != value:
			gi_mode_override = value
			_notify_change()

@export_storage var lightmap_texel_scale_override := false:
	set(value):
		if lightmap_texel_scale_override != value:
			lightmap_texel_scale_override = value
			_notify_change()

@export_storage var visibility_range_begin_override := false:
	set(value):
		if visibility_range_begin_override != value:
			visibility_range_begin_override = value
			_notify_change()

@export_storage var visibility_range_begin_margin_override := false:
	set(value):
		if visibility_range_begin_margin_override != value:
			visibility_range_begin_margin_override = value
			_notify_change()

@export_storage var visibility_range_end_override := false:
	set(value):
		if visibility_range_end_override != value:
			visibility_range_end_override = value
			_notify_change()

@export_storage var visibility_range_end_margin_override := false:
	set(value):
		if visibility_range_end_margin_override != value:
			visibility_range_end_margin_override = value
			_notify_change()

@export_storage var visibility_range_fade_mode_override := false:
	set(value):
		if visibility_range_fade_mode_override != value:
			visibility_range_fade_mode_override = value
			_notify_change()

var _replacing := false


func _replace_layer(values: Dictionary) -> void:
	_replacing = true

	visible = values["visible"]
	uv_scale = values["uv_scale"]
	uv_offset = values["uv_offset"]
	generate_uv2 = values["generate_uv2"]
	generate_tangents = values["generate_tangents"]
	material_override = values["material_override"]
	material_overlay = values["material_overlay"]
	transparency = values["transparency"]
	cast_shadow = values["cast_shadow"]
	gi_mode = values["gi_mode"]
	lightmap_texel_scale = values["lightmap_texel_scale"]
	visibility_range_begin = values["visibility_range_begin"]
	visibility_range_begin_margin = values["visibility_range_begin_margin"]
	visibility_range_end = values["visibility_range_end"]
	visibility_range_end_margin = values["visibility_range_end_margin"]
	visibility_range_fade_mode = values["visibility_range_fade_mode"]
	visible_override = values["visible_override"]
	uv_scale_override = values["uv_scale_override"]
	uv_offset_override = values["uv_offset_override"]
	generate_uv2_override = values["generate_uv2_override"]
	generate_tangents_override = values["generate_tangents_override"]
	material_override_override = values["material_override_override"]
	material_overlay_override = values["material_overlay_override"]
	transparency_override = values["transparency_override"]
	cast_shadow_override = values["cast_shadow_override"]
	gi_mode_override = values["gi_mode_override"]
	lightmap_texel_scale_override = values["lightmap_texel_scale_override"]
	visibility_range_begin_override = values["visibility_range_begin_override"]
	visibility_range_begin_margin_override = values["visibility_range_begin_margin_override"]
	visibility_range_end_override = values["visibility_range_end_override"]
	visibility_range_end_margin_override = values["visibility_range_end_margin_override"]
	visibility_range_fade_mode_override = values["visibility_range_fade_mode_override"]

	_replacing = false


func _notify_change() -> void:
	if not _replacing:
		emit_changed()
