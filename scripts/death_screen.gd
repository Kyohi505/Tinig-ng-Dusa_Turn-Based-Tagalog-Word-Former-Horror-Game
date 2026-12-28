extends Control
@onready var button: Button = $Button

func _ready() -> void:
	await get_tree().create_timer(6).timeout
	button.show()

func _on_button_pressed() -> void:
	get_tree().change_scene_to_file(Data.last_arena_scene)
