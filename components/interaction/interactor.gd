extends RayCast3D

signal prompt_changed(text: String)

@export var journal: DemoEvidenceJournal
@export var body: CollisionObject3D
@export var distance := 3.0

func _ready() -> void:
	add_exception(body)
	target_position = Vector3(0.0, 0.0, -distance)

func _physics_process(_delta: float) -> void:
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var interaction: DemoInteraction = null

	if captured:
		interaction = find_interaction(get_collider() as Node)

	prompt_changed.emit(interaction.get_prompt(journal) if interaction != null else "")

	if interaction != null and Input.is_action_just_pressed("interact"):
		interaction.activate(journal)

func find_interaction(collider: Node) -> DemoInteraction:
	var entity := collider

	while entity != null:
		var interaction := entity.get_node_or_null("Interaction") as DemoInteraction

		if interaction != null:
			return interaction

		entity = entity.get_parent()

	return null
