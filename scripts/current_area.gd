extends Node3D

@onready var player: CharacterBody3D = $Player
@onready var tutorial: Label = $Tutorial

func _ready() -> void:
	SceneTransitions.fade_in()
	if Data.player_spawn_marker != "":
		var marker = get_tree().current_scene.find_child(Data.player_spawn_marker)
		
		if marker:
			player.global_position = marker.global_position
			player.basis = marker.basis
			
		Data.player_spawn_marker = ""
