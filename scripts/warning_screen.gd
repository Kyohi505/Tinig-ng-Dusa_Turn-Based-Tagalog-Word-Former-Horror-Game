extends Control

func _ready() -> void:
	SceneTransitions.fade_in()
	await get_tree().create_timer(10).timeout
	await SceneTransitions.fade_out()
	get_tree().call_deferred("change_scene_to_file", "res://scenes/first_room_area.tscn")
