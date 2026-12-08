@tool
@icon("res://addons/bevel/assets/icons/settings.svg")
class_name BevelMeshSettings extends Resource
## Reusable authored physics and visual configuration. Presets are shared by
## default. Enable [member Resource.resource_local_to_scene] to copy on assignment.

enum VisualsContext { GAME, EDITOR, BEVEL }

signal physics_settings_changed
signal visuals_settings_changed

## Saved physics mode and defaults. Inherited settings select the nearest
## concrete provider within the scene. An empty value or
## [BevelNonePhysicsSettings] disables physics for a mesh.
@export var physics_settings: BevelPhysicsSettings = BevelInheritedPhysicsSettings.new():
	set(value):
		if physics_settings == value:
			return

		_disconnect(physics_settings, _physics_changed)
		physics_settings = _owned_physics(value)
		_connect(physics_settings, _physics_changed)
		_physics_changed()


@export_group("Visuals")
## Per-field visual overrides. Unchecked fields inherit ancestor defaults.
@export var visuals_settings: BevelVisualsSettings = BevelVisualsSettings.new():
	set(value):
		if visuals_settings == value:
			return

		var previous := visuals_settings
		visuals_settings = _owned_visuals(value)
		_update_visuals_connection(previous, visuals_settings)

## Visual overrides for the Godot editor. An empty value uses Visuals Settings.
@export var editor_visuals_settings: BevelInstanceVisualsSettings:
	set(value):
		if editor_visuals_settings == value:
			return

		var previous := editor_visuals_settings
		editor_visuals_settings = _owned_visuals(value) as BevelInstanceVisualsSettings
		_update_visuals_connection(previous, editor_visuals_settings)

## Visual overrides for Bevel mode. An empty value uses the editor visuals fallback.
@export var bevel_visuals_settings: BevelInstanceVisualsSettings:
	set(value):
		if bevel_visuals_settings == value:
			return

		var previous := bevel_visuals_settings
		bevel_visuals_settings = _owned_visuals(value) as BevelInstanceVisualsSettings
		_update_visuals_connection(previous, bevel_visuals_settings)

var _bevel_owner: WeakRef

var _owned_children: Dictionary[int, bool] = {}


func _init() -> void:
	visuals_settings.resource_local_to_scene = true
	_connect(physics_settings, _physics_changed)
	_connect(visuals_settings, _visuals_changed)


func _connect(resource: Resource, callback: Callable) -> void:
	if not resource:
		return

	if resource.resource_local_to_scene:
		_owned_children[resource.get_instance_id()] = true

	if not resource.changed.is_connected(callback):
		resource.changed.connect(callback, CONNECT_DEFERRED)


func _disconnect(resource: Resource, callback: Callable) -> void:
	if resource and resource.changed.is_connected(callback):
		resource.changed.disconnect(callback)


func _owned_physics(value: BevelPhysicsSettings) -> BevelPhysicsSettings:
	if not value or not value.resource_local_to_scene or value.get_instance_id() in _owned_children:
		return value

	var copy := value.duplicate() as BevelPhysicsSettings

	copy.resource_scene_unique_id = value.resource_scene_unique_id

	return copy


func _owned_visuals(value: BevelVisualsSettings) -> BevelVisualsSettings:
	if not value or not value.resource_local_to_scene or value.get_instance_id() in _owned_children:
		return value

	var copy := value.duplicate() as BevelVisualsSettings
	copy.resource_scene_unique_id = value.resource_scene_unique_id

	return copy


static func collision_source_identity(source: BevelGeometry, _settings: BevelMeshSettings) -> String:
	var identity := source.collision_identity()

	return identity




func _physics_changed() -> void:
	emit_changed()
	physics_settings_changed.emit()


func visuals_for_context(context: VisualsContext) -> BevelVisualsSettings:
	if context == VisualsContext.BEVEL and bevel_visuals_settings:
		return bevel_visuals_settings

	if context != VisualsContext.GAME and editor_visuals_settings:
		return editor_visuals_settings

	return visuals_settings


func _update_visuals_connection(
	previous: BevelVisualsSettings,
	current: BevelVisualsSettings,
) -> void:
	if previous not in [visuals_settings, editor_visuals_settings, bevel_visuals_settings]:
		_disconnect(previous, _visuals_changed)

	_connect(current, _visuals_changed)
	_visuals_changed()


func _visuals_changed() -> void:
	emit_changed()
	visuals_settings_changed.emit()


func local_copy() -> BevelMeshSettings:
	var copy := BevelMeshSettings.new()
	copy.resource_local_to_scene = true
	copy.resource_name = resource_name
	copy.resource_scene_unique_id = resource_scene_unique_id
	copy.physics_settings = physics_settings
	copy.visuals_settings = visuals_settings
	copy.editor_visuals_settings = editor_visuals_settings
	copy.bevel_visuals_settings = bevel_visuals_settings

	return copy


func _validate_property(property: Dictionary) -> void:
	if property.name in [&"physics_settings", &"visuals_settings"]:
		property.usage |= PROPERTY_USAGE_STORE_IF_NULL
