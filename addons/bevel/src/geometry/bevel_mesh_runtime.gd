@tool
class_name BevelMeshRuntime extends Node3D
## Applies the saved mesh settings and contributes shapes to its physics ancestor.


signal collision_warning_changed(message: String)

const COLLISION_WARNING_SETTLE_MS := 250
const EDITOR_VISUALS_GROUP := &"_bevel_editor_visuals"
const EDITOR_MODE_META := &"_bevel_mode_active"
const GAME_BAKE_META := &"_bevel_game_bake"
const SUPPRESSED_OUTPUTS_META: StringName = &"_bevel_suppressed_outputs"
# Each projected field stores its applied value and whether it came from a viewport preset.
const MODE_VISUALS_META := &"_bevel_applied_mode_visuals"
const DEFAULT_SETTINGS := preload("res://addons/bevel/assets/presets/default_mesh_settings.tres")


static func of(node: Object) -> BevelMeshRuntime:
	if not is_instance_valid(node) or not node is MeshInstance3D:
		return null

	for child in node.get_children(true):
		if child is BevelMeshRuntime:
			return child

	return null


static func modifier_output(host: MeshInstance3D, key: String) -> MeshInstance3D:
	for child in host.get_children():
		if child is MeshInstance3D and child.get_meta(&"_bevel_modifier_output", "") == key:
			return child

	return null


static func create() -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.set_meta(&"bevel_settings", DEFAULT_SETTINGS.local_copy())
	var runtime := BevelMeshRuntime.new()
	runtime.name = &"BevelRuntime"
	node.add_child(runtime)
	runtime.owner = node

	return node


var mesh_node: MeshInstance3D:
	get:
		return get_parent() as MeshInstance3D

var geometry: BevelGeometry:
	get:
		return _owned_resource(&"_bevel_geometry") as BevelGeometry
	set(value):
		mesh_node.set_meta(&"_bevel_geometry", value.independent_copy() if value else null)
		_queue_refresh()

var settings: BevelMeshSettings:
	get:
		return _owned_resource(&"bevel_settings") as BevelMeshSettings
	set(value):
		var previous := settings

		if value == previous:
			return

		if value and value.resource_local_to_scene:
			if not value._bevel_owner or value._bevel_owner.get_ref() != mesh_node:
				value = value.local_copy()
				value._bevel_owner = weakref(mesh_node)

		mesh_node.set_meta(&"bevel_settings", value)
		_apply_visuals(previous)
		_previous_settings = settings
		_queue_refresh()

var collision_artifact: BevelCollisionArtifact:
	get:
		var value: Variant = mesh_node.get_meta(&"_bevel_collision", false)

		return value if value is BevelCollisionArtifact else null
	set(value):
		mesh_node.set_meta(&"_bevel_collision", value)
		_queue_refresh()

func _visuals_baseline() -> BevelVisualsSettings:
	var value: Variant = mesh_node.get_meta(&"_bevel_visuals_baseline", false)

	return value if value is BevelVisualsSettings else null


static func _copy_baseline(source: BevelVisualsSettings) -> BevelVisualsSettings:
	var copy := source.duplicate() as BevelVisualsSettings if source else BevelVisualsSettings.new()
	copy.resource_local_to_scene = true

	if source:
		copy.resource_scene_unique_id = source.resource_scene_unique_id

	return copy


# Signal and deferred callbacks expire with this script instance on replacement.
class RefreshObserver extends RefCounted:
	var mesh_id: int

	func _init(id: int) -> void:
		mesh_id = id

	func request() -> void:
		var node := instance_from_id(mesh_id) as BevelMeshRuntime

		if node:
			node._queue_refresh()

	func flush() -> void:
		var node := instance_from_id(mesh_id) as BevelMeshRuntime

		if node and node._queued:
			node._refresh()


var _refresh_observer := RefreshObserver.new(get_instance_id())
var _source: BevelGeometry
var _preset: BevelMeshSettings
var _saved_collision: BevelCollisionArtifact
var _previous_settings: BevelMeshSettings
var _dependencies: Array[Signal] = []
var _last_owner: Node
var _last_scene_path := ""
var _queued := false
var _ancestor_target: CollisionObject3D
var _ancestor_candidate: BevelCollisionArtifact
var _ancestor_observer: BevelAncestorAttachment.MotionObserver
var _ancestor: CollisionObject3D
var _artifact: BevelCollisionArtifact
var _ancestor_attachment: BevelAncestorAttachment
var _collision_warning := ""
var _pending_collision_warning := ""
var _collision_warning_deadline := 0


func _owned_resource(key: StringName) -> Resource:
	var value: Variant = mesh_node.get_meta(key, false)

	if not value is BevelGeometry and not value is BevelMeshSettings:
		return null

	var resource: Resource = value

	if resource.resource_local_to_scene:
		var previous: WeakRef = resource._bevel_owner
		var mesh := mesh_node

		if not previous or previous.get_ref() != mesh:
			if previous or resource is BevelMeshSettings:
				resource = resource.independent_copy() if resource is BevelGeometry else resource.local_copy()
				mesh.set_meta(key, resource)

			resource._bevel_owner = weakref(mesh)

	return resource


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_PARENTED:
			if mesh_node:
				_owned_resource(&"_bevel_geometry")
				_owned_resource(&"bevel_settings")

				if not Engine.is_editor_hint() and mesh_node.has_meta(MODE_VISUALS_META):
					_apply_visuals()
		NOTIFICATION_POST_ENTER_TREE:
			var has_mesh := mesh_node != null
			set_notify_transform(has_mesh)
			set_process_internal(has_mesh)

			if has_mesh and Engine.is_editor_hint():
				add_to_group(EDITOR_VISUALS_GROUP)

			if has_mesh:
				_suppress_inherited_outputs()

			_refresh()
		NOTIFICATION_ENTER_WORLD:
			_queue_refresh()
		NOTIFICATION_EXIT_WORLD, NOTIFICATION_EXIT_TREE:
			_disconnect_dependencies()
			_watch_ancestor(null)
			_clear_collision(true)
			_pending_collision_warning = _collision_warning
		NOTIFICATION_INTERNAL_PROCESS:
			_update_runtime()
		NOTIFICATION_TRANSFORM_CHANGED:
			_sync_transform()


func _update_runtime() -> void:
	if _has_visual_outputs:
		_sync_output_visuals()

	if geometry != _source or settings != _preset or collision_artifact != _saved_collision or mesh_node.owner != _last_owner or mesh_node.scene_file_path != _last_scene_path:
		_queue_refresh()

	if not _queued and _pending_collision_warning != _collision_warning and Time.get_ticks_msec() >= _collision_warning_deadline:
		_stage_collision_warning()

		if Time.get_ticks_msec() >= _collision_warning_deadline:
			_collision_warning = _pending_collision_warning
			collision_warning_changed.emit(_collision_warning)
			update_configuration_warnings()


func _get_configuration_warnings() -> PackedStringArray:
	var warning := get_editor_collision_warning() if mesh_node else get_collision_warning()

	return PackedStringArray() if warning.is_empty() else PackedStringArray([warning])


func get_editor_collision_warning() -> String:
	return _collision_warning


func has_collision() -> bool:
	return _ancestor_attachment != null


func get_collision_warning() -> String:
	if not mesh_node:
		return "Place BevelRuntime directly under a MeshInstance3D."

	var preset := _effective_physics()
	var target := _collision_ancestor()

	if not preset or not preset.uses_ancestor() or not target:
		return ""

	if not _supports_ancestor_target(target):
		return "Place this mesh below a supported physics body or Area3D."

	var compiled := _matching_artifact(preset)

	if not compiled:
		return "Saved collision is outdated." if collision_artifact else "Saved collision is missing."

	if not compiled.is_consistent():
		return "Saved collision data is incomplete. Rebuild collision in the editor."

	if not _supports_ancestor_strategy(target, compiled):
		return "Choose Auto or a convex strategy for this ancestor body or area."

	if not _supports_ancestor_transform(target, compiled):
		return "Use positive uniform scale on the collision ancestor and remove shear from the mesh."

	return compiled.status_detail


func _effective_physics() -> BevelPhysicsSettings:
	var preset := settings.physics_settings if settings else null

	if not preset or not preset.is_inherited():
		return preset

	var parent := mesh_node.get_parent() if mesh_node.scene_file_path.is_empty() else null

	while parent:
		if parent is BevelSettingsProvider:
			var inherited: BevelPhysicsSettings = parent.get_physics_settings()

			if inherited and not inherited.is_inherited():
				return inherited

		if parent == mesh_node.owner or not parent.scene_file_path.is_empty():
			break

		parent = parent.get_parent()

	var target := _collision_ancestor()

	if _supports_ancestor_target(target):
		return BevelAncestorCollisionSettings.new()

	return null


func _collision_ancestor() -> CollisionObject3D:
	var parent := mesh_node.get_parent()

	while parent and not parent is CollisionObject3D:
		parent = parent.get_parent()

	return parent as CollisionObject3D


func _queue_refresh() -> void:
	if not _queued:
		_queued = true
		_refresh_observer.flush.call_deferred()


func _refresh() -> void:
	_queued = false

	if not is_inside_tree() or not mesh_node:
		return

	_observe_dependencies()
	_last_owner = mesh_node.owner
	_last_scene_path = mesh_node.scene_file_path
	_source = geometry
	_preset = settings
	_saved_collision = collision_artifact
	_apply_visuals(_previous_settings)
	_previous_settings = settings

	var preset := _effective_physics()
	var target := _collision_ancestor() if preset and preset.uses_ancestor() else null
	var compiled := _matching_artifact(preset) if target else null

	if compiled and (compiled.status != 1 or not compiled.is_consistent() or not _supports_ancestor_strategy(target, compiled)):
		compiled = null

	_watch_ancestor(target if compiled else null, compiled)

	if compiled and not _supports_ancestor_transform(target, compiled):
		compiled = null

	if _artifact != compiled or _ancestor != target:
		_clear_collision()

	if compiled:
		_artifact = compiled
		_attach_shapes(target)

	if Engine.is_editor_hint():
		_stage_collision_warning()


func _stage_collision_warning() -> void:
	var warning := get_collision_warning()

	if warning != _pending_collision_warning:
		_pending_collision_warning = warning
		_collision_warning_deadline = Time.get_ticks_msec() + COLLISION_WARNING_SETTLE_MS


static func _supports_ancestor_target(target: CollisionObject3D) -> bool:
	return target is StaticBody3D or target is RigidBody3D or target is CharacterBody3D or target is Area3D


static func _supports_ancestor_strategy(target: CollisionObject3D, artifact: BevelCollisionArtifact) -> bool:
	return _supports_ancestor_target(target) and (target is StaticBody3D or artifact.effective_strategy != 1)


func owns_attached_piece(target: CollisionObject3D, owner: int) -> bool:
	return _ancestor_attachment != null and _ancestor_attachment.piece_for(target, owner) >= 0


func intersect_attached_piece(
	target: CollisionObject3D,
	owner: int,
	from: Vector3,
	to: Vector3,
	position: Vector3,
) -> Dictionary:
	var source := geometry

	if (not _ancestor_attachment or not _artifact or not source
		or _artifact.source_identity != BevelMeshSettings.collision_source_identity(source, settings)):
		return {}

	var piece := _ancestor_attachment.piece_for(target, owner)

	if piece < 0:
		return {}

	var fraction := INF

	if _artifact.effective_strategy == 1:
		var segment := to - from
		var length_squared := segment.length_squared()

		if length_squared <= 0.0 or not is_finite(length_squared):
			return {}

		fraction = (position - from).dot(segment) / length_squared

	return _artifact.intersect_segment(mesh_node.global_transform, from, to, piece, fraction)


func _supports_ancestor_transform(target: CollisionObject3D, artifact: BevelCollisionArtifact) -> bool:
	if not is_inside_tree():
		return true

	if not _supports_shape_transform(target.global_transform, true):
		return false

	var relative := target.global_transform.affine_inverse() * mesh_node.global_transform

	for piece in artifact.transforms:
		if not _supports_shape_transform(relative * piece):
			return false

	return true


static func _supports_shape_transform(pose: Transform3D, uniform := false) -> bool:
	var basis := pose.basis
	var scale := Vector3(basis.x.length(), basis.y.length(), basis.z.length())
	var determinant := basis.determinant()

	if (not pose.is_finite() or not is_finite(determinant) or determinant <= 0.0
		or not scale.is_finite() or scale.x <= 0.0 or scale.y <= 0.0 or scale.z <= 0.0):
		return false

	if uniform and (absf(scale.y / scale.x - 1.0) > 0.0001 or absf(scale.z / scale.x - 1.0) > 0.0001):
		return false

	var x := basis.x / scale.x
	var y := basis.y / scale.y
	var z := basis.z / scale.z

	return absf(x.dot(y)) < 0.0001 and absf(x.dot(z)) < 0.0001 and absf(y.dot(z)) < 0.0001


func _matching_artifact(preset: BevelPhysicsSettings) -> BevelCollisionArtifact:
	if not collision_artifact or not geometry or not preset:
		return null

	var static_ancestor := preset.uses_ancestor() and _collision_ancestor() is StaticBody3D

	return collision_artifact.resolve_for(geometry, preset, static_ancestor, settings)


func _clear_collision(deferred := false) -> void:
	if _ancestor_attachment:
		if deferred:
			var attachment := _ancestor_attachment
			(func() -> void: attachment.retire()).call_deferred()
		else:
			_ancestor_attachment.retire()

		_ancestor_attachment = null

	_ancestor = null
	_artifact = null


func _attach_shapes(target: CollisionObject3D) -> void:
	if _ancestor == target:
		return

	_ancestor = target
	_ancestor_attachment = BevelAncestorAttachment.new(
		target,
		mesh_node,
		_artifact,
	)

	_sync_transform()


func _watch_ancestor(target: CollisionObject3D, candidate: BevelCollisionArtifact = null) -> void:
	_ancestor_candidate = candidate

	if is_instance_valid(_ancestor_target) and _ancestor_target == target:
		return

	if is_instance_valid(_ancestor_observer):
		_ancestor_observer.synchronize = Callable()
		_ancestor_observer.queue_free()
		_ancestor_observer = null

	_ancestor_target = target

	if target:
		_install_ancestor_observer.call_deferred()


func _install_ancestor_observer() -> void:
	if not is_inside_tree() or not is_instance_valid(_ancestor_target) or is_instance_valid(_ancestor_observer):
		return

	_ancestor_observer = BevelAncestorAttachment.MotionObserver.new()
	_ancestor_observer.synchronize = _sync_ancestor_target
	_ancestor_target.add_child(_ancestor_observer, false, Node.INTERNAL_MODE_BACK)
	_sync_ancestor_target()


func _sync_ancestor_target() -> void:
	if not is_instance_valid(_ancestor_target):
		return

	var branch: Node3D = mesh_node

	while branch and branch != _ancestor_target:
		if branch.is_set_as_top_level() or branch.is_scale_disabled():
			break

		branch = branch.get_parent_node_3d()

	if branch == _ancestor_target:
		return

	if is_instance_valid(_ancestor):
		_sync_transform()
	elif _supports_ancestor_transform(_ancestor_target, _ancestor_candidate):
		_queue_refresh()


func _sync_transform() -> void:
	if not is_inside_tree():
		return

	if is_instance_valid(_ancestor):
		if not _supports_ancestor_transform(_ancestor, _artifact):
			_queue_refresh()
			return

		var relative := _ancestor.global_transform.affine_inverse() * mesh_node.global_transform
		_ancestor_attachment.sync(relative)
	elif _ancestor_candidate:
		_queue_refresh()


func _observe_dependencies() -> void:
	_disconnect_dependencies()

	if settings:
		_dependencies.append(settings.changed)

	if geometry:
		_dependencies.append(geometry.changed)

	if collision_artifact:
		_dependencies.append(collision_artifact.changed)

	var parent := mesh_node.get_parent() if mesh_node.scene_file_path.is_empty() else null

	while parent:
		if parent is BevelSettingsProvider:
			_dependencies.append(parent.physics_settings_changed)
			_dependencies.append(parent.visuals_settings_changed)

		if parent == mesh_node.owner or not parent.scene_file_path.is_empty():
			break

		parent = parent.get_parent()

	for dependency in _dependencies:
		dependency.connect(_refresh_observer.request)


func _disconnect_dependencies() -> void:
	for dependency in _dependencies:
		if is_instance_id_valid(dependency.get_object_id()) and dependency.is_connected(_refresh_observer.request):
			dependency.disconnect(_refresh_observer.request)

	_dependencies.clear()


const VISUAL_PROPERTIES := [
	"visible", "transparency", "cast_shadow", "gi_mode", "lightmap_texel_scale",
	"material_override", "material_overlay", "visibility_range_begin", "visibility_range_end",
	"visibility_range_begin_margin", "visibility_range_end_margin", "visibility_range_fade_mode",
]
var _has_visual_outputs := false
var _applied_visuals: Dictionary = {}
var _material_bindings: Array = [null, null, null, null]


func _refresh_editor_visuals() -> void:
	if mesh_node:
		_apply_visuals()


func _visuals_context() -> BevelMeshSettings.VisualsContext:
	if not Engine.is_editor_hint():
		return BevelMeshSettings.VisualsContext.GAME

	var tree := get_tree() if is_inside_tree() else null

	if tree and tree.get_meta(GAME_BAKE_META, false):
		return BevelMeshSettings.VisualsContext.GAME

	if tree and tree.get_meta(EDITOR_MODE_META, false):
		return BevelMeshSettings.VisualsContext.BEVEL

	return BevelMeshSettings.VisualsContext.EDITOR


func _visual_presets() -> Dictionary[int, BevelMeshSettings]:
	var presets: Dictionary[int, BevelMeshSettings] = {get_instance_id(): settings}

	var parent := mesh_node.get_parent() if mesh_node.scene_file_path.is_empty() else null

	while parent:
		if parent is BevelSettingsProvider:
			presets[parent.get_instance_id()] = parent.settings

		if parent == mesh_node.owner or not parent.scene_file_path.is_empty():
			break

		parent = parent.get_parent()

	return presets


func game_materials() -> Array:
	var presets := _visual_presets()

	return [
		_game_visual_value("material_override", presets),
		_game_visual_value("material_overlay", presets),
	]


func game_instance_visuals() -> Dictionary:
	var presets := _visual_presets()
	var values := {}

	for field: String in VISUAL_PROPERTIES:
		values[_native_visual_field(field)] = _game_visual_value(field, presets)

	return values


func game_lightmap_inputs() -> Array:
	var presets := _visual_presets()

	return [
		_game_visual_value("visible", presets),
		_game_visual_value("gi_mode", presets),
		_game_visual_value("lightmap_texel_scale", presets),
	]


func _game_override(presets: Dictionary[int, BevelMeshSettings], flag: String) -> BevelVisualsSettings:
	for preset: BevelMeshSettings in presets.values():
		var layer := preset.visuals_settings if preset else null

		if layer and layer.get(flag):
			return layer

	return null


func _game_visual_value(field: String, presets: Dictionary[int, BevelMeshSettings]) -> Variant:
	var layer := _game_override(presets, field + "_override")

	return layer.get(field) if layer else _native_visual_value(field)


static func _matches_native_visual(current: Variant, expected: Variant) -> bool:
	# GeometryInstance3D stores these floats in single precision.
	return current == expected or (
		current is float and expected is float and current == PackedFloat32Array([expected])[0]
	)


static func _native_visual_field(field: String) -> String:
	return "gi_lightmap_texel_scale" if field == "lightmap_texel_scale" else field


func _native_visual_value(field: String) -> Variant:
	var current: Variant = mesh_node.get(_native_visual_field(field))
	var mode_values: Dictionary = mesh_node.get_meta(MODE_VISUALS_META, {})
	var baseline := _visuals_baseline()
	var projection: Array = mode_values.get(field, [])

	if (baseline and baseline.get(field + "_override") and not projection.is_empty()
		and _matches_native_visual(current, projection[0])):
		return baseline.get(field)

	return current


func native_material_override() -> Material:
	return _native_visual_value("material_override") as Material


func native_gi_mode() -> int:
	return int(_native_visual_value("gi_mode"))


func set_native_material_override(value: Material) -> void:
	var baseline := _visuals_baseline()
	var mode_values: Dictionary = mesh_node.get_meta(MODE_VISUALS_META, {})

	if baseline and baseline.material_override_override and mode_values.has("material_override"):
		baseline = _copy_baseline(baseline)
		baseline.material_override = value
		mesh_node.set_meta(&"_bevel_visuals_baseline", baseline)
		mesh_node.material_override = mode_values["material_override"][0]
	else:
		mesh_node.material_override = value


func _apply_visuals(previous_local: BevelMeshSettings = null) -> void:
	var presets := _visual_presets()
	var has_viewport_presets := presets.values().any(
		func(preset: BevelMeshSettings) -> bool:
			return preset != null and (preset.editor_visuals_settings or preset.bevel_visuals_settings)
	)
	var saved := _visuals_baseline()
	var baseline := saved
	var saved_mode_values: Dictionary = mesh_node.get_meta(MODE_VISUALS_META, {})
	var mode_values := saved_mode_values.duplicate()
	var context := _visuals_context()

	for field: String in VISUAL_PROPERTIES:
		var flag := field + "_override"
		var native_field := _native_visual_field(field)
		var current: Variant = mesh_node.get(native_field)
		var projection: Array = saved_mode_values.get(field, [])
		var selected := false

		for id: int in presets:
			var preset := presets[id]
			var layer := preset.visuals_for_context(context) if preset else null

			if layer and layer.get(flag):
				var native_edit := not projection.is_empty() and not _matches_native_visual(current, projection[0])

				if not baseline or not baseline.get(flag) or native_edit:
					if baseline == saved:
						baseline = _copy_baseline(saved)

					baseline.set(field, current)
					baseline.set(flag, true)

				var desired: Variant = layer.get(field)

				if not _matches_native_visual(current, desired):
					mesh_node.set(native_field, desired)

				var applied: Variant = mesh_node.get(native_field)
				var mode_specific := layer != preset.visuals_settings

				if context != BevelMeshSettings.VisualsContext.GAME:
					mode_values[field] = [applied, mode_specific]
				else:
					mode_values.erase(field)

				_applied_visuals[field] = [
					id,
					preset,
					applied,
					mode_specific,
				]
				selected = true
				break

		if selected or not baseline or not baseline.get(flag):
			continue

		var previous: Array = _applied_visuals.get(field, [])
		var old_layer := previous_local.visuals_for_context(context) if previous_local else null

		if previous.is_empty() and projection.is_empty() and old_layer and old_layer.get(flag):
			previous = [
				get_instance_id(),
				previous_local,
				old_layer.get(field),
				old_layer != previous_local.visuals_settings,
			]

		if previous.is_empty() and not is_inside_tree() and projection.is_empty():
			continue

		var restore := false

		if not previous.is_empty():
			var provider_present := presets.has(previous[0])
			var preset: BevelMeshSettings = presets.get(previous[0])
			var replaced: bool = provider_present and preset != previous[1]
			restore = _matches_native_visual(current, previous[2]) and (
				previous[3] or replaced or has_viewport_presets
			)
		elif not projection.is_empty():
			# Game-only presets keep the existing native value when unchecked.
			# Viewport presets keep the authored baseline across mode changes.
			restore = _matches_native_visual(current, projection[0]) and (
				projection[1] or has_viewport_presets
			)
		elif context != BevelMeshSettings.VisualsContext.GAME:
			var game := _game_override(presets, flag)
			restore = game != null and _matches_native_visual(current, game.get(field))

		if restore:
			mesh_node.set(native_field, baseline.get(field))

		if baseline == saved:
			baseline = _copy_baseline(saved)

		baseline.set(flag, false)
		_applied_visuals.erase(field)
		mode_values.erase(field)

	if mode_values != saved_mode_values:
		mesh_node.set_meta(MODE_VISUALS_META, null if mode_values.is_empty() else mode_values)

	if baseline != saved:
		var managed := VISUAL_PROPERTIES.any(
			func(field: String) -> bool: return baseline.get(field + "_override")
		)
		mesh_node.set_meta(&"_bevel_visuals_baseline", baseline if managed else null)

	if Engine.is_editor_hint():
		var materials := [
			mesh_node.material_override,
			mesh_node.material_overlay,
			_game_visual_value("material_override", presets),
			_game_visual_value("material_overlay", presets),
		]

		if materials != _material_bindings:
			_material_bindings = materials
			mesh_node.notify_property_list_changed()


	_sync_output_visuals()


func _suppress_inherited_outputs() -> void:
	var suppressed: PackedStringArray = mesh_node.get_meta(
		SUPPRESSED_OUTPUTS_META,
		PackedStringArray(),
	)

	for output_name in suppressed:
		var child := mesh_node.get_node_or_null(NodePath(output_name)) as MeshInstance3D

		if child and child.has_meta(&"_bevel_modifier_output"):
			child.hide()
			child.queue_free()


func _sync_output_visuals() -> void:
	_has_visual_outputs = false

	for child in mesh_node.get_children():
		if not child is MeshInstance3D or not child.has_meta(&"_bevel_follow_host_visuals"):
			continue

		_has_visual_outputs = true

		_copy_output_visuals(mesh_node, child)


func _project_baked_output_visuals(host: MeshInstance3D) -> void:
	for child in host.get_children():
		if child is MeshInstance3D and child.has_meta(&"_bevel_follow_host_visuals"):
			_copy_output_visuals(host, child)


static func _copy_output_visuals(host: MeshInstance3D, child: MeshInstance3D) -> void:
	if child.layers != host.layers:
		child.layers = host.layers

	for field: String in VISUAL_PROPERTIES:
		if field == "visible" or (field == "gi_mode" and not child.has_meta(&"_bevel_follow_host_gi")):
			continue

		var property := _native_visual_field(field)
		var value: Variant = host.get(property)

		if not _matches_native_visual(child.get(property), value):
			child.set(property, value)
