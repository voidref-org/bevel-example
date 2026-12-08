@tool
class_name BevelShaderMaterial extends ShaderMaterial
## Shader material with Bevel texel density and a shader texture reference.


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

const AUTO_UV_REFERENCE := "Auto (Albedo)"
const ALBEDO_TERMS := ["albedo", "diffuse", "basecolor"]

## Shader texture used for texel density and hotspot fitting.
@export_enum("Auto (Albedo)") var uv_reference: String = AUTO_UV_REFERENCE:
	set(value):
		if uv_reference != value:
			uv_reference = value
			emit_changed()


func get_material_texture() -> Texture2D:
	if not shader:
		return null

	var uniforms := _texture_uniforms()

	if not uv_reference.is_empty() and uv_reference != AUTO_UV_REFERENCE:
		return _uniform_texture(uv_reference) if uv_reference in uniforms else null

	var best_texture: Texture2D
	var best_rank := 4

	for uniform_name in uniforms:
		var rank := _albedo_rank(uniform_name)

		if rank < best_rank:
			var texture := _uniform_texture(uniform_name)

			if texture:
				best_rank = rank
				best_texture = texture

	return best_texture


func _texture_uniforms() -> PackedStringArray:
	var names := PackedStringArray()

	if shader:
		for uniform in shader.get_shader_uniform_list():
			if uniform.get("hint_string") == "Texture2D":
				names.append(uniform.name)

	return names


func _uniform_texture(uniform_name: StringName) -> Texture2D:
	var texture := get_shader_parameter(uniform_name) as Texture2D

	return texture if texture else shader.get_default_texture_parameter(uniform_name) as Texture2D


func _albedo_rank(uniform_name: String) -> int:
	if uniform_name == "albedo_texture":
		return 0

	var lower := uniform_name.to_lower()

	if "mask" in lower:
		return 4

	var compact := lower.replace("_", "")
	var words := lower.split("_", false)
	var candidates := words.duplicate()

	for index in range(words.size() - 1):
		candidates.append(words[index] + words[index + 1])

	var rank := 4

	for term: String in ALBEDO_TERMS:
		if term in compact:
			return 1

		for word in candidates:
			if _one_edit_apart(word, term):
				rank = mini(rank, 2)
			elif word.length() >= 4 and term.begins_with(word):
				rank = mini(rank, 3)

	return rank


func _one_edit_apart(left: String, right: String) -> bool:
	var shorter := left if left.length() <= right.length() else right
	var longer := right if left.length() <= right.length() else left
	var prefix := 0

	while prefix < shorter.length() and shorter[prefix] == longer[prefix]:
		prefix += 1

	shorter = shorter.substr(prefix)
	longer = longer.substr(prefix)

	if longer.length() == shorter.length() + 1:
		return shorter == longer.substr(1)

	if shorter.length() != longer.length() or shorter.is_empty():
		return false

	return shorter.substr(1) == longer.substr(1) or (
		shorter.length() >= 2
		and shorter[0] == longer[1]
		and shorter[1] == longer[0]
		and shorter.substr(2) == longer.substr(2)
	)
