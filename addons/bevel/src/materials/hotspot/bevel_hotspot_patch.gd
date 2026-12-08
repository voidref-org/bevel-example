@tool
@icon("res://addons/bevel/assets/icons/selection_face.svg")
class_name BevelHotspotPatch extends Resource
## One normalized rectangle in a reusable hotspot atlas layout.

## Stable ID used when selecting deterministic variants.
@export var id: int = -1:
	set(value):
		if id != value:
			id = value
			emit_changed()

## Name shown in the hotspot editor.
@export var name: String = "":
	set(value):
		if name != value:
			name = value
			emit_changed()

## Atlas rectangle in normalized coordinates, with the origin at top left.
@export var rect_uv: Rect2 = Rect2(0, 0, 0.25, 0.25):
	set(value):
		value = normalize_rect(value)

		if not value.has_area():
			return

		value = _repeated(value)
		if rect_uv != value:
			rect_uv = value
			emit_changed()

## Allows fitting the face to the rectangle after a quarter turn.
@export var allow_rotation: bool = true:
	set(value):
		if allow_rotation != value:
			allow_rotation = value
			emit_changed()

## Allows horizontal mirroring when choosing a variant.
@export var allow_mirror_u: bool = false:
	set(value):
		if allow_mirror_u != value:
			allow_mirror_u = value
			emit_changed()

## Allows vertical mirroring when choosing a variant.
@export var allow_mirror_v: bool = false:
	set(value):
		if allow_mirror_v != value:
			allow_mirror_v = value
			emit_changed()

## Repeats horizontally at the face texel density across the full atlas width.
@export var repeat_u: bool = false:
	set(value):
		if repeat_u != value:
			repeat_u = value
			rect_uv = _repeated(rect_uv)
			emit_changed()

## Repeats vertically at the face texel density across the full atlas height.
@export var repeat_v: bool = false:
	set(value):
		if repeat_v != value:
			repeat_v = value
			rect_uv = _repeated(rect_uv)
			emit_changed()

## Moves UVs inward from each edge by this many texture pixels.
@export_range(0.0, 32.0, 0.25, "or_greater", "suffix:px") var pixel_inset: float = 0.0:
	set(value):
		if not is_finite(value) or value < 0.0:
			return

		if pixel_inset != value:
			pixel_inset = value
			emit_changed()


static func normalize_rect(value: Rect2) -> Rect2:
	if not value.is_finite():
		return Rect2()

	value = value.abs()
	var minimum := value.position.clamp(Vector2.ZERO, Vector2.ONE)
	var maximum := value.end.clamp(Vector2.ZERO, Vector2.ONE)

	return Rect2(minimum, maximum - minimum)


func _repeated(rect: Rect2) -> Rect2:
	if repeat_u:
		rect.position.x = 0.0
		rect.size.x = 1.0

	if repeat_v:
		rect.position.y = 0.0
		rect.size.y = 1.0

	return rect
