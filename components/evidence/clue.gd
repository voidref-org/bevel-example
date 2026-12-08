extends Node
## Give every clue a unique stable ID. Repeat inspections do not increase the count.

@export var interaction: DemoInteraction
@export var clue_id := "receipt"
@export var title := "The last receipt"
@export_multiline var description := "Two espressos, 23:14, after closing. Scribbled on the back in pen: 'Don't use the front door. Wait up top until the street clears.'"
@export var consumable := false
@export var is_key := false

func _ready() -> void:
	if not is_key:
		add_to_group("demo_clues")

	interaction.activated.connect(_on_activated)

func _on_activated(journal: DemoEvidenceJournal) -> void:
	if is_key:
		journal.collect_key(clue_id, title, description)
	else:
		journal.inspect(clue_id, title, description)

	if consumable:
		get_parent().queue_free()
