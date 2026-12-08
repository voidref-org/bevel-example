@tool
class_name BevelBlendMaterial3D extends ShaderMaterial
## Four layers blended by normalized RGBA vertex weights.

signal layers_changed


@export var layer_1: BevelPaintLayer:
	set(value):
		layer_1 = value
		_update_layers()

@export var layer_2: BevelPaintLayer:
	set(value):
		layer_2 = value
		_update_layers()

@export var layer_3: BevelPaintLayer:
	set(value):
		layer_3 = value
		_update_layers()

@export var layer_4: BevelPaintLayer:
	set(value):
		layer_4 = value
		_update_layers()

## Uses this material's texture density for faces without their own override.
@export var density_override_enabled := false:
	set(value):
		if density_override_enabled != value:
			density_override_enabled = value
			emit_changed()

## Texture pixels per meter at the default layer texture scale.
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

## Layer whose albedo supplies the texel density and hotspot fitting reference.
@export_enum("None", "Layer 1", "Layer 2", "Layer 3", "Layer 4") var uv_reference_layer := 0:
	set(value):
		if uv_reference_layer != value:
			uv_reference_layer = value
			emit_changed()

var _observed_layers: Array[BevelPaintLayer] = []


func get_material_texture() -> Texture2D:
	if uv_reference_layer < 1 or uv_reference_layer > 4:
		return null

	var layer: BevelPaintLayer = get("layer_%d" % uv_reference_layer)

	return layer._get_uv_reference_texture() if layer else null


func _update_layers() -> void:
	for layer in _observed_layers:
		layer.changed.disconnect(_emit_layers_changed)

	_observed_layers.clear()

	for layer: BevelPaintLayer in [layer_1, layer_2, layer_3, layer_4]:
		if layer and layer not in _observed_layers:
			_observed_layers.append(layer)
			layer.changed.connect(_emit_layers_changed)

	_emit_layers_changed()


func _emit_layers_changed() -> void:
	layers_changed.emit()
	emit_changed()
