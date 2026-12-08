extends Control

@onready var play_button: Button = $Center/Menu/Play


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	play_button.grab_focus()


func _on_play_pressed() -> void:
	var error := get_tree().change_scene_to_file("res://level/level_0001.scn")

	if error != OK:
		push_error("Could not open the level scene: %s" % error_string(error))


func _on_quit_pressed() -> void:
	get_tree().quit()
