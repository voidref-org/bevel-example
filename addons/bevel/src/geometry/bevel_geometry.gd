@tool
@icon("res://addons/bevel/assets/icons/selection_vertex.svg")
class_name BevelGeometry extends Resource
## Persisted geometry source. IDs are positive and scoped to their element type.
## Zero denotes an absent twin.

@export_storage var schema_version: int = 1:
	set(value):
		schema_version = value
		_source_changed()

@export_storage var vertex_ids: PackedInt64Array = PackedInt64Array():
	set(value):
		vertex_ids = value.duplicate()
		_source_changed()
	get:
		return vertex_ids.duplicate()

@export_storage var positions: PackedVector3Array = PackedVector3Array():
	set(value):
		positions = value.duplicate()
		_source_changed()
	get:
		return positions.duplicate()

## Packed pairs of face ID and first half-edge ID.
@export_storage var faces: PackedInt64Array = PackedInt64Array():
	set(value):
		faces = value.duplicate()
		_surface_by_face.clear()
		_surface_index_dirty = true
		_source_changed()
	get:
		return faces.duplicate()

## Packed groups of half-edge ID, origin vertex ID, face ID, next ID, and twin ID.
@export_storage var half_edges: PackedInt64Array = PackedInt64Array():
	set(value):
		half_edges = value.duplicate()
		_source_changed()
	get:
		return half_edges.duplicate()

## Packed triples of loose edge ID and its two vertex IDs.
@export_storage var loose_edges: PackedInt64Array = PackedInt64Array():
	set(value):
		loose_edges = value.duplicate()
		_source_changed()
	get:
		return loose_edges.duplicate()

## Vertex flags in vertex storage order. Empty means zero for every vertex.
@export_storage var vertex_flags: PackedInt64Array = PackedInt64Array():
	set(value):
		vertex_flags = value.duplicate()
		_source_changed()
	get:
		return vertex_flags.duplicate()

## Face flags in face storage order. Empty means zero for every face.
@export_storage var face_flags: PackedInt64Array = PackedInt64Array():
	set(value):
		face_flags = value.duplicate()
		_source_changed()
	get:
		return face_flags.duplicate()

## Directed edge flags in half-edge storage order. Empty means zero for every half-edge.
@export_storage var half_edge_flags: PackedInt64Array = PackedInt64Array():
	set(value):
		half_edge_flags = value.duplicate()
		_source_changed()
	get:
		return half_edge_flags.duplicate()

@export_storage var half_edge_smoothing: PackedFloat32Array = PackedFloat32Array():
	set(value):
		half_edge_smoothing = value.duplicate()
		_source_changed()
	get:
		return half_edge_smoothing.duplicate()

@export_storage var corner_uvs: PackedVector2Array = PackedVector2Array():
	set(value):
		corner_uvs = value.duplicate()
		_source_changed()
	get:
		return corner_uvs.duplicate()

@export_storage var face_densities: PackedFloat32Array = PackedFloat32Array():
	set(value):
		face_densities = value.duplicate()
		_source_changed()
	get:
		return face_densities.duplicate()

@export_storage var face_uv_locks: PackedByteArray = PackedByteArray():
	set(value):
		face_uv_locks = value.duplicate()
		_source_changed()
	get:
		return face_uv_locks.duplicate()

@export_storage var face_uv_normalized: PackedByteArray = PackedByteArray():
	set(value):
		face_uv_normalized = value.duplicate()
		_source_changed()
	get:
		return face_uv_normalized.duplicate()

@export_storage var face_hotspot_patches: PackedInt64Array = PackedInt64Array():
	set(value):
		face_hotspot_patches = value.duplicate()
		_source_changed()
	get:
		return face_hotspot_patches.duplicate()

@export_storage var face_tags: PackedStringArray = PackedStringArray():
	set(value):
		face_tags = value.duplicate()
		_source_changed()
	get:
		return face_tags.duplicate()

@export_storage var face_paint: Array = []:
	set(value):
		face_paint = value.duplicate(true)
		_source_changed()
	get:
		return face_paint.duplicate(true)

## Surface dictionaries with detached containers and shared Material resources.
@export_storage var surface_materials: Array = []:
	set(value):
		surface_materials = value.duplicate(true)
		_surface_by_face.clear()
		_surface_index_dirty = true
		_source_changed()
	get:
		return surface_materials.duplicate(true)

@export_storage var face_materials: PackedInt32Array = PackedInt32Array():
	set(value):
		face_materials = value.duplicate()
		_surface_by_face.clear()
		_surface_index_dirty = true
		_source_changed()
	get:
		return face_materials.duplicate()

var _bevel_owner: WeakRef

var _revision: int = 0
var _replacing := false
var _surface_by_face: Dictionary[int, int] = {}
var _surface_index_dirty := true


func _init() -> void:
	resource_local_to_scene = true


func _validate_property(property: Dictionary) -> void:
	if property.name in [
		"loose_edges", "half_edge_smoothing", "corner_uvs", "face_densities", "face_uv_locks",
		"face_uv_normalized", "face_hotspot_patches", "face_tags", "face_paint",
		"surface_materials", "face_materials", "vertex_flags", "face_flags", "half_edge_flags",
	] and get(property.name).is_empty():
		property.usage &= ~PROPERTY_USAGE_STORAGE


func _replace_source(values: Dictionary) -> void:
	_replacing = true

	schema_version = values["schema_version"]
	vertex_ids = values["vertex_ids"]
	positions = values["positions"]
	faces = values["faces"]
	half_edges = values["half_edges"]
	loose_edges = values.get("loose_edges", PackedInt64Array())
	vertex_flags = values["vertex_flags"]
	face_flags = values["face_flags"]
	half_edge_flags = values["half_edge_flags"]
	half_edge_smoothing = values["half_edge_smoothing"]
	corner_uvs = values["corner_uvs"]
	face_densities = values["face_densities"]
	face_uv_locks = values["face_uv_locks"]
	face_uv_normalized = values["face_uv_normalized"]
	face_hotspot_patches = values["face_hotspot_patches"]
	face_tags = values["face_tags"]
	face_paint = values["face_paint"]
	surface_materials = values["surface_materials"]
	face_materials = values["face_materials"]

	_replacing = false
	_source_changed()


func _source_changed() -> void:
	if not _replacing:
		_revision += 1
		emit_changed()


var _identity_revision := -1
var _collision_identity := ""


## Computes a fingerprint of spatial topology. UV and material edits leave it unchanged.
func collision_identity() -> String:
	if _identity_revision == _revision:
		return _collision_identity

	var hash := BevelCollisionFingerprint.new()
	hash.integer(schema_version)
	hash.integers(vertex_ids)
	hash.integer(positions.size())

	for point in positions:
		hash.float_value(point.x)
		hash.float_value(point.y)
		hash.float_value(point.z)

	hash.integers(faces)
	hash.integers(half_edges)
	_collision_identity = hash.finish()
	_identity_revision = _revision

	return _collision_identity


func paint_sample_count() -> int:
	var count := 0

	for paint in face_paint:
		if paint is Dictionary and paint.get("weights") is PackedColorArray:
			count += paint.weights.size()

	return count


## Returns an independent source resource. Referenced materials remain shared.
func independent_copy() -> BevelGeometry:
	var copy := BevelGeometry.new()
	copy.resource_scene_unique_id = resource_scene_unique_id
	copy._replace_source({
		"schema_version": schema_version,
		"vertex_ids": vertex_ids,
		"positions": positions,
		"faces": faces,
		"half_edges": half_edges,
		"loose_edges": loose_edges,
		"vertex_flags": vertex_flags,
		"face_flags": face_flags,
		"half_edge_flags": half_edge_flags,
		"half_edge_smoothing": half_edge_smoothing,
		"corner_uvs": corner_uvs,
		"face_densities": face_densities,
		"face_uv_locks": face_uv_locks,
		"face_uv_normalized": face_uv_normalized,
		"face_hotspot_patches": face_hotspot_patches,
		"face_tags": face_tags,
		"face_paint": face_paint,
		"surface_materials": surface_materials,
		"face_materials": face_materials,
	})

	return copy


func render_surface(face: int, fallback: int) -> int:
	if _surface_index_dirty:
		_surface_by_face = _build_surface_index()
		_surface_index_dirty = false

	return _surface_by_face.get(face, fallback)


func _build_surface_index() -> Dictionary[int, int]:
	var face_records := faces
	var material_slots := face_materials
	var palette_size := maxi(1, surface_materials.size())
	@warning_ignore("integer_division")
	var count := face_records.size() / 2

	if face_records.size() % 2 != 0 or (not material_slots.is_empty() and material_slots.size() != count):
		return {}

	var ranks: Dictionary[int, int] = {}

	for slot in material_slots:
		if slot < 0 or slot >= palette_size:
			return {}

		ranks[slot] = 0

	var slots := ranks.keys()
	slots.sort()

	for index in slots.size():
		ranks[slots[index]] = index

	var by_face: Dictionary[int, int] = {}

	for index in count:
		var face := face_records[index * 2]

		if face <= 0 or face_records[index * 2 + 1] <= 0 or by_face.has(face):
			return {}

		by_face[face] = 0 if material_slots.is_empty() else ranks[material_slots[index]]

	return by_face
