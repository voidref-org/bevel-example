@tool
class_name BevelPaintLayer extends Resource
## Editor label and optional thumbnail for one paint slot.

@export var label := "":
	set(value):
		label = value
		emit_changed()

@export var thumbnail: Texture2D:
	set(value):
		thumbnail = value
		emit_changed()


func _get_uv_reference_texture() -> Texture2D:
	return null
