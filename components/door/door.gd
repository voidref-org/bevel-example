extends Node
## The hinge owns the visuals and colliders that rotate together.

@export var interaction: DemoInteraction
@export var hinge: Node3D
@export var open_angle_degrees := 90.0
@export var duration := 0.25
@export var locked := false
@export var required_key_id := ""
@export var locked_prompt := "Locked"
@export var locked_message := ""
@export var unlocked_message := ""

var _opened := false
var _closed_rotation := 0.0
var _animation: Tween

func _ready() -> void:
	_closed_rotation = hinge.rotation.y
	interaction.prompt = _get_prompt(null)
	interaction.prompt_callback = _get_prompt
	interaction.activated.connect(_on_activated)

func _can_unlock(journal: DemoEvidenceJournal) -> bool:
	return (
		not required_key_id.is_empty()
		and journal != null
		and journal.has_key(required_key_id)
	)

func _get_prompt(_journal: DemoEvidenceJournal) -> String:
	if locked:
		return locked_prompt

	return "Close door" if _opened else "Open door"

func _on_activated(journal: DemoEvidenceJournal) -> void:
	if _animation != null and _animation.is_running():
		return

	if locked:
		if not _can_unlock(journal):
			journal.show_notice(locked_prompt, locked_message)
			return

		locked = false
		journal.show_notice("Unlocked", unlocked_message)

	_opened = not _opened
	interaction.prompt = _get_prompt(journal)
	var angle := deg_to_rad(open_angle_degrees) if _opened else 0.0
	_animation = create_tween()
	_animation.tween_property(
		hinge,
		"rotation:y",
		_closed_rotation + angle,
		duration,
	)
