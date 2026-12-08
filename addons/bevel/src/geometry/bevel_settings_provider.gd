@tool
@icon("res://addons/bevel/assets/icons/settings_provider.svg")
class_name BevelSettingsProvider extends Node3D
## Supplies default settings to descendant Bevel meshes. A nearer provider
## can override settings within the same authored scene.

signal physics_settings_changed
signal visuals_settings_changed

const DEFAULT_SETTINGS := preload("res://addons/bevel/assets/presets/default_provider_settings.tres")

## Defaults supplied to descendant Bevel meshes in this scene.
@export var settings: BevelMeshSettings = DEFAULT_SETTINGS:
	set(value):
		if settings == value:
			return

		_disconnect_settings()
		settings = _owned_settings(value)
		_connect_settings()
		physics_settings_changed.emit()
		visuals_settings_changed.emit()

var _owned_presets: Dictionary[int, bool] = {}


func _init() -> void:
	settings = _default_settings()


## Returns the authored physics defaults. Empty and inherited values delegate
## to ancestor providers. [BevelNonePhysicsSettings] disables inherited physics.
func get_physics_settings() -> BevelPhysicsSettings:
	return settings.physics_settings if settings else null


func set_physics_settings(value: BevelPhysicsSettings) -> void:
	if not settings:
		settings = _default_settings()

	settings.physics_settings = value


## Returns the authored per-field visual defaults. An empty resource and
## unchecked fields delegate to ancestor providers.
func get_visuals_settings() -> BevelVisualsSettings:
	return settings.visuals_settings if settings else null


func set_visuals_settings(value: BevelVisualsSettings) -> void:
	if not settings:
		settings = _default_settings()

	settings.visuals_settings = value


func _default_settings() -> BevelMeshSettings:
	var result: BevelMeshSettings = DEFAULT_SETTINGS.local_copy()
	_owned_presets[result.get_instance_id()] = true

	return result


func _owned_settings(preset: BevelMeshSettings) -> BevelMeshSettings:
	if not preset or not preset.resource_local_to_scene or preset.get_instance_id() in _owned_presets:
		return preset

	return preset.local_copy()


func _connect_settings() -> void:
	if not settings:
		return

	if settings.resource_local_to_scene:
		_owned_presets[settings.get_instance_id()] = true

	settings.physics_settings_changed.connect(_physics_changed)
	settings.visuals_settings_changed.connect(_visuals_changed)


func _disconnect_settings() -> void:
	if not settings:
		return

	if settings.physics_settings_changed.is_connected(_physics_changed):
		settings.physics_settings_changed.disconnect(_physics_changed)

	if settings.visuals_settings_changed.is_connected(_visuals_changed):
		settings.visuals_settings_changed.disconnect(_visuals_changed)


func _physics_changed() -> void:
	physics_settings_changed.emit()


func _visuals_changed() -> void:
	visuals_settings_changed.emit()


func _validate_property(property: Dictionary) -> void:
	if property.name == &"settings":
		property.usage |= PROPERTY_USAGE_STORE_IF_NULL
