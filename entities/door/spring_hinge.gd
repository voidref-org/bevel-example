extends HingeJoint3D

@export var spring_stiffness := 65.0
@export var spring_damping := 18.0

@onready var _door: RigidBody3D = get_node(node_a)
@onready var _door_rest_direction := _door.global_basis.inverse() * global_basis.x

func _physics_process(_delta: float) -> void:
	var hinge_basis := global_basis.orthonormalized()
	var axis := hinge_basis.z
	var door_direction := _door.global_basis * _door_rest_direction
	var angle := hinge_basis.x.signed_angle_to(door_direction.slide(axis), axis)
	var speed := _door.angular_velocity.dot(axis)
	var torque := -spring_stiffness * angle - spring_damping * speed

	_door.apply_torque(axis * torque)
