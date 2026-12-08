@tool
@icon("res://addons/bevel/assets/icons/uv-hotspots.svg")
class_name BevelHotspotLayout extends Resource
## Normalized atlas rectangles reusable across materials and texture resolutions.

## Optional editor image. Each material supplies its own rendered texture.
@export var preview_texture: Texture2D:
	set(value):
		if preview_texture != value:
			preview_texture = value
			emit_changed()

## Atlas rectangles. Overlapping rectangles are allowed for alternative fits.
@export var patches: Array[BevelHotspotPatch] = []:
	set(value):
		if value.has(null):
			return

		for patch in patches:
			if patch.changed.is_connected(emit_changed):
				patch.changed.disconnect(emit_changed)

		patches = value.duplicate()

		for patch in patches:
			if not patch.changed.is_connected(emit_changed):
				patch.changed.connect(emit_changed)

		emit_changed()
	get:
		return patches.duplicate()


func set_patch_order(value: Array) -> void:
	var typed: Array[BevelHotspotPatch] = []
	typed.assign(value)
	patches = typed
