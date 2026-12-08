class_name DemoInteraction extends Node
## Add as a direct child named Interaction on the entity that owns the colliders.

signal activated(journal: DemoEvidenceJournal)

@export var prompt := "Inspect"

var prompt_callback: Callable

func get_prompt(journal: DemoEvidenceJournal) -> String:
	if prompt_callback.is_valid():
		return prompt_callback.call(journal)

	return prompt

func activate(journal: DemoEvidenceJournal) -> void:
	activated.emit(journal)
