class_name DemoLadder extends Area3D
## Attach to an Area3D trigger volume to let the player climb inside it.

@export var climb_speed := 3.5

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node3D) -> void:
	if body.has_method("enter_ladder"):
		body.enter_ladder(self)

func _on_body_exited(body: Node3D) -> void:
	if body.has_method("exit_ladder"):
		body.exit_ladder(self)
