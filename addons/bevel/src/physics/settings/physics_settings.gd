@tool
@abstract
class_name BevelPhysicsSettings extends Resource


func _init() -> void:
	resource_local_to_scene = true


func is_inherited() -> bool:
	return false


func uses_ancestor() -> bool:
	return false


# ResourceSaver compares the native flag with Resource's default.
# Record shared presets explicitly because these scripts initialize it to true.
@export_storage var _shared := false:
	set(value):
		resource_local_to_scene = not value
	get:
		return not resource_local_to_scene
