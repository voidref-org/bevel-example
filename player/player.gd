extends CharacterBody3D

const LADDER_LOOK_DOWN_ANGLE := deg_to_rad(-25.0)

@export var walk_speed := 5.0
@export var sprint_multiplier := 1.6
@export var jump_speed := 5.0
@export var mouse_sensitivity := 0.0025
@export var push_force_per_speed := 10.0

@onready var camera: Camera3D = $Camera3D

var _ladders: Array[DemoLadder] = []
var _detached_from_ladder := false

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if event is InputEventMouseMotion:
			rotate_y(-event.screen_relative.x * mouse_sensitivity)
			camera.rotation.x = clampf(
				camera.rotation.x - event.screen_relative.y * mouse_sensitivity,
				deg_to_rad(-89.0),
				deg_to_rad(89.0),
			)
	elif (
		event is InputEventMouseButton
		and event.button_index == MOUSE_BUTTON_LEFT
		and event.pressed
	):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func enter_ladder(ladder: DemoLadder) -> void:
	if ladder not in _ladders:
		_ladders.append(ladder)

func exit_ladder(ladder: DemoLadder) -> void:
	_ladders.erase(ladder)
	if _ladders.is_empty():
		_detached_from_ladder = false

func is_on_ladder() -> bool:
	return not _ladders.is_empty() and not _detached_from_ladder

func _physics_process(delta: float) -> void:
	var movement := Vector2.ZERO
	var sprinting := false
	var jump_pressed := false

	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		movement = Input.get_vector(
			"move_left",
			"move_right",
			"move_forward",
			"move_back",
		)
		sprinting = Input.is_action_pressed("sprint")
		jump_pressed = Input.is_action_just_pressed("jump")

	apply_movement(delta, movement, sprinting, jump_pressed)

func apply_movement(
	delta: float,
	movement: Vector2,
	sprinting: bool,
	jump_pressed: bool,
) -> void:
	var speed := walk_speed * sprint_multiplier if sprinting else walk_speed
	var horizontal_movement := movement

	if is_on_ladder():
		if jump_pressed:
			_detached_from_ladder = true
			velocity.y = jump_speed
		else:
			var climb_speed := _ladders[-1].climb_speed
			if sprinting:
				climb_speed *= sprint_multiplier
			var forward_input := -movement.y
			var climb_input := (
				-forward_input
				if camera.rotation.x < LADDER_LOOK_DOWN_ANGLE
				else forward_input
			)
			velocity.y = climb_input * climb_speed
			if not is_on_floor() and horizontal_movement.y > 0.0:
				horizontal_movement.y = 0.0
	else:
		if is_on_floor() and jump_pressed:
			velocity.y = jump_speed
		elif not is_on_floor():
			velocity += get_gravity() * delta

	var direction := global_basis.orthonormalized() * Vector3(
		horizontal_movement.x,
		0.0,
		horizontal_movement.y,
	)
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	move_and_slide()
	if _detached_from_ladder and is_on_floor() and velocity.y <= 0.0:
		_detached_from_ladder = false
	_push_bodies(direction * speed, delta)

func _push_bodies(movement_velocity: Vector3, delta: float) -> void:
	if movement_velocity.is_zero_approx():
		return

	var pushed_bodies: Array[RigidBody3D] = []
	var floor_normal_limit := cos(floor_max_angle)

	for index in get_slide_collision_count():
		var collision := get_slide_collision(index)
		var body := collision.get_collider() as RigidBody3D

		if body == null or body.freeze or body in pushed_bodies:
			continue

		var normal := collision.get_normal()

		if absf(normal.y) >= floor_normal_limit:
			continue

		var push_direction := Vector3(-normal.x, 0.0, -normal.z).normalized()
		var approach_speed := movement_velocity.dot(push_direction)

		if approach_speed <= 0.0:
			continue

		body.apply_impulse(
			push_direction * approach_speed * push_force_per_speed * delta,
			collision.get_position() - body.global_position,
		)
		pushed_bodies.append(body)
