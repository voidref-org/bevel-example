class_name BevelSurfaceQuery extends RefCounted
## Queries the saved, evaluated triangles of a native Bevel mesh.


## Returns position, normal, distance, render surface, and stable source face ID.
static func intersect_segment(node: MeshInstance3D, from: Vector3, to: Vector3) -> Dictionary:
	if not is_instance_valid(node) or not node.is_inside_tree():
		return {}

	var geometry: Variant = node.get_meta(&"_bevel_geometry", false)
	var artifact: Variant = node.get_meta(&"_bevel_collision", false)

	if not geometry is BevelGeometry or not artifact is BevelCollisionArtifact:
		return {}

	var settings := node.get_meta(&"bevel_settings", false) as BevelMeshSettings
	var source_identity := BevelMeshSettings.collision_source_identity(geometry, settings)
	var hit: Dictionary = {}

	for candidate: BevelCollisionArtifact in [artifact, artifact.alternate]:
		if (not candidate or candidate.generator_version != BevelCollisionArtifact.GENERATOR_VERSION
			or candidate.source_identity != source_identity or not candidate.is_consistent()):
			continue

		hit = candidate.intersect_segment(node.global_transform, from, to)

		if not hit.is_empty():
			break

	return _with_surface(node, geometry, hit, source_identity != geometry.collision_identity())


## Resolves a native raycast hit through the shape owner on its physics body or area.
static func resolve_ray_hit(hit: Dictionary, from: Vector3, to: Vector3) -> Dictionary:
	var collider: Variant = hit.get("collider")
	var shape: int = hit.get("shape", -1)
	var position: Variant = hit.get("position")

	if (not collider is CollisionObject3D or not is_instance_valid(collider)
		or shape < 0 or not position is Vector3):
		return {}

	var owner: int = collider.shape_find_owner(shape)
	var mesh := collider.shape_owner_get_owner(owner) as MeshInstance3D
	var runtime := BevelMeshRuntime.of(mesh)

	if not runtime or not runtime.geometry:
		return {}

	var surface := runtime.intersect_attached_piece(collider, owner, from, to, position)

	var identity := BevelMeshSettings.collision_source_identity(runtime.geometry, runtime.settings)

	return _with_surface(mesh, runtime.geometry, surface, identity != runtime.geometry.collision_identity())


static func _with_surface(
	node: MeshInstance3D,
	geometry: BevelGeometry,
	hit: Dictionary,
	evaluated: bool,
) -> Dictionary:
	if hit.has("source_face"):
		if not evaluated:
			hit.surface = geometry.render_surface(hit.source_face, hit.surface)

		hit.mesh = node

	return hit


## Runs a native raycast using the supplied mask and body/area options.
static func raycast(space: PhysicsDirectSpaceState3D, query: PhysicsRayQueryParameters3D) -> Dictionary:
	if not space or not query:
		return {}

	return resolve_ray_hit(space.intersect_ray(query), query.from, query.to)
