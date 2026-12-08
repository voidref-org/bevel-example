@tool
class_name BevelAncestorAttachment extends RefCounted

var _target: CollisionObject3D
var _mesh_id: int
var _artifact: BevelCollisionArtifact
var _owners: PackedInt32Array
var _relative := Transform3D.IDENTITY
var _shapes: Array[Shape3D] = []
var _poses: Array[Transform3D] = []
var _reservation: int
var _token: RefCounted


func _init(
	target: CollisionObject3D,
	mesh: Node3D,
	artifact: BevelCollisionArtifact,
) -> void:
	_target = target
	_mesh_id = mesh.get_instance_id()
	_artifact = artifact


func piece_for(target: CollisionObject3D, owner: int) -> int:
	if target != _target or not _reserved(_target.get_shape_owners()):
		return -1

	var piece := _owners.find(owner)

	return piece if piece >= 0 and _matches_shape(piece) else -1


func sync(relative: Transform3D) -> void:
	var active := _target.get_shape_owners()

	if _reserved(active) and _pieces_intact(active):
		if _relative.is_equal_approx(relative):
			return

		if _relative.basis.is_equal_approx(relative.basis):
			var offset := relative.origin - _relative.origin

			for index in _owners.size():
				_poses[index].origin += offset
				_target.shape_owner_set_transform(_owners[index], _poses[index])

			_relative = relative

			if Engine.is_editor_hint():
				_target.update_gizmos()

			return

	retire()
	var mesh := instance_from_id(_mesh_id)

	for index in _artifact.shapes.size():
		var pose := relative * _artifact.transforms[index]
		var shape := _artifact.shapes[index]
		var scale := pose.basis.get_scale()

		if not scale.is_equal_approx(Vector3.ONE):
			shape = _scaled_shape(shape, scale)
			pose.basis = pose.basis.orthonormalized()

		var id := _target.create_shape_owner(mesh)
		_target.shape_owner_add_shape(id, shape)
		_target.shape_owner_set_transform(id, pose)
		_owners.append(id)
		_shapes.append(shape)
		_poses.append(pose)

	# Keep the greatest owner ID occupied until all of our owners are retired.
	_token = RefCounted.new()
	_reservation = _target.create_shape_owner(_token)
	_relative = relative
	_refresh_editor_target()


static func _scaled_shape(shape: Shape3D, scale: Vector3) -> Shape3D:
	if shape is ConvexPolygonShape3D:
		var scaled := shape.duplicate() as ConvexPolygonShape3D
		scaled.points = _scale_points(shape.points, scale)

		return scaled

	var source := shape as ConcavePolygonShape3D
	var scaled := source.duplicate() as ConcavePolygonShape3D
	scaled.set_faces(_scale_points(source.get_faces(), scale))

	return scaled


static func _scale_points(points: PackedVector3Array, scale: Vector3) -> PackedVector3Array:
	var scaled := points.duplicate()

	for index in scaled.size():
		scaled[index] *= scale

	return scaled


func retire() -> void:
	if not is_instance_valid(_target):
		return

	var had_pieces := not _owners.is_empty()
	var active := _target.get_shape_owners()
	var reserved := _reserved(active)

	for index in _owners.size():
		var id := _owners[index]

		if not _matches_owner(id, active):
			continue

		if reserved or (_matches_shape(index) and _target.shape_owner_get_transform(id) == _poses[index]):
			_target.remove_shape_owner(id)

	if reserved:
		_target.remove_shape_owner(_reservation)

	_token = null
	_owners.clear()
	_shapes.clear()
	_poses.clear()

	if had_pieces:
		_refresh_editor_target()


func _refresh_editor_target() -> void:
	if Engine.is_editor_hint() and _target.is_inside_tree():
		_target.update_gizmos()
		_target.update_configuration_warnings()


func _reserved(active: PackedInt32Array) -> bool:
	return _token != null and _reservation in active and _target.shape_owner_get_owner(_reservation) == _token


func _pieces_intact(active: PackedInt32Array) -> bool:
	for index in _owners.size():
		if not _matches_owner(_owners[index], active) or not _matches_shape(index):
			return false

	return true


func _matches_owner(id: int, active: PackedInt32Array) -> bool:
	if id not in active:
		return false

	var object := _target.shape_owner_get_owner(id)

	return object.get_instance_id() == _mesh_id if object else not is_instance_id_valid(_mesh_id)


func _matches_shape(index: int) -> bool:
	var id := _owners[index]

	return (
		_target.shape_owner_get_shape_count(id) == 1
		and _target.shape_owner_get_shape(id, 0) == _shapes[index]
	)


class MotionObserver extends Node3D:
	var synchronize: Callable

	func _ready() -> void:
		set_notify_transform(true)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_TRANSFORM_CHANGED and synchronize.is_valid():
			synchronize.call_deferred()
