extends Control

@onready var button_start: TextureButton = $ButtonStart
@onready var button_hover: AudioStreamPlayer = $ButtonStart/ButtonHover

func _on_button_start_pressed() -> void:
	button_start.disabled = true
	SceneTransitions.play_sound_transition.emit()
	await SceneTransitions.fade_out()
	get_tree().call_deferred("change_scene_to_file", "res://scenes/warning_screen.tscn")

func _on_button_start_mouse_entered() -> void:
	button_hover.play()
