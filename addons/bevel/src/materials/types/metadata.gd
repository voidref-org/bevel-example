@tool
class_name BevelMaterialMetadata extends RefCounted

const DEFAULT_DENSITY := 256.0


static func density_override(value: float) -> float:
	var density := roundf(value)

	if not is_finite(density) or density < 1.0 or density > 3.40282346639e38:
		return DEFAULT_DENSITY

	return density


static func observe_layout(previous: Resource, current: Resource, changed: Callable) -> void:
	if previous and previous.changed.is_connected(changed):
		previous.changed.disconnect(changed)

	if current:
		current.changed.connect(changed)
