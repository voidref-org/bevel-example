@tool
@icon("res://addons/bevel/assets/icons/godot_physics_body_3d.svg")
class_name BevelAncestorCollisionSettings extends BevelPhysicsSettings
## Attaches generated shapes to the closest ancestor physics body or area.
## Set simulation and monitoring properties on that ancestor.

@export_enum("Auto", "Concave", "Convex - Single", "Convex - Multiple") var shape_mode: int = 0:
	set(value):
		if shape_mode != value:
			shape_mode = value
			emit_changed()

@export_range(1.0, 256.0, 1.0) var max_hulls: int = 32:
	set(value):
		if max_hulls != value:
			max_hulls = value
			emit_changed()

@export_range(0.00001, 0.25, 0.001) var approximation_tolerance: float = 0.02:
	set(value):
		if approximation_tolerance != value:
			approximation_tolerance = value
			emit_changed()


func uses_ancestor() -> bool:
	return true
