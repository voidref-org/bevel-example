@tool
class_name BevelMaskTransition
extends Resource

## Layer whose share decreases as the painted weight crosses the threshold.
@export_enum("Layer 1", "Layer 2", "Layer 3", "Layer 4") var from_layer := 0:
	set(value):
		from_layer = clampi(value, 0, 3)
		emit_changed()

## Layer whose share increases as the painted weight crosses the threshold.
@export_enum("Layer 1", "Layer 2", "Layer 3", "Layer 4") var to_layer := 1:
	set(value):
		to_layer = clampi(value, 0, 3)
		emit_changed()

## Layer that supplies the grayscale mask and its UV settings.
@export_enum("Layer 1", "Layer 2", "Layer 3", "Layer 4") var mask_layer := 1:
	set(value):
		mask_layer = clampi(value, 0, 3)
		emit_changed()

## Softness of this threshold transition.
@export_range(0.01, 1.0, 0.01) var width := 0.2:
	set(value):
		width = clampf(value, 0.01, 1.0)
		emit_changed()
