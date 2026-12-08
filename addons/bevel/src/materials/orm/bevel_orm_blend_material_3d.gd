@tool
class_name BevelORMBlendMaterial3D
extends BevelBlendMaterial3D
## Blends up to four BevelORMPaintLayer resources with the standard terrain shader.

const BLEND_SHADER := preload("res://addons/bevel/assets/shaders/surface/blend_material.gdshader")
const REFERENCE_TEXTURE_SIZE := Vector2(256.0, 256.0)
const HEIGHT_BLEND := 1
const THRESHOLD_BLEND := 3
const MAX_MASK_TRANSITIONS := 6

var _layer_array_inputs: Dictionary[StringName, Array] = {}
var _rebind_layer_arrays_pending := false
var _layer_arrays: Dictionary[StringName, Texture2DArray] = {}
var _use_texture_arrays := RenderingServer.get_current_rendering_method() == "gl_compatibility"

@export_enum("Smooth", "Height", "Custom Mask", "Threshold") var blend_type := 0:
	set(value):
		if value >= 0 and value <= 3:
			blend_type = value
			set_shader_parameter("blend_type", value)
			_sync_mask_transitions()

			if _use_texture_arrays:
				_sync_transition_array(_layers())

			emit_changed()

## Softness of height and custom mask blends, or the default threshold transition.
@export_range(0.01, 1.0, 0.01) var blend_width := 0.2:
	set(value):
		if value >= 0.01 and value <= 1.0:
			blend_width = value
			set_shader_parameter("blend_width", value)
			_sync_mask_transitions()
			emit_changed()

## Up to six threshold transitions, applied in list order.
## An empty list uses layer 2's mask to blend from layer 1 to layer 2.
@export var mask_transitions: Array[BevelMaskTransition] = []:
	set(value):
		if value.size() > MAX_MASK_TRANSITIONS:
			push_warning("A blend material supports up to six mask transitions.")

		var previous := mask_transitions
		mask_transitions = value.slice(0, MAX_MASK_TRANSITIONS)

		for transition in previous:
			if transition and transition not in mask_transitions:
				if transition.changed.is_connected(_on_mask_transition_changed):
					transition.changed.disconnect(_on_mask_transition_changed)

		for transition in mask_transitions:
			if transition and not transition.changed.is_connected(_on_mask_transition_changed):
				transition.changed.connect(_on_mask_transition_changed)

		_on_mask_transition_changed()


func _on_mask_transition_changed() -> void:
	_sync_mask_transitions()
	emit_changed()


func _sync_mask_transitions() -> void:
	var rules := PackedVector4Array()
	rules.resize(MAX_MASK_TRANSITIONS)

	if blend_type == THRESHOLD_BLEND:
		if mask_transitions.is_empty():
			rules[0] = Vector4(0, 1, 1, blend_width)

		for index in mask_transitions.size():
			var transition := mask_transitions[index]

			if transition and transition.from_layer != transition.to_layer:
				rules[index] = Vector4(
					transition.from_layer,
					transition.to_layer,
					transition.mask_layer,
					transition.width,
				)

	set_shader_parameter("mask_transitions", rules)


func _init() -> void:
	shader = BLEND_SHADER
	layers_changed.connect(_sync_layers)
	set_shader_parameter("blend_type", blend_type)
	set_shader_parameter("blend_width", blend_width)
	_sync_layers()
	_sync_mask_transitions()


func _validate_property(property: Dictionary) -> void:
	var property_name: String = property.name

	if property_name == "shader":
		property.usage = (property.usage | PROPERTY_USAGE_READ_ONLY) & ~PROPERTY_USAGE_STORAGE

	if property_name.begins_with("shader_parameter/"):
		property.usage &= ~(PROPERTY_USAGE_EDITOR | PROPERTY_USAGE_STORAGE)


func _layers() -> Array[BevelPaintLayer]:
	return [layer_1, layer_2, layer_3, layer_4]


func _sync_layers() -> void:
	var layers := _layers()

	for index in layers.size():
		var layer := layers[index] as BevelORMPaintLayer
		var prefix := "layer_%d_" % (index + 1)
		set_shader_parameter(prefix + "tint", layer.tint if layer else Color.WHITE)
		set_shader_parameter(prefix + "scale", layer.texture_scale if layer else 1.0)
		set_shader_parameter(prefix + "density_scale", _density_scale(layer))
		set_shader_parameter(prefix + "hex_tiling", layer.hex_tiling if layer else false)
		set_shader_parameter(prefix + "roughness", layer.roughness if layer else 1.0)
		set_shader_parameter(prefix + "metallic", layer.metallic if layer else 0.0)
		if _use_texture_arrays:
			continue

		set_shader_parameter(prefix + "albedo", layer.albedo if layer else null)
		set_shader_parameter(prefix + "normal", layer.normal if layer else null)
		set_shader_parameter(prefix + "orm", layer.orm if layer else null)
		set_shader_parameter(prefix + "height", layer.height if layer else null)
		set_shader_parameter(prefix + "mask", layer.blend_mask if layer else null)

	if _use_texture_arrays:
		_sync_texture_array(&"blend_albedo", layers, &"albedo")
		_sync_texture_array(&"blend_normal", layers, &"normal")
		_sync_texture_array(&"blend_orm", layers, &"orm")
		_sync_transition_array(layers)


func _sync_transition_array(layers: Array[BevelPaintLayer]) -> void:
	var property := &"height" if blend_type == HEIGHT_BLEND else &"blend_mask"
	_sync_texture_array(&"blend_transition", layers, property)


func _sync_texture_array(
	parameter: StringName,
	layers: Array[BevelPaintLayer],
	property: StringName,
) -> void:
	var textures: Array[Texture2D] = []

	for resource in layers:
		var layer := resource as BevelORMPaintLayer
		textures.append(layer.get(property) if layer else null)

	var previous: Array = _layer_array_inputs.get(parameter, [])

	if _layer_array_inputs.has(parameter) and previous == textures:
		return

	var refresh := _refresh_texture_array.bind(parameter)

	for texture: Texture2D in previous:
		if texture != null and texture.changed.is_connected(refresh):
			texture.changed.disconnect(refresh)

	_layer_array_inputs[parameter] = textures

	for texture in textures:
		if texture != null and not texture.changed.is_connected(refresh):
			texture.changed.connect(refresh)

	_refresh_texture_array(parameter)


func _refresh_texture_array(parameter: StringName) -> void:
	var textures: Array = _layer_array_inputs[parameter]
	var fallback := Color(0.5, 0.5, 1.0) if parameter == &"blend_normal" else Color.WHITE
	var images: Array[Image] = []
	var size := Vector2i.ONE

	for texture: Texture2D in textures:
		var image := texture.get_image() if texture else null

		if image != null and (image.is_empty() or (image.is_compressed() and image.decompress() != OK)):
			image = null

		if image != null:
			size = size.max(image.get_size())

		images.append(image)

	# Texture arrays require a common size and format. UVs stay in the original
	# layer's normalized coordinates and each slice generates its own mipmaps.
	var fallback_image: Image

	for index in images.size():
		var image := images[index]

		if image == null:
			if fallback_image == null:
				fallback_image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
				fallback_image.fill(fallback)
				fallback_image.generate_mipmaps()

			images[index] = fallback_image
			continue

		image.convert(Image.FORMAT_RGBA8)

		if image.get_size() != size:
			image.resize(size.x, size.y, Image.INTERPOLATE_BILINEAR)

		if not image.has_mipmaps():
			image.generate_mipmaps(parameter == &"blend_normal")

	var texture_array := Texture2DArray.new()

	if texture_array.create_from_images(images) == OK:
		# Bind derived arrays without adding them to ShaderMaterial's saved uniforms.
		RenderingServer.material_set_param(get_rid(), parameter, texture_array.get_rid())
		_layer_arrays[parameter] = texture_array

		# Resource duplication can replay shader parameters after assigning layers.
		if not _rebind_layer_arrays_pending:
			_rebind_layer_arrays_pending = true
			_rebind_layer_arrays.call_deferred()


func _rebind_layer_arrays() -> void:
	_rebind_layer_arrays_pending = false

	for parameter in _layer_arrays:
		var texture_array := _layer_arrays[parameter]

		RenderingServer.material_set_param(
			get_rid(),
			parameter,
			texture_array.get_rid(),
		)


func _density_scale(layer: BevelORMPaintLayer) -> Vector2:
	if layer != null:
		for texture: Texture2D in [layer.albedo, layer.normal, layer.orm, layer.height, layer.blend_mask]:
			if texture != null:
				var size := texture.get_size().max(Vector2.ONE)
				return REFERENCE_TEXTURE_SIZE / size

	return Vector2.ONE
