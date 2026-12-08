@tool
@icon("res://addons/bevel/assets/icons/godot_physics_body_3d.svg")
class_name BevelCollisionArtifact extends Resource
## Saved collision shapes, transforms, and authored-face metadata. The editor
## replaces the artifact after recompiling collision.

const GENERATOR_VERSION: int = 5

@export_storage var shapes: Array[Shape3D] = []:
	set(value):
		shapes = value.duplicate()
		shapes.make_read_only()

@export_storage var transforms: Array[Transform3D] = []:
	set(value):
		transforms = value.duplicate()
		transforms.make_read_only()

@export_storage var generator_version: int = 0
@export_storage var alternate: BevelCollisionArtifact
@export_storage var source_identity: String = ""
@export_storage var settings_identity: String = ""
@export_storage var effective_strategy: int = 0
@export_storage var status: int = 0
@export_storage var status_detail: String = ""
@export_storage var triangle_points: PackedVector3Array = PackedVector3Array()
## One source face ID per triangle. A value of [code]-1[/code] marks a synthetic cap.
@export_storage var triangle_source_faces: PackedInt64Array = PackedInt64Array()
@export_storage var triangle_render_surfaces: PackedInt32Array = PackedInt32Array()
@export_storage var triangle_shapes: PackedInt32Array = PackedInt32Array()


func _init() -> void:
	shapes.make_read_only()
	transforms.make_read_only()


func _has_complete_triangles() -> bool:
	var count := triangle_source_faces.size()

	return (
		triangle_points.size() == count * 3
		and triangle_render_surfaces.size() == count
		and triangle_shapes.size() == count
	)


## Checks shape, transform, and triangle metadata before attaching saved collision.
func is_consistent() -> bool:
	var count := triangle_source_faces.size()

	if shapes.size() != transforms.size() or not _has_complete_triangles():
		return false

	if status != 1:
		return status >= 0 and status <= 7 and shapes.is_empty() and effective_strategy == 0

	if shapes.is_empty() or effective_strategy < 1 or effective_strategy > 3:
		return false

	for index in shapes.size():
		var transform := transforms[index]
		var determinant := transform.basis.determinant()

		if not transform.is_finite() or not is_finite(determinant) or determinant == 0.0:
			return false

		if effective_strategy == 1 and not shapes[index] is ConcavePolygonShape3D:
			return false

		if effective_strategy != 1 and not shapes[index] is ConvexPolygonShape3D:
			return false

	for index in count:
		if (triangle_source_faces[index] < -1 or triangle_render_surfaces[index] < 0
			or triangle_shapes[index] < -1 or triangle_shapes[index] >= shapes.size()):
			return false

	for point in triangle_points:
		if not point.is_finite():
			return false

	return true


func resolve_for(
	source: BevelGeometry,
	preset: BevelPhysicsSettings,
	static_ancestor: bool,
	mesh_settings: BevelMeshSettings = null,
) -> BevelCollisionArtifact:
	if not preset.uses_ancestor():
		return null

	var current_source := BevelMeshSettings.collision_source_identity(source, mesh_settings)
	var strategy: int = preset.get("shape_mode") if "shape_mode" in preset else 0
	var max_hulls: int = preset.get("max_hulls") if "max_hulls" in preset else 32
	var tolerance: float = preset.get("approximation_tolerance") if "approximation_tolerance" in preset else 0.02
	var mode := 1 if strategy == 1 or (strategy == 0 and static_ancestor) else 3
	var hash := BevelCollisionFingerprint.new()
	hash.integer(GENERATOR_VERSION)
	hash.integer(mode)
	hash.integer(1)
	hash.integer(strategy)
	hash.integer(maxi(0, max_hulls))
	hash.double_value(tolerance)
	var identity := hash.finish()

	if settings_identity == identity:
		return self if generator_version == GENERATOR_VERSION and source_identity == current_source else null

	if (alternate and alternate.settings_identity == identity
		and alternate.generator_version == GENERATOR_VERSION
		and alternate.source_identity == current_source):
		return alternate

	return null


func intersect_segment(
	mesh_transform: Transform3D,
	from: Vector3,
	to: Vector3,
	shape: int = -1,
	hit_fraction := INF,
) -> Dictionary:
	var determinant := mesh_transform.basis.determinant()

	if (not from.is_finite() or not to.is_finite() or not mesh_transform.is_finite()
		or not is_finite(determinant) or determinant == 0.0 or not _has_complete_triangles()):
		return {}

	var inverse := mesh_transform.affine_inverse()

	if not inverse.is_finite():
		return {}

	var start := inverse * from
	var delta := inverse.basis * (to - from)
	if not start.is_finite() or not delta.is_finite():
		return {}

	var delta_length := _vector_length(delta)
	var nearest := INF
	var nearest_error := INF
	var triangle := -1
	var normal := Vector3.ZERO

	for index in triangle_source_faces.size():
		if triangle_source_faces[index] < 0 or (shape >= 0 and triangle_shapes[index] != shape):
			continue

		var first := index * 3
		var a := triangle_points[first]
		var edge_a := triangle_points[first + 1] - a
		var edge_b := triangle_points[first + 2] - a
		var length_a := _vector_length(edge_a)
		var length_b := _vector_length(edge_b)
		var volume := _triple_product(edge_a, delta, edge_b)

		if not is_finite(volume) or absf(volume) <= length_a * length_b * delta_length * 1.0e-7:
			continue

		var offset := start - a
		var u := _triple_product(offset, delta, edge_b) / volume
		var v := _triple_product(delta, offset, edge_a) / volume
		var t := _triple_product(edge_b, offset, edge_a) / volume

		var error := absf(t - hit_fraction) if is_finite(hit_fraction) else t

		if (u < -1.0e-6 or v < -1.0e-6 or u + v > 1.0 + 1.0e-6
			or not is_finite(t) or t < 0.0 or t > 1.0 or error >= nearest_error):
			continue

		nearest = t
		nearest_error = error
		triangle = index
		normal = (edge_a / length_a).cross(edge_b / length_b)

	if triangle < 0:
		return {}

	var hit := _triangle_metadata(triangle)
	hit.position = from.lerp(to, nearest)
	hit.normal = (inverse.basis.transposed() * normal).normalized()
	hit.distance = _vector_length(to - from) * nearest

	return hit


static func _triple_product(a: Vector3, b: Vector3, c: Vector3) -> float:
	return (
		a.x * (b.y * c.z - b.z * c.y)
		+ a.y * (b.z * c.x - b.x * c.z)
		+ a.z * (b.x * c.y - b.y * c.x)
	)


static func _vector_length(value: Vector3) -> float:
	return sqrt(value.x * value.x + value.y * value.y + value.z * value.z)


func _triangle_metadata(index: int) -> Dictionary:
	return {
		"source_face": triangle_source_faces[index],
		"surface": triangle_render_surfaces[index],
		"shape": triangle_shapes[index],
		"triangle": index,
	}
