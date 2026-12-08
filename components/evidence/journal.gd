class_name DemoEvidenceJournal extends Node

signal inspected(title: String, description: String, total: int)
signal state_changed(clue_count: int, keys: Array[String])

var _clues: Dictionary[String, bool] = {}
var _keys: Dictionary[String, String] = {}

func inspect(clue_id: String, title: String, description: String) -> void:
	_clues[clue_id] = true
	inspected.emit(title, description, _clues.size())
	state_changed.emit(_clues.size(), get_key_titles())

func collect_key(key_id: String, title: String, description: String) -> void:
	_keys[key_id] = title
	inspected.emit(title, description, _clues.size())
	state_changed.emit(_clues.size(), get_key_titles())

func has_clue(clue_id: String) -> bool:
	return _clues.has(clue_id) or _keys.has(clue_id)

func has_key(key_id: String) -> bool:
	return _keys.has(key_id)

func get_key_titles() -> Array[String]:
	var titles: Array[String] = []
	for title in _keys.values():
		titles.append(title)

	return titles

func show_notice(title: String, description: String) -> void:
	inspected.emit(title, description, _clues.size())

func get_count() -> int:
	return _clues.size()
